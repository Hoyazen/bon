# Analyse des besoins

## Expression des besoins

Les joueurs d'un jeu vidéo cherchent souvent les mêmes informations : les caractéristiques d'un personnage, l'effet d'une arme, le classement des personnages les plus forts (une « tier list ») ou un guide. Ces informations sont dispersées sur des forums, des vidéos et des réseaux sociaux.

Gamebase répond à ce besoin avec un site unique, clair et rapide, qui rassemble ces informations jeu par jeu. D'autres jeux doivent pouvoir être ajoutés après Silver Palace.

[À COMPLÉTER : qui a exprimé ce besoin (l'entreprise, le tuteur, moi) et comment il a été formalisé (réunion de lancement, document, échanges). Exemple : « Le besoin a été présenté par mon tuteur lors d'une réunion de lancement, le JJ/MM/2026. »]

Le besoin a ensuite été précisé par deux documents :
- **la maquette** (sous-partie 5.2), qui fixe les pages, leur contenu et leur apparence ;
- **les plans d'étape** (`docs/plan-etape-2.md` à `docs/plan-etape-5.md`), qui fixent le périmètre de chaque étape, les décisions à prendre et les questions à valider avant de coder (sous-partie 3.2).

## Besoins fonctionnels

**Consulter le contenu (visiteur)**

- Voir la liste des jeux sur la page d'accueil.
- Ouvrir la page d'un jeu : sa présentation, ses rubriques (characters, weapons, artefacts, epiphanies, catalysts) et le dernier personnage sorti (« Latest character »).
- Voir la liste des fiches d'une rubrique, avec une recherche par nom et des filtres (rareté, élément, rôle…).
- Ouvrir la fiche détaillée d'un personnage, d'une arme, d'un artefact ou d'une epiphany, avec ses statistiques et ses effets.
- Consulter la tier list du jeu.
- Une page Guides est prévue. Elle affiche « Coming soon » dans cette version.

**Gérer son compte (utilisateur inscrit)**

- S'inscrire avec un email, un pseudo et un mot de passe, puis se connecter et se déconnecter.
- Ajouter ou retirer une fiche de ses favoris, et retrouver ses favoris rangés par jeu.
- Changer son mot de passe et supprimer son compte (droit à l'effacement du RGPD).

**Administrer le contenu (administrateur)**

- Voir les fiches d'une rubrique dans un tableau, avec une recherche.
- Créer, modifier et supprimer une fiche, y compris son contenu détaillé, qui change d'une rubrique à l'autre.
- Voir les dernières modifications (qui, quoi, quand).
- Vérifier que les deux bases de données sont cohérentes.

## Besoins non fonctionnels

| Besoin | Ce qui est attendu |
|---|---|
| **Responsive** | le site doit être aussi confortable sur un téléphone que sur un ordinateur. Sous 792 px de large, la barre latérale devient un menu « burger » plein écran. |
| **Performance** | les pages doivent s'afficher vite, même sur un téléphone et une connexion lente. Je l'ai mesuré avec Lighthouse (sous-partie 9.7). |
| **Accessibilité** | le site doit être utilisable au clavier et avec un lecteur d'écran. Je me suis appuyé sur les WCAG 2.2 et le RGAA 4.1 (sous-partie 5.5). |
| **Sécurité** | les mots de passe doivent être protégés, les données vérifiées par le serveur, et l'espace admin réservé au rôle ADMIN. Les mesures suivent l'OWASP Top 10 2021 (partie 8). |
| **RGPD** | collecter le minimum de données, informer l'utilisateur (Privacy Policy), lui permettre de supprimer son compte, limiter la durée de conservation. |
| **Évolutivité** | ajouter un nouveau jeu doit se faire en ajoutant des données, sans modifier le code. |
| **Langue** | site en anglais pour la première version. Les textes du contenu sont déjà rangés de façon à pouvoir accueillir d'autres langues (`"name": { "en": "…" }`). |

## Périmètre du projet

**Dans la version 1.0.0 :**

- les pages publiques de Silver Palace (accueil, page du jeu, 5 listes, 4 modèles de fiches, tier list, Guides « Coming soon », page 404) ;
- les comptes par email et mot de passe, les favoris, l'espace compte ;
- les pages légales (Terms, Privacy Policy, Legal notice) ;
- l'espace admin des fiches, avec le journal des modifications et le contrôle de cohérence ;
- la préparation complète de la mise en production.

**Reporté à une version suivante** (noté dans les plans d'étape) :
- la connexion avec Discord et les emails (mot de passe oublié, confirmation de l'adresse) ;
- la version française du site ;
- le contenu des guides ;
- la modification des jeux, des catégories et des tier lists depuis l'espace admin, et l'envoi d'images ;
- la mesure de la couverture des tests et l'analyse SonarCloud ;
- la mise en ligne elle-même, reportée pour une raison expliquée en sous-partie 10.4.

## Contraintes et exigences

| Type | Contrainte |
|---|---|
| Technique | back en Java 21 et Spring Boot ; PostgreSQL pour les données structurées, MongoDB pour les fiches détaillées ; front en React avec Vite ; conteneurs Docker ; intégration continue sur GitHub Actions |
| Design | suivre la maquette validée : police Inter Tight, fond `#0C0D10`, une seule couleur d'accent `#FF6B2C`, barre latérale à gauche, menu burger sous 792 px |
| Sécurité | mots de passe hashés avec BCrypt, entrées validées par le serveur, aucun SQL construit par concaténation, routes admin réservées au rôle ADMIN, aucun secret dans Git |
| RGPD | données minimales, Privacy Policy, suppression du compte, durées de conservation limitées |
| Langue | interface en anglais pour la V1 |
| Délais | code gelé le 30/11/2026 ; dossier le 11/12/2026 ; examen le 14/12/2026 |
| Budget | [À COMPLÉTER : budget prévu pour l'hébergement et le nom de domaine, et qui le paie. Exemple : « un VPS d'entrée de gamme, environ 5 € par mois ».] |

[À VÉRIFIER : qui a imposé ou validé les choix techniques (entreprise, tuteur, moi).] [À COMPLÉTER : qui a validé la maquette, et quand.]

**Livrables attendus :**

- l'application : le back (API REST), le front (site React) et la configuration Docker de développement et de production ;
- le dépôt Git, avec son historique, ses tags et l'intégration continue ;
- la documentation : `README.md` (lancer le projet), `docs/deploiement.md` (procédure de mise en production), `docs/admin.md` (gestion des comptes administrateurs), `docs/plan-de-tests.md`, `docs/securite.md`.
