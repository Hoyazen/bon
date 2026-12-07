# Conception fonctionnelle

## Arborescence du site

Le site a deux grandes zones : les pages générales (accueil, compte, admin, pages légales) et les pages d'un jeu. Les adresses suivent la structure du contenu : jeu, puis rubrique, puis fiche.

```
/                                   Accueil (liste des jeux)
├── /login                          Connexion / inscription
├── /account                        Mon compte                      (connecté)
│   └── /account/favorites          Mes favoris                     (connecté)
├── /admin                          Espace admin                    (rôle ADMIN)
│   └── /admin/silver-palace/weapons            Fiches d'une rubrique
│       ├── …/new                               Nouvelle fiche
│       └── …/bloodbath/edit                    Modifier une fiche
├── /terms, /privacy, /legal        Pages légales
└── /silver-palace                  Page du jeu
    ├── /silver-palace/tier-list    Tier list
    ├── /silver-palace/guides       Guides (« Coming soon »)
    └── /silver-palace/weapons      Liste d'une rubrique (5 rubriques)
        └── /silver-palace/weapons/bloodbath    Fiche
```

Toute autre adresse affiche la page 404. Les routes sont déclarées dans `frontend/src/App.jsx`. Les adresses d'un jeu ne contiennent aucun nom écrit en dur : `/:game/:category/:slug` sert pour tous les jeux et toutes les rubriques, et les valeurs viennent de la base (sous-partie 7.6).

## Parcours utilisateur

Le schéma suivant montre comment on passe d'une page à l'autre. Il a été établi à partir des routes du front (`App.jsx`) et des liens des pages.

![Enchaînement des pages de Gamebase](../images/enchainement.png){width=13cm}

Les trois parcours principaux :
- **Consultation** : Accueil → page du jeu → liste → fiche, et la tier list qui mène aussi aux fiches.
- **Compte** : l'étoile « favori » d'une fiche, sans être connecté, mène à la connexion, puis **ramène à la fiche**. Ensuite : Mon compte → Mes favoris → fiche.
- **Administration** : Mon compte → Espace admin → fiches d'une catégorie → nouvelle fiche ou modification → fiche publique.

Deux règles de navigation :
- un visiteur ou un utilisateur USER qui ouvre une page `/admin` voit la **page 404** : le site ne révèle pas que la page existe. La vraie protection est faite par le back (401 ou 403) ;
- après une création ou une suppression, l'adresse est **remplacée** : le bouton « Retour » du navigateur ne ramène pas sur un formulaire déjà envoyé.

## Diagrammes de cas d'utilisation

Le diagramme montre trois acteurs. Chacun hérite des cas de l'acteur précédent : l'utilisateur connecté peut faire tout ce que fait le visiteur, et l'administrateur tout ce que fait l'utilisateur connecté. Un quatrième acteur, la tâche planifiée, purge chaque nuit le journal des événements de plus d'un an.

