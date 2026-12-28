#!/usr/bin/env bash
# Verifica backup-ul: reface baza din S3 intr-un cluster separat (glyese-db-restore),
# o compara cu originalul si sterge copia. Baza reala nu e atinsa.
#   scripts/restore-test.sh                              ultima stare
#   scripts/restore-test.sh "2026-12-28 13:10:00+00"     starea de la acel moment
#   KEEP=1 scripts/restore-test.sh ...                   pastreaza copia
set -euo pipefail
ns=glyese; src=glyese-db; dst=glyese-db-restore; at=${1:-}
tmp=$(mktemp -d)
cleanup() {
  rm -rf "$tmp"
  if [ -z "${KEEP:-}" ]; then kubectl -n "$ns" delete cluster "$dst" --ignore-not-found >/dev/null; fi
}

if kubectl -n "$ns" get cluster "$dst" >/dev/null 2>&1; then
  echo "Exista deja $dst; sterge-l intai: kubectl -n $ns delete cluster $dst" >&2; exit 1
fi
trap cleanup EXIT

sql() { kubectl -n "$ns" exec "$1-1" -c postgres -- psql -d glyese -v ON_ERROR_STOP=1 -Atc "$2"; }
# Cate randuri are fiecare tabela, numarate exact.
counts="select schemaname || '.' || relname || ' ' || (xpath('/row/c/text()',
  query_to_xml(format('select count(*) as c from %I.%I', schemaname, relname), false, true, '')))[1]::text
  from pg_stat_user_tables order by 1"

sql "$src" "$counts" > "$tmp/original"
# Trimite in S3 si ultimul fisier WAL, inca neplin.
sql "$src" "select pg_switch_wal()" >/dev/null

target=""
if [ -n "$at" ]; then target="recoveryTarget: { targetTime: \"$at\" }"; fi
start=$(date +%s)
kubectl apply -f - <<YAML
apiVersion: postgresql.cnpg.io/v1
kind: Cluster
metadata:
  name: $dst
  namespace: $ns
spec:
  instances: 1
  imageName: $(kubectl -n "$ns" get cluster "$src" -o jsonpath='{.spec.imageName}')
  storage:
    size: $(kubectl -n "$ns" get cluster "$src" -o jsonpath='{.spec.storage.size}')
  bootstrap:
    recovery:
      source: origin
      database: glyese
      owner: glyese
      $target
  externalClusters:
    - name: origin
      plugin:
        name: barman-cloud.cloudnative-pg.io
        parameters:
          barmanObjectName: $src
          serverName: $src
YAML

echo "Astept refacerea (cel mult 10 minute)..."
kubectl -n "$ns" wait --for=condition=Ready "cluster/$dst" --timeout=10m >/dev/null
echo "Refacuta in $(( $(date +%s) - start )) secunde."

sql "$dst" "$counts" > "$tmp/copie"
if diff -u "$tmp/original" "$tmp/copie"; then
  echo "Identic: $(wc -l < "$tmp/copie") tabele, acelasi numar de randuri."
elif [ -n "$at" ]; then
  echo "Diferentele de mai sus sunt schimbarile facute dupa $at."
else
  echo "Copia difera de original." >&2; exit 1
fi
if [ -n "${KEEP:-}" ]; then echo "Copia a ramas: kubectl -n $ns delete cluster $dst"; fi
