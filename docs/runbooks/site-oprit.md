# Site-ul e oprit sau are prea putine pod-uri

**Alerte:** `GlyeseDown`, `GlyeseTooFewPods`, `GlyesePodRestarting`

## Simptomul

Vizitatorii vad `503` (niciun pod gata) sau site-ul merge, dar cu un singur pod, fara rezerva.

## Cum confirmi

```bash
kubectl -n glyese get pods -l app.kubernetes.io/component=web
kubectl -n glyese describe pod <pod>          # sectiunea Events, la sfarsit
kubectl -n glyese logs <pod> --previous       # jurnalul dinaintea repornirii
```

- `0/1 Running`: pod-ul merge, dar nu trece verificarea de pregatire. De obicei e baza: [baza-oprita.md](baza-oprita.md).
- `ImagePullBackOff`: [imagine-gresita.md](imagine-gresita.md).
- `CreateContainerConfigError`: [secret-lipsa.md](secret-lipsa.md).
- `CrashLoopBackOff`: aplicatia cade la pornire, motivul e in jurnal.
- `OOMKilled` in `describe`: a depasit memoria permisa (`resources.limits.memory`).
- `Pending`: nodul nu mai are loc sau e marcat ca inchis: [nod-golit.md](nod-golit.md).

## Cum repari

- Versiune noua stricata: `git revert` pe commit-ul care a schimbat tag-ul in `environments/dev/values.yaml`, apoi push.
- Un singur pod blocat: `kubectl -n glyese delete pod <pod>`; Deployment-ul face altul.
- Memorie depasita: creste limita in `charts/glyese/values.yaml`.

## Cum previi

Macar doua pod-uri mereu, probele de pornire si de pregatire, testele din CI inaintea imaginii.

## Testat pe 2026-12-28

Un pod web sters: cel nou a fost gata in 5 secunde, 0 cereri esuate din 222.
