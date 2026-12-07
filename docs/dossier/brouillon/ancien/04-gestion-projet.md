# Gestion de projet

## Méthode de travail

J'ai découpé le projet en **5 étapes**, dans un ordre qui permet d'avoir à chaque fois quelque chose qui fonctionne :

1. bases de données (Docker), squelette Spring Boot, migrations Flyway et API de lecture ;
2. front React : les pages de la maquette branchées sur l'API ;
3. comptes utilisateurs : inscription, connexion, favoris, espace compte et RGPD ;
4. espace d'administration des fiches ;
5. intégration continue, Docker de production et préparation de la mise en ligne.

Pour chaque étape, j'ai suivi la même méthode :

- **un plan écrit avant de coder** (`docs/plan-etape-2.md` à `docs/plan-etape-5.md`) : périmètre, décisions et leurs raisons, découpage en sous-étapes (3a à 3d, 4a à 4e, 5a à 5f), questions à valider ;
- **la validation du plan** avant de commencer [À COMPLÉTER : par qui. Exemple : « par mon tuteur, lors du point de début d'étape »]. Par exemple, le plan de l'étape 4 contenait 8 questions, toutes validées ;
- **une sous-étape à la fois** : code, tests, vérification dans le navigateur, puis un commit ;
- **un bilan à la fin de l'étape** dans `docs/journal.md` : ce qui est fait, les choix et pourquoi, les difficultés et ce que j'en retiens.

Cette méthode ressemble à une méthode agile simple : des itérations courtes, un résultat utilisable à la fin de chaque itération, et une revue à chaque fin d'étape. [À COMPLÉTER : si l'entreprise utilise une méthode précise (Scrum, Kanban), dire comment je m'y suis adapté.]

## Planning et suivi

Les dates ci-dessous viennent de l'historique Git (`git log --date=short`) et des tags posés à la fin des étapes (`git tag`).

| Étape | Premier commit | Dernier commit | Tag | Commits |
|---|---|---|---|---|
| 1. Bases, squelette, API de lecture | 25/11/2026 | 25/11/2026 | — | 8 |
| 2. Front React et performance | 25/11/2026 | 26/11/2026 | `etape-2` (26/11/2026) | 31 |
| 3. Comptes, favoris, RGPD | 26/11/2026 | 27/11/2026 | `etape-3` (27/11/2026) | 6 |
| 4. Espace d'administration | 27/11/2026 | 30/11/2026 | `etape-4` (30/11/2026) | 6 |
| 5. CI, production, documentation | 30/11/2026 | 30/11/2026 | `v1.0.0` (30/11/2026) | 9 |

Source : `git log --reverse --format='%ad %h %s' --date=short` et `git tag`. Le dépôt compte **60 commits**, dont 2 proposés par Dependabot.

[À VÉRIFIER : l'historique Git ne couvre que 6 jours (du 25/11 au 30/11/2026). Si le travail a commencé avant le premier commit (dépôt local recréé, travail fait hors de Git, phase de conception et de maquette), donner ici les vraies dates de début et de fin de chaque étape, et le temps passé. Sinon le jury s'étonnera de la durée.]

[À COMPLÉTER : un diagramme de Gantt simple (prévu / réel) si tu en as un. Fichier proposé : `docs/dossier/images/gantt.png`.]

**Le suivi au quotidien :**
- **Git** : un commit par petite étape, avec un message clair en français (« formulaires de l'espace admin », « controle de coherence, purge du journal et bilan de l'etape 4 »). Avant chaque sous-étape, je vérifiais avec `git log` que la précédente était bien commitée.
- **Les plans d'étape** : chaque sous-étape a une case cochée quand elle est terminée et vérifiée.
- **Le journal** (`docs/journal.md`) : il garde la trace des décisions, des problèmes rencontrés et de leur solution. Il m'a servi à écrire ce dossier.
- **L'intégration continue** (à partir de l'étape 5) : chaque push lance les tests sur GitHub Actions.

## Environnement humain

[À COMPLÉTER : les personnes avec qui j'ai travaillé et leur rôle. Exemple : « Mon tuteur validait les plans d'étape et faisait une revue du code à la fin de chaque étape. Un développeur de l'équipe m'a aidé sur la configuration de Spring Security. »]

