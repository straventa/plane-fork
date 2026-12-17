# Plan: Plane fork — S3-style file management & inline attachment viewer

- **status:** quorum-reviewed ×2 — round-2 verdict **APPROVE_WITH_CHANGES** (0 surviving blockers; 10 MAJOR + 12 MINOR folded in below). **Ready for `/straventa-plan-approve`** once P0 prerequisites are committed. Verdict log: `.agents/plan-reviews/2026-06-26-plan-review-quorum.md`.
- **created:** 2026-06-26
- **surface:** `plane-fork` — `apps/api` (Django/DRF), `apps/web` (React Router v7 SPA, MobX, TS), `packages/*`, infra in `straventa-k8s-manifests`
- **stacks:** python (django) + typescript (react-router-v7)
- **slug:** plane-upstream-sync-and-file-management
- **depends-on:** the merged upstream-sync SHA produced by §0 (P0) — this TDD plan covers P1–P3 only.

---

## 1. Context & problem

The Straventa Plane fork (`git@github.com:straventa/plane-fork.git`, branch `chore/straventa-rebrand-complete`) needs:

1. **Upstream sync (§0 / P0 — pre-approve runbook):** the fork is **81 commits behind `upstream/preview`** / 24 behind `upstream/master` (== stable `v1.3.1`), fork point ≈ 2026-04-06. The behind-set includes **unreleased access-control security fixes** (IDOR cross-workspace scoping #9008, GenericAsset workspace-membership #9212, deactivated-user login bypass #9290, SSRF #9163, XLSX formula injection #9224, ORM `order_by` injection #9292) that touch the **same asset/attachment subsystem** this feature edits. Sync must land first.
2. **Inline attachment viewer (P1/P2):** clicking a work-item attachment currently **force-downloads** it. We want clicking to **open the file inline at `s3.straventa.com`** (new tab) for browser-renderable types, with an **explicit, optional Download** action.
3. **File-management menu (P3):** a workspace-level **"Files"** menu item opening an S3-style page where a user can **browse / view / download / delete** the files they uploaded.

## 2. Goals / Non-goals

**Goals** — land the security+feature upstream sync on a clean rebrand-preserving branch; serve issue attachments **inline-by-default for safe renderable types, download otherwise**, reusing `storage.py`'s presigned-inline capability **without a caller-controlled disposition param**; add a "Files" page listing the current user's uploads with view/download/delete.

**Non-goals** — custom in-app document/office viewer (rely on browser-native inline render); making `plane-uploads` public (it is private — inline view MUST be a presigned URL); cross-user/admin file administration; **v1 lists `ISSUE_ATTACHMENT` only** (see Decisions D5) — pasted description/comment/page images and avatars/covers are out of v1 scope.

## 3. Quorum investigation summary (evidence — file:line)

> Derived 2026-06-26 from a 5-agent investigation quorum + folded findings from two adversarial review quorums (3-persona round 1; 8-persona + per-finding verification round 2).

**Storage / infra** — prod store = **SeaweedFS** `chrislusf/seaweedfs:4.34` (`straventa-k8s-manifests/infra/seaweedfs.yaml`), bucket `plane-uploads` (**private** — only `iam-assets` anon-readable, `seaweedfs.yaml:35-38`). `s3.straventa.com` → Traefik `IngressRoute seaweedfs-s3` → `seaweedfs:8333` raw S3 (`straventa-k8s-manifests/platform/ingress-infra.yaml:29-41`), LE wildcard TLS, **no body-buffering middleware** (preserves SigV4), **no response-header middleware today** (security-relevant — SC026). Prod Plane: `USE_MINIO=0`, `AWS_S3_ENDPOINT_URL=https://s3.straventa.com` (Vault `services/plane`). `files.straventa.com` = operator-only SSO filer UI, not an end-user viewer.

**Backend (Django)**
- `S3Storage.generate_presigned_url(object_name, disposition="inline", filename=None)` — `apps/api/plane/settings/storage.py:112-140`; default already `inline`, injects `ResponseContentDisposition` at `:130`. **It does NOT set `ResponseContentType`** (`:123-131`) — security gap (SC008/SC001).
- Force-download call-sites (`disposition="attachment"`): `apps/api/plane/app/views/issue/attachment.py:185` (primary click path; 302 at `:188`); `apps/api/plane/app/views/asset/v2.py:425, 623, 803, 831`. Inline already used by `StaticFileAssetEndpoint` (`v2.py:463`).
- **Dedicated download endpoints already exist** — `WorkspaceAssetDownloadEndpoint` (`v2.py:783-807`, filters only `id + workspace__slug + is_uploaded` — **no `created_by`/project scoping**; cross-project download within a workspace; do NOT route my-files download through it) + `ProjectAssetDownloadEndpoint` (`v2.py:810-835`, `level="PROJECT"`, routed `urls/asset.py:109-113`).
- `FileAsset` — `apps/api/plane/db/models/asset.py:28-100`: `entity_type` (incl. `ISSUE_ATTACHMENT`, `USER_AVATAR`, `USER_COVER`, `WORKSPACE_LOGO`, `*_DESCRIPTION`), `created_by`/`workspace`/`project`/`issue` FKs (FKs are `db_index=True` by default), `attributes` JSON `{name,type,size}`, `size`, `is_uploaded`, `is_deleted` (plain BooleanField). **Soft-delete is driven by `deleted_at`**: `SoftDeletionManager.get_queryset()` filters `deleted_at__isnull=True` (`apps/api/plane/db/mixins.py:56-58`); existing deletes set BOTH `is_deleted` + `deleted_at` (`attachment.py:151-153`). `asset_url` property (`:79-100`) dereferences `self.workspace.slug` → N+1 if used in a list serializer.
- Existing attachment deletes fire `issue_activity.delay(type="attachment.activity.deleted", ..., notification=True)` (`attachment.py:73-83`, `:155-165`) for the issue audit trail + watcher notifications.
- A `UserAssetsV2Endpoint` already exists (`v2.py:29`, routes `assets/v2/user-assets/`, `users/file-assets/`) — upload-only for avatar/cover; new endpoints must avoid `name=` collisions.
- Permission decorator `@allow_permission([...], level="WORKSPACE")` (`apps/api/plane/app/permissions/base.py:44-51`); the `creator=True` branch (`base.py:36`) checks only `id=pk, created_by` with **no workspace scope** — add defense-in-depth re-filter (cf. `attachment.py:63-65`).
- MIME allowlist `settings.ATTACHMENT_MIME_TYPES` includes **`image/svg+xml`** (`common.py:374`) and `application/octet-stream` (`:438`); upload validates client-declared type only — **bytes are never inspected** (presigned POST), so a spoofed content-type is the real XSS vector (SC012). `AssetRateThrottle` returns `None` without `asset_id` (`throttles/asset.py:11-15`) → no-ops on a list route.
- Cookies: `SESSION_COOKIE_DOMAIN`/`CSRF_COOKIE_DOMAIN` driven by `COOKIE_DOMAIN` (`common.py:319,330`). Wildcard `.straventa.com` → inline-SVG XSS → cookie theft → ATO (SC024/G-0).
- Tests: pytest, `DJANGO_SETTINGS_MODULE=plane.settings.test`, markers `unit|contract|smoke|slow` (`apps/api/pytest.ini`). Existing `apps/api/plane/tests/unit/settings/test_storage.py`. Pagination convention = `self.paginate()` / `OffsetPaginator` (`paginator.py`, default 1000/page — must pin per_page).

**Frontend (React Router v7 SPA — NOT Next.js; routes manually registered)** — attachment row `apps/web/core/components/issues/attachment/attachment-list-item.tsx` (row wrapped in a `<button>` `:56`; `window.open(fileURL,"_blank")` `:60`; `fileURL=getFileURL(attachment.asset_url)` `:48`; per-row `CustomMenu` with a nested `<button>` trigger `:89-100` — button-in-button a11y/hydration hazard). `getFileURL` `packages/utils/src/file.ts:15-20` (cannot fabricate path params). Service `apps/web/core/services/issue/issue_attachment.service.ts`. Type `asset_url` `packages/types/src/issues/issue_attachment.ts:15`. `apps/web` has **no vitest/jest** → web Tier-1 baseline = type+lint (D6). i18n: `sidebar.*` lives in `packages/i18n/src/locales/en/core.ts` for `en` but in `translations.ts` for all 18 non-en locales (SC025).

**Navigation** — data `packages/constants/src/workspace.ts` (`WORKSPACE_SIDEBAR_STATIC_NAVIGATION_ITEMS` ~`:231`, LINKS `:276`, PINNED `:280`; interface `:193`, no `icon` field). Render `apps/web/core/components/workspace/sidebar/{sidebar-menu-items,sidebar-item}.tsx`; **hard allowlist** `sidebar-item.tsx:50-58` `staticItems[]` (line-64 guard). Icon-by-key `apps/web/ce/components/workspace/sidebar/helper.tsx:21-43`. Route registration manual: `apps/web/app/routes/core.ts` (mirror `stickies` ~`:104-106`). List UI reuse: `members-list.tsx` (SWR — **but it has no error handling**; SC023 must add loading/error states).

---

## 0. Pre-approve manual prerequisites (P0) — human-executed, committed BEFORE `/straventa-plan-approve`

> The 81-commit merge needs human conflict judgment (esp. the AGPL/proprietary `email.py` license conflict), and the strict pipeline can't run until the substrate exists. So P0 is a **guided runbook**, not a TDD phase. Commit its output, then run approve. `depends-on` = the resulting merged SHA.

### P0.1 — Substrate bootstrap (commit first)
- Create `plane-fork/.claude/settings.json` registering the verify-wave `PreToolUse` hook (per `~/.agents/straventa/verify-wave/`). Until committed, evidence-bound `TaskUpdate` enforcement is inactive.
- Create `deploy/docker-compose.test.yml` (isolated **Postgres + Valkey + SeaweedFS**, distinct compose project name / host ports / named volumes from dev) + `Makefile` targets `test-stack-up|down|clean`, `test-integration-isolated`, `test-e2e-isolated`. **Integration tests NEVER touch the dev stack.** Dispatch `isolated-test-stack-builder`.

### P0.2 — Upstream sync (guided merge)
1. Fix refspec: `git config --add remote.upstream.fetch '+refs/heads/*:refs/remotes/upstream/*'` then `git fetch upstream`.
2. `git checkout -b sync/upstream-2026-06-26` ← `git merge upstream/preview` (re-confirm + record the exact reviewed SHA).
3. Resolve the ~22 conflicts. **Keep our AGPL `apps/api/plane/utils/email.py`; never accept upstream's `LicenseRef-Plane-Commercial` version.**
4. **Re-baseline checkpoint:** after merge, re-derive every SC line ref against the merged tree and check whether upstream's asset-endpoint churn already added inline/download handling — reconcile P1 before coding. **Re-commit the updated Scope Census (§6).**

### G-0 — P0 gate (all required; run before approve)
- `pnpm build` green · `cd apps/api && pytest -m unit` green.
- `bash scripts/verify-rebrand.sh` == `VERIFIER: PASS` · `git grep -lI "LicenseRef-Plane-Commercial"` empty in `apps/`+`packages/`.
- **Security-fix landing assertions:** for each named fix (#9008, #9212, #9290, #9163, #9224, #9292) record the upstream SHA and add a code-presence/regression assertion that it survived conflict resolution.
- **Deploy-config preconditions for inline:** verify `COOKIE_DOMAIN` is **host-only** (not `.straventa.com`); verify anonymous `GET https://s3.straventa.com/plane-uploads/<key>` returns **403**.
- **Scope Census re-baselined** against the merged SHA and **re-committed** (P0.2 step 4) — hard precondition for `/straventa-plan-approve` so the lock captures post-merge refs.
- **Tier-2:** `cd apps/api && pytest -m "contract or smoke"` against the new isolated stack (named follow-up trigger for any G-0 contract coverage).
- **Tier-3 smoke:** Playwright login + open an existing attachment + upload one. **Runs against the dev stack** — explicitly authorized (read-mostly smoke, no destructive fixtures; must NOT truncate tables).
- **Back-out:** `git revert` to the recorded pre-merge SHA / redeploy the previous image tag. (D3/SC007 optionally make `INLINE_RENDERABLE` env-overridable to revert the inline default without a redeploy.)

---

## 4. Work streams & sequencing (TDD plan = P1–P3)

| Phase | Title | Type | Depends on |
|------|-------|------|-----------|
| **P1** | Backend: safe inline serving + issue-scoped download + my-files endpoint | TDD | P0 merged |
| **P2** | Frontend: inline attachment viewer + optional download | TDD | P1 |
| **P3** | Frontend: "Files" menu + file-management page | TDD | P1 (API); page rows need P2 |

**Parallelism:** P3 **sidebar wiring** (SC018–SC022, SC024–SC025) is P2-independent and may run in parallel with P2. P3 **page row actions** (SC023 — `files/*` list UI with view/download/delete) depend on P2's inline-view + download wiring — do not start before P2 is green. *(SC numbers verified against the §6 census headers; re-confirm before `/straventa-plan-approve` since approve seeds the parallel contract from this paragraph.)*

---

## 5. User Stories (BDD acceptance criteria)

### US-1 — Safe inline view
- **GIVEN** an attachment whose stored content-type is in the server `INLINE_RENDERABLE` allowlist (image png/jpg/gif/webp, `application/pdf`, `text/plain`, audio, video — **excluding `image/svg+xml`**), **WHEN** the user clicks the row, **THEN** the file opens inline in a new tab via a presigned `s3.straventa.com` URL whose response carries `Content-Disposition: inline` **and** the correct `Content-Type`.
- **GIVEN** an attachment NOT in the allowlist (svg, octet-stream, zip, docx…), **WHEN** clicked, **THEN** the server serves `Content-Disposition: attachment` (browser downloads) — never rendered inline. The decision is **server-side**; the frontend type-helper is UX-only.
- **GIVEN** access control, **WHEN** any view/download URL is minted, **THEN** it is a short-lived presigned URL gated by the same workspace/project role checks (never public, never a caller-controlled disposition value).

### US-2 — Optional download
- **GIVEN** an attachment row, **WHEN** the user opens the overflow menu, **THEN** an explicit **Download** action hits the dedicated **issue-scoped** download endpoint (SC005/SC004b) that forces `attachment` and enforces project membership (not the workspace-wide download endpoint).

### US-3 — File-management menu & page
- **GIVEN** any workspace member, **WHEN** they view the sidebar, **THEN** a **"Files"** item (role ADMIN/MEMBER/GUEST, pinned "Workspace" section) with an icon + i18n label is visible.
- **GIVEN** navigation to `/[workspaceSlug]/files`, **WHEN** the page loads, **THEN** it lists, **paginated**, all `ISSUE_ATTACHMENT` files the **current user** uploaded in that workspace (name, type icon, size, created date) with empty/loading/error states; the list payload **does not embed presigned URLs** (View/Download navigate to redirect endpoints).
- **GIVEN** a file row, **WHEN** the user acts, **THEN** they can **View** (US-1), **Download** (US-2), and **Delete their own** upload — delete re-scopes to `workspace__slug + created_by + entity_type=ISSUE_ATTACHMENT + pk`, soft-deletes correctly (both `is_deleted` + `deleted_at`), removes the row from the list, makes subsequent View/Download 404, and emits the same issue activity + notification as the issue-view delete.

### US-4 — Completeness
- **Completeness:** 100% of scope census items have evidence in the artifact bundle. **SC026 (s3 ingress security headers) lives in `straventa-k8s-manifests` and is excluded from this plan's census coverage** — it is verified out-of-band (G-1 Tier-3 curl) and tracked as a named cross-repo follow-up (trigger: before enabling inline serving in prod).
- **GIVEN** the final wave finished, **WHEN** `verify-wave --final` runs, **THEN** `census_coverage.expected_rows == census_coverage.covered_rows` with no `missing` (SC026 excluded per above).

---

## 6. Scope Census (auto-derived 2026-06-26; line refs to be re-baselined post-merge per P0.2)

Surface: plane-fork
Pattern: each row is a file to create/modify for the feature; verify-wave must show evidence per row.

**Backend (P1)**
- SC001 `apps/api/plane/app/views/issue/attachment.py` — `IssueAttachmentV2Endpoint.get`: serve inline iff stored content-type ∈ `INLINE_RENDERABLE`, else attachment; pass `ResponseContentType` (= the stored allowlisted type)  [ ]
- SC002 **[DEFERRED — not in v1]** `apps/api/plane/app/views/asset/v2.py` — mirror the inline/attachment decision onto `WorkspaceFileAssetEndpoint.get`/`ProjectAssetEndpoint.get` (description/comment/page-embedded images). Out of v1 (D5 scopes to `ISSUE_ATTACHMENT`; no v1 flow routes through these; avoids re-expanding inline-XSS blast radius). If pursued later: lift D5/Non-goals scope, enumerate exact `entity_type`s + consumers, add a test row.  [deferred]
- SC003 `apps/api/plane/app/views/asset/v2.py` — new `WorkspaceUserAssetsEndpoint` (list): `@allow_permission([ADMIN,MEMBER,GUEST], level="WORKSPACE")`; queryset `filter(workspace__slug, created_by=request.user, is_uploaded=True, entity_type=ISSUE_ATTACHMENT).select_related("workspace","project","issue")`; allowlisted ordering only (no user `order_by`); paginate via `self.paginate()` (OffsetPaginator) with a pinned `default_per_page` (≈20, stickies pattern) + `max_per_page`, enumerating the envelope (`results`, `total_count`, `next_page_results`)  [ ]
- SC004 `apps/api/plane/app/urls/asset.py` — route `assets/v2/workspaces/<slug>/my-assets/` (+ `/<uuid:pk>/`), unique `name=`  [ ]
- SC004b `apps/api/plane/app/urls/asset.py` (or `urls/issue.py`) — issue-scoped download route `assets/v2/workspaces/<slug>/projects/<uuid:project_id>/issues/<uuid:issue_id>/attachments/<uuid:pk>/download/`, unique collision-safe `name=` (e.g. `issue-attachment-download`)  [ ]
- SC005 `apps/api/plane/app/views/asset/v2.py` — new **`IssueAttachmentDownloadEndpoint`** (forces attachment, **issue+project-role gated**); see D13 for why over reusing the project-scoped `ProjectAssetDownloadEndpoint`  [ ]
- SC006 `apps/api/plane/app/views/asset/v2.py` — my-assets **DELETE** (`<uuid:pk>`; re-filter `workspace__slug + created_by + entity_type=ISSUE_ATTACHMENT + is_uploaded=True`; **soft-delete via `instance.delete()` OR set BOTH `is_deleted=True` AND `deleted_at=timezone.now()`** — `is_deleted` alone is a NO-OP because the default manager filters `deleted_at__isnull=True`, mirror `attachment.py:151-153`; don't rely on `creator=True` alone; **emit `issue_activity.delay(type="attachment.activity.deleted", issue_id, project_id, actor_id, notification=True)`** per `attachment.py:155-165`)  [ ]
- SC007 `apps/api/plane/settings/common.py` — define `INLINE_RENDERABLE` allowlist (excludes `image/svg+xml`, `application/octet-stream`); may be env-overridable for back-out (D3)  [ ]
- SC008 `apps/api/plane/settings/storage.py` — `generate_presigned_url` accepts/sets `ResponseContentType`; keep `disposition` an internal enum (never caller-supplied raw string)  [ ]
- SC009 `apps/api/plane/throttles/asset.py` + endpoints — **new user-keyed throttle class** (e.g. `scope="user_asset_list"`) in `DEFAULT_THROTTLE_RATES` with explicit rate (e.g. `60/minute`), applied via `throttle_classes` on `WorkspaceUserAssetsEndpoint` + the attachment GET. **Do NOT reuse `AssetRateThrottle`** (no-ops without `asset_id`)  [ ]
- SC010 `apps/api/plane/app/serializers/issue.py` — narrow list serializer (NOT `fields="__all__"`): expose `id/name/type/size/created_at` **plus `project_id` and `issue_id`** so the frontend can build issue-scoped View/Download URLs; back relation access with `select_related` (SC003); avoid `asset_url` N+1  [ ]
- SC011 `apps/api/plane/tests/unit/settings/test_storage.py` — inline-vs-attachment + `ResponseContentType` assertions  [ ]
- SC012 `apps/api/plane/tests/` (contract) — my-assets list scoping (own only; cross-user → empty/403); **delete-own → row ABSENT from list AND subsequent View/Download → 404**; **cross-user DELETE → 403/404, row remains**; **non-project-member GET on `IssueAttachmentDownloadEndpoint` → 403**; renderable→inline+correct `ResponseContentType`; declared-svg → attachment; **spoofed bytes: `<script>`/SVG markup declared as image/png AND text/plain → assert `ResponseContentType == declared allowlisted type`**; **upload declaring `image/svg+xml` rejected** (SC027); `order_by`-injection negative; anonymous GET → 403; **delete emits `attachment.activity.deleted`**; **429 after rate exceedance** (SC009); pagination (default/max per_page, envelope)  [ ]
- SC013 `.agents/patterns/auth.md` — document `@allow_permission(level="WORKSPACE")` + `created_by` + defense-in-depth re-filter pattern (**G-1-gate-blocking**; G-1 Tier-1 pre-req)  [ ]

**Frontend viewer (P2)**
- SC014 `apps/web/core/components/issues/attachment/attachment-list-item.tsx` — click → open View URL inline new tab; add **Download** menu item (SC004b endpoint). **Refactor the row so View + overflow `CustomMenu` are siblings (row `div` + explicit View button + `CustomMenu` beside it), not a menu nested in the row `<button>`** (fix button-in-button tab order/HTML validity)  [ ]
- SC015 `apps/web/core/components/issues/attachment/attachment-detail.tsx` — mirror if still wired  [ ]
- SC016 `apps/web/core/services/issue/issue_attachment.service.ts` — view URL helper (inline) + download helper targeting the concrete SC004b path `.../projects/<project_id>/issues/<issue_id>/attachments/<pk>/download/`; navigate to redirect endpoints, never pre-mint  [ ]
- SC017 `packages/utils/src/attachment.ts` — `isInlineRenderable(ext)` (UX hint only; server is the authority)  [ ]

**Frontend menu + page (P3)**
- SC018 `packages/constants/src/workspace.ts` — add `files` nav item + pinned link  [ ]
- SC019 `apps/web/core/components/workspace/sidebar/sidebar-item.tsx` — add `"files"` to `staticItems` allowlist  [ ]
- SC020 `apps/web/ce/components/workspace/sidebar/helper.tsx` — `case "files"` icon  [ ]
- SC021 `apps/web/app/(all)/[workspaceSlug]/(projects)/files/{layout,page,header}.tsx` — new page module  [ ]
- SC022 `apps/web/app/routes/core.ts` — register `/files` route  [ ]
- SC023 `apps/web/core/components/files/*` + my-assets service (SWR, not MobX) — paginated list UI + view/download/delete row actions; **loading state (skeleton/spinner) AND explicit error/retry state for fetch failure / 403 / 429 — do NOT mirror `members-list.tsx`'s silent infinite spinner**; empty state; **page label/help copy scoped to "work-item attachments"** (so users know pasted images/avatars aren't shown); pagination via an existing paginated SPA pattern (e.g. `useSWRInfinite`)  [ ]
- SC024 `packages/types/src/**` — my-files row type incl. `project_id`/`issue_id` + paginated list response envelope type  [ ]
- SC025 `packages/i18n/**` — add `sidebar.files` to `packages/i18n/src/locales/en/core.ts` AND to the top-level `sidebar` block of every non-en `translations.ts` (18 locales: cs,de,es,fr,id,it,ja,ko,pl,pt-BR,ro,ru,sk,tr-TR,ua,vi-VN,zh-CN,zh-TW) + Files page keys; copy scopes the page to "work-item attachments"; verify-wave evidence must list each touched locale file  [ ]

**Infra (cross-repo follow-up — excluded from this plan's census; verified out-of-band)**
- SC026 **[CROSS-REPO FOLLOW-UP]** `straventa-k8s-manifests/platform/ingress-infra.yaml` — **dedicated** Traefik response-header middleware (the existing `security-headers` lacks CSP) on the `s3.straventa.com` route: `X-Content-Type-Options: nosniff`, restrictive `Content-Security-Policy`, `Referrer-Policy: no-referrer`; also strip query strings from s3 access logs (R8/R14). Tracked as a separate `straventa-k8s-manifests` plan; deployment is a **sequencing precondition** for enabling inline serving; G-1 Tier-3 curls `s3.straventa.com` to assert the headers land  [cross-repo]
- SC027 `apps/api/plane/settings/common.py` — remove `image/svg+xml` from upload allowlist **or** add SVG sanitization on upload (defense-in-depth beyond the inline exclusion); asserted by the SC012 svg-upload-rejection test  [ ]

Verification: P1 → Tier-1 (pytest unit + type/lint) + Tier-2 (pytest contract on isolated stack). P2 → Tier-1 (type+lint) + Tier-3 (Playwright). P3 → Tier-1 (type+lint) + Tier-2 (my-assets contract tests, isolated stack) + Tier-3 (Playwright). SC026 verified by G-1 Tier-3 curl (cross-repo, out-of-band).

> Pattern Reference: SC013 scaffolds `.agents/patterns/auth.md` (the `auth` cross-cutting concern is **G-1-gate-blocking**); G-1 Tier-1 must confirm it exists before Tier-2.

---

## 7. Review Gates (3-tier)

### G-1 — Backend (safe inline + issue-scoped download + my-files)
- **Tier 1:** `cd apps/api && pytest -m unit && cd ../.. && pnpm check:types && pnpm check:lint` (incl. SC011). **Pre-req:** `.agents/patterns/auth.md` (SC013) exists.
- **Tier 2:** `cd apps/api && pytest -m "contract or smoke"` against the **isolated** stack — the full SC012 set (own-only listing, cross-user empty/403, delete-own→absent+404, cross-user-delete→403/404, non-project-member-download→403, renderable→inline+correct Content-Type, declared-svg→attachment, spoofed-bytes→ResponseContentType==declared, svg-upload-rejection, `order_by`-injection negative, anonymous-GET→403, delete-emits-activity, 429-after-rate-exceedance, pagination).
- **Tier 3:** `curl` transcript — renderable → 302 with `Content-Disposition: inline` + correct `Content-Type`; svg → `attachment`; issue download endpoint → `attachment`; all → `s3.straventa.com`; **curl `s3.straventa.com` asserts `X-Content-Type-Options: nosniff` + CSP + `Referrer-Policy: no-referrer` are served (SC026 cross-repo dependency)**.

### G-2 — Frontend inline viewer + optional download
- **Tier 1:** `pnpm check:types && pnpm check:lint`. *(Authorized baseline: `apps/web` has no vitest/jest runner; type+lint IS the web Tier-1 baseline — D6.)*
- **Tier 2:** **Authorized-deferred** — P2 is pure frontend rendering, no new API surface (all API covered by G-1). Follow-up trigger: none required (no API). Explicitly authorized.
- **Tier 3:** Playwright — click renderable attachment → inline new tab (assert no download); click svg → downloads; overflow → Download → downloads; screenshot each; ≥1 error path (expired/forbidden URL).

### G-3 — Files menu + page
- **Tier 1:** `pnpm check:types && pnpm check:lint`. *(Same authorized web baseline — D6.)*
- **Tier 2:** my-assets contract tests (SC012) re-asserted against the isolated stack with the page's query params (pagination/empty) — **runs, not deferred**.
- **Tier 3:** Playwright — "Files" item visible; navigate → list renders only current user's uploads; View/Download/Delete each work; empty-state for a fresh user; **force a 403/network failure and assert the error/retry state renders (not a perpetual spinner)**; screenshot each.

**Gate rule:** a phase is green only when all applicable tiers pass; any tier that can't run is a blocker unless an authorized deferral with a named trigger is recorded here (G-2 Tier-2 is the only authorized deferral).

---

## 8. Risks & mitigations
- **R1 — Inline SVG/HTML stored-XSS on `s3.straventa.com`.** Mitigation: server-side `INLINE_RENDERABLE` excludes svg/markup (SC001/SC007); set `ResponseContentType` (SC008); spoofed-bytes negative test (SC012); drop/sanitize SVG upload (SC027); ingress `nosniff`+CSP+`Referrer-Policy` (SC026); verify `COOKIE_DOMAIN` host-only (G-0). Frontend helper is NOT the control.
- **R2 — IDOR / enumeration on my-files.** Mitigation: workspace-membership decorator + `created_by` queryset + delete re-filter (incl. entity_type) + allowlisted ordering (SC003/SC006); negative authz tests (SC012).
- **R3 — Upstream security fixes silently reverted on merge.** Mitigation: per-fix SHA + code-presence/regression assertions in G-0.
- **R4 — Cross-project download via unscoped workspace endpoint.** Mitigation: dedicated issue-scoped download endpoint + route (SC005/SC004b); non-member-download negative test (SC012).
- **R5 — my-files N+1 via `asset_url`→`workspace.slug`.** Mitigation: narrow serializer + select_related (SC010/SC003).
- **R6 — Post-merge SC line refs stale / upstream already added the feature.** Mitigation: P0.2 re-baseline + G-0 re-commit gate.
- **R7 — SeaweedFS v4.34 ignores `response-content-disposition`/`-type`.** Mitigation: G-0/G-1 curl spike; if ignored, ResponseContentType-XSS-neutralization degrades to nosniff alone — reinforces the nosniff gate assertion (SC026/SC012).
- **R8 — Presigned URL leakage via Referer / access logs / unbounded GET cost.** Mitigation: `Referrer-Policy` + access-log query-string stripping (SC026), user-scoped throttle (SC009), tight expiry.
- **R9 — React Router v7 route not registered / sidebar hidden by allowlist.** Mitigation: SC022 + SC019; Tier-3 navigates the route.
- **R10 (residual) — file_assets list query indexing.** `created_by`/`workspace` are FK-auto-indexed and the query is single-user-scoped, so no new composite index is needed for v1 (D14); revisit if `file_assets` grows very large or scope expands beyond per-user.

## 9. Decisions Log
- **D1** 2026-06-26 — Plan created by 5-agent investigation quorum; hardened by 3-persona (round 1) then 8-persona + per-finding-verification (round 2) adversarial quorums. Brainstorming skipped (concrete request).
- **D2** — Sync target `upstream/preview` (security fixes are preview-only; fork is network-served); SHA re-confirmed at execution.
- **D3** — Inline view via **server-decided** presigned `disposition` keyed on `INLINE_RENDERABLE` — no caller-controlled disposition param (removes header-injection surface; matches codebase convention). Constant may be env-overridable for back-out.
- **D4** — Explicit Download uses a new **issue-scoped** `IssueAttachmentDownloadEndpoint` (SC005/SC004b), not the unscoped `WorkspaceAssetDownloadEndpoint`.
- **D5** — OQ1 resolved: **v1 Files page lists `ISSUE_ATTACHMENT` only** (smallest IDOR/leak surface). Expansion (pasted/description images) is a follow-up; page copy discloses the scope (SC023/SC025).
- **D6** — Web Tier-1 baseline = type+lint (no vitest in `apps/web`); authorized in G-2/G-3.
- **D7** — Include soft-delete of own uploads; sidebar item in the pinned "Workspace" section; file list uses **SWR** (mirror `members-list.tsx` structure) with added loading/error states.
- **D8** — P0 (substrate + upstream merge) is a **pre-approve human-executed runbook** (§0); this plan covers P1–P3 and `depends-on` the merged SHA.
- **D9** 2026-06-26 — Round-2 quorum (8 personas + 2 verifiers/finding, 92 agents, 5.1M tokens): **APPROVE_WITH_CHANGES**, 0 surviving blockers, 10 MAJOR + 12 MINOR folded; 10 findings rejected on verification. Verdict log `.agents/plan-reviews/2026-06-26-plan-review-quorum.md`.
- **D10** — SC002 dropped from v1 (non-attachment inline view out of scope per D5); tracked as follow-up.
- **D11** — SC026 (s3 ingress security headers) executed as a cross-repo `straventa-k8s-manifests` follow-up, verified out-of-band (G-1 Tier-3 curl); precondition before enabling inline serving.
- **D12** — Soft-delete uses `instance.delete()` / both `is_deleted`+`deleted_at` (default manager keys on `deleted_at`); my-files delete emits the same issue activity + notification as the issue-view delete.
- **D13** — Keep the new issue-scoped `IssueAttachmentDownloadEndpoint` (SC005) over reusing the project-scoped `ProjectAssetDownloadEndpoint`: the View path is issue-scoped, so Download matches it for consistent issue-level authz + a single serializer payload (`project_id`+`issue_id`).
- **D14** — Index decision (from rejected perf findings): no new composite index for v1 — `created_by`/`workspace` FKs are auto-indexed and the query is single-user-scoped; revisit on growth/scope-expansion (R10).

## 10. Plan-review verdict (quorum round 2)
- **Deterministic spec validation:** PASS (3 "partial" notes, all addressed by the folded MAJORs — infra-row tier mapping, per-SC tier inlining, security gate assertions).
- **Verdict:** APPROVE_WITH_CHANGES — 0 BLOCKER (all persona-flagged blockers downgraded/refuted on independent verification), 10 MAJOR + 12 MINOR confirmed and folded above.
- **Rejected (audit trail):** composite-index migration (FKs auto-indexed; single-user query), API version-bump (external consumers use a separate untouched endpoint), `asset_url` N+1 (already mitigated), paginator-COUNT, SC004 literal name, G-2 deferral trigger, P1 sub-wave split, SC001 multi-consumer contract — see verdict log.
- **Recommendation:** apply the folded edits (done), then run `/straventa-plan-approve`. Highest-priority edit was the §4 parallelism SC-number fix (it seeds the approve-time task graph).
