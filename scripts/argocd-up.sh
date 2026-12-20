#!/usr/bin/env bash
# Instaleaza Argo CD si aplicatia radacina; de aici Argo CD aplica singur tot ce e in apps/.
set -euo pipefail
cd "$(dirname "$0")/.."

helm repo add argo https://argoproj.github.io/argo-helm >/dev/null 2>&1 || true
helm repo update argo >/dev/null

helm upgrade --install argocd argo/argo-cd --version 10.20.12 \
  -n argocd --create-namespace -f argocd/values.yaml --wait --timeout 10m

# Cheia Sealed Secrets salvata: fara ea, controller-ul nou isi face alta cheie
# si secretele criptate din Git nu mai pot fi decriptate (vezi docs/sealed-secrets.md).
KEY="${SEALED_SECRETS_KEY:-$HOME/.config/glyese-infra/sealed-secrets-key.yaml}"
if [ -f "$KEY" ]; then
  kubectl apply -f "$KEY"
else
  echo "Atentie: lipseste $KEY; secretele din Git trebuie criptate din nou (scripts/seal.sh)."
fi

kubectl apply -f argocd/root.yaml

echo
echo "Argo CD: http://argocd.localhost  (utilizator: admin)"
echo "Parola:  kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d; echo"
