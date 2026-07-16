#!/usr/bin/env bash
# =============================================================================
# EMERGENCY / LOCAL fallback builder for the 4 Straventa Plane-fork images.
#
# THIS IS NOT THE DEPLOY PATH. The canonical, commit-traceable build is the
# Drone pipeline (.drone.yml on drone.straventa.com): on every push to main it
# builds with kaniko and pushes SHA-tagged images to harbor.straventa.com/
# straventa/plane-*, from which the rollout is driven. Use this script only when
# CI is unavailable and an image must be produced by hand.
#
# svN RETIRED (D18, 2026-07-16): the old hand-run `v1.3.0-svN` tags carried no
# commit and no OCI label, so the deployed commit was unestablishable and the
# AGPL-3.0 §13 source offer could not track it (DD-2026-07-16-d18-agpl-audit).
# This script now tags images with the SHORT GIT SHA — the SAME scheme CI uses —
# and refuses to run against a tree whose commit it cannot name. It will not
# mint another drifting svN tag.
# =============================================================================
set -uo pipefail

# Resolve the repo root from this script's own location — do NOT hardcode a
# path (the previous hardcoded `internal/straventa-platform/plane-fork` was
# already stale after the platform/ rename).
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PLF="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$PLF" || exit 1

# CI pushes to the `straventa/` Harbor project (see deploy/ci/build-push.sh and
# the k8s image: lines). Match it so hand-built images are interchangeable with
# CI ones — NOT the old `library/` project the svN tags lived under.
REG="harbor.straventa.com/straventa"
LOG="/tmp/sv-build"
STATUS="$LOG/status.txt"
mkdir -p "$LOG"; : > "$STATUS"

# AGPL §13 / D18: name the commit or refuse to build.
SOURCE_COMMIT="$(git rev-parse HEAD 2>/dev/null || true)"
if [ -z "$SOURCE_COMMIT" ]; then
  echo "ERROR: could not resolve git HEAD; refusing to build an unnamed image." >&2
  exit 1
fi
if ! git diff --quiet || ! git diff --cached --quiet; then
  echo "ERROR: working tree is dirty. Commit or stash first — an image built" >&2
  echo "       from an uncommitted tree cannot be honestly labelled with a commit." >&2
  exit 1
fi
SHORT_SHA="${SOURCE_COMMIT:0:7}"
echo "Building at commit $SOURCE_COMMIT (tag: $SHORT_SHA)"

build() {
  local name="$1" dockerfile="$2" context="$3" repo="$4"
  local tag="$repo:$SHORT_SHA"
  echo "=== BUILD START $name -> $REG/$tag ($(date -u +%H:%M:%SZ)) ==="
  if docker buildx build --platform linux/amd64 \
       --build-arg "SOURCE_COMMIT=$SOURCE_COMMIT" \
       -f "$dockerfile" -t "$REG/$tag" --push "$context" > "$LOG/$name.log" 2>&1; then
    echo "$name OK $tag" >> "$STATUS"
    echo "=== BUILD OK $name -> $REG/$tag ==="
  else
    echo "$name FAIL $tag" >> "$STATUS"
    echo "=== BUILD FAIL $name (last 25 log lines) ==="
    tail -25 "$LOG/$name.log"
  fi
}

# name        dockerfile                       context        repo
build backend apps/api/Dockerfile.api          ./apps/api     plane-backend
build web     apps/web/Dockerfile.web          .              plane-web
build space   apps/space/Dockerfile.space      .              plane-space
build admin   apps/admin/Dockerfile.admin      .              plane-admin

echo "=== ALL_BUILDS_DONE ==="
echo "--- status summary ---"
cat "$STATUS"
