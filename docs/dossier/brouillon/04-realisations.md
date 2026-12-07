# Réalisations

Les captures de code de cette partie sont prises sur la version figée `v1.0.0`. Les numéros de ligne cités dans les explications sont ceux du fichier.

## Création de la base de données

La base n'est jamais créée par Hibernate : le réglage `spring.jpa.hibernate.ddl-auto=validate` lui demande seulement de vérifier que les entités Java correspondent aux tables. C'est Flyway qui crée et modifie la base, avec des scripts SQL numérotés, exécutés au démarrage du back. Une migration déjà commitée n'est jamais modifiée : chaque changement est une nouvelle migration. Le projet en compte 11, de `V1__create_tables.sql` (les 7 tables de départ) à `V11__add_entry_audit.sql` (le journal de l'espace admin).

[IMAGE : dbeaver-flyway-history.png — DBeaver, contenu de la table flyway_schema_history : les 11 migrations V1 à V11, avec leur description, leur date et success = true]

*Les 11 migrations appliquées par Flyway – DBeaver*

**Création d'une table : `entries`**

[IMAGE : code-v1-entries.png — backend/src/main/resources/db/migration/V1__create_tables.sql, lignes 33 à 47 : la création de la table entries]

*Création de la table des fiches (migration V1) – VS Code*

Ligne 35, l'identifiant est généré par PostgreSQL. Lignes 39 et 40, la rareté et l'image sont facultatives : les catalysts n'ont pas de rareté. Ligne 43, la clé étrangère `fk_entries_category` utilise `ON DELETE RESTRICT` : on ne peut pas supprimer une catégorie qui contient encore des fiches, et une erreur ne peut pas effacer toute une rubrique en cascade. Ligne 45, `uq_entries_category_slug` rend le slug unique dans sa catégorie (règle RG3). Ligne 46, `chk_entries_rarity` refuse une rareté nulle ou négative. Chaque contrainte a un nom explicite : quand une règle est violée, PostgreSQL affiche ce nom dans l'erreur, ce qui dit tout de suite quelle règle est en cause (partie 6.2).

**Modification de la base : le journal d'audit**

[IMAGE : code-v11-audit.png — backend/src/main/resources/db/migration/V11__add_entry_audit.sql, lignes 6 à 35 : les deux colonnes ajoutées à entries et la création de audit_events]

*Ajout du journal des modifications (migration V11) – VS Code*

Ligne 9, `updated_at` n'a volontairement pas de valeur par défaut : sinon toutes les fiches existantes afficheraient « Last updated » à la date de la migration, ce qui serait faux. Ligne 13, `version` sert au verrou optimiste ; sa valeur par défaut 0 garde les lignes existantes valides. Lignes 16 à 35, la table `audit_events` recopie le pseudo et les trois slugs (lignes 21 à 26), et n'a pas de clé étrangère vers la fiche (ligne 28) : la trace d'une fiche supprimée reste. Ligne 33, `ON DELETE SET NULL` garde l'événement si le compte de l'admin est supprimé. Ligne 34, `chk_audit_events_action` n'accepte que `CREATE`, `UPDATE` et `DELETE`.

## Composants d'accès aux données SQL et NoSQL

**SQL : un repository JPA**

[IMAGE : code-entry-repository.png — backend/src/main/java/me/gamebase/repository/EntryRepository.java, lignes 12 à 40 : les méthodes dérivées et la requête JPQL findAllKeys]

*Accès à la table des fiches – VS Code*

Ligne 15, l'interface étend `JpaRepository` : Spring Data fournit l'enregistrement, la lecture et la suppression. Lignes 20 et 24, les méthodes sont dérivées de leur nom : Spring écrit la requête SQL, avec des paramètres. Ligne 20, le tri suit la maquette : rareté décroissante, puis nom. Ligne 24, la recherche demande la catégorie, car un slug n'est unique que dans sa catégorie. Lignes 35 à 40, `findAllKeys` est une requête JPQL qui crée directement un DTO avec les trois slugs : pour le contrôle de cohérence, seules trois colonnes sont lues, en une requête, au lieu de charger toutes les entités. Aucune requête n'est construite en collant des chaînes, ce qui protège contre l'injection SQL.

[IMAGE : code-audit-repository.png — backend/src/main/java/me/gamebase/repository/AuditEventRepository.java, lignes 14 à 24 : la purge du journal en une seule requête]

*Purge du journal après un an – VS Code*

