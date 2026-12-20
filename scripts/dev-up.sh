#!/usr/bin/env bash
# Porneste Glyese in clusterul local (Rancher Desktop, k3s).
#   scripts/dev-up.sh [calea repo-ului Glyese]
# Cu cale: construieste intai imaginea glyese:dev din Dockerfile-ul aplicatiei.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
NS=glyese
export PATH="$HOME/.rd/bin:$PATH"

if [[ $# -ge 1 ]]; then
  echo "==> imaginea glyese:dev din $1"
  docker build -t glyese:dev "$1"
fi

echo "==> operatorul CloudNativePG"
helm repo add cnpg https://cloudnative-pg.github.io/charts >/dev/null 2>&1 || true
helm upgrade --install cnpg cnpg/cloudnative-pg --version 0.30.0 \
  -n cnpg-system --create-namespace --wait

echo "==> namespace si secretul de autentificare"
kubectl create namespace "$NS" --dry-run=client -o yaml | kubectl apply -f -
if ! kubectl -n "$NS" get secret glyese-auth >/dev/null 2>&1; then
  kubectl -n "$NS" create secret generic glyese-auth \
    --from-literal=NEXTAUTH_SECRET="$(openssl rand -base64 32)"
fi

echo "==> chart-ul glyese (mediul dev)"
helm upgrade --install glyese "$ROOT/charts/glyese" -n "$NS" \
  -f "$ROOT/environments/dev/values.yaml" --wait --timeout 10m

kubectl -n "$NS" get pods
echo "Gata: http://glyese.localhost"
