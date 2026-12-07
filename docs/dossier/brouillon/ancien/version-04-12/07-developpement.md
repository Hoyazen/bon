# Développement de l'application

Les numéros de ligne des extraits correspondent à la version figée `v1.0.0`. Les lignes remplacées par `// …` sont coupées pour garder l'extrait court. Le code complet de la fonctionnalité « créer une fiche » est en annexe 13.4.

## Développement du Front-End

Le front est organisé autour de **pages génériques** :
- une seule page de liste (`CategoryPage`) sert aux 5 rubriques ;
- une seule page de fiche (`EntryPage`) choisit son modèle (arme, epiphany, artefact, personnage) selon la catégorie, et n'affiche un bloc que si ses données existent ;
- chaque page est chargée à la demande avec `React.lazy` : le navigateur ne télécharge que le JavaScript de la page ouverte ;
- les données arrivent par un seul hook de chargement (`useApiData`), qui annule la requête si on quitte la page avant la réponse.

**Une liste filtrée à partir des données**

![Liste des personnages filtrée par élément (ordinateur)](../images/liste-filtree.png){width=13cm}

`frontend/src/pages/CategoryPage.jsx`, lignes 105 à 120

```jsx
// Les filtres de la catégorie (table category_filters, renvoyés par l'API), avec leurs boutons.
// Comme pour la rareté, un groupe qui n'a qu'une seule valeur ne servirait à rien : il est caché.
const filterGroups = category.filters
  .map((filter) => ({ filter, options: filterOptions(game, filter, entries) }))
  .filter((group) => group.options.length >= 2)
const hasFilters = rarityButtons || filterGroups.length > 0

// Filtrage dans le navigateur : la liste est courte, c'est instantané et sans appel à l'API.
// Tous les filtres se combinent. La recherche ignore les majuscules et les espaces autour du texte.
const search = query.trim().toLowerCase()
const shown = entries.filter((entry) =>
  matchesRarity(entry, rarity) &&
  // every : la fiche doit correspondre à chaque filtre choisi (un filtre à null est ignoré)
  category.filters.every((filter) =>
    !selected[filter.attribute] || entry.attributes[filter.attribute] === selected[filter.attribute]) &&
  (!search || entry.name.toLowerCase().includes(search)))
```

Les filtres ne sont pas écrits dans le code : ils viennent de la table `category_filters`, renvoyée par l'API. Les personnages ont un filtre « Element » et un filtre « Role », les armes n'en ont pas, et un nouveau jeu peut avoir les siens sans changer le front. Le filtrage se fait dans le navigateur, car une catégorie contient quelques dizaines de fiches : pas d'appel à l'API à chaque lettre tapée.

## Développement du Back-End

Le back suit les couches présentées en 6.2. Le contrôleur ne contient aucune règle métier : il valide et transmet au service. L'exemple de la création d'une fiche :

`backend/src/main/java/me/gamebase/controller/AdminEntryController.java`, lignes 47 à 56

```java
// POST /api/admin/games/silver-palace/weapons -> 201 avec la fiche créée ;
// 400 si le corps est invalide, 404 si le jeu ou la catégorie n'existe pas, 409 si le slug est pris
@PostMapping
public ResponseEntity<AdminEntryDto> createEntry(@AuthenticationPrincipal Jwt jwt,
        @PathVariable @Size(max = SlugRules.MAX) @Pattern(regexp = SlugRules.REGEX, message = SlugRules.MESSAGE) String game,
        @PathVariable @Size(max = SlugRules.MAX) @Pattern(regexp = SlugRules.REGEX, message = SlugRules.MESSAGE) String category,
        @Valid @RequestBody EntryCreateRequest request) {
    AdminEntryDto created = adminEntryService.createEntry(CurrentUser.id(jwt), game, category, request);
    return ResponseEntity.status(HttpStatus.CREATED).body(created);
}
```

Les slugs de l'adresse sont validés (`@Pattern`, `@Size`), et le corps aussi (`@Valid`). L'id de l'admin vient du **token**, jamais du corps : c'est lui qui est écrit dans le journal. Le jeu et la catégorie viennent de l'adresse, et `EntryCreateRequest` ne contient que les champs modifiables : un champ en plus dans le JSON est ignoré (protection contre le *mass assignment*).

