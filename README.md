# glyese-infra

Infrastructura platformei Glyese pe Kubernetes. Codul aplicatiei e in repo-ul privat `Glyese/Glyese`; aici sta doar cum ruleaza: chart-urile Helm, baza de date, configurarea mediilor.

Productia ruleaza pe Railway. Acest repo descrie varianta pe Kubernetes (k3s), pornita deocamdata local.

## Structura

```
charts/glyese/          chart-ul Helm al aplicatiei (Deployment, Service, Ingress, baza CloudNativePG)
environments/dev/       valorile mediului local
scripts/dev-up.sh       porneste totul in clusterul local
docs/                   deciziile (ADR) si procedurile (runbook-uri)
```

## Pornire locala

Cerinte: Rancher Desktop (k3s, `dockerd`), cu cel putin 8 GB si 4 procesoare pentru masina virtuala.

```bash
scripts/dev-up.sh ../Glyese      # construieste imaginea si instaleaza chart-ul
```

Aplicatia raspunde la http://glyese.localhost. Primul cont:

```bash
kubectl -n glyese exec deploy/glyese -- node --import tsx scripts/create-user.ts <email> superadmin
```

## Ce ruleaza

| Componenta | Rol |
|---|---|
| `glyese` (Deployment) | serverul Next.js + Socket.IO, port 8080; ruleaza migrarile la pornire |
| `glyese-db` (CloudNativePG `Cluster`) | PostgreSQL 16; adresa bazei vine din secretul `glyese-db-app` |
| Traefik (din k3s) | Ingress-ul, gazda `glyese.localhost` |
| `glyese-auth` (Secret) | `NEXTAUTH_SECRET`, generat de script, niciodata in Git |
