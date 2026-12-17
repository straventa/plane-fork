# Plan-review verdict — plane-upstream-sync-and-file-management

- **date:** 2026-06-26
- **plan:** `.agents/plans/2026-06-26-plane-upstream-sync-and-file-management.md`
- **method:** `/workflows` quorum (run `wf_ffaa129f-bf5`) — deterministic spec validation ∥ 8-persona adversarial review → per-finding verification (2 diverse lenses: code-truth + plan-text) → architect synthesis. 92 agents, 893 tool calls, 5.09M tokens, ~29 min.
- **VERDICT: APPROVE_WITH_CHANGES** — 0 BLOCKER (surviving), 10 MAJOR, 12 MINOR. All folded into the plan (round 2). Deterministic validation: **PASS** (3 "partial" notes, all covered by folded MAJORs).

## Persona raw verdicts
architecture A-W-C (6) · security A-W-C (5) · backend-django BLOCK (5) · frontend-spa A-W-C (4) · performance BLOCK (5) · process A-W-C (4) · api-contract A-W-C (6) · completeness BLOCK (6). Every persona-flagged BLOCKER was downgraded or refuted on independent verification — **no BLOCKER survives**.

## Confirmed findings (folded) — 10 MAJOR
1. **SC006 soft-delete sets wrong field** — `is_deleted` alone is a no-op (default manager keys on `deleted_at`); delete silently fails, file stays listed/downloadable. → soft-delete via `instance.delete()`/both fields + post-delete absent+404 test.
2. **SC010 serializer omits `project_id`/`issue_id`** — frontend can't build issue-scoped View/Download URLs (pulls toward the forbidden unscoped endpoint). → add both IDs.
3. **SC002 over-expands inline change** beyond v1 ISSUE_ATTACHMENT scope onto shared description/comment/page endpoints (re-expands XSS blast radius). → dropped from v1 (D10).
4. **SC026 security headers are cross-repo with no gate** — breaks census completeness + no header verification. → carved out as cross-repo follow-up (D11) + G-1 Tier-3 curl assertion + dedicated CSP middleware.
5. **No spoofed-bytes XSS negative test** — inline decision keys on client-declared type; bytes never inspected. → SC012 spoofed-bytes (png+txt) + `ResponseContentType==declared` + nosniff assertions.
6. **Missing negative authz tests** — no cross-user DELETE denial, no non-project-member download denial. → added to SC012.
7. **SC005 download endpoint had no URL route** — unreachable as specified. → added SC004b route (issue-scoped, uuid params, collision-safe name).
8. **my-files delete omits activity/audit-log + notification** every existing delete path emits. → SC006 emits `attachment.activity.deleted` + notification.
9. **§4 parallelism cited wrong SC numbers** (P1/P2 IDs labeled as P3) — would corrupt the approve-time task graph. → rewritten: P3 = SC018–SC022, SC024–SC025 (P2-independent), SC023 depends on P2.
10. **Files page omits loading/error states; G-3 tests no error path** (`members-list.tsx` reuse has none → infinite spinner on 403/429). → SC023 loading/error/retry + G-3 error-path test.

## Confirmed findings (folded) — 12 MINOR
11. Census re-baseline not gated before approve → G-0 precondition added.
12. SC013 "approval-blocking" vs P1-deliverable contradiction → reworded "G-1-gate-blocking".
13. SC005 reuse of project-scoped `ProjectAssetDownloadEndpoint` not evaluated → justified in D13.
14. Presigned access-log query-string stripping unowned → assigned to SC026.
15. SC009 throttle underspecified (`AssetRateThrottle` no-ops without `asset_id`) → concrete user-keyed class + rate + 429 test.
16. my-files DELETE not constrained to `entity_type=ISSUE_ATTACHMENT` → added to re-filter.
17. Pagination contract underspecified → `self.paginate()`/OffsetPaginator + per_page + envelope (SC003/SC024/SC023).
18. SC004 `/<pk>/` missing `<uuid:>` converter → fixed.
19. i18n key split (en/core.ts vs translations.ts ×18) not called out → SC025 explicit locations.
20. Attachment row nests button-in-button → SC014 sibling-refactor.
21. No rollback/back-out documented → §0 back-out note + optional env-overridable constant.
22. D5 narrows "view all uploads" with no user disclosure → SC023/SC025 scope copy to "work-item attachments".

## Rejected on verification (audit trail) — 10
- SC001 multi-consumer disposition contract change (split vote; space has its own endpoint, public API untouched, flip is the intended feature).
- Composite-index migration "BLOCKER" (both verifiers INVALID — `created_by`/`workspace` are FK auto-indexed; single-user-scoped query; EXPLAIN test would be flaky). Recorded as decision D14/residual R10.
- DB-index decision "MAJOR" (same refuted premise).
- OffsetPaginator 3-query/2-COUNT perf (self-defeating; only one COUNT unbounded; `.only('id')` is a COUNT no-op).
- IssueAttachmentV2Endpoint version-bump/deprecation (external consumers use a separate untouched endpoint; change is the intentional feature).
- SC004 "lacks literal name string" (already mandates unique name=; over-specification).
- G-2 Tier-2 deferral "no trigger" (already names phase+tier+rationale; authorized).
- P1 13-row single wave split (wrong risk model: `--max-fix-attempts` is per-tier post-implementation; approve serializes same-file tasks).
- asset_url N+1 (already mitigated by SC003 select_related + SC010 narrow serializer).
- SC009/throttle duplicate variants (merged into the single confirmed throttle MINOR).

## Residual risks (carried in plan §8)
Index decision unrecorded→now D14/R10 · SC026 cross-repo verified out-of-band · SeaweedFS may ignore response-content overrides (R7) · post-merge re-baseline may move SC rows · frontend loading/error + nested-element issues only caught at Tier-3 (no web Tier-1 runner).

## Gate status for `/straventa-plan-approve`
Validation cache: **PASS** (see `2026-06-26-plane-upstream-sync-and-file-management.validated.json`). Approve may skip re-validation. Prerequisite: execute §0 (P0 substrate + upstream merge) and commit before approve.
