# 0004: Secretele criptate in Git, cu Sealed Secrets

## Contextul

Repo-ul e public, iar GitOps cere ca tot ce ruleaza sa fie in Git, inclusiv secretele.

## Decizia

Sealed Secrets: valorile se cripteaza cu cheia publica a clusterului si doar controller-ul din cluster le poate decripta.

## Alternativele

- **External Secrets cu Vault sau un manager din cloud**: rotire si audit mai bune, dar inca un serviciu de tinut pornit si, de obicei, platit.
- **SOPS cu age**: la fel de sigur; decriptarea in Argo CD cere un plugin.
- **Secrete create de mana**: nu se pot reface din Git.

## Consecintele

- Criptarea e legata de numele si namespace-ul secretului.
- Cheia privata a clusterului devine piesa critica: o copie sta in afara repo-ului ([detalii](../sealed-secrets.md)).
- Un secret schimbat inseamna o criptare noua si un commit.
