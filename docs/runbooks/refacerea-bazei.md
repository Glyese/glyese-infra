# Backup-ul si refacerea bazei

**Alerte:** `GlyeseBackupMissing`, `GlyeseWalArchivingFailing`

## Ce avem

| | |
|---|---|
| Copie intreaga | zilnic la 03:00 UTC, pastrata 14 zile |
| Jurnalul WAL | continuu; un fisier pleaca in S3 cand se umple sau dupa cel mult 5 minute |
| Unde | depozitul S3 din cluster (`object-store`), bucket-ul `glyese-backups` |
| RPO (cate date poti pierde) | cel mult 5 minute |
| RTO (cat dureaza refacerea) | sub un minut, masurat pe baza de test (9 MB) |

Limita cunoscuta: depozitul sta pe acelasi calculator cu baza. Intr-un mediu real, regula 3-2-1 cere si o copie in alta parte; se schimba doar `backup.endpoint` si contul.

## Verificarea backup-ului

```bash
scripts/restore-test.sh
```

Reface baza intr-un cluster separat, compara numarul de randuri din fiecare tabela si sterge copia.

## Date sterse din greseala

1. Afla momentul dinaintea greselii, in UTC, si reface baza de atunci, separat:

   ```bash
   KEEP=1 scripts/restore-test.sh "2026-12-28 13:07:05+00"
   ```

2. Verifica datele in copie, apoi adu tabela inapoi:

   ```bash
   kubectl -n glyese exec glyese-db-restore-1 -c postgres -- pg_dump -d glyese -t <tabela> \
     | kubectl -n glyese exec -i glyese-db-1 -c postgres -- psql -d glyese -v ON_ERROR_STOP=1
   ```

   Tabela trebuie sa lipseasca din baza reala. Daca exista si lipsesc doar randuri, adauga `--data-only` si copiaza doar ce lipseste.

3. Sterge copia: `kubectl -n glyese delete cluster glyese-db-restore`.

## Backup-ul lipseste sau jurnalul nu ajunge in S3

```bash
kubectl -n glyese get backup,scheduledbackup
kubectl -n glyese get cluster glyese-db -o jsonpath='{range .status.conditions[*]}{.type}={.status} {.message}{"\n"}{end}'
kubectl -n glyese logs glyese-db-1 -c plugin-barman-cloud --tail=30
kubectl -n object-store get pods
```

- `NoSuchBucket`: ruleaza din nou Job-ul bucket-ului, sincronizand aplicatia `object-store` in Argo CD.
- `requested plugin is not available`: porneste pluginul, `kubectl -n cnpg-system get pods`.
- Depozitul e plin: mareste `storage` in `charts/object-store/values.yaml` sau scade `backup.retention`.

Cat timp jurnalul nu pleaca, Postgres il pastreaza pe disc: repara inainte sa se umple.

## Testat pe 2026-12-28

- Ultima stare: refacuta in 50 de secunde, 18 tabele identice.
- La secunda: o tabela de proba cu 3 randuri, stearsa intentionat, a fost readusa din starea de dinaintea stergerii, in 42 de secunde.
