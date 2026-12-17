# Gotchas — email / SMTP

## Plane email fails silently — three swallowed exceptions in a row — 2026-07-17
**Trigger / context:** "Email invitation doesn't work on plane.straventa.com." Invites showed as sent in the UI; nothing was delivered.
**Plan:** manual

### The shape of the failure

Plane's email path swallows *every* error, so a broken SMTP config presents as **success in the UI and silence in the inbox**. Three separate catch-alls stack up:

1. `decrypt_data()` (`apps/api/plane/license/utils/encryption.py`) catches all exceptions and **returns `""`** — a password that fails to decrypt silently becomes an empty string.
2. Django then connects to SMTP with no password and gets rejected.
3. `workspace_invitation` (`apps/api/plane/bgtasks/workspace_invitation_task.py`) catches the `SMTPSenderRefused` and only calls `log_exception`, returning normally.

The invite row is still written and the UI reports success. **The worker log is the only place the truth exists.** Never trust the UI when diagnosing Plane email.

### Where the config actually comes from

`SKIP_ENV_VAR=True` on this instance, so `get_configuration_value()` reads the **`InstanceConfiguration` DB table and ignores env vars entirely**. The env-var defaults in `get_email_configuration()` are dead code here. Corollary: there are **no `EMAIL_*` keys in the `plane-env` secret**, and adding them would change nothing. Fix email config in the DB (or via the admin UI), not the manifest.

### Debug recipe

Resolve the config exactly as the worker sees it — this immediately distinguishes "not configured" from "configured but undecryptable":

```bash
ssh straventa-dev 'kubectl exec -n apps deploy/plane-api -- python -c "
import django,os; os.environ.setdefault(\"DJANGO_SETTINGS_MODULE\",\"plane.settings.production\"); django.setup()
from plane.license.utils.instance_value import get_email_configuration
print(get_email_configuration())"'
```

An `InvalidToken` / "Signature did not match digest" traceback next to a resolved password of `<EMPTY STRING>` is this bug.

### Don't jump to "SECRET_KEY was rotated"

That's the obvious theory and it was **wrong** here. Audit every encrypted row before concluding — decrypt each `InstanceConfiguration` row where `is_encrypted=True` with the current key. In this incident `EMAIL_HOST_PASSWORD` was the *only* undecryptable row; everything else decrypted fine, proving `SECRET_KEY` was intact and that single ciphertext had been written under a *different* key (stale value carried in from another environment — cf. the `staging-*` OpenBao drift noted in `straventa-k8s-manifests/apps/apps/plane.yaml`).

If `SECRET_KEY` really had rotated, *every* encrypted row would fail — that's the discriminating test.

### Fix

Re-encrypt the value with the current `SECRET_KEY` (`encrypt_data()` + `is_encrypted=True` + `save()`), then verify with a decrypt round-trip **and** a real `msg.send()` through the worker. No pod restart needed — config is read from the DB per task. Pipe secrets over **stdin**, never argv, or they land in shell history and the ssh command line.

### Known trap for the next person

The password lives **only** in the Plane DB, not in OpenBao `services/plane`. Restoring the DB from another environment silently reintroduces this exact failure. See `.agents/deferred-followups.md`.
