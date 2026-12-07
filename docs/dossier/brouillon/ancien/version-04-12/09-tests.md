# Tests et validation

Le plan de tests complet est dans `docs/plan-de-tests.md`. Cette partie en présente la stratégie, les différents niveaux de tests, le jeu d'essai et les résultats.

## Stratégie de tests

J'ai suivi le principe de la **pyramide des tests** : beaucoup de tests rapides en bas, moins de tests lents en haut. Un défaut est ainsi trouvé au niveau où il coûte le moins cher.

| Niveau | Nombre | Outils | Ce qu'il vérifie |
|---|---|---|---|
| **Unitaires** (back) | 118 | JUnit 5, Mockito, AssertJ | une classe seule (service, règle de validation, contrôleur), sans base de données ; les dépendances sont simulées |
| **Intégration** (back) | 46 | `@SpringBootTest`, vraies bases de test | les requêtes JPA et MongoDB, les contraintes de la base, le jeu d'essai, les profils Spring |
| **Bout en bout et sécurité** (back) | 73 | MockMvc avec les vrais filtres de Spring Security ; vrai Tomcat pour le proxy | une requête HTTP complète : sécurité, contrôleur, service, deux bases, accès refusés |
| **Front** | 242 | Vitest, React Testing Library, jsdom ; API simulée | les pages et composants tels que l'utilisateur les voit |
| **Recette manuelle** | — | navigateur, `curl`, outils de développement | parcours complets, mobile, en-têtes, pile de production |

Les règles suivies pendant tout le projet :
- **Chaque fonctionnalité arrive avec ses tests**, dont au moins un test d'**accès refusé** (401 sans connexion, 403 sans le rôle ou sans le token CSRF).
- **Un test de sécurité doit pouvoir échouer** : j'ai retiré chaque protection importante une fois pour voir son test échouer, puis je l'ai remise.
- **Pas de temps réel dans les tests** : une horloge (`Clock`) est injectée partout où une date compte. Les tests utilisent une horloge fixe, et peuvent « avancer de 15 minutes » sans attendre.
- **Les tests nettoient ce qu'ils créent** : chaque test d'intégration crée son propre jeu et ses comptes, puis les supprime.

**Les environnements de test :**

| | Développement | Tests (sur mon PC) | Tests (CI) |
|---|---|---|---|
| PostgreSQL | port 5432, données gardées | port **5433**, données **en mémoire** | conteneur de service `postgres:17` |
| MongoDB | port 27017, données gardées | port **27018**, données en mémoire | conteneur de service `mongo:8` |
| Démarrage | `docker compose up -d` | `docker compose --profile test up -d` | automatique (GitHub Actions) |

**Les tests n'utilisent jamais la base de développement.** Au début, ils l'utilisaient, et un test interrompu pouvait y laisser des données. À l'étape 5, j'ai créé des bases de test séparées et j'ai imposé le profil Spring `test` dans Maven. Si les bases de test ne tournent pas, les tests échouent au lieu d'écrire ailleurs.

## Tests unitaires

Un test unitaire vérifie **une classe seule**, sans base de données ni serveur : ses dépendances sont remplacées par des objets simulés avec **Mockito**. Ces tests sont rapides et disent précisément ce qui ne va pas.

