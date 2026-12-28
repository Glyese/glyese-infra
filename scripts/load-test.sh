#!/usr/bin/env bash
# Test de incarcare din interiorul clusterului (k6), cu evolutia replicilor alaturi.
#   scripts/load-test.sh
set -euo pipefail
cd "$(dirname "$0")/.."
kubectl create namespace load-test --dry-run=client -o yaml | kubectl apply -f - >/dev/null
trap 'kill %1 2>/dev/null || true; kubectl delete namespace load-test --wait=false >/dev/null' EXIT
while sleep 15; do
  kubectl -n glyese get hpa glyese --no-headers | awk '{print "  HPA: " $3, $4, "replici: " $7}'
done &
kubectl -n load-test run k6 --image=grafana/k6:2.4.0 --restart=Never --rm -i --quiet -- run --quiet - < tests/load/pagini.js
