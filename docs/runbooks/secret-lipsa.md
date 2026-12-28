# Un secret lipseste

**Alerta:** `GlyeseTooFewPods` (pod-urile noi nu pornesc)

## Simptomul

Pod-urile pornite merg mai departe. Cele noi raman in `CreateContainerConfigError`.

## Cum confirmi

```bash
kubectl -n glyese get secret,sealedsecret
kubectl -n glyese describe pod <pod>           # "secret ... not found"
kubectl -n kube-system logs deploy/sealed-secrets-controller --tail=20
```

## Cum repari

- Secretul a fost sters: controller-ul Sealed Secrets il reface singur din textul criptat.
- In jurnalul lui apare `no key could decrypt secret`: clusterul are alta cheie privata. Pune cheia salvata si reporneste controller-ul:

  ```bash
  kubectl apply -f ~/.config/glyese-infra/sealed-secrets-key.yaml
  kubectl -n kube-system rollout restart deploy sealed-secrets-controller
  ```

- Cheia e pierduta: cripteaza din nou fiecare valoare ([sealed-secrets.md](../sealed-secrets.md)).

## Cum previi

O copie a cheii private in afara clusterului, verificata la fiecare cluster nou.

## Testat pe 2026-12-28

`glyese-auth` sters: refacut in 2 secunde, cu aceeasi valoare. Un pod web pornit imediat dupa a fost gata normal, 0 cereri esuate din 446.
