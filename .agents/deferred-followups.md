# Deferred follow-ups — plane-fork

## `EMAIL_HOST_PASSWORD` exists only in the Plane DB, not in OpenBao — 2026-07-17
**Trigger:** Invitation-email outage on plane.straventa.com (root cause: undecryptable `EMAIL_HOST_PASSWORD` ciphertext written under a foreign `SECRET_KEY`).
**Status:** OPEN — fix applied, root condition not eliminated.

The Resend SMTP password now lives **only** in the `InstanceConfiguration` table, encrypted under this instance's `SECRET_KEY`. It is **not** in OpenBao `services/plane`. Because `SKIP_ENV_VAR=True` makes the DB authoritative over env, restoring the Plane DB from another environment silently reintroduces the original outage: empty password → `SMTPSenderRefused` → exception swallowed → UI still reports invites as sent.

**Trigger to address:** before any Plane DB restore/clone, or next time OpenBao `services/plane` is touched (it still holds `staging-*` URL drift that `plane.yaml` overrides by hand — same cleanup).

**Done when:** the SMTP password is sourced from OpenBao, and the recovery path is a documented re-seed rather than a manual re-encrypt.

**Related:** `.agents/playbook/gotchas-email.md`, `straventa-k8s-manifests/apps/apps/plane.yaml` (the `2026-07-16` staging-drift override comments).

---

## Rotate the exposed Resend API key — 2026-07-17
**Trigger:** The live Resend key was pasted in plaintext into a chat session, so it exists in the transcript, session logs, and the context-mode index.
**Status:** OPEN — pending founder action.

Rotate in Resend, then re-apply per the fix recipe in `.agents/playbook/gotchas-email.md` (pipe over stdin, verify with decrypt round-trip + live `msg.send()`). Fold into the OpenBao item above so the new key is seeded from Vault rather than hand-written to the DB.
