# Conception graphique

## Identité visuelle et charte graphique

L'identité visuelle de Gamebase vient de la maquette (sous-partie 5.2). C'est un thème **sombre**, qui met en valeur les illustrations des jeux, avec **une seule couleur d'accent**, l'orange `#FF6B2C`.

Toutes les couleurs, la police et les tailles communes sont écrites **une seule fois**, sous forme de variables CSS, dans `frontend/src/styles/tokens.css`. Les autres fichiers CSS utilisent ces variables (`var(--color-accent)`) : changer une couleur se fait à un seul endroit.

| Rôle | Variable | Valeur |
|---|---|---|
| Fond de page | `--color-bg` | `#0C0D10` |
| Fond des blocs (cartes, panneaux) | `--color-surface` | `#111216` |
| Bordures | `--color-border` | `#22242B` |
| Texte principal | `--color-text` | `#ECEAE4` |
| Texte secondaire | `--color-text-muted` | `#A3A3AC` |
| Accent (lien actif, focus, boutons) | `--color-accent` | `#FF6B2C` |
| Rareté 5, 4 et 3 étoiles | `--color-rarity-5/4/3` | `#F2B84B`, `#A98BFF`, `#6FA8DC` |
| Erreurs des formulaires | `--color-error` | `#F07A7A` |
| Niveaux de la tier list | `--color-tier-sss` à `--color-tier-d` | du rouge `#E57373` au bleu `#5F9FE0` |

- **Police** : Inter Tight, **hébergée par le site** et non chargée depuis Google Fonts (sous-partie 8.5).
- **Couleur des erreurs** : la maquette ne dessinait pas les erreurs, et l'orange était déjà la couleur du focus. J'ai choisi un rouge doux, dont le contraste est de 7,2:1 sur le fond de page, au-dessus des 4,5:1 demandés par le WCAG (critère 1.4.3).
- **Marges** : `--page-gutter: clamp(20px, 4vw, 40px)`, soit 20 px sur téléphone et jusqu'à 40 px sur grand écran.

![Charte graphique (1) : couleurs et typographie](../images/charte-graphique-1.png){width=13cm}

![Charte graphique (2) : composants et états (survol, actif, focus)](../images/charte-graphique-2.png){width=13cm}

## Wireframes et maquettes

La maquette contient un fichier par page : accueil, connexion, page du jeu, les 5 listes, la tier list et un modèle pour chaque type de fiche (personnage, arme, artefact, epiphany). Elle fixe la structure, les couleurs, les espacements, les tailles de police, les survols et les règles responsive. Elle est la référence obligatoire du front : chaque page a été codée en l'ouvrant à côté.

[À COMPLÉTER : qui a réalisé la maquette, avec quel outil, et qui l'a validée, à quelle date. Exemple : « La maquette a été réalisée par [nom] avec [outil], puis validée par mon tuteur le JJ/MM/2026. Je ne l'ai pas modifiée ensuite : elle sert de référence. »]

[À VÉRIFIER : des wireframes ou des croquis ont-ils été faits avant la maquette ? Si oui, en montrer un ; sinon, dire que la maquette a directement servi de wireframe.]

