# Application Conteneurisée — Docker

Application containerisée complète comprenant **3 services Docker** : une API Python Flask, une base de données PostgreSQL et un frontend servi par Nginx.

---

## 📁 Structure du projet

```
mon-projet/
├── api/
│   ├── app.py              # API Flask avec routes /status et /items
│   ├── requirements.txt    # Dépendances Python (flask, psycopg2-binary)
│   ├── Dockerfile          # Multi-étapes — image légère avec appuser non-root
│   └── .dockerignore
├── frontend/
│   ├── index.html          # Interface HTML avec appels JS vers l'API
│   ├── nginx.conf          # Reverse proxy /api/ → api:8080
│   ├── Dockerfile          # Multi-étapes — nginx:alpine avec appuser non-root
│   └── .dockerignore
├── db-init/
│   └── init.sql            # Création de la table items + données de test
├── docker-compose.yml      # Orchestration des 3 services
├── .env                    # Variables d'environnement (ne pas versionner)
├── build_and_deploy.sh     # Script de build et déploiement automatisé
└── .gitignore
```

---

## 🗂️ Description des fichiers

### `db-init/init.sql`

Initialise la base de données PostgreSQL au premier démarrage :
- Crée la table `items` avec les colonnes `id` (SERIAL PRIMARY KEY), `name` (VARCHAR 100, NOT NULL) et `description` (TEXT)
- Insère 2 lignes de données de test avec `ON CONFLICT DO NOTHING` pour éviter les doublons en cas de redémarrage

### `api/requirements.txt`

Dépendances Python nécessaires à l'API :
- `flask` — framework web
- `psycopg2-binary` — connecteur PostgreSQL

### `api/app.py`

API Flask exposant deux routes :
- **`GET /status`** — teste la connexion à la base de données. Retourne `{"status": "OK", "database": "Connected"}` (HTTP 200) ou `{"status": "Error", "message": "..."}` (HTTP 500)
- **`GET /items`** — récupère tous les enregistrements de la table `items`. Retourne la liste en JSON `[{"id": 1, "name": "...", "description": "..."}]` (HTTP 200) ou une erreur JSON (HTTP 500)

Toutes les variables de connexion (`DB_HOST`, `DB_PORT`, `DB_NAME`, `DB_USER`, `DB_PASSWORD`) sont lues depuis les variables d'environnement. Le serveur écoute sur `0.0.0.0` au port défini par `API_PORT` (défaut : 8080).

### `api/Dockerfile` — Multi-étapes

| Étape | Base | Rôle |
|---|---|---|
| `builder` | `python:3.11-slim` | Installe les dépendances pip et copie le code |
| finale | `python:3.11-slim` | Installe `curl` (pour le healthcheck), crée l'utilisateur `appuser` (UID 1000), copie les artefacts depuis le builder |

L'image finale tourne avec l'utilisateur non-root `appuser`. Le port `8080` est exposé.

### `api/.dockerignore`

Exclut du contexte de build : `__pycache__/`, `*.pyc`, `*.pyo`, `.env`, `.git`, `*.md`

### `frontend/index.html`

Page HTML complète avec :
- Style CSS intégré (max-width 800px, classes `.status.ok` en vert, `.status.error` en rouge, tableau avec bordures)
- Section **Statut de l'API** : appelle `/api/status` en `fetch` et affiche le résultat
- Section **Liste des items** : appelle `/api/items` en `fetch` et remplit un tableau HTML (colonnes : ID, Nom, Description)
- Gestion des erreurs réseau avec affichage d'un message d'erreur
- JavaScript vanilla, aucun framework externe

### `frontend/nginx.conf`

Configuration Nginx :
- Écoute sur le port `80` (`server_name localhost`)
- `location /` → sert les fichiers statiques depuis `/usr/share/nginx/html` avec `try_files`
- `location /api/` → proxy inverse vers `http://api:8080/` avec les headers `Host` et `X-Real-IP`

Le frontend n'appelle jamais l'API directement — toutes les requêtes `/api/` passent par Nginx.

### `frontend/Dockerfile` — Multi-étapes

| Étape | Base | Rôle |
|---|---|---|
| `builder` | `alpine:latest` | Copie `index.html` |
| finale | `nginx:alpine` | Crée `appuser` (UID 1000), ajuste les permissions (html, cache, run, logs), copie `index.html` et `nginx.conf` |

L'image finale tourne avec l'utilisateur non-root `appuser`. Le port `80` est exposé.

### `frontend/.dockerignore`

Exclut du contexte de build : `.git`, `*.md`

### `.env`

Contient toutes les variables sensibles et de configuration. **Ne jamais versionner ce fichier.**

```env
POSTGRES_USER=app_user
POSTGRES_PASSWORD=monpassword
POSTGRES_DB=app_db
DB_HOST=db
DB_PORT=5432
API_PORT=8080
HOST_API_PORT=8080
FRONT_PORT=80
HOST_FRONT_PORT=8081
API_BASE_URL=http://localhost:8080
```

### `docker-compose.yml`

Orchestre les 3 services en version `3.8` :

