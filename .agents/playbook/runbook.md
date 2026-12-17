# Runbook — plane-fork

## Reaching the live plane.straventa.com cluster — 2026-07-17
**Trigger / context:** Debugging live invitation email; first instinct (local `kubectl`) silently pointed at the wrong cluster.
**Plan:** manual

### Local kubectl is NOT prod

`kubectl config current-context` on the workstation is **`orbstack`** — a local cluster with no Plane pods. There is no prod context configured locally, so a bare `kubectl get pods -n apps` returns nothing and looks like "Plane isn't deployed" rather than "you're on the wrong cluster."

Prod is reached **only** through the jump host:

```bash
ssh straventa-dev 'kubectl get pods -n apps | grep plane'
```

Deployments in namespace `apps`: `plane-api`, `plane-worker`, `plane-beat`, `plane-web`, `plane-space`, `plane-admin`, `plane-live`.

### Django shell against live Plane

`deploy/plane-api` and `deploy/plane-worker` both carry the full Django app. Use `plane-worker` when reproducing background-task behaviour (email, exports) so you exercise the same process the task really runs in:

```bash
ssh straventa-dev 'kubectl exec -n apps deploy/plane-api -- python -c "
import django,os; os.environ.setdefault(\"DJANGO_SETTINGS_MODULE\",\"plane.settings.production\"); django.setup()
<your code>"'
```

Add `logging.disable(logging.ERROR)` to suppress Plane's JSON exception spam when you only want your own output — but **read the tracebacks first**, since Plane swallows errors and the log is often the only signal (see `gotchas-email.md`).

To pass a secret in, pipe it over **stdin** and use `kubectl exec -i` — never argv:

```bash
printf '%s' "$SECRET" | ssh straventa-dev 'kubectl exec -i -n apps deploy/plane-api -- python -c "
import sys; val = sys.stdin.read().strip()
..."'
```

### Config lives in the DB, not the manifest

Instance settings (email, auth providers) are read from the `InstanceConfiguration` table because `SKIP_ENV_VAR=True`; env vars in `plane-env` are ignored for those keys. Changing `plane.yaml` will not affect them. Changes take effect immediately — **no pod restart required**.
