# Cahier des charges d'exploitation : SalleBook

SalleBook permet de réserver les salles de l'école. L'équipe de développement vous livre l'application « prête pour la production ».
**Elle ne l'est pas.** Votre rôle d'administrateur : la faire fonctionner et la rendre conforme à ce document.

**Ce document fait foi.** Ce qui n'est pas conforme est un incident. Ce qui est conforme, même si cela a l'air étrange, n'en est pas un.

## L'architecture attendue

```
 Navigateur ──► proxy (nginx, port 8080 de l'hôte)
                   ├── /        ► page web statique
                   └── /api/... ► api (Python, port 8000, interne)
                                     └──► db (PostgreSQL, port 5432, interne)
```

- Le **proxy** est le seul point d'entrée. Il est sur le réseau `frontend`.
- L'**API** parle au proxy (réseau `frontend`) et à la base (réseau `backend`).
- La **base** est uniquement sur le réseau `backend`.

## Les exigences

### Fonctionnement

| N° | Exigence | Comment le vérifier |
|----|----------|---------------------|
| E1 | Le site répond sur `http://localhost:8080`. | Navigateur, ou `./smoke-test.sh` |
| E2 | `/api/health` répond `{"status": "ok", "db": "ok"}` avec le code HTTP 200. | `curl http://localhost:8080/api/health` |
| E3 | `/api/salles` renvoie les 5 salles : A101, B204, C302, LABO, AMPHI. | `curl http://localhost:8080/api/salles` |
| E4 | On peut créer une réservation, et elle apparaît dans `/api/reservations`. | Formulaire du site, ou `./smoke-test.sh` |

### Robustesse

| N° | Exigence | Comment le vérifier |
|----|----------|---------------------|
| E5 | Les réservations **survivent** à un `docker compose down` suivi d'un `docker compose up -d` (sans l'option `-v`). | Créer une réservation, faire down puis up, vérifier qu'elle est toujours là. |
| E6 | Sur une machine neuve, un seul `docker compose up -d` démarre **tout** du premier coup, sans relance manuelle. | `docker compose down -v`, puis `docker compose up -d`, puis `docker compose ps` |
| E7 | Si un conteneur s'arrête brutalement, ou si Docker redémarre, les trois services **repartent seuls**. | `docker kill <conteneur>`, attendre, puis `docker compose ps` |
| E8 | La base a un **healthcheck**. L'API ne démarre qu'une fois la base déclarée **healthy**. | `docker compose ps` affiche `(healthy)` pour la base |
| E9 | **Seul le proxy** est joignable depuis l'hôte. Ni l'API ni la base ne publient de port. | `docker compose ps` (colonne PORTS), `./smoke-test.sh` |

### Sécurité et bonnes pratiques

| N° | Exigence | Comment le vérifier |
|----|----------|---------------------|
| E10 | **Aucun mot de passe** n'est écrit dans une image Docker. Les secrets viennent du fichier `.env`, qui reste sur la machine. | `docker history --no-trunc sallebook-api:1.0`, `docker image inspect sallebook-api:1.0` |
| E11 | Le processus de l'API ne tourne **pas en root**. | `docker compose exec api whoami` |
| E12 | L'image de l'API pèse **moins de 250 Mo**. | `docker images sallebook-api` |
| E13 | Toutes les images ont une **version figée**. Jamais de `latest` : on doit savoir exactement ce qui tourne en production. | Lire `docker-compose.yml` |
| E14 | L'API ne peut pas consommer plus de **256 Mo de RAM**. | `docker stats --no-stream` (colonne LIMIT) |

## Les livrables

1. Le dépôt corrigé : `docker-compose.yml`, `api/Dockerfile`, `proxy/nginx.conf`, et tout fichier utile.
2. Le fichier `docs/RUNBOOK.md` complété : **un incident par ligne**, avec le symptôme, le diagnostic, la cause et la correction.
3. La démonstration : `./smoke-test.sh` entièrement en OK, puis la vérification des exigences à la main.
