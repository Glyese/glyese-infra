#!/usr/bin/env bash
# Cripteaza accesul clusterului la GHCR (imaginea privata ghcr.io/glyese/glyese).
# Tokenul: GitHub → Settings → Developer settings → Personal access tokens (classic),
# doar cu `read:packages`. Se cere ascuns; afiseaza textul criptat pentru
# environments/<mediu>/values.yaml (imagePullSecret.sealed).
#   scripts/seal-registry.sh <utilizator-github> [namespace] [nume-secret]
set -euo pipefail
user=${1:?utilizatorul GitHub}; ns=${2:-glyese}; name=${3:-ghcr-pull}
read -rsp "Token (read:packages): " token; echo >&2
auth=$(printf '%s:%s' "$user" "$token" | base64 -w0)
printf '{"auths":{"ghcr.io":{"auth":"%s"}}}' "$auth" \
  | kubeseal --raw --namespace "$ns" --name "$name" --from-file=/dev/stdin
echo
