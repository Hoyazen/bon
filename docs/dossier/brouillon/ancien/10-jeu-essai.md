# Jeu d'essai de la fonctionnalité la plus représentative

## La fonctionnalité choisie : créer une fiche depuis l'espace admin

J'ai choisi cette fonctionnalité parce qu'elle traverse **toutes les couches** du projet et **toutes les compétences techniques** du titre :
- **l'interface** : le formulaire React, son éditeur JSON et la vérification avant l'envoi ;
- **la sécurité** : le rôle ADMIN, le token CSRF, l'injection NoSQL, le *mass assignment* ;
- **le contrôleur** : la validation de l'adresse et du corps ;
- **le composant métier** : l'ordre des écritures, la compensation, le journal ;
- **l'accès aux données SQL et NoSQL** : la ligne `entries` et le document `entry_details` ;
- **la traçabilité** : l'événement dans `audit_events`.

J'ai joué trois jeux d'essai à la main le **04/12/2026**, sur mon PC, en environnement de développement : Docker (PostgreSQL 17 et MongoDB 8), back Spring Boot en profil `dev`, front Vite sur `http://localhost:5173`. Le résultat est vérifié sur le site, dans **DBeaver** (PostgreSQL) et dans **MongoDB Compass**.

## Jeu d'essai 1 : création d'une fiche, de bout en bout

Je me connecte avec le compte ADMIN, puis j'ouvre l'espace admin depuis « My account ».

![Page « My account » d'un compte ADMIN, avec le lien vers l'espace admin](../images/jeu-essai/myaccount-admin.png){width=14cm}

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

### Cas 1 : la création vérifiée à trois endroits

![Cas 1 : la fiche vient d'être créée, message « Entry created. »](../images/jeu-essai/new-entry-created-weapon.png){width=14cm}

![Cas 1 : la ligne dans la table entries (DBeaver)](../images/jeu-essai/data-entries.png){width=15cm}

![Cas 1 : le document dans la collection entry_details (MongoDB Compass)](../images/jeu-essai/mongo-entry-details.png){width=15cm}

La fiche existe dans les deux bases, avec la même clé (`silver-palace`, `weapons`, `jeu-essai-weapon`). La fiche publique sur le site et l'événement `CREATE` dans `audit_events`, tracé avec le pseudo de l'admin, sont en annexe F.

### Cas 2 et 5 : les refus

![Cas 2 : slug déjà pris, message sous le champ Slug](../images/jeu-essai/new-entry-slug-error.png){width=14cm}

![Cas 5 : un compte USER qui ouvre /admin voit la page 404](../images/jeu-essai/404-admin-user.png){width=14cm}

Les cas 3, 3b et 4 sont bloqués **dans le navigateur**, avant tout envoi. Les cas 2 et 5 sont refusés **par le serveur**. Le cas 5 montre aussi que le front affiche une page 404 à un non-administrateur, mais la vraie protection est faite par le back : un appel direct à l'API avec un compte USER reçoit un 403 (vérifié par les tests automatiques, ci-dessous). Les autres captures de ce jeu d'essai sont en annexe F.

### Les mêmes cas dans les tests automatiques

Les cas de ce jeu d'essai sont aussi couverts par `AdminEntryIntegrationTest`, lancé à chaque exécution des tests et dans la CI. Ces tests ajoutent des cas impossibles à jouer à la main.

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

Ces 8 cas étaient au vert le 30/11/2026, avec les 237 tests du back.

## Jeux d'essai 2 et 3, en résumé

**Jeu d'essai 2 : les contraintes de PostgreSQL.** J'ai exécuté des requêtes directement dans DBeaver, sans passer par l'application, pour vérifier que la base refuse seule les données incohérentes. J'ai créé un jeu de test `jeu-essai-game` avec deux catégories, puis :

| Test | Attendu | Obtenu |
|---|---|---|
| même slug `test` dans deux catégories | accepté | accepté (2 lignes) |
| même slug deux fois dans une catégorie | refusé | `duplicate key value violates unique constraint "uq_entries_category_slug"` |
| compte sans mot de passe ni Discord | refusé | `violates check constraint "chk_users_login_method"` |
| rareté à 0 | refusé | `violates check constraint "chk_entries_rarity"` |
| supprimer un jeu qui a des catégories | refusé (`ON DELETE RESTRICT`) | `violates foreign key constraint "fk_categories_game"` |
| nettoyage | base revenue à l'état initial | le jeu de test n'existe plus |

Chaque erreur affiche le **nom de la contrainte**, ce qui dit tout de suite quelle règle est enfreinte. Les captures sont en annexe G.

**Jeu d'essai 3 : la cohérence entre les deux bases.** MongoDB n'a pas de clé étrangère : c'est l'application qui garantit le lien avec PostgreSQL. J'ai inséré à la main, dans Compass, un document `weapon-essai` qui ne correspond à aucune fiche. Le contrôle de cohérence de l'espace admin l'a détecté : « Compared 111 entries in PostgreSQL with 23 detail documents in MongoDB. 1 orphan document in MongoDB, without an entry. » Après la suppression du document, il affiche « No orphan document: every MongoDB document has its entry. » Le message « 89 entries without a MongoDB document » est normal : une fiche sans détail est valide (catalysts, fiches pas encore détaillées). Les captures sont en annexe H.

## Analyse des écarts

### Sur la version figée
Pour les trois jeux d'essai joués à la main le 04/12/2026, **je n'ai constaté aucun écart** entre les résultats attendus et les résultats obtenus. Les 8 cas automatisés étaient au vert le 30/11/2026. [À VÉRIFIER : les messages exacts des cas 2, 3b et 4, à recopier depuis les captures.]

### Les écarts trouvés pendant le développement, et corrigés
Plusieurs écarts sont apparus pendant le développement de cette fonctionnalité (étape 4). Pour chacun, j'ai cherché la cause, corrigé, et ajouté ou complété un test pour qu'il ne revienne pas.

| Attendu | Obtenu | Cause | Correction |
|---|---|---|---|
| 400 avec une erreur sous le champ `data` | « request: keys must… », sans le nom du champ | les routes admin ont des contraintes sur l'adresse **et** un `@Valid` sur le corps : Spring lance alors une `HandlerMethodValidationException`, pas l'exception habituelle | `GlobalExceptionHandler` range aussi ces erreurs par champ ; trouvé et vérifié par le test d'intégration |
| 500 avec un message général quand MongoDB est en panne | exception non transformée en réponse 500 | aucun gestionnaire pour les erreurs imprévues | gestionnaire général : 500 avec un message fixe, détail dans les logs ; test `mongoEnPanneRienNEstCreeDansPostgres` |
| deuxième enregistrement d'un même formulaire accepté | faux conflit 409 | le formulaire gardait l'ancienne `version` de la fiche | le formulaire reprend la version renvoyée par le serveur ; test front (versions 3 puis 4 envoyées) |

### Une limite connue
La taille de `data` n'est vérifiée qu'**après** la lecture du JSON : un corps énorme serait lu en entier avant d'être refusé. Le risque est faible, car seuls les ADMIN atteignent ces routes. En production, Caddy refuse maintenant tout corps de plus de 512 Ko avant qu'il atteigne Java (réponse 413, vérifiée dans la recette). Cette protection n'existe que dans la pile de production, pas en développement.
