# Secretele (Sealed Secrets)

In Git nu sta nicio parola in clar. Secretele sunt criptate cu cheia publica a controller-ului
Sealed Secrets din cluster (`kube-system/sealed-secrets-controller`); doar cheia lui privata,
care nu iese din cluster, le poate decripta. Criptarea e legata de numele si namespace-ul
secretului, deci valoarea nu poate fi mutata in alt Secret.

## Ce secrete sunt in repo

| Secret | Namespace | Ce contine | Unde e valoarea criptata |
|---|---|---|---|
| `glyese-auth` | `glyese` | `NEXTAUTH_SECRET` | `environments/dev/values.yaml` |
| `ghcr-pull` | `glyese` | tokenul de descarcare a imaginii | `environments/dev/values.yaml` |
| `glyese-backup` | `glyese` | contul depozitului S3, pentru baza | `environments/dev/values.yaml` |
| `object-store-root` | `object-store` | acelasi cont, pentru depozit | `environments/dev/object-store.yaml` |
| `grafana-admin` | `monitoring` | contul Grafana | `apps/monitoring.yaml` |

Contul depozitului apare de doua ori, criptat separat pentru fiecare namespace: se schimba in ambele locuri.

## Un secret nou sau o valoare schimbata

```bash
scripts/seal.sh glyese glyese-auth        # cere valoarea ascuns, afiseaza textul criptat
```

Textul criptat se pune in `environments/<mediu>/values.yaml` (`authSecret.sealed`), apoi commit
si push; Argo CD aplica, iar controller-ul creeaza Secret-ul `glyese-auth`.

## Cheia privata

Controller-ul isi genereaza cheia la prima pornire. O copie sta in afara repo-ului, in
`~/.config/glyese-infra/sealed-secrets-key.yaml` (drepturi 600):

```bash
kubectl -n kube-system get secret -l sealedsecrets.bitnami.com/sealed-secrets-key -o yaml \
  > ~/.config/glyese-infra/sealed-secrets-key.yaml
```

La un cluster nou, `scripts/argocd-up.sh` o aplica inainte de Argo CD. Fara ea, toate
valorile `sealed` trebuie criptate din nou.
