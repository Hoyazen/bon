# Textes déjà validés (à reprendre tels quels, en les adaptant seulement au nouveau sommaire)

## Contexte du projet

**Le cadre**

Gamebase est un projet personnel, que j'ai conçu et réalisé seul dans le cadre de ma formation de Concepteur développeur d'applications. Le sujet a été validé avec mon formateur : il devait me permettre de mettre en œuvre l'ensemble des compétences du titre, de l'analyse du besoin jusqu'à la préparation de la mise en production.

**L'origine du projet**

Je joue régulièrement aux jeux de type « gacha », dans lesquels on collectionne des personnages et des équipements. Pour ces jeux, les joueurs consultent beaucoup de sites de guides, comme Prydwen, pour connaître les statistiques d'un personnage, l'effet d'une arme ou le classement des personnages. Silver Palace est un jeu encore en phase de test (bêta fermée CBT2), et les informations à son sujet sont dispersées : il n'existe pas encore de base de données claire et complète. J'ai donc voulu créer un site qui rassemble ces informations au même endroit, et qui puisse ensuite accueillir d'autres jeux.

**Mon rôle**

Comme je travaillais seul, j'ai tenu tous les rôles du projet :
- le client, qui exprime le besoin, fixe le périmètre et valide le résultat ;
- le concepteur, qui réalise la maquette, le modèle de données et l'architecture ;
- le développeur, côté front-end (React) et côté back-end (Java, Spring Boot) ;
- la personne chargée de l'exploitation, qui prépare le déploiement, les sauvegardes et la maintenance.

**Une organisation adaptée au travail en autonomie**

Sans équipe pour relire mon travail, j'ai mis en place un cadre pour rester rigoureux :
- le projet est découpé en cinq étapes, chacune elle-même découpée en sous-étapes ;
- avant chaque étape, j'écris un plan qui fixe le périmètre, les choix à faire et les critères de fin. Je ne code qu'une fois ce plan validé ;
- une étape n'est terminée que lorsque tous les tests passent et que le résultat a été vérifié dans le navigateur, sur ordinateur et sur téléphone ;
- chaque étape se termine par un bilan dans mon journal de bord et par un tag Git, qui permet de retrouver l'état exact du projet à ce moment-là ;
- le suivi des tâches se fait sur un tableau Trello.

**Les échanges**

Mon formateur a validé le sujet et le périmètre du projet. Pendant la phase de conception, il m'a surtout aidé à valider mes diagrammes (modèle de données et diagrammes UML) : ses retours m'ont permis de vérifier que je partais dans la bonne direction avant de m'engager dans le développement.

## Pourquoi ce projet

J'ai choisi ce projet parce qu'il me permet de couvrir toutes les compétences du titre dans une seule application réaliste. Il demande à la fois une partie publique soignée, consultable sur ordinateur comme sur téléphone, des comptes utilisateurs sécurisés, un espace d'administration, et deux bases de données complémentaires : PostgreSQL pour les données communes à tous les jeux, et MongoDB pour les détails propres à chaque jeu. Il se prête aussi à une vraie préparation de la mise en production, avec Docker, des sauvegardes et une intégration continue. Enfin, c'est un sujet qui me passionne, ce qui m'a aidé à rester motivé sur un projet mené seul.

## Le commanditaire et la validation

Comme il s'agit d'un projet personnel, j'en suis moi-même le commanditaire : c'est moi qui ai exprimé le besoin et fixé le périmètre de la première version. Pour valider mon travail de façon objective, je me suis appuyé sur des critères écrits à l'avance dans le plan de chaque étape : les tests automatiques au vert, la vérification dans le navigateur, et la conformité à la maquette. Mon formateur a validé le sujet et m'a aidé à valider mes diagrammes avant le développement.

## Public ciblé (personas)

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

## Contraintes et exigences

