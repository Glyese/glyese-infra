#!/usr/bin/env bash
# Cripteaza o valoare pentru un Secret din cluster (Sealed Secrets).
# Rezultatul se poate pune in Git: doar controller-ul din cluster il poate decripta,
# si doar pentru acelasi nume si namespace.
#   scripts/seal.sh <namespace> <nume-secret> [valoare]   (fara valoare: citita ascuns)
set -euo pipefail
ns=${1:?namespace}; name=${2:?nume secret}; value=${3:-}
if [ -z "$value" ]; then read -rsp "Valoarea: " value; echo >&2; fi
printf %s "$value" | kubeseal --raw --namespace "$ns" --name "$name" --from-file=/dev/stdin
echo
