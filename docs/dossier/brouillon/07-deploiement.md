# Déploiement et démarche DevOps

## Conteneurisation et architecture de production

En production, Gamebase tourne dans 4 conteneurs Docker : Caddy, le back, PostgreSQL et MongoDB. Seul Caddy est joignable depuis Internet. Il sert les fichiers du front, transmet les appels `/api` au back et gère le HTTPS.

Le fichier `docker-compose.prod.yml` décrit ces conteneurs. Toutes les valeurs qui changent d'un serveur à l'autre viennent de `.env.prod`, jamais commité ; si une variable manque, Docker refuse de démarrer au lieu de lancer le site avec un mot de passe vide. Seul Caddy publie des ports : Docker ouvre un port publié avant le pare-feu du serveur, donc un port sur une base l'ouvrirait sur Internet.

L'image du back est construite en deux étapes : la première compile le `.jar` avec le JDK et Maven, la seconde part d'une image qui n'a que le JRE. Le JDK, Maven et le code source n'arrivent donc jamais sur le serveur, l'image contient moins de programmes, donc moins de failles possibles, et l'application tourne avec un utilisateur sans droits, pas en root. L'image du front suit la même idée : Node construit le site, puis l'image finale Caddy sert les fichiers.

Le fichier Compose de production ajoute des healthchecks (le back attend les bases, Caddy attend le back), une limite de mémoire, et des logs supprimés après 6 mois au plus. La pile complète tourne sur mon PC, à l'identique de ce qui tournerait sur le serveur : seuls changent l'adresse (`localhost`) et le certificat.

[IMAGE : prod-locale.png — Git Bash : la commande docker compose -f docker-compose.prod.yml --env-file .env.prod ps avec les 4 conteneurs healthy et seul caddy avec les ports 80 et 443, et si possible le site ouvert sur https://localhost]

*Pile de production lancée sur mon PC – Git Bash et Chrome*

## Intégration continue

GitHub Actions lance à chaque envoi de code trois jobs, sur une machine neuve :

| Job | Étapes |
|---|---|
| `backend` | bases PostgreSQL et MongoDB de service, Java 21, clé JWT générée au vol, tous les tests et le build |
| `frontend` | installation, ESLint, `npm audit` des dépendances livrées, tests Vitest, build de production |
| `docker` | sur `main` et les pull requests, si les deux autres sont verts : construction des images et vérification de la configuration de production |

Pour le back, la commande `./mvnw verify` compile le code, lance tous les tests et construit le `.jar` : si un seul test échoue, l'exécution devient rouge. Aucun secret n'est stocké dans GitHub : la clé JWT utilisée par les tests est générée à chaque exécution, puis disparaît avec la machine.

[IMAGE : ci-verte.png — GitHub, onglet Actions : une exécution verte du workflow CI avec les trois jobs backend, frontend et docker]

*Intégration continue au vert – GitHub Actions*

J'ai vérifié que la CI sert à quelque chose : sur une branche avec un test qui échoue exprès, elle devient rouge. Dependabot surveille les dépendances Maven, npm, les actions GitHub et les images Docker : les mises à jour de sécurité arrivent dès qu'une faille est publiée, les autres une fois par mois. Chaque proposition passe par la CI avant d'être fusionnée ; deux ont déjà été fusionnées.

[IMAGE : dependabot.png — GitHub, onglet Pull requests (filtre fermées) : les deux pull requests de Dependabot fusionnées (#1 apache-maven, #2 groupe npm-mineures)]

*Mises à jour proposées par Dependabot – GitHub*

## Procédure de déploiement et sauvegardes

**La procédure écrite**

`docs/deploiement.md` décrit toute la mise en production, commande par commande, pour un serveur Debian 13 : préparer le serveur (SSH par clé seulement, pare-feu, mises à jour automatiques, Docker), préparer le code (tag de la version, fichier `.env.prod`), mettre en ligne (DNS, premier déploiement, données de départ, premier compte ADMIN), puis exploiter (sauvegardes, mises à jour, retour arrière, entretien mensuel). Le déploiement se lance à la main avec `deploy/deploy.sh`, qui déploie toujours un tag Git, jamais l'état de la branche : on sait exactement quelle version tourne, et on peut revenir à la précédente.

Le script sauvegarde d'abord les bases (sauf au premier déploiement, où elles n'existent pas encore), passe le code sur le tag demandé, reconstruit les images avec les dernières images de base, qui contiennent les correctifs de sécurité, puis redémarre les conteneurs et attend qu'ils soient tous en bonne santé (`--wait`). Il refuse de continuer si le tag est inconnu, s'il est lancé en root, ou si `.env.prod` est lisible par d'autres utilisateurs, et affiche la commande de retour arrière en cas d'échec. Je l'ai testé dans un conteneur Debian 13 sur 6 cas d'erreur, ce qui a permis de corriger deux défauts.

**Les sauvegardes et la restauration**

`deploy/backup.sh` lance `pg_dump` et `mongodump` dans les conteneurs : rien à installer sur le serveur, aucun port de base à ouvrir. Les fichiers ne sont lisibles que par leur propriétaire, car ils contiennent des données personnelles, et sont supprimés après 14 jours. `deploy/restore.sh` demande de taper `RESTAURER` pour confirmer, et restaure PostgreSQL en une seule transaction. J'ai testé la restauration sur la pile de production de mon PC : sauvegarde, suppression des volumes, puis restauration. Les nombres étaient identiques avant et après (1 compte, 110 fiches, 1 favori, 21 documents MongoDB). Ce test a aussi trouvé un vrai problème : le chargement des données de départ échouait au démarrage, et aurait échoué de la même façon le jour de la mise en ligne.

**La mise en ligne reportée**

Il me fallait un VPS dans l'Union européenne, avec 4 Go de mémoire, 2 processeurs et 40 Go de disque. J'avais choisi l'offre VPS-1 d'OVHcloud, chez qui le nom de domaine était déjà enregistré. En 2026, le prix de la mémoire vive a fortement augmenté, et le 30/11/2026, le configurateur d'OVHcloud n'avait plus aucune localisation disponible en Europe pour cette offre. Après avoir comparé trois hébergeurs, j'ai décidé de ne pas payer trois à quatre fois plus cher pour quelques jours en ligne avant l'examen : tout ce qui concerne la production est déjà prêt et testé sur ma machine, et un plan B (Scaleway) est décrit dans la procédure.

![](../../preuves/vps-non-disponible.png){width=14cm}

*Aucune localisation disponible en Europe pour le VPS-1, le 30/11/2026 – site d'OVHcloud*
