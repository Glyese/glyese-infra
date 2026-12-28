# Etapele proiectului

Pentru fiecare etapa: ansamblul pe o singura diagrama, componentele si rezultatele testate. Explicatiile pe larg sunt in [cum functioneaza platforma](cum-functioneaza.md).

## Etapa 1: clusterul si aplicatia

```mermaid
flowchart LR
  b([Browser]) --> t["Traefik<br/>aplica Ingress"]
  git[/"glyese-infra<br/>chart Helm, SealedSecret"/] --> argo["Argo CD"]
  subgraph ns["Namespace glyese"]
    svc["Service"]
    hpa["HPA<br/>2-4 replici"]
    sec["Secrete<br/>decriptate in cluster"]
    subgraph dep["Deployment"]
      p1["Pod A"]
      p2["Pod B"]
    end
    job["Job de migrare<br/>Knex"]
    redis[("Redis<br/>pub/sub")]
    db[("PostgreSQL<br/>CloudNativePG")]
  end
  argo -- aplica --> ns
  t --> svc
  svc --> p1
  svc --> p2
  hpa -.-> dep
  sec -.-> dep
  p1 <--> redis
  p2 <--> redis
  p1 --> db
  p2 --> db
  job --> db
```

| Componenta | Rol | Definita in |
|---|---|---|
| Argo CD | aplica in cluster configuratia din Git | [apps/](../apps) |
| Ingress, Traefik | ruteaza `glyese.localhost` catre Service | [ingress.yaml](../charts/glyese/templates/ingress.yaml) |
| Service | adresa stabila pentru pod-urile ready, gasite dupa labels; sticky sessions | [service.yaml](../charts/glyese/templates/service.yaml) |
| Deployment | ruleaza aplicatia, cu rolling update si oprire controlata | [deployment.yaml](../charts/glyese/templates/deployment.yaml) |
| Probe | startup, readiness (include baza), liveness (doar procesul) | [deployment.yaml](../charts/glyese/templates/deployment.yaml) |
| HPA | 2-4 replici, tinta 70% din procesorul rezervat | [hpa.yaml](../charts/glyese/templates/hpa.yaml) |
| PDB | cel putin un pod disponibil la opriri planificate | [pdb.yaml](../charts/glyese/templates/pdb.yaml) |
| Job de migrare | actualizeaza schema bazei inaintea pod-urilor noi | [migrate-job.yaml](../charts/glyese/templates/migrate-job.yaml) |
| Redis | transmite evenimentele Socket.IO intre replici | [redis.yaml](../charts/glyese/templates/redis.yaml) |
| CloudNativePG | administreaza PostgreSQL 16 | [database.yaml](../charts/glyese/templates/database.yaml) |
| Sealed Secrets | secrete criptate in Git, decriptate doar in cluster | [sealed-secrets.md](sealed-secrets.md) |

**Rezultate testate:**

- Pod sters: inlocuit in 5 secunde, 0 cereri esuate din 222.
- Baza oprita 4 minute: 0 reporniri ale aplicatiei, revenire in 15 secunde dupa pornirea bazei.
- 40 de utilizatori simultani: scalare de la 2 la 4 replici, 0 cereri esuate din 90.495.

**Pe scurt:** configuratia din Git descrie starea dorita, Argo CD o aplica, iar Kubernetes o mentine.