La Privacy Policy annonce que le journal des administrateurs est gardé un an. Lignes 22 à 24, une tâche planifiée appelle chaque nuit cette requête de suppression. J'ai écrit la requête moi-même, car la méthode dérivée équivalente chargerait chaque ligne en mémoire avant de la supprimer (lignes 18 et 19). Ligne 22, `@Modifying` indique que la requête modifie la base. Ligne 24, `:limit` est un paramètre nommé, jamais collé dans la requête.

**NoSQL : le document et son repository MongoDB**

[IMAGE : code-entry-detail.png — backend/src/main/java/me/gamebase/model/EntryDetail.java, lignes 14 à 37 : le document MongoDB, son index unique composé et le champ data]

*Le document MongoDB d'une fiche – VS Code*

Ligne 16, `@Document` relie la classe à la collection `entry_details`. Lignes 20 à 24, l'index unique composé sur `game`, `category` et `slug` empêche deux détails pour la même fiche ; son nom suit la même convention que les contraintes PostgreSQL (ligne 19). Lignes 31 à 33, les trois champs de la racine font le lien avec PostgreSQL. Ligne 37, tout le contenu propre à la catégorie est rangé dans `data`, une `Map` : Spring Data doit connaître les champs de la racine, mais accepte n'importe quelle forme à l'intérieur d'une Map, sans une classe Java par type de fiche.

[IMAGE : code-entry-detail-repository.png — backend/src/main/java/me/gamebase/repository/EntryDetailRepository.java, lignes 14 à 32 : les méthodes dérivées et la projection findAllKeys]

*Accès à la collection entry_details – VS Code*

Ligne 14, `MongoRepository` fonctionne comme `JpaRepository`, mais pour MongoDB. Ligne 17, la recherche d'un détail utilise l'index unique. Ligne 21, `findByGameAndCategory` charge les détails de toute une liste en une seule requête, au lieu d'une requête par fiche (le problème « N+1 »). Lignes 30 à 32, `findAllKeys` est l'équivalent MongoDB de la requête JPQL vue plus haut : la projection `fields` ne renvoie que les trois clés, et `data`, qui peut peser jusqu'à 100 Ko, n'est pas lu.

## Composants métier

**Créer une fiche dans les deux bases**

[IMAGE : code-create-entry.png — backend/src/main/java/me/gamebase/service/AdminEntryService.java, lignes 69 à 96 : la méthode createEntry]

*Création d'une fiche dans PostgreSQL puis MongoDB – VS Code*

C'est l'application de la règle « PostgreSQL décide, MongoDB suit ». Ligne 69, `@Transactional` regroupe les écritures PostgreSQL : elles sont validées ou annulées ensemble. Lignes 73 à 75, un slug déjà pris donne une erreur métier, transformée en réponse 409. Ligne 85, `saveAndFlush` envoie l'`INSERT` tout de suite : si un autre admin vient de créer le même slug, la contrainte `uq_entries_category_slug` le refuse ici, avant d'écrire dans MongoDB (lignes 86 à 88). Ligne 89, l'événement du journal est écrit dans la même transaction : une fiche et sa trace existent ensemble ou pas du tout. Ligne 92, le document MongoDB est écrit en dernier. S'il échoue, l'exception sort de la méthode et Spring annule PostgreSQL. Ligne 95, la méthode renvoie un DTO, jamais l'entité.