![Maquette de la page d'accueil (ordinateur)](../images/maquette-accueil.png){width=13cm}

![Maquette de la fiche d'un personnage](../images/maquette-fiche.png){width=13cm}

La maquette de la liste des personnages est en annexe 13.1, avec les écrans de l'espace admin, qui n'a pas de maquette.

**Les écarts avec la maquette, et pourquoi**

| Écart | Raison |
|---|---|
| Le contenu occupe toute la largeur à droite de la barre latérale, sans largeur maximale de 1240 px | sur un écran de 1920 px, la maquette laissait environ 220 px vides de chaque côté |
| Filtre d'élément sans « Ferrugo » | les boutons de filtre viennent des données, et aucun personnage n'a cet élément |
| Onglet « Review » de la fiche personnage en « Coming soon » | la maquette ne contenait que des textes de remplacement : je n'invente pas de contenu |
| Couleur des erreurs des formulaires en rouge doux (`#F07A7A`) | la maquette ne dessine pas les erreurs, et l'orange était déjà la couleur du focus |
| Bouton Discord désactivé | la connexion Discord n'est pas codée dans la V1 : pas de bouton qui ne fait rien |

Ces écarts sont notés dans `docs/journal.md` (bilan de l'étape 2). [À COMPLÉTER : préciser s'ils ont été validés, et par qui.]

## Expérience utilisateur (UX)

Mes choix d'expérience utilisateur suivent une idée simple : le joueur vient chercher une information, il doit l'obtenir vite et sans surprise.

- **Peu de clics** : accueil → jeu → liste → fiche. La recherche et les filtres d'une liste répondent instantanément, sans recharger la page.
- **Pas de lien mort** : les pages qui n'existent pas encore sont écrites en texte simple, les jeux à venir ne sont pas des liens, le bouton Discord est désactivé.
- **Pas de contenu inventé** : quand la maquette n'avait qu'un texte de remplacement, le bloc est caché ou affiche « Coming soon ». Une fiche incomplète n'a pas de bloc vide.
- **Le parcours reprend où il s'était arrêté** : un visiteur qui clique sur l'étoile « favori » passe par la connexion, puis revient sur la fiche.
- **Les erreurs sont expliquées au bon endroit** : dans un formulaire, le message apparaît sous le champ concerné, avant même l'envoi quand c'est possible.
- **Les actions graves demandent une confirmation** : supprimer son compte redemande le mot de passe ; supprimer une fiche se fait en deux temps, avec un rappel de ce qui sera perdu.
- **Les cas d'erreur ont leur page** : fiche inconnue (404), API injoignable, fiche sans détail. Une erreur dans l'affichage d'une fiche est rattrapée (*error boundary*) au lieu de laisser une page blanche.

## Interface utilisateur (UI)

Chaque élément qui se répète dans la maquette est devenu **un seul composant React**, avec son fichier CSS : barre latérale, barre du haut, fil d'Ariane, cartes, slider, onglets, champ de formulaire, en-tête de page, pied de page. Le dossier `frontend/src/components/` en contient une quarantaine.

- **Deux mises en page** entourent les pages : `GameLayout` pour les pages d'un jeu (barre latérale avec les rubriques), `SiteLayout` pour l'accueil, la connexion, le compte et l'admin.
- **Les cartes ont quatre formes**, choisies par la base pour chaque rubrique (`card_style`) : `portrait` (personnages), `card`, `contain` et `tile` (sous-partie 7.6).
- **Les états des liens de navigation** : gris par défaut, blanc au survol, orange quand ils sont actifs. Les survols sont discrets, sans contour orange.
- **Les pages sans maquette** (Guides, page 404, espace compte, pages légales, espace admin) reprennent les composants existants : elles ont le même aspect que le reste du site sans design inventé.

## Responsive design et accessibilité

![Accueil sur téléphone, menu burger ouvert](../images/mobile-burger.png){width=7cm}

**Responsive** : sous 792 px de large, la barre latérale devient un menu « burger » plein écran. Les grilles de cartes s'adaptent à la largeur, et un tableau qui aurait défilé sur téléphone devient une liste de cartes, en gardant sa structure de tableau pour le lecteur d'écran. J'ai vérifié chaque page en mode téléphone dans le navigateur.

**Accessibilité** : j'ai suivi les WCAG 2.2 et le RGAA 4.1 :
- le **focus reste toujours visible**, avec un contraste d'au moins 3:1 quand je remplace le style du navigateur (critère WCAG 2.4.7) ;
- les **onglets** de la fiche personnage suivent le modèle ARIA : rôles `tablist`, `tab`, `tabpanel`, flèches du clavier pour changer d'onglet ; les sliders s'utilisent au clavier et sont annoncés (« R3 ») ;
- les états sont annoncés aux lecteurs d'écran : lien actif (`aria-current`), filtre choisi (`aria-pressed`), nombre de résultats (`aria-live`) ;
- la structure est lisible : titres dans l'ordre, listes `<ul>` et `<dl>`, texte alternatif pour les images de contenu et `alt=""` pour les images décoratives ;
- chaque champ de formulaire a un vrai `<label>` et un `autocomplete`, et ses erreurs lui sont reliées par `aria-describedby` et `aria-invalid`.

Lighthouse donne un score d'accessibilité de **100 sur les 5 pages mesurées** (sous-partie 9.7). [À VÉRIFIER : le site n'a pas été testé avec un vrai lecteur d'écran ; le dire tel quel si c'est toujours le cas.]
