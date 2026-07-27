# Agent Development Guide

## Commands

- `pnpm dev` - Start all dev servers (web:3000, admin:3001)
- `pnpm build` - Build all packages and apps
- `pnpm check` - Run all checks (format, lint, types)
- `pnpm check:lint` - OxLint across all packages
- `pnpm check:types` - TypeScript type checking
- `pnpm fix` - Auto-fix format and lint issues
- `pnpm turbo run <command> --filter=<package>` - Target specific package/app
- `pnpm --filter=@plane/ui storybook` - Start Storybook on port 6006

## Code Style

- **Imports**: Use `workspace:*` for internal packages, `catalog:` for external deps
- **TypeScript**: Strict mode enabled, all files must be typed
- **Formatting**: oxfmt, run `pnpm fix:format`
- **Linting**: OxLint with shared `.oxlintrc.json` config
- **Naming**: camelCase for variables/functions, PascalCase for components/types
- **Error Handling**: Use try-catch with proper error types, log errors appropriately
- **State Management**: MobX stores in `packages/shared-state`, reactive patterns
- **Testing**: All features require unit tests, use existing test framework per package
- **Components**: Build in `@plane/ui` with Storybook for isolated development

> Note: internal packages keep the upstream `@plane/*` npm scope (e.g. `@plane/ui`). That scope is an internal module namespace only — it never reaches users — so it is intentionally NOT rebranded. User-facing branding lives in `packages/constants/src/endpoints.ts` (`WEBSITE_URL`, `SUPPORT_EMAIL`, marketing links), overridable via `VITE_WEBSITE_URL` / `VITE_SUPPORT_EMAIL` env vars.

## Branding & licensing (this is a fork)

This repo is a fork of [Plane](https://github.com/makeplane/plane) (AGPL-3.0). Rules to keep it clean:

- **Do not reintroduce Plane branding** in user-facing surfaces. CI enforces this via `.github/workflows/brand-lint.yml` (mirror: `scripts/verify-rebrand.sh`), which fails on `plane.so` / `planepowers` / `plane.sh` / `github.com/makeplane` in `apps/` and `packages/` (test fixtures + `media.docs.plane.so` seed CDN are allowlisted).
- **Preserve copyright/license notices.** AGPL forbids stripping them. `COPYRIGHT.txt`, `LICENSE.txt`, and per-file SPDX headers stay. Removing the Plane *trademark* (name/logo) is allowed and required; removing the *copyright* is not.
- **No proprietary files.** Upstream ships a small number of files under a `LicenseRef-Plane-Commercial` license. These must NOT be published in this public fork — reimplement clean-room under AGPL instead (as was done for `apps/api/plane/utils/email.py`). Detect with: `git grep -lI "LicenseRef-Plane-Commercial"` (should return nothing).
- **AGPL §13 source offer.** Because we serve this over a network, the corresponding source is offered to users via the auth-screen footer link to `https://github.com/straventa/plane-fork`. Keep that link working.

## Upstream sync

- Remotes: `straventa` = our public fork (`git@github.com:straventa/plane-fork.git`); `upstream` = `https://github.com/makeplane/plane.git`.
- Pull upstream security/feature fixes on a regular cadence:
  ```bash
  git fetch upstream
  git checkout -b sync/upstream-<date>
  git merge upstream/preview        # upstream's integration branch
  # resolve conflicts (branding edits are localized to the files in verify-rebrand.sh)
  bash scripts/verify-rebrand.sh   # must print VERIFIER: PASS before merging
  git grep -lI "LicenseRef-Plane-Commercial"  # must be empty — reimplement any new proprietary file
  ```
- Branding edits are deliberately concentrated (constants + a handful of components/templates) to keep these merges low-conflict.

## Open rebrand follow-ups (non-blocking)

Leftover completeness items from the rebrand (distilled 2026-06-13 from the autonomous rebrand run; the original recap was archived with the `.agents` snapshot). None block shipping; address when the corresponding Straventa surface goes live.

- **Docs/Help/Legal menu links were REMOVED, not repointed.** The help/docs/forum/changelog and ToS/Privacy menu items were deleted (users no longer pointed at Plane's pages). When straventa.com docs/legal pages exist, re-add them via `packages/constants/src/endpoints.ts`.
- **Demo-seed images still load from `media.docs.plane.so`** (allowlisted in the brand-lint verifier — seed data only). Host our own CDN copies if desired.
- **Pricing/upgrade UI points to `straventa.com/*`** (domain-swapped, not removed) and may 404. Consider hiding the upgrade surface entirely for an internal self-hosted fork.
- **Verify logo assets are Straventa artwork** — `plane-lockup-light.svg` (referenced by Storybook) and the logo-spinner SVGs were not confirmed re-arted.

## Straventa strict-mode substrate

Opt-in blocks so `/straventa-plan`, `/straventa-plan-approve`, and `/straventa-tdd` can run in strict mode against this fork.

    stack: [python, typescript]

    test_commands:
      tier1: "cd apps/api && pytest -m unit && cd ../.. && pnpm check:types && pnpm check:lint"
      tier2: "cd apps/api && pytest -m 'contract or smoke'   # MUST target the isolated stack (deploy/docker-compose.test.yml), never the dev stack"
      tier3: "pnpm exec playwright test   # Tier-3 manual/walkthrough against a running isolated stack"

    substrate_ready: true

> Pending substrate follow-ups (tracked in `.agents/plans/2026-06-26-plane-upstream-sync-and-file-management.md` G-0.0):
> - Register the verify-wave `PreToolUse` hook in `plane-fork/.claude/settings.json` (evidence-bound TaskUpdate enforcement is NOT active until this exists).
> - Create `deploy/docker-compose.test.yml` + Makefile `test-stack-*` / `test-integration-isolated` targets (isolated Postgres + Valkey + SeaweedFS). Until then Tier-2 has no isolated stack to run against.

last-reviewed: 2026-06-26
