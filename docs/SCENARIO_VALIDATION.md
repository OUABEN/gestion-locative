# Validation du scénario de bout en bout

## Exécution Docker observée

Le 3 décembre 2026, `docker compose up --build -d` a réussi pour les cinq services backend et le frontend. Avec un compte bailleur de test à mot de passe éphémère, et après préparation du certificat local par `scripts/prepare-dev-signature.sh`, `scripts/scenario.sh` a donné les résultats suivants. Une seconde exécution avec les cinq URLs dirigées vers `http://localhost:3000` a aussi passé toutes les étapes via le reverse proxy du frontend.

| Étape | Résultat Docker |
|---|---|
| Connexion bailleur | HTTP 200 OK |
| Lecture de l'identité bailleur protégée (`GET /api/users/{id}`) | HTTP 200 OK |
| Contrôle sans jeton (Biens) | HTTP 401 OK |
| Création du bien | HTTP 201 OK |
| Création du locataire | HTTP 201 OK |
| Création du compte LOCATAIRE avec le même e-mail | HTTP 201 OK |
| Refus du CIN en doublon | HTTP 409 OK |
| Création du bail | HTTP 201 OK (après le correctif PATCH Java 17) |
| Refus d'un second bail sur le bien | HTTP 409 OK |
| Recherche de l'échéance | HTTP 200 OK |
| Enregistrement du paiement | HTTP 201 OK |
| Préparation de la quittance | HTTP 201 OK |
| Validation de la quittance | HTTP 200 OK |
| Émission du PDF signée | HTTP 200 OK |
| Connexion du compte LOCATAIRE associé par e-mail | HTTP 200 OK |
| Téléchargement PDF signé du locataire associé | HTTP 200 OK |
| Envoi via Mailpit | HTTP 200 OK |

Avant la correction, le même parcours a reproduit HTTP 503 sur `POST /api/baux`. Les logs Loyers ont établi la cause : Java 17 `HttpURLConnection` via `SimpleClientHttpRequestFactory` refuse la méthode HTTP PATCH (`Invalid HTTP method: PATCH`). La disponibilité Biens répondait correctement; c'est l'appel `PATCH /api/biens/{id}/statut` qui échouait avant d'atteindre Biens.

Le certificat a d'abord été illisible pour le processus du conteneur (uid 10001) à cause des permissions 700/600; après modification du script pour fournir 755/644, l'émission signée et l'envoi Mailpit ont répondu 200. Le certificat est un artefact local de développement, ignoré par Git, et ne doit pas servir à signer en production.

Le lien utilisateur-fiche locataire utilise l'adresse e-mail exacte, insensible à la casse. Cette option minimale évite une table de correspondance partagée entre Biens et Locataires, qui gardent chacun leur stockage. Une fiche locataire doit exister avant que son compte LOCATAIRE soit créé avec le même e-mail. Les tests de rôles exécutés sur Docker ont renvoyé HTTP 403 pour la création de bail avec un JWT LOCATAIRE et HTTP 401 pour un JWT invalide.

## Tests exécutés

- Loyers : `mvn test` — 48 tests, 0 échec, 0 erreur, 0 ignoré.
- La construction Docker de Loyers a réussi sur son runtime Java 17.
- La construction Docker globale a réussi pour les cinq services backend et le frontend.
- Quittances : `mvn -q clean test` avec la base dédiée `quittances_automatisation_test`, les variables `QUITTANCES_DB_*` et `JWT_MODE=COMMUN` — 306 tests, 0 échec, 0 erreur, 0 ignoré.
- Locataires : `npm test -- --runInBand` dans un conteneur Node 20 — 44 tests, 4 suites, tous réussis.
- Biens : `npm test -- --runInBand` dans l'étape de build Node 20 du Dockerfile — 37 tests, 2 suites, tous réussis.
- Frontend : `npm test` dans l'étape de build Node 20 — 49 tests, 4 fichiers, tous réussis. `npm run build` a aussi réussi dans Docker; Vite a signalé un chunk JavaScript supérieur à 500 kB.

## État local

Le scénario complet hors Docker n'a pas encore été exécuté. L'hôte courant ne fournit pas `node`/`npm`; la vérification locale des services et du frontend reste à faire.
