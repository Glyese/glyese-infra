# Erori multe sau raspunsuri lente

**Alerte:** `GlyeseHighErrorRate`, `GlyeseSlowResponses`

## Simptomul

Peste 5% din cereri raspund cu `5xx` sau dureaza peste 1.2 secunde.

## Cum confirmi

In Grafana, „Platforma Glyese”: creste traficul, scade numarul de pod-uri sau cedeaza baza? Apoi:

```bash
kubectl -n glyese get hpa glyese               # procesorul si replicile
kubectl -n glyese top pods
kubectl -n glyese logs -l app.kubernetes.io/component=web --tail=50 | grep -i error
```

## Cum repari

- A inceput dupa o versiune noua: `git revert` pe tag-ul imaginii.
- HPA e la maxim si procesorul peste 70%: creste `autoscaling.maxReplicas` in `environments/dev/values.yaml`, daca nodul mai are loc.
- Baza e lenta sau fara conexiuni: [baza-oprita.md](baza-oprita.md).

## Cum previi

Testul de incarcare inaintea unei schimbari mari: `scripts/load-test.sh`. Pica singur peste 1% erori sau p95 peste 1.2 secunde.

## Testat pe 2026-12-28

40 de vizitatori simultani, 4 minute, pe calculatorul local: 90.495 de cereri, 402 pe secunda, 0 esuate, p95 188 ms. HPA a trecut de la 2 la 4 pod-uri in primele 45 de secunde si a ramas la maxim: la un trafic ca acesta, constant, limita de 4 trebuie crescuta.
