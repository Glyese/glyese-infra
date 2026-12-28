# Imaginea nu se descarca

**Alerta:** `GlyeseImagePullFailing`

## Simptomul

Site-ul merge pe versiunea veche. Un pod, de obicei al Job-ului de migrari, ramane in `ImagePullBackOff`.

## Cum confirmi

```bash
kubectl -n glyese get pods
kubectl -n glyese describe pod <pod>           # sectiunea Events
grep -A2 "^image" environments/dev/values.yaml
```

- `not found`: tag-ul nu exista in GHCR. CI-ul pastreaza doar ultimele doua imagini.
- `unauthorized` sau `denied`: tokenul GHCR a expirat.

## Cum repari

Tag gresit, revenire prin Git:

```bash
git revert <commit> && git push
```

Argo CD asteapta inca Job-ul vechi, pana la 10 minute. Ca sa treaca imediat la commit-ul nou, opreste sincronizarea veche: butonul „Terminate” din Argo CD sau

```bash
kubectl -n argocd patch application glyese --type merge \
  -p '{"status":{"operationState":{"phase":"Terminating"}}}'
```

Token expirat: unul nou, doar cu `read:packages`, apoi `scripts/seal-registry.sh <utilizator>`, commit si push.

## Cum previi

Tag-ul il scrie doar CI-ul, dupa ce imaginea a fost publicata si verificata. Tokenul are data de expirare notata.

## Testat pe 2026-12-28

Tag inexistent, urcat prin Git: 0 cereri esuate din 2076, alerta dupa 6 minute. Dupa `git revert` si oprirea sincronizarii vechi, livrarea s-a incheiat in 16 secunde.
