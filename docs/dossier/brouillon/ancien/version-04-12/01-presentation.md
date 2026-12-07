# Présentation du projet

## Contexte du projet

**L'entreprise d'accueil**

[À COMPLÉTER : nom de l'entreprise, forme juridique, ville, date de création, effectif, secteur d'activité. Exemple : « X est une agence web de 12 personnes, créée en 2015 à Lyon. Elle conçoit des sites et des applications pour des clients du secteur culturel. »]

[À COMPLÉTER : ses clients ou ses produits, ses technologies habituelles. Exemple : « Ses projets utilisent surtout Java et Spring Boot côté serveur, React côté client, et sont hébergés chez un hébergeur français. »]

[À COMPLÉTER, si possible : un organigramme simplifié qui situe le service et mon tuteur.]

![Organigramme simplifié de l'entreprise](../images/organigramme.png){width=12cm}

**Le service et mon rôle**

[À COMPLÉTER : le service qui m'a accueilli, ses missions, le nombre de personnes. Exemple : « J'ai été accueilli dans le pôle développement, qui compte 4 développeurs et un chef de projet. »]

[À COMPLÉTER : mon rôle dans le service. Exemple : « J'étais chargé de concevoir et de développer seul le projet Gamebase, de la base de données à la préparation de la mise en production. Je présentais l'avancement à mon tuteur à chaque fin d'étape. »]

- **Dates du stage** : [À COMPLÉTER : date de début et date de fin.]
- **Tuteur** : [À COMPLÉTER : nom, fonction. Exemple : « Mme Y, développeuse senior et responsable technique. »]
- **Suivi** : [À COMPLÉTER : forme et fréquence des points. Exemple : « Un point de 30 minutes chaque lundi, et une revue à la fin de chaque étape. »]
- **Outils de l'équipe** : [À COMPLÉTER : messagerie, gestion des tâches, dépôt Git. Exemple : « Discord pour les échanges, GitHub pour le code. »]
- **Règles de l'équipe** : [À COMPLÉTER : conventions imposées ou conseillées, revues de code, horaires. Exemple : « Messages de commit en français, un commit par petite étape. »]

**L'environnement humain**

[À COMPLÉTER : les personnes avec qui j'ai travaillé et leur rôle. Exemple : « Mon tuteur validait les plans d'étape et faisait une revue du code à la fin de chaque étape. Un développeur de l'équipe m'a aidé sur la configuration de Spring Security. »]

[À COMPLÉTER : les réunions importantes, avec leur date. Exemple : réunion de lancement (JJ/MM), validation de la maquette (JJ/MM), revue de fin d'étape 2 (26/11), point sur le report de la mise en ligne (30/11).]

[À COMPLÉTER : comment j'ai communiqué (oral, messagerie, démonstrations) et comment les décisions étaient validées.]

[À COMPLÉTER : ce que j'ai fait seul en autonomie, et ce que j'ai fait avec de l'aide.]

## Présentation de Gamebase

Gamebase (gamebase.me) est un site d'informations sur plusieurs jeux vidéo : personnages, armes, tier lists et guides. Le modèle est celui des sites de guides comme Prydwen. Le premier jeu couvert est **Silver Palace**. Le site est en anglais pour cette première version.

Pour Silver Palace, le site propose :
- une **page du jeu**, avec sa présentation, ses rubriques et le dernier personnage sorti (« Latest character ») ;
- **5 rubriques** : characters, weapons, artefacts, epiphanies et catalysts. Chacune a une liste avec recherche et filtres. Les fiches des quatre premières ont une page détaillée (statistiques, effets, compétences) ; les catalysts n'ont qu'une carte dans la liste ;
- une **tier list**, le classement des personnages du plus fort au moins fort ;
- une page **Guides**, qui affiche « Coming soon » dans cette version.

Le jeu d'essai de Silver Palace contient **110 fiches**. Un deuxième jeu, **Genshin Impact**, est déjà annoncé sur l'accueil en « Coming soon » : il a été ajouté par des données seulement, sans une ligne de code (sous-partie 7.6).

Les visiteurs peuvent aussi créer un compte pour garder des fiches en **favoris**, et un **espace d'administration** permet de gérer les fiches sans toucher à la base de données à la main.

## Objectif du projet

L'objectif est de livrer une **première version complète et sécurisée** du site, prête à être mise en production :
- **pour les joueurs** : trouver au même endroit, vite, sur ordinateur comme sur téléphone, les informations utiles sur un jeu ;
- **pour les administrateurs** : ajouter et corriger le contenu depuis le site, avec une trace de chaque modification ;
- **pour la suite du projet** : pouvoir ajouter un nouveau jeu en ajoutant des données, sans modifier le code ;
- **pour la mise en production** : une application testée, conteneurisée, avec une procédure de déploiement, des sauvegardes et une restauration vérifiée.

Le code a été gelé le 30/11/2026 sur la version `v1.0.0`, qui sert de base à tout ce dossier.

[À COMPLÉTER : pourquoi ce projet a été choisi pour le stage, et ce que l'entreprise en attend. Exemple : « L'entreprise souhaitait lancer un site d'informations sur les jeux vidéo, sur le modèle des sites de guides existants. Le projet devait servir de base à d'autres jeux par la suite. »]

[À COMPLÉTER : qui est le commanditaire ou le « client » du projet (l'entreprise, mon tuteur, moi-même) et qui valide les livrables.]

## Public ciblé

Le site s'adresse d'abord aux **joueurs de Silver Palace qui lisent l'anglais**, la langue de cette première version. Ils viennent chercher une information précise : l'effet d'une arme, les statistiques d'un personnage, son classement. Le site doit donc être rapide et facile à parcourir, sur ordinateur comme sur téléphone.

[À COMPLÉTER : précisions sur le public visé, si l'entreprise en dispose (âge, plateformes, nombre de joueurs du jeu, sources de trafic attendues).]

Le site distingue trois types d'utilisateurs :

| Utilisateur | Description | Ce qu'il peut faire |
|---|---|---|
| **Visiteur** | toute personne qui arrive sur le site, sans compte | consulter les jeux, les listes, les fiches et la tier list ; créer un compte ; se connecter |
| **Utilisateur inscrit** (rôle USER) | un joueur qui a créé un compte | tout ce que fait le visiteur, plus : mettre des fiches en favoris, changer son mot de passe, supprimer son compte |
| **Administrateur** (rôle ADMIN) | une personne chargée du contenu | créer, modifier et supprimer les fiches ; consulter le journal des modifications ; lancer le contrôle de cohérence entre les deux bases |
