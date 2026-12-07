# Conclusion

## Bilan

La version `v1.0.0`, gelée le 30/11/2026, contient tout ce que j'avais prévu pour la première version : un site React fidèle à la maquette, responsive et accessible ; une API Spring Boot en couches, avec PostgreSQL et MongoDB ; des comptes sécurisés et des favoris ; un espace d'administration avec journal et contrôle de cohérence ; 237 tests back et 242 tests front, relancés par l'intégration continue ; et une pile de production complète, avec sauvegardes et restauration testées.

Ce projet mené seul m'a appris plusieurs choses :

- écrire un plan avant de coder m'a évité de revenir sur des choix importants, comme l'unicité d'un slug dans sa catégorie, repérée en relisant le modèle avant d'écrire le SQL ;
- une règle simple décidée tôt, « des données, pas du code », a guidé toutes les pages suivantes ;
- un test doit pouvoir échouer : retirer une protection pour voir son test échouer m'a montré plusieurs fois qu'un test ne vérifiait pas ce que je croyais ;
- quand un framework surprend, il faut comprendre la cause avant de corriger, en lisant sa documentation et son code ;
- face à un aléa, comme la pénurie de serveurs, il faut prendre une décision argumentée et prévoir une solution de repli.

## Limites

- Le site n'est pas encore en ligne : la procédure de déploiement n'a pas été exécutée sur un vrai serveur.
- La couverture des tests n'est pas mesurée, et il n'y a pas de tests automatiques dans un vrai navigateur : les parcours complets sont vérifiés à la main.
- La taille du contenu `data` n'est limitée avant sa lecture qu'en production, par Caddy.
- Le site n'existe qu'en anglais, seule la connexion par email est possible, et la page Guides est vide.
- L'espace admin ne gère que les fiches : les jeux, les catégories et la tier list se modifient encore par les fichiers de données.

## Perspectives

- Mettre le site en ligne dès qu'un serveur est disponible, en suivant `docs/deploiement.md`, puis faire la recette en production.
- Mesurer la qualité du code avec la couverture des tests et une analyse SonarCloud.
- Ajouter la connexion avec Discord et les emails (mot de passe oublié, confirmation de l'adresse).
- Créer la version française : les textes du contenu sont déjà rangés pour accueillir une deuxième langue.
- Enrichir l'espace admin (jeux, catégories, tier list, envoi d'images) et le contenu (guides, deuxième jeu).