| Classe de test | Nb | Ce qui est vérifié |
|---|---|---|
| `AdminEntryServiceTest` | 12 | ordre des écritures (PostgreSQL puis MongoDB), compensation, verrou optimiste, champs modifiés dans le journal |
| `AuthServiceTest` | 15 | inscription, connexion (même message et même temps de calcul que l'email existe ou non), changement de mot de passe, suppression du compte |
| `EntryDataValidatorTest` | 11 | clés `$where` et `a.b` refusées, profondeur, taille, images externes, clé refusée jamais recopiée |
| `LoginAttemptServiceTest` | 8 | blocage après 5 et 20 échecs, déblocage après 15 minutes avec une horloge avancée à la main, table pleine |
| `PasswordValidatorTest` | 9 | 12 caractères minimum, 72 octets maximum (un emoji compte pour 4 octets) |

Côté front, les règles des formulaires (`adminRules.test.js`, `authRules.test.js`) et les fonctions utiles (`text.test.js`) sont testées de la même façon, sans afficher de page.

Les tests des services vérifient aussi l'**absence de requêtes en trop** (problème « N+1 ») : Mockito compte les appels aux repositories.

## Tests d'intégration et de sécurité

Ces tests lancent l'application Spring avec ses **vraies bases de test** et ses **vrais filtres de sécurité**. Ils envoient de vraies requêtes HTTP avec MockMvc et vérifient le code de réponse, le JSON et le contenu des deux bases.

| Classe de test | Nb | Ce qui est vérifié |
|---|---|---|
| `JpaRepositoryTests` | 22 | requêtes des repositories et **contraintes de la base** (`UNIQUE`, `CHECK`, clés étrangères, `CASCADE`, `RESTRICT`) |
| `SecurityIntegrationTest` | 33 | 401, 403 sans CSRF, tokens falsifiés (`alg: none`, autre clé, expiré), limite des tentatives, cookies, Actuator |
| `AdminEntryIntegrationTest` | 21 | espace admin de bout en bout : accès refusés, parcours créer → modifier → supprimer, 409, 400, MongoDB en panne, compensation, journal, purge, contrôle de cohérence |
| `FavoriteIntegrationTest` | 7 | parcours des favoris, **IDOR** entre deux comptes |
| `TrustedProxyIntegrationTest`, `UntrustedProxyIntegrationTest` | 3 | lecture de la vraie adresse IP seulement derrière le proxy de confiance, avec un vrai serveur Tomcat |

Deux pannes sont **simulées au bon moment**, car impossibles à provoquer à la main : MongoDB en panne (un espion `@MockitoSpyBean` lève une exception), et un commit PostgreSQL qui échoue après l'écriture MongoDB (transaction annulée par le test).

**Preuve qu'un test de sécurité sert à quelque chose** : le test `csrfResteActifQuandLaRequeteContientUnToken` échoue quand on retire la correction CSRF de `SecurityConfig` (la requête répondait 405 au lieu de 403). Ces tests tournent aussi dans l'intégration continue à chaque push (sous-partie 10.3).

## Tests fonctionnels

**Tests front.** Les tests front vérifient **ce que voit l'utilisateur** (textes, rôles ARIA, liens), pas les noms des composants : j'ai pu réorganiser la fiche arme en composants partagés sans modifier un seul test. Par exemple :
- `EntryPage.test.jsx` (36 tests) : les 4 modèles de fiches, sections affichées seulement si leurs données existent, error boundary ;
- `AdminEntryPage.test.jsx` (11 tests) : corps envoyé exact avec le token CSRF, JSON invalide bloqué avant l'envoi, 400 et 409 affichés.

Côté front, il n'y a ni base ni back : `fetch` est remplacé par une fonction simulée qui renvoie des données d'essai.

**Recette manuelle.** À la fin de chaque sous-étape, j'ai vérifié les parcours dans le navigateur, sur ordinateur et en mode téléphone : consultation et filtres, inscription et connexion, favoris, changement de mot de passe, suppression du compte, espace admin (dont un conflit 409 entre deux onglets), refus d'accès, contrôle de cohérence.

Pour la production, j'ai fait une recette de **13 tests** sur la pile de production lancée sur mon PC (`https://localhost`), par exemple :

| Test | Attendu | Obtenu |
|---|---|---|
| `curl -sI http://localhost/` | redirection 308 vers HTTPS | conforme |
| `curl -skI https://localhost/` | 7 en-têtes de sécurité, sans `Server` | conforme |
| corps de 600 Ko vers `/api` | 413 | conforme |
| 21 échecs de connexion | vingt 401 puis 429, vraie IP dans les logs | conforme |
| sauvegarde, suppression des volumes, restauration | mêmes nombres de lignes et de documents | conforme |

**Procédure pour lancer les tests** (Git Bash, depuis la racine du projet) :

```bash
docker compose --profile test up -d            # bases de test
cd backend && ./mvnw test; cd ..               # attendu : Tests run: 237, Failures: 0, Errors: 0
cd frontend && npm run lint && npm test; cd .. # attendu : Tests 242 passed
docker compose stop postgres-test mongo-test   # arrêter les bases de test
```

![Résultat des tests du back (BUILD SUCCESS) et du front](../images/tests-resultats.png){width=13cm}

## Jeu d'essai d'une fonctionnalité représentative

**La fonctionnalité choisie : créer une fiche depuis l'espace admin**

J'ai choisi cette fonctionnalité parce qu'elle traverse **toutes les couches** du projet et **toutes les compétences techniques** du titre : l'interface (formulaire React, éditeur JSON, vérification avant l'envoi), la sécurité (rôle ADMIN, token CSRF, injection NoSQL, *mass assignment*), le contrôleur, le composant métier (ordre des écritures, compensation, journal), l'accès aux données SQL et NoSQL, et la traçabilité.

