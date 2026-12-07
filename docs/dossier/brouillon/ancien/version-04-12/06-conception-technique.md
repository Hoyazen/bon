# Conception technique

## Choix des technologies

| Choix | Pourquoi |
|---|---|
| **Java 21** | version LTS (support long), imposée par la stack du projet |
| **Spring Boot 4.2** au lieu de 3.5 | la branche 3.5 ne reçoit plus de correctifs de sécurité gratuits depuis mi-2026. Le projet n'en était qu'au squelette : la migration ne coûtait presque rien à ce moment-là |
| **PostgreSQL 17** | base relationnelle pour les données liées entre elles (jeux, fiches, comptes, favoris), avec des contraintes vérifiées par la base |
| **MongoDB 8** | base de documents pour le détail des fiches, dont la forme change d'une rubrique à l'autre |
| **Flyway** et `ddl-auto=validate` | la base est créée par des scripts SQL versionnés, avec un historique clair. Hibernate vérifie seulement que les entités correspondent aux tables |
| **Contenu libre MongoDB dans un champ `data`** (`Map<String, Object>`) | Spring Data doit connaître les champs de la racine d'un document, mais accepte n'importe quelle forme dans une Map |
| **JWT dans un cookie `HttpOnly`**, pas dans le `localStorage` | le JavaScript de la page ne peut pas lire le cookie : même une faille XSS ne pourrait pas voler le token |
| **Protection CSRF** (cookie `XSRF-TOKEN` + en-tête `X-XSRF-TOKEN`) | le cookie de connexion part tout seul avec chaque requête, même si elle vient d'un autre site : il faut une preuve que la requête vient bien de notre page |
| **`token_version`** vérifiée à chaque requête | permet de révoquer tous les tokens d'un compte (changement de mot de passe, rôle retiré) |
| **Aucune librairie JWT tierce** | le support JWT de Spring Security (Nimbus) suffit |
| **React + Vite**, **React Router** | imposés par la stack ; Vite démarre vite et fournit un proxy vers le back en développement |
| **`React.lazy`** | chaque page est un fichier JavaScript séparé, téléchargé seulement quand on l'ouvre |
| **CSS simple**, sans framework | moins de dépendances ; les couleurs et tailles de la maquette sont dans des variables CSS (`tokens.css`) |
| **Docker** et **Caddy** | les mêmes conteneurs en développement et en production ; Caddy sert le front, gère le HTTPS et transmet `/api` au back |

Les décisions de chaque étape sont détaillées dans les tableaux « Décisions » des plans d'étape (`docs/plan-etape-3.md` à `docs/plan-etape-5.md`).

## Architecture logicielle

**Le back : une architecture en couches**

Le back est une API REST écrite avec Spring Boot. Une requête traverse toujours les mêmes couches, dans le même ordre :

| Couche | Rôle | Exemple |
|---|---|---|
| **controller** | reçoit la requête HTTP, valide l'adresse et le corps, renvoie une réponse | `AdminEntryController` |
| **service** | applique les règles métier, gère les transactions | `AdminEntryService` |
| **repository** | accède aux données, sans écrire de SQL à la main | `EntryRepository` (JPA), `EntryDetailRepository` (MongoDB) |
| **model** | entités JPA et documents MongoDB | `Entry`, `EntryDetail` |
| **dto** | objets envoyés et reçus par l'API | `EntryCreateRequest`, `AdminEntryDto` |
| **config** | sécurité, CORS, horloge | `SecurityConfig` |

Un contrôleur n'appelle jamais un repository directement. L'API ne renvoie jamais une entité, seulement des **DTO** : je choisis exactement les champs qui sortent. Par exemple, le hash du mot de passe ne peut pas partir par erreur dans une réponse.

**Les deux bases : « PostgreSQL décide, MongoDB suit »**

PostgreSQL et MongoDB n'ont pas de transaction commune. J'ai donc fixé une règle : **PostgreSQL est la référence**. Une fiche existe si sa ligne `entries` existe. Le document MongoDB est écrit après la ligne PostgreSQL, et défait si PostgreSQL annule. Dans le pire des cas, il reste un document MongoDB sans fiche (un « orphelin »), invisible sur le site et signalé par le contrôle de cohérence. Le code est présenté en sous-partie 7.3.

**Le front : React et des pages génériques**

Le front est une application React d'une seule page : le navigateur charge le site une fois, puis React Router affiche la bonne page selon l'adresse, et les données arrivent de l'API en JSON. Une seule page de liste sert aux 5 rubriques, et une seule page de fiche affiche n'importe quelle fiche (sous-partie 7.1).

**Une règle structurante : « des données, pas du code ».** Tout ce qui change d'un jeu à l'autre vient de la base. Le front ne contient aucun nom de catégorie (sous-partie 7.6).

## Structure du projet

Le projet est un seul dépôt Git, qui contient le back, le front, la configuration Docker et la documentation.

