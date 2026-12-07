# Spécifications fonctionnelles

## Contraintes et livrables

### Contraintes
| Type | Contrainte |
|---|---|
| Technique | back en Java 21 et Spring Boot ; PostgreSQL pour les données structurées, MongoDB pour les fiches détaillées ; front en React avec Vite ; conteneurs Docker |
| Design | suivre la maquette validée : police Inter Tight, fond `#0C0D10`, une seule couleur d'accent `#FF6B2C`, barre latérale à gauche, menu burger sous 792 px |
| Sécurité | mots de passe hashés avec BCrypt, entrées validées par le serveur, aucun SQL construit par concaténation, routes admin réservées au rôle ADMIN, aucun secret dans Git |
| RGPD | données minimales, Privacy Policy, suppression du compte, durées de conservation limitées |
| Langue | interface en anglais pour la V1 ; textes du contenu prévus pour plusieurs langues |
| Délais | code gelé le 30/11/2026 ; dossier le 11/12/2026 ; examen le 14/12/2026 |

### Livrables
- L'application : le back (API REST), le front (site React) et la configuration Docker de développement et de production.
- Le dépôt Git, avec son historique, ses tags et l'intégration continue.
- La documentation : `README.md` (lancer le projet), `docs/deploiement.md` (procédure de mise en production), `docs/admin.md` (gestion des comptes administrateurs), `docs/plan-de-tests.md`, `docs/securite.md`.

## Diagramme de cas d'utilisation

Le diagramme montre trois acteurs. Chacun hérite des cas de l'acteur précédent : l'utilisateur connecté peut faire tout ce que fait le visiteur, et l'administrateur tout ce que fait l'utilisateur connecté. Un quatrième acteur, la tâche planifiée, purge chaque nuit le journal des événements de plus d'un an.

