#!/usr/bin/env bash
set -euo pipefail

NS=zero-trust-v2
POD=$(kubectl -n "$NS" get pod -l app=postgres -o jsonpath='{.items[0].metadata.name}')
ROWS="${ROWS:-2000000}"
BATCH="${BATCH:-100000}"
PAYLOAD="${PAYLOAD:-2048}"

for ((start=1; start<=ROWS; start+=BATCH)); do
  end=$((start+BATCH-1))
  if (( end > ROWS )); then end=$ROWS; fi
  echo "Inserting rows $start..$end"
  kubectl -n "$NS" exec "$POD" -- sh -c \
    "psql -U \"\$POSTGRES_USER\" -d \"\$POSTGRES_DB\" -v ON_ERROR_STOP=1 -c \"INSERT INTO products(name, category, price, description) SELECT 'Product ' || g, 'category-' || (g % 20), round((10 + random()*990)::numeric, 2), repeat(md5(g::text), $((PAYLOAD/32))) FROM generate_series($start, $end) AS g;\""
done

echo "Dataset load completed"
kubectl -n "$NS" exec "$POD" -- sh -c 'psql -U "$POSTGRES_USER" -d "$POSTGRES_DB" -c "SELECT count(*) AS products, pg_size_pretty(pg_database_size(current_database())) AS database_size FROM products;"'
