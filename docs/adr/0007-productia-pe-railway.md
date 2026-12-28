# 0007: Productia ramane pe Railway

## Contextul

Site-ul firmei ruleaza deja pe Railway, cu costuri mici si fara administrare.

## Decizia

Kubernetes e un mediu separat, cu baza si date de test proprii. Acelasi push porneste doua livrari independente: Railway si acest cluster.

## Alternativele

- **Mutarea productiei pe Kubernetes**: ar cere noduri platite, TLS public, monitorizare din afara si cineva disponibil la alerte.
- **Doar Railway**: suficient pentru trafic, fara experienta cu Kubernetes.

## Consecintele

- Niciun test de aici nu poate afecta clientii.
- O mutare viitoare are drumul pregatit: un mediu nou in `environments/`, cert-manager pentru TLS, S3 extern.
- Cele doua medii pornesc altfel migrarile: Railway in container, aici intr-un Job separat.
