# Correctifs locaux et attribution

Chaque ligne indique le service, les fichiers concernés, la raison et le propriétaire à qui transmettre le correctif.

| Service | Fichier | Raison | Propriétaire |
|---|---|---|---|
| Docker / architecture | `docker-compose.yml`, `README.md` | Résolution du conflit de fusion; choix minimal documenté : Loyers reste propriétaire des baux, car il les persiste et porte échéances/paiements. | Ayoub (Docker); Ayoub + Ahmed pour la décision Bail |
| Loyers | `backend/backend_gestion_loyers/src/main/java/com/gestionlocative/loyers/client/BiensRestClient.java` | Le client par défaut Java 17 ne peut pas envoyer PATCH (`Invalid HTTP method: PATCH`); utiliser `JdkClientHttpRequestFactory`. Ajout de logs de cause pour distinguer les pannes de transport. | Ayoub |
| Loyers | `backend/backend_gestion_loyers/src/main/java/com/gestionlocative/loyers/config/SecurityConfig.java` | L'authentification repose sur le JWT partagé; fournir un `UserDetailsService` rejetant l'authentification par mot de passe évite le compte mémoire et le mot de passe généré par Spring Boot. | Ayoub |
| Loyers | `backend/backend_gestion_loyers/src/test/java/com/gestionlocative/loyers/client/BiensRestClientTest.java` | Vérifier que le client peut émettre PATCH et relaie le JWT utilisateur. | Ayoub |
| Quittances | `backend/backend_gestion_quittances/src/main/resources/application.yml`, `backend/backend_gestion_quittances/src/main/java/com/gestionlocative/quittances/config/ReferentielsConfiguration.java`, `backend/backend_gestion_quittances/src/main/java/com/gestionlocative/quittances/config/PaiementClientConfiguration.java` | Remplacer les modes SIMULATION et anciens chemins par les API réelles des modules Biens, Locataires et Loyers; les routes requises existent déjà dans Loyers, donc aucun endpoint supplémentaire n'est requis. | Akram |
| Docker / Quittances | `docker-compose.yml`, `.env.example`, `.gitignore`, `scripts/prepare-dev-signature.sh` | Activer le mode d'émission signé et Mailpit avec un certificat de développement ignoré par Git. Le bind mount doit être lisible par l'UID 10001 du conteneur; permissions du dossier 755 et du certificat 644. | Ayoub (Docker); Akram (Quittances) |
| Quittances | `backend/backend_gestion_quittances/src/main/java/com/gestionlocative/quittances/exception/EmissionDemoExceptionHandler.java` | Appliquer les erreurs API lisibles également au contrôleur d'émission réelle; avant ce mapping, les erreurs de configuration remontaient sous forme de réponse générique Spring. | Akram |
| Scénario | `scripts/scenario.sh` | Tester l'émission PDF signée réelle et le téléchargement correspondant; afficher un fragment de réponse quand l'erreur ne contient pas `detail` ou `message`. | Ayoub |
| Documentation | `docs/SCENARIO_VALIDATION.md` | Remplacer les résultats non exécutés/anciens par les résultats Docker réellement observés et l'état courant du scénario. | Ayoub |
