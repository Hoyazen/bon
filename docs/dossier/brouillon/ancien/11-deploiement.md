# Préparation du déploiement et démarche DevOps

## Ce qui est prêt, et ce qui ne l'est pas

La mise en ligne est reportée après l'examen, faute de serveur disponible au bon prix (partie 4). Tout le reste est prêt :

| Élément | État |
|---|---|
| Intégration continue, bases de test séparées, Dependabot | **en service** sur GitHub |
| Images Docker de production, Caddy, HTTPS, en-têtes, comptes des bases à moindre privilège | **testé sur mon PC** (`https://localhost`) |
| Données de départ, sauvegarde, restauration après suppression des volumes | **testé sur mon PC** |
| Script `deploy/deploy.sh` | testé dans ses cas d'erreur, dans un conteneur Debian 13 ; le déploiement réel reste à faire |
| Procédure `docs/deploiement.md` (23 sections) | **écrite, pas encore exécutée** sur un vrai serveur |

## Les images Docker

### Le back : une image en deux étapes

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

### Le front
Le `Dockerfile` du front suit la même idée : Node construit le site, puis l'image finale **Caddy** sert les fichiers. Node n'est pas dans l'image livrée.

### Le fichier Compose de production
`docker-compose.prod.yml` décrit les 4 conteneurs (partie 6). Les points importants :
- seul Caddy publie des ports ; les bases et le back ne sont joignables que sur le réseau Docker interne ;
- des **healthchecks** (`pg_isready`, `ping` MongoDB, `/actuator/health`) et `depends_on` : le back attend les bases, Caddy attend le back ;
- `${NOM:?message}` : si une variable manque dans `.env.prod`, Docker refuse de démarrer au lieu de lancer le site avec un mot de passe vide ;
- une limite de mémoire pour le back et le cache de MongoDB, des volumes nommés pour les données et les certificats ;
- les logs vont dans `journald`, réglé pour les supprimer après 6 mois au plus (durée annoncée dans la Privacy Policy).

## La procédure de déploiement

`docs/deploiement.md` décrit toute la mise en production, commande par commande, pour un VPS Debian 13 :

| Partie | Sections |
|---|---|
| Préparer le serveur | commander le VPS, utilisateur `deploy`, **SSH par clé seulement**, pare-feu `ufw`, mises à jour automatiques, Docker, logs limités à 6 mois |
| Préparer le code | clé de déploiement GitHub en lecture seule, vérification de l'historique Git (aucun secret commité), tag de la version, fichier `.env.prod` |
| Mettre en ligne | zone DNS, premier déploiement, données de départ, premier compte ADMIN |
| Exploiter | sauvegardes chaque nuit (`cron`), copie sur mon PC, vérifications en production, HSTS d'un an, mise à jour et retour arrière, restauration, entretien mensuel |
| Plan B | annexe pour un autre hébergeur (Scaleway) |

Le document commence par un avertissement : les sections qui demandent le serveur n'ont pas encore été exécutées. Les commandes viennent de la documentation officielle (Debian, Docker, GitHub, OVHcloud), et devront être vérifiées une par une au moment de les taper.

## Données de départ, sauvegardes et restauration

- **Données de départ** : le back de production ne charge jamais de données au démarrage. Elles sont chargées une seule fois, à la main, avec le profil `seed` : l'application démarre sans serveur web, charge les fichiers JSON du jeu, puis s'arrête. Le chargement est relançable sans doublon.
- **Sauvegarde** (`deploy/backup.sh`) : `pg_dump` et `mongodump`, lancés dans les conteneurs ; fichiers lisibles par le seul propriétaire ; une sauvegarde interrompue ne peut pas passer pour complète ; suppression après 14 jours.
- **Restauration** (`deploy/restore.sh`) : il faut taper `RESTAURER` pour confirmer ; le back et Caddy sont arrêtés pendant la restauration ; PostgreSQL est restauré en une seule transaction (tout ou rien).

**Test de restauration réalisé** (pile de production sur mon PC) : sauvegarde, suppression des volumes, restauration refusée avec « non », puis réussie avec « RESTAURER ». Les nombres étaient identiques avant et après (1 compte, 110 fiches, 1 favori, 21 documents MongoDB), et la connexion, le favori et les fiches fonctionnaient.

## Démarche DevOps

### Intégration continue
GitHub Actions lance à chaque push les tests du back et du front, ESLint, `npm audit`, le build, puis sur `main` la construction des images Docker (partie 9). Les choix de sécurité du workflow :
- le jeton de GitHub ne peut que **lire** le dépôt (`permissions: contents: read`) ;
- seules des actions officielles de GitHub sont utilisées ;
- **aucun secret** : la clé du JWT est générée au vol et disparaît avec la machine.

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

### Dependabot
Dependabot surveille les dépendances Maven, npm, les actions GitHub et les images Docker. Les mises à jour de sécurité arrivent dès qu'une faille est publiée ; les autres sont regroupées une fois par mois. Chaque proposition passe par la CI avant d'être fusionnée. Deux pull requests de Dependabot ont déjà été fusionnées (outils npm et Maven).

### Le script de déploiement

`deploy/deploy.sh` déploie toujours un **tag Git** (par exemple `v1.0.0`), jamais l'état actuel de la branche : on sait exactement quelle version tourne, et on peut revenir à la précédente.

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

## Démonstration prévue pour l'examen

La pile de production complète tourne sur mon PC, à l'identique de ce qui tournerait sur le serveur. Seuls changent l'adresse (`localhost`) et le certificat (local, au lieu de Let's Encrypt).

```bash
alias dcp='docker compose -f docker-compose.prod.yml --env-file .env.prod'
dcp up -d --build --wait
dcp run --rm -e SPRING_PROFILES_ACTIVE=prod,seed backend
```

![Pile de production lancée sur mon PC : seul Caddy publie des ports](../images/prod-locale.png){width=15cm}

Je peux y montrer le HTTPS et les en-têtes (`curl -skI https://localhost/`), la séparation des réseaux (`dcp ps`), les comptes des bases à moindre privilège, une sauvegarde suivie d'une restauration, et la CI sur GitHub.
