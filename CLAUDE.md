# Gamebase — instructions pour Claude Code

## Contexte
Gamebase (gamebase.me) est un site d'infos multi-jeux, sur le modèle de Prydwen : personnages, armes, builds, tier lists, guides.
Le premier jeu est **Silver Palace**. Le site est en anglais pour la V1, le français viendra plus tard.

C'est mon **projet de stage pour le titre professionnel CDA** (Concepteur développeur d'applications, niveau 6).
Je dois pouvoir expliquer chaque ligne de code devant un jury.

## Mon niveau : débutant
- Fais simple. Pas d'abstraction inutile ni de pattern avancé si une solution simple suffit.
- Avance par **petites étapes**. Avant de coder, explique en quelques phrases ce que tu vas faire et pourquoi.
- **Commente le code en français**, surtout le « pourquoi ».
- N'ajoute **aucune librairie ou dépendance sans me demander**, et dis à quoi elle sert.
- À la fin de chaque étape, dis-moi comment tester moi-même, avec les commandes exactes.
- Mon terminal est **Git Bash** : donne toujours les commandes pour Git Bash (`./mvnw`, `curl`…), jamais pour PowerShell.
- Si je demande quelque chose de risqué ou de compliqué, dis-le et propose plus simple.

## Stack (ne pas changer sans me demander)
| Partie | Outils |
|---|---|
| Back | Java 21, Spring Boot 4, Maven, Spring Web, Spring Data JPA, Spring Data MongoDB, Spring Security, Bean Validation |
| Base relationnelle | PostgreSQL, tables créées par **Flyway** (`backend/src/main/resources/db/migration/V1__create_tables.sql`, …) |
| Base NoSQL | MongoDB, pour les fiches détaillées propres à chaque jeu |
| Front | React + Vite (JavaScript), React Router, CSS simple |
| Conteneurs | Docker + `docker-compose.yml` (PostgreSQL + MongoDB d'abord, back et front à la fin) |
| Tests | JUnit 5 + Mockito (back), Vitest + React Testing Library (front) |
| CI / qualité | GitHub Actions (build + tests à chaque push), SonarCloud |

## Structure du projet
```
gamebase/
├── CLAUDE.md
├── maquette/             # maquette Claude Design validée (référence visuelle, ne pas modifier)
├── docker-compose.yml
├── .env.example          # variables d'exemple, le vrai .env n'est jamais commité
├── backend/              # Spring Boot
│   └── src/main/java/me/gamebase/
│       ├── controller/   # reçoit les requêtes HTTP, valide les entrées
│       ├── service/      # règles métier
│       ├── repository/   # accès aux données (JPA et Mongo)
│       ├── model/        # entités JPA et documents Mongo
│       ├── dto/          # objets envoyés et reçus par l'API
│       ├── seed/         # jeu d'essai, chargé seulement en profil dev
│       └── config/       # sécurité, CORS…
├── frontend/             # React + Vite
│   ├── public/images/<game>/<type>/<slug>.webp
│   └── src/
│       ├── pages/        # une page par route
│       ├── components/   # éléments réutilisables (sidebar, cartes, slider…)
│       └── api/          # fonctions qui appellent le back
└── docs/                 # notes pour mon dossier de projet
```

Respecte toujours les couches : **controller → service → repository**. Un controller n'appelle jamais un repository directement.

## Modèle de données

### PostgreSQL (relationnel)
- `games` (id PK, slug unique, name, description nullable, logo, banner)
- `categories` (id PK, game_id FK → games, slug unique par jeu, name, description nullable, image nullable, position INTEGER NOT NULL DEFAULT 0 sans UNIQUE, intro nullable, item_name nullable), par exemple characters, weapons, artefacts, epiphanies, catalysts. Les catégories sont toujours triées par position, puis par id. `intro` est la phrase de la page de liste, `item_name` le nom d'une fiche au singulier (« weapon »).
- `entries` (id PK, category_id FK → categories, slug unique par catégorie, name, short_name nullable, rarity nullable, image nullable, release_date DATE nullable). `short_name` est affiché sur les cartes s'il existe (« Bloodbath » pour « The Bloodbath Mystery »). Les listes sont triées par rareté décroissante puis par nom, les fiches sans rareté à la fin.
- `users` (id PK, email unique, password_hash nullable, username unique, role USER|ADMIN, discord_id unique nullable, created_at), avec au moins un des deux : password_hash ou discord_id
- `favorites` (user_id FK → users, entry_id FK → entries, created_at), clé primaire composée (user_id, entry_id)
- `tier_lists` (id PK, game_id FK → games, title, updated_at)
- `tier_list_items` (id PK, tier_list_id FK → tier_lists, entry_id FK → entries, tier SSS|S|A|B|C|D, position)

Nommage : tables et colonnes en `snake_case` anglais, au pluriel pour les tables.

Toutes les contraintes et tous les index ont un nom explicite, déclaré avec `CONSTRAINT <nom>` :
| Préfixe | Type | Forme | Exemple |
|---|---|---|---|
| `pk_` | clé primaire | `pk_<table>` | `pk_users` |
| `fk_` | clé étrangère | `fk_<table>_<table cible au singulier>` | `fk_entries_category` |
| `uq_` | unicité | `uq_<table>_<colonnes>` | `uq_categories_game_slug` |
| `chk_` | règle CHECK | `chk_<table>_<règle>` | `chk_users_login_method` |
| `idx_` | index simple | `idx_<table>_<colonnes>` | `idx_favorites_entry` |

PostgreSQL ne crée pas d'index sur les clés étrangères : en ajouter un quand la colonne n'est pas déjà en tête d'une clé primaire ou d'un UNIQUE.

### MongoDB (NoSQL)
La collection `entry_details` contient un document par fiche, avec une forme libre selon le jeu et le type :
```json
{ "game": "silver-palace", "category": "weapons", "slug": "bloodbath",
  "data": { "stats": { "atk": 48 }, "effect": ["R1 …", "R5 …"] } }
```
Le contenu libre est toujours rangé dans `data` (une `Map<String, Object>` côté Java) : Spring Data doit connaître les champs de la racine à l'avance, mais accepte n'importe quelle forme à l'intérieur d'une Map.
Le lien avec PostgreSQL se fait par `game` = `games.slug`, `category` = `categories.slug` et `slug` = `entries.slug`.
Un slug n'est unique que dans sa catégorie : il faut toujours les trois champs pour retrouver une fiche. Index unique sur (`game`, `category`, `slug`).
Les textes affichés sont prévus pour plusieurs langues : `"name": { "en": "…" }`.

### Images
Les images ne sont jamais stockées en base. La base contient seulement le chemin, par exemple `/images/silver-palace/weapons/bloodbath.webp`.
Format webp, noms en minuscules, sans espaces, égaux au slug.
Personnages : `entries.image` contient l'**icône** (`<slug>.webp`). Les variantes **card** et **full** sont dans le document MongoDB, `data.images.card` et `data.images.full`, avec les fichiers `<slug>_card.webp` et `<slug>_full.webp`. Le tiret bas sépare le slug de la variante, il ne peut jamais apparaître dans un slug.
Versions réduites : `<fichier>.<largeur>w.webp` à côté de l'original (`bloodline-feud.320w.webp`, `cinderella_full.1024w.webp`), créées par `npm run images` (`frontend/scripts/resize-images.mjs`, avec sharp) et commitées comme les originales. La base garde le chemin de l'original, le front calcule le chemin réduit avec `resizedImage()` (`src/imageFiles.js`). `images.test.js` vérifie qu'aucune version ne manque.
**Après avoir ajouté ou modifié une image, lancer `npm run images`** (dans `frontend/`). Les fonds (`background/`) sont en webp de 1920 px de large.

## API
- Préfixe `/api`. Exemples : `GET /api/games`, `GET /api/games/{game}` (le jeu avec son logo, sa bannière et ses catégories, pour la page du jeu), `GET /api/games/{game}/{category}` (liste, par exemple `/api/games/silver-palace/weapons`), `GET /api/games/{game}/{category}/{slug}` (la catégorie est obligatoire, car un slug n'est unique que dans sa catégorie).
- Le back renvoie des DTO, jamais directement les entités.
- Les erreurs sont gérées proprement : 404 si introuvable, 400 si les données sont invalides, avec un message clair.

## Maquette = référence obligatoire pour le front
- La maquette validée se trouve dans **`maquette/`** : un fichier `.dc.html` par page. Lis d'abord `maquette/README.md`.
- **Avant de coder une page ou un composant React, ouvre le fichier de maquette correspondant.** Reprends sa structure, ses couleurs, ses espacements, ses tailles de police, ses hovers et ses règles responsive le plus fidèlement possible.
- N'invente pas de design. Si quelque chose manque dans la maquette ou n'est pas clair, demande-moi.
- Les éléments qui se répètent dans la maquette (sidebar, top bar, burger, cartes, slider, onglets, footer) deviennent **un seul composant React réutilisé**, et leur CSS commun va dans un fichier partagé.
- Les données d'exemple de la maquette (noms, stats) peuvent servir de jeu d'essai pour le seed.

## Front
- Routes : `/`, `/login`, `/silver-palace`, `/silver-palace/characters`, `/silver-palace/characters/:slug`, `/silver-palace/tier-list`, `/silver-palace/guides` (et de la même façon pour weapons, artefacts, epiphanies, catalysts).
- Résumé du design (le détail est dans la maquette) : police Inter Tight, fond #0C0D10, accent #FF6B2C, sidebar à gauche, menu burger plein écran sur mobile (< 792px), sliders à points d'ancrage pour les niveaux et raffinements.
- Le responsive est très important.
- Liens de navigation : gris par défaut, blanc au survol, orange quand ils sont actifs. Survols discrets, sans contour orange.
- **Largeur : écart volontaire avec la maquette.** Le contenu des pages occupe toute la largeur à droite de la sidebar, avec seulement le padding `clamp(20px, 4vw, 40px)`. Pas de `max-width: 1240px; margin: 0 auto` sur la zone de contenu, même si la maquette en a un. Les `max-width` sur des blocs de texte (longueur des lignes) restent comme dans la maquette.
- Lien Discord : une seule constante dans le code, `https://discord.gg/7xkThN7jN`. Le bouton « EN » est affiché seulement (pas de changement de langue en V1). Accent unique `#FF6B2C`.
- Pages sans maquette : Guides affiche « Coming soon », et une page 404 reprend la mise en page et le style des titres existants.
- Bloc « Latest character » de la page jeu : le personnage dont `entries.release_date` est la plus récente. Le bloc est caché si aucun personnage n'a de date.
- Listes de fiches : le DTO de liste contient un champ `attributes`, rempli depuis MongoDB, pour les filtres et l'affichage (par exemple `element`, `role`, `card` pour les personnages, `identity` pour les armes).
- Tests front : Vitest + React Testing Library, les appels à l'API sont simulés. Qualité du code : ESLint (`npm run lint`).

## Sécurité (critère du titre)
- Mots de passe hashés avec BCrypt. Ne jamais logger ni renvoyer un mot de passe.
- Valider toutes les entrées côté serveur (Bean Validation), pas seulement côté front.
- Requêtes uniquement via JPA et Spring Data, jamais de SQL construit par concaténation de chaînes.
- Les routes admin sont réservées au rôle ADMIN. CORS limité à l'URL du front.
- Aucun secret dans le code ni dans Git : tout passe par `.env` ou des variables d'environnement.
- Quand tu ajoutes une protection, ajoute une ligne dans `docs/securite.md` qui dit ce qui est fait et contre quelle faille (référence OWASP).

## Tests
- Chaque fonctionnalité arrive avec ses tests : tests unitaires sur les services, au moins un test de sécurité (accès refusé sans être connecté ou sans le rôle admin).
- Prévois des données de test réalistes (jeu d'essai) que je peux recharger : `backend/src/main/resources/db/seed/`.
- Jeu d'essai : un fichier JSON par jeu (`db/seed/<jeu>.json`), chargé par `seed/DevDataSeeder` au démarrage **uniquement en profil `dev`** (`./mvnw spring-boot:run -Dspring-boot.run.profiles=dev`). Il remplit PostgreSQL et MongoDB à partir du même fichier, en « upsert » (création ou mise à jour par slug) : relançable sans doublons, les ids ne changent pas. L'image d'une fiche suit la convention `/images/<jeu>/<catégorie>/<slug>.webp`.

## Git
- Un commit par petite étape, message clair en français (`feat: liste des armes`, `fix: …`, `test: …`).
- Ne commite ou ne pousse que si je le demande.
- Ne jamais mentionner Claude, l'IA ou Claude Code dans le dépôt : ni dans les messages de commit (pas de Co-Authored-By), ni dans les commentaires, ni dans le README, ni dans les fichiers de docs/.
- CLAUDE.md, maquette/ et .claude/ sont exclus via .git/info/exclude. Ne jamais les ajouter au .gitignore.

## Feuille de route
1. Docker (PostgreSQL + Mongo), squelette Spring Boot, Flyway, API de lecture des jeux et des fiches
2. Front React : pages de la maquette branchées sur l'API
3. Comptes : inscription, connexion (email + Discord), favoris
4. Espace admin : CRUD des fiches
5. Tests complets, GitHub Actions, SonarCloud, Docker pour tout le projet, procédure de déploiement

Après chaque étape terminée, ajoute un court résumé dans `docs/journal.md` (ce qui a été fait, les choix et pourquoi). Il servira pour mon dossier de projet.
