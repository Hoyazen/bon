# Conception

## Cas d'utilisation

Le diagramme de cas d'utilisation montre ce que chaque type d'utilisateur peut faire sur le site. Je l'ai établi à partir des besoins fonctionnels (partie 1.3), puis fait valider par mon formateur avant le développement.

[IMAGE : cas-utilisation.png — export du diagramme de cas d'utilisation (docs/dossier/diagrammes/cas-utilisation.uxf) : acteurs Visiteur, Utilisateur connecté, Administrateur et Tâche planifiée, avec les relations include et extend]

*Diagramme de cas d'utilisation de la V1 – UMLet*

Les acteurs héritent les uns des autres : l'utilisateur connecté peut faire tout ce que fait le visiteur, et l'administrateur tout ce que fait l'utilisateur connecté. Un quatrième acteur, la tâche planifiée, purge chaque nuit le journal des événements de plus d'un an. Trois relations sont à remarquer :

- « Filtrer et rechercher dans une liste » **étend** « Consulter la liste d'une catégorie » : c'est un comportement facultatif ;
- « Changer son mot de passe » et « Supprimer son compte » **incluent** « Confirmer avec son mot de passe » : être connecté ne suffit pas pour une action grave ;
- « Créer », « Modifier » et « Supprimer une fiche » **incluent** « Enregistrer l'action dans le journal » : aucune modification ne peut se faire sans trace.

## Charte graphique, maquettes et enchaînement des pages

**La charte graphique**

L'identité visuelle de Gamebase est un thème sombre, qui met en valeur les illustrations des jeux, avec une seule couleur d'accent, l'orange `#FF6B2C`. Toutes les couleurs, la police et les marges sont écrites une seule fois, sous forme de variables CSS, dans `frontend/src/styles/tokens.css`. Les autres fichiers CSS les utilisent (`var(--color-accent)`) : changer une couleur se fait à un seul endroit.

[IMAGE : code-tokens-css.png — frontend/src/styles/tokens.css, lignes 33 à 61 : l'accent, les couleurs des raretés, la couleur des erreurs, les couleurs de la tier list, la police et la marge des pages]

*Variables de la charte graphique – VS Code*

Ligne 34, l'accent orange sert au lien actif, au focus et aux boutons. Lignes 36 à 38, les trois couleurs de rareté distinguent les fiches 5, 4 et 3 étoiles. Ligne 42, la couleur des erreurs est un rouge doux : la maquette ne dessinait pas les erreurs, et l'orange était déjà la couleur du focus ; son contraste de 7,2:1 dépasse les 4,5:1 demandés par le WCAG. Lignes 51 à 56, les niveaux de la tier list vont du rouge (SSS) au bleu (D). Ligne 58, la police Inter Tight est hébergée par le site. Ligne 61, la marge des pages va de 20 px sur téléphone à 40 px sur grand écran.

**Les maquettes**

J'ai réalisé la maquette avec un outil de maquettage en ligne, avant de commencer le développement. Elle contient 13 pages : l'accueil, la connexion, la page du jeu, les 5 listes, la tier list et un modèle pour chaque type de fiche (personnage, arme, artefact, epiphany). Elle fixe la structure, les couleurs, les espacements, les tailles de police, les survols et les règles responsive. Chaque page React a été codée avec la maquette ouverte à côté ; la comparaison de trois pages est présentée en partie 4.4.

[IMAGE : maquette-tier-list.png — la maquette de la page tier list sur ordinateur, avec les niveaux SSS à D et les cartes des personnages]

*Maquette de la page tier list – outil de maquettage en ligne*

Quelques écarts sont volontaires, et notés dans mon journal :

| Écart avec la maquette | Raison |
|---|---|
| Le contenu occupe toute la largeur à droite de la barre latérale | sur un écran de 1920 px, la largeur maximale de 1240 px laissait environ 220 px vides de chaque côté |
| Onglet « Review » de la fiche personnage en « Coming soon » | la maquette ne contenait qu'un texte de remplacement : je n'invente pas de contenu |
| Bouton Discord désactivé | la connexion Discord n'est pas codée dans la V1 : pas de bouton qui ne fait rien |
| Pages sans maquette (Guides, 404, compte, admin) | elles reprennent les composants des pages maquettées, sans design inventé |

**L'enchaînement des pages**

[IMAGE : enchainement.png — export du schéma d'enchaînement des pages (docs/dossier/diagrammes/enchainement.uxf) : accueil, page du jeu, listes, fiches, tier list, connexion, compte, favoris, espace admin]

*Enchaînement des pages du site – UMLet*

Trois parcours principaux ressortent du schéma :

- **consultation** : accueil, page du jeu, liste, puis fiche ; la tier list mène aussi aux fiches ;
- **compte** : l'étoile « favori » d'une fiche, sans être connecté, mène à la connexion, puis ramène à la fiche ;
- **administration** : mon compte, espace admin, fiches d'une rubrique, puis création ou modification d'une fiche.

Un visiteur ou un utilisateur USER qui ouvre une adresse `/admin` voit la page 404 : le site ne révèle pas que la page existe. La vraie protection est faite par le back, qui répond 401 ou 403.

## Architecture logicielle

**Le back-end : des couches**

Le back est une API REST écrite avec Spring Boot. Une requête traverse toujours les mêmes couches, dans le même ordre :

| Couche | Rôle | Exemple |
|---|---|---|
| controller | reçoit la requête HTTP, valide l'adresse et le corps, renvoie la réponse | `AdminEntryController` |
| service | applique les règles métier, gère les transactions | `AdminEntryService` |
| repository | accède aux données, sans SQL écrit à la main | `EntryRepository`, `EntryDetailRepository` |
| model | entités JPA et documents MongoDB | `Entry`, `EntryDetail` |
| dto | objets reçus et renvoyés par l'API | `EntryCreateRequest`, `AdminEntryDto` |

Un contrôleur n'appelle jamais un repository directement. L'API ne renvoie jamais une entité, seulement des DTO : je choisis exactement les champs qui sortent, et le hash d'un mot de passe ne peut pas partir par erreur dans une réponse. Les erreurs sont transformées au même endroit (`GlobalExceptionHandler`) en réponses au format standard ProblemDetail : 400, 401, 403, 404, 409, 429 ou 500.

**Deux bases : « PostgreSQL décide, MongoDB suit »**

PostgreSQL et MongoDB n'ont pas de transaction commune. J'ai donc fixé une règle : PostgreSQL est la référence. Une fiche existe si sa ligne `entries` existe. Le document MongoDB est écrit après la ligne PostgreSQL, et défait si PostgreSQL annule. Dans le pire des cas, il reste un document MongoDB sans fiche (un « orphelin ») : il est invisible sur le site, et le contrôle de cohérence de l'espace admin le signale. Le code de cette règle est présenté en partie 4.3.

**Le front-end : des pages génériques**

Le front est une application React d'une seule page. React Router choisit la page à afficher selon l'adresse, et les données arrivent de l'API en JSON.

[IMAGE : code-app-routes.png — frontend/src/App.jsx, lignes 68 à 81 : les routes des pages d'un jeu (/:game, :category, :category/:slug, guides, tier-list et la 404)]

*Routes des pages d'un jeu – VS Code*

Ligne 69, une seule route `/:game` sert à tous les jeux, avec la mise en page commune `GameLayout`. Lignes 72 et 73, les chemins fixes `guides` et `tier-list` sont préférés par React Router à une catégorie. Ligne 75, une seule page de liste sert aux 5 rubriques, et ligne 78, une seule page de fiche affiche n'importe quelle fiche. Ligne 80, toute adresse inconnue affiche la page 404 dans la mise en page du jeu. Chaque page est chargée à la demande (`React.lazy`) : le navigateur ne télécharge que le code de la page ouverte.

**« Un nouveau jeu = des données, pas du code »**

Tout ce qui change d'un jeu à l'autre vient de la base, et le front ne contient aucun nom de catégorie : la forme des cartes (`card_style`), les filtres d'une liste (table `category_filters`), le texte d'introduction, l'ordre des rubriques, ou le fait qu'une fiche ait une page détaillée. Les données de chaque jeu sont décrites dans un fichier JSON, chargé en « upsert » (création ou mise à jour selon le slug) : relancer le chargement ne crée pas de doublon.

[IMAGE : code-seed-genshin.png — backend/src/main/resources/db/seed/genshin-impact.json, lignes 1 à 11 (fichier complet)]

*Fichier de données de Genshin Impact – VS Code*

Ce fichier suffit à ajouter Genshin Impact sur l'accueil, sans une ligne de code. Ligne 2, le slug donne l'adresse du jeu. Lignes 5 et 6, le logo et la bannière sont de simples chemins : les images ne sont jamais stockées en base. Ligne 9, `comingSoon` affiche le jeu en « Coming soon », sans lien. Ligne 10, la liste des catégories est encore vide.

## Modèle de données

**Pourquoi deux bases**

PostgreSQL garde les données structurées et liées entre elles : jeux, catégories, fiches, comptes, favoris, tier lists, journal. Ses contraintes (clés étrangères, `UNIQUE`, `CHECK`) protègent ces données, même en cas d'erreur dans le code. MongoDB garde le détail de chaque fiche, dont la forme change d'une catégorie à l'autre : une arme a des raffinements, un personnage a des compétences. Un schéma fixe obligerait à créer une table par type de fiche et par jeu.

**Le modèle conceptuel (MCD)**

J'ai construit le MCD avec la méthode Merise. Il contient 8 entités et 8 associations, dont deux portent des données : METTRE EN FAVORI (la date) et PLACER (le niveau et la position d'une fiche dans une tier list). Mon formateur m'a aidé à le valider avant d'écrire les migrations.

![](../images/MCD.png){width=16cm}

*Modèle conceptuel de données – Looping*

Les principales règles de gestion sont garanties par une contrainte de la base, au nom explicite :

| N° | Règle de gestion | Contrainte |
|---|---|---|
| RG2 | Le slug d'une catégorie est unique dans son jeu. | `uq_categories_game_slug` |
| RG3 | Le slug d'une fiche est unique dans sa catégorie : une arme et un personnage peuvent avoir le même. | `uq_entries_category_slug` |
| RG4 | L'email, le pseudo et l'identifiant Discord d'un compte sont uniques. | `uq_users_email`, `uq_users_username_lower`, `uq_users_discord_id` |
| RG5 | Un compte a au moins un moyen de connexion : un mot de passe ou un identifiant Discord. | `chk_users_login_method` |
| RG7 | Une fiche n'apparaît qu'une fois dans une tier list. | `uq_tier_list_items_list_entry` |
| RG11 | Un utilisateur ne met une fiche en favori qu'une fois. | `pk_favorites` |
| RG12 | Un événement du journal reste après la suppression de la fiche ou du compte. | pas de clé étrangère vers `entries` ; `ON DELETE SET NULL` vers `users` |

La règle RG12 est un choix volontaire : un événement `DELETE` doit survivre à la fiche supprimée. Le journal recopie donc le pseudo et les trois slugs au moment de l'action. C'est une historisation, pas une redondance par erreur.

**Du MCD au modèle logique (MLD) et physique (MPD)**

Pour passer au modèle logique, j'ai appliqué les règles de Merise : chaque entité devient une table, et son identifiant la clé primaire ; une association (0,n)–(1,1) devient une clé étrangère `NOT NULL` du côté (1,1), comme `entries.category_id` ; une association (0,n)–(0,n) devient une table, comme `favorites (#user_id, #entry_id, created_at)`, dont la clé primaire est formée des deux clés étrangères. Deux colonnes techniques n'apparaissent qu'à partir du MLD : `entries.version` (verrou optimiste) et `users.token_version` (révocation des jetons). Le MLD et le MPD sont en annexes 1 et 2, en grand format.

**Le document MongoDB `entry_details`**

Un document de la collection `entry_details` correspond à une fiche. Le lien avec PostgreSQL ne se fait pas par un identifiant, mais par trois valeurs : `game` (le slug du jeu), `category` (le slug de la catégorie) et `slug` (le slug de la fiche). Les trois sont nécessaires, car un slug n'est unique que dans sa catégorie. Un index unique sur ces trois champs garantit un seul document par fiche. Tout le contenu libre est rangé dans `data`.

[IMAGE : compass-bloodbath.png — MongoDB Compass, collection entry_details, le document de l'arme bloodbath déplié : game, category, slug, et data avec ses statistiques et ses effets]

*Document de l'arme Bloodbath dans la collection entry_details – MongoDB Compass*

## Diagrammes de séquence

J'ai choisi les deux cas les plus significatifs : la connexion, pour la sécurité, et la création d'une fiche, qui traverse toutes les couches et les deux bases.

**La connexion**

[IMAGE : sequence-connexion.png — export du diagramme de séquence de la connexion (docs/dossier/diagrammes/sequence-connexion.uxf) : navigateur, Spring Security, AuthController, AuthService, LoginAttemptService, base, JwtService]

*Séquence de la connexion par email et mot de passe – UMLet*

1. Le front récupère un token CSRF (`GET /api/auth/csrf`) et le renvoie dans l'en-tête `X-XSRF-TOKEN`. Sans lui, Spring Security répond 403.
2. `AuthService` vérifie la limite des tentatives (5 échecs par email, 20 par adresse IP), puis le mot de passe avec BCrypt. Si l'email est inconnu, BCrypt est quand même calculé : la réponse prend le même temps, et on ne peut pas savoir si un email a un compte.
3. Si tout est bon, `JwtService` crée un JWT signé, qui ne contient que l'id, le rôle et la version du jeton. Il est posé dans un cookie `HttpOnly`, illisible par le JavaScript de la page.
4. Aux requêtes suivantes, le navigateur envoie le cookie tout seul, et le back relit le compte en base pour vérifier que le jeton n'a pas été révoqué.

**La création d'une fiche par l'administrateur**

[IMAGE : sequence-creation-fiche.png — export du diagramme de séquence de la création d'une fiche (docs/dossier/diagrammes/sequence-creation-fiche.uxf) : formulaire, Spring Security, AdminEntryController, AdminEntryService, PostgreSQL, journal, MongoDB, avec le cas d'échec]

*Séquence de la création d'une fiche par l'administrateur – UMLet*

1. Le formulaire vérifie les champs et le JSON dans le navigateur. En cas d'erreur, rien n'est envoyé.
2. Spring Security vérifie le token CSRF, le JWT et le rôle ADMIN.
3. Le contrôleur valide l'adresse et le corps (Bean Validation) : une erreur donne une réponse 400 avec un message par champ.
4. Le service écrit la fiche dans PostgreSQL, puis l'événement du journal dans la même transaction, puis le document dans MongoDB.
5. Si MongoDB échoue, la transaction PostgreSQL est annulée. Si c'est PostgreSQL qui échoue après MongoDB, le document est supprimé : c'est une compensation.
6. Le back répond 201, et le formulaire affiche « Entry created. ».
