# Gotchas — plane-fork CI / deploy lane

## `migrate --check` cannot distinguish pending migrations from an unreachable DB — 2026-07-28
**Trigger / context:** `/straventa-plan-review` quorum on `2026-07-27-plane-fork-ci-deploy-lane`.
**Plan:** `2026-07-27-plane-fork-ci-deploy-lane`

Django's bare `manage.py migrate --check` prints nothing and exits **1** identically for
"there are pending migrations" and "the database is unreachable". A gate built on it reports
"pending migrations" for a three-second Postgres blip.

Use `migrate --check --plan`: it prints the plan, so the two cases are distinguishable in the
gate's own log.

**Same review, same shape — a fifth consumer nobody counted.** Task 8's `plane-migrate-check`
Job is a fifth `plane-backend` image consumer, so the render proof's `EXPECT_IMAGE` constant
had to move 7 → 8 (and `WEB_URL` 8 → 9). A render proof that runs before the last consumer
lands verifies a count that is about to change; run it *after* the final consumer, or the
first real push is what discovers the miscount.

**And:** an HMAC positive control that reads the secret on the host into
`openssl -hmac "$H"` in `ssh` argv leaks it to the process table. Inject via `secretKeyRef`
into an ephemeral pod instead. (Regression of blocker B7.)

**Plan-review note:** `~/.agents/straventa/lib/plan-score.sh` was absent, so the `plan_score`
check did not run. A missing scorer reads as a silent pass in the verdict block — check for
the file, don't trust the absence of a complaint.