![Diagramme de cas d'utilisation de Gamebase (V1)](../images/cas-utilisation.png){width=13cm}

Quelques relations à expliquer :
- « Filtrer et rechercher dans une liste » **étend** « Consulter la liste d'une catégorie » : c'est un comportement facultatif.
- « Changer son mot de passe » et « Supprimer son compte » **incluent** « Confirmer avec son mot de passe » : être connecté ne suffit pas, le mot de passe actuel est toujours redemandé.
- « Créer », « Modifier » et « Supprimer une fiche » **incluent** « Enregistrer l'action dans le journal » : aucune modification ne peut se faire sans trace.
- La connexion avec Discord est prévue dans la base (colonne `users.discord_id`), mais elle n'est pas codée dans la V1.

## Diagrammes de séquence

J'ai choisi les deux cas les plus significatifs : la connexion, pour la sécurité, et la création d'une fiche, qui traverse toutes les couches et les deux bases.

**Connexion**

![Diagramme de séquence : connexion par email et mot de passe](../images/sequence-connexion.png){width=13cm}

Les étapes importantes :
1. Le front récupère d'abord un **token CSRF** (`GET /api/auth/csrf`) s'il n'en a pas encore. Il le renvoie dans l'en-tête `X-XSRF-TOKEN`.
2. Spring Security vérifie ce token. Sans lui, la réponse est 403.
3. `AuthService` vérifie la **limite des tentatives** (5 échecs par email, 20 par adresse IP), puis le mot de passe avec **BCrypt**. Si l'email est inconnu, BCrypt est quand même calculé sur un hash factice : la réponse prend le même temps, et on ne peut pas savoir si un email a un compte.
4. Si tout est bon, `JwtService` crée un **JWT** signé, qui contient seulement l'id, le rôle et la version du token. Il est posé dans un cookie `HttpOnly` : le JavaScript de la page ne peut pas le lire.
5. Aux requêtes suivantes, le navigateur envoie le cookie tout seul. `TokenVersionConverter` relit le compte en base à chaque requête : un token d'un compte supprimé, ou d'avant un changement de mot de passe, est refusé.

**Création d'une fiche par l'administrateur**

![Diagramme de séquence : création d'une fiche par l'administrateur](../images/sequence-creation-fiche.png){width=13cm}

Les étapes importantes :
1. Le formulaire vérifie les champs et le JSON **dans le navigateur**. En cas d'erreur, rien n'est envoyé.
2. Spring Security vérifie le token CSRF, le JWT et le **rôle ADMIN**.
3. Le contrôleur valide l'adresse et le corps (Bean Validation). Une erreur donne une réponse 400, avec un message par champ.
4. Le service écrit la fiche dans **PostgreSQL**, puis l'événement d'audit dans la **même transaction**, puis le document dans **MongoDB**.
5. Si MongoDB échoue, la transaction PostgreSQL est annulée : rien n'est créé. Si c'est le commit PostgreSQL qui échoue, le document MongoDB est supprimé (compensation).
6. Le back répond 201, et le formulaire ouvre la page de modification de la nouvelle fiche, avec le message « Entry created. ».

## Présentation des fonctionnalités

| Module | Ce que voit l'utilisateur |
|---|---|
| **Accueil** | les jeux disponibles, et les jeux à venir en « Coming soon » (non cliquables) |
| **Page du jeu** | présentation, accès aux rubriques, bloc « Latest character » : le personnage dont la date de sortie est la plus récente (caché si aucun personnage n'a de date) |
| **Listes** | une carte par fiche, triée par rareté décroissante puis par nom ; recherche par nom ; filtres par rareté et par attribut (élément et rôle pour les personnages) ; le nombre de résultats est annoncé |
| **Fiches** | une seule page de fiche, avec un modèle par rubrique : statistiques par niveau avec un slider à points d'ancrage, effets d'une arme par raffinement (R1 à R5), compétences et onglets d'un personnage, bonus d'un set d'artefacts ; un bloc n'est affiché que si ses données existent |
| **Tier list** | les personnages rangés par niveau, de SSS à D ; chaque carte mène à la fiche |
| **Compte** | inscription, connexion, déconnexion ; étoile « favori » sur chaque fiche ; page « My favorites » rangée par jeu et par catégorie ; changement de mot de passe ; suppression du compte |
| **Pages légales** | Terms, Privacy Policy, Legal notice |
| **Espace admin** | tableau des fiches d'une rubrique avec recherche ; formulaire commun à toutes les rubriques (champs communs, aperçu de l'image, éditeur JSON pour le contenu détaillé, « Copy structure from… ») ; suppression en deux temps ; « Recent changes » (le journal) ; « Data consistency » (le contrôle de cohérence) |

Sur une fiche publique, « Last updated » affiche la date de la dernière modification faite par un admin. Il n'apparaît pas sur une fiche jamais modifiée.
