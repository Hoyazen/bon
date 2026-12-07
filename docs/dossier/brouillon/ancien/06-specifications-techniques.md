# Spécifications techniques

## Architecture logicielle

### Le back : une architecture en couches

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

Les erreurs sont toutes transformées au même endroit (`GlobalExceptionHandler`) en réponses au format standard **ProblemDetail** : 404 si une ressource n'existe pas, 400 avec un message par champ si les données sont invalides, 409 en cas de conflit, 500 avec un message général pour une erreur imprévue (le détail technique reste dans les logs).

### Les deux bases : « PostgreSQL décide, MongoDB suit »

PostgreSQL et MongoDB n'ont pas de transaction commune. J'ai donc fixé une règle : **PostgreSQL est la référence**. Une fiche existe si sa ligne `entries` existe. Le document MongoDB est écrit après la ligne PostgreSQL, et défait si PostgreSQL annule. Dans le pire des cas, il reste un document MongoDB sans fiche (un « orphelin »), invisible sur le site et signalé par le contrôle de cohérence. Le code est présenté en partie 7.

### Le front : React et des pages génériques

| Dossier | Contenu |
|---|---|
| `pages/` | une page par route (accueil, page du jeu, liste, fiche, compte, admin…) |
| `components/` | les éléments réutilisés : barre latérale, fil d'Ariane, cartes, slider, onglets, champs de formulaire, pied de page |
| `api/` | les fonctions qui appellent le back. `api/client.js` est le **seul** fichier qui utilise `fetch` |

Deux mises en page entourent les pages : `GameLayout` pour les pages d'un jeu, `SiteLayout` pour l'accueil, la connexion, le compte et l'admin.

**Une règle structurante : « des données, pas du code ».** Tout ce qui change d'un jeu à l'autre vient de la base : la forme des cartes (`card_style`), les fiches cliquables ou non (`has_details`), les filtres d'une liste (`category_filters`), les textes des pages. Le front ne contient aucun nom de catégorie. La preuve : Genshin Impact a été ajouté à l'accueil sans une ligne de code.

## Choix techniques et leurs raisons

| Choix | Pourquoi |
|---|---|
| **Java 21** | version LTS (support long), imposée par la stack du projet |
| **Spring Boot 4.2** au lieu de 3.5 | la branche 3.5 ne reçoit plus de correctifs de sécurité gratuits depuis mi-2026. Le projet n'en était qu'au squelette : la migration ne coûtait presque rien à ce moment-là |
| **Flyway** et `ddl-auto=validate` | la base est créée par des scripts SQL versionnés, avec un historique clair. Hibernate vérifie seulement que les entités correspondent aux tables |
| **Contenu libre MongoDB dans un champ `data`** (`Map<String, Object>`) | Spring Data doit connaître les champs de la racine d'un document, mais accepte n'importe quelle forme dans une Map |
| **JWT dans un cookie `HttpOnly`**, pas dans le `localStorage` | le JavaScript de la page ne peut pas lire le cookie : même une faille XSS ne pourrait pas voler le token |
| **Protection CSRF** (cookie `XSRF-TOKEN` + en-tête `X-XSRF-TOKEN`) | le cookie de connexion part tout seul avec chaque requête, même si elle vient d'un autre site : il faut une preuve que la requête vient bien de notre page |
| **`token_version`** vérifiée à chaque requête | permet de révoquer tous les tokens d'un compte (changement de mot de passe, rôle retiré) |
| **React + Vite**, **React Router** | imposés par la stack ; Vite démarre vite et fournit un proxy vers le back en développement |
| **`React.lazy`** | chaque page est un fichier JavaScript séparé, téléchargé seulement quand on l'ouvre |
| **CSS simple**, sans framework | moins de dépendances ; les couleurs et tailles de la maquette sont dans des variables CSS (`tokens.css`) |
| **Aucune librairie JWT tierce** | le support JWT de Spring Security (Nimbus) suffit |

Les décisions de chaque étape sont détaillées dans les tableaux « Décisions » des plans d'étape (`docs/plan-etape-3.md` à `docs/plan-etape-5.md`).

## Environnement de travail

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

![Environnement de travail : conteneurs dans Docker Desktop et bases ouvertes dans DBeaver](../images/environnement.png){width=15cm}

Pour lancer le projet en développement (Git Bash, depuis la racine) :

```bash
cp .env.example .env          # puis remplacer chaque "change-me"
docker compose up -d          # bases de développement
cd backend && ./mvnw spring-boot:run -Dspring-boot.run.profiles=dev
cd frontend && npm install && npm run dev   # dans un autre terminal
```

## Architecture de production

En production, Gamebase tourne dans **4 conteneurs**. Seul **Caddy** est joignable depuis Internet (ports 80 et 443). Il sert les fichiers du front, transmet `/api/*` au back et gère le HTTPS. Le back et les deux bases ne sont joignables que sur le réseau Docker interne.

```
Internet --443/80--> caddy --/api/*--> backend:8080 --> postgres:5432
                       |                              \-> mongo:27017
                       \-- fichiers du front
```

(Schéma recopié de l'en-tête de `docker-compose.prod.yml`.)

Les choix de sécurité de cette architecture :
- **aucun port publié pour les bases et le back** : Docker ouvre un port publié avant le pare-feu du serveur, donc un port sur une base l'ouvrirait sur Internet ;
- **comptes des bases à moindre privilège** : le back se connecte avec un compte qui n'a des droits que sur la base gamebase, et qui n'est pas super-utilisateur ;
- **en-têtes de sécurité et HTTPS** ajoutés par Caddy (partie 8) ;
- **un `Dockerfile` en deux étapes** pour le back : l'image livrée ne contient que le JRE et le `.jar`, et tourne avec un utilisateur sans droits (partie 11).
