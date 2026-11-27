# Validation du scénario de bout en bout

## Exécution Docker observée

Le 27 novembre 2026, `docker compose config -q` a réussi et `docker compose up --build -d` a construit et démarré les services, y compris le frontend. Après création préalable du compte bailleur de test avec les variables déjà présentes dans l'environnement, `bash scripts/scenario.sh` a donné les résultats suivants :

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
| Émission du PDF de démonstration | HTTP 503 KO — « Signature de démonstration non activée sur ce serveur local. » |
| Téléchargement locataire | NON TESTÉ — le script ne disposait pas de `TENANT_EMAIL` et `TENANT_PASSWORD` |
| Envoi via Mailpit | HTTP 503 KO — « Activez Mailpit dans la configuration locale. » |

Avant la correction, le même parcours a reproduit HTTP 503 sur `POST /api/baux`. Les logs Loyers ont établi la cause : Java 17 `HttpURLConnection` via `SimpleClientHttpRequestFactory` refuse la méthode HTTP PATCH (`Invalid HTTP method: PATCH`). La disponibilité Biens répondait correctement; c'est l'appel `PATCH /api/biens/{id}/statut` qui échouait avant d'atteindre Biens.

Les tests de rôles exécutés sur Docker ont renvoyé HTTP 403 pour la création de bail avec un JWT LOCATAIRE et HTTP 401 pour un JWT invalide. Le GET locataire a aussi renvoyé 403 pour le compte de contrôle non lié à une fiche locataire; l'accès LOCATAIRE n'est donc pas encore validé.

## Tests exécutés

- Loyers : `mvn test` — 48 tests, 0 échec, 0 erreur, 0 ignoré.
- La construction Docker de Loyers a réussi sur son runtime Java 17.
- La construction Docker globale a réussi pour les cinq services backend et le frontend.
- Les tests des autres services et le scénario complet ne sont pas encore validés.

## État local

Le scénario complet hors Docker n'a pas encore été exécuté. L'hôte courant ne fournit pas `node`/`npm`; la vérification locale des services et du frontend reste à faire.
