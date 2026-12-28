# glyese-infra

GitOps infrastructure for **Glyese**, a B2B platform (Next.js 16, PostgreSQL, Socket.IO): one Helm chart, one Git repo as the source of truth, and a cluster that repairs itself, scales, backs itself up and tells you when something is wrong.

It runs on a local k3s cluster, at zero cost. Production stays on Railway ([why](docs/adr/0007-productia-pe-railway.md)). The application code lives in a private repository; this one is public and contains no plaintext secrets.

```mermaid
flowchart LR
  dev([git push]) --> ci
  subgraph gh[GitHub]
    ci["GitHub Actions<br/>lint, types, tests<br/>Trivy, SBOM, cosign"] --> ghcr[(GHCR image)]
    ci -- new image tag --> infra[/glyese-infra/]
  end
  subgraph k3s[k3s cluster]
    argo[Argo CD] --> job["Migration Job<br/>runs before the new pods"]
    argo -- rolling update --> web
    user([Browser]) --> traefik[Traefik]
    traefik -- sticky session --> web["Glyese web<br/>2 to 4 pods, HPA, PDB"]
    web <--> redis[(Redis pub/sub)]
    web --> db[(PostgreSQL 16<br/>CloudNativePG)]
    job --> db
    db -- WAL and daily backup --> s3[(S3 storage<br/>RustFS)]
    prom["Prometheus, Alertmanager<br/>Grafana"] -. metrics .-> traefik & web & db
  end
  infra -- pulled by --> argo
  ghcr -- pulled by --> web
```

## What it demonstrates

| Area | How | Where |
|---|---|---|
| GitOps | Argo CD, app of apps, auto sync, prune, self-heal | [`argocd/`](argocd), [`apps/`](apps) |
| Zero-downtime releases | rolling update, startup / readiness / liveness probes, graceful shutdown | [`deployment.yaml`](charts/glyese/templates/deployment.yaml) |
| Safe migrations | a Job that runs before the new pods; if it fails, the old version keeps serving | [`migrate-job.yaml`](charts/glyese/templates/migrate-job.yaml) |
| Scaling | HPA on CPU, PodDisruptionBudget, Socket.IO across pods through Redis, sticky sessions | [`hpa.yaml`](charts/glyese/templates/hpa.yaml), [`pdb.yaml`](charts/glyese/templates/pdb.yaml), [`redis.yaml`](charts/glyese/templates/redis.yaml) |
| Database | CloudNativePG operator, continuous WAL archiving, daily backups, point-in-time recovery | [`database.yaml`](charts/glyese/templates/database.yaml), [`backup.yaml`](charts/glyese/templates/backup.yaml) |
| Tested restores | a script that restores into a separate cluster and compares every table | [`restore-test.sh`](scripts/restore-test.sh) |
| Secrets | Sealed Secrets: only the cluster can decrypt what is in Git | [`docs/sealed-secrets.md`](docs/sealed-secrets.md) |
| Supply chain | Trivy gate, SPDX SBOM, keyless cosign signature | [ADR 0006](docs/adr/0006-ghcr-cosign.md) |
| Observability | traffic, errors, latency and saturation dashboard, 13 alerts, each linked to a runbook | [`monitoring.yaml`](charts/glyese/templates/monitoring.yaml), [`dashboards/`](charts/glyese/dashboards) |
| Operations | failure tests with measured results, runbooks, a postmortem, 8 decision records | [`docs/`](docs) |

## Failure tests

Each one was run on the live cluster while a client kept sending requests ([full results](docs/runbooks/README.md)).

| Test | Failed requests | Recovery |
|---|---|---|
| Rolling update under traffic | 0 of 489 | new version live in 9 s |
| Web pod deleted | 0 of 222 | 5 s, automatic |
| Node drained | 0 of 337 | one pod protected by the PDB |
| Redis down for 3 minutes | 0 of 890 | 3 s, Argo CD self-heal |
| Broken migration | none, the old version kept serving | 2 min after the fix |
| Non-existent image tag | 0 of 2076 | 16 s after `git revert` |
| Database down for 4 minutes | `503` after 35 s | 15 s after the database returned |
| 40 concurrent users | 0 of 90,495, at 402 req/s, p95 188 ms | HPA scaled from 2 to 4 pods |

Database restore: 50 seconds, 18 identical tables. Point-in-time recovery of a dropped table: 42 seconds.

![Grafana dashboard during the failure and load tests](docs/images/grafana.png)

![Argo CD applications](docs/images/argocd.png)

Each component explained with a diagram: [how the platform works](docs/cum-functioneaza.md), with a [one-diagram summary per stage](docs/etape.md) (in Romanian). A short live walkthrough: [two-minute demo](docs/demo.md).

## Run it

You need [Rancher Desktop](https://rancherdesktop.io) (k3s, `dockerd`, at least 8 GB and 4 CPUs for the VM), `kubectl`, `helm` and `kubeseal`.

```bash
scripts/argocd-up.sh        # installs Argo CD and the root application; Argo CD installs the rest
kubectl -n argocd get applications -w
```

The image is private and the secrets are sealed for one specific cluster. To run your own copy, set `image.repository` in [`environments/dev/values.yaml`](environments/dev/values.yaml), then seal your own values with `scripts/seal.sh` and `scripts/seal-registry.sh`.

| | |
|---|---|
| Application | http://glyese.localhost |
| Argo CD | http://argocd.localhost, user `admin` |
| Grafana | http://grafana.localhost, user `admin`, dashboard „Platforma Glyese” |

```bash
# passwords
kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d; echo
kubectl -n monitoring get secret grafana-admin -o jsonpath='{.data.admin-password}' | base64 -d; echo

# first account
kubectl -n glyese exec deploy/glyese -- node --import tsx scripts/create-user.ts <email> superadmin

scripts/restore-test.sh     # prove the backup works
scripts/load-test.sh        # k6 load test, watch the HPA
```

## Layout

```
argocd/              Argo CD values and the root application
apps/                one Argo CD application per file
charts/glyese/       the platform: web, database, Redis, migrations, backup, alerts, dashboard
charts/object-store/ S3 storage for backups
environments/dev/    values for the local cluster; the CI bot writes the image tag here
scripts/             bootstrap, sealing, restore test, load test
tests/load/          the k6 scenario
docs/                runbooks, decision records, postmortems (in Romanian)
```

## Known limits

- One node: losing it stops everything, including the backup storage. A real setup needs several nodes, three database instances and S3 outside the cluster.
- Public pages go down with the database, because the readiness probe takes the whole pod out of traffic.
- Image signatures are created, but not yet enforced at admission.
- Alerts are visible in Grafana and Alertmanager; no external notification channel is connected yet.
