# Migrarea bazei a esuat

**Alerta:** `GlyeseMigrationFailed`

## Simptomul

Site-ul merge pe versiunea veche. Versiunea noua nu porneste: in Argo CD, sincronizarea asteapta `hook batch/Job/glyese-migrate`.

## Cum confirmi

```bash
kubectl -n glyese get job glyese-migrate
kubectl -n glyese logs job/glyese-migrate --tail=20
kubectl -n glyese exec glyese-db-1 -c postgres -- psql -d glyese -c \
  "select name, migration_time from knex_migrations order by id desc limit 5"
```

## Cum repari

- `The migration directory is corrupt, the following files are missing`: baza are o migrare pe care imaginea nu o contine. Pune in lucru imaginea care o contine. Daca acea migrare a fost anulata intentionat, sterge randul ei din `knex_migrations`.
- Eroare SQL: repara migrarea in cod si urca un commit nou, sau `git revert` pe tag-ul imaginii in `environments/dev/values.yaml`.
- Baza nu raspunde: [baza-oprita.md](baza-oprita.md).

Job-ul incearca singur de 7 ori, la pauze tot mai mari. Dupa reparatie, urmatoarea incercare reuseste si sincronizarea continua.

## Cum previi

Migrarile ruleaza intr-un Job, inaintea pod-urilor noi: o migrare stricata opreste livrarea, fara sa atinga site-ul. O migrare ajunge in baza doar odata cu imaginea care o contine.

## Testat pe 2026-12-28

Un rand strain in `knex_migrations`, ca in [incidentul din 2026-11-29](../postmortems/2026-11-29-migrare-inainte-de-deploy.md): Job-ul a esuat, alerta a venit dupa 3 minute si jumatate, iar site-ul a raspuns normal, chiar sub un test de incarcare. Dupa stergerea randului, sincronizarea s-a incheiat singura in 2 minute.
