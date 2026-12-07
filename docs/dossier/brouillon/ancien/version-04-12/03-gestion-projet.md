# Gestion de projet

## Organisation du travail

J'ai découpé le projet en **5 étapes**, dans un ordre qui permet d'avoir à chaque fois quelque chose qui fonctionne :

1. bases de données (Docker), squelette Spring Boot, migrations Flyway et API de lecture ;
2. front React : les pages de la maquette branchées sur l'API ;
3. comptes utilisateurs : inscription, connexion, favoris, espace compte et RGPD ;
4. espace d'administration des fiches ;
5. intégration continue, Docker de production et préparation de la mise en ligne.

Chaque étape est découpée en **sous-étapes** courtes (3a à 3d, 4a à 4e, 5a à 5f). J'ai fixé au début du projet des règles de qualité, appliquées à chaque sous-étape. Elles sont écrites à la fin de chaque plan d'étape (« Règles pour chaque sous-étape »).

| Objectif | Comment je l'ai vérifié |
|---|---|
| Chaque fonctionnalité arrive avec ses tests | tests unitaires des services, tests d'intégration, au moins un test d'accès refusé (401 ou 403) par fonctionnalité protégée |
| Un test de sécurité doit pouvoir échouer | j'ai retiré une fois chaque protection importante pour voir son test échouer, puis je l'ai remise |
| Chaque protection est documentée | une ligne dans `docs/securite.md`, avec la faille visée (référence OWASP) |
| Le code reste lisible | ESLint sans erreur côté front ; couches controller → service → repository respectées côté back |
| Rien ne casse sans qu'on le voie | intégration continue sur GitHub Actions à chaque push (sous-partie 10.3) |
| Les dépendances restent à jour | Dependabot, et `npm audit` dans la CI |
| Le site est rapide | audits Lighthouse avant et après les corrections (sous-partie 9.7) |
| Le site est accessible | critères WCAG 2.2 et RGAA 4.1 suivis page par page (sous-partie 5.5) |

## Méthodologie de développement

Pour chaque étape, j'ai suivi la même méthode :

- **un plan écrit avant de coder** (`docs/plan-etape-2.md` à `docs/plan-etape-5.md`) : périmètre, décisions et leurs raisons, découpage en sous-étapes, questions à valider ;
- **la validation du plan** avant de commencer [À COMPLÉTER : par qui. Exemple : « par mon tuteur, lors du point de début d'étape »]. Par exemple, le plan de l'étape 4 contenait 8 questions, toutes validées ;
- **une sous-étape à la fois** : code, tests, vérification dans le navigateur, puis un commit ;
- **un bilan à la fin de l'étape** dans `docs/journal.md` : ce qui est fait, les choix et pourquoi, les difficultés et ce que j'en retiens.

Cette méthode ressemble à une méthode agile simple : des itérations courtes, un résultat utilisable à la fin de chaque itération, et une revue à chaque fin d'étape. [À COMPLÉTER : si l'entreprise utilise une méthode précise (Scrum, Kanban), dire comment je m'y suis adapté.]

Deux principes ont guidé le développement :
- **écrire les tests avec le code**, et pas à la fin : un défaut est trouvé quand on a encore le code en tête ;
- **décider tôt des règles simples** et les écrire : « des données, pas du code » (sous-partie 7.6), « PostgreSQL décide, MongoDB suit » (sous-partie 6.2). Elles évitent de reposer la même question à chaque page.

## Planification du projet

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

Les échéances fixes étaient : code gelé le 30/11/2026, dossier rendu le 11/12/2026, examen le 14/12/2026.

## Outils de gestion et de suivi

| Outil | Usage dans le projet |
|---|---|
| **Git et GitHub** | un commit par petite étape, avec un message clair en français (« formulaires de l'espace admin », « controle de coherence, purge du journal et bilan de l'etape 4 ») ; un tag à la fin de chaque étape. Avant chaque sous-étape, je vérifiais avec `git log` que la précédente était bien commitée |
| **Les plans d'étape** | chaque sous-étape a une case cochée quand elle est terminée et vérifiée |
| **Le journal** (`docs/journal.md`) | trace des décisions, des problèmes rencontrés et de leur solution. Il m'a servi à écrire ce dossier |
| **GitHub Actions** (à partir de l'étape 5) | chaque push lance les tests ; un résultat rouge se voit tout de suite |
| **Dependabot** | propose les mises à jour des dépendances sous forme de pull requests |
| **Documents de référence** | `docs/securite.md` (une ligne par protection), `docs/plan-de-tests.md`, `docs/deploiement.md` |

Les outils de communication de l'équipe sont présentés en sous-partie 1.1.

## Difficultés rencontrées et solutions apportées

| Difficulté | Solution | Où |
|---|---|---|
| Spring Boot 4 a changé des noms (starters découpés, propriétés MongoDB renommées) et beaucoup d'exemples en ligne sont écrits pour la version 3 | j'ai vérifié les noms directement dans les jars de la version utilisée | étape 1 |
| Le support JWT de Spring Security désactive la protection CSRF dès qu'une requête contient un token | protection remise dans `SecurityConfig`, prouvée par un test | 11.5 |
| Des erreurs de validation renvoyées sans le nom de leur champ | gestionnaire d'erreurs complété, vérifié par un test d'intégration | 9.7 |
| Deux bases sans transaction commune | règle « PostgreSQL décide, MongoDB suit », compensation, contrôle de cohérence | 6.2, 7.3 |
| Un test qui échouait « parfois » (ancre `/#games`) | j'ai cherché pourquoi : il dépendait du moment où React exécute ses effets ; il attend maintenant avec `waitFor` | étape 2 |
| Le chargement des données de départ sans serveur web faisait échouer le démarrage (Spring Security) | `@ConditionalOnWebApplication` sur la seule méthode concernée ; trouvé par un test avant la mise en ligne | 10.5 |
| Aucun serveur disponible au bon prix pour la mise en ligne | comparatif de trois hébergeurs, report argumenté, plan B documenté, démonstration locale | 10.4 |

Ce que j'en retiens : quand un comportement surprend, il faut **en comprendre la cause** (lire le code du framework, relancer une mesure) avant de corriger. Plusieurs fois, la cause réelle n'était pas celle que je supposais.
