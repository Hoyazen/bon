# Réalisations

J'ai choisi un ou deux extraits par catégorie, dans l'ordre du référentiel : interfaces, composants métier, accès aux données, autres composants. Les numéros de ligne correspondent à la version figée `v1.0.0`. Les lignes remplacées par `// …` sont coupées pour garder l'extrait court ; le code complet de la fonctionnalité « créer une fiche » est en annexe.

## Interfaces utilisateur

### Le formulaire d'une fiche (espace admin)

![Formulaire de création d'une arme, rempli](../images/jeu-essai/new-entry-weapon.png){width=15cm}

![Erreur affichée sous le champ Rarity, avant tout envoi](../images/jeu-essai/new-entry-error-rarity.png){width=15cm}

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

Avant l'envoi, `entryFormErrors` vérifie les champs avec les **mêmes règles que le back** (slug, rareté, chemin d'image) et lit le JSON avec `JSON.parse`. S'il y a une erreur, rien n'est envoyé et le message s'affiche sous le champ. Si le serveur refuse quand même (400 ou 409), ses messages sont rangés par champ. Ces vérifications sont un confort : la vraie validation est faite par le serveur. Après une modification, le formulaire reprend la nouvelle `version` renvoyée par le back : sans ça, un deuxième enregistrement était pris pour un conflit (écart trouvé pendant le développement, partie 10).

### Une liste filtrée à partir des données

![Liste des personnages filtrée par élément (ordinateur)](../images/liste-filtree.png){width=15cm}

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

### Responsive et accessibilité

![Accueil sur téléphone, menu burger ouvert](../images/mobile-burger.png){width=7cm}

Sous 792 px de large, la barre latérale devient un menu plein écran. Pour l'accessibilité, j'ai suivi les WCAG 2.2 et le RGAA 4.1 :
- le **focus reste toujours visible**, avec un contraste d'au moins 3:1 quand je remplace le style du navigateur (critère WCAG 2.4.7) ;
- les **onglets** de la fiche personnage suivent le modèle ARIA : rôles `tablist`, `tab`, `tabpanel`, flèches du clavier pour changer d'onglet ;
- les états sont annoncés aux lecteurs d'écran : lien actif (`aria-current`), filtre choisi (`aria-pressed`), nombre de résultats (`aria-live`) ;
- chaque champ de formulaire a un vrai `<label>`, et ses erreurs lui sont reliées par `aria-describedby` et `aria-invalid`.

Lighthouse donne un score d'accessibilité de 100 sur les 5 pages mesurées (partie 4).

## Composants métier

### Créer une fiche dans les deux bases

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

### Limiter les tentatives de connexion

`backend/src/main/java/me/gamebase/service/LoginAttemptService.java`, lignes 63 à 90 (extrait)

```java
// Vrai si la connexion doit être refusée tout de suite, sans même vérifier le mot de passe
public boolean isBlocked(String email, String ip) {
    Instant now = clock.instant();
    // Map pleine, même après nettoyage : on refuse toutes les connexions jusqu'à ce que des entrées
    // expirent (15 minutes au plus). On préfère refuser plutôt que de désactiver la protection.
    if (failures.size() >= MAX_ENTRIES) {
        removeExpired();
        if (failures.size() >= MAX_ENTRIES) {
            log.warn("Table des échecs de connexion pleine ({} entrées) : connexions refusées", MAX_ENTRIES);
            return true;
        }
    }
    return isOverLimit(EMAIL_KEY + email, MAX_FAILURES_PER_EMAIL, now)
            || isOverLimit(IP_KEY + ip, MAX_FAILURES_PER_IP, now);
}
// …
// Connexion réussie : on oublie les échecs de cet email.
// Pas ceux de l'IP : un attaquant qui connaît UN bon mot de passe ne doit pas pouvoir remettre
// son compteur à zéro entre deux séries d'essais sur d'autres comptes.
public void recordSuccess(String email) {
    failures.remove(EMAIL_KEY + email);
}
```

Ce service protège contre la **force brute** : après 5 échecs pour un email ou 20 pour une adresse IP, la connexion est refusée (429) pendant 15 minutes, même avec le bon mot de passe. Les compteurs sont dans une table en mémoire, sans dépendance en plus. La table est **bornée** (10 000 entrées) et nettoyée toutes les 5 minutes : un attaquant ne peut pas la faire grossir sans fin. L'heure vient d'une `Clock`, que les tests avancent à la main.

## Composants d'accès aux données SQL

### Une requête JPQL qui crée directement un DTO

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

### Supprimer en une seule requête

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

## Composants d'accès aux données NoSQL

### Le document MongoDB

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

### Une projection pour ne lire que les clés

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

