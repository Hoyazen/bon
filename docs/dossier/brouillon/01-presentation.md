# Présentation du projet

## Contexte et origine du projet

**Le cadre**

Gamebase est un projet personnel, que j'ai conçu et réalisé seul dans le cadre de ma formation de Concepteur développeur d'applications. Le sujet a été validé avec mon formateur : il devait me permettre de mettre en œuvre l'ensemble des compétences du titre, de l'analyse du besoin jusqu'à la préparation de la mise en production.

**L'origine du projet**

Je joue régulièrement aux jeux de type « gacha », dans lesquels on collectionne des personnages et des équipements. Pour ces jeux, les joueurs consultent beaucoup de sites de guides, comme Prydwen, pour connaître les statistiques d'un personnage, l'effet d'une arme ou le classement des personnages. Silver Palace est un jeu encore en phase de test (bêta fermée CBT2), et les informations à son sujet sont dispersées : il n'existe pas encore de base de données claire et complète. J'ai donc voulu créer un site qui rassemble ces informations au même endroit, et qui puisse ensuite accueillir d'autres jeux.

[IMAGE : accueil-ordinateur.png — la page d'accueil de Gamebase sur ordinateur (http://localhost:5173/), avec la barre latérale, la carte de Silver Palace et Genshin Impact en « Coming soon »]

*Page d'accueil de Gamebase sur ordinateur – Chrome*

Pour Silver Palace, le site propose une page du jeu, cinq rubriques (characters, weapons, artefacts, epiphanies, catalysts) avec une liste filtrable et des fiches détaillées, et une tier list. Le jeu d'essai contient 110 fiches. Un deuxième jeu, Genshin Impact, est déjà annoncé sur l'accueil.

**Pourquoi ce projet**

J'ai choisi ce projet parce qu'il me permet de couvrir toutes les compétences du titre dans une seule application réaliste. Il demande à la fois une partie publique soignée, consultable sur ordinateur comme sur téléphone, des comptes utilisateurs sécurisés, un espace d'administration, et deux bases de données complémentaires : PostgreSQL pour les données communes à tous les jeux, et MongoDB pour les détails propres à chaque jeu. Il se prête aussi à une vraie préparation de la mise en production, avec Docker, des sauvegardes et une intégration continue. Enfin, c'est un sujet qui me passionne, ce qui m'a aidé à rester motivé sur un projet mené seul.

**Mon rôle**

Comme je travaillais seul, j'ai tenu tous les rôles du projet :

- le client, qui exprime le besoin, fixe le périmètre et valide le résultat ;
- le concepteur, qui réalise la maquette, le modèle de données et l'architecture ;
- le développeur, côté front-end (React) et côté back-end (Java, Spring Boot) ;
- la personne chargée de l'exploitation, qui prépare le déploiement, les sauvegardes et la maintenance.

**Le commanditaire et la validation**

Comme il s'agit d'un projet personnel, j'en suis moi-même le commanditaire : c'est moi qui ai exprimé le besoin et fixé le périmètre de la première version. Pour valider mon travail de façon objective, je me suis appuyé sur des critères écrits à l'avance dans le plan de chaque étape : les tests automatiques au vert, la vérification dans le navigateur, et la conformité à la maquette. Mon formateur a validé le sujet et m'a aidé à valider mes diagrammes avant le développement.

## Objectifs et public ciblé

**Les objectifs**

L'objectif est de livrer une première version complète et sécurisée du site, prête à être mise en production :

- **pour les joueurs** : trouver vite, au même endroit, sur ordinateur comme sur téléphone, les informations utiles sur un jeu ;
- **pour l'administrateur** : ajouter et corriger le contenu depuis le site, avec une trace de chaque modification ;
- **pour la suite** : ajouter un nouveau jeu en ajoutant des données, sans modifier le code ;
- **pour la mise en production** : une application testée, conteneurisée, avec une procédure de déploiement et des sauvegardes vérifiées.

Le code a été gelé le 30/11/2026 sur la version `v1.0.0`, qui sert de base à tout ce dossier.

**Le public ciblé (personas)**

Le site s'adresse d'abord aux joueurs de Silver Palace qui lisent l'anglais. Comme le jeu est encore en bêta fermée, je n'ai pas de données chiffrées sur son public. J'ai donc construit trois personas : des profils fictifs, établis à partir de mon expérience de joueur, qui représentent chacun un type d'utilisateur du site et m'ont servi à faire mes choix de conception.

| | Léo, le joueur pressé | Sarah, la joueuse investie | Admin, le contributeur |
|---|---|---|---|
| Type d'utilisateur | Visiteur, sans compte | Utilisatrice inscrite (rôle USER) | Administrateur (rôle ADMIN) |
| Profil | 19 ans, étudiant, joue dans les transports | 27 ans, joue tous les jours et suit chaque mise à jour | Joueur expérimenté, chargé du contenu du site |
| Appareil principal | Téléphone | Ordinateur et téléphone | Ordinateur |
| Ce qu'il cherche | Une réponse rapide : l'effet d'une arme, le classement d'un personnage | Comparer les personnages, préparer ses équipes, suivre ses fiches préférées | Ajouter une nouvelle fiche ou corriger une erreur, sans toucher au code |
| Ses frustrations | Les sites lents, les pages trop longues, la publicité | Les informations dispersées sur plusieurs sites, pas à jour | Devoir modifier la base de données à la main |
| Ce que le site lui apporte | Un affichage pensé pour le mobile, une recherche et des filtres dans chaque liste, des pages légères | La tier list, les fiches détaillées et les favoris | Un espace d'administration avec formulaire, contrôle des erreurs et journal des modifications |

Ces personas ont guidé plusieurs choix : l'affichage pensé d'abord pour le téléphone et la performance des pages (Léo), les favoris et les fiches détaillées (Sarah), et l'espace d'administration (le contributeur).

## Expression des besoins

**Besoins fonctionnels**

| Utilisateur | Besoins |
|---|---|
| **Visiteur** | voir les jeux sur l'accueil ; ouvrir la page d'un jeu et le dernier personnage sorti (« Latest character ») ; parcourir une rubrique avec une recherche et des filtres (rareté, élément, rôle) ; ouvrir une fiche détaillée (statistiques, effets, compétences) ; consulter la tier list ; créer un compte |
| **Utilisateur inscrit** (USER) | se connecter et se déconnecter ; ajouter ou retirer une fiche de ses favoris et les retrouver rangés par jeu ; changer son mot de passe ; supprimer son compte |
| **Administrateur** (ADMIN) | voir les fiches d'une rubrique dans un tableau ; créer, modifier et supprimer une fiche, y compris son contenu détaillé ; consulter le journal des modifications ; vérifier la cohérence entre les deux bases |

**Besoins non fonctionnels**

| Besoin | Ce qui est attendu |
|---|---|
| Responsive | aussi confortable sur téléphone que sur ordinateur ; sous 792 px, la barre latérale devient un menu « burger » plein écran |
| Performance | des pages rapides, même sur un téléphone ; mesurées avec Lighthouse (partie 2.3) |
| Accessibilité | utilisable au clavier et avec un lecteur d'écran, d'après les WCAG 2.2 et le RGAA 4.1 |
| Sécurité | mots de passe protégés, données vérifiées par le serveur, espace admin réservé au rôle ADMIN (partie 5) |
| RGPD | données minimales, information claire, suppression du compte, durées de conservation limitées |
| Évolutivité | un nouveau jeu s'ajoute par des données, sans modifier le code |

**Périmètre de la version 1.0.0, et ce qui est reporté**

La V1 contient les pages publiques de Silver Palace (accueil, page du jeu, 5 listes, 4 modèles de fiches, tier list, page Guides en « Coming soon », page 404), les comptes par email et mot de passe, les favoris, les pages légales, l'espace d'administration des fiches, et toute la préparation de la mise en production.

Sont reportés à une version suivante : la connexion avec Discord et les emails (mot de passe oublié), la version française, le contenu des guides, la gestion des jeux et des catégories depuis l'espace admin, l'analyse SonarCloud, et la mise en ligne elle-même (partie 7.3).

## Contraintes et livrables

**Contraintes techniques.** Le back-end est développé en Java 21 avec Spring Boot, et le front-end en React avec Vite. Les données sont réparties entre deux bases : PostgreSQL pour les données structurées et communes à tous les jeux (jeux, catégories, fiches, comptes), et MongoDB pour le détail des fiches, dont la forme change d'un jeu à l'autre. L'ensemble tourne dans des conteneurs Docker, et chaque modification du code est vérifiée par une intégration continue sur GitHub Actions. J'ai fait ces choix moi-même, en accord avec ce qui est attendu dans ma formation : PostgreSQL et Docker y sont utilisés, et Java avec React forment une combinaison courante en entreprise.

**Contraintes de design.** Le site doit suivre la maquette que j'ai réalisée et validée avant de commencer le développement : la police Inter Tight, un fond très sombre (#0C0D10), une seule couleur d'accent, l'orange #FF6B2C, et une barre latérale à gauche, qui devient un menu burger sur les écrans de moins de 792 pixels.

**Contraintes de sécurité.** Les mots de passe sont stockés hashés avec BCrypt, jamais en clair. Toutes les données reçues sont vérifiées par le serveur, et aucune requête SQL n'est construite en collant du texte saisi par l'utilisateur, ce qui empêche les injections. Les fonctions d'administration sont réservées aux comptes qui ont le rôle ADMIN, et aucun secret (mot de passe, clé) n'est enregistré dans Git.

**Contraintes liées au RGPD.** Le site ne collecte que les données strictement nécessaires : un email, un pseudo et un mot de passe. Une page Privacy Policy explique leur usage. L'utilisateur peut supprimer son compte à tout moment, et les données ont des durées de conservation limitées, par exemple un an pour le journal des actions de l'administrateur.

**Langue, délais et budget.** L'interface est en anglais pour cette première version. Le calendrier est fixé par l'examen : le code a été gelé le 30/11/2026, le dossier est à rendre le 11/12/2026, et l'examen a lieu le 14/12/2026. Comme il s'agit d'un projet personnel, je finance moi-même son hébergement : le nom de domaine gamebase.me est déjà acquis chez OVHcloud, et le serveur visé est un VPS d'entrée de gamme, à environ 4,57 € TTC par mois.

**Livrables attendus.** Le projet doit livrer trois éléments :

- l'application : le back-end (une API REST), le front-end (le site React), et la configuration Docker de développement et de production ;
- le dépôt Git, avec son historique, ses tags d'étape et son intégration continue ;
- la documentation : le README.md pour lancer le projet, docs/deploiement.md pour la mise en production, docs/admin.md pour la gestion des comptes administrateurs, ainsi que docs/plan-de-tests.md et docs/securite.md.
