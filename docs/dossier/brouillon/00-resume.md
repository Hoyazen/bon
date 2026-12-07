# Résumé / Summary {-}

## Résumé {-}

Gamebase (gamebase.me) est un site d'informations sur les jeux vidéo, que j'ai conçu et réalisé seul, comme projet personnel, pendant ma formation de Concepteur développeur d'applications. Pour chaque jeu, il rassemble les fiches des personnages, des armes et des autres objets, ainsi qu'une tier list, le classement des personnages. Le premier jeu couvert est Silver Palace, un jeu encore en bêta fermée dont les informations sont dispersées. Le site est en anglais dans cette première version.

L'application est organisée en couches. Le front-end est écrit en React, d'après une maquette que j'ai validée avant de coder. Le back-end est une API REST en Java 21 avec Spring Boot. Les données sont réparties entre deux bases : PostgreSQL pour les données communes à tous les jeux, et MongoDB pour le détail des fiches, dont la forme change d'un jeu à l'autre. Les visiteurs consultent le contenu, les utilisateurs inscrits gardent des fiches en favoris, et un espace d'administration permet de créer, modifier et supprimer les fiches, avec un journal des modifications.

La sécurité suit l'OWASP Top 10 : mots de passe hashés avec BCrypt, jeton JWT dans un cookie HttpOnly, protection CSRF, limite des tentatives de connexion et contrôle des rôles. Le projet compte 237 tests back et 242 tests front, relancés à chaque envoi de code par une intégration continue sur GitHub Actions. L'application est conteneurisée avec Docker et prête à être mise en production. La mise en ligne est reportée, faute de serveur disponible au bon prix.

## Summary {-}

Gamebase (gamebase.me) is a video game information website that I designed and built on my own, as a personal project, during my Application Designer and Developer training. For each game, it gathers the pages of the characters, weapons and other items, as well as a tier list, which ranks the characters. The first game covered is Silver Palace, a game still in closed beta whose information is scattered. The website is in English in this first version.

The application is organised in layers. The front end is written in React, based on a mock-up that I approved before coding. The back end is a REST API in Java 21 with Spring Boot. The data is split between two databases: PostgreSQL for the data shared by all games, and MongoDB for the details of each entry, whose structure changes from one game to another. Visitors browse the content, registered users keep entries as favourites, and an administration area allows entries to be created, edited and deleted, with a log of every change.

Security follows the OWASP Top 10: passwords hashed with BCrypt, a JWT stored in an HttpOnly cookie, CSRF protection, a limit on login attempts and role checks. The project has 237 back-end tests and 242 front-end tests, run again on every push by continuous integration on GitHub Actions. The application is containerised with Docker and ready for production. Going live has been postponed, because no server was available at the right price.
