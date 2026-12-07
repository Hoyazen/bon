# Plan du dossier de projet (brouillon) : Gamebase

Titre professionnel **Concepteur développeur d'applications** (CDA), niveau 6, référentiel d'évaluation **TP-01281, millésime 04** (arrêté du 26/04/2023), plan prévu pour un **projet réalisé en entreprise**.

- Dossier à rendre **imprimé le 11/12/2026**, examen le **14/12/2026**.
- Format : **40 à 60 pages** sans compter la page de garde, le sommaire et les annexes. Annexes : **40 pages au maximum**.
- Objectif retenu : **environ 52 pages** de corps, **35 pages au plus** d'annexes (pour garder de la marge).
- **Nouveau sommaire (04/12/2026)** : le dossier suit désormais le sommaire en 12 parties et annexes 13.1 à 13.7, dans les fichiers `00-competences.md` à `13-annexes.md`. Les anciennes parties (01 à 14) sont gardées dans `ancien/`. Les tableaux de répartition plus bas décrivent l'ancien plan ; seule la liste « Images manquantes » est à jour.
- **État (étape 2 faite, 04/12/2026)** : toutes les parties sont rédigées. Estimation : **≈ 54 pages** de corps, **≈ 34 pages** d'annexes. Le vrai nombre sera mesuré à l'assemblage (étape 3).
- Base de tout le dossier : la version figée **`v1.0.0`** (code gelé le 30/11/2026).

Repères pour estimer les pages (A4, police 11, marges normales) : environ 450 mots de texte par page ; un extrait de code de 20 lignes avec son explication ≈ 0,5 page ; une capture d'écran en pleine largeur ≈ 0,4 à 0,6 page ; un diagramme ≈ 0,5 à 1 page.

---

## Points à régler (état au 04/12/2026)

