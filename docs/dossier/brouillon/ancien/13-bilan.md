# Bilan et perspectives

## Ce qui est livré

La version `v1.0.0` (30/11/2026) contient :
- un site React construit d'après la maquette, responsive et accessible : accueil, page du jeu, 5 listes, 4 modèles de fiches, tier list, connexion, compte, favoris, pages légales, page 404 ;
- une API Spring Boot en couches, avec deux bases : PostgreSQL (11 migrations Flyway) et MongoDB ;
- des comptes sécurisés : BCrypt, JWT en cookie `HttpOnly`, CSRF, limite des tentatives, révocation des tokens ;
- un espace d'administration des fiches, avec journal des modifications et contrôle de cohérence entre les deux bases ;
- **237 tests back et 242 tests front**, une intégration continue sur GitHub Actions et Dependabot ;
- une pile de production complète (4 conteneurs, HTTPS, en-têtes de sécurité), des sauvegardes et une restauration testées, et une procédure de déploiement documentée.

## Ce que j'ai appris

- **Écrire un plan avant de coder**, et le faire valider, m'a évité de revenir sur des choix importants. Par exemple, j'ai repéré qu'un slug n'est unique que dans sa catégorie en relisant le modèle, avant d'écrire le SQL.
- **Une règle simple, décidée tôt** (« des données, pas du code »), guide toutes les pages suivantes.
- **Un test doit pouvoir échouer.** Retirer une protection pour voir son test échouer m'a montré plusieurs fois qu'un test ne vérifiait pas ce que je croyais.
- **Mesurer avant de corriger** : deux problèmes signalés par Lighthouse n'en étaient pas, et un test instable ne venait pas de la cause que je supposais.
- **Lire le code d'un framework** quand son comportement surprend : c'est ainsi que j'ai trouvé que le support JWT désactivait la protection CSRF.
- **Gérer un aléa** : face à la pénurie de serveurs, prendre une décision argumentée et prévoir une solution de repli.

[À COMPLÉTER : ce que le stage m'a apporté personnellement (autonomie, travail en équipe, méthode), et les difficultés que j'ai rencontrées en dehors du code.]

## Les perspectives

- **Mettre le site en ligne** dès qu'un serveur est disponible, en suivant `docs/deploiement.md`, puis faire la recette en production (SSL Labs, en-têtes, Lighthouse).
- **Mesurer la qualité** : couverture des tests (JaCoCo, Vitest) et analyse SonarCloud.
- **Compléter les comptes** : connexion avec Discord, emails (mot de passe oublié, confirmation de l'adresse).
- **Traduire le site en français** : les textes du contenu sont déjà prévus pour plusieurs langues.
- **Enrichir l'espace admin** : modifier les jeux, les catégories et les tier lists, envoyer des images.
- **Ajouter du contenu** : les guides, le vrai classement de la tier list, et un deuxième jeu.
