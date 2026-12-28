# 0002: Livrarea prin Argo CD, trasa din Git

## Contextul

O versiune noua trebuie sa ajunga in cluster automat, cu istoric si cu revenire usoara.

## Decizia

Argo CD ruleaza in cluster, citeste ramura `main` a acestui repo si aplica diferentele (`automated`, `prune`, `selfHeal`). O aplicatie radacina creeaza cate o aplicatie pentru fiecare fisier din `apps/`.

## Alternativele

- **`kubectl apply` sau `helm upgrade` din CI**: mai putine piese, dar CI-ul are nevoie de acces in cluster, iar schimbarile facute de mana raman nevazute.
- **Flux**: acelasi model; Argo CD are interfata web, utila la invatat si la demonstratii.

## Consecintele

- CI-ul nu are nicio cheie a clusterului, doar dreptul de a scrie in acest repo.
- Istoricul din Git e istoricul livrarilor, iar revenirea e `git revert`.
- O schimbare facuta de mana e anulata in cateva secunde (masurat: 3 secunde).
- O sincronizare blocata intr-un Job trebuie oprita inainte sa treaca la commit-ul urmator ([runbook](../runbooks/imagine-gresita.md)).
