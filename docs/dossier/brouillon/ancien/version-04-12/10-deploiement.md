# Déploiement et démarche DevOps

## Préparation de l'environnement de production

La mise en ligne est reportée après l'examen, faute de serveur disponible au bon prix (sous-partie 10.4). Tout le reste est prêt :

| Élément | État |
|---|---|
| Intégration continue, bases de test séparées, Dependabot | **en service** sur GitHub |
| Images Docker de production, Caddy, HTTPS, en-têtes, comptes des bases à moindre privilège | **testé sur mon PC** (`https://localhost`) |
| Données de départ, sauvegarde, restauration après suppression des volumes | **testé sur mon PC** |
| Script `deploy/deploy.sh` | testé dans ses cas d'erreur, dans un conteneur Debian 13 ; le déploiement réel reste à faire |
| Procédure `docs/deploiement.md` (23 sections) | **écrite, pas encore exécutée** sur un vrai serveur |

En production, Gamebase tourne dans **4 conteneurs**. Seul **Caddy** est joignable depuis Internet (ports 80 et 443). Il sert les fichiers du front, transmet `/api/*` au back et gère le HTTPS. Le back et les deux bases ne sont joignables que sur le réseau Docker interne.

```
Internet --443/80--> caddy --/api/*--> backend:8080 --> postgres:5432
                       |                              \-> mongo:27017
                       \-- fichiers du front
```