```
gamebase/
├── backend/                     API Spring Boot (Maven)
│   ├── src/main/java/me/gamebase/
│   │   ├── controller/          routes HTTP (9 contrôleurs), gestion des erreurs
│   │   ├── service/             règles métier (AdminEntryService, AuthService…)
│   │   ├── repository/          11 repositories JPA et MongoDB
│   │   ├── model/               entités JPA et document MongoDB
│   │   ├── dto/                 objets de l'API et règles de validation
│   │   ├── seed/                chargement des données des jeux (DevDataSeeder)
│   │   └── config/              Spring Security, JWT, horloge
│   ├── src/main/resources/db/migration/   scripts Flyway V1 à V11
│   ├── src/main/resources/db/seed/        un fichier JSON par jeu
│   └── scripts/                 promote-admin.sql, demote-admin.sql
├── frontend/                    site React (Vite)
│   ├── src/pages/               une page par route
│   ├── src/components/          composants réutilisés et leur CSS
│   ├── src/api/                 fonctions qui appellent le back (client.js)
│   ├── src/styles/              tokens.css, global.css, polices
│   ├── public/images/<jeu>/<rubrique>/<slug>.webp
│   ├── Dockerfile, Caddyfile    image de production
├── deploy/                      deploy.sh, backup.sh, restore.sh, comptes des bases
├── .github/                     workflow de CI, Dependabot
├── docker-compose.yml           bases de développement et de test
├── docker-compose.prod.yml      pile de production (4 conteneurs)
├── .env.example, .env.prod.example   modèles de configuration, sans secret
└── docs/                        journal, plans d'étape, sécurité, tests, déploiement
```

Les tests sont rangés à côté du code qu'ils vérifient : `backend/src/test/java/…` pour le back, et un fichier `*.test.jsx` à côté des pages et des composants testés pour le front (34 fichiers de test).

## Modélisation des données (MCD, MLD, MPD)

**Pourquoi deux bases**

- **PostgreSQL** garde les données structurées et liées entre elles : jeux, catégories, fiches, comptes, favoris, tier lists, journal. Les contraintes de la base (clés étrangères, `UNIQUE`, `CHECK`) protègent ces données, même en cas d'erreur dans le code.
- **MongoDB** garde le **détail** de chaque fiche, dont la forme change d'une catégorie à l'autre : une arme a des raffinements, un personnage a des compétences et des onglets. Un schéma fixe obligerait à créer une table par type de fiche et par jeu.

**Modèle conceptuel de données (MCD)**

Le MCD est fait avec la méthode Merise, dans Looping. Il contient **8 entités** et **8 associations**, dont deux associations porteuses de données : METTRE EN FAVORI (avec la date) et PLACER (le niveau et la position d'une fiche dans une tier list).

![Modèle conceptuel de données (Looping)](../images/MCD.png){width=13cm}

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

**Modèle logique (MLD)**

Pour passer du MCD au modèle logique, j'ai appliqué les règles de Merise :
- chaque entité devient une table, et son identifiant devient la clé primaire ;
- une association (0,n)–(1,1) devient une **clé étrangère** `NOT NULL` dans la table du côté (1,1). Par exemple, `entries.category_id` ;
- une association (0,n)–(0,n) devient une **table**. Par exemple, `favorites (#user_id, #entry_id, created_at)`, avec la clé primaire formée des deux clés étrangères.

![Modèle logique de données (Looping)](../images/MLD.png){width=13cm}

Deux colonnes techniques n'apparaissent que dans le MLD et le modèle physique : `entries.version` (verrou optimiste) et `users.token_version` (révocation des tokens). Ce ne sont pas des informations métier.

**Modèle physique (MPD)**

Le modèle physique est la base réelle, créée par les migrations Flyway. La capture suivante vient de DBeaver. Le diagramme de classes des entités Java est en annexe 13.2.

![Modèle physique de données (DBeaver)](../images/MPD.png){width=13cm}

**Le lien avec MongoDB**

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

Les trois champs sont nécessaires, car un slug n'est unique que dans sa catégorie. Un **index unique** sur (`game`, `category`, `slug`) garantit un seul document par fiche. Aucune des deux bases ne vérifie ce lien : c'est le code qui le garantit (sous-partie 7.3), et le contrôle de cohérence de l'espace admin signale les écarts (sous-partie 9.5).

## Création de la base de données

La base n'est jamais créée par Hibernate (`spring.jpa.hibernate.ddl-auto=validate`). C'est **Flyway** qui exécute des scripts SQL versionnés, au démarrage du back. Une migration déjà commitée n'est jamais modifiée : chaque changement est une nouvelle migration. Le projet en compte 11, de `V1__create_tables.sql` (les 7 tables de départ) à `V11__add_entry_audit.sql` (le journal de l'espace admin). Par exemple, V6 et V7 ajoutent les réglages d'affichage des catégories, et V10 la colonne `token_version`.

**Création : la table `entries` (extrait de V1)**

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

