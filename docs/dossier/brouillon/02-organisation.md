# Organisation du travail

## Méthode et planning

**Une organisation adaptée au travail en autonomie**

Sans équipe pour relire mon travail, j'ai mis en place un cadre pour rester rigoureux :

- le projet est découpé en cinq étapes, chacune elle-même découpée en sous-étapes ;
- avant chaque étape, j'écris un plan qui fixe le périmètre, les choix à faire et les critères de fin. Je ne code qu'une fois ce plan validé ;
- une étape n'est terminée que lorsque tous les tests passent et que le résultat a été vérifié dans le navigateur, sur ordinateur et sur téléphone ;
- chaque étape se termine par un bilan dans mon journal de bord et par un tag Git, qui permet de retrouver l'état exact du projet à ce moment-là ;
- le suivi des tâches se fait sur un tableau Trello.

Mon formateur a validé le sujet et le périmètre du projet. Pendant la phase de conception, il m'a surtout aidé à valider mes diagrammes (modèle de données et diagrammes UML) : ses retours m'ont permis de vérifier que je partais dans la bonne direction avant de m'engager dans le développement.

[IMAGE : trello.png — le tableau Trello du projet, avec ses colonnes et les cartes des étapes]

*Suivi des tâches du projet – Trello*

**Les plans d'étape**

Chaque plan (`docs/plan-etape-2.md` à `docs/plan-etape-5.md`) contient le périmètre, les décisions et leurs raisons, le découpage en sous-étapes (3a à 3d, 4a à 4e, 5a à 5f), les questions à trancher avant de coder et les règles de fin. Une case est cochée quand la sous-étape est terminée et vérifiée.

[IMAGE : plan-etape.png — le fichier docs/plan-etape-4.md ouvert dans VS Code, sur la partie « Découpage en sous-étapes » avec les cases cochées 4a à 4e]

*Plan de l'étape 4 et ses sous-étapes cochées – VS Code*

**Le planning réel**

Le développement a suivi la phase de conception (besoins, maquette, diagrammes). Les dates ci-dessous viennent de l'historique Git et des tags posés en fin d'étape.

| Étape | Contenu | Dates (Git) | Tag | Commits |
|---|---|---|---|---|
| 1 | bases Docker, squelette Spring Boot, Flyway, API de lecture | 25/11/2026 | — | 8 |
| 2 | front React d'après la maquette, performance | 25/11 au 26/11/2026 | `etape-2` | 31 |
| 3 | comptes, favoris, RGPD | 26/11 au 27/11/2026 | `etape-3` | 6 |
| 4 | espace d'administration | 27/11 au 30/11/2026 | `etape-4` | 6 |
| 5 | intégration continue, Docker de production, documentation | 30/11/2026 | `v1.0.0` | 9 |

Le dépôt compte 60 commits, dont 2 proposés par Dependabot. Chaque commit correspond à une petite étape, avec un message en français.

