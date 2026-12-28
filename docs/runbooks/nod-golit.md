# Golirea nodului (intretinere)

**Alerta:** `GlyeseTooFewPods`, daca dureaza peste 5 minute

## Cand

Inainte de actualizarea sau oprirea unui nod.

```bash
kubectl drain <nod> --ignore-daemonsets --delete-emptydir-data --timeout=5m
# ... intretinerea ...
kubectl uncordon <nod>
```

## Ce te astepti sa vezi

`Cannot evict pod as it would violate the pod's disruption budget`: regula PDB tine un pod web pornit pana cand altul e gata in alta parte. Pe mai multe noduri, golirea continua singura.

Pe clusterul local, cu un singur nod, pod-ul nou ramane `Pending` si golirea se opreste la limita de timp. E comportamentul corect: site-ul ramane sus.

## Cum repari o golire blocata

- `kubectl uncordon <nod>`: pod-urile in asteptare pornesc.
- Nu sterge PDB-ul si nu folosi `--disable-eviction`: opresc site-ul.

## Testat pe 2026-12-28

Un pod evacuat, al doilea protejat de PDB cele 35 de secunde ale testului: 0 cereri esuate din 337.