J'ai joué trois jeux d'essai à la main le **04/12/2026**, sur mon PC, en environnement de développement : Docker (PostgreSQL 17 et MongoDB 8), back Spring Boot en profil `dev`, front Vite sur `http://localhost:5173`. Le résultat est vérifié sur le site, dans **DBeaver** (PostgreSQL) et dans **MongoDB Compass**.

**Jeu d'essai 1 : création d'une fiche, de bout en bout**

Je me connecte avec le compte ADMIN, puis j'ouvre l'espace admin depuis « My account » (capture en annexe 13.5).

| # | Cas | Données en entrée | Résultat attendu | Résultat obtenu | Écart |
|---|---|---|---|---|---|
| 1 | Création valide | catégorie Weapons ; slug `jeu-essai-weapon` ; nom `Jeu d'essai weapon` ; rareté 4 ; image `/images/silver-palace/weapons/bloodbath.webp` ; data en JSON | 201 ; message « Entry created. » ; fiche visible sur le site ; une ligne dans `entries` ; une ligne `CREATE` dans `audit_events` ; un document dans `entry_details` | message « Entry created. » ; fiche affichée sur le site ; ligne `jeu-essai-weapon` (id 3977, rareté 4) dans `entries` ; ligne `CREATE` dans `audit_events` ; document présent dans `entry_details` | aucun |
| 2 | Slug déjà pris | même catégorie, slug `bloodbath` (existe déjà) | refus 409, message sous le champ Slug, rien de créé | [À VÉRIFIER : message affiché, par ex. « An entry with this slug already exists… »] ; aucune nouvelle ligne en base | aucun |
| 3 | Slug invalide | slug `Jeu Essai` (majuscules et espace) | erreur sous le champ Slug, aucune requête envoyée | « must contain only lowercase letters, digits and hyphens » sous le champ Slug ; rien en base | aucun |
| 3b | Rareté invalide | rareté `0` | erreur sous le champ Rarity, aucune requête envoyée | « must be a whole number, 1 or more » [À VÉRIFIER] ; rien en base | aucun |
| 4 | JSON mal formé | data `{"stats": ` (incomplet) | erreur sous la zone Data, aucune requête envoyée | « Data must be valid JSON (…) » [À VÉRIFIER] ; rien en base | aucun |
| 5 | Accès refusé | compte USER `jeu-essai@example.com`, créé pour le test, qui ouvre `/admin` | page 404 : l'espace admin ne révèle pas son existence | page 404 affichée ; le nouveau compte apparaît dans `users` avec le rôle `USER` et un `password_hash` BCrypt | aucun |
| 6 | Suppression | suppression en deux temps de la fiche du cas 1 | fiche retirée du site et des deux bases ; ligne `DELETE` dans `audit_events` | fiche absente de la liste ; ligne supprimée de `entries` ; ligne `DELETE` dans `audit_events` ; document supprimé de `entry_details` | aucun |

