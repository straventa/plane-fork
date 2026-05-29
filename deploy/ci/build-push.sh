#!/bin/sh
# Build and push a Straventa Plane-fork image with kaniko to harbor.straventa.com,
# using basic-auth from HARBOR_USER + HARBOR_PASSWORD.
#
# Usage: sh deploy/ci/build-push.sh <dockerfile> <context-dir> <repo-path> <tag> [extra kaniko flags...]
#   <dockerfile>   path to the Dockerfile, RELATIVE TO <context-dir>
#   <context-dir>  absolute build-context dir (e.g. /drone/src or /drone/src/apps/api)
#   <repo-path>    Harbor repo path (e.g. straventa/plane-web)
#   <tag>          image tag (e.g. the short commit SHA)
# Resulting image: harbor.straventa.com/<repo-path>:<tag>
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

mkdir -p /kaniko/.docker
AUTH=$(printf '%s:%s' "$HARBOR_USER" "$HARBOR_PASSWORD" | base64 | tr -d '\n')
printf '{"auths":{"harbor.straventa.com":{"auth":"%s"}}}' "$AUTH" > /kaniko/.docker/config.json

DEST="harbor.straventa.com/$REPO_PATH:$TAG"
echo "Kaniko build: dockerfile=$DOCKERFILE context=$CONTEXT -> $DEST"

# --snapshot-mode=time (mtime-based) keeps the snapshot pass off the memory-heavy
# content-hash path — the Node monorepo layers are large and OOM `redo` on the
# shared kube runner.
exec /kaniko/executor \
  --context="dir://$CONTEXT" \
  --dockerfile="$DOCKERFILE" \
  --destination="$DEST" \
  --snapshot-mode=time \
  --verbosity=info \
  "$@"