#### Service `db`
- Image : `postgres:16-alpine`
- Variables d'environnement : `POSTGRES_USER`, `POSTGRES_PASSWORD`, `POSTGRES_DB` (depuis `.env`)
- Volumes : `db-data` (persistance) monté sur `/var/lib/postgresql/data` + bind mount `./db-init` vers `/docker-entrypoint-initdb.d`
- Réseau : `app-network`
- Healthcheck : `pg_isready -U ${POSTGRES_USER}` (interval 10s, timeout 5s, retries 5)

#### Service `api`
- Build : `./api`
- Ports : `HOST_API_PORT:API_PORT`
- Variables d'environnement : `DB_HOST`, `DB_PORT`, `DB_USER`, `DB_PASSWORD`, `DB_NAME`, `API_PORT` (depuis `.env`)
- Réseau : `app-network`
- `depends_on` : `db` avec `condition: service_healthy`
- Healthcheck : `curl --fail http://localhost:8080/status` (interval 10s, timeout 3s, retries 5)

#### Service `frontend`
- Build : `./frontend`
- Ports : `HOST_FRONT_PORT:FRONT_PORT`
- Variable d'environnement : `API_BASE_URL`
- Réseau : `app-network`
- `depends_on` : `api` avec `condition: service_healthy`

#### Volumes & Réseaux
- Volume nommé `db-data` : assure la persistance des données PostgreSQL même après `docker compose down`
- Réseau `app-network` (bridge) : permet aux conteneurs de se parler par leur nom de service (`db`, `api`, `frontend`)

### `build_and_deploy.sh`

Script bash de déploiement automatisé (`#!/bin/bash`, `set -e`) :

1. **Validation** : `docker compose config` — vérifie la syntaxe du fichier compose
2. **Build** : `docker compose build --no-cache` — reconstruit toutes les images
3. **Scout** : `docker scout quickview` — analyse de sécurité (optionnelle, n'arrête pas le script en cas d'échec)
4. **Content Trust** : `export DOCKER_CONTENT_TRUST=1`
5. **Démarrage** : `docker compose up -d`
6. **Vérification** : `sleep 10` puis `docker compose ps`

### `.gitignore`

Exclut du dépôt Git : `.env`, `__pycache__/`, `*.pyc`, `node_modules/`

---

## ✅ Points de sécurité et d'architecture

| Exigence | Mise en œuvre |
|---|---|
| Pas de secrets dans le code | Toutes les variables viennent de `.env` via `os.getenv()` |
| Utilisateur non-root | `appuser` (UID 1000) dans les deux conteneurs applicatifs |
| Dockerfiles multi-étapes | API (python:3.11-slim) et Frontend (nginx:alpine) |
| Healthcheck BDD | `pg_isready` (pas curl) |
| Healthcheck API | `curl --fail http://localhost:8080/status` |
| Communication interne | Via le réseau `app-network`, nom de service (`api`, `db`) |
| Ordre de démarrage | `db` → `api` (attend `service_healthy`) → `frontend` (attend `service_healthy`) |
| Persistance des données | Volume nommé `db-data` |

---

## 🚀 Lancement de l'application

### Prérequis

- [Docker Desktop](https://www.docker.com/products/docker-desktop/) installé et démarré
- Le fichier `.env` présent à la racine du projet

### Lancement rapide

Depuis le dossier `mon-projet/` :

```bash
# 1. Build des images
docker compose build

# 2. Démarrage des services en arrière-plan
docker compose up -d

# 3. Vérifier que les services sont healthy
docker compose ps
```

> Le premier démarrage peut prendre environ **30 secondes** le temps que chaque service passe en état `healthy`.

### Lancement via le script automatisé

```bash
# Linux / Mac / Git Bash (Windows)
bash build_and_deploy.sh
```

Ce script valide la configuration, reconstruit les images sans cache, vérifie la sécurité, puis démarre les services.

### Commandes utiles

```bash
# Voir les logs d'un service
docker compose logs -f api
docker compose logs -f db
docker compose logs -f frontend

# Arrêter les services (données conservées)
docker compose down

# Arrêter ET supprimer les données
docker compose down -v

# Reconstruire une image spécifique
docker compose build api
```

---

## 🌐 URLs d'accès

| Service | URL | Description |
|---|---|---|
| **Frontend** | http://localhost:8081 | Interface web complète |
| **API — Statut** | http://localhost:8080/status | Vérification de la connexion BDD |
| **API — Items** | http://localhost:8080/items | Liste des items en JSON |

---

## 🔄 Ordre de démarrage des services

```
db (postgres:16-alpine)
  └── healthcheck: pg_isready OK ?
        └── api (Flask)
              └── healthcheck: curl /status OK ?
                    └── frontend (nginx:alpine)
```

---

## 🗄️ Base de données

- **Image** : `postgres:16-alpine`
- **Utilisateur** : `app_user`
- **Base** : `app_db`
- **Script d'init** : `db-init/init.sql` (exécuté automatiquement au premier démarrage)
- **Persistance** : volume Docker nommé `db-data`

Table `items` :

| Colonne | Type | Contrainte |
|---|---|---|
| `id` | SERIAL | PRIMARY KEY |
| `name` | VARCHAR(100) | NOT NULL |
| `description` | TEXT | — |