Les messages entre guillemets sont à comparer aux captures. [À VÉRIFIER : recopier mot pour mot les messages des cas 2, 3b et 4 s'ils diffèrent.]

![Cas 1 : la ligne dans la table entries (DBeaver)](../images/jeu-essai/data-entries.png){width=13cm}

![Cas 1 : le document dans la collection entry_details (MongoDB Compass)](../images/jeu-essai/mongo-entry-details.png){width=13cm}

La fiche existe dans les deux bases, avec la même clé (`silver-palace`, `weapons`, `jeu-essai-weapon`). Le message « Entry created. », la fiche publique sur le site et l'événement `CREATE` dans `audit_events`, tracé avec le pseudo de l'admin, sont en annexe 13.5.

![Cas 2 : slug déjà pris, message sous le champ Slug](../images/jeu-essai/new-entry-slug-error.png){width=13cm}

La page 404 vue par le compte USER du cas 5 est en annexe 13.5.

Les cas 3, 3b et 4 sont bloqués **dans le navigateur**, avant tout envoi. Les cas 2 et 5 sont refusés **par le serveur**. Le cas 5 montre aussi que le front affiche une page 404 à un non-administrateur, mais la vraie protection est faite par le back : un appel direct à l'API avec un compte USER reçoit un 403 (vérifié par les tests automatiques ci-dessous).

**Les mêmes cas dans les tests automatiques** (`AdminEntryIntegrationTest`), avec des cas impossibles à jouer à la main :

| Cas automatisé | Attendu | Test |
|---|---|---|
| ADMIN, corps valide | 201, ligne dans `entries`, document dans `entry_details`, événement `CREATE` | `creerModifierPuisSupprimer` |
| slug déjà utilisé dans la catégorie | 409, aucun événement d'audit | `slugDejaPrisRepond409` |
| nom vide, image externe, data `{"$where": …}` | 400, une erreur par champ, rien dans les deux bases | `donneesInvalidesRepondent400AvecLeChamp` |
| compte USER, puis visiteur sans cookie | 403, puis 401 ; rien n'est créé | `routesAdminRefuseesAuxVisiteursEtAuxUtilisateurs` |
| ADMIN sans en-tête `X-XSRF-TOKEN` | 403, rien n'est créé | `ecrituresAdminSansTokenCsrfRepondent403` |
| catégorie inconnue | 404 | `jeuOuCategorieInconnusRepondent404` |
| MongoDB en panne (simulée) | 500 avec un message général ; aucune ligne dans PostgreSQL, aucun événement d'audit | `mongoEnPanneRienNEstCreeDansPostgres` |
| MongoDB réussit, puis la transaction PostgreSQL est annulée (simulée) | le document MongoDB est supprimé par la compensation | `creationAnnuleeApresMongoLeDocumentEstSupprime` |

**Jeux d'essai 2 et 3, en résumé**

**Jeu d'essai 2 : les contraintes de PostgreSQL.** J'ai exécuté des requêtes directement dans DBeaver, sans passer par l'application, pour vérifier que la base refuse seule les données incohérentes. J'ai créé un jeu de test `jeu-essai-game` avec deux catégories, puis :

| Test | Attendu | Obtenu |
|---|---|---|
| même slug `test` dans deux catégories | accepté | accepté (2 lignes) |
| même slug deux fois dans une catégorie | refusé | `duplicate key value violates unique constraint "uq_entries_category_slug"` |
| compte sans mot de passe ni Discord | refusé | `violates check constraint "chk_users_login_method"` |
| rareté à 0 | refusé | `violates check constraint "chk_entries_rarity"` |
| supprimer un jeu qui a des catégories | refusé (`ON DELETE RESTRICT`) | `violates foreign key constraint "fk_categories_game"` |
| nettoyage | base revenue à l'état initial | le jeu de test n'existe plus |

Chaque erreur affiche le **nom de la contrainte**, ce qui dit tout de suite quelle règle est enfreinte.

**Jeu d'essai 3 : la cohérence entre les deux bases.** MongoDB n'a pas de clé étrangère : c'est l'application qui garantit le lien avec PostgreSQL. J'ai inséré à la main, dans Compass, un document `weapon-essai` qui ne correspond à aucune fiche. Le contrôle de cohérence de l'espace admin l'a détecté : « Compared 111 entries in PostgreSQL with 23 detail documents in MongoDB. 1 orphan document in MongoDB, without an entry. » Après la suppression du document, il affiche « No orphan document: every MongoDB document has its entry. » Le message « 89 entries without a MongoDB document » est normal : une fiche sans détail est valide (catalysts, fiches pas encore détaillées).

Les captures des jeux d'essai 2 et 3 sont en annexe 13.5.

## Résultats et analyse des écarts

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
| Jeux d'essai manuels (04/12/2026) | 3 jeux d'essai | conformes |

| Fin de l'étape | Tests back | Tests front |
|---|---|---|
| 1 (API de lecture) | 39 | — |
| 2 (front) | 88 | 139 |
| 3 (comptes) | 169 | 198 |
| 4 (admin) | 228 | 241 |
| 5 (CI, production) | 237 | 242 |

**Analyse des écarts.** Pour les trois jeux d'essai joués à la main le 04/12/2026, **je n'ai constaté aucun écart** entre les résultats attendus et les résultats obtenus. Les 8 cas automatisés étaient au vert le 30/11/2026. [À VÉRIFIER : les messages exacts des cas 2, 3b et 4, à recopier depuis les captures.] Les écarts trouvés pendant le développement, avant la version figée, sont présentés en 9.7.

**Une limite connue.** La taille de `data` n'est vérifiée qu'**après** la lecture du JSON : un corps énorme serait lu en entier avant d'être refusé. Le risque est faible, car seuls les ADMIN atteignent ces routes. En production, Caddy refuse tout corps de plus de 512 Ko avant qu'il atteigne Java (réponse 413, vérifiée dans la recette). Cette protection n'existe que dans la pile de production, pas en développement.

## Corrections et améliorations

**Les écarts trouvés pendant le développement, et corrigés**

Pour chaque écart, j'ai cherché la cause, corrigé, et ajouté ou complété un test pour qu'il ne revienne pas.

| Attendu | Obtenu | Cause | Correction |
|---|---|---|---|
| 400 avec une erreur sous le champ `data` | « request: keys must… », sans le nom du champ | les routes admin ont des contraintes sur l'adresse **et** un `@Valid` sur le corps : Spring lance alors une `HandlerMethodValidationException`, pas l'exception habituelle | `GlobalExceptionHandler` range aussi ces erreurs par champ ; vérifié par le test d'intégration |
| 500 avec un message général quand MongoDB est en panne | exception non transformée en réponse 500 | aucun gestionnaire pour les erreurs imprévues | gestionnaire général : 500 avec un message fixe, détail dans les logs ; test `mongoEnPanneRienNEstCreeDansPostgres` |
| deuxième enregistrement d'un même formulaire accepté | faux conflit 409 | le formulaire gardait l'ancienne `version` de la fiche | le formulaire reprend la version renvoyée par le serveur ; test front (versions 3 puis 4 envoyées) |
| un visiteur de `/admin` voit la page 404 | redirection vers `/login`, qui révélait que la page existait | `RequireAuth` vérifiait la connexion avant le rôle | le rôle est vérifié d'abord ; test front |
| un cookie expiré n'empêche pas de lire le site | les pages publiques ne s'affichaient plus | le token expiré était refusé même sur les routes publiques | il est ignoré sur les routes publiques ; test de sécurité |

**Les améliorations de performance (Lighthouse)**

À la fin de l'étape 2, j'ai mesuré la performance du site avec Lighthouse, sur la version de production, en simulation de téléphone (profil mobile). J'ai mesuré 5 pages, corrigé les problèmes trouvés, puis mesuré de nouveau. Les rapports sont dans `docs/audits/avant/`, `docs/audits/apres/` et `docs/audits/final/`.

| Page | Performance avant | Après | Final |
|---|---|---|---|
| Accueil | 77 | 77 | 84 |
| Personnages | 72 | 86 | 93 |
| Tier list | 48 | 81 | 86 |
| Epiphanies | 46 | 89 | 94 |
| Page du jeu | — | — | 91 |

Le score « après » de l'accueil était faussé : la fenêtre était en arrière-plan pendant la mesure. Refait trois fois au premier plan, il donnait 89.

Les principales corrections :
- des images trop lourdes : j'ai créé des versions réduites avec un script (`npm run images`) et utilisé `srcset` ;
- une page qui « sautait » pendant le chargement (CLS de 0,91 sur la tier list) : j'ai réservé la place du contenu ;
- une police chargée depuis Google Fonts, qui bloquait l'affichage et envoyait l'adresse IP du visiteur à Google : la police est maintenant hébergée par le site ;
- tout le JavaScript chargé d'un coup : chaque page est maintenant un fichier séparé (`React.lazy`).

Dans l'audit final, l'accessibilité, les bonnes pratiques et le SEO sont à **100 sur les 5 pages**, et le CLS est de 0 partout. Ce que j'en retiens : il faut mesurer avant de corriger, et comparer des écarts nets plutôt qu'un ou deux points, car le score varie d'une mesure à l'autre.
