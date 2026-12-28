# 0003: PostgreSQL administrat de CloudNativePG

## Contextul

Aplicatia are nevoie de PostgreSQL 16, cu parola, backup, metrici si refacere, fara administrare manuala.

## Decizia

Operatorul CloudNativePG. Baza e descrisa intr-un obiect `Cluster`; operatorul face pod-ul, contul, certificatele si backup-ul.

## Alternativele

- **StatefulSet scris de mana**: control complet, dar backup-ul, refacerea si trecerea pe alta instanta raman de scris.
- **Baza gestionata din cloud**: cea mai putina munca, cu plata lunara.
- **Alti operatori (Zalando, Crunchy)**: maturi; CloudNativePG nu depinde de Patroni si e proiect CNCF.

## Consecintele

- Trecerea la trei instante inseamna o singura cifra in `values.yaml`.
- Aplicatia citeste adresa bazei din secretul facut de operator, deci parola nu trece prin nimeni.
- Actualizarile operatorului trebuie urmarite: 1.32 scoate backup-ul inclus, inlocuit aici de la inceput cu pluginul ([0008](0008-rustfs.md)).
