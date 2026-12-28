# 0001: Un cluster k3s local, fara cloud platit

## Contextul

Platforma trebuia dusa pe Kubernetes cu unelte folosite in productie, fara niciun cost lunar.

## Decizia

k3s in Rancher Desktop, pe calculatorul de lucru, cu un singur nod. Tot ce e in repo e Kubernetes obisnuit si se poate muta pe alt cluster schimband valorile din `environments/`.

## Alternativele

- **EKS, GKE, AKS**: control plane gestionat si noduri reale, dar cu plata lunara.
- **kind sau minikube**: bune pentru teste scurte; k3s vine cu Traefik, disc local si metrics-server, deci e mai aproape de un cluster folosit zi de zi.
- **Docker Compose**: mai simplu, fara replici, fara livrare treptata, fara autovindecare.

## Consecintele

- Costul e zero si orice test distructiv e permis.
- Un singur nod: caderea lui opreste tot, iar PDB-ul si regulile de asezare a pod-urilor se pot dovedi doar partial.
- Clusterul merge doar cat e pornit calculatorul.
