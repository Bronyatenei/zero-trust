#!/usr/bin/env bash
set -euo pipefail

NS=zero-trust-v2
GHCR_USER="${GHCR_USER:-Bronyatenei}"
GHCR_EMAIL="${GHCR_EMAIL:-none@example.invalid}"

kubectl create namespace "$NS" --dry-run=client -o yaml | kubectl apply -f -

if kubectl -n "$NS" get secret ghcr-pull >/dev/null 2>&1; then
  echo "Reusing existing $NS/ghcr-pull secret"
else
  GHCR_READ_TOKEN="${GHCR_READ_TOKEN:-${GHCR_PULL_TOKEN:-}}"
  if [[ -z "$GHCR_READ_TOKEN" && -t 0 ]]; then
    read -rsp "GHCR read:packages token: " GHCR_READ_TOKEN
    echo
  fi
  [[ -n "$GHCR_READ_TOKEN" ]] || {
    echo "GHCR token is required when $NS/ghcr-pull does not exist. Set GHCR_READ_TOKEN or GHCR_PULL_TOKEN." >&2
    exit 1
  }
  kubectl -n "$NS" create secret docker-registry ghcr-pull \
    --docker-server=ghcr.io \
    --docker-username="$GHCR_USER" \
    --docker-password="$GHCR_READ_TOKEN" \
    --docker-email="$GHCR_EMAIL" \
    --dry-run=client -o yaml | kubectl apply -f -
  unset GHCR_READ_TOKEN
fi

if kubectl -n "$NS" get secret postgres-auth >/dev/null 2>&1; then
  echo "Reusing existing $NS/postgres-auth secret"
else
  DB_PASSWORD="${DB_PASSWORD:-}"
  if [[ -z "$DB_PASSWORD" && -t 0 ]]; then
    read -rsp "PostgreSQL app password: " DB_PASSWORD
    echo
  fi
  [[ -n "$DB_PASSWORD" ]] || {
    echo "PostgreSQL password is required when $NS/postgres-auth does not exist. Set DB_PASSWORD." >&2
    exit 1
  }
  kubectl -n "$NS" create secret generic postgres-auth \
    --from-literal=username=app \
    --from-literal=database=appdb \
    --from-literal=password="$DB_PASSWORD" \
    --dry-run=client -o yaml | kubectl apply -f -
  unset DB_PASSWORD
fi

echo "v2 bootstrap completed"
