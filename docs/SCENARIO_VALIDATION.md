# Validation du scénario de bout en bout

## Rejeu après correction de l'identité bailleur (3 décembre 2026)

Sur la stack Docker déjà démarrée, `scripts/scenario.sh` s'est terminé avec le code de sortie 0. Les étapes vérifiées ont toutes répondu comme attendu: identité Biens 200, paiement 201, préparation quittance 201, validation 200, émission PDF 200, téléchargement locataire 200 et envoi Mailpit 200; la création du bail, l'unicité CIN et le refus du second bail ont également passé. Le premier rejeu a exposé l'UUID historique non-RFC du compte seedé sur `/api/users/{id}`; la validation de cette route a été ajustée avant le rejeu réussi. Le build Quittances et le build TypeScript de Biens ont réussi.

## Docker

Le 3 décembre 2026, `docker compose up --build -d` a construit et démarré les cinq services backend et le frontend. Le scénario a été exécuté avec un compte bailleur de test éphémère, puis une seconde fois via le reverse proxy du frontend. Toutes les étapes ont réussi dans les deux exécutions.

## Local (services Node/Java sur l'hôte)

Le 3 décembre 2026, PostgreSQL et Mailpit sont restés dans Docker sur les ports 5433, 1025 et 8025. Biens, Locataires, Loyers, Quittances et Vite ont été lancés sur l'hôte avec Node 20 et Java 21. Le compte bailleur et le mot de passe de l'exécution étaient éphémères; le script n'a pas affiché les identifiants. Le parcours complet s'est terminé avec le code de sortie 0.

| Étape | Docker | Local |
|---|---:|---:|
| Connexion bailleur | HTTP 200 | HTTP 200 |
| Lecture de l'identité bailleur protégée (`GET /api/users/{id}`) | HTTP 200 | HTTP 200 |
| Requête Biens sans jeton | HTTP 401 attendu | HTTP 401 attendu |
| Création du bien | HTTP 201 | HTTP 201 |
| Création du locataire | HTTP 201 | HTTP 201 |
| Création du compte LOCATAIRE associé par e-mail | HTTP 201 | HTTP 201 |
| CIN dupliqué refusé | HTTP 409 attendu | HTTP 409 attendu |
| Création du bail (PATCH du statut du bien compris) | HTTP 201 | HTTP 201 |
| Second bail sur le même bien refusé | HTTP 409 attendu | HTTP 409 attendu |
| Recherche de l'échéance | HTTP 200 | HTTP 200 |
| Paiement | HTTP 201 | HTTP 201 |
| Préparation de la quittance | HTTP 201 | HTTP 201 |
| Validation de la quittance | HTTP 200 | HTTP 200 |
| Émission du PDF signé | HTTP 200 | HTTP 200 |
| Connexion du compte LOCATAIRE | HTTP 200 | HTTP 200 |
| Téléchargement du PDF par le locataire | HTTP 200 | HTTP 200 |
| Envoi e-mail capturé par Mailpit | HTTP 200 | HTTP 200 |

La configuration locale de Quittances utilise `SERVER_ADDRESS=0.0.0.0` pour activer le mode d'intégration réel et `DARLOC_MAILPIT_HOTE=127.0.0.1`. Dans Docker, l'hôte SMTP est `mailpit`. Cette différence est désormais configurable. Pendant le diagnostic initial, l'absence de ce réglage local a produit HTTP 503 à l'envoi; après correction et redémarrage avec l'hôte SMTP local, l'étape et le parcours complet sont passés.

## Cause du 503 initial de Loyers

Le 503 de `POST /api/baux` a été reproduit avant correction. La disponibilité Biens répondait, mais le client Java 17 de Loyers utilisait `HttpURLConnection` via `SimpleClientHttpRequestFactory`, qui refuse la méthode PATCH (`Invalid HTTP method: PATCH`) envoyée à `/api/biens/{id}/statut`. Le client utilise maintenant `JdkClientHttpRequestFactory`. La panne réseau réelle conserve une erreur de service claire.

## Vérification d'authentification

Dans les exécutions Docker, un jeton LOCATAIRE a reçu HTTP 403 pour la création d'un bail et un jeton invalide HTTP 401. La consultation d'identité bailleur est protégée par JWT. Le lien du compte locataire à sa fiche utilise l'e-mail exact sans tenir compte de la casse; la fiche est créée avant le compte LOCATAIRE associé.

## Tests et builds observés

- Loyers : `mvn test` — 48 tests réussis, 0 échec, 0 erreur.
- Quittances : `mvn -q test` sur l'hôte avec la base dédiée `quittances_automatisation_test` et `JWT_MODE=COMMUN` — 306 tests réussis, 0 échec, 0 erreur, 0 ignoré (46 rapports Surefire).
- Biens : `npm test -- --runInBand` avec Node 20 sur l'hôte — 37 tests, 2 suites réussies.
- Locataires : `npm test -- --runInBand` avec Node 20 sur l'hôte — 44 tests, 4 suites réussies.
- Frontend : `npm test` avec Node 20 sur l'hôte — 49 tests, 4 fichiers réussis.
- Frontend : `VITE_QUITTANCES_REAL_ISSUANCE=true npm run build` sur l'hôte — build réussi; Vite signale un chunk JavaScript minifié de 960,29 kB, supérieur au seuil de 500 kB.
- Docker : `docker compose up --build -d` réussi pour les cinq backends et le frontend. Les tests Node et le build frontend ont aussi été exécutés dans les images de build Node 20; résultats identiques aux comptes ci-dessus.

## État final

Tous les pas de `scripts/scenario.sh` sont passés une fois avec les services Docker et une fois avec les applications lancées localement. Les modes locaux utilisent Docker seulement pour PostgreSQL et Mailpit. Le scénario crée des comptes/ressources de test et laisse ces données dans la base du projet; aucun volume n'a été supprimé.