[À COMPLÉTER : les réunions importantes, avec leur date. Exemple : réunion de lancement (JJ/MM), validation de la maquette (JJ/MM), revue de fin d'étape 2 (26/11), point sur le report de la mise en ligne (30/11).]

[À COMPLÉTER : comment j'ai communiqué (oral, messagerie, démonstrations) et comment les décisions étaient validées.]

[À COMPLÉTER : ce que j'ai fait seul en autonomie, et ce que j'ai fait avec de l'aide.]

## Objectifs de qualité

J'ai fixé des règles de qualité au début du projet, et je les ai appliquées à chaque sous-étape. Elles sont écrites à la fin de chaque plan d'étape (« Règles pour chaque sous-étape »).

| Objectif | Comment je l'ai vérifié |
|---|---|
| Chaque fonctionnalité arrive avec ses tests | tests unitaires des services, tests d'intégration, au moins un test d'accès refusé (401 ou 403) par fonctionnalité protégée |
| Un test de sécurité doit pouvoir échouer | j'ai retiré une fois chaque protection importante pour voir son test échouer, puis je l'ai remise |
| Chaque protection est documentée | une ligne dans `docs/securite.md`, avec la faille visée (référence OWASP) |
| Le code reste lisible | ESLint sans erreur côté front ; couches controller → service → repository respectées côté back |
| Rien ne casse sans qu'on le voie | intégration continue sur GitHub Actions à chaque push (partie 11) |
| Les dépendances restent à jour | Dependabot, et `npm audit` dans la CI |
| Le site est rapide | audits Lighthouse avant et après les corrections (ci-dessous) |
| Le site est accessible | critères WCAG 2.2 et RGAA 4.1 suivis page par page (section « Accessibilité » du journal) |

### Exemple : les audits Lighthouse

À la fin de l'étape 2, j'ai mesuré la performance du site avec Lighthouse, sur la version de production, en simulation de téléphone (profil mobile). J'ai mesuré 5 pages, corrigé les problèmes trouvés, puis mesuré de nouveau. Les rapports sont dans `docs/audits/avant/`, `docs/audits/apres/` et `docs/audits/final/`.

| Page | Performance avant | Après | Final |
|---|---|---|---|
| Accueil | 77 | 77 | 84 |
| Personnages | 72 | 86 | 93 |
| Tier list | 48 | 81 | 86 |
| Epiphanies | 46 | 89 | 94 |
| Page du jeu | — | — | 91 |

Le score « après » de l'accueil était faussé : la fenêtre était en arrière-plan pendant la mesure. Refait trois fois au premier plan, il donnait 89.

Les principales corrections :
- des images trop lourdes : j'ai créé des versions réduites avec un script (`npm run images`) et utilisé `srcset` ;
- une page qui « sautait » pendant le chargement (CLS de 0,91 sur la tier list) : j'ai réservé la place du contenu ;
- une police chargée depuis Google Fonts, qui bloquait l'affichage et envoyait l'adresse IP du visiteur à Google : la police est maintenant hébergée par le site ;
- tout le JavaScript chargé d'un coup : chaque page est maintenant un fichier séparé (`React.lazy`).

Dans l'audit final, l'accessibilité, les bonnes pratiques et le SEO sont à **100 sur les 5 pages**, et le CLS est de 0 partout.

Ce que j'en retiens : il faut mesurer avant de corriger, et comparer des écarts nets plutôt qu'un ou deux points, car le score varie d'une mesure à l'autre.

## Un aléa géré : la mise en ligne reportée

Le dernier objectif du projet était la mise en ligne sur un serveur virtuel (VPS). Il fallait un VPS dont je suis administrateur, car le site tourne dans 4 conteneurs Docker.

**Mes critères** : 4 Go de mémoire vive, 2 processeurs virtuels, 40 Go de disque, un datacenter dans l'Union européenne (RGPD), Debian, une adresse IPv4, sans engagement. J'avais choisi l'offre **VPS-1 d'OVHcloud** (environ 4,57 € TTC par mois), chez qui le nom de domaine `gamebase.me` était déjà enregistré.

**Le problème** : en 2026, le prix de la mémoire vive a fortement augmenté, à cause de la demande des centres de données. Les hébergeurs ont augmenté leurs prix, et certaines offres d'entrée de gamme sont devenues indisponibles. Le 30/11/2026, le configurateur d'OVHcloud n'avait **aucune localisation disponible en Europe** pour le VPS-1. La seule proposée était Singapour, à 45,72 € HT par mois avec 12 mois d'engagement, et avec des données hors de l'Union européenne.

![Configurateur OVHcloud le 30/11/2026 : aucune localisation disponible en Europe pour le VPS-1](../../preuves/vps-non-disponible.png){width=15cm}

**Ce que j'ai fait** : j'ai comparé trois hébergeurs.

| | OVHcloud VPS-1 | Hetzner CX23 / CPX22 | Scaleway DEV1-M |
|---|---|---|---|
| Pays | France | Allemagne, Finlande | France (Paris) |
| Prix par mois | 3,81 € HT | CX23 indisponible ; CPX22 19,99 € | environ 14,74 €, sans le disque ni l'IPv4 |
| Disponible le 30/11/2026 | non (pas de stock en Europe) | seulement le CPX22 | oui |

Les prix viennent des sites des hébergeurs au moment de la comparaison (sources dans `docs/journal.md`, 5f). Ils changent souvent.

**Ma décision** : ne pas mettre le site en ligne avant l'examen du 14/12/2026, sauf si le VPS-1 revient en stock. Payer trois à quatre fois plus cher pour quelques jours en ligne avant l'examen n'était pas justifié, car tout ce qui concerne la production était déjà prêt et testé sur ma machine. Le plan B est Scaleway, décrit en annexe de la procédure de déploiement. [À COMPLÉTER : qui a validé cette décision (tuteur, entreprise) et quand.]

**Ce que j'ai prévu pour compenser** : la pile de production complète tourne sur mon PC, à l'identique de ce qui tournerait sur le serveur (même fichier Docker Compose, même Caddy, même HTTPS). Je peux la montrer pendant l'examen (partie 11).

Ce que j'en retiens : un projet dépend aussi de facteurs extérieurs. Il faut prévoir une solution de repli, et prendre une décision argumentée, avec ses coûts, plutôt que de subir l'aléa.
