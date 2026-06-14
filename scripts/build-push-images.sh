#!/usr/bin/env bash
# Build + push the 4 rebranded Straventa/Plane images for linux/amd64 to Harbor.
# Sequential (shared monorepo layer cache; avoids thrashing under QEMU emulation).
set -uo pipefail
PLF="/Users/henseljahja/Project/straventa/internal/straventa-platform/plane-fork"
REG="harbor.straventa.com/library"
LOG="/tmp/sv-build"
STATUS="$LOG/status.txt"
mkdir -p "$LOG"; : > "$STATUS"
cd "$PLF" || exit 1

build() {
  local name="$1" dockerfile="$2" context="$3" tag="$4"
  echo "=== BUILD START $name -> $REG/$tag ($(date -u +%H:%M:%SZ)) ==="
  if docker buildx build --platform linux/amd64 \
       -f "$dockerfile" -t "$REG/$tag" --push "$context" > "$LOG/$name.log" 2>&1; then
    echo "$name OK $tag" >> "$STATUS"
    echo "=== BUILD OK $name -> $REG/$tag ==="
  else
    echo "$name FAIL $tag" >> "$STATUS"
    echo "=== BUILD FAIL $name (last 25 log lines) ==="
    tail -25 "$LOG/$name.log"
  fi
}

# name        dockerfile                       context        tag
build backend apps/api/Dockerfile.api          ./apps/api     plane-backend:v1.3.0-sv3
build web     apps/web/Dockerfile.web          .              plane-web:v1.3.0-sv7
build space   apps/space/Dockerfile.space      .              plane-space:v1.3.0-sv6
build admin   apps/admin/Dockerfile.admin      .              plane-admin:v1.3.0-sv6

echo "=== ALL_BUILDS_DONE ==="
echo "--- status summary ---"
cat "$STATUS"