Trois choix communs à tout le back :
- **les erreurs sont des exceptions métier** (`NotFoundException`, `ConflictException`), transformées en réponses par `GlobalExceptionHandler` (sous-partie 6.6) : les services ne connaissent pas HTTP ;
- **l'heure vient d'une `Clock` injectée** (`TimeConfig`) : les tests utilisent une horloge fixe ;
- **les logs ne contiennent jamais** de mot de passe ni de texte venu de l'extérieur sans contrôle (sous-partie 8.3).

## Développement des composants métier

**Créer une fiche dans les deux bases**

`backend/src/main/java/me/gamebase/service/AdminEntryService.java`, lignes 69 à 96 (extrait)

```java
@Transactional
public AdminEntryDto createEntry(long adminId, String game, String category, EntryCreateRequest request) {
    Category target = entryService.findCategory(game, category);
    String slug = request.slug();
    if (entryRepository.findByCategoryIdAndSlug(target.getId(), slug).isPresent()) {
        throw new ConflictException(SLUG_TAKEN);
    }
    // 1. PostgreSQL : la fiche et sa trace
    Entry entry = new Entry(target, slug, request.name().strip(), request.rarity(), blankToNull(request.image()));
    // …
    try {
        entryRepository.saveAndFlush(entry);
    } catch (DataIntegrityViolationException exception) {
        throw new ConflictException(SLUG_TAKEN);
    }
    auditService.record(adminId, AuditAction.CREATE, game, category, slug, entry.getId(), null);

    // 2. MongoDB, puis la compensation si PostgreSQL annule plus tard
    writeData(game, category, slug, request.data());
    log.info("Admin {} created entry {}/{}/{}", adminId, game, category, slug);
    return AdminEntryDto.from(entry, game, category, request.data());
}
```

C'est l'application de la règle « PostgreSQL décide, MongoDB suit ». `saveAndFlush` envoie l'`INSERT` tout de suite : si un autre admin vient de créer le même slug, la contrainte `uq_entries_category_slug` le refuse ici, **avant** d'écrire dans MongoDB, et l'erreur devient un 409. L'événement d'audit est écrit dans la **même transaction** : une fiche et sa trace sont validées ou annulées ensemble. Si MongoDB échoue dans `writeData`, l'exception sort de la méthode `@Transactional` et Spring annule PostgreSQL.

`backend/src/main/java/me/gamebase/service/AdminEntryService.java`, lignes 179 à 191

```java
private void writeData(String game, String category, String slug, Map<String, Object> data) {
    EntryDetail detail = entryDetailRepository.findByGameAndCategoryAndSlug(game, category, slug).orElse(null);
    // null : pas de document avant cette écriture
    Map<String, Object> previous = detail == null ? null : detail.getData();
    if (detail == null) {
        detail = new EntryDetail(game, category, slug, data);
    } else {
        detail.setData(data);
    }
    entryDetailRepository.save(detail);

    transactionHooks.afterRollback(() -> restoreData(game, category, slug, previous));
}
```

Après une écriture MongoDB réussie, le service enregistre auprès de la transaction l'action qui la défait (`afterRollback`). Si le commit PostgreSQL échoue ensuite, l'ancien contenu est remis, ou le document est supprimé s'il n'existait pas : c'est une **compensation**. Elle n'est enregistrée qu'après une écriture réussie : si MongoDB a échoué, il n'y a rien à défaire.

**Limiter les tentatives de connexion**

`LoginAttemptService` protège la connexion contre la **force brute** : après 5 échecs pour un email ou 20 pour une adresse IP, la connexion est refusée (429) pendant 15 minutes, même avec le bon mot de passe. Les compteurs sont dans une table en mémoire, sans dépendance en plus. La table est **bornée** (10 000 entrées) et nettoyée toutes les 5 minutes : un attaquant ne peut pas la faire grossir sans fin. Si elle est pleine malgré le nettoyage, le service refuse les connexions plutôt que de désactiver la protection. Une connexion réussie efface les échecs de l'email, mais pas ceux de l'adresse IP : un attaquant qui connaît un bon mot de passe ne peut pas remettre son compteur à zéro. L'heure vient d'une `Clock`, que les tests avancent à la main.

## Accès aux données SQL

**Une requête JPQL qui crée directement un DTO**

`backend/src/main/java/me/gamebase/repository/EntryRepository.java`, lignes 32 à 40

```java
// Les trois slugs de toutes les fiches, pour le contrôle de cohérence avec MongoDB (admin, 4e).
// "new EntryKeyDto(...)" : JPQL crée directement le record, sans charger les entités entières
// (une seule requête avec deux jointures, seulement trois colonnes lues).
@Query("""
        SELECT new me.gamebase.dto.EntryKeyDto(g.slug, c.slug, e.slug)
        FROM Entry e JOIN e.category c JOIN c.game g
        ORDER BY g.slug, c.slug, e.slug
        """)
List<EntryKeyDto> findAllKeys();
```

