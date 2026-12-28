# 2026-11-29: site-ul oprit de o migrare aplicata inaintea codului

Fara vinovati: documentul descrie ce a permis sistemul, ca sa nu se repete.

## Ce s-a intamplat

O migrare noua a fost aplicata pe baza de productie (Railway) inainte ca versiunea care o contine sa fie livrata. Codul vechi rula mai departe, fara probleme vizibile. La prima repornire a containerului, site-ul nu a mai pornit.

## Cauza

La pornire, containerul rula migrarile knex. Knex compara lista din baza cu fisierele din imagine si se opreste daca baza are o migrare pe care imaginea nu o are: `The migration directory is corrupt`. Orice repornire a codului vechi (livrare noua, mutarea regiunii, o cadere) devenea astfel o oprire a site-ului.

## De ce nu s-a vazut din timp

Problema a stat ascunsa intre aplicarea migrarii si urmatoarea repornire. Nimic nu verifica daca baza si imaginea se potrivesc.

## Ce s-a schimbat

| Masura | Unde |
|---|---|
| O migrare ajunge in productie doar prin livrarea codului care o contine | regula de lucru a proiectului |
| Pe Kubernetes, migrarile ruleaza intr-un Job, inaintea pod-urilor noi; serverul nu le mai ruleaza la pornire | `charts/glyese/templates/migrate-job.yaml` |
| O repornire a pod-urilor nu mai depinde de migrari | `command` in `charts/glyese/templates/deployment.yaml` |
| Alerta cand Job-ul esueaza | `GlyeseMigrationFailed` |
| Incidentul reprodus intentionat, cu site-ul sus tot timpul | [runbook](../runbooks/migrare-esuata.md) |

## Ce am invatat

Baza si codul se schimba in momente diferite, deci fiecare migrare trebuie sa mearga si cu versiunea veche a aplicatiei.
