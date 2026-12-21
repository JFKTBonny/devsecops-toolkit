#!/usr/bin/env bash
# Run all DevSecOps scans locally from a project root.
# Usage: ./local-scan.sh [image:tag]
set -uo pipefail

IMAGE="${1:-}"
FAILED=0

# Pinned by digest. Update tag and digest together.
GITLEAKS_IMAGE="ghcr.io/gitleaks/gitleaks:v8.30.1@sha256:c00b6bd0aeb3071cbcb79009cb16a60dd9e0a7c60e2be9ab65d25e6bc8abbb7f"
SEMGREP_IMAGE="semgrep/semgrep:1.190.0@sha256:7addb2e70ff1a67e571b3b5ace219c6148b3cb0ba533008a6e1cf5d6ef164402"
TRIVY_IMAGE="aquasec/trivy:0.77.0@sha256:6c905f47039ccead7e05e9c452b9a880e02d5a410d7eb6b70fa71fd9f7f54a36"
CHECKOV_IMAGE="bridgecrew/checkov:3.4.15@sha256:acd111fb24e3d81856817aa2fbd113f39f0d40fcc895fb7670e5421731a053bc"

run() {
  local name="$1"; shift
  printf '\n=== %s ===\n' "$name"
  if "$@"; then
    echo "PASS: $name"
  else
    echo "FAIL: $name"
    FAILED=1
  fi
}

run "Secrets (working tree) - Gitleaks" \
  docker run --rm -v "$PWD:/repo" "$GITLEAKS_IMAGE" dir /repo

# Also finds secrets that were committed and later deleted
if [ -d .git ]; then
  run "Secrets (git history) - Gitleaks" \
    docker run --rm -v "$PWD:/repo" "$GITLEAKS_IMAGE" git /repo
fi

run "SAST - Semgrep" \
  docker run --rm -v "$PWD:/src" -w /src "$SEMGREP_IMAGE" \
  semgrep scan --metrics=off --error --config p/owasp-top-ten

run "Dependencies - Trivy" \
  docker run --rm -v "$PWD:/src" -w /src -v trivy-cache:/root/.cache/trivy "$TRIVY_IMAGE" \
  fs --scanners vuln --severity HIGH,CRITICAL --exit-code 1 --ignore-unfixed /src

run "IaC - Checkov" \
  docker run --rm -v "$PWD:/src" "$CHECKOV_IMAGE" -d /src --compact --quiet

if [ -n "$IMAGE" ]; then
  run "Image - Trivy" \
    docker run --rm -v /var/run/docker.sock:/var/run/docker.sock \
    -v "$PWD:/src" -w /src \
    -v trivy-cache:/root/.cache/trivy "$TRIVY_IMAGE" \
    image --severity HIGH,CRITICAL --exit-code 1 --ignore-unfixed "$IMAGE"
fi

echo
if [ "$FAILED" -eq 0 ]; then
  echo "All scans passed"
else
  echo "One or more scans failed"
  exit 1
fi
