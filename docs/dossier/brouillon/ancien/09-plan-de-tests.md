# Plan de tests

Le plan de tests complet est dans `docs/plan-de-tests.md`. Cette partie en présente la stratégie, les environnements et les résultats.

## Stratégie

J'ai suivi le principe de la **pyramide des tests** : beaucoup de tests rapides en bas, moins de tests lents en haut. Un défaut est ainsi trouvé au niveau où il coûte le moins cher.

| Niveau | Nombre | Outils | Ce qu'il vérifie |
|---|---|---|---|
| **Unitaires** (back) | 118 | JUnit 5, Mockito, AssertJ | une classe seule (service, règle de validation, contrôleur), sans base de données ; les dépendances sont simulées |
| **Intégration** (back) | 46 | `@SpringBootTest`, vraies bases de test | les requêtes JPA et MongoDB, les contraintes de la base, le jeu d'essai, les profils Spring |
| **Bout en bout et sécurité** (back) | 73 | MockMvc avec les vrais filtres de Spring Security ; vrai Tomcat pour le proxy | une requête HTTP complète : sécurité, contrôleur, service, deux bases, accès refusés |
| **Front** | 242 | Vitest, React Testing Library, jsdom ; API simulée | les pages et composants tels que l'utilisateur les voit |
| **Recette manuelle** | — | navigateur, `curl`, outils de développement | parcours complets, mobile, en-têtes, pile de production |

### Les règles suivies pendant tout le projet
- **Chaque fonctionnalité arrive avec ses tests**, dont au moins un test d'**accès refusé** (401 sans connexion, 403 sans le rôle ou sans le token CSRF).
- **Les tests front vérifient ce que voit l'utilisateur** (textes, rôles ARIA, liens), pas les noms des composants. J'ai pu réorganiser la fiche arme en composants partagés sans modifier un seul test.
- **Un test de sécurité doit pouvoir échouer** : j'ai retiré chaque protection importante une fois pour voir son test échouer, puis je l'ai remise.
- **Pas de temps réel dans les tests** : une horloge (`Clock`) est injectée partout où une date compte. Les tests utilisent une horloge fixe, et peuvent « avancer de 15 minutes » sans attendre.
- **Les tests nettoient ce qu'ils créent** : chaque test d'intégration crée son propre jeu et ses comptes, puis les supprime.

## Environnements

| | Développement | Tests (sur mon PC) | Tests (CI) |
|---|---|---|---|
| PostgreSQL | port 5432, données gardées | port **5433**, données **en mémoire** | conteneur de service `postgres:17` |
| MongoDB | port 27017, données gardées | port **27018**, données en mémoire | conteneur de service `mongo:8` |
| Démarrage | `docker compose up -d` | `docker compose --profile test up -d` | automatique (GitHub Actions) |

**Les tests n'utilisent jamais la base de développement.** Au début, ils l'utilisaient, et un test interrompu pouvait y laisser des données. À l'étape 5, j'ai créé des bases de test séparées et j'ai imposé le profil Spring `test` dans Maven. Si les bases de test ne tournent pas, les tests échouent au lieu d'écrire ailleurs. J'ai vérifié que la base de développement était identique avant et après une exécution complète des tests.

Côté front, il n'y a ni base ni back : `fetch` est remplacé par une fonction simulée qui renvoie des données d'essai.

## Les tests les plus importants