`MongoRepository` fonctionne comme `JpaRepository` : les méthodes dérivées de leur nom deviennent des requêtes MongoDB. `findByGameAndCategory` charge les détails d'une liste en **une seule requête** au lieu d'une par fiche (problème « N+1 »). `findAllKeys` est l'équivalent MongoDB de la requête JPQL vue plus haut : la projection `fields` ne renvoie que les clés.

### Valider le contenu libre (injection NoSQL)

`backend/src/main/java/me/gamebase/dto/EntryDataValidator.java`, lignes 31 et 63 à 67

```java
private static final Pattern KEY = Pattern.compile("^[A-Za-z0-9_-]{1,64}$");
// …
for (Map.Entry<?, ?> field : map.entrySet()) {
    // La clé n'est jamais recopiée dans le message tant qu'elle n'est pas vérifiée
    if (!(field.getKey() instanceof String key) || !KEY.matcher(key).matches()) {
        return at(path, "keys must contain only letters, digits, '_' and '-' (max 64)");
    }
```

Dans MongoDB, une clé qui commence par `$` est un opérateur (`$where`, `$set`) et un `.` désigne un chemin. Ce validateur parcourt tout `data` et refuse ces clés : c'est la protection contre l'**injection NoSQL**. Il limite aussi la profondeur (10 niveaux) et la taille (environ 100 000 caractères). Le message d'erreur ne recopie jamais une clé refusée, car Bean Validation interprète `{…}` et `${…}` dans les messages (CWE-917).

## Autres composants

### Le contrôleur de création d'une fiche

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

Le contrôleur ne contient aucune règle métier : il valide et transmet. Les slugs de l'adresse sont validés (`@Pattern`, `@Size`), et le corps aussi (`@Valid`). L'id de l'admin vient du **token**, jamais du corps : c'est lui qui est écrit dans le journal. Le jeu et la catégorie viennent de l'adresse, et `EntryCreateRequest` ne contient que les champs modifiables : un champ en plus dans le JSON est ignoré (protection contre le *mass assignment*).

### Les favoris sans faille IDOR

`backend/src/main/java/me/gamebase/controller/FavoriteController.java`, lignes 51 à 60

```java
// PUT /api/me/favorites/silver-palace/weapons/bloodbath -> 204. PUT plutôt que POST :
// la ressource a une adresse fixe, et l'envoyer deux fois ne crée pas deux favoris.
@PutMapping("/{game}/{category}/{slug}")
public ResponseEntity<Void> addFavorite(@AuthenticationPrincipal Jwt jwt,
        @PathVariable @Size(max = SlugRules.MAX) @Pattern(regexp = SlugRules.REGEX, message = SlugRules.MESSAGE) String game,
        @PathVariable @Size(max = SlugRules.MAX) @Pattern(regexp = SlugRules.REGEX, message = SlugRules.MESSAGE) String category,
        @PathVariable @Size(max = SlugRules.MAX) @Pattern(regexp = SlugRules.REGEX, message = SlugRules.MESSAGE) String slug) {
    favoriteService.addFavorite(CurrentUser.id(jwt), game, category, slug);
    return ResponseEntity.noContent().build();
}
```

Il n'existe pas de route du type `/api/users/{id}/favorites`, où il suffirait de changer le numéro pour agir sur le compte d'un autre (faille **IDOR**). L'utilisateur vient toujours de son token signé (`CurrentUser.id(jwt)`). Un test d'intégration le vérifie entre deux comptes.

### La chaîne de filtres de Spring Security

`backend/src/main/java/me/gamebase/config/SecurityConfig.java`, lignes 88 à 106 (extrait)

```java
.csrf(csrf -> csrf.spa()
        .csrfTokenRepository(csrfRepository)
        .withObjectPostProcessor(new ObjectPostProcessor<CsrfFilter>() {
            @Override
            public <O extends CsrfFilter> O postProcess(O filter) {
                filter.setRequireCsrfProtectionMatcher(CsrfFilter.DEFAULT_CSRF_MATCHER);
                return filter;
            }
        }))
.cors(Customizer.withDefaults())
// Règles d'accès, lues dans l'ordre : la première qui correspond s'applique
.authorizeHttpRequests(auth -> auth
        .requestMatchers(PUBLIC_ROUTES).permitAll()
        // Espace admin (étape 4) : 401 pour un visiteur, 403 pour un USER
        .requestMatchers(ADMIN_ROUTES).hasRole("ADMIN")
        .anyRequest().authenticated())
```

Les règles d'accès appliquent le **refus par défaut** : une route oubliée dans la liste des routes publiques est protégée, pas ouverte (`anyRequest().authenticated()`). Les routes `/api/admin/**` sont réservées au rôle ADMIN. Le post-processeur du filtre CSRF corrige un comportement de Spring Security que j'ai découvert pendant le projet : son support JWT désactive la protection CSRF dès qu'une requête contient un token. Ici, le token est dans un cookie, que le navigateur envoie tout seul : la protection reste nécessaire. Un test prouve que la correction sert (partie 12).