Pour comparer les deux bases, je n'ai besoin que des trois clés de chaque fiche. Cette requête JPQL ne lit que trois colonnes, en une seule requête avec deux jointures, au lieu de charger toutes les entités. Les autres méthodes du repository sont **dérivées de leur nom** (`findByCategoryIdAndSlug`) : Spring Data écrit la requête avec des paramètres. Aucun SQL n'est construit en collant des chaînes, ce qui protège contre l'injection SQL.

**Supprimer en une seule requête**

`backend/src/main/java/me/gamebase/repository/AuditEventRepository.java`, lignes 17 à 24

```java
// Purge (RGPD, conservation limitée à un an) : DELETE FROM audit_events WHERE created_at < ?
// Une seule requête, qui utilise l'index idx_audit_events_created_at. Une méthode dérivée
// (deleteByCreatedAtBefore) chargerait d'abord chaque ligne en mémoire pour la supprimer une par une.
// @Modifying : la requête modifie la base, Spring renvoie le nombre de lignes supprimées.
// :limit est un paramètre, jamais collé dans la requête.
@Modifying
@Query("DELETE FROM AuditEvent e WHERE e.createdAt < :limit")
int deleteOlderThan(@Param("limit") Instant limit);
```

La Privacy Policy annonce que le journal des admins est gardé un an. Une tâche planifiée appelle cette méthode chaque nuit. J'ai écrit la requête moi-même, car la méthode dérivée équivalente chargerait chaque ligne avant de la supprimer. `:limit` est un paramètre nommé.

## Accès aux données NoSQL

**Le document MongoDB**

`backend/src/main/java/me/gamebase/model/EntryDetail.java`, lignes 16 à 37 (extrait)

```java
@Document(collection = "entry_details")
// Index unique sur les trois champs : MongoDB refuse deux détails pour la même fiche.
@CompoundIndexes({
    @CompoundIndex(name = "uq_entry_details_game_category_slug",
                   def = "{ 'game': 1, 'category': 1, 'slug': 1 }",
                   unique = true)
})
public class EntryDetail {
    @Id
    private String id;

    private String game;
    private String category;
    private String slug;

    // Contenu libre : stats, effets, textes traduits ({ "name": { "en": "..." } }), ...
    // Une Map accepte n'importe quelle forme, sans avoir à créer une classe par type de fiche.
    private Map<String, Object> data;
```

Les trois champs de la racine font le lien avec PostgreSQL. L'**index unique composé** garantit un seul document par fiche. Tout le contenu propre à la catégorie est rangé dans `data`, une `Map` : Spring Data accepte n'importe quelle forme à l'intérieur, sans une classe Java par type de fiche.

**Une projection pour ne lire que les clés**

`backend/src/main/java/me/gamebase/repository/EntryDetailRepository.java`, lignes 16 à 32 (extrait)

```java
// { game: ?, category: ?, slug: ? } : utilise l'index unique uq_entry_details_game_category_slug
Optional<EntryDetail> findByGameAndCategoryAndSlug(String game, String category, String slug);

// { game: ?, category: ? } : tous les détails d'une catégorie en une seule requête (pour les listes).
List<EntryDetail> findByGameAndCategory(String game, String category);

// value = "{}" : aucun filtre. fields : « projection », MongoDB ne renvoie que game, category et slug
// (data reste null) ; un document peut peser jusqu'à 100 Ko, inutile de tout lire.
@Query(value = "{}", fields = "{ 'game': 1, 'category': 1, 'slug': 1 }",
       sort = "{ 'game': 1, 'category': 1, 'slug': 1 }")
List<EntryDetail> findAllKeys();
```

`MongoRepository` fonctionne comme `JpaRepository` : les méthodes dérivées de leur nom deviennent des requêtes MongoDB. `findByGameAndCategory` charge les détails d'une liste en **une seule requête** au lieu d'une par fiche (problème « N+1 »). `findAllKeys` est l'équivalent MongoDB de la requête JPQL vue en 7.4 : la projection `fields` ne renvoie que les clés.

## Gestion des données liées aux jeux

**« Des données, pas du code »**

C'est la règle la plus structurante du projet. Tout ce qui change d'un jeu à l'autre vient de la base, et le front ne contient aucun nom de catégorie :

