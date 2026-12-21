#!/usr/bin/env bash
# Scaffold every stack and check that the result is complete and passes Checkov.
# Usage: ./tests/test-new-project.sh   (requires Docker)
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
CHECKOV_IMAGE="$(sed -n 's/^CHECKOV_IMAGE="\(.*\)"$/\1/p' "$ROOT/scripts/local-scan.sh")"

fail() { echo "FAIL: $*"; exit 1; }

for stack in java-spring node python dotnet; do
  "$ROOT/scripts/new-project.sh" "$stack" "$WORK/$stack" >/dev/null
  for f in Jenkinsfile Dockerfile .dockerignore .semgrepignore .trivyignore \
           .pre-commit-config.yaml .github/workflows/devsecops.yml k8s/deployment.yaml; do
    [ -f "$WORK/$stack/$f" ] || fail "$stack is missing $f"
  done
done

grep -qx '\*\*/bin' "$WORK/dotnet/.dockerignore" || fail "dotnet must ignore bin/"
! grep -q 'bin' "$WORK/node/.dockerignore" || fail "node must keep bin/"

# Existing files are never overwritten
echo mine > "$WORK/node/Dockerfile"
"$ROOT/scripts/new-project.sh" node "$WORK/node" >/dev/null
[ "$(cat "$WORK/node/Dockerfile")" = mine ] || fail "existing file was overwritten"
cp "$ROOT/templates/node/Dockerfile" "$WORK/node/Dockerfile"

! "$ROOT/scripts/new-project.sh" common "$WORK/common" >/dev/null 2>&1 || fail "accepted an invalid stack"

docker run --rm -v "$WORK:/src" "$CHECKOV_IMAGE" -d /src --compact --quiet

echo "PASS"
