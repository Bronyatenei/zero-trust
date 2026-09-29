#!/usr/bin/env bash
set -euo pipefail

NS=zero-trust-v2
GHCR_USER="${GHCR_USER:-Bronyatenei}"
GHCR_EMAIL="${GHCR_EMAIL:-none@example.invalid}"

kubectl create namespace "$NS" --dry-run=client -o yaml | kubectl apply -f -

read -rsp "GHCR read:packages token: " GHCR_READ_TOKEN
echo
[ -n "$GHCR_READ_TOKEN" ] || { echo "GHCR token is empty" >&2; exit 1; }

kubectl -n "$NS" create secret docker-registry ghcr-pull \
  --docker-server=ghcr.io \
  --docker-username="$GHCR_USER" \
  --docker-password="$GHCR_READ_TOKEN" \
  --docker-email="$GHCR_EMAIL" \
  --dry-run=client -o yaml | kubectl apply -f -
unset GHCR_READ_TOKEN

read -rsp "PostgreSQL app password: " DB_PASSWORD
echo
[ -n "$DB_PASSWORD" ] || { echo "DB password is empty" >&2; exit 1; }

kubectl -n "$NS" create secret generic postgres-auth \
  --from-literal=username=app \
  --from-literal=database=appdb \
  --from-literal=password="$DB_PASSWORD" \
  --dry-run=client -o yaml | kubectl apply -f -
unset DB_PASSWORD

echo "v2 bootstrap completed"
