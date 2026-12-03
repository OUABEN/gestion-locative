# Déploiement et lancement local

## Prérequis

| Outil | Version | Utilisation |
|---|---:|---|
| Docker Engine et Compose v2 | 24+ / 2.20+ | Stack conteneurisée ou Postgres/Mailpit pour le mode local |
| Node.js et npm | Node 20+ | Biens, Locataires et frontend |
| Java | 21 | Loyers et Quittances |
| Maven | 3.9+ | Loyers et Quittances |
| `curl`, `jq`, `openssl` | — | Scénario d'intégration |

## Variables et secrets

Copier `.env.example` vers `.env`, puis définir un `POSTGRES_PASSWORD` et un `JWT_SECRET` aléatoires. Le secret JWT est partagé par tous les services. Ne pas commiter `.env`, un mot de passe, un jeton, ni le certificat créé pour les tests locaux.

Les variables communes sont `POSTGRES_USER`, `POSTGRES_PASSWORD`, `POSTGRES_DB` (défaut `db_gestion_locative`), `POSTGRES_HOST_PORT` (défaut 5433), `JWT_SECRET` et `JWT_EXPIRES_IN`. Le scénario accepte `LOGIN_EMAIL` et `LOGIN_PASSWORD` pour le compte bailleur. S'il n'y a pas de `TENANT_EMAIL` et `TENANT_PASSWORD`, il crée un compte locataire temporaire lié par e-mail.

Le mode d'émission PDF signée et d'envoi Mailpit utilise `QUITTANCES_EMISSION_REELLE_ACTIVE`, `QUITTANCES_SIGNATURE_PATH`, `QUITTANCES_SIGNATURE_ALIAS`, `QUITTANCES_SIGNATURE_PASSWORD`, `QUITTANCES_SIGNATURE_CERT_SHA256`, `DARLOC_MAILPIT_ACTIF` et `DARLOC_MAILPIT_INTEGRATION_REELLE`. Le script `scripts/prepare-dev-signature.sh` crée le certificat de développement ignoré par Git. Ce certificat sert aux tests locaux seulement.

## Docker Compose

```bash
cp .env.example .env
# Modifier POSTGRES_PASSWORD et JWT_SECRET dans .env
./scripts/prepare-dev-signature.sh
docker compose up --build -d
docker compose ps
```

Pour lancer uniquement la base et Mailpit avant de démarrer les services Java/Node sur l'hôte :

```bash
docker compose up -d db mailpit
```

Pour vérifier tout le parcours Docker, démarrer la stack puis exécuter `scripts/scenario.sh` avec `LOGIN_EMAIL` et `LOGIN_PASSWORD` pointant sur un compte BAILLEUR. Arrêter la stack en conservant les données avec `docker compose down`. `docker compose down -v` supprime les données PostgreSQL.

| Service | Port hôte | URL locale |
|---|---:|---|
| Frontend nginx | 3000 | http://localhost:3000 |
| Biens | 8081 | http://localhost:8081 |
| Locataires | 8082 | http://localhost:8082 |
| Loyers | 8083 | http://localhost:8083 |
| Quittances | 8084 | http://localhost:8084 |
| PostgreSQL | 5433 | `localhost:5433` |
| Mailpit SMTP | 1025 | `localhost:1025` |
| Mailpit UI | 8025 | http://localhost:8025 |

Dans Docker, les services utilisent les noms `db`, `biens`, `locataires`, `loyers`, `quittances` et `mailpit` sur le réseau Compose. Le frontend relaie `/api/biens`, `/api/locataires`, `/api/loyers` et `/api/quittances` vers les services correspondants.

## Lancement sans Docker des applications

PostgreSQL et Mailpit peuvent rester dans Docker. La base hôte est alors `localhost:5433`; l'URL JDBC est `jdbc:postgresql://localhost:5433/db_gestion_locative`. Le schéma doit être initialisé depuis `database/init` pour les modules qui en dépendent. Ne pas lancer deux copies d'un même service sur le même port.

