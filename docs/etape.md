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

## Etapa 2: CI cu GitHub Actions

```mermaid
flowchart LR
  dev(["git push<br/>pe main"]) --> chk
  subgraph gha["GitHub Actions"]
    chk["Verificari<br/>lint, tipuri, teste"] --> img["Imagine<br/>build din Dockerfile"]
    img --> tv{"Trivy"}
    tv -- acceptata --> sg["SBOM,<br/>semnatura cosign"]
    sg --> tag["Tag nou"]
    tv -- respinsa --> stop["CI oprit"]
  end
  img --> r[("GHCR")]
  sg --> r
  tag --> git[/"glyese-infra"/]
  git --> argo["Argo CD"]
  argo --> k["Cluster"]
  r -- imaginea --> k
```

| Componenta | Rol |
|---|---|
| Verificari | lint, tipuri si teste, inaintea oricarui build |
| Imagine | construita o singura data, cu tag-ul commit-ului; folosita de aplicatie si de Job-ul de migrare |
| GHCR | registrul din care clusterul descarca imaginile, cu un token doar de citire |
| Trivy | opreste livrarea la vulnerabilitati HIGH sau CRITICAL care au reparatie |
| SBOM | lista pachetelor din imagine, cu versiuni |
| cosign | semnatura keyless, legata de identitatea workflow-ului |
| Tag nou | commit automat in acest repo, cu o cheie care are acces doar aici |
| Curatenie | pastreaza ultimele 2 imagini din GHCR |

Workflow-ul e in repo-ul aplicatiei, care e privat. Alegerile sunt explicate in [decizia 0006](adr/0006-ghcr-cosign.md) si [decizia 0002](adr/0002-argo-cd.md).

**Rezultate:** de la push la tag-ul nou, aproximativ 8 minute, din care 2 pentru verificari si 5 pentru imagine. Livrarea in cluster, sub trafic: 0 cereri esuate din 489.

**Pe scurt:** CI-ul nu are acces la cluster. Rezultatul lui e o imagine verificata si un commit in Git.