| Donnée | Où | Effet sur le site |
|---|---|---|
| `card_style` (`portrait`, `card`, `contain`, `tile`) | `categories` (V6, V7) | forme des cartes d'une liste |
| `has_details` | `categories` (V6) | fiches cliquables ou non (les catalysts n'ont pas de page) |
| filtres d'une liste | table `category_filters` (V7) | boutons « Element », « Role »… |
| `intro`, `item_name`, `position` | `categories` (V2, V4) | phrase de la liste, nom d'une fiche au singulier, ordre des rubriques |
| `notice`, `tagline`, « Coming soon » | `games` (V5, V8) | avertissement sur les données, sous-titre, jeu à venir |
| `release_date` | `entries` (V3) | bloc « Latest character » |
| `attributes` des listes | MongoDB (`data`) | valeurs utilisées par les filtres (`element`, `role`…) |

La preuve : **Genshin Impact a été ajouté à l'accueil sans une ligne de code**, avec ce seul fichier :

`backend/src/main/resources/db/seed/genshin-impact.json`, fichier complet

```json
{
  "slug": "genshin-impact",
  "name": "Genshin Impact",
  "description": null,
  "logo": "/images/genshin-impact/logo/genshin-impact.svg",
  "banner": "/images/genshin-impact/background/genshin-impact.webp",
  "notice": null,
  "tagline": null,
  "comingSoon": true,
  "categories": []
}
```

**Le chargement des données des jeux**

Les données de chaque jeu sont écrites dans **un fichier JSON par jeu** (`db/seed/<jeu>.json`), chargé par la classe `DevDataSeeder`. Ce fichier remplit à la fois PostgreSQL (jeu, catégories, filtres, fiches) et MongoDB (détail des fiches, dans `data`) : une fiche n'est écrite qu'à un seul endroit, donc les deux bases ne peuvent pas se contredire.
- **Relançable sans doublon** : chaque élément est cherché par son slug, mis à jour s'il existe, créé sinon (« upsert »). Les ids ne changent pas, donc les favoris et les tier lists restent valides. Tout supprimer puis tout recréer aurait effacé ces données à cause des `ON DELETE CASCADE`.
- **Jamais au démarrage en production** : le chargeur n'existe qu'avec le profil `dev` (développement) ou `seed` (chargement des données de départ en production, lancé une fois à la main, sous-partie 10.5).
- **Testé** : un test lance le chargement deux fois et vérifie qu'il n'y a ni doublon ni changement d'id.

**Les images**

Les images ne sont jamais stockées en base : la base garde seulement le chemin (`/images/silver-palace/weapons/bloodbath.webp`). Les fichiers sont en WebP, rangés par jeu et par rubrique, et nommés d'après le slug. Un script (`npm run images`) crée des versions réduites (`bloodbath.320w.webp`), que le front choisit selon la taille de l'écran avec `srcset`. Un test (`images.test.js`) vérifie que chaque image attendue par les données existe, avec toutes ses versions.

## Développement de l'espace d'administration

L'espace admin permet de gérer les fiches sans toucher à la base à la main : un tableau des fiches de chaque rubrique avec une recherche, un **formulaire commun à toutes les rubriques**, la suppression en deux temps, le journal « Recent changes » et le contrôle de cohérence « Data consistency ».

![Formulaire de création d'une arme, rempli](../images/jeu-essai/new-entry-weapon.png){width=13cm}

Le formulaire a les champs communs à toutes les fiches (slug, nom, nom court, rareté, image, date de sortie), un aperçu de l'image, et une zone **JSON** pour le contenu détaillé, dont la forme change d'une rubrique à l'autre. À la création, « Copy structure from… » remplit la zone JSON avec le contenu d'une autre fiche de la même catégorie, à adapter ensuite : on ne part pas d'une zone vide.

`frontend/src/pages/AdminEntryPage.jsx`, lignes 183 à 214 (extrait)

```jsx
async function handleSubmit(event) {
  event.preventDefault()
  const found = entryFormErrors(values, isNew)
  setErrors(found)
  // … (remise à zéro des messages)
  // JSON invalide ou champ faux : rien n'est envoyé
  if (Object.keys(found).length > 0) return

  setSending(true)
  try {
    const saved = await onSave(entryRequestBody(values, { isNew, version }))
    // Modification : le formulaire reprend la fiche enregistrée et sa nouvelle version,
    // pour qu'un deuxième enregistrement ne soit pas pris pour un conflit
    if (saved) {
      setValues(entryToValues(saved))
      setVersion(saved.version)
      setNotice('Changes saved.')
    }
  } catch (error) {
    // 400 : un message sous chaque champ (y compris data, avec le chemin de l'erreur) ;
    // 409 à la création : slug déjà pris, sous le champ slug ;
    // 409 à la modification : la fiche a changé, message général et bouton « Reload »
    const state = formErrorState(error, isNew ? 'slug' : undefined)
    setErrors(state.errors)
    setMessage(state.message)
    setConflict(!isNew && error instanceof ApiError && error.status === 409)
  } finally {
    setSending(false)
  }
}
```

Avant l'envoi, `entryFormErrors` vérifie les champs avec les **mêmes règles que le back** (slug, rareté, chemin d'image) et lit le JSON avec `JSON.parse`. S'il y a une erreur, rien n'est envoyé et le message s'affiche sous le champ (captures en annexe 13.1). Si le serveur refuse quand même (400 ou 409), ses messages sont rangés par champ. Ces vérifications sont un confort : la vraie validation est faite par le serveur. Après une modification, le formulaire reprend la nouvelle `version` renvoyée par le back : sans ça, un deuxième enregistrement était pris pour un conflit (sous-partie 9.7).

Les choix importants de l'espace admin :

| Choix | Pourquoi |
|---|---|
| Rôle ADMIN donné par un script SQL, pas par l'API | il faut déjà avoir accès au serveur ; un bug de l'application ne peut pas donner les droits |
| Slug non modifiable, jeu et catégorie lus dans l'adresse | le slug est la clé des deux bases et le nom des images ; le corps ne peut pas déplacer une fiche |
| Éditeur JSON commun plutôt qu'un formulaire par catégorie | un seul formulaire pour tous les jeux, aucune dépendance ; le serveur vérifie tout |
| Choix d'une image existante, pas d'envoi de fichiers | aucune surface d'attaque liée aux fichiers envoyés (SVG piégé, traversée de répertoire) |
| Verrou optimiste (`version`, réponse 409) | deux admins ne peuvent pas écraser leurs modifications sans le savoir |
| Journal dans la même transaction, sans clé étrangère vers la fiche | pas de modification sans trace, et la trace reste après la suppression |

## Communication entre le Front-End et le Back-End

Le front et le back échangent du **JSON** par HTTP. Toutes les requêtes passent par un seul fichier, `frontend/src/api/client.js`, le **seul** endroit du front qui utilise `fetch`. Les autres fichiers de `api/` (jeux, fiches, compte, favoris, admin) ne font qu'appeler ses deux fonctions : `getJson` pour lire, `sendJson` pour écrire.

`frontend/src/api/client.js`, lignes 73 à 92

```javascript
// Envoie une requête qui modifie quelque chose (POST, PUT, DELETE) et renvoie le JSON de la réponse,
// ou null si la réponse est vide (204).
// Le token CSRF est recopié dans l'en-tête X-XSRF-TOKEN : un autre site peut faire envoyer nos cookies
// par le navigateur, mais il ne peut ni lire ce cookie ni écrire cet en-tête, donc sa requête est refusée.
// body (facultatif) : objet envoyé en JSON.
export async function sendJson(method, path, body) {
  const headers = { Accept: 'application/json', [CSRF_HEADER]: (await csrfToken()) ?? '' }
  if (body !== undefined) headers['Content-Type'] = 'application/json'

  const response = await fetch(`/api${path}`, {
    method,
    headers,
    body: body === undefined ? undefined : JSON.stringify(body),
  })

  if (!response.ok) {
    throw await toApiError(response)
  }
  return response.status === 204 ? null : response.json()
}
```

Chaque écriture ajoute le token CSRF (sous-partie 8.3). Une réponse d'erreur au format ProblemDetail devient une `ApiError`, qui garde le code HTTP et les erreurs par champ : les pages s'en servent pour afficher la page 404 ou un message sous un champ.

- **Une seule origine** : en développement, le proxy de Vite transmet `/api` au back ; en production, Caddy fait de même. Le navigateur ne parle qu'à un seul serveur : pas de requête entre deux origines.
- **Le cookie de connexion** (`HttpOnly`) n'est jamais lu par le front : le navigateur l'envoie tout seul avec chaque requête vers `/api`.
- **Les erreurs réseau** (back arrêté, réponse vide) donnent un message général au lieu de bloquer la page.