[IMAGE : git-log-tags.png — le terminal Git Bash après la commande git log --oneline --decorate -15, où l'on voit les messages en français et les tags etape-4 et v1.0.0]

*Historique des commits et tags d'étape – Git Bash*

**Le journal de bord**

À la fin de chaque étape, j'écris un bilan dans `docs/journal.md` : ce qui a été fait, les choix et leurs raisons, les difficultés et ce que j'en retiens. Ce journal m'a servi à écrire ce dossier.

## Outils et environnement de travail

**La stack technique**

| Partie | Outils |
|---|---|
| Back-end | Java 21, Spring Boot 4.2, Maven (Maven Wrapper), Spring Web, Spring Data JPA, Spring Data MongoDB, Spring Security, Bean Validation |
| Bases de données | PostgreSQL 17, tables créées par Flyway ; MongoDB 8 |
| Front-end | React, Vite, React Router, CSS simple |
| Tests | JUnit 5, Mockito (back) ; Vitest, React Testing Library (front) ; ESLint |
| Conteneurs et production | Docker, Docker Compose, Caddy |
| Intégration continue | GitHub Actions, Dependabot |

J'ai choisi Spring Boot 4.2 plutôt que 3.5, car la branche 3.5 ne recevait plus de correctifs de sécurité gratuits. Le projet n'en était qu'au squelette : la migration ne coûtait presque rien à ce moment-là.

**Les outils**

| Outil | Usage |
|---|---|
| VS Code | éditeur de code, pour le back comme pour le front |
| Git Bash | terminal de toutes les commandes du projet (`./mvnw`, `npm`, `docker compose`) |
| Docker Desktop | bases PostgreSQL et MongoDB de développement et de test, pile de production |
| DBeaver | lecture et tests de la base PostgreSQL |
| MongoDB Compass | lecture et tests de la base MongoDB |
| Looping | MCD et MLD (méthode Merise) |
| UMLet | diagrammes UML (cas d'utilisation, séquences, enchaînement des pages) |
| Un outil de maquettage en ligne | maquette du site, une page par écran |
| Trello, Git et GitHub | suivi des tâches, versions, intégration continue |
| Chrome et Lighthouse | vérification des pages, mode téléphone, audits de performance |

[IMAGE : vscode-projet.png — VS Code ouvert sur le projet : l'arborescence backend/ et frontend/ à gauche, un fichier Java ouvert, et le terminal Git Bash en bas]

*Le projet ouvert dans l'éditeur – VS Code*

**La configuration de l'environnement**

Le fichier `docker-compose.yml` lance PostgreSQL et MongoDB pour le développement, et deux autres conteneurs pour les tests, avec des données en mémoire. Les identifiants des bases et la clé du JWT sont dans un fichier `.env`, jamais commité : seul `.env.example`, sans vrai secret, est dans Git. Le Maven Wrapper télécharge la bonne version de Maven, pour que le projet se construise de la même façon partout. Les profils Spring séparent les usages : `dev` charge le jeu d'essai, `test` utilise les bases de test, `prod` sert en production. En développement, le serveur Vite transmet les appels `/api` au back : le navigateur ne voit qu'une seule origine.

[IMAGE : docker-desktop.png — Docker Desktop, onglet Containers, avec les conteneurs postgres et mongo du projet gamebase en marche (et postgres-test, mongo-test si lancés)]

*Les bases de développement lancées dans Docker – Docker Desktop*

## Objectifs de qualité

Pour garantir la qualité du projet sans équipe pour relire mon travail, je me suis fixé des objectifs précis, et un moyen de vérifier chacun d'eux.

**Des tests pour chaque fonctionnalité.** Aucune fonctionnalité n'est considérée comme terminée sans ses tests. Chacune est couverte par des tests unitaires de ses services et par des tests d'intégration. Pour chaque fonctionnalité protégée, j'ai aussi écrit au moins un test qui vérifie qu'un accès non autorisé est bien refusé, avec une erreur 401 ou 403.

**Une sécurité vérifiée et documentée.** Un test de sécurité n'a de valeur que s'il est capable d'échouer. Pour m'en assurer, j'ai retiré une fois chaque protection importante, vérifié que son test échouait bien, puis remis la protection en place. Chaque protection est également documentée par une ligne dans docs/securite.md, qui précise la faille visée, avec sa référence dans le classement OWASP.

**Un code lisible et surveillé en continu.** Côté front-end, l'outil ESLint vérifie le code et ne doit signaler aucune erreur. Côté back-end, je respecte la séparation en couches : controller, puis service, puis repository. Pour que rien ne casse sans que je le voie, l'intégration continue sur GitHub Actions relance tous les tests à chaque envoi de code. Les dépendances restent à jour grâce à Dependabot, qui propose automatiquement les mises à jour, et à npm audit, qui signale dans la CI les dépendances qui ont des failles connues.

**Un site rapide et accessible.** J'ai mesuré la performance avec des audits Lighthouse, avant et après mes corrections. Pour l'accessibilité, j'ai suivi les critères des référentiels WCAG 2.2 et RGAA 4.1, page par page.

| Page (profil mobile) | Performance avant | Après corrections | Audit final |
|---|---|---|---|
| Accueil | 77 | 77 | 84 |
| Personnages | 72 | 86 | 93 |
| Tier list | 48 | 81 | 86 |
| Epiphanies | 46 | 89 | 94 |
| Page du jeu | — | — | 91 |

Les corrections principales : des versions réduites des images (`srcset`), la place du contenu réservée pour que la page ne « saute » plus, la police hébergée par le site au lieu de Google Fonts, et un fichier JavaScript par page (`React.lazy`). Dans l'audit final, l'accessibilité, les bonnes pratiques et le SEO sont à 100 sur les 5 pages mesurées.

[IMAGE : lighthouse-final.png — le rapport Lighthouse final de la page tier list (docs/audits/final/), avec les quatre scores en haut]

*Audit final de la page tier list – Lighthouse (Chrome)*
