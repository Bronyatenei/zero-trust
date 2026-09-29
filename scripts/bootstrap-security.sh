#!/usr/bin/env bash
set -euo pipefail

KUBECTL_BIN="${KUBECTL_BIN:-kubectl}"
GHCR_USER="${GHCR_USER:-Bronyatenei}"
GHCR_EMAIL="${GHCR_EMAIL:-none@example.invalid}"
COSIGN_PUBLIC_KEY_FILE="${1:-$HOME/cosign.pub}"

if [[ ! -f "$COSIGN_PUBLIC_KEY_FILE" ]]; then
  echo "Cosign public key not found: $COSIGN_PUBLIC_KEY_FILE" >&2
  exit 1
fi

for command_name in "$KUBECTL_BIN" jq; do
  command -v "$command_name" >/dev/null || {
    echo "Required command not found: $command_name" >&2
    exit 1
  }
done

"$KUBECTL_BIN" create namespace kyverno --dry-run=client -o yaml | "$KUBECTL_BIN" apply -f -
"$KUBECTL_BIN" create namespace zero-trust-demo --dry-run=client -o yaml | "$KUBECTL_BIN" apply -f -

read -rsp "GHCR read:packages token: " GHCR_READ_TOKEN
echo
if [[ -z "$GHCR_READ_TOKEN" ]]; then
  echo "GHCR token is empty" >&2
  exit 1
fi

for namespace in zero-trust-demo kyverno; do
  "$KUBECTL_BIN" -n "$namespace" create secret docker-registry ghcr-pull \
    --docker-server=ghcr.io \
    --docker-username="$GHCR_USER" \
    --docker-password="$GHCR_READ_TOKEN" \
    --docker-email="$GHCR_EMAIL" \
    --dry-run=client -o yaml | "$KUBECTL_BIN" apply -f -
done

unset GHCR_READ_TOKEN

"$KUBECTL_BIN" -n kyverno create secret generic cosign-pub \
  --from-file=cosign.pub="$COSIGN_PUBLIC_KEY_FILE" \
  --dry-run=client -o yaml | "$KUBECTL_BIN" apply -f -

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd -- "$SCRIPT_DIR/.." && pwd)"

"$KUBECTL_BIN" apply -f "$REPO_DIR/k8s/kyverno-rbac.yaml"
"$KUBECTL_BIN" apply -f "$REPO_DIR/policies/kyverno-policies.yaml"

"$KUBECTL_BIN" auth can-i get secret/ghcr-pull \
  --as=system:serviceaccount:kyverno:kyverno-admission-controller \
  -n kyverno

"$KUBECTL_BIN" get clusterpolicies
printf '\nSecurity bootstrap completed.\n'
