# Cum functioneaza platforma

Pentru fiecare componenta: o diagrama, ce face si fisierul in care e definita. Ansamblul, pe o singura diagrama: [etapele proiectului](etape.md).

1. [Arhitectura clusterului](#1-arhitectura-clusterului)
2. [Din Git in cluster](#2-din-git-in-cluster)
3. [Inlocuirea unui pod](#3-inlocuirea-unui-pod)
4. [Scalarea automata](#4-scalarea-automata)
5. [Traficul catre aplicatie](#5-traficul-catre-aplicatie)
6. [Verificarile de sanatate](#6-verificarile-de-sanatate)
7. [Evenimentele in timp real](#7-evenimentele-in-timp-real)
8. [Secretele](#8-secretele)
9. [Livrarea unei versiuni](#9-livrarea-unei-versiuni)
10. [Monitorizarea](#10-monitorizarea)
11. [Backup si restore](#11-backup-si-restore)
12. [Termeni](#12-termeni)

## 1. Arhitectura clusterului

```mermaid
flowchart TB
  git[/"Repo glyese-infra<br/>configuratia declarativa"/]
  om([Freelens, kubectl])
  subgraph vm["Cluster k3s, un singur nod (VM)"]
    argo["Argo CD"]
    api{{"API server"}}
    db[("SQLite<br/>starea clusterului")]
    ctrl["Controllere<br/>Deployment, HPA, Job"]
    kub["kubelet"]
    pods["Pod-uri<br/>aplicatia, PostgreSQL, Redis"]
  end
  git -- sincronizare --> argo
  argo --> api
  om --> api
  api <--> db
  api <--> ctrl
  api <--> kub
  kub -- porneste containerele --> pods
```

- **API server**: singurul punct de acces la starea clusterului. Autentifica, valideaza si salveaza orice modificare.
- **SQLite**: pastreaza starea clusterului. E varianta implicita in k3s cu un singur server; clusterele cu mai multe servere folosesc **etcd**.
- **Controllere**: compara continuu starea dorita cu starea reala si corecteaza diferentele.
- **kubelet**: agentul de pe nod, care porneste si verifica containerele.

Datele aplicatiei sunt separate de starea clusterului si stau in PostgreSQL.

**Pe scurt:** Kubernetes e declarativ. Configuratia descrie starea dorita, iar controllerele o mentin.

## 2. Din Git in cluster

Exemplu: numarul de replici, intre 2 si 4.

```mermaid
flowchart LR
  v[/"values.yaml<br/>minReplicas: 2<br/>maxReplicas: 4"/] --> argo["Argo CD<br/>randeaza chart-ul Helm"]
  argo --> api{{"API server"}}
  api --> hpa["Controller HPA"]
  hpa -- seteaza replicas --> dep["Deployment"]
  dep --> pods["2-4 pod-uri"]
```

- **Helm** combina sabloanele din chart cu valorile mediului si genereaza manifestele Kubernetes.
- **Argo CD** compara manifestele cu starea din cluster si aplica diferentele.
- **selfHeal**: modificarile manuale din cluster sunt readuse la configuratia din Git.
- **prune**: resursele sterse din Git sunt sterse si din cluster.

**In repo:** [values.yaml](../environments/dev/values.yaml), [hpa.yaml](../charts/glyese/templates/hpa.yaml), [aplicatiile Argo CD](../apps)

**Pe scurt:** Git e sursa adevarului, iar istoricul din Git e istoricul livrarilor.

## 3. Inlocuirea unui pod

```mermaid
sequenceDiagram
  participant S as Service
  participant A as Pod A
  participant B as Pod B
  participant K as ReplicaSet
  participant C as Pod C
  Note over A,B: replici dorite 2, disponibile 2
  A--xS: Pod A e oprit
  S->>B: tot traficul merge la Pod B
  Note over K: replici dorite 2, disponibile 1
  K->>C: creeaza Pod C
  C-->>S: readiness reusit
  S->>C: primeste trafic
  Note over B,C: replici dorite 2, disponibile 2
```

- **Deployment** administreaza versiunile aplicatiei prin **ReplicaSet**, care mentine numarul de replici.
- La o oprire planificata, pod-ul primeste SIGTERM, finalizeaza cererile in curs, apoi se inchide. `preStop` intarzie oprirea pana cand pod-ul e scos din Service.

**Rezultat testat:** pod inlocuit in 5 secunde, 0 cereri esuate din 222.

**In repo:** [deployment.yaml](../charts/glyese/templates/deployment.yaml), [site-oprit.md](runbooks/site-oprit.md)

**Pe scurt:** pod-urile sunt efemere, iar ReplicaSet-ul mentine numarul cerut.

## 4. Scalarea automata

```mermaid
flowchart LR
  m["metrics-server<br/>consumul de procesor"] --> q{"Media depaseste<br/>70% din requests?"}
  q -- da --> sus["Creste numarul de replici<br/>maximum 4"]
  q -- "nu, timp de 5 minute" --> jos["Reduce numarul de replici<br/>minimum 2"]
```

- Procentul se calculeaza din procesorul rezervat fiecarui pod (`requests`), aici 250m, adica un sfert de nucleu.
- Reducerea asteapta 5 minute, pentru a evita oscilatiile la varfuri scurte.
- **PDB** (PodDisruptionBudget) pastreaza cel putin un pod disponibil la opriri planificate, de exemplu la golirea unui nod.

**Rezultat testat:** la 40 de utilizatori simultani, scalare de la 2 la 4 replici, 0 cereri esuate din 90.495.

**In repo:** [hpa.yaml](../charts/glyese/templates/hpa.yaml), [pdb.yaml](../charts/glyese/templates/pdb.yaml), [testul de incarcare](../tests/load/pagini.js)

**Pe scurt:** HPA ajusteaza numarul de replici dupa incarcare, PDB limiteaza cate pot fi oprite simultan.

## 5. Traficul catre aplicatie

```mermaid
flowchart LR
  b([Browser]) -- glyese.localhost --> t["Traefik<br/>Ingress controller"]
  t --> s["Service glyese"]
  s --> p1["Pod A<br/>ready"]
  s --> p2["Pod B<br/>ready"]
  s -. exclus .- p3["Pod C<br/>not ready"]
```

- **Ingress** defineste regula de rutare: domeniul `glyese.localhost` catre Service-ul `glyese`. **Traefik** o aplica.
- **Service** ofera un nume stabil si distribuie cererile doar catre pod-urile care trec verificarea readiness.
- **Sticky sessions**: un cookie pastreaza acelasi client pe acelasi pod, necesar pentru Socket.IO.

**In repo:** [ingress.yaml](../charts/glyese/templates/ingress.yaml), [service.yaml](../charts/glyese/templates/service.yaml)

**Pe scurt:** adresele pod-urilor se schimba, adresa Service-ului ramane stabila.

## 6. Verificarile de sanatate

```mermaid
flowchart LR
  start["Pod nou"] --> st{"startup<br/>a pornit?"}
  st -- da --> rd{"readiness<br/>poate primi trafic?"}
  rd -- da --> in["Inclus in Service"]
  rd -- nu --> out["Exclus din Service,<br/>fara repornire"]
  st -- da --> lv{"liveness<br/>raspunde procesul?"}
  lv -- "nu, 3 verificari" --> re["Container repornit"]
```

- **startup**: amana celelalte verificari pana cand aplicatia a pornit.
- **readiness**: verifica aplicatia si conexiunea la baza de date.
- **liveness**: verifica doar procesul. Daca ar include baza, o indisponibilitate a ei ar reporni inutil toate pod-urile.

**Rezultat testat:** baza oprita 4 minute, 0 reporniri ale aplicatiei, revenire automata in 15 secunde dupa pornirea bazei.

**In repo:** [deployment.yaml](../charts/glyese/templates/deployment.yaml), [baza-oprita.md](runbooks/baza-oprita.md)

**Pe scurt:** readiness controleaza traficul, liveness controleaza repornirea.

## 7. Evenimentele in timp real

```mermaid
flowchart LR
  ana([Client 1]) -- mesaj --> p1["Pod A"]
  p1 -- publish --> r[("Redis<br/>pub/sub")]
  r -- subscribe --> p2["Pod B"]
  p2 -- eveniment Socket.IO --> dan([Client 2])
```

Fiecare client e conectat la un singur pod. Adaptorul Redis pentru Socket.IO transmite evenimentele intre pod-uri, astfel incat ajung la toti clientii, indiferent de pod-ul la care sunt conectati. Mesajele se salveaza in PostgreSQL; Redis doar le transmite.

**NetworkPolicy** permite accesul la Redis doar din pod-urile aplicatiei.

**Rezultat testat:** Redis oprit 3 minute, 0 cereri HTTP esuate din 890. In acest interval, evenimentele live nu trec de la un pod la altul.

**In repo:** [redis.yaml](../charts/glyese/templates/redis.yaml), [decizia 0005](adr/0005-redis-socket-io.md)

**Pe scurt:** scalarea orizontala a conexiunilor WebSocket cere un canal comun intre instante.

## 8. Secretele

```mermaid
flowchart LR
  val["Valoare in clar"] -- "kubeseal<br/>cheia publica" --> enc[/"SealedSecret<br/>criptat, in Git"/]
  enc --> argo["Argo CD"]
  argo --> ss["Controller Sealed Secrets<br/>cheia privata"]
  ss --> sec["Secret<br/>in cluster"]
  sec --> pod["Pod"]
```

- Criptarea e asimetrica: oricine poate cripta cu cheia publica, doar controller-ul din cluster poate decripta.
- Cheia privata nu ajunge in Git. O copie de siguranta e pastrata in afara repo-ului.

**In repo:** [sealed-secrets.md](sealed-secrets.md), [decizia 0004](adr/0004-sealed-secrets.md)

**Pe scurt:** in Git exista doar valori criptate, deci repo-ul poate fi public.

## 9. Livrarea unei versiuni

```mermaid
flowchart TB
  subgraph ci["CI: GitHub Actions"]
    direction LR
    c["Commit"] --> t["Lint, tipuri,<br/>teste"] --> i["Imagine<br/>in GHCR"] --> s["Scanare<br/>Trivy"] --> g["SBOM,<br/>semnatura cosign"]
  end
  subgraph cd["CD: Argo CD"]
    direction LR
    a["Sincronizare"] --> m["Job de migrare<br/>a bazei"] --> n["Pod nou<br/>ready"] --> o["Pod vechi<br/>oprit"]
  end
  ci -- tag-ul imaginii, scris in Git --> cd
```

- Un pas esuat opreste livrarea, iar versiunea curenta ramane activa.
- **Rolling update**: un pod vechi e oprit doar dupa ce unul nou trece verificarea readiness.
- CI-ul nu are acces la cluster. Argo CD preia configuratia din Git (model pull).
- Rollback: `git revert` pe tag-ul imaginii.

**Rezultat testat:** rolling update complet in 9 secunde, sub trafic, 0 cereri esuate din 489.

**In repo:** [migrate-job.yaml](../charts/glyese/templates/migrate-job.yaml), [decizia 0002](adr/0002-argo-cd.md), [decizia 0006](adr/0006-ghcr-cosign.md)

**Pe scurt:** CI-ul verifica si construieste imaginea, Argo CD o livreaza.

### Cine face fiecare pas

```mermaid
sequenceDiagram
  participant CI as GitHub Actions
  participant R as GHCR
  participant G as glyese-infra
  participant A as Argo CD
  participant K as Kubernetes
  participant H as HPA
  CI->>R: urca imaginea
  CI->>CI: scanare Trivy, SBOM
  CI->>R: semnatura cosign
  CI->>G: commit cu tag-ul nou
  A->>G: citeste configuratia
  G-->>A: tag nou
  A->>K: porneste Job-ul de migrare
  K->>R: descarca imaginea
  K-->>A: migrare reusita
  A->>K: actualizeaza Deployment-ul
  K->>K: rolling update
  Note over K,H: independent de livrare
  H->>K: ajusteaza numarul de replici
```

- **GitHub Actions** scrie tag-ul in Git doar daca scanarea si semnarea au reusit.
- **Argo CD** urmareste repo-ul de configuratie, unde tag-ul nou apare ca un commit obisnuit. Registrul de imagini nu e urmarit.
- **Kubernetes** descarca imaginea si creeaza pod-urile noi, prin Deployment si ReplicaSet, la numarul de replici din acel moment.
- **HPA** ruleaza in Kubernetes si schimba doar numarul de replici, dupa consumul de procesor.
- Semnatura nu e verificata inca de cluster la pornirea pod-urilor.

### Scanarea imaginii (Trivy)

```mermaid
flowchart LR
  i["Imagine noua<br/>in GHCR"] --> t{"Trivy: HIGH sau<br/>CRITICAL, cu reparatie<br/>disponibila?"}
  cve[("Baza de date<br/>CVE")] --> t
  t -- nu --> s["SBOM si<br/>semnatura cosign"] --> g["Tag nou in Git,<br/>Argo CD livreaza"]
  t -- da --> x["CI oprit,<br/>ramane versiunea veche"]
  x --> f["Pachet actualizat,<br/>commit nou"]
```

- **Trivy** citeste lista pachetelor din imagine (Alpine, Node.js, dependentele npm) si o compara cu vulnerabilitatile publicate (**CVE**).
- Sunt blocate doar vulnerabilitatile care au deja o versiune reparata, deci cele pentru care exista o actiune.
- O imagine respinsa ramane in GHCR, dar nu e semnata si tag-ul ei nu ajunge in Git, deci nu ajunge in cluster.
- Scanarea acopera pachetele. Codul aplicatiei e verificat separat, prin lint, tipuri si teste.

**Pe scurt:** nicio versiune cu vulnerabilitati grave si reparabile nu e livrata.

### SBOM si semnatura (cosign)

```mermaid
sequenceDiagram
  participant CI as GitHub Actions
  participant F as Fulcio
  participant R as GHCR
  participant L as Rekor
  CI->>R: citeste pachetele din imagine
  CI->>CI: genereaza SBOM-ul
  CI->>F: identitatea workflow-ului (OIDC)
  F-->>CI: certificat temporar
  CI->>CI: semneaza digest-ul imaginii
  CI->>R: semnatura si SBOM-ul atestat
  CI->>L: inregistrare in jurnalul public
  Note over CI: cheia temporara nu se pastreaza
```

- **SBOM** (Software Bill of Materials) e lista pachetelor din imagine, cu versiuni, in format SPDX. La o vulnerabilitate noua, arata imediat daca versiunea livrata e afectata.
- **cosign** semneaza **digest-ul**, adica amprenta SHA-256 a continutului. Orice modificare a imaginii schimba amprenta, iar semnatura nu mai corespunde.
- Semnarea e fara cheie permanenta: **Fulcio** (Sigstore) emite un certificat temporar, legat de identitatea workflow-ului din GitHub.
- Semnatura si SBOM-ul atestat stau in GHCR, langa imagine. **Rekor** pastreaza dovada publica a semnarii.
- SBOM-ul e si artefact al rularii CI, pastrat 30 de zile.

**Pe scurt:** SBOM-ul arata ce contine imaginea, semnatura arata cine a construit-o si ca a ramas nemodificata.

## 10. Monitorizarea

```mermaid
flowchart LR
  tr["Traefik<br/>cereri, erori, latenta"] --> p[("Prometheus")]
  k["Kubernetes<br/>pod-uri, procesor, memorie"] --> p
  d["PostgreSQL<br/>conexiuni, backup"] --> p
  p --> g["Grafana<br/>dashboard-uri"]
  p -- regula de alerta --> al["Alertmanager"]
  al --> rb["Runbook<br/>pasii de remediere"]
```

- **Prometheus** colecteaza periodic metricile si evalueaza regulile de alerta.
- **Grafana** afiseaza cele patru semnale de baza: trafic, erori, latenta, saturatie.
- **Alertmanager** grupeaza alertele. Fiecare alerta contine linkul catre runbook-ul ei.

**In repo:** [alertele](../charts/glyese/templates/monitoring.yaml), [dashboard-urile](../charts/glyese/dashboards), [runbook-urile](runbooks/README.md)

**Pe scurt:** metricile arata starea, alertele semnaleaza abaterile, runbook-urile descriu remedierea.

## 11. Backup si restore

```mermaid
flowchart LR
  db[("PostgreSQL")] -- "WAL, continuu" --> s3[("Stocare S3<br/>RustFS")]
  db -- backup complet, zilnic --> s3
  s3 -- "restore (PITR)" --> copy[("Cluster separat")]
  copy -- comparat cu originalul --> db
```

- **WAL** (write-ahead log) contine fiecare modificare a bazei. Impreuna cu backup-ul complet, permite refacerea la un moment ales (**PITR**).
- **RPO**, pierderea maxima de date: cel mult 5 minute.
- **RTO**, durata refacerii: sub un minut, pe baza de test.

**Rezultat testat:** restore intr-un cluster separat, cu acelasi numar de randuri in toate cele 18 tabele.

**In repo:** [backup.yaml](../charts/glyese/templates/backup.yaml), [restore-test.sh](../scripts/restore-test.sh), [refacerea-bazei.md](runbooks/refacerea-bazei.md)

**Pe scurt:** un backup e valid doar dupa un restore testat.

## 12. Termeni

| Termen | Definitie |
|---|---|
| Cluster | ansamblul de noduri administrat de Kubernetes |
| Nod | masina, fizica sau virtuala, pe care ruleaza pod-urile |
| Pod | cea mai mica unitate de rulare: unul sau mai multe containere |
| Replica | o instanta a aceluiasi pod |
| Deployment | defineste versiunea aplicatiei si modul in care e actualizata |
| ReplicaSet | mentine numarul de replici cerut |
| HPA | ajusteaza numarul de replici dupa consumul de resurse |
| PDB | numarul minim de pod-uri disponibile la opriri planificate |
| Service | adresa stabila si distribuirea traficului catre pod-uri |
| Ingress | regula de rutare a traficului HTTP din afara clusterului |
| Job | ruleaza o sarcina pana la finalizare |
| Namespace | separarea logica a resurselor din cluster |
| Helm chart | sabloane de manifeste, completate cu valorile mediului |
| Operator | controller care administreaza o aplicatie, aici PostgreSQL prin CloudNativePG |
| GitOps | configuratia din Git e aplicata automat in cluster |
| CVE | vulnerabilitate cunoscuta, cu identificator public |
| SBOM | lista pachetelor si a versiunilor din imagine |
