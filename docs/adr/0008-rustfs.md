# 0008: Backup-ul in RustFS, prin pluginul Barman Cloud

## Contextul

Backup-urile bazei cer un depozit compatibil S3 in cluster. Alegerea obisnuita, MinIO, nu mai e intretinuta: repo-ul a fost arhivat in aprilie 2026 si imaginile oficiale nu se mai publica. In acelasi timp, CloudNativePG 1.32 scoate backup-ul inclus in operator.

## Decizia

RustFS ca depozit S3, intr-un namespace separat, si pluginul Barman Cloud, care cere cert-manager. Documentatia pluginului foloseste chiar RustFS in exemple.

## Alternativele

- **MinIO, ultima imagine ramasa**: fara reparatii de securitate.
- **SeaweedFS sau Garage**: intretinute, cu mai multa configurare pentru o singura instanta.
- **S3 extern (AWS, Backblaze, Cloudflare R2)**: varianta corecta pentru productie, cu cont si cost.

## Consecintele

- Refacerea e testata cu `scripts/restore-test.sh`, inclusiv la o secunda anume.
- Depozitul sta pe acelasi nod cu baza: protejeaza de greseli si de un disc de baza stricat, dar nu de pierderea calculatorului.
- Mutarea pe un S3 extern schimba doar adresa si contul.
- Contul folosit de baza e contul principal al depozitului; intr-un mediu real ar fi unul limitat la un bucket.
