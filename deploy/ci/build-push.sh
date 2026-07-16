#!/bin/sh
# Build and push a Straventa Plane-fork image with kaniko, using basic-auth
# from HARBOR_USER + HARBOR_PASSWORD.
#
# Usage: SOURCE_COMMIT=<full-sha> sh deploy/ci/build-push.sh <dockerfile> <context-dir> <repo-path> <tag> [extra kaniko flags...]
#   <dockerfile>   path to the Dockerfile, RELATIVE TO <context-dir>
#   <context-dir>  absolute build-context dir (e.g. /drone/src or /drone/src/apps/api)
#   <repo-path>    Harbor repo path (e.g. straventa/plane-web)
#   <tag>          image tag (e.g. the short commit SHA)
#
# Required env:
#   SOURCE_COMMIT  FULL git SHA of the tree being built. Passed to the build as
#                  --build-arg SOURCE_COMMIT, which each Dockerfile bakes into
#                  the OCI org.opencontainers.image.revision label (and, for the
#                  Node apps, into the client bundle for the AGPL §13 footer
#                  link). See DD-2026-07-16-d18-agpl-audit: without it the
#                  deployed commit is unestablishable.
# Resulting image: harbor.straventa.com/<repo-path>:<tag> (pullable via the
# public hostname; pushed via the in-cluster service — see below).
#
# === Why we push to the in-cluster service, not harbor.straventa.com ===
# harbor.straventa.com is fronted by Cloudflare, whose edge enforces a 100 MB
# request-body cap (Free/Pro zones). kaniko uploads each image layer in a
# single PATCH/PUT; plane-space's Node base layer exceeds 100 MB, so the push
# is rejected with `413 Payload Too Large` (the page footer reads "cloudflare").
# This fires even from inside the cluster because harbor.straventa.com resolves
# to the Cloudflare edge regardless of where the client runs.
#
# The Drone pipeline is `type: kubernetes`, i.e. these kaniko pods run INSIDE
# the k3s cluster, so we push straight to Harbor's ClusterIP service over plain
# HTTP and never touch Cloudflare. Harbor stores the artifact under the same
# project/repo (straventa/plane-*), so it remains pullable as
# harbor.straventa.com/straventa/plane-*:<tag> (pulls are GETs — the 100 MB cap
# is on request bodies only). The auth token realm advertised by Harbor still
# points at https://harbor.straventa.com/service/token (a small GET via
# Cloudflare), so HARBOR_USER/HARBOR_PASSWORD must remain valid there too.
#
# No layer cache: kept deliberately simple/self-contained. Builds run cold;
# add --cache / --cache-repo later if build time becomes a problem.
set -eu

DOCKERFILE="$1"
CONTEXT="$2"
REPO_PATH="$3"
TAG="$4"
shift 4

if [ -z "${HARBOR_USER:-}" ] || [ -z "${HARBOR_PASSWORD:-}" ]; then
  echo "HARBOR_USER and HARBOR_PASSWORD must be set" >&2
  exit 1
fi

# AGPL §13 / D18: refuse to build an image whose source commit cannot be named.
# The Dockerfiles also guard this, but failing here avoids paying for a kaniko
# pod that is doomed to exit non-zero, and keeps the check on the push path.
if [ -z "${SOURCE_COMMIT:-}" ]; then
  echo "ERROR: SOURCE_COMMIT is unset or empty." >&2
  echo "       Refusing to build/push an image whose source commit cannot be named." >&2
  echo "       Export SOURCE_COMMIT=<full git sha> (Drone: \${DRONE_COMMIT_SHA})." >&2
  exit 1
fi

# In-cluster Harbor endpoint (nginx ClusterIP, plain HTTP). Matches the target
# the Harbor Cloudflare-tunnel routes to (platform/cloudflared-harbor.yaml:
# http://harbor.harbor.svc.cluster.local:80). Overridable for other clusters.
PUSH_REGISTRY="${HARBOR_PUSH_REGISTRY:-harbor.harbor.svc.cluster.local}"
PUBLIC_REGISTRY="harbor.straventa.com"

mkdir -p /kaniko/.docker
AUTH=$(printf '%s:%s' "$HARBOR_USER" "$HARBOR_PASSWORD" | base64 | tr -d '\n')
# Credentials for both the in-cluster push host and the public token realm /
# any base images pulled from harbor.straventa.com.
printf '{"auths":{"%s":{"auth":"%s"},"%s":{"auth":"%s"}}}' \
  "$PUSH_REGISTRY" "$AUTH" "$PUBLIC_REGISTRY" "$AUTH" > /kaniko/.docker/config.json

DEST="$PUSH_REGISTRY/$REPO_PATH:$TAG"
echo "Kaniko build: dockerfile=$DOCKERFILE context=$CONTEXT -> $DEST"
echo "  (pullable as $PUBLIC_REGISTRY/$REPO_PATH:$TAG)"

# --insecure-registry: talk plain HTTP to the in-cluster service only (it has
#   no TLS; TLS is terminated at the edge). Base-image pulls from public
#   registries still use HTTPS.
# --snapshot-mode=time (mtime-based) keeps the snapshot pass off the
#   memory-heavy content-hash path — the Node monorepo layers are large and
#   OOM `redo` on the shared kube runner.
exec /kaniko/executor \
  --context="dir://$CONTEXT" \
  --dockerfile="$DOCKERFILE" \
  --destination="$DEST" \
  --build-arg "SOURCE_COMMIT=$SOURCE_COMMIT" \
  --insecure-registry="$PUSH_REGISTRY" \
  --snapshot-mode=time \
  --verbosity=info \
  "$@"
