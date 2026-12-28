# Deciziile de arhitectura (ADR)

Cate o decizie pe fisier: contextul, ce s-a ales, ce alte variante erau si ce urmeaza din alegere.

| | Decizia |
|---|---|
| [0001](0001-k3s-local.md) | Un cluster k3s local, fara cloud platit |
| [0002](0002-argo-cd.md) | Livrarea prin Argo CD, trasa din Git |
| [0003](0003-cloudnative-pg.md) | PostgreSQL administrat de CloudNativePG |
| [0004](0004-sealed-secrets.md) | Secretele criptate in Git, cu Sealed Secrets |
| [0005](0005-redis-socket-io.md) | Redis pentru timpul real intre pod-uri |
| [0006](0006-ghcr-cosign.md) | Imaginile in GHCR, scanate si semnate |
| [0007](0007-productia-pe-railway.md) | Productia ramane pe Railway |
| [0008](0008-rustfs.md) | Backup-ul in RustFS, prin pluginul Barman Cloud |
