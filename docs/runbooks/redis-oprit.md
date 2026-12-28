# Redis e oprit

**Alerta:** `GlyeseRedisDown`

## Simptomul

Site-ul merge. Mesajele de chat si notificarile live ajung doar la utilizatorii conectati la acelasi pod web; ceilalti le vad la reincarcarea paginii.

## Cum confirmi

```bash
kubectl -n glyese get deploy glyese-redis
kubectl -n glyese logs -l app.kubernetes.io/component=web --tail=20 | grep Redis
```

In jurnalul pod-urilor web apare `[timp real] Redis Connection timeout`.

## Cum repari

- Replici la 0, schimbate de mana: Argo CD le pune singur la loc.
- Pod blocat: `kubectl -n glyese delete pod -l app.kubernetes.io/component=redis`.

Redis tine doar mesaje in trecere, deci la repornire nu se pierde nimic salvat. Pod-urile web se reconecteaza singure.

## Cum previi

Redis nu e verificat de probele aplicatiei, ca oprirea lui sa nu ia tot site-ul jos.

## Testat pe 2026-12-28

- Replici puse la 0 de mana: Argo CD a refacut Redis in 3 secunde.
- Oprit 3 minute, cu Argo CD in pauza: 0 cereri esuate din 890, 0 reporniri, alerta dupa aproape 3 minute.
