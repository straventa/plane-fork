#!/usr/bin/env bash
# External verifier for the Straventa rebrand-completeness goal.
# Authored by the autonomous conductor as the falsifiable gate.
# PASS only when no user-facing Plane brand leaks remain in SHIPPING source,
# the AGPL source offer is present, CI brand-lint exists, and the remote is set.
set -uo pipefail
cd "$(git rev-parse --show-toplevel)" || exit 1

fail() { echo "VERIFIER: FAIL: $1"; exit 1; }

# Paths that legitimately keep Plane strings: test fixtures, lockfile, this tool,
# upstream-tracking docs, and the demo-seed CDN (Plane's public asset host).
EXCLUDES='--glob=:!apps/api/plane/tests/** --glob=:!pnpm-lock.yaml --glob=:!.agents/** --glob=:!**/AGENTS-UPSTREAM.md'

# 1. No brand-leak tokens in shipping source (allow media.docs.plane.so seed CDN).
LEAKS=$(git grep -nI -E "plane\.so|planepowers|plane\.sh/|github\.com/makeplane" -- \
  apps packages 2>/dev/null \
  | grep -vE "apps/api/plane/tests/" \
  | grep -vE "media\.docs\.plane\.so" )
if [ -n "$LEAKS" ]; then
  echo "$LEAKS" | head -40
  fail "$(echo "$LEAKS" | wc -l | tr -d ' ') brand-leak line(s) remain in shipping source"
fi

# 2. AGPL source offer must be present somewhere shippable.
git grep -qI "github.com/straventa/plane-fork" -- apps packages 2>/dev/null \
  || fail "AGPL source offer (github.com/straventa/plane-fork) not found in app source"

# 3. CI brand-lint workflow must exist.
test -f .github/workflows/brand-lint.yml \
  || fail "CI brand-lint workflow (.github/workflows/brand-lint.yml) missing"

# 4. Straventa remote must be configured.
git remote get-url straventa >/dev/null 2>&1 \
  || fail "git remote 'straventa' not configured"

# 5. README must be rebranded (no 'Meet Plane', has Straventa).
grep -qi "straventa" README.md || fail "README.md not rebranded to Straventa"
grep -qi "Meet \[Plane\]" README.md && fail "README.md still contains 'Meet [Plane]'"

# 6. ToS/privacy must not point at Plane's legal pages.
git grep -qI "plane.so/legals" -- apps 2>/dev/null \
  && fail "ToS/Privacy still link to plane.so/legals"

echo "VERIFIER: PASS"
