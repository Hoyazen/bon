# Tests

## Plan de tests

**La stratégie**

J'ai suivi le principe de la pyramide des tests : beaucoup de tests rapides en bas, moins de tests lents en haut. Un défaut est ainsi trouvé au niveau où il coûte le moins cher. Le plan complet est dans `docs/plan-de-tests.md`.

| Niveau | Nombre | Outils | Ce qu'il vérifie |
|---|---|---|---|
| Unitaires (back) | 118 | JUnit 5, Mockito | une classe seule (service, règle de validation), sans base : ses dépendances sont simulées |
| Intégration (back) | 46 | Spring Boot Test, vraies bases de test | les requêtes JPA et MongoDB, les contraintes de la base, le chargement des données |
| Bout en bout et sécurité (back) | 73 | MockMvc avec les vrais filtres de Spring Security | une requête HTTP complète, les deux bases, les accès refusés |
| Front | 242 | Vitest, React Testing Library | les pages et les composants tels que l'utilisateur les voit, avec une API simulée |
| Recette manuelle | — | Chrome, `curl`, DBeaver, Compass | parcours complets, mode téléphone, pile de production |

**Les règles suivies**

- Chaque fonctionnalité arrive avec ses tests, dont au moins un test d'accès refusé (401 sans connexion, 403 sans le rôle ou sans le token CSRF).
- Un test de sécurité doit pouvoir échouer : par exemple, le test de la protection CSRF échoue quand on retire la correction de `SecurityConfig`.
- Pas de temps réel dans les tests : une horloge est injectée, et les tests peuvent « avancer de 15 minutes » sans attendre.
- Les tests n'utilisent jamais la base de développement : des conteneurs PostgreSQL et MongoDB séparés, aux données en mémoire, leur sont réservés, et le profil `test` est imposé par Maven.
- Deux pannes impossibles à provoquer à la main sont simulées : MongoDB en panne, et un commit PostgreSQL qui échoue après l'écriture dans MongoDB.

**Les résultats**

Au 30/11/2026, les 237 tests back et les 242 tests front sont au vert, ESLint ne signale aucune erreur et `npm audit` ne trouve aucune vulnérabilité dans les dépendances livrées. Ces tests sont relancés à chaque envoi de code par l'intégration continue (partie 7.2).

[IMAGE : tests-resultats.png — le terminal Git Bash : la fin de ./mvnw test avec Tests run: 237, Failures: 0, Errors: 0 et BUILD SUCCESS, puis la fin de npm test avec Tests 242 passed (une capture ou un montage des deux)]

*Résultat des tests du back et du front – Git Bash*

| Fin de l'étape | Tests back | Tests front |
|---|---|---|
| 1 (API de lecture) | 39 | — |
| 2 (front) | 88 | 139 |
| 3 (comptes) | 169 | 198 |
| 4 (admin) | 228 | 241 |
| 5 (CI, production) | 237 | 242 |

Pour la production, j'ai aussi fait une recette de 13 tests sur la pile de production lancée sur mon PC : redirection de HTTP vers HTTPS, présence des 7 en-têtes de sécurité, refus d'un corps de 600 Ko (413), blocage après 20 échecs de connexion (429) avec la vraie adresse IP dans les logs, et restauration d'une sauvegarde. Tous étaient conformes.

## Jeu d'essai de la fonctionnalité la plus représentative

**La fonctionnalité choisie : créer une fiche depuis l'espace admin**

J'ai choisi cette fonctionnalité parce qu'elle traverse toutes les couches du projet : le formulaire React et sa vérification avant l'envoi, la sécurité (rôle ADMIN, token CSRF), le contrôleur, le composant métier, l'écriture dans PostgreSQL et dans MongoDB, et le journal. J'ai joué trois jeux d'essai à la main le 04/12/2026, en environnement de développement (PostgreSQL 17 et MongoDB 8 dans Docker, back en profil `dev`, front sur `http://localhost:5173`). Chaque résultat est vérifié sur le site, dans DBeaver et dans MongoDB Compass.

**Jeu d'essai 1 : création d'une fiche, de bout en bout**

| # | Entrée | Attendu | Obtenu | Écart |
|---|---|---|---|---|
| 1 | catégorie Weapons, slug `jeu-essai-weapon`, nom `Jeu d'essai weapon`, rareté 4, image de Bloodbath, data en JSON | 201, « Entry created. », fiche visible, une ligne dans `entries`, un `CREATE` dans `audit_events`, un document dans `entry_details` | « Entry created. », fiche affichée ; ligne id 3977, rareté 4 ; `CREATE` au journal ; document présent | aucun |
| 2 | slug `bloodbath`, déjà pris | refus 409, message sous le champ Slug, rien de créé | « An entry with this slug already exists in this category. » ; aucune ligne ajoutée | aucun |
| 3 | slug `Jeu Essai` (majuscules et espace) | erreur sous le champ Slug, rien d'envoyé | « Must contain only lowercase letters, digits and hyphens. » ; rien en base | aucun |
| 4 | rareté `0` | erreur sous le champ Rarity, rien d'envoyé | « Must be a whole number, 1 or more. » ; rien en base | aucun |
| 5 | data `{"stats": ` (incomplet) | erreur sous la zone Data, rien d'envoyé | « Data must be valid JSON (Unexpected end of JSON input). » ; rien en base | aucun |
| 6 | compte USER `jeu-essai@example.com` qui ouvre `/admin` | page 404, l'espace admin ne se révèle pas | page 404 ; compte présent dans `users`, rôle USER, hash BCrypt | aucun |
| 7 | suppression en deux temps de la fiche du cas 1 | fiche retirée du site et des deux bases, `DELETE` au journal | fiche absente de la liste ; ligne et document supprimés ; `DELETE` au journal | aucun |

