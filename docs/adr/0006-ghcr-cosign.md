# 0006: Imaginile in GHCR, scanate si semnate

## Contextul

Codul aplicatiei e privat, iar clusterul trebuie sa ruleze doar imagini construite si verificate de CI.

## Decizia

GitHub Actions publica imaginea in GHCR, cu tag-ul commit-ului. Trivy opreste livrarea la vulnerabilitati HIGH sau CRITICAL care au reparatie. Imaginea primeste un SBOM si o semnatura cosign fara cheie, legata de identitatea workflow-ului.

## Alternativele

- **Docker Hub**: limite de descarcare si inca un cont.
- **Harbor in cluster**: scanare si semnaturi incluse, dar mult de administrat pentru o singura imagine.
- **cosign cu cheie proprie**: o cheie in plus de pastrat si de rotit.

## Consecintele

- Tag-ul spune exact din ce commit vine versiunea.
- Raman doar ultimele doua imagini, in limita gratuita: revenirea la o versiune mai veche cere o construire noua.
- Semnatura e pusa, dar clusterul nu o verifica inca la pornire; pasul urmator ar fi o regula de admitere (Kyverno sau policy-controller).
