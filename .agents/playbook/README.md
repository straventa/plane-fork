# Playbook — plane-fork

On-demand reference for the Straventa Plane fork. Load a topic when it's relevant; nothing here is auto-loaded.

| Topic | Summary | Entries | Updated |
| ----- | ------- | ------- | ------- |
| [runbook](runbook.md) | Reaching the live cluster (via `ssh straventa-dev`, not local kubectl) + Django shell against prod | 1 | 2026-07-17 |
| [gotchas-email](gotchas-email.md) | Plane's email path swallows every error — silent-failure diagnosis, config-source rules | 1 | 2026-07-17 |
| [gotchas-ci-deploy](gotchas-ci-deploy.md) | CI/deploy-lane landmines — bare `migrate --check` cannot tell pending migrations from an unreachable DB (use `--check --plan`); a render proof run before the last image consumer verifies a count that is about to change; HMAC positive control must not read the secret into `ssh` argv; a missing `plan-score.sh` reads as a silent pass | 1 | 2026-07-31 |
