# Runbook d'incidents : groupe [nom du groupe]

Membres : Mohammadou Soudaïsi, [prénom nom], [prénom nom]

Un runbook est le carnet de bord de l'administrateur : la prochaine personne d'astreinte doit pouvoir résoudre le même problème en lisant votre ligne.

| N° | Exigence | Symptôme observé | Commandes de diagnostic | Cause | Correction (fichier et modification) | Vérification |
|----|----------|------------------|-------------------------|-------|--------------------------------------|--------------|
| 1 | E1 | La page http://localhost:8080 ne se charge pas, smoke test E1 en échec | `docker compose ps`, `docker compose exec proxy cat /etc/nginx/conf.d/default.conf` | Le port 8080 de l'hôte est relié au port 8080 du conteneur, alors que nginx écoute sur le port 80 | `docker-compose.yml`, service proxy : `"8080:8080"` remplacé par `"8080:80"` | La page SalleBook s'affiche, smoke test E1 OK |
| 2 | E2 | Le service api s'arrête au démarrage (Exited), impossible de résoudre l'hôte `database` | `docker compose ps -a`, `docker compose logs api` | La variable `DB_HOST` vaut `database`, mais le service de la base s'appelle `db` | `docker-compose.yml`, service api : `DB_HOST: database` remplacé par `DB_HOST: db` | `docker compose logs api` ne montre plus d'erreur de résolution |
| 3 | E2 | L'API ne trouve toujours pas la base, même avec le bon nom | `docker network inspect panneenprod_backend`, `docker compose exec api getent hosts db` | L'API n'est branchée que sur le réseau `frontend`, la base n'est que sur `backend` : ils ne se voient pas | `docker-compose.yml`, service api : ajout de `backend` dans `networks` | `/api/health` répond `{"db": "ok", "status": "ok"}` |
| 4 | E2 | `/api/health` répond 502 Bad Gateway alors que l'API tourne | `docker compose logs proxy`, `docker compose logs api` (gunicorn écoute sur `127.0.0.1:8000`) | gunicorn n'écoute que sur l'interface locale du conteneur, le proxy ne peut pas le joindre par le réseau | `api/Dockerfile` : `--bind 127.0.0.1:8000` remplacé par `--bind 0.0.0.0:8000` | Le proxy obtient une réponse de l'API |
| 5 | E2 | `/api/health` répond toujours 502, le proxy tente le port 5000 | `docker compose logs proxy` (connexion refusée vers `api:5000`) | nginx transmet les requêtes au port 5000, alors que l'API écoute sur le port 8000 | `proxy/nginx.conf` : `http://api:5000` remplacé par `http://api:8000` | `curl http://localhost:8080/api/health` renvoie 200 et `"db": "ok"`, smoke test E2 OK |
| 6 | E3 | `/api/salles` répond 500 : la table `salles` n'existe pas | `docker compose exec db psql -U sallebook -c "\dt"`, `docker compose logs db` | `init.sql` est monté dans `/docker-entrypoint-initdb/` au lieu de `/docker-entrypoint-initdb.d/` : PostgreSQL ne l'exécute jamais | `docker-compose.yml`, service db : chemin corrigé en `/docker-entrypoint-initdb.d/init.sql` (puis `docker compose down -v` pour repartir d'une base vide) | `/api/salles` renvoie les 5 salles, smoke test E3 OK |
| 7 | E5 | Les réservations disparaissent après `docker compose down` puis `up -d` | `docker volume ls`, `docker inspect` du conteneur db (section Mounts) | Aucun volume nommé pour les données : la base écrit dans un volume anonyme, remplacé à chaque recréation du conteneur | `docker-compose.yml` : ajout de `db-data:/var/lib/postgresql/data` au service db et du volume `db-data` en bas du fichier | Une réservation créée survit à `down` puis `up -d` |
| 8 | E6, E8 | Au premier lancement, l'API démarre avant que la base soit prête et s'arrête ; pas de `(healthy)` sur la base | `docker compose ps` (pas d'état healthy), `docker compose logs api` | Pas de healthcheck sur la base, et `depends_on` attend seulement le démarrage du conteneur, pas que la base accepte des connexions | `docker-compose.yml` : healthcheck `pg_isready -h 127.0.0.1` sur db, et `depends_on: db: condition: service_healthy` sur api | Après `down -v` puis `up -d`, tout démarre seul, db affiche `(healthy)` |
| 9 | E7 | Après `docker kill` sur l'API ou la base, le conteneur reste arrêté | `docker kill panneenprod-api-1`, puis `docker compose ps -a` | Seul le proxy avait une politique de redémarrage | `docker-compose.yml` : `restart: unless-stopped` ajouté à api et db | Après `docker kill`, le conteneur repart seul en quelques secondes |
| 10 | E9 | Le port 5432 de la base est joignable depuis l'hôte, smoke test E9 en échec | `docker compose ps` (colonne PORTS) | Le service db publie `5432:5432` | `docker-compose.yml`, service db : suppression du bloc `ports` | Seul le proxy a un port dans `docker compose ps`, smoke test E9 OK |
| 11 | E10 | Le mot de passe de la base est lisible dans l'image | `docker history --no-trunc sallebook-api:1.0`, `docker image inspect sallebook-api:1.0` | `ENV DB_PASSWORD=sallebook2026` est écrit en dur dans le Dockerfile | `api/Dockerfile` : ligne `ENV` supprimée ; `docker-compose.yml` : `DB_PASSWORD: ${POSTGRES_PASSWORD}` lu depuis `.env` ; `.env` ajouté au `.gitignore` | Aucun mot de passe dans `docker history` ni `docker image inspect` |
| 12 | E11 | Le processus de l'API tourne en root | `docker compose exec api whoami` (répond `root`) | Aucune instruction `USER` dans le Dockerfile | `api/Dockerfile` : création de l'utilisateur `appuser` (`useradd`) puis `USER appuser` | `docker compose exec api whoami` répond `appuser` |
| 13 | E12 | L'image de l'API pèse environ 1 Go | `docker images sallebook-api` | Image de base `python:3.12` complète (compilateurs, outils de développement) | `api/Dockerfile` : `FROM python:3.12` remplacé par `FROM python:3.12-slim` | `docker images sallebook-api` affiche moins de 250 Mo |
| 14 | E13 | La version de PostgreSQL n'est pas maîtrisée | Lecture de `docker-compose.yml` | `postgres:latest` : la version change à chaque nouvelle sortie | `docker-compose.yml` : `postgres:latest` remplacé par `postgres:17` | Plus aucun `latest` dans `docker-compose.yml` |
| 15 | E14 | L'API n'a pas de limite de mémoire | `docker stats --no-stream` (LIMIT = toute la RAM de la VM Docker) | Aucune limite de ressources sur le service api | `docker-compose.yml`, service api : `deploy.resources.limits.memory: 256M` | `docker stats --no-stream` affiche `256MiB` dans la colonne LIMIT pour l'API |

## Fausses pistes

Ce qu'on a cru être un problème, et comment on a vérifié que ce n'en était pas un.

| Ce qu'on soupçonnait | Pourquoi c'était correct |
|----------------------|--------------------------|
| Le mot de passe en clair dans `.env` | Le cahier des charges demande que les secrets viennent de `.env`, qui reste sur la machine. Le problème était le mot de passe dans l'image, pas dans `.env`. On a seulement ajouté `.env` au `.gitignore` pour qu'il ne parte pas sur Git. |
| `expose: "8000"` sur l'API, alors que E9 interdit de publier un port | `expose` documente le port pour les autres conteneurs, il ne publie rien sur l'hôte. `docker compose ps` ne montre aucun port publié pour l'API. |
| `listen 80` dans `nginx.conf` alors que le site est sur le port 8080 | nginx écoute bien sur 80 dans le conteneur. L'erreur était dans la correspondance de ports de `docker-compose.yml` (`8080:8080`), corrigée en `8080:80`. |
| `resolver 127.0.0.11` dans `nginx.conf` | C'est l'adresse du DNS interne de Docker. Il permet à nginx de démarrer même si l'API est arrêtée (502 au lieu d'un plantage). |
| `build` et `image: sallebook-api:1.0` sur le même service | `image` donne simplement un nom et une version figée à l'image construite. C'est même nécessaire pour la pousser sur Docker Hub au TP 3. |

## Ce qu'on a appris

- Lire les journaux (`docker compose logs`) avant de modifier quoi que ce soit : la plupart des causes y sont écrites.
- Sur un réseau Docker, les services se trouvent par leur nom, mais seulement s'ils partagent un réseau.
- `depends_on` seul n'attend pas qu'un service soit prêt : il faut un healthcheck et `condition: service_healthy`.
- Un secret ne doit jamais être écrit dans une image : toute personne qui récupère l'image peut le lire avec `docker history`.
- Sans volume nommé, les données d'une base disparaissent avec son conteneur.
