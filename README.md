# Kit « Panne en prod » : SalleBook

L'équipe de développement vient de vous livrer SalleBook, une application de réservation de salles, avec ce message :

> « C'est prêt pour la prod, il suffit de lancer `docker compose up -d`. »

Ce n'est pas prêt. Votre mission : **la faire fonctionner et la rendre conforme au cahier des charges d'exploitation**, en documentant chaque incident dans un runbook.

Combien d'incidents ? On ne vous le dit pas. Et attention : certaines choses ont l'air fausses mais sont correctes.

## Contenu

```
PanneEnProd/
├── docker-compose.yml     Les trois services : proxy, api, db
├── .env                   Les variables (nom de base, utilisateur, mot de passe)
├── api/                   L'API Python (Flask) et son Dockerfile
├── proxy/                 La configuration nginx et la page web
├── db/init.sql            La création des tables et des 5 salles
├── smoke-test.sh / .ps1   Un test rapide du service
└── docs/
    ├── CAHIER_DES_CHARGES.md   Les exigences E1 à E14 : votre référence
    └── RUNBOOK.md              Votre carnet d'incidents, à compléter
```

## Démarrer

Prérequis : Docker Desktop (ou Docker Engine) avec Docker Compose.

```bash
docker compose up -d --build
docker compose ps
```

Ouvrez ensuite http://localhost:8080 et lancez le test rapide :

```bash
./smoke-test.sh                                            # macOS, Linux, Git Bash
powershell -ExecutionPolicy Bypass -File .\smoke-test.ps1  # Windows PowerShell
```

## La méthode, pour chaque incident

1. **Observer** : `docker compose ps`, `docker compose logs <service>`, le navigateur, le smoke test.
2. **Inspecter** : `docker compose exec <service> sh`, `docker inspect`, `docker network inspect`.
3. **Comprendre** la cause, en la comparant au cahier des charges.
4. **Corriger** un seul fichier à la fois, puis `docker compose up -d --build`.
5. **Vérifier** que l'exigence est respectée et que rien d'autre n'a cassé.
6. **Documenter** une ligne dans `docs/RUNBOOK.md`, puis faire un commit.

## Commandes utiles

| Besoin | Commande |
|--------|----------|
| État des services | `docker compose ps` |
| Journaux d'un service | `docker compose logs -f api` |
| Reconstruire et relancer | `docker compose up -d --build` |
| Entrer dans un conteneur | `docker compose exec api sh` |
| Tout arrêter (garder les données) | `docker compose down` |
| Tout arrêter ET effacer les volumes | `docker compose down -v` |
| Voir les réseaux | `docker network ls`, `docker network inspect <réseau>` |
| Voir la taille des images | `docker images` |
| Voir l'historique d'une image | `docker history --no-trunc <image>` |
| Consommation des conteneurs | `docker stats --no-stream` |

Bon courage !
