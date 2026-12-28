# Two-minute demo

Rehearsed on 2026-12-28 with everything below running at once: 0 failed requests out of 489.

## Before you start

- Rancher Desktop is running and `kubectl -n argocd get applications` shows every application `Synced` and `Healthy`.
- Two browser tabs: http://argocd.localhost and the „Platforma Glyese” dashboard in http://grafana.localhost.
- Terminal A sends traffic for the whole demo and prints a line only when a request fails:

  ```bash
  while sleep 0.2; do
    code=$(curl -s -o /dev/null -m 5 -w '%{http_code}' http://glyese.localhost/)
    [ "$code" = 200 ] || echo "$(date +%T) $code"
  done
  ```

- Terminal B is for the commands.

## The script

| Time | Do | Say |
|---|---|---|
| 0:00 | Argo CD, the applications page | Git is the source of truth. The cluster pulls from this repo; CI has no access to the cluster. |
| 0:15 | `git log --oneline -5` in this repo | A push to the application runs the tests, scans and signs the image, then a bot writes the new tag here. That commit is the release. |
| 0:30 | `scripts/restore-test.sh &` | A backup only counts once it has been restored. This rebuilds the database from S3 while we talk. |
| 0:40 | `kubectl -n glyese rollout restart deploy glyese` | Same path as a new version: a new pod must pass its readiness check before an old one gets SIGTERM. Terminal A stays silent. |
| 1:00 | `kubectl -n glyese delete pod <one web pod>` | The Deployment replaces it in about 5 seconds; the other pod keeps serving. |
| 1:10 | `kubectl -n glyese scale deploy glyese-redis --replicas=0` | A manual change. Argo CD reverts it in about 3 seconds. |
| 1:25 | Grafana | Traffic, errors, latency, saturation. Every alert links to a runbook, and every runbook was tested. |
| 1:40 | back to terminal B | The restore is done: under a minute, same row count in every table. |

## If someone asks for more

- **Autoscaling:** `scripts/load-test.sh`, four minutes, from 2 to 4 pods.
- **Rollback:** `git revert` on the image tag, then push ([imagine-gresita.md](runbooks/imagine-gresita.md)).
- **A real incident:** the [postmortem](postmortems/2026-11-29-migrare-inainte-de-deploy.md) and the test that reproduces it ([migrare-esuata.md](runbooks/migrare-esuata.md)).
- **Why this and not that:** the [decision records](adr/README.md).