1. ~~`jeu-essai-resultats.md` introuvable~~ **Réglé** : le fichier existe et sert à la partie 10 et aux annexes F, G, H. Ses `[À VÉRIFIER]` sont repris tels quels.
2. **Les diagrammes UML ne sont pas encore en image** (exports UMLet) : voir « Images manquantes » à la fin.
3. **Captures du site, de la maquette, de la CI, de la pile de production et de l'environnement** : voir « Images manquantes » à la fin.
4. **`UML.png` est un diagramme de classes** (tables et associations, avec la note `entry_details`). Je le place dans la partie « Architecture et modèle de données », en plus du MCD, du MLD et du MPD.
5. **Partie en anglais et « situation de recherche ».** `sources.md` reprend le plan du référentiel en 11 parties et n'y mentionne ni partie en anglais ni situation de recherche. Je n'ai pas pu relire le texte officiel (le PDF n'était pas accessible en ligne). Je prévois donc une **sous-partie courte (1 page)** « Situation de travail ayant demandé une recherche en anglais », rangée dans la veille : elle ne coûte presque rien et répond à la question si le jury la pose. **[À VÉRIFIER dans ton exemplaire du référentiel d'évaluation : la rubrique « Dossier de projet » demande-t-elle un résumé ou un extrait traduit de l'anglais ?]** Si ce n'est pas exigé, on la garde quand même, ou on la retire (−1 page).

---

## Vue d'ensemble

| N° | Partie | Pages visées | Estimation du brouillon | Fichier du brouillon |
|---|---|---|---|---|
| — | Page de garde, sommaire | hors compte | — | (généré à l'étape 3) |
| 1 | Liste des compétences mises en œuvre | 1,5 | 1,3 | `01-competences.md` |
| 2 | Présentation de l'entreprise, du service et du contexte du stage | 1,5 | 1,4 | `02-entreprise.md` |
| 3 | Expression des besoins (cahier des charges) | 3,5 | 2,3 | `03-besoins.md` |
| 4 | Gestion de projet | 4,5 | 4,3 | `04-gestion-projet.md` |
| 5 | Spécifications fonctionnelles | 10,5 | 11 | `05-specifications-fonctionnelles.md` |
| 6 | Spécifications techniques (y compris sécurité) | 3,5 | 3,8 | `06-specifications-techniques.md` |
| 7 | Réalisations : interfaces, composants métier, accès aux données, autres composants | 9,5 | 8,4 | `07-realisations.md` |
| 8 | Éléments de sécurité | 3,5 | 4,1 | `08-securite.md` |
| 9 | Plan de tests | 3 | 4,4 | `09-plan-de-tests.md` |
| 10 | Jeu d'essai de la fonctionnalité la plus représentative | 4,5 | 6,4 | `10-jeu-essai.md` |
| 11 | Préparation du déploiement et démarche DevOps | 3 | 4,1 | `11-deploiement.md` |
| 12 | Veille sur les vulnérabilités et situation de recherche | 2 | 2,1 | `12-veille.md` |
| 13 | Bilan et perspectives | 1 | 0,9 | `13-bilan.md` |
| | **Total** | **≈ 52** | **≈ 54** | |
| A | Annexes | 35 au plus | ≈ 34 | `14-annexes.md` |
| — | Questions probables du jury (hors dossier, jamais dans le .docx) | — | `questions-jury.md` |

L'ordre suit le plan du référentiel (`sources.md`, section 1). Deux parties sont ajoutées : **11 (déploiement)**, car les compétences 10 et 11 doivent être prouvées et le référentiel ne leur donne pas de rubrique à part dans le plan ; **13 (bilan)**, une page de conclusion.

---

## Détail de chaque partie

Numérotation des compétences utilisée partout (référentiel, 3 activités types) :

| N° | Compétence |
|---|---|
| **AT1** | **Développer une application sécurisée** |
| C1 | Installer et configurer son environnement de travail en fonction du projet |
| C2 | Développer des interfaces utilisateur |
| C3 | Développer des composants métier |
| C4 | Contribuer à la gestion d'un projet informatique |
| **AT2** | **Concevoir et développer une application sécurisée organisée en couches** |
| C5 | Analyser les besoins et maquetter une application |
| C6 | Définir l'architecture logicielle d'une application |
| C7 | Concevoir et mettre en place une base de données relationnelle |
| C8 | Développer des composants d'accès aux données SQL et NoSQL |
| **AT3** | **Préparer le déploiement d'une application sécurisée** |
| C9 | Préparer et exécuter les plans de tests d'une application |
| C10 | Préparer et documenter le déploiement d'une application |
| C11 | Contribuer à la mise en production dans une démarche DevOps |

### 1. Liste des compétences mises en œuvre (1,5 p)
- **Compétences** : toutes (C1 à C11).
- **Contenu** : un tableau compétence → ce qui la montre dans Gamebase → partie du dossier. Une phrase d'introduction : le projet couvre les 3 activités types.
- **Sources** : `docs/dossier/sources.md` (section 2).
- **Images** : aucune.

### 2. Présentation de l'entreprise, du service et du contexte (1,5 p)
- **Compétences** : C4 (contexte humain du projet).
- **Contenu** : l'entreprise d'accueil, son activité, le service, mon rôle, mon tuteur, les dates du stage, les outils et les règles de l'équipe. Puis le projet Gamebase dans ce contexte.
- **Sources** : rien dans le dépôt. Tout est **[À COMPLÉTER]** (voir la liste en fin de document).
- **Images** : logo de l'entreprise ou organigramme simplifié, si tu en as un (**à fournir**).

### 3. Expression des besoins (3,5 p)
- **Compétences** : C5.
- **Contenu** :
  - le besoin : un site d'informations multi-jeux (personnages, armes, tier lists, guides), sur le modèle de Prydwen ; premier jeu Silver Palace ; site en anglais en V1 ;
  - les publics : visiteur, utilisateur inscrit, administrateur ;
  - les besoins fonctionnels par public (consultation, compte et favoris, administration des fiches) ;
  - les besoins non fonctionnels : responsive (menu burger < 792px), performance, accessibilité, sécurité, RGPD ;
  - le périmètre de la V1 et ce qui est reporté : connexion Discord, emails (mot de passe oublié), français, guides (« Coming soon »), SonarCloud et mesure de couverture, mise en ligne.
- **Sources** : `README.md`, `maquette/README.md`, `docs/plan-etape-2.md` (pages et routes), `docs/plan-etape-3.md` (comptes, RGPD, « Plus tard »), `docs/plan-etape-4.md` (périmètre de l'admin), `docs/plan-etape-5.md` (périmètre), `docs/journal.md` (3, bilan : « Reporté »).
- **Images** : aucune (les maquettes vont en partie 5).

### 4. Gestion de projet (4,5 p)
- **Compétences** : C4 (principale), C1, C9 (objectifs de qualité).
- **Contenu** :
  - **4.1 Méthode et planning** : feuille de route en 5 étapes, chaque étape découpée en sous-étapes (3a à 3d, 4a à 4e, 5a à 5f) avec un plan écrit et validé avant de coder ; tableau des étapes avec leurs dates **[À VÉRIFIER : dates de début et de fin de chaque étape, à reprendre de `git log` ou de ton agenda]** ;
  - **4.2 Suivi** : Git (60 commits, un par petite étape, messages en français), tags `etape-2`, `etape-3`, `etape-4`, `v1.0.0` ; bilan de fin d'étape dans `journal.md` ;
  - **4.3 Environnement humain** : tuteur, interlocuteurs, validations (maquette, plans d'étape, questions des plans) **[À COMPLÉTER]** ;
  - **4.4 Objectifs de qualité** : tests livrés avec chaque fonctionnalité, test d'accès refusé, une ligne de `securite.md` par protection, vérification dans le navigateur ; ESLint, CI, Dependabot ; Lighthouse avant / après / final (tableau résumé : par exemple tier list 48 → 81 → 86, epiphanies 46 → 89 → 94 ; accessibilité, bonnes pratiques et SEO à 100 sur les 5 pages) ; accessibilité WCAG 2.2 / RGAA 4.1 ;
  - **4.5 Un aléa géré : la mise en ligne reportée** : besoin, critères, pénurie de mémoire vive de 2026, comparatif de trois hébergeurs, décision, ce qui est prêt, démonstration prévue.
- **Sources** : `docs/plan-etape-2.md` à `docs/plan-etape-5.md` (« Découpage en sous-étapes », « Règles pour chaque sous-étape », « Questions à valider »), `docs/journal.md` (bilans d'étape ; « Audit Lighthouse » l. 497-620 ; 5b ; 5f l. 1289-1378 ; « Accessibilité » l. 1380+), `git log --oneline`, `git tag`.
- **Images** : `docs/preuves/vps-non-disponible.png` (preuve de la rupture de stock).

### 5. Spécifications fonctionnelles (10,5 p)
- **Compétences** : C5, C6, C7, C8.
- **Contenu et pages** :
  - **5.1 Contraintes et livrables** (1 p) : stack imposée, RGPD, sécurité, responsive, anglais en V1, date d'examen ; livrables : application, dépôt Git, documentation (`deploiement.md`, `admin.md`, `plan-de-tests.md`).
  - **5.2 Diagramme de cas d'utilisation** (1 p) : acteurs Visiteur, USER, ADMIN et leurs cas.
  - **5.3 Maquettes et enchaînement des maquettes** (3 p) : la maquette validée (13 fichiers `.dc.html`), 3 ou 4 captures de maquette (accueil, page jeu, liste, fiche) ; les écarts justifiés (largeur du contenu, pages sans maquette : Guides, 404, admin) ; le schéma d'enchaînement et le tableau des parcours.
  - **5.4 Diagrammes de séquence** (2 p) : connexion (CSRF, limite des tentatives, BCrypt, JWT en cookie) et création d'une fiche par l'admin (PostgreSQL, audit, MongoDB, compensation).
  - **5.5 Modèle de données** (2,5 p) : MCD (8 entités, 8 associations, 2 associations porteuses), règles de gestion RG1 à RG12 (tableau court), MLD, MPD, diagramme de classes, lien applicatif avec MongoDB (`entry_details`).
  - **5.6 Scripts de création et de modification de la base** (1 p) : un extrait de `V1__create_tables.sql` (création de `entries`) et un extrait de `V11__add_entry_audit.sql` (modification). Le reste en annexe.
- **Sources** : `docs/dossier/mcd.md`, `docs/dossier/enchainement.md`, `docs/dossier/diagrammes/*.puml`, `docs/dossier/gamebase-complet.sql`, `backend/src/main/resources/db/migration/V1__create_tables.sql` à `V11__add_entry_audit.sql`, `maquette/README.md`, `docs/plan-etape-2.md`, `docs/journal.md` (étape 1 « Migration Flyway V1 », « Index sur les clés étrangères », étape 2 « Bilan » : écarts avec la maquette).
- **Images** :
  - `docs/dossier/images/cas-utilisation.png` (**à exporter**)
  - captures de la maquette (**à produire**, par exemple `docs/dossier/images/maquette-accueil.png`, `maquette-liste.png`, `maquette-fiche.png` ; voir « Images manquantes »)
  - `docs/dossier/images/enchainement.png` (**à exporter**)
  - `docs/dossier/images/sequence-connexion.png` (**à exporter**)
  - `docs/dossier/images/sequence-creation-fiche.png` (**à exporter**)
  - `docs/dossier/images/MCD.png`
  - `docs/dossier/images/MLD.png`
  - `docs/dossier/images/MPD.png`
  - `docs/dossier/images/UML.png` (diagramme de classes)

### 6. Spécifications techniques (3,5 p)
- **Compétences** : C1, C6.
- **Contenu** :
  - **6.1 Architecture logicielle** : couches controller → service → repository, DTO, deux bases et leur rôle (« PostgreSQL décide, MongoDB suit »), front React (pages, composants, `api/client.js`, mises en page), « des données, pas du code » (filtres et réglages par catégorie en base) ;
  - **6.2 Choix techniques et leurs raisons** : Java 21, passage à Spring Boot 4.2, Flyway (`ddl-auto=validate`, une migration commitée ne se modifie plus), MongoDB et champ `data`, JWT en cookie `HttpOnly` plutôt que `localStorage`, CSRF, React + Vite, React Router, `React.lazy` ;
  - **6.3 Environnement de travail** : Docker Compose (bases de développement et de test), `.env` et `.env.example`, Maven Wrapper, profils Spring (`dev`, `seed`, `prod`), proxy Vite, ESLint, DBeaver, MongoDB Compass, Looping, UMLet ;
  - **6.4 Architecture de production** : 4 conteneurs, Caddy (HTTPS, en-têtes), réseau interne, comptes à moindre privilège (schéma).
- **Sources** : `docs/journal.md` (étape 1 entière ; étape 2 « Création du projet front », « Liste des jeux chargée une seule fois » ; 3a ; 5a ; 5d l. 1203-1255), tableaux « Décisions » de `docs/plan-etape-3.md`, `plan-etape-4.md`, `plan-etape-5.md`, `docker-compose.yml`, `docker-compose.prod.yml` (schéma en tête du fichier), `frontend/Caddyfile`, `README.md`.
- **Images** : schéma de l'architecture de production : je le recopie en texte depuis l'en-tête de `docker-compose.prod.yml` ; pas d'image dessinée (retirée pour tenir le nombre de pages).

### 7. Réalisations (9,5 p)
- **Compétences** : C2, C3, C8, C6 (et sécurité dans chaque argument).
- **Contenu** (ordre du référentiel ; un ou deux extraits par catégorie, 10 à 25 lignes chacun, avec chemin et explication) :
  - **7.1 Interfaces utilisateur, capture et code correspondant** (3 p) : formulaire admin (`AdminEntryPage.jsx`, `handleSubmit`) avec sa capture ; filtres d'une liste construits à partir des données (`CategoryPage.jsx`) avec la capture de la liste filtrée ; responsive (capture téléphone : menu burger) ; accessibilité (focus visible, onglets au clavier) ;
  - **7.2 Composants métier** (2,5 p) : `AdminEntryService.createEntry` et `writeData` (ordre des écritures et compensation) ; `LoginAttemptService` (limite des tentatives) ;
  - **7.3 Composants d'accès aux données SQL et NoSQL** (2 p) : `EntryRepository.findAllKeys` (JPQL qui crée un DTO) ; `AuditEventRepository` (purge en une requête) ; `EntryDetail` (document MongoDB, index unique composé) ; `EntryDetailRepository` (projection) ;
  - **7.4 Autres composants** (2 p) : `AdminEntryController` (création, validation, 201) ; `FavoriteController` (pas d'IDOR) ; `SecurityConfig` (chaîne de filtres).
- **Sources** : `docs/dossier/sources.md` (section 3 : fichiers et numéros de lignes au tag `v1.0.0`), les fichiers de code eux-mêmes, `docs/journal.md` (2, 3a, 3c, 4b, 4c, 4e, « Accessibilité »).
- **Images** :
  - `docs/dossier/images/jeu-essai/new-entry-weapon.png` (formulaire rempli)
  - `docs/dossier/images/jeu-essai/new-entry-error-rarity.png` (erreur affichée sous le champ)
  - captures **à produire** : liste des personnages filtrée (ordinateur), page d'une fiche (ordinateur), page sur téléphone et menu burger ouvert, par exemple `docs/dossier/images/liste-filtree.png`, `fiche-personnage.png`, `mobile-accueil.png`, `mobile-burger.png`.

### 8. Éléments de sécurité (3,5 p)
- **Compétences** : C3, C6, C8 (sécurité des composants), C10.
- **Contenu** : tableau OWASP Top 10 2021 (A01 à A10) → mesures prises dans Gamebase → test qui le prouve. Détail des points forts : mots de passe (BCrypt, règle CNIL), JWT en cookie `HttpOnly` + `SameSite` + révocation par `token_version`, CSRF remis sur toutes les écritures, refus par défaut, rôle ADMIN, IDOR, validation serveur et injection NoSQL (`EntryDataValidator`), limite des tentatives et vraie IP derrière le proxy, en-têtes (CSP, HSTS), secrets hors de Git, comptes de base à moindre privilège, RGPD (suppression du compte, purge du journal après un an, logs 6 mois, police hébergée par le site).
- **Sources** : `docs/securite.md` (une ligne par mesure), `docs/journal.md` (bilans « Les failles OWASP traitées » des étapes 3 et 4), `docs/plan-etape-4.md` et `docs/plan-etape-5.md` (« Failles OWASP traitées »), `docs/plan-de-tests.md` (section 5, « Les failles couvertes par des tests »), `backend/src/main/java/me/gamebase/config/TokenVersionConverter.java`, `frontend/Caddyfile`.
- **Images** : aucune (un extrait du bloc `header` du `Caddyfile` en code).

### 9. Plan de tests (3 p)
- **Compétences** : C9.
- **Contenu** : stratégie (pyramide), environnements (bases de test séparées, CI), répartition des tests (118 unitaires, 46 d'intégration, 73 de bout en bout et de sécurité côté back ; 242 tests front dans 34 fichiers), règles suivies, recette manuelle, procédure pour lancer les tests (commandes Git Bash), résultats au 30/11/2026 (**237 tests back et 242 tests front au vert**), évolution du nombre de tests par étape, limites connues.
- **Sources** : `docs/plan-de-tests.md` (tout), `.github/workflows/ci.yml`.
- **Images** : capture de la CI verte sur GitHub Actions et capture du `BUILD SUCCESS` (**à produire**, par exemple `docs/dossier/images/ci-verte.png`, `tests-resultats.png`).

### 10. Jeu d'essai de la fonctionnalité la plus représentative (4,5 p)
- **Compétences** : C9 (principale), C2, C3, C7, C8.
- **Fonctionnalité** : **créer une fiche depuis l'espace admin** (traverse toutes les couches et les deux bases).
- **Contenu** :
  - **10.1 Pourquoi cette fonctionnalité** (0,5 p) ;
  - **10.2 Jeu d'essai 1, de bout en bout** (2,5 p) : tableau « entrée / attendu / obtenu » pour la création valide, le slug déjà pris, le slug et la rareté invalides, le JSON mal formé, l'accès refusé à un compte USER, la suppression ; vérifications sur le site, dans DBeaver et dans MongoDB Compass ; rappel des 8 cas automatisés de `AdminEntryIntegrationTest` ;
  - **10.3 Jeux d'essai 2 et 3, en résumé** (0,5 p) : contraintes PostgreSQL dans DBeaver ; document MongoDB orphelin détecté par le contrôle de cohérence. Captures en annexe ;
  - **10.4 Analyse des écarts** (1 p) : aucun écart sur la version figée **[À VÉRIFIER avec tes résultats notés]** ; écarts trouvés pendant le développement et corrigés (erreurs sans leur champ, erreur imprévue non transformée en 500, faux conflit 409 au deuxième enregistrement) ; limite connue (taille de `data` limitée par Caddy seulement en production).
- **Sources** : `docs/dossier/jeu-essai-resultats.md` (**introuvable, voir « Points à régler »**), `docs/dossier/sources.md` (section 4), `docs/jeu-essai.md`, `docs/journal.md` (étape 4, « Les pièges trouvés »), `backend/src/test/java/me/gamebase/…/AdminEntryIntegrationTest.java`.
- **Images dans le corps** (8) :
  - `docs/dossier/images/jeu-essai/myaccount-admin.png`
  - `docs/dossier/images/jeu-essai/new-entry-created-weapon.png`
  - `docs/dossier/images/jeu-essai/view-entry-weapon.png`
  - `docs/dossier/images/jeu-essai/data-entries.png`
  - `docs/dossier/images/jeu-essai/mongo-entry-details.png`
  - `docs/dossier/images/jeu-essai/data-audit-events.png`
  - `docs/dossier/images/jeu-essai/new-entry-slug-error.png`
  - `docs/dossier/images/jeu-essai/404-admin-user.png`
- Les autres captures du jeu d'essai vont en annexe (voir plus bas).

### 11. Préparation du déploiement et démarche DevOps (3 p)
- **Compétences** : C10, C11.
- **Contenu** :
  - images Docker multi-étapes (JRE Alpine, utilisateur non-root), `docker-compose.prod.yml`, Caddy ;
  - procédure de déploiement documentée (`deploiement.md` : 23 sections, du serveur à l'entretien mensuel), ce qui est testé et ce qui ne l'est pas encore ;
  - données de départ (profil `seed`), sauvegardes chaque nuit, restauration **testée** ;
  - intégration continue (GitHub Actions : tests back et front, lint, audit des dépendances, build ; permissions minimales ; clé JWT générée au vol), Dependabot ;
  - `deploy/deploy.sh` (tag obligatoire, vérifications, sauvegarde avant déploiement, retour arrière) ;
  - mise en ligne reportée et démonstration sur la pile de production locale (`https://localhost`).
- **Sources** : `docs/deploiement.md`, `docs/journal.md` (5a, 5b, 5d, 5e, 5f), `docs/plan-etape-5.md`, `.github/workflows/ci.yml`, `.github/dependabot.yml`, `backend/Dockerfile`, `frontend/Dockerfile`, `deploy/deploy.sh`, `docs/admin.md`.
- **Images** : capture de la pile de production locale (`docker compose ps` ou le site en `https://localhost`) (**à produire**, par exemple `docs/dossier/images/prod-locale.png`) ; un extrait de `ci.yml` en code.

### 12. Veille sur les vulnérabilités et situation de recherche (2 p)
- **Compétences** : C1, C3, C6 (transversal : veille).
- **Contenu** :
  - **12.1 Ma méthode de veille** : OWASP Top 10 2021, recommandations CNIL, Dependabot et `npm audit`, notes de version de Spring **[À COMPLÉTER : tes sources habituelles, fréquence, outils (flux RSS, newsletters…)]** ;
  - **12.2 Ce que la veille a changé dans le projet** : fin des correctifs gratuits de Spring Boot 3.5 → passage à 4.2 ; CSRF désactivé par le support JWT de Spring Security (faille trouvée, corrigée, testée) ; interprétation de `{…}` et `${…}` par Bean Validation (CWE-917) ; Google Fonts et RGPD (jugement du tribunal de Munich, 2022) ; MockMvc qui n'écrit pas `SameSite` ; recommandations CNIL (mots de passe 2022, cookies 2020, comptes à privilèges) ;
  - **12.3 Situation de travail ayant demandé une recherche en anglais** (1 p) : proposition : **la protection CSRF désactivée par le support JWT de Spring Security 7** (documentation officielle de Spring Security, en anglais). Contenu : le problème, la recherche, un court extrait de la documentation en anglais et **ta propre traduction** (**[À COMPLÉTER : l'extrait exact que tu as lu, et ta traduction faite sans traducteur automatique]**), ce que j'en ai fait. Voir le point 5 de « Points à régler ».
- **Sources** : `docs/securite.md`, `docs/journal.md` (« Passage de Spring Boot 3.5 à Spring Boot 4.2 » l. 21-31 ; 3a ; 3d ; 4b ; 5b ; « Police Inter Tight hébergée par le site » l. 553-559), `docs/plan-etape-3.md` (« Règle du mot de passe (recommandation CNIL) »).
- **Images** : aucune.

### 13. Bilan et perspectives (1 p)
- **Compétences** : C4.
- **Contenu** : ce qui est livré (chiffres de la `v1.0.0`), ce que j'ai appris, les difficultés, la suite (mise en ligne, connexion Discord, emails, version française, SonarCloud et couverture, guides).
- **Sources** : bilans de `docs/journal.md`, `docs/plan-etape-5.md` (« À la fin », « Plus tard »).
- **Images** : aucune.

---

## Annexes (35 pages au plus)

Le référentiel demande en annexe, **pour la fonctionnalité la plus représentative** (création d'une fiche par l'admin) : les maquettes, les captures avec le code correspondant, le code des composants métier, d'accès aux données et des autres composants (`sources.md`, « Annexes »). Les fichiers longs sont coupés aux parties utiles, avec la mention « extrait, lignes x à y ».

| Annexe | Contenu | Pages |
|---|---|---|
| A. Maquettes et écrans de l'admin | pas de maquette pour l'admin (`plan-etape-4.md`, partie 6) : captures du formulaire réalisé, avec la mention qu'il reprend les composants des pages maquettées (`FormField`, `PageHero`) ; `new-entry-weapon.png`, `new-entry-slug-error-maj-space.png`, `new-entry-error-json.png`, `delete-entry.png` | 3 |
| B. Code de l'interface (**réduite**) | `AdminEntryPage.jsx` lignes 149-214 (état du formulaire et `handleSubmit`), `adminRules.js` lignes 47-105 (règles et corps envoyé), `api/admin.js` lignes 4-38, `api/client.js` lignes 64-92 (`sendJson`) | ≈ 4 |
| C. Code des composants métier | `AdminEntryService.java` lignes 26-229, `AuditService.java` lignes 23-82, `TransactionHooks.java` lignes 7-39 | ≈ 7 |
| D. Code d'accès aux données | `EntryRepository`, `AuditEventRepository`, `EntryDetailRepository`, `Entry.java` lignes 16-53 (champs), `EntryDetail.java` lignes 10-47, `AuditEvent.java` lignes 13-54, `V1__create_tables.sql` complet, `V11__add_entry_audit.sql` complet | ≈ 8 |
| E. Code des autres composants (**réduite**) | `AdminEntryController.java` lignes 24-56 (création), `EntryCreateRequest.java`, `EntryDataValidator.java` lignes 26-103, `GlobalExceptionHandler.java` lignes 71-84 et 105-147, `SecurityConfig.java` lignes 34-52 ; `EntryUpdateRequest` retiré | ≈ 5 |
| F. Jeu d'essai 1 : captures complémentaires | `view-entry-weapon.png`, `data-audit-events.png`, `new-user-dbeaver.png`, `weapon-deleted-list.png`, `deleted-weapon-dbeaver.png` | ≈ 2,5 |
| G. Jeu d'essai 2 : contraintes PostgreSQL | `sql-creation-game-categories.png`, `sql-creation-game-categories-resultat.png`, `sql-creation-entries.png`, `sql-creation-entries-resultat.png`, `sql-creation-entries-error.png`, `sql-creation-user-error.png`, `sql-creation-entries-rarity-error.png`, `sql-delete-game-error.png`, `sql-delete-all.png`, `sql-delete-all-resultat.png` | 3 |
| H. Jeu d'essai 3 : document MongoDB orphelin | `mongodb-insert-weapon.png`, `mongodb-insert-weapon-resultat.png`, `mongodb-insert-weapon-error-site.png`, `mongodb-delete-weapon.png`, `mongodb-delete-weapon-resultat.png`, `mongodb-delete-clean.png` (tous dans `docs/dossier/images/jeu-essai/`) | 2 |
| I. Glossaire | DTO, JWT, CSRF, IDOR, slug, upsert, LCP, CLS… | 1 |
| | **Total** | **≈ 34** |

Les annexes B puis E ont été réduites pour tenir en 35 pages. Le fichier `14-annexes.md` recopie le code **tel quel** depuis les fichiers du dépôt (lignes indiquées). Si l'on dépasse 35 pages à l'assemblage : mettre les captures des annexes G et H à deux par ligne, puis couper `V1__create_tables.sql` aux tables utiles.

**Pas en annexe** (gardé pour l'oral, comme le conseille `sources.md`) : rapports Lighthouse (`docs/audits/`), `journal.md` complet, `deploiement.md` complet, `securite.md` complet.

---

## Tableau final : compétence → parties qui la prouvent

| Compétence | Parties | Niveau de preuve |
|---|---|---|
| C1 Installer et configurer son environnement | 6.3, 11, 4.4, 12 | **Correct**, mais à renforcer : il manque une capture de l'environnement (Docker Desktop avec les conteneurs, IntelliJ ou VS Code, DBeaver connecté). Une capture suffit. |
| C2 Développer des interfaces utilisateur | 7.1, 5.3, 10, annexes A-B | **À risque tant que les captures des pages publiques manquent** : seules les captures du formulaire admin existent. Le référentiel demande la capture **et** le code correspondant. |
| C3 Développer des composants métier | 7.2, 8, 10, annexe C | Bien couverte. |
| C4 Contribuer à la gestion d'un projet | 4, 2, 13 | **À risque tant que l'environnement humain est vide** (tuteur, réunions, validations). Le reste (planning, Git, aléa géré) est solide. Les dates des étapes sont à vérifier. |
| C5 Analyser les besoins et maquetter | 3, 5.2, 5.3 | **À risque tant que les captures de la maquette et le diagramme de cas d'utilisation ne sont pas en image.** Préciser aussi qui a fait la maquette et qui l'a validée **[À COMPLÉTER]**. |
| C6 Définir l'architecture logicielle | 6.1, 6.4, 5.4, 7.4, 8 | Bien couverte. Un schéma dessiné de l'architecture serait un plus. |
| C7 Concevoir et mettre en place une base relationnelle | 5.5, 5.6, 10.3, annexes D et G | Bien couverte (MCD, MLD, MPD, scripts, contraintes testées). |
| C8 Développer des composants d'accès aux données SQL et NoSQL | 7.3, 5.5, 10, annexe D, annexe H | Bien couverte. |
| C9 Préparer et exécuter les plans de tests | 9, 10, 4.4 | Bien couverte : trois jeux d'essai joués à la main le 04/12/2026 (`jeu-essai-resultats.md`), plus les tests automatiques. |
| C10 Préparer et documenter le déploiement | 11, 8, 6.4 | Bien couverte côté documentation. **Point faible à assumer** : la procédure sur serveur n'a pas été exécutée (mise en ligne reportée). Le compenser par la restauration testée et la démonstration de la pile de production locale. |
| C11 Contribuer à la mise en production dans une démarche DevOps | 11, 4.4 | **Correct mais la plus fragile** : CI, Dependabot et `deploy.sh` existent, mais pas de mise en production réelle ni de SonarCloud. Bien expliquer le report (4.5) et montrer la CI verte (capture à produire). |

---

## Ce que toi seul peux fournir

1. **Entreprise d'accueil** : nom, activité, taille, secteur, site, ce qu'elle attend de Gamebase (ou pourquoi ce projet a été choisi pour le stage).
2. **Service et équipe** : le service, ses missions, les personnes avec qui tu as travaillé, leurs rôles.
3. **Tuteur** : nom, fonction, fréquence et forme des points de suivi (réunions, messages, revues), ce qu'il a validé (maquette, plans d'étape, choix techniques).
4. **Dates** : début et fin du stage, dates de début et de fin de chaque étape (ou confirmation que je les reprends de l'historique Git), dates des réunions importantes.
5. **Origine de la maquette** : qui l'a faite, avec quel outil, qui l'a validée et quand.
6. **Captures d'écran et exports UMLet** : voir « Images manquantes » ci-dessous.
7. ~~`jeu-essai-resultats.md`~~ : fourni.
8. **Messages exacts** des cas 2, 3b et 4 du jeu d'essai 1, à recopier depuis les captures.
9. **Veille** : tes sources réelles et ta fréquence de veille.
10. **Situation de recherche en anglais** : l'extrait de documentation lu et **ta propre traduction** (à faire sans traducteur automatique).
11. **Page de garde** : ton nom, la session d'examen, le centre de formation, l'organisme ; logo éventuel.
12. **Vérification dans ton exemplaire du référentiel d'évaluation** : partie en anglais exigée ou non, ordre exact des rubriques.

---

## Questions probables du jury

Rédigées dans **`questions-jury.md`**, rangées par partie (3 à 5 par partie, avec les éléments de réponse). Elles n'apparaissent ni dans les parties du dossier ni dans le fichier Word.

---

## Images manquantes

Chaque image est déjà référencée dans le brouillon avec son nom final. Il suffit de la déposer au bon endroit, en PNG, puis de relancer `generer-word.sh`. Les diagrammes s'exportent depuis UMLet (*File › Export as… › PNG*). La colonne « Utilisée dans » suit le nouveau sommaire (fichiers `00-competences.md` à `13-annexes.md`, depuis le 04/12/2026).

| # | Chemin attendu | Utilisée dans | Ce que l'image doit montrer |
|---|---|---|---|
| 1 | `docs/dossier/images/organigramme.png` | 1.1 (facultative) | l'organigramme de l'entreprise ou du service, avec ma place et celle du tuteur (facultative : sinon, retirer l'image de la sous-partie 1.1) |
| 2 | `docs/dossier/images/enchainement.png` | 4.2 | export UMLet de l'enchaînement des pages (navigation entre les routes) |
| 3 | `docs/dossier/images/cas-utilisation.png` | 4.3 | export UMLet du diagramme de cas d'utilisation (Visiteur, USER, ADMIN, `include` / `extend`) |
| 4 | `docs/dossier/images/sequence-connexion.png` | 4.4 | export UMLet de la séquence de connexion (navigateur → contrôleur → service → base, cookie JWT et CSRF) |
| 5 | `docs/dossier/images/sequence-creation-fiche.png` | 4.4 | export UMLet de la séquence de création d'une fiche (PostgreSQL, audit, puis MongoDB, compensation) |
| 6 | `docs/dossier/images/charte-graphique-1.png` | 5.1 | la charte graphique, première planche : palette de couleurs (fond, surfaces, textes, accent orange, raretés, erreurs) et typographie Inter Tight |
| 7 | `docs/dossier/images/charte-graphique-2.png` | 5.1 | la charte graphique, deuxième planche : composants et leurs états (lien gris / blanc au survol / orange actif, boutons, cartes, focus) |
| 8 | `docs/dossier/images/maquette-accueil.png` | 5.2 | la maquette de l'accueil, sur ordinateur |
| 9 | `docs/dossier/images/maquette-liste.png` | 5.2 | la maquette d'une liste (personnages ou armes) avec ses filtres |
| 10 | `docs/dossier/images/maquette-fiche.png` | 5.2 | la maquette d'une fiche détaillée (personnage ou arme) |
| 11 | `docs/dossier/images/mobile-burger.png` | 5.5 | le site réalisé en mode téléphone (< 792 px) avec le menu burger plein écran ouvert (affichée en 7 cm de large) |
| 12 | `docs/dossier/images/environnement.png` | 6.7 | l'environnement de travail : Docker Desktop avec les conteneurs lancés, l'éditeur de code ouvert sur le projet, DBeaver connecté (une seule capture ou un montage) |
| 13 | `docs/dossier/images/liste-filtree.png` | 7.1 | le site réalisé : la liste des personnages avec un filtre actif (élément ou rôle) et une recherche, sur ordinateur |
| 14 | `docs/dossier/images/tests-resultats.png` | 9.4 | le terminal Git Bash : `Tests run: 237, Failures: 0, Errors: 0` et `BUILD SUCCESS` du back, puis `Tests 242 passed` du front (une capture ou un montage des deux) |
| 15 | `docs/dossier/images/prod-locale.png` | 10.2 | la pile de production sur mon PC : `docker compose -f docker-compose.prod.yml --env-file .env.prod ps` avec les 4 conteneurs `healthy`, seul Caddy avec des ports publiés (80, 443), et si possible le site ouvert sur `https://localhost` |
| 16 | `docs/dossier/images/ci-verte.png` | 10.3 | GitHub Actions : une exécution verte avec les trois jobs `backend`, `frontend`, `docker` |

Images retirées pour tenir le nombre de pages (non nécessaires) : `maquette-jeu.png`, `architecture-production.png` (remplacée par le schéma en texte), `tests-back.png` et `tests-front.png` (fusionnées en `tests-resultats.png`). Une capture du diagramme de Gantt (`gantt.png`) reste facultative : elle n'est pas insérée, la sous-partie 3.3 a un tableau des étapes.

Toutes les autres images (MCD, MLD, MPD, UML, captures du jeu d'essai, preuve OVHcloud) existent déjà.
