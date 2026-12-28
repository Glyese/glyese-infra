# Baza de date nu raspunde

**Alerte:** `GlyeseDatabaseDown`, `GlyeseDatabaseConnections`, `GlyeseDiskAlmostFull`

## Simptomul

Logarea si panoul dau erori. Dupa aproximativ 30 de secunde, toate paginile raspund `503`: pod-urile web nu mai trec verificarea de pregatire si ies din trafic.

## Cum confirmi

```bash
kubectl -n glyese get cluster glyese-db        # STATUS
kubectl -n glyese get pods -l cnpg.io/cluster=glyese-db
kubectl -n glyese logs glyese-db-1 -c postgres --tail=50
curl -i "http://glyese.localhost/api/health?db=1"
```

## Cum repari

- Pod-ul bazei a cazut: operatorul CNPG il reface singur, pe acelasi disc.
- Clusterul e hibernat: `kubectl -n glyese annotate cluster glyese-db cnpg.io/hibernation=off --overwrite`.
- Conexiuni epuizate: vezi cine le tine, apoi reporneste pod-urile web pe rand cu `kubectl -n glyese rollout restart deploy glyese`.

  ```bash
  kubectl -n glyese exec glyese-db-1 -c postgres -- psql -d glyese -c \
    "select state, count(*), max(now() - state_change) from pg_stat_activity group by 1"
  ```

- Disc aproape plin: verifica intai jurnalul WAL, care se aduna cand nu ajunge in S3 ([refacerea-bazei.md](refacerea-bazei.md)), apoi mareste `database.storage`.
- Date pierdute sau stricate: [refacerea-bazei.md](refacerea-bazei.md).

Pod-urile web nu trebuie repornite: revin singure cand raspunde baza.

## Cum previi

Doua sau trei instante (`database.instances`) pe noduri diferite: la o cadere, CNPG muta scrierea pe alta instanta. Aici e una singura, clusterul are un singur nod.

## Testat pe 2026-12-28

- Pod-ul bazei sters: refacut in 13 secunde. Paginile publice au mers tot timpul, doar cererile spre baza au esuat 14 secunde.
- Baza oprita 4 minute: `503` pe tot site-ul dupa 35 de secunde, `GlyeseDown` dupa 2 minute, `GlyeseDatabaseDown` dupa 3. Pod-urile web au avut 0 reporniri, pentru ca verificarea de viata (`/api/health`) nu intreaba baza. La repornirea bazei, site-ul a revenit in 15 secunde.

Limita cunoscuta: paginile publice nu au nevoie de baza, dar cad odata cu ea, fiindca pod-ul intreg iese din trafic.
