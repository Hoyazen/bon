# Liste des compétences mises en œuvre

Mon projet, Gamebase, couvre les trois activités types du titre Concepteur développeur d'applications. Le tableau suivant indique, pour chaque compétence, ce qui la montre dans le projet et la partie du dossier où je la présente.

| Compétence du référentiel | Ce qui la montre dans Gamebase | Parties |
|---|---|---|
| **Activité type 1 : développer une application sécurisée** | | |
| Installer et configurer son environnement de travail en fonction du projet | Docker Compose pour les bases de développement et de test, Maven Wrapper, fichier `.env`, proxy de Vite, ESLint, profils Spring (`dev`, `test`, `seed`, `prod`) | 6, 11, 12 |
| Développer des interfaces utilisateur | pages React construites d'après la maquette, composants communs, responsive, accessibilité, formulaires avec vérification avant l'envoi | 5, 7, 10, annexes A et B |
| Développer des composants métier | services Spring : fiches et listes, comptes (BCrypt, JWT, limite des tentatives), favoris, espace admin (verrou optimiste, compensation entre les deux bases, journal, purge) | 7, 8, 10, annexe C |
| Contribuer à la gestion d'un projet informatique | feuille de route en 5 étapes, plans écrits avant de coder, Git, intégration continue, report argumenté de la mise en ligne | 2, 4, 13 |
| **Activité type 2 : concevoir et développer une application sécurisée organisée en couches** | | |
| Analyser les besoins et maquetter une application | expression des besoins, cas d'utilisation, maquette validée, enchaînement des pages, écarts justifiés | 3, 5 |
| Définir l'architecture logicielle d'une application | couches controller → service → repository, DTO, deux bases et leur rôle, « des données, pas du code », architecture de production à 4 conteneurs | 5, 6, 7 |
| Concevoir et mettre en place une base de données relationnelle | MCD, MLD, MPD, 11 migrations Flyway, contraintes nommées, index, `ON DELETE CASCADE` / `RESTRICT`, comptes à moindre privilège | 5, 10, annexes D et G |
| Développer des composants d'accès aux données SQL et NoSQL | repositories JPA (méthodes dérivées, JPQL), repository MongoDB avec projection, cohérence entre les deux bases | 7, 10, annexes D et H |
| **Activité type 3 : préparer le déploiement d'une application sécurisée** | | |
| Préparer et exécuter les plans de tests d'une application | plan de tests, 237 tests back et 242 tests front, recette manuelle, jeu d'essai | 9, 10 |
| Préparer et documenter le déploiement d'une application | images Docker, fichier Compose de production, procédure de déploiement, sauvegarde et restauration testées | 11 |
| Contribuer à la mise en production dans une démarche DevOps | GitHub Actions, Dependabot, script `deploy.sh`, démonstration sur la pile de production locale | 4, 11 |

Les compétences transversales (communiquer, travailler en équipe, se former et mettre en œuvre une démarche de veille) apparaissent dans les parties 2, 4 et 12. [À VÉRIFIER : intitulé exact des compétences transversales dans le référentiel, millésime 04.]
