# Correctifs locaux et attribution

Chaque ligne indique le service, les fichiers concernés, la raison et le propriétaire à qui transmettre le correctif.

| Service | Fichier | Raison | Propriétaire |
|---|---|---|---|
| Docker / architecture | `docker-compose.yml`, `README.md` | Résolution du conflit de fusion; choix minimal documenté : Loyers reste propriétaire des baux, car il les persiste et porte échéances/paiements. | Ayoub (Docker); Ayoub + Ahmed pour la décision Bail |
| Loyers | `backend/backend_gestion_loyers/src/main/java/com/gestionlocative/loyers/client/BiensRestClient.java` | Le client par défaut Java 17 ne peut pas envoyer PATCH (`Invalid HTTP method: PATCH`); utiliser `JdkClientHttpRequestFactory`. Ajout de logs de cause pour distinguer les pannes de transport. | Ayoub |
| Loyers | `backend/backend_gestion_loyers/src/main/java/com/gestionlocative/loyers/config/SecurityConfig.java` | L'authentification repose sur le JWT partagé; fournir un `UserDetailsService` rejetant l'authentification par mot de passe évite le compte mémoire et le mot de passe généré par Spring Boot. | Ayoub |
| Loyers | `backend/backend_gestion_loyers/src/test/java/com/gestionlocative/loyers/client/BiensRestClientTest.java` | Vérifier que le client peut émettre PATCH et relaie le JWT utilisateur. | Ayoub |
| Documentation | `docs/SCENARIO_VALIDATION.md` | Remplacer les résultats non exécutés/anciens par les résultats Docker réellement observés et l'état courant du scénario. | Ayoub |