Chaque contrainte a un **nom explicite** (`pk_`, `fk_`, `uq_`, `chk_`, `idx_`). Quand une règle est violée, PostgreSQL affiche ce nom dans l'erreur, ce qui dit tout de suite quelle règle a été enfreinte. `ON DELETE RESTRICT` empêche une erreur d'effacer toute une catégorie en cascade. PostgreSQL ne crée pas d'index sur les clés étrangères : j'en ai ajouté un quand la colonne n'était pas déjà en tête d'une clé primaire ou d'un `UNIQUE`.

**Modification : le journal d'audit (extrait de V11)**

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

`updated_at` n'a volontairement **pas** de `DEFAULT now()` : sinon toutes les fiches existantes afficheraient « Last updated » à la date de la migration, ce qui serait faux. `version` a un `DEFAULT 0`, pour que les lignes existantes restent valides. `ON DELETE SET NULL` garde l'événement quand le compte de l'admin est supprimé. Les scripts complets sont en annexe 13.3.

## Architecture de l'API

Toutes les routes commencent par `/api`. Les adresses suivent la structure du contenu : `/api/games/{game}/{category}/{slug}`. La catégorie est obligatoire, car un slug n'est unique que dans sa catégorie.

| Méthode et route | Rôle | Accès |
|---|---|---|
| `GET /api/games`, `GET /api/games/{game}` | liste des jeux ; un jeu avec ses catégories | public |
| `GET /api/games/{game}/{category}` | liste des fiches d'une catégorie, avec leurs attributs pour les filtres | public |
| `GET /api/games/{game}/{category}/{slug}` | fiche complète (PostgreSQL + détail MongoDB) | public |
| `GET /api/games/{game}/tier-list` | tier list du jeu | public |
| `GET /api/auth/csrf`, `POST /api/auth/register`, `/login`, `/logout` | token CSRF, inscription, connexion, déconnexion | public |
| `GET /api/me`, `PUT /api/me/password`, `DELETE /api/me` | compte connecté, mot de passe, suppression | connecté |
| `GET`, `PUT`, `DELETE /api/me/favorites/{game}/{category}/{slug}` ; `GET /api/me/favorites` | favoris | connecté |
| `GET`, `POST`, `PUT`, `DELETE /api/admin/games/{game}/{category}[/{slug}]` | lire, créer, modifier, supprimer une fiche | ADMIN |
| `GET /api/admin/audit`, `GET /api/admin/consistency` | journal, contrôle de cohérence | ADMIN |

Les verbes HTTP ont leur sens habituel : `GET` lit sans rien modifier, `POST` crée, `PUT` remplace (ajouter un favori deux fois n'en crée pas deux), `DELETE` supprime.

Les erreurs sont toutes transformées au même endroit (`GlobalExceptionHandler`) en réponses au format standard **ProblemDetail** (RFC 9457) : 404 si une ressource n'existe pas, 400 avec un message par champ si les données sont invalides, 401 sans connexion, 403 sans le rôle ou sans le token CSRF, 409 en cas de conflit, 429 après trop de tentatives de connexion, 500 avec un message général pour une erreur imprévue (le détail technique reste dans les logs).

## Environnement de développement

| Outil | Usage |
|---|---|
| **Docker Desktop** et `docker-compose.yml` | PostgreSQL 17 et MongoDB 8 pour le développement ; deux autres conteneurs pour les tests (`docker compose --profile test up -d`), avec des données en mémoire |
| **Fichier `.env`** | identifiants des bases et clé du JWT. Il n'est jamais commité : seul `.env.example`, sans vrai secret, est dans Git |
| **Maven Wrapper** (`./mvnw`) | télécharge automatiquement la bonne version de Maven : le projet se construit de la même façon partout |
| **Profils Spring** | `dev` (jeu d'essai chargé au démarrage), `test` (bases de test, imposé par Maven), `seed` (données de départ en production), `prod` (réglages derrière le proxy) |
| **Vite** | serveur de développement du front, avec un proxy : `/api` est transmis au back, le navigateur ne voit qu'une seule origine |
| **ESLint** | qualité du code front (`npm run lint`) |
| **Git** et **GitHub** | versionnement, intégration continue, Dependabot |
| **DBeaver**, **MongoDB Compass** | lire et tester les deux bases |
| **Looping**, **UMLet** | MCD, MLD, diagrammes UML |
| **Terminal Git Bash** | toutes les commandes du projet |

[À COMPLÉTER : l'éditeur de code utilisé (IntelliJ IDEA, VS Code…) et sa configuration.]

![Environnement de travail : conteneurs dans Docker Desktop et bases ouvertes dans DBeaver](../images/environnement.png){width=13cm}

Pour lancer le projet en développement (Git Bash, depuis la racine) :

```bash
cp .env.example .env          # puis remplacer chaque "change-me"
docker compose up -d          # bases de développement
cd backend && ./mvnw spring-boot:run -Dspring-boot.run.profiles=dev
cd frontend && npm install && npm run dev   # dans un autre terminal
```
