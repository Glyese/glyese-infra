# Runbook-uri

Ce faci cand porneste o alerta. Fiecare fisier: simptomul, cum confirmi, cum repari, cum previi si rezultatul testului.

| Alerta | Runbook |
|---|---|
| `GlyeseDown`, `GlyeseTooFewPods`, `GlyesePodRestarting` | [site-oprit.md](site-oprit.md) |
| `GlyeseDatabaseDown`, `GlyeseDatabaseConnections`, `GlyeseDiskAlmostFull` | [baza-oprita.md](baza-oprita.md) |
| `GlyeseBackupMissing`, `GlyeseWalArchivingFailing` | [refacerea-bazei.md](refacerea-bazei.md) |
| `GlyeseMigrationFailed` | [migrare-esuata.md](migrare-esuata.md) |
| `GlyeseImagePullFailing` | [imagine-gresita.md](imagine-gresita.md) |
| `GlyeseRedisDown` | [redis-oprit.md](redis-oprit.md) |
| `GlyeseHighErrorRate`, `GlyeseSlowResponses` | [incarcare-mare.md](incarcare-mare.md) |
| fara alerta proprie | [secret-lipsa.md](secret-lipsa.md), [nod-golit.md](nod-golit.md) |

## Testele de cadere, 2026-12-28

Pe clusterul local, cu cereri continue spre site in timpul fiecarui test.

| Ce am stricat | Ce a vazut vizitatorul | Revenire |
|---|---|---|
| Un pod web sters | nimic (0 din 222 esuate) | 5 s, singur |
| Nodul golit | nimic (0 din 337), un pod protejat de PDB | la `uncordon` |
| Pod-ul bazei sters | paginile merg; 14 s fara operatiile cu baza | 13 s, singur |
| Baza oprita 4 minute | `503` dupa 35 s | 15 s de la repornirea bazei |
| Redis oprit 3 minute | nimic (0 din 890); mesajele live nu trec intre pod-uri | 3 s, prin Argo CD |
| Secret sters | nimic (0 din 446) | 2 s, singur |
| Migrare stricata | nimic, ramane versiunea veche | 2 min dupa reparatie |
| Imagine inexistenta | nimic (0 din 2076) | 16 s dupa `git revert` |
| 40 de vizitatori simultani | 402 cereri/s, 0 esuate, p95 188 ms | HPA de la 2 la 4 pod-uri |
