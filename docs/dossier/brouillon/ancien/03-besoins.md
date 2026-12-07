# Expression des besoins

## Le besoin

Les joueurs d'un jeu vidéo cherchent souvent les mêmes informations : les caractéristiques d'un personnage, l'effet d'une arme, le classement des personnages les plus forts (une « tier list ») ou un guide. Ces informations sont dispersées sur des forums, des vidéos et des réseaux sociaux.

Gamebase répond à ce besoin avec un site unique, clair et rapide, qui rassemble ces informations jeu par jeu. Le modèle est celui des sites de guides comme Prydwen. Le premier jeu est **Silver Palace**. D'autres jeux doivent pouvoir être ajoutés ensuite : Genshin Impact est déjà annoncé sur l'accueil, en « Coming soon ».

[À COMPLÉTER : qui a exprimé ce besoin (l'entreprise, le tuteur, moi) et comment il a été formalisé (réunion de lancement, document, échanges). Exemple : « Le besoin a été présenté par mon tuteur lors d'une réunion de lancement, le JJ/MM/2026. »]

## Les utilisateurs

| Utilisateur | Description | Ce qu'il peut faire |
|---|---|---|
| **Visiteur** | toute personne qui arrive sur le site, sans compte | consulter les jeux, les listes, les fiches et la tier list ; créer un compte ; se connecter |
| **Utilisateur inscrit** (rôle USER) | un joueur qui a créé un compte | tout ce que fait le visiteur, plus : mettre des fiches en favoris, changer son mot de passe, supprimer son compte |
| **Administrateur** (rôle ADMIN) | une personne chargée du contenu | créer, modifier et supprimer les fiches ; consulter le journal des modifications ; lancer le contrôle de cohérence entre les deux bases |

## Les besoins fonctionnels

### Consulter le contenu (visiteur)
- Voir la liste des jeux sur la page d'accueil.
- Ouvrir la page d'un jeu : sa présentation, ses rubriques (characters, weapons, artefacts, epiphanies, catalysts) et le dernier personnage sorti (« Latest character »).
- Voir la liste des fiches d'une rubrique, avec une recherche par nom et des filtres (rareté, élément, rôle…).
- Ouvrir la fiche détaillée d'un personnage, d'une arme, d'un artefact ou d'une epiphany, avec ses statistiques et ses effets.
- Consulter la tier list du jeu.
- Une page Guides est prévue. Elle affiche « Coming soon » dans cette version.

### Gérer son compte (utilisateur inscrit)
- S'inscrire avec un email, un pseudo et un mot de passe, puis se connecter et se déconnecter.
- Ajouter ou retirer une fiche de ses favoris, et retrouver ses favoris rangés par jeu.
- Changer son mot de passe et supprimer son compte (droit à l'effacement du RGPD).

### Administrer le contenu (administrateur)
- Voir les fiches d'une rubrique dans un tableau, avec une recherche.
- Créer, modifier et supprimer une fiche, y compris son contenu détaillé, qui change d'une rubrique à l'autre.
- Voir les dernières modifications (qui, quoi, quand).
- Vérifier que les deux bases de données sont cohérentes.

## Les besoins non fonctionnels

| Besoin | Ce qui est attendu |
|---|---|
| **Responsive** | le site doit être aussi confortable sur un téléphone que sur un ordinateur. Sous 792 px de large, la barre latérale devient un menu « burger » plein écran. |
| **Performance** | les pages doivent s'afficher vite, même sur un téléphone et une connexion lente. Je l'ai mesuré avec Lighthouse (partie 4). |
| **Accessibilité** | le site doit être utilisable au clavier et avec un lecteur d'écran. Je me suis appuyé sur les WCAG 2.2 et le RGAA 4.1. |
| **Sécurité** | les mots de passe doivent être protégés, les données vérifiées par le serveur, et l'espace admin réservé au rôle ADMIN. Les mesures suivent l'OWASP Top 10 2021 (partie 8). |
| **RGPD** | collecter le minimum de données, informer l'utilisateur (Privacy Policy), lui permettre de supprimer son compte, limiter la durée de conservation. |
| **Évolutivité** | ajouter un nouveau jeu doit se faire en ajoutant des données, sans modifier le code. |
| **Langue** | site en anglais pour la première version. Les textes du contenu sont déjà prévus pour plusieurs langues (`"name": { "en": "…" }`). |

## Le périmètre de la première version

**Dans la version 1.0.0 :**
- les pages publiques de Silver Palace (accueil, page du jeu, 5 listes, 4 modèles de fiches, tier list, Guides « Coming soon », page 404) ;
- les comptes par email et mot de passe, les favoris, l'espace compte ;
- les pages légales (Terms, Privacy Policy, Legal notice) ;
- l'espace admin des fiches, avec le journal des modifications et le contrôle de cohérence ;
- la préparation complète de la mise en production.

**Reporté à une version suivante** (noté dans les plans d'étape) :
- la connexion avec Discord et les emails (mot de passe oublié, confirmation de l'adresse) ;
- la version française ;
- le contenu des guides ;
- la modification des jeux, des catégories et des tier lists depuis l'espace admin, et l'envoi d'images ;
- la mesure de la couverture des tests et l'analyse SonarCloud ;
- la mise en ligne elle-même, reportée pour une raison expliquée en partie 4.

## Les contraintes imposées

- **Technologies** : Java 21 et Spring Boot pour le back, PostgreSQL et MongoDB pour les données, React et Vite pour le front, Docker pour les conteneurs, GitHub Actions pour l'intégration continue. [À VÉRIFIER : qui a imposé ou validé ces choix (entreprise, tuteur, moi).]
- **Maquette** : le front doit suivre la maquette validée (partie 5). [À COMPLÉTER : qui a validé la maquette, et quand.]
- **Calendrier** : code gelé le 30/11/2026, dossier à rendre le 11/12/2026, examen le 14/12/2026.
- **Budget** : [À COMPLÉTER : budget prévu pour l'hébergement et le nom de domaine, et qui le paie. Exemple : « un VPS d'entrée de gamme, environ 5 € par mois ».]
