#!/usr/bin/env bash
# Instaleaza Argo CD si aplicatia radacina; de aici Argo CD aplica singur tot ce e in apps/.
set -euo pipefail
cd "$(dirname "$0")/.."

helm repo add argo https://argoproj.github.io/argo-helm >/dev/null 2>&1 || true
helm repo update argo >/dev/null

helm upgrade --install argocd argo/argo-cd --version 10.20.12 \
  -n argocd --create-namespace -f argocd/values.yaml --wait --timeout 10m

# Secretul aplicatiei nu sta in Git (vine la etapa Sealed Secrets).
kubectl create namespace glyese --dry-run=client -o yaml | kubectl apply -f -
kubectl -n glyese get secret glyese-auth >/dev/null 2>&1 || \
  kubectl -n glyese create secret generic glyese-auth \
    --from-literal=NEXTAUTH_SECRET="$(openssl rand -base64 32)"

kubectl apply -f argocd/root.yaml

echo
echo "Argo CD: http://argocd.localhost  (utilizator: admin)"
echo "Parola:  kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d; echo"