::: {.cote-a-cote}
![](../images/jeu-essai/new-entry-created-weapon.png)

![](../images/jeu-essai/data-entries.png)
:::

*Cas 1 : message « Entry created. » (Chrome) et ligne créée dans la table entries (DBeaver)*

::: {.cote-a-cote}
![](../images/jeu-essai/mongo-entry-details.png)

![](../images/jeu-essai/data-audit-events.png)
:::

*Cas 1 : document dans entry_details (MongoDB Compass) et événement CREATE dans audit_events (DBeaver)*

La fiche existe dans les deux bases, avec la même clé (`silver-palace`, `weapons`, `jeu-essai-weapon`), et sa création est tracée avec le pseudo de l'admin.

::: {.cote-a-cote}
![](../images/jeu-essai/new-entry-slug-error.png)

![](../images/jeu-essai/new-entry-error-json.png)
:::

*Cas 2 et 5 : slug déjà pris, refusé par le serveur, et JSON incomplet, bloqué avant l'envoi – Chrome*

Les cas 3, 4 et 5 sont bloqués dans le navigateur, avant tout envoi. Le cas 2 est refusé par le serveur. Les captures des cas 3, 4, 6 et 7 sont en annexe 4.

Les mêmes cas sont aussi joués par les tests automatiques (`AdminEntryIntegrationTest`), avec des cas impossibles à faire à la main : un compte USER qui appelle directement l'API reçoit 403, un visiteur 401 ; une requête sans token CSRF reçoit 403 ; une clé `$where` dans `data` donne 400 ; MongoDB en panne donne 500 sans aucune ligne dans PostgreSQL ; et un document MongoDB est bien supprimé quand la transaction PostgreSQL est annulée.

**Jeu d'essai 2 : les contraintes de PostgreSQL**

J'ai exécuté des requêtes directement dans DBeaver, sans passer par l'application, sur un jeu de test `jeu-essai-game` à deux catégories, pour vérifier que la base refuse seule les données incohérentes.

| Entrée | Attendu | Obtenu | Écart |
|---|---|---|---|
| même slug `test` dans deux catégories | accepté | 2 lignes ajoutées | aucun |
| même slug deux fois dans une catégorie | refusé | `duplicate key value violates unique constraint "uq_entries_category_slug"` | aucun |
| compte sans mot de passe ni Discord | refusé | `violates check constraint "chk_users_login_method"` | aucun |
| rareté à 0 | refusé | `violates check constraint "chk_entries_rarity"` | aucun |
| suppression d'un jeu qui a des catégories | refusé | `violates foreign key constraint "fk_categories_game"` | aucun |
| nettoyage | base revenue à l'état initial | le jeu de test n'existe plus | aucun |

::: {.cote-a-cote}
![](../images/jeu-essai/sql-creation-entries-error.png)

![](../images/jeu-essai/sql-delete-game-error.png)
:::

*Slug en double et suppression d'un jeu, refusés par la base – DBeaver*

Chaque erreur affiche le nom de la contrainte, ce qui dit tout de suite quelle règle est enfreinte. Les identifiants sautent parfois d'un numéro : une insertion refusée consomme quand même un numéro de la séquence.

**Jeu d'essai 3 : la cohérence entre les deux bases**

MongoDB n'a pas de clé étrangère : c'est l'application qui garantit le lien avec PostgreSQL. J'ai inséré à la main, dans Compass, un document `weapon-essai` qui ne correspond à aucune fiche, puis lancé le contrôle de cohérence de l'espace admin.

| Entrée | Attendu | Obtenu | Écart |
|---|---|---|---|
| document `weapon-essai` sans fiche | signalé comme orphelin | « Compared 111 entries in PostgreSQL with 23 detail documents in MongoDB. 1 orphan document in MongoDB, without an entry. » | aucun |
| suppression du document dans Compass | plus aucun orphelin | « No orphan document: every MongoDB document has its entry. » | aucun |

::: {.cote-a-cote}
![](../images/jeu-essai/mongodb-insert-weapon-error-site.png)

![](../images/jeu-essai/mongodb-delete-clean.png)
:::

*Contrôle de cohérence avant et après la suppression de l'orphelin – Chrome*

Le message « 89 entries without a MongoDB document » est normal : une fiche sans détail est valide (catalysts, fiches pas encore détaillées). Seul un document MongoDB sans fiche est une vraie incohérence.

**Analyse des écarts**

Sur la version figée, je n'ai constaté aucun écart entre les résultats attendus et obtenus, ni dans les trois jeux d'essai, ni dans les tests automatiques. Pendant le développement, les tests avaient trouvé trois écarts, que j'ai corrigés en ajoutant chaque fois un test pour qu'ils ne reviennent pas :

| Attendu | Obtenu | Cause et correction |
|---|---|---|
| 400 avec l'erreur sous le champ `data` | message sans le nom du champ | avec des contraintes sur l'adresse et le corps, Spring lève une autre exception ; le gestionnaire d'erreurs la range maintenant par champ |
| 500 avec un message général si MongoDB tombe | erreur non transformée | un gestionnaire général renvoie un message fixe, le détail reste dans les logs |
| deuxième enregistrement d'un même formulaire accepté | faux conflit 409 | le formulaire reprend maintenant la version renvoyée par le serveur |

Une limite reste connue : la taille de `data` n'est vérifiée qu'après la lecture du JSON. Le risque est faible, car seuls les ADMIN atteignent ces routes, et en production Caddy refuse tout corps de plus de 512 Ko avant qu'il atteigne Java.