| Classe de test | Nb | Ce qui est vérifié |
|---|---|---|
| `AdminEntryServiceTest` | 12 | ordre des écritures (PostgreSQL puis MongoDB), compensation, verrou optimiste, champs modifiés dans le journal |
| `AuthServiceTest` | 15 | inscription, connexion (même message et même temps de calcul que l'email existe ou non), changement de mot de passe, suppression du compte |
| `EntryDataValidatorTest` | 11 | clés `$where` et `a.b` refusées, profondeur, taille, images externes, clé refusée jamais recopiée |
| `JpaRepositoryTests` | 22 | requêtes des repositories et **contraintes de la base** (`UNIQUE`, `CHECK`, clés étrangères, `CASCADE`, `RESTRICT`) |
| `SecurityIntegrationTest` | 33 | 401, 403 sans CSRF, tokens falsifiés (`alg: none`, autre clé, expiré), limite des tentatives, cookies, Actuator |
| `AdminEntryIntegrationTest` | 21 | espace admin de bout en bout : accès refusés, parcours créer → modifier → supprimer, 409, 400, MongoDB en panne, compensation, journal, purge, contrôle de cohérence |
| `FavoriteIntegrationTest` | 7 | parcours des favoris, **IDOR** entre deux comptes |
| `EntryPage.test.jsx` | 36 | les 4 modèles de fiches, sections affichées seulement si leurs données existent, error boundary |
| `AdminEntryPage.test.jsx` | 11 | corps envoyé exact avec le token CSRF, JSON invalide bloqué avant l'envoi, 400 et 409 affichés |

Le détail de toutes les classes de test est dans `docs/plan-de-tests.md` (sections 3 à 6).

## Intégration continue

À chaque push, GitHub Actions lance les tests sur une machine neuve :

| Job | Étapes |
|---|---|
| `backend` | bases PostgreSQL et MongoDB de service, Java 21, clé JWT générée au vol, `./mvnw verify` |
| `frontend` | `npm ci`, ESLint, `npm audit` des dépendances livrées, Vitest, build de production |
| `docker` (sur `main`, si les deux autres sont verts) | construction des images, back non-root, configuration de production et `Caddyfile` valides |

J'ai vérifié que la CI sert à quelque chose : sur une branche avec un test qui échoue exprès, elle devient rouge.

![Intégration continue verte sur GitHub Actions](../images/ci-verte.png){width=15cm}

## Recette manuelle

À la fin de chaque sous-étape, j'ai vérifié les parcours dans le navigateur, sur ordinateur et en mode téléphone : consultation et filtres, inscription et connexion, favoris, changement de mot de passe, suppression du compte, espace admin (dont un conflit 409 entre deux onglets), refus d'accès, contrôle de cohérence.

Pour la production, j'ai fait une recette de **13 tests** sur la pile de production lancée sur mon PC (`https://localhost`), par exemple :

| Test | Attendu | Obtenu |
|---|---|---|
| `curl -sI http://localhost/` | redirection 308 vers HTTPS | conforme |
| `curl -skI https://localhost/` | 7 en-têtes de sécurité, sans `Server` | conforme |
| corps de 600 Ko vers `/api` | 413 | conforme |
| 21 échecs de connexion | vingt 401 puis 429, vraie IP dans les logs | conforme |
| sauvegarde, suppression des volumes, restauration | mêmes nombres de lignes et de documents | conforme |

## Procédure pour lancer les tests

Commandes Git Bash, depuis la racine du projet :

```bash
docker compose --profile test up -d            # bases de test
cd backend && ./mvnw test; cd ..               # attendu : Tests run: 237, Failures: 0, Errors: 0
cd frontend && npm run lint && npm test; cd .. # attendu : Tests 242 passed
docker compose stop postgres-test mongo-test   # arrêter les bases de test
```

![Résultat des tests du back (BUILD SUCCESS) et du front](../images/tests-resultats.png){width=15cm}

## Résultats

| Type | Nombre | Résultat (30/11/2026) |
|---|---|---|
| Unitaires back | 118 | tous au vert |
| Intégration back | 46 | tous au vert |
| Bout en bout et sécurité back | 73 | tous au vert |
| **Total back** | **237** | `BUILD SUCCESS` |
| **Front** (34 fichiers) | **242** | tous au vert |
| ESLint | — | aucune erreur |
| `npm audit` (dépendances livrées) | — | 0 vulnérabilité |
| Recette de la pile de production | 13 tests | conformes |

| Fin de l'étape | Tests back | Tests front |
|---|---|---|
| 1 (API de lecture) | 39 | — |
| 2 (front) | 88 | 139 |
| 3 (comptes) | 169 | 198 |
| 4 (admin) | 228 | 241 |
| 5 (CI, production) | 237 | 242 |

## Limites connues
- Je n'ai pas encore mesuré la **couverture** du code (JaCoCo, couverture Vitest, SonarCloud) : c'est prévu après la mise en ligne.
- Il n'y a pas de tests de bout en bout dans un vrai navigateur (type Playwright) : les parcours complets sont vérifiés à la main.
- La procédure du serveur n'a pas encore été exécutée (partie 11).