![Diagramme de cas d'utilisation de Gamebase (V1)](../images/cas-utilisation.png){width=16cm}

Quelques relations à expliquer :
- « Filtrer et rechercher dans une liste » **étend** « Consulter la liste d'une catégorie » : c'est un comportement facultatif.
- « Changer son mot de passe » et « Supprimer son compte » **incluent** « Confirmer avec son mot de passe » : être connecté ne suffit pas, le mot de passe actuel est toujours redemandé.
- « Créer », « Modifier » et « Supprimer une fiche » **incluent** « Enregistrer l'action dans le journal » : aucune modification ne peut se faire sans trace.
- La connexion avec Discord est prévue dans la base (colonne `users.discord_id`), mais elle n'est pas codée dans la V1.

## Maquettes et enchaînement des maquettes

### La maquette
La maquette contient un fichier par page : accueil, connexion, page du jeu, les 5 listes, la tier list et un modèle pour chaque type de fiche (personnage, arme, artefact, epiphany). Elle fixe la structure, les couleurs, les espacements, les tailles de police, les survols et les règles responsive.

[À COMPLÉTER : qui a réalisé la maquette, avec quel outil, et qui l'a validée, à quelle date. Exemple : « La maquette a été réalisée par [nom] avec [outil], puis validée par mon tuteur le JJ/MM/2026. Je ne l'ai pas modifiée ensuite : elle sert de référence. »]

![Maquette de la page d'accueil (ordinateur)](../images/maquette-accueil.png){width=15cm}

![Maquette de la liste des personnages](../images/maquette-liste.png){width=15cm}

![Maquette de la fiche d'un personnage](../images/maquette-fiche.png){width=15cm}

### Comment je suis passé de la maquette au code
- Chaque élément qui se répète dans la maquette (barre latérale, fil d'Ariane, cartes, slider, onglets, pied de page) est devenu **un seul composant React**, réutilisé partout.
- Les quatre fiches de la maquette sont des **modèles** : une seule page de fiche affiche n'importe quelle fiche à partir des données de l'API. De même, une seule page de liste sert aux 5 rubriques.
- Les pages sans maquette reprennent les composants existants : Guides (« Coming soon »), page 404, espace compte, pages légales et espace admin.

### Les écarts avec la maquette, et pourquoi
| Écart | Raison |
|---|---|
| Le contenu occupe toute la largeur à droite de la barre latérale, sans largeur maximale de 1240 px | sur un écran de 1920 px, la maquette laissait environ 220 px vides de chaque côté |
| Filtre d'élément sans « Ferrugo » | les boutons de filtre viennent des données, et aucun personnage n'a cet élément |
| Onglet « Review » de la fiche personnage en « Coming soon » | la maquette ne contenait que des textes de remplacement : je n'invente pas de contenu |
| Couleur des erreurs des formulaires en rouge doux (`#F07A7A`) | la maquette ne dessine pas les erreurs, et l'orange était déjà la couleur du focus |
| Bouton Discord désactivé | la connexion Discord n'est pas codée dans la V1 : pas de bouton qui ne fait rien |

Ces écarts sont notés dans `docs/journal.md` (bilan de l'étape 2). [À COMPLÉTER : préciser s'ils ont été validés, et par qui.]

### Enchaînement des pages
Le schéma suivant montre comment on passe d'une page à l'autre. Il a été établi à partir des routes du front (`App.jsx`) et des liens des pages.

![Enchaînement des pages de Gamebase](../images/enchainement.png){width=16cm}

| Page | Adresse | Accès |
|---|---|---|
| Accueil | `/` | public |
| Connexion / inscription | `/login` | public |
| Page d'un jeu | `/silver-palace` | public |
| Liste d'une catégorie | `/silver-palace/weapons` | public |
| Fiche | `/silver-palace/weapons/bloodbath` | public |
| Tier list, Guides | `/silver-palace/tier-list`, `/silver-palace/guides` | public |
| Pages légales | `/terms`, `/privacy`, `/legal` | public |
| Mon compte, mes favoris | `/account`, `/account/favorites` | connecté |
| Espace admin et formulaires | `/admin`, `/admin/silver-palace/weapons`, `…/new`, `…/bloodbath/edit` | rôle ADMIN |

Les trois parcours principaux :
- **Consultation** : Accueil → page du jeu → liste → fiche, et la tier list qui mène aussi aux fiches.
- **Compte** : l'étoile « favori » d'une fiche, sans être connecté, mène à la connexion, puis **ramène à la fiche**. Ensuite : Mon compte → Mes favoris → fiche.
- **Administration** : Mon compte → Espace admin → fiches d'une catégorie → nouvelle fiche ou modification → fiche publique.

Deux règles de navigation :
- un visiteur ou un utilisateur USER qui ouvre une page `/admin` voit la **page 404** : le site ne révèle pas que la page existe. La vraie protection est faite par le back (401 ou 403) ;
- après une création ou une suppression, l'adresse est **remplacée** : le bouton « Retour » du navigateur ne ramène pas sur un formulaire déjà envoyé.

## Diagrammes de séquence

J'ai choisi les deux cas les plus significatifs : la connexion, pour la sécurité, et la création d'une fiche, qui traverse toutes les couches et les deux bases.

### Connexion

![Diagramme de séquence : connexion par email et mot de passe](../images/sequence-connexion.png){width=16cm}

Les étapes importantes :
1. Le front récupère d'abord un **token CSRF** (`GET /api/auth/csrf`) s'il n'en a pas encore. Il le renvoie dans l'en-tête `X-XSRF-TOKEN`.
2. Spring Security vérifie ce token. Sans lui, la réponse est 403.
3. `AuthService` vérifie la **limite des tentatives** (5 échecs par email, 20 par adresse IP), puis le mot de passe avec **BCrypt**. Si l'email est inconnu, BCrypt est quand même calculé sur un hash factice : la réponse prend le même temps, et on ne peut pas savoir si un email a un compte.
4. Si tout est bon, `JwtService` crée un **JWT** signé, qui contient seulement l'id, le rôle et la version du token. Il est posé dans un cookie `HttpOnly` : le JavaScript de la page ne peut pas le lire.
5. Aux requêtes suivantes, le navigateur envoie le cookie tout seul. `TokenVersionConverter` relit le compte en base à chaque requête : un token d'un compte supprimé, ou d'avant un changement de mot de passe, est refusé.

### Création d'une fiche par l'administrateur

![Diagramme de séquence : création d'une fiche par l'administrateur](../images/sequence-creation-fiche.png){width=16cm}

Les étapes importantes :
1. Le formulaire vérifie les champs et le JSON **dans le navigateur**. En cas d'erreur, rien n'est envoyé.
2. Spring Security vérifie le token CSRF, le JWT et le **rôle ADMIN**.
3. Le contrôleur valide l'adresse et le corps (Bean Validation). Une erreur donne une réponse 400, avec un message par champ.
4. Le service écrit la fiche dans **PostgreSQL**, puis l'événement d'audit dans la **même transaction**, puis le document dans **MongoDB**.
5. Si MongoDB échoue, la transaction PostgreSQL est annulée : rien n'est créé. Si c'est le commit PostgreSQL qui échoue, le document MongoDB est supprimé (compensation).
6. Le back répond 201, et le formulaire ouvre la page de modification de la nouvelle fiche, avec le message « Entry created. ».

## Modèle de données

### Pourquoi deux bases
- **PostgreSQL** garde les données structurées et liées entre elles : jeux, catégories, fiches, comptes, favoris, tier lists, journal. Les contraintes de la base (clés étrangères, `UNIQUE`, `CHECK`) protègent ces données, même en cas d'erreur dans le code.
- **MongoDB** garde le **détail** de chaque fiche, dont la forme change d'une catégorie à l'autre : une arme a des raffinements, un personnage a des compétences et des onglets. Un schéma fixe obligerait à créer une table par type de fiche et par jeu.

### Modèle conceptuel de données (MCD)

Le MCD est fait avec la méthode Merise, dans Looping. Il contient **8 entités** et **8 associations**, dont deux associations porteuses de données : METTRE EN FAVORI (avec la date) et PLACER (le niveau et la position d'une fiche dans une tier list).

![Modèle conceptuel de données (Looping)](../images/MCD.png){width=16cm}

Les principales règles de gestion, garanties par une contrainte de la base :

| N° | Règle | Contrainte |
|---|---|---|
| RG2 | Le slug d'une catégorie est unique dans son jeu. | `uq_categories_game_slug` |
| RG3 | Le slug d'une fiche est unique dans sa catégorie : une arme et un personnage peuvent avoir le même. | `uq_entries_category_slug` |
| RG4 | L'email, le pseudo (sans tenir compte des majuscules) et l'identifiant Discord sont uniques. | `uq_users_email`, `uq_users_username_lower`, `uq_users_discord_id` |
| RG5 | Un compte a au moins un moyen de connexion : un mot de passe ou un identifiant Discord. | `chk_users_login_method` |
| RG7 | Une fiche n'apparaît qu'une fois dans une tier list. | `uq_tier_list_items_list_entry` |
| RG11 | Un utilisateur ne met une fiche en favori qu'une fois. | `pk_favorites` |
| RG12 | Un événement d'audit reste au journal après la suppression de la fiche ou du compte. | pas de clé étrangère vers `entries` ; `ON DELETE SET NULL` vers `users` |

La liste complète (RG1 à RG12) est dans `docs/dossier/mcd.md`.

**Un choix à expliquer : le journal n'a pas de lien vers la fiche.** Un événement `DELETE` doit survivre à la fiche supprimée. Une association avec FICHE imposerait que la fiche existe encore. Le journal recopie donc le pseudo et les trois slugs au moment de l'action : c'est une historisation volontaire, pas une redondance par erreur.

### Modèle logique (MLD)

Pour passer du MCD au modèle logique, j'ai appliqué les règles de Merise :
- chaque entité devient une table, et son identifiant devient la clé primaire ;
- une association (0,n)–(1,1) devient une **clé étrangère** `NOT NULL` dans la table du côté (1,1). Par exemple, `entries.category_id` ;
- une association (0,n)–(0,n) devient une **table**. Par exemple, `favorites (#user_id, #entry_id, created_at)`, avec la clé primaire formée des deux clés étrangères.

![Modèle logique de données (Looping)](../images/MLD.png){width=16cm}

Deux colonnes techniques n'apparaissent que dans le MLD et le modèle physique : `entries.version` (verrou optimiste) et `users.token_version` (révocation des tokens). Ce ne sont pas des informations métier.

### Modèle physique (MPD) et diagramme de classes

Le modèle physique est la base réelle, créée par les migrations Flyway. La capture suivante vient de DBeaver.

![Modèle physique de données (DBeaver)](../images/MPD.png){width=16cm}

Le diagramme de classes montre les mêmes tables du point de vue des entités Java, avec la collection MongoDB `entry_details` reliée à `entries` par un lien applicatif.

![Diagramme de classes des entités](../images/UML.png){width=16cm}

### Le lien avec MongoDB

Un document de la collection `entry_details` correspond à une fiche. Le lien ne se fait pas par un `id`, mais par trois valeurs :

| MongoDB | PostgreSQL |
|---|---|
| `game` | `games.slug` |
| `category` | `categories.slug` |
| `slug` | `entries.slug` |

```json
{ "game": "silver-palace", "category": "weapons", "slug": "bloodbath",
  "data": { "stats": { "atk": 48 }, "effect": ["R1 …", "R5 …"] } }
```

Les trois champs sont nécessaires, car un slug n'est unique que dans sa catégorie. Un **index unique** sur (`game`, `category`, `slug`) garantit un seul document par fiche. Aucune des deux bases ne vérifie ce lien : c'est le code qui le garantit (partie 7), et le contrôle de cohérence de l'espace admin signale les écarts (partie 10).

## Scripts de création et de modification de la base

La base n'est jamais créée par Hibernate (`spring.jpa.hibernate.ddl-auto=validate`). C'est **Flyway** qui exécute des scripts SQL versionnés, de `V1__create_tables.sql` à `V11__add_entry_audit.sql`. Une migration déjà commitée n'est jamais modifiée : chaque changement est une nouvelle migration.

### Création : la table `entries` (extrait de V1)

`backend/src/main/resources/db/migration/V1__create_tables.sql`, lignes 33 à 47

```sql
-- Fiches (une arme, un personnage, ...)
CREATE TABLE entries (
    id          BIGINT GENERATED BY DEFAULT AS IDENTITY,
    category_id BIGINT       NOT NULL,
    slug        VARCHAR(100) NOT NULL,
    name        VARCHAR(150) NOT NULL,
    rarity      SMALLINT,                  -- nombre d'étoiles (3, 4, 5), vide pour les catalysts
    image       VARCHAR(255),              -- facultatif : le front affiche une image par défaut
    CONSTRAINT pk_entries PRIMARY KEY (id),
    -- RESTRICT : impossible de supprimer une catégorie qui contient encore des fiches
    CONSTRAINT fk_entries_category FOREIGN KEY (category_id) REFERENCES categories (id) ON DELETE RESTRICT,
    -- slug unique dans sa catégorie, pas dans tout le jeu (sert aussi aux recherches par category_id)
    CONSTRAINT uq_entries_category_slug UNIQUE (category_id, slug),
    CONSTRAINT chk_entries_rarity CHECK (rarity > 0)
);
```

Chaque contrainte a un **nom explicite** (`pk_`, `fk_`, `uq_`, `chk_`). Quand une règle est violée, PostgreSQL affiche ce nom dans l'erreur, ce qui dit tout de suite quelle règle a été enfreinte. `ON DELETE RESTRICT` empêche une erreur d'effacer toute une catégorie en cascade.

### Modification : le journal d'audit (extrait de V11)

`backend/src/main/resources/db/migration/V11__add_entry_audit.sql`, lignes 9 à 14 et 16 à 35 (extrait)

```sql
ALTER TABLE entries ADD COLUMN updated_at TIMESTAMPTZ;
ALTER TABLE entries ADD COLUMN version INTEGER NOT NULL DEFAULT 0;
ALTER TABLE entries ADD CONSTRAINT chk_entries_version CHECK (version >= 0);

CREATE TABLE audit_events (
    id             BIGINT GENERATED BY DEFAULT AS IDENTITY,
    user_id        BIGINT,
    username       VARCHAR(30)  NOT NULL,
    action         VARCHAR(10)  NOT NULL,
    game_slug      VARCHAR(100) NOT NULL,
    category_slug  VARCHAR(100) NOT NULL,
    entry_slug     VARCHAR(100) NOT NULL,
    entry_id       BIGINT,
    changed_fields VARCHAR(500),
    created_at     TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_audit_events PRIMARY KEY (id),
    CONSTRAINT fk_audit_events_user FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE SET NULL,
    CONSTRAINT chk_audit_events_action CHECK (action IN ('CREATE', 'UPDATE', 'DELETE'))
);
```

`updated_at` n'a volontairement **pas** de `DEFAULT now()` : sinon toutes les fiches existantes afficheraient « Last updated » à la date de la migration, ce qui serait faux. `version` a un `DEFAULT 0`, pour que les lignes existantes restent valides. `ON DELETE SET NULL` garde l'événement quand le compte de l'admin est supprimé. Les scripts complets sont en annexe D.