Depuis la racine du dépôt, initialiser les outils communs dans chaque terminal avant de lancer son service :

```bash
set -a
. ./.env
set +a
```

Biens (8081) :

```bash
cd backend/backend_gestion_biens
npm ci
export PORT=8081 NODE_ENV=development DB_HOST=127.0.0.1 DB_PORT=5433
export DB_NAME="$POSTGRES_DB" DB_USER="$POSTGRES_USER" DB_PASSWORD="$POSTGRES_PASSWORD"
npm run dev
```

Locataires (8082) :

```bash
cd backend/backend_gestion_locataires
npm ci
export PORT=8082 NODE_ENV=development
npm run dev
```

Loyers (8083) :

```bash
cd backend/backend_gestion_loyers
export DB_URL="jdbc:postgresql://127.0.0.1:5433/$POSTGRES_DB"
export DB_USER="$POSTGRES_USER" DB_PASSWORD="$POSTGRES_PASSWORD"
export BIENS_SERVICE_URL=http://127.0.0.1:8081 LOCATAIRES_SERVICE_URL=http://127.0.0.1:8082
mvn spring-boot:run
```

Quittances (8084), après `./scripts/prepare-dev-signature.sh` depuis la racine :

```bash
cd backend/backend_gestion_quittances
export SERVER_ADDRESS=0.0.0.0 JWT_MODE=COMMUN
export QUITTANCES_DB_HOST=127.0.0.1 QUITTANCES_DB_PORT=5433
export QUITTANCES_DB_NAME="$POSTGRES_DB" QUITTANCES_DB_USER="$POSTGRES_USER"
export QUITTANCES_DB_PASSWORD="$POSTGRES_PASSWORD"
export QUITTANCES_EMISSION_REELLE_ACTIVE=true
export QUITTANCES_SIGNATURE_PATH="$PWD/../../storage/quittances-signing/darloc-dev.p12"
export DARLOC_MAILPIT_ACTIF=true DARLOC_MAILPIT_INTEGRATION_REELLE=true
export DARLOC_MAILPIT_HOTE=127.0.0.1 DARLOC_MAILPIT_PORT=1025
export BIENS_MODE=UTILISATEUR BIENS_SERVICE_URL=http://127.0.0.1:8081
export LOCATAIRES_MODE=UTILISATEUR LOCATAIRES_SERVICE_URL=http://127.0.0.1:8082
export BAUX_MODE=UTILISATEUR PAIEMENTS_MODE=UTILISATEUR
export LOYERS_SERVICE_URL=http://127.0.0.1:8083
mvn spring-boot:run
```

Le script de signature fournit les variables d'alias, de mot de passe et d'empreinte dans `.env`; conserver ces valeurs dans l'environnement sans les afficher. Pour le frontend, dans un autre terminal :

```bash
cd frontend
npm ci
VITE_QUITTANCES_REAL_ISSUANCE=true npm run dev -- --host 127.0.0.1
```

Le serveur Vite écoute par défaut sur le port 3000 et relaie les appels API. Vérifier les ports avec les endpoints `/health` (Biens), `/actuator/health` (Loyers) et `/api/v1/systeme/etat` (Quittances). Une fois tous les services démarrés, exécuter `scripts/scenario.sh` avec un compte bailleur de test.

## Tests

```bash
# Dans chaque module Node (Biens, Locataires, frontend)
npm ci
npm test

# Dans chaque module Java (Loyers, Quittances)
mvn test

# Frontend production
npm run build

# Parcours intégré, tous services démarrés
scripts/scenario.sh
```

Les résultats réellement obtenus sont consignés dans [SCENARIO_VALIDATION.md](SCENARIO_VALIDATION.md). Le mode local du service Quittances doit utiliser `DARLOC_MAILPIT_HOTE=127.0.0.1`; dans Compose, son hôte SMTP est `mailpit`.
