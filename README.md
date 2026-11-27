# Module 02 — Gestion des Locataires

**Responsable :** LAARIF Ahmed  
**Projet :** Gestion locative (Master d'Excellence Web Services - Sujet n° 16, Groupe 16)  
**Technologies :** Java 17, Spring Boot 3, Spring Data JPA, PostgreSQL, JUnit Jupiter 5, AssertJ, Docker

---

## 1. Description du module
Le module « Gestion des locataires » constitue le référentiel centralisé pour la gestion des fiches locataires. Il expose une API REST pour les opérations CRUD et pour alimenter les autres microservices, notamment le module **Gestion des Quittances** d'Akram.

### Règles de gestion clés :
1. **Unicité absolue du CIN :** Normalisation `cin.trim().toUpperCase()` et rejet systématique de tout doublon avec levée de `CinDejaUtiliseException` (HTTP 409 Conflict).
2. **Intégrité des données :** Validation Jakarta Validation sur tous les champs obligatoires (nom, prénom, CIN, email et téléphone).
3. **Interopérabilité documentaire :** Endpoint optimisé `/api/v1/locataires/{id}/quittance-summary` exposant uniquement les données non sensibles nécessaires aux quittances.

---

## 2. Lancement des tests unitaires
Les 14 scénarios de test (UT-LOC-01 à UT-LOC-14) s'exécutent avec Maven :
```bash
mvn test
```

---

## 3. Déploiement avec Docker Compose
Pour démarrer le conteneur du microservice avec sa base PostgreSQL :
```bash
docker-compose up --build -d
```
L'API REST est alors accessible sur : `http://localhost:8082/api/v1/locataires`

---

## 4. Endpoints REST
- `POST /api/v1/locataires` : Créer un nouveau locataire
- `GET /api/v1/locataires/{id}` : Consulter un locataire par identifiant UUID
- `GET /api/v1/locataires/cin/{cin}` : Rechercher par CIN
- `GET /api/v1/locataires` : Lister avec pagination et filtre par nom/prénom
- `PUT /api/v1/locataires/{id}` : Mettre à jour l'email et le téléphone
- `DELETE /api/v1/locataires/{id}` : Supprimer une fiche locataire
- `GET /api/v1/locataires/{id}/quittance-summary` : Synthèse locataire pour le module Quittances

## Propriétaire de l'entité Bail

Le code actuel contient un modèle Bail dans les services **Loyers** et **Locataires**. Loyers possède un modèle persistant en base et expose `POST /api/baux` pour créer un bail, `GET /api/baux` et `GET /api/baux/{id}` pour le consulter, et `POST /api/baux/{id}/terminer` pour le clôturer. À la création, Loyers consulte le locataire via `GET /api/locataires/{id}`, vérifie la disponibilité du bien via Biens, enregistre le bail, met à jour le statut du bien et peut générer l’échéance du mois.

Locataires expose actuellement des routes Bail de lecture (`GET /api/baux`, `GET /api/baux/{id}`) et son service contient un jeu de baux de démonstration en mémoire. Son contrôleur contient également une fonction de création, mais elle n’est pas raccordée aux routes exposées. Quittances est configuré pour lire les données de bail via une URL configurable; les chemins et URL définis par défaut et ceux surchargés dans Compose ne sont pas identiques.

**Décision appliquée pour ce correctif : Loyers est propriétaire des baux**, car il persiste les baux et expose les échéances et paiements qui en dépendent. Les routes de lecture de Locataires restent des données de démonstration et ne pilotent pas le scénario d'intégration.