(Schéma recopié de l'en-tête de `docker-compose.prod.yml`.)

Les choix de cette architecture :
- **aucun port publié pour les bases et le back** : Docker ouvre un port publié avant le pare-feu du serveur, donc un port sur une base l'ouvrirait sur Internet ;
- **comptes des bases à moindre privilège**, créés au premier démarrage par les scripts de `deploy/initdb/` (sous-partie 8.4) ;
- **profil Spring `prod`** : le back fait confiance à l'en-tête `X-Forwarded-For` seulement s'il vient du réseau Docker (sous-partie 8.3) ;
- **configuration par variables d'environnement** : tout ce qui change d'un serveur à l'autre (mots de passe, clé du JWT, nom de domaine) est dans `.env.prod`, dont le modèle sans secret est `.env.prod.example`.

## Conteneurisation avec Docker

**Le back : une image en deux étapes**

`backend/Dockerfile`, lignes 7 à 43 (extrait)

```dockerfile
FROM eclipse-temurin:21-jdk-alpine AS build
WORKDIR /build
COPY .mvn/ .mvn/
COPY mvnw pom.xml ./
RUN sh ./mvnw --batch-mode --quiet dependency:go-offline
COPY src/ src/
RUN sh ./mvnw --batch-mode --quiet -DskipTests package

FROM eclipse-temurin:21-jre-alpine
RUN addgroup -S app && adduser -S -G app app
WORKDIR /app
COPY --from=build /build/target/gamebase-backend-*.jar app.jar
USER app
EXPOSE 8080
ENTRYPOINT ["java", "-XX:MaxRAMPercentage=75", "-jar", "/app/app.jar"]
```

La première étape compile le `.jar` avec le JDK et Maven. La seconde ne garde que le `.jar`, dans une image qui n'a que le **JRE** : le JDK, Maven et le code source n'arrivent jamais sur le serveur. L'image est plus petite et contient moins de programmes, donc moins de failles possibles. Le `pom.xml` est copié avant le code : tant qu'il ne change pas, Docker réutilise les dépendances déjà téléchargées. L'application tourne avec un **utilisateur sans droits** (`app`) : une faille ne donnerait pas les droits root dans le conteneur.

Le `Dockerfile` du front suit la même idée : Node construit le site, puis l'image finale **Caddy** sert les fichiers. Node n'est pas dans l'image livrée.

**Le fichier Compose de production**

`docker-compose.prod.yml` décrit les 4 conteneurs. Les points importants :
- des **healthchecks** (`pg_isready`, `ping` MongoDB, `/actuator/health`) et `depends_on` : le back attend les bases, Caddy attend le back ;
- `${NOM:?message}` : si une variable manque dans `.env.prod`, Docker refuse de démarrer au lieu de lancer le site avec un mot de passe vide ;
- une limite de mémoire pour le back et le cache de MongoDB, des volumes nommés pour les données et les certificats ;
- les logs vont dans `journald`, réglé pour les supprimer après 6 mois au plus (durée annoncée dans la Privacy Policy).

La pile de production complète tourne sur mon PC, à l'identique de ce qui tournerait sur le serveur. Seuls changent l'adresse (`localhost`) et le certificat (local, au lieu de Let's Encrypt). Je peux la montrer pendant l'examen :

```bash
alias dcp='docker compose -f docker-compose.prod.yml --env-file .env.prod'
dcp up -d --build --wait
dcp run --rm -e SPRING_PROFILES_ACTIVE=prod,seed backend
```

![Pile de production lancée sur mon PC : seul Caddy publie des ports](../images/prod-locale.png){width=13cm}

## Intégration et déploiement continus

**Intégration continue**

GitHub Actions lance à chaque push trois jobs sur une machine neuve :

| Job | Étapes |
|---|---|
| `backend` | bases PostgreSQL et MongoDB de service, Java 21, clé JWT générée au vol, `./mvnw verify` |
| `frontend` | `npm ci`, ESLint, `npm audit` des dépendances livrées, Vitest, build de production |
| `docker` (sur `main`, si les deux autres sont verts) | construction des images, back non-root, configuration de production et `Caddyfile` valides |

Les choix de sécurité du workflow : le jeton de GitHub ne peut que **lire** le dépôt (`permissions: contents: read`) ; seules des actions officielles de GitHub sont utilisées ; **aucun secret** n'est stocké, la clé du JWT est générée au vol et disparaît avec la machine.

`.github/workflows/ci.yml`, lignes 90 à 98

```yaml
# Le back refuse de démarrer sans clé JWT. On en crée une nouvelle à chaque exécution :
# elle n'est écrite nulle part dans le dépôt et disparaît avec la machine.
# GITHUB_ENV : fichier spécial, les variables qu'on y écrit existent pour les étapes suivantes.
- name: Générer une clé JWT de test
  run: echo "JWT_SECRET=$(openssl rand -base64 32)" >> "$GITHUB_ENV"

# verify : compile, lance tous les tests (profil "test" imposé par le pom.xml) et construit le .jar
- name: Tests et build du back
  run: ./mvnw --batch-mode verify
```

J'ai vérifié que la CI sert à quelque chose : sur une branche avec un test qui échoue exprès, elle devient rouge.

![Intégration continue verte sur GitHub Actions](../images/ci-verte.png){width=13cm}

**Dependabot** surveille les dépendances Maven, npm, les actions GitHub et les images Docker. Les mises à jour de sécurité arrivent dès qu'une faille est publiée ; les autres sont regroupées une fois par mois. Chaque proposition passe par la CI avant d'être fusionnée. Deux pull requests de Dependabot ont déjà été fusionnées (outils npm et Maven).

**Le script de déploiement**

Le déploiement n'est pas automatique à chaque push : il se lance à la main, sur le serveur, avec `deploy/deploy.sh`. Ce script déploie toujours un **tag Git** (par exemple `v1.0.0`), jamais l'état actuel de la branche : on sait exactement quelle version tourne, et on peut revenir à la précédente.

`deploy/deploy.sh`, lignes 90 à 114 (extrait)

```bash
echo "2/5 Sauvegarde des bases…"
local running
running="$(dc ps --status running --services)"
if grep -qx postgres <<< "$running"; then
  ./deploy/backup.sh
else
  echo "    (aucune base en marche : premier déploiement, pas de sauvegarde)"
fi

echo "3/5 Passage du code sur $tag (version actuelle : $previous)…"
git -c advice.detachedHead=false checkout --quiet "$tag"

echo "4/5 Construction des images et mise à jour des images des bases…"
dc build --pull
dc pull --quiet --ignore-buildable

echo "5/5 Redémarrage et attente des healthchecks…"
dc up -d --wait --remove-orphans
```

Avant cette partie, le script refuse de continuer si aucun tag n'est donné, si le tag est inconnu, s'il est lancé en root, si `.env.prod` est absent ou lisible par d'autres, ou si des fichiers ont été modifiés à la main sur le serveur. Il **sauvegarde les bases** avant le déploiement, construit les images avec les dernières images de base (correctifs de sécurité), puis attend que tous les conteneurs soient en bonne santé. En cas d'échec, il affiche la commande de retour arrière.

Je l'ai testé sans serveur, dans un conteneur Debian 13, sur 6 cas d'erreur. Ces tests ont trouvé deux défauts, que j'ai corrigés : un message d'échec affiché trois fois, et un `trap` qui lisait des variables qui n'existaient plus. Le chemin complet, avec Docker et un vrai serveur, n'a pas pu être testé.

## Procédure de déploiement (reportée)

**La procédure écrite**

`docs/deploiement.md` décrit toute la mise en production, commande par commande, pour un VPS Debian 13 :

| Partie | Sections |
|---|---|
| Préparer le serveur | commander le VPS, utilisateur `deploy`, **SSH par clé seulement**, pare-feu `ufw`, mises à jour automatiques, Docker, logs limités à 6 mois |
| Préparer le code | clé de déploiement GitHub en lecture seule, vérification de l'historique Git (aucun secret commité), tag de la version, fichier `.env.prod` |
| Mettre en ligne | zone DNS, premier déploiement, données de départ, premier compte ADMIN |
| Exploiter | sauvegardes chaque nuit (`cron`), copie sur mon PC, vérifications en production, HSTS d'un an, mise à jour et retour arrière, restauration, entretien mensuel |
| Plan B | annexe pour un autre hébergeur (Scaleway) |

Le document commence par un avertissement : les sections qui demandent le serveur n'ont pas encore été exécutées. Les commandes viennent de la documentation officielle (Debian, Docker, GitHub, OVHcloud), et devront être vérifiées une par une au moment de les taper.

**Pourquoi la mise en ligne est reportée**

Il fallait un VPS dont je suis administrateur, car le site tourne dans 4 conteneurs Docker. **Mes critères** : 4 Go de mémoire vive, 2 processeurs virtuels, 40 Go de disque, un datacenter dans l'Union européenne (RGPD), Debian, une adresse IPv4, sans engagement. J'avais choisi l'offre **VPS-1 d'OVHcloud** (environ 4,57 € TTC par mois), chez qui le nom de domaine `gamebase.me` était déjà enregistré.

**Le problème** : en 2026, le prix de la mémoire vive a fortement augmenté, à cause de la demande des centres de données. Les hébergeurs ont augmenté leurs prix, et certaines offres d'entrée de gamme sont devenues indisponibles. Le 30/11/2026, le configurateur d'OVHcloud n'avait **aucune localisation disponible en Europe** pour le VPS-1. La seule proposée était Singapour, à 45,72 € HT par mois avec 12 mois d'engagement, et avec des données hors de l'Union européenne.

![Configurateur OVHcloud le 30/11/2026 : aucune localisation disponible en Europe pour le VPS-1](../../preuves/vps-non-disponible.png){width=13cm}

| | OVHcloud VPS-1 | Hetzner CX23 / CPX22 | Scaleway DEV1-M |
|---|---|---|---|
| Pays | France | Allemagne, Finlande | France (Paris) |
| Prix par mois | 3,81 € HT | CX23 indisponible ; CPX22 19,99 € | environ 14,74 €, sans le disque ni l'IPv4 |
| Disponible le 30/11/2026 | non (pas de stock en Europe) | seulement le CPX22 | oui |

Les prix viennent des sites des hébergeurs au moment de la comparaison (sources dans `docs/journal.md`, 5f). Ils changent souvent.

**Ma décision** : ne pas mettre le site en ligne avant l'examen du 14/12/2026, sauf si le VPS-1 revient en stock. Payer trois à quatre fois plus cher pour quelques jours en ligne avant l'examen n'était pas justifié, car tout ce qui concerne la production était déjà prêt et testé sur ma machine. Le plan B est Scaleway, décrit en annexe de la procédure de déploiement. Pour compenser, la pile de production complète tourne sur mon PC (sous-partie 10.2). [À COMPLÉTER : qui a validé cette décision (tuteur, entreprise) et quand.]

## Sauvegarde et restauration des données

- **Données de départ** : le back de production ne charge jamais de données au démarrage. Elles sont chargées une seule fois, à la main, avec le profil `seed` : l'application démarre sans serveur web, charge les fichiers JSON du jeu, puis s'arrête. Le chargement est relançable sans doublon (sous-partie 7.6).
- **Sauvegarde** (`deploy/backup.sh`) : `pg_dump` et `mongodump`, lancés dans les conteneurs, donc rien à installer sur le serveur et aucun port de base à ouvrir ; fichiers lisibles par le seul propriétaire, car ils contiennent des données personnelles ; une sauvegarde interrompue ne peut pas passer pour complète ; suppression après 14 jours, la durée annoncée dans la Privacy Policy. Sur le serveur, elle sera lancée chaque nuit par `cron`, et copiée sur mon PC.
- **Restauration** (`deploy/restore.sh`) : il faut taper `RESTAURER` pour confirmer ; le back et Caddy sont arrêtés pendant la restauration ; PostgreSQL est restauré en une seule transaction (tout ou rien).

**Test de restauration réalisé** (pile de production sur mon PC, 30/11/2026) : sauvegarde, suppression des volumes, restauration refusée avec « non », puis réussie avec « RESTAURER ». Les nombres étaient identiques avant et après (1 compte, 110 fiches, 1 favori, 21 documents MongoDB), et la connexion, le favori et les fiches fonctionnaient.

Ce test a aussi trouvé un vrai problème : sans serveur web, Spring Security ne pouvait pas créer sa chaîne de filtres, et le chargement des données de départ échouait au démarrage. Il aurait échoué de la même façon le jour de la mise en ligne.

## Maintenance de l'application

La maintenance est décrite dans `docs/deploiement.md` (sections 21 et 23).

**Mettre à jour le site** : sur le PC, les changements sont commités et poussés, la CI doit être verte, puis on pose un nouveau tag (`v1.0.1`). Sur le serveur, `./deploy/deploy.sh v1.0.1` sauvegarde les bases, construit et redémarre.

**Revenir en arrière** : `./deploy/deploy.sh v1.0.0` (le tag précédent). Si la nouvelle version contenait une migration Flyway, l'ancienne version refusera de démarrer avec la base modifiée : il faut alors restaurer la sauvegarde faite juste avant le déploiement, puis redéployer l'ancien tag. L'historique des déploiements est gardé dans `~/deploy.log`.

**Entretien mensuel prévu :**

| Quoi | Comment |
|---|---|
| Système et Docker | `sudo apt update && sudo apt upgrade`, à une heure creuse (les conteneurs redémarrent si Docker est mis à jour) |
| Place sur le disque | `df -h /` (alerte au-delà de 80 %), nettoyage des vieilles images Docker |
| Logs | taille et date de la plus vieille ligne (moins de 6 mois) |
| Sauvegardes | une ligne `OK` par nuit dans `backup.log` ; copie sur le PC |
| Comptes ADMIN | liste des comptes ADMIN (`docs/admin.md`) |
| Dépendances | pull requests de Dependabot, fusionnées si la CI est verte, puis nouveau tag et déploiement |
| Tentatives SSH | nombre d'essais refusés sur la semaine |

Après les 24 premières heures en ligne, la durée HSTS passera de 5 minutes à un an.
