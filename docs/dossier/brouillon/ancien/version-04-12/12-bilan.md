# Bilan et perspectives

## Résultats obtenus

La version `v1.0.0` (30/11/2026) contient :
- un site React construit d'après la maquette, responsive et accessible : accueil, page du jeu, 5 listes, 4 modèles de fiches, tier list, connexion, compte, favoris, pages légales, page 404 ;
- une API Spring Boot en couches, avec deux bases : PostgreSQL (11 migrations Flyway) et MongoDB ;
- des comptes sécurisés : BCrypt, JWT en cookie `HttpOnly`, CSRF, limite des tentatives, révocation des tokens ;
- un espace d'administration des fiches, avec journal des modifications et contrôle de cohérence entre les deux bases ;
- **237 tests back et 242 tests front**, une intégration continue sur GitHub Actions et Dependabot ;
- des scores Lighthouse de 84 à 94 en performance (profil mobile) et de 100 en accessibilité, bonnes pratiques et SEO sur les 5 pages mesurées ;
- une pile de production complète (4 conteneurs, HTTPS, en-têtes de sécurité), des sauvegardes et une restauration testées, et une procédure de déploiement documentée.

## Compétences mises en œuvre

Le tableau placé au début du dossier relie chaque compétence du référentiel aux sous-parties qui la prouvent. En résumé :
- **Activité type 1, développer une application sécurisée** : c'est la partie la plus fournie. Les interfaces suivent la maquette (partie 5), les composants métier gèrent deux bases sans transaction commune (7.3), et chaque protection est testée (partie 8).
- **Activité type 2, concevoir une application organisée en couches** : l'analyse (parties 2 et 4) a mené à une architecture en couches avec deux bases (partie 6), et à des composants d'accès aux données SQL et NoSQL (7.4, 7.5).
- **Activité type 3, préparer le déploiement** : les tests (partie 9), la conteneurisation, la CI et la procédure sont prêts (partie 10). C'est la compétence la moins complète, car la mise en production réelle n'a pas eu lieu.

## Bilan personnel et professionnel

- **Écrire un plan avant de coder**, et le faire valider, m'a évité de revenir sur des choix importants. Par exemple, j'ai repéré qu'un slug n'est unique que dans sa catégorie en relisant le modèle, avant d'écrire le SQL.
- **Une règle simple, décidée tôt** (« des données, pas du code »), guide toutes les pages suivantes.
- **Un test doit pouvoir échouer.** Retirer une protection pour voir son test échouer m'a montré plusieurs fois qu'un test ne vérifiait pas ce que je croyais.
- **Mesurer avant de corriger** : deux problèmes signalés par Lighthouse n'en étaient pas, et un test instable ne venait pas de la cause que je supposais.
- **Lire le code d'un framework** quand son comportement surprend : c'est ainsi que j'ai trouvé que le support JWT désactivait la protection CSRF.
- **Gérer un aléa** : face à la pénurie de serveurs, prendre une décision argumentée et prévoir une solution de repli.

[À COMPLÉTER : ce que le stage m'a apporté personnellement (autonomie, travail en équipe, méthode), et les difficultés que j'ai rencontrées en dehors du code.]

## Limites actuelles du projet

- **Le site n'est pas en ligne** : la procédure de déploiement n'a pas été exécutée sur un vrai serveur (sous-partie 10.4).
- **La couverture des tests n'est pas mesurée** (JaCoCo, couverture Vitest, SonarCloud).
- **Pas de tests dans un vrai navigateur** (type Playwright) : les parcours complets sont vérifiés à la main.
- **L'accessibilité** suit les WCAG et le RGAA, mais n'a pas été vérifiée avec un vrai lecteur d'écran. [À VÉRIFIER]
- **La taille du contenu `data`** n'est limitée avant la lecture qu'en production, par Caddy (sous-partie 9.6).
- **Le contenu** : le classement de la tier list est un exemple, à remplacer par le vrai avant la mise en ligne, et la page Guides est vide.
- **Le site n'existe qu'en anglais**, et seule la connexion par email est possible.
- **L'espace admin** ne gère que les fiches : les jeux, les catégories et les tier lists se modifient encore par les fichiers de données.

## Perspectives d'évolution

- **Mettre le site en ligne** dès qu'un serveur est disponible, en suivant `docs/deploiement.md`, puis faire la recette en production (SSL Labs, en-têtes, Lighthouse).
- **Mesurer la qualité** : couverture des tests (JaCoCo, Vitest) et analyse SonarCloud.
- **Compléter les comptes** : connexion avec Discord, emails (mot de passe oublié, confirmation de l'adresse).
- **Créer la version française du site** : les textes du contenu sont déjà rangés de façon à pouvoir accueillir une deuxième langue.
- **Enrichir l'espace admin** : modifier les jeux, les catégories et les tier lists, envoyer des images.
- **Ajouter du contenu** : les guides, le vrai classement de la tier list, et un deuxième jeu.
