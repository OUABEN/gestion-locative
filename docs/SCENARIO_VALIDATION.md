# Validation du scénario de bout en bout

## Exécution Docker observée

Le 27 novembre 2026, `docker compose config -q` et `docker compose up --build -d` ont réussi. Après création préalable du compte bailleur de test avec les variables déjà présentes dans l'environnement, puis préparation d'un certificat local par `scripts/prepare-dev-signature.sh`, `scripts/scenario.sh` a donné les résultats suivants :

| Étape | Résultat Docker |
|---|---|
| Connexion bailleur | HTTP 200 OK |
| Contrôle sans jeton (Biens) | HTTP 401 OK |
| Création du bien | HTTP 201 OK |
| Création du locataire | HTTP 201 OK |
| Refus du CIN en doublon | HTTP 409 OK |
| Création du bail | HTTP 201 OK (après le correctif PATCH Java 17) |
| Refus d'un second bail sur le bien | HTTP 409 OK |
| Recherche de l'échéance | HTTP 200 OK |
| Enregistrement du paiement | HTTP 201 OK |
| Préparation de la quittance | HTTP 201 OK |
| Validation de la quittance | HTTP 200 OK |
| Émission du PDF signée | HTTP 200 OK |
| Téléchargement locataire | NON TESTÉ — le script ne disposait pas de `TENANT_EMAIL` et `TENANT_PASSWORD` |
| Envoi via Mailpit | HTTP 200 OK |

Avant la correction, le même parcours a reproduit HTTP 503 sur `POST /api/baux`. Les logs Loyers ont établi la cause : Java 17 `HttpURLConnection` via `SimpleClientHttpRequestFactory` refuse la méthode HTTP PATCH (`Invalid HTTP method: PATCH`). La disponibilité Biens répondait correctement; c'est l'appel `PATCH /api/biens/{id}/statut` qui échouait avant d'atteindre Biens.

Le certificat a d'abord été illisible pour le processus du conteneur (uid 10001) à cause des permissions 700/600; après modification du script pour fournir 755/644, l'émission signée et l'envoi Mailpit ont répondu 200. Le certificat est un artefact local de développement, ignoré par Git, et ne doit pas servir à signer en production.

Les tests de rôles exécutés sur Docker ont renvoyé HTTP 403 pour la création de bail avec un JWT LOCATAIRE et HTTP 401 pour un JWT invalide. Le téléchargement locataire reste à valider après création du lien utilisateur-fiche locataire (étape suivante).

## Tests exécutés

- Loyers : `mvn test` — 48 tests, 0 échec, 0 erreur, 0 ignoré.
- La construction Docker de Loyers a réussi sur son runtime Java 17.
- La construction Docker globale a réussi pour les cinq services backend et le frontend.
- Quittances : la commande doit utiliser une base dédiée `quittances_automatisation_test`, les variables `QUITTANCES_DB_*` et `JWT_MODE=COMMUN`. La dernière tentative a échoué parce que le conteneur PostgreSQL était arrêté (97 erreurs de contexte, connexion refusée); ce n'est pas un résultat de test valide et elle sera rejouée après redémarrage du stack.

## État local

Le scénario complet hors Docker n'a pas encore été exécuté. La vérification locale des services et du frontend reste à faire.