[IMAGE : code-write-data.png — backend/src/main/java/me/gamebase/service/AdminEntryService.java, lignes 175 à 191 : la méthode writeData et l'enregistrement de la compensation]

*Écriture dans MongoDB et compensation – VS Code*

Lignes 180 à 182, le service lit l'ancien contenu du document, ou `null` s'il n'existait pas. Lignes 183 à 188, il crée ou remplace le document. Ligne 190, il enregistre auprès de la transaction l'action qui défait cette écriture : si le commit PostgreSQL échoue ensuite, l'ancien contenu est remis, ou le document est supprimé. C'est une compensation. Elle n'est enregistrée qu'après une écriture réussie : si MongoDB a échoué, il n'y a rien à défaire.

**Se connecter sans révéler les comptes**

[IMAGE : code-auth-login.png — backend/src/main/java/me/gamebase/service/AuthService.java, lignes 74 à 100 : la méthode login]

*Connexion d'un utilisateur – VS Code*

Lignes 79 à 82, une connexion bloquée est refusée tout de suite, même avec le bon mot de passe : sinon le blocage ne servirait à rien. Lignes 87 et 88, si l'email est inconnu, le mot de passe est comparé à un hash factice : BCrypt est toujours calculé, donc la réponse prend le même temps, que le compte existe ou non. Lignes 91 à 97, chaque échec est compté et écrit dans les logs, sans jamais le mot de passe, et donne la même erreur : on ne peut pas savoir si un email a un compte. Ligne 99, une connexion réussie efface les échecs de cet email. Ligne 100, le service renvoie l'utilisateur et son jeton.

La limite des tentatives est gérée par `LoginAttemptService` : après 5 échecs pour un email ou 20 pour une adresse IP, la connexion est refusée pendant 15 minutes (réponse 429). Les compteurs sont gardés en mémoire, dans une table limitée à 10 000 entrées et nettoyée toutes les 5 minutes. Si elle est pleine malgré le nettoyage, le service refuse les connexions plutôt que de désactiver la protection.

## Interfaces utilisateur

**La maquette et la réalisation**

Chaque page a été codée avec sa maquette ouverte à côté. Les éléments qui se répètent (barre latérale, barre du haut, cartes, slider, onglets, pied de page) sont devenus un seul composant React réutilisé, avec son fichier CSS.

::: {.cote-a-cote}
[IMAGE : maquette-accueil.png — la maquette de la page d'accueil, sur ordinateur]

[IMAGE : site-accueil.png — la page d'accueil réalisée, sur ordinateur, au même cadrage que la maquette]
:::

*Page d'accueil : maquette (à gauche) et réalisation (à droite) – outil de maquettage en ligne et Chrome*

::: {.cote-a-cote}
[IMAGE : maquette-liste.png — la maquette de la liste des personnages, avec ses filtres]

[IMAGE : site-liste.png — la liste des personnages réalisée, avec un filtre d'élément actif et le nombre de résultats]
:::

*Liste des personnages : maquette (à gauche) et réalisation (à droite) – outil de maquettage en ligne et Chrome*

::: {.cote-a-cote}
[IMAGE : maquette-fiche.png — la maquette de la fiche d'une arme (Bloodbath), avec le slider des niveaux et les raffinements]

[IMAGE : site-fiche.png — la fiche de l'arme Bloodbath réalisée, au même cadrage que la maquette]
:::

*Fiche d'une arme : maquette (à gauche) et réalisation (à droite) – outil de maquettage en ligne et Chrome*

La structure, les couleurs et les tailles sont reprises de la maquette. La différence visible est la largeur : le contenu occupe toute la place à droite de la barre latérale (partie 3.2). Les cartes, les filtres et les blocs d'une fiche viennent des données : un bloc n'est affiché que si ses données existent.

**Des filtres construits à partir des données**

[IMAGE : code-category-page.png — frontend/src/pages/CategoryPage.jsx, lignes 105 à 120 : les groupes de filtres et le filtrage de la liste]

*Filtres d'une liste – VS Code*

Lignes 107 à 109, les filtres ne sont pas écrits dans le code : ils viennent de la table `category_filters`, renvoyée par l'API. Les personnages ont un filtre « Element » et un filtre « Role », les armes n'en ont pas. Ligne 109, un groupe qui n'a qu'une seule valeur est caché, car il ne servirait à rien. Lignes 114 à 120, le filtrage se fait dans le navigateur : une rubrique contient quelques dizaines de fiches, la réponse est donc instantanée, sans appel à l'API à chaque lettre tapée. Ligne 118, `every` combine tous les filtres choisis. Ligne 120, la recherche ignore les majuscules.

**Le responsive**

Sous 792 px de large, la barre latérale devient un menu « burger » plein écran. Les grilles de cartes s'adaptent à la largeur, et un tableau qui aurait défilé sur téléphone devient une liste de cartes. J'ai vérifié chaque page en mode téléphone dans le navigateur.

::: {.cote-a-cote}
[IMAGE : site-mobile-burger.png — le site en mode téléphone (moins de 792 px), menu burger plein écran ouvert]

[IMAGE : site-mobile-fiche.png — une fiche de personnage en mode téléphone, avec ses onglets]
:::

*Menu burger et fiche sur téléphone – Chrome (mode téléphone)*

**L'accessibilité**

J'ai suivi les critères des WCAG 2.2 et du RGAA 4.1. Le focus reste toujours visible au clavier. Les onglets de la fiche personnage suivent le modèle ARIA (`tablist`, `tab`, `tabpanel`) et changent avec les flèches du clavier. Les sliders s'utilisent au clavier. Les états sont annoncés aux lecteurs d'écran : lien actif (`aria-current`), filtre choisi (`aria-pressed`), nombre de résultats (`aria-live`). Chaque champ de formulaire a un vrai `<label>`, et ses erreurs lui sont reliées par `aria-describedby`. Les images décoratives ont un texte alternatif vide. Lighthouse donne un score d'accessibilité de 100 sur les 5 pages mesurées.

## Espace d'administration

L'espace admin permet de gérer les fiches sans toucher à la base à la main. Il n'avait pas de maquette : il reprend les composants des pages maquettées (en-tête de page, champs de formulaire, boutons).

[IMAGE : admin-liste-fiches.png — l'espace admin, page des fiches de la rubrique Weapons : le tableau des fiches avec la recherche et le bouton de création]

*Tableau des fiches d'une rubrique – Chrome*

Le formulaire est commun à toutes les rubriques. Il contient les champs communs (slug, nom, nom court, rareté, image, date de sortie), un aperçu de l'image, et une zone JSON pour le contenu détaillé, dont la forme change d'une rubrique à l'autre. « Copy structure from… » remplit cette zone avec le contenu d'une autre fiche, à adapter ensuite.

![](../images/jeu-essai/new-entry-weapon.png){width=15cm}

*Formulaire de création d'une arme, rempli – Chrome*

[IMAGE : code-admin-submit.png — frontend/src/pages/AdminEntryPage.jsx, lignes 185 à 214 : la fonction handleSubmit du formulaire]

*Envoi du formulaire d'une fiche – VS Code*

Lignes 185 à 191, `entryFormErrors` vérifie les champs avec les mêmes règles que le back et lit le JSON : s'il y a une erreur, rien n'est envoyé, et le message s'affiche sous le champ. Ligne 195, le corps est envoyé avec la version de la fiche. Lignes 198 à 202, après une modification, le formulaire reprend la nouvelle version renvoyée par le serveur ; sans cela, un deuxième enregistrement était pris pour un conflit. Lignes 203 à 210, les erreurs du serveur sont rangées par champ : 400 pour une donnée invalide, 409 pour un slug déjà pris ou une fiche modifiée entre-temps. Ces vérifications sont un confort : la vraie validation est faite par le serveur.

[IMAGE : code-admin-controller.png — backend/src/main/java/me/gamebase/controller/AdminEntryController.java, lignes 47 à 56 : la route POST de création d'une fiche]

*Route de création d'une fiche – VS Code*

Ligne 49, la route `POST /api/admin/games/{game}/{category}` n'est accessible qu'au rôle ADMIN (partie 5.1). Lignes 51 et 52, les slugs de l'adresse sont validés (`@Pattern`, `@Size`). Ligne 53, `@Valid` valide le corps. Ligne 54, l'id de l'admin vient du jeton, jamais du corps : c'est lui qui est écrit dans le journal. Ligne 55, la réponse est 201 avec la fiche créée.

[IMAGE : code-entry-create-request.png — backend/src/main/java/me/gamebase/dto/EntryCreateRequest.java, lignes 14 à 29 : le DTO reçu à la création et ses règles de validation]

*Données reçues à la création d'une fiche – VS Code*

Lignes 15 et 16, seuls ces champs peuvent être envoyés : un champ `game` ou `role` ajouté au JSON est ignoré (protection contre le *mass assignment*). Ligne 20, le slug suit la règle commune (minuscules, chiffres et tirets). Ligne 22, le nom ne peut pas être vide. Ligne 25, la rareté vaut au moins 1, comme la contrainte de la base. Ligne 26, l'image doit être un chemin du site. Ligne 29, `@ValidEntryData` vérifie tout le contenu de `data` (partie 5.2).

Chaque création, modification et suppression est visible dans « Recent changes », avec le pseudo de l'admin, l'action et les champs modifiés. La suppression se fait en deux temps, avec un rappel de ce qui sera perdu. Deux admins ne peuvent pas écraser leurs modifications sans le savoir : la colonne `version` (verrou optimiste) fait répondre 409 à un formulaire trop ancien.

[IMAGE : admin-recent-changes.png — l'espace admin, bloc « Recent changes » : les derniers événements CREATE, UPDATE et DELETE avec le pseudo, la fiche et la date]

*Journal des modifications de l'espace admin – Chrome*
