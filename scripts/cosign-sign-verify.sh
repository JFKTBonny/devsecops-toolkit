#!/usr/bin/env bash
# Sign and verify a container image with Cosign (keyless, GitHub OIDC).
# Run it inside GitHub Actions with `id-token: write`: verification expects the
# signer to be a workflow in YOUR_ORG, so signing from a laptop will not verify.
# Usage: ./cosign-sign-verify.sh registry.example.com/myapp@sha256:<digest> YOUR_ORG
set -euo pipefail

[ $# -eq 2 ] || { echo "Usage: $0 <image@sha256:digest> <github-org>"; exit 1; }
IMAGE_REF="$1"
ORG="$2"

# Tags can be moved after signing, so only accept a digest
[[ "$IMAGE_REF" =~ @sha256:[0-9a-f]{64}$ ]] || { echo "Image must be referenced by digest: $IMAGE_REF"; exit 1; }

cosign sign --yes "$IMAGE_REF"

cosign verify "$IMAGE_REF" \
  --certificate-identity-regexp "^https://github\.com/${ORG}/" \
  --certificate-oidc-issuer https://token.actions.githubusercontent.com
