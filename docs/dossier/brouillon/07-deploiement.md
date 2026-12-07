# Déploiement et démarche DevOps

## Conteneurisation et architecture de production

En production, Gamebase tourne dans 4 conteneurs Docker : Caddy, le back, PostgreSQL et MongoDB. Seul Caddy est joignable depuis Internet. Il sert les fichiers du front, transmet les appels `/api` au back et gère le HTTPS.

[IMAGE : code-compose-prod.png — docker-compose.prod.yml, lignes 1 à 14 : le schéma des 4 conteneurs et la règle « seul Caddy publie des ports »]

*Architecture de production décrite en tête du fichier Compose – VS Code*

Lignes 3 à 5, le schéma montre le chemin d'une requête : Internet, Caddy, le back, puis les deux bases. Lignes 9 à 11, toutes les valeurs qui changent d'un serveur à l'autre viennent de `.env.prod`, jamais commité ; si une variable manque, Docker refuse de démarrer au lieu de lancer le site avec un mot de passe vide. Lignes 13 et 14, seul Caddy publie des ports : Docker ouvre un port publié avant le pare-feu du serveur, donc un port sur une base l'ouvrirait sur Internet.

[IMAGE : code-dockerfile-back.png — backend/Dockerfile, lignes 7 à 36 : les deux étapes de l'image du back]

*Image Docker du back en deux étapes – VS Code*

Lignes 7 à 21, la première étape compile le `.jar` avec le JDK et Maven. Lignes 13 et 14, le `pom.xml` est copié avant le code : tant qu'il ne change pas, Docker réutilise les dépendances déjà téléchargées. Ligne 26, la seconde étape part d'une image qui n'a que le JRE : le JDK, Maven et le code source n'arrivent jamais sur le serveur, et l'image contient moins de programmes, donc moins de failles possibles. Ligne 31, un utilisateur sans droits est créé, et ligne 36, l'application tourne avec lui : une faille ne donnerait pas les droits root dans le conteneur. L'image du front suit la même idée : Node construit le site, puis l'image finale Caddy sert les fichiers.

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

[IMAGE : code-ci.png — .github/workflows/ci.yml, lignes 78 à 98 : les étapes du job backend]

*Étapes du job backend de l'intégration continue – VS Code*

Lignes 79 et 80, le code est récupéré sur une machine neuve. Lignes 82 à 88, Java 21 est installé, avec un cache des dépendances Maven pour aller plus vite. Lignes 90 à 94, le back refuse de démarrer sans clé JWT : une nouvelle clé est générée à chaque exécution, elle n'est écrite nulle part dans le dépôt et disparaît avec la machine. Aucun secret n'est donc stocké dans GitHub. Lignes 96 à 98, `./mvnw verify` compile, lance tous les tests et construit le `.jar`. En tête du fichier, le jeton de GitHub n'a que le droit de lire le dépôt (moindre privilège).

[IMAGE : ci-verte.png — GitHub, onglet Actions : une exécution verte du workflow CI avec les trois jobs backend, frontend et docker]

*Intégration continue au vert – GitHub Actions*

J'ai vérifié que la CI sert à quelque chose : sur une branche avec un test qui échoue exprès, elle devient rouge. Dependabot surveille les dépendances Maven, npm, les actions GitHub et les images Docker : les mises à jour de sécurité arrivent dès qu'une faille est publiée, les autres une fois par mois. Chaque proposition passe par la CI avant d'être fusionnée ; deux ont déjà été fusionnées.

[IMAGE : dependabot.png — GitHub, onglet Pull requests (filtre fermées) : les deux pull requests de Dependabot fusionnées (#1 apache-maven, #2 groupe npm-mineures)]

*Mises à jour proposées par Dependabot – GitHub*

## Procédure de déploiement et sauvegardes

**La procédure écrite**

`docs/deploiement.md` décrit toute la mise en production, commande par commande, pour un serveur Debian 13 : préparer le serveur (SSH par clé seulement, pare-feu, mises à jour automatiques, Docker), préparer le code (tag de la version, fichier `.env.prod`), mettre en ligne (DNS, premier déploiement, données de départ, premier compte ADMIN), puis exploiter (sauvegardes, mises à jour, retour arrière, entretien mensuel). Le déploiement se lance à la main avec `deploy/deploy.sh`, qui déploie toujours un tag Git, jamais l'état de la branche : on sait exactement quelle version tourne, et on peut revenir à la précédente.

[IMAGE : code-deploy.png — deploy/deploy.sh, lignes 90 à 114 : la sauvegarde, le passage sur le tag, la construction et le redémarrage]

*Étapes du script de déploiement – VS Code*

Lignes 94 à 100, les bases sont sauvegardées avant tout changement, sauf au premier déploiement où elles n'existent pas encore. Ligne 103, le code passe sur le tag demandé. Ligne 107, les images sont reconstruites avec les dernières images de base, qui contiennent les correctifs de sécurité. Ligne 114, les conteneurs redémarrent, et `--wait` attend qu'ils soient tous en bonne santé. Avant cette partie, le script refuse de continuer si le tag est inconnu, s'il est lancé en root, ou si `.env.prod` est lisible par d'autres utilisateurs. En cas d'échec, il affiche la commande de retour arrière. Je l'ai testé dans un conteneur Debian 13 sur 6 cas d'erreur, ce qui a permis de corriger deux défauts.

**Les sauvegardes et la restauration**

`deploy/backup.sh` lance `pg_dump` et `mongodump` dans les conteneurs : rien à installer sur le serveur, aucun port de base à ouvrir. Les fichiers ne sont lisibles que par leur propriétaire, car ils contiennent des données personnelles, et sont supprimés après 14 jours. `deploy/restore.sh` demande de taper `RESTAURER` pour confirmer, et restaure PostgreSQL en une seule transaction. J'ai testé la restauration sur la pile de production de mon PC : sauvegarde, suppression des volumes, puis restauration. Les nombres étaient identiques avant et après (1 compte, 110 fiches, 1 favori, 21 documents MongoDB). Ce test a aussi trouvé un vrai problème : le chargement des données de départ échouait au démarrage, et aurait échoué de la même façon le jour de la mise en ligne.

**La mise en ligne reportée**

Il me fallait un VPS dans l'Union européenne, avec 4 Go de mémoire, 2 processeurs et 40 Go de disque. J'avais choisi l'offre VPS-1 d'OVHcloud, chez qui le nom de domaine était déjà enregistré. En 2026, le prix de la mémoire vive a fortement augmenté, et le 30/11/2026, le configurateur d'OVHcloud n'avait plus aucune localisation disponible en Europe pour cette offre. Après avoir comparé trois hébergeurs, j'ai décidé de ne pas payer trois à quatre fois plus cher pour quelques jours en ligne avant l'examen : tout ce qui concerne la production est déjà prêt et testé sur ma machine, et un plan B (Scaleway) est décrit dans la procédure.

![](../../preuves/vps-non-disponible.png){width=14cm}

*Aucune localisation disponible en Europe pour le VPS-1, le 30/11/2026 – site d'OVHcloud*
