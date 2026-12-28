# glyese-infra

Infrastructura platformei Glyese pe Kubernetes. Codul aplicatiei e in repo-ul privat `Glyese/Glyese`; aici sta doar cum ruleaza: chart-urile Helm, baza de date, configurarea mediilor.

Productia ruleaza pe Railway. Acest repo descrie varianta pe Kubernetes (k3s), pornita deocamdata local.

## Structura

```
charts/glyese/          chart-ul Helm al aplicatiei (Deployment, Service, Ingress, baza CloudNativePG)
environments/dev/       valorile mediului local
argocd/                 instalarea Argo CD si aplicatia radacina (root)
apps/                   aplicatiile urmarite de Argo CD (operatorul CNPG, Sealed Secrets, monitorizarea, Glyese)
scripts/argocd-up.sh    instaleaza Argo CD; de aici clusterul se sincronizeaza singur din Git
scripts/seal.sh         cripteaza o valoare pentru Git (Sealed Secrets)
docs/                   deciziile (ADR) si procedurile (runbook-uri)
```

## Pornire locala

Cerinte: Rancher Desktop (k3s, `dockerd`), cu cel putin 8 GB si 4 procesoare pentru masina virtuala.

```bash
docker build -t glyese:dev ../Glyese   # imaginea aplicatiei, in dockerd-ul clusterului
scripts/argocd-up.sh                   # Argo CD + aplicatia radacina
```

Argo CD urmareste ramura `main` a acestui repo (model app of apps): `argocd/root.yaml` creeaza cate o aplicatie pentru fiecare fisier din `apps/`, iar orice push se aplica singur in cluster (`automated`, `prune`, `selfHeal`). Interfata: http://argocd.localhost, utilizatorul `admin`, parola din secretul `argocd-initial-admin-secret`.

Aplicatia raspunde la http://glyese.localhost. Primul cont:

```bash
kubectl -n glyese exec deploy/glyese -- node --import tsx scripts/create-user.ts <email> superadmin
```

Graficele sunt la http://grafana.localhost, utilizatorul `admin`, parola:

```bash
kubectl -n monitoring get secret grafana-admin -o jsonpath='{.data.admin-password}' | base64 -d; echo
```

Dashboard-ul „Platforma Glyese” (`charts/glyese/dashboards/`) arata traficul, erorile, durata raspunsului, pod-urile si baza; alertele sunt in `charts/glyese/templates/monitoring.yaml`, cu pragurile in `values.yaml` si pasii de reparare in `docs/runbooks/`.

## Ce ruleaza

| Componenta | Rol |
|---|---|
| `glyese` (Deployment) | serverul Next.js + Socket.IO, port 8080; ruleaza migrarile la pornire |
| `glyese-db` (CloudNativePG `Cluster`) | PostgreSQL 16; adresa bazei vine din secretul `glyese-db-app` |
| Argo CD (`argocd`) | GitOps: sincronizeaza clusterul cu acest repo |
| Sealed Secrets (`kube-system`) | decripteaza in cluster secretele criptate din Git |
| Prometheus, Grafana, Alertmanager (`monitoring`) | metricile clusterului (7 zile), graficele si alertele |
| Traefik (din k3s) | Ingress-ul, gazda `glyese.localhost` |
| `glyese-auth` (SealedSecret) | `NEXTAUTH_SECRET`, in Git doar criptat (`docs/sealed-secrets.md`) |