**Contraintes techniques.** Le back-end est développé en Java 21 avec Spring Boot, et le front-end en React avec Vite. Les données sont réparties entre deux bases : PostgreSQL pour les données structurées et communes à tous les jeux (jeux, catégories, fiches, comptes), et MongoDB pour le détail des fiches, dont la forme change d'un jeu à l'autre. L'ensemble tourne dans des conteneurs Docker, et chaque modification du code est vérifiée par une intégration continue sur GitHub Actions. J'ai fait ces choix moi-même, en accord avec ce qui est attendu dans ma formation : PostgreSQL et Docker y sont utilisés, et Java avec React forment une combinaison courante en entreprise.

**Contraintes de design.** Le site doit suivre la maquette que j'ai réalisée et validée avant de commencer le développement : la police Inter Tight, un fond très sombre (#0C0D10), une seule couleur d'accent, l'orange #FF6B2C, et une barre latérale à gauche, qui devient un menu burger sur les écrans de moins de 792 pixels.

**Contraintes de sécurité.** Les mots de passe sont stockés hashés avec BCrypt, jamais en clair. Toutes les données reçues sont vérifiées par le serveur, et aucune requête SQL n'est construite en collant du texte saisi par l'utilisateur, ce qui empêche les injections. Les fonctions d'administration sont réservées aux comptes qui ont le rôle ADMIN, et aucun secret (mot de passe, clé) n'est enregistré dans Git.

**Contraintes liées au RGPD.** Le site ne collecte que les données strictement nécessaires : un email, un pseudo et un mot de passe. Une page Privacy Policy explique leur usage. L'utilisateur peut supprimer son compte à tout moment, et les données ont des durées de conservation limitées, par exemple un an pour le journal des actions de l'administrateur.

**Langue, délais et budget.** L'interface est en anglais pour cette première version. Le calendrier est fixé par l'examen : le code a été gelé le 30/11/2026, le dossier est à rendre le 11/12/2026, et l'examen a lieu le 14/12/2026. Comme il s'agit d'un projet personnel, je finance moi-même son hébergement : le nom de domaine gamebase.me est déjà acquis chez OVHcloud, et le serveur visé est un VPS d'entrée de gamme, à environ 4,57 € TTC par mois.

**Livrables attendus.** Le projet doit livrer trois éléments :
- l'application : le back-end (une API REST), le front-end (le site React), et la configuration Docker de développement et de production ;
- le dépôt Git, avec son historique, ses tags d'étape et son intégration continue ;
- la documentation : le README.md pour lancer le projet, docs/deploiement.md pour la mise en production, docs/admin.md pour la gestion des comptes administrateurs, ainsi que docs/plan-de-tests.md et docs/securite.md.

## Mes objectifs de qualité

Pour garantir la qualité du projet sans équipe pour relire mon travail, je me suis fixé des objectifs précis, et un moyen de vérifier chacun d'eux.

**Des tests pour chaque fonctionnalité.** Aucune fonctionnalité n'est considérée comme terminée sans ses tests. Chacune est couverte par des tests unitaires de ses services et par des tests d'intégration. Pour chaque fonctionnalité protégée, j'ai aussi écrit au moins un test qui vérifie qu'un accès non autorisé est bien refusé, avec une erreur 401 ou 403.

**Une sécurité vérifiée et documentée.** Un test de sécurité n'a de valeur que s'il est capable d'échouer. Pour m'en assurer, j'ai retiré une fois chaque protection importante, vérifié que son test échouait bien, puis remis la protection en place. Chaque protection est également documentée par une ligne dans docs/securite.md, qui précise la faille visée, avec sa référence dans le classement OWASP.

**Un code lisible et surveillé en continu.** Côté front-end, l'outil ESLint vérifie le code et ne doit signaler aucune erreur. Côté back-end, je respecte la séparation en couches : controller, puis service, puis repository. Pour que rien ne casse sans que je le voie, l'intégration continue sur GitHub Actions relance tous les tests à chaque envoi de code. Les dépendances restent à jour grâce à Dependabot, qui propose automatiquement les mises à jour, et à npm audit, qui signale dans la CI les dépendances qui ont des failles connues.

**Un site rapide et accessible.** J'ai mesuré la performance avec des audits Lighthouse, avant et après mes corrections. Pour l'accessibilité, j'ai suivi les critères des référentiels WCAG 2.2 et RGAA 4.1, page par page.
