# Annexes {-}

Les annexes concernent la fonctionnalité la plus représentative du projet : **la création d'une fiche par l'administrateur** (parties 7 et 10). Le code vient de la version figée `v1.0.0`. Les fichiers longs sont coupés aux parties utiles : les lignes indiquées permettent de les retrouver dans le dépôt. Les lignes `import` ne sont pas reproduites.

## Annexe A : écrans de l'espace admin {-}

L'espace admin n'a pas de maquette (`docs/plan-etape-4.md`, partie 6 « Design »). Ses écrans reprennent les composants des pages maquettées : l'en-tête `PageHero`, les champs `FormField`, les titres `SectionHeading`, les boutons et les couleurs du site. Le formulaire est le même pour la création et la modification, pour toutes les catégories ; le contenu propre à chaque catégorie s'écrit en JSON dans la zone « Data ».

![Slug invalide (majuscules et espace) : erreur sous le champ, rien n'est envoyé](../images/jeu-essai/new-entry-slug-error-maj-space.png){width=14cm}

![JSON mal formé : erreur sous la zone Data, rien n'est envoyé](../images/jeu-essai/new-entry-error-json.png){width=14cm}

![Suppression en deux temps : la confirmation rappelle ce qui sera perdu](../images/jeu-essai/delete-entry.png){width=14cm}

## Annexe B : code de l'interface {-}

Le formulaire commun (`EntryForm`) : son état et l'envoi. Les règles de vérification dans le navigateur (`adminRules.js`) reprennent celles du back, avec les mêmes messages. Les appels à l'API passent tous par `sendJson`, qui ajoute le token CSRF.

`frontend/src/pages/AdminEntryPage.jsx`, lignes 149 à 214

```jsx
function EntryForm({ game, category, isNew = false, initialValues, initialVersion, initialNotice = null,
  onSave, onReload, submitLabel }) {
  const [values, setValues] = useState(initialValues)
  const [version, setVersion] = useState(initialVersion)
  const [errors, setErrors] = useState({})
  const [message, setMessage] = useState(null)
  const [notice, setNotice] = useState(initialNotice)
  // Vrai après un 409 en modification : la fiche a changé depuis l'ouverture du formulaire
  const [conflict, setConflict] = useState(false)
  const [sending, setSending] = useState(false)

  function update(event) {
    setValues({ ...values, [event.target.name]: event.target.value })
  }

  // Le slug change (création) : le chemin de l'image suit la convention (/images/<jeu>/<catégorie>/<slug>.webp),
  // sauf si l'admin a écrit lui-même un autre chemin
  function updateSlug(event) {
    const slug = event.target.value
    const followsSlug = values.image === '' || values.image === defaultImagePath(game.slug, category.slug, values.slug)
    setValues({
      ...values,
      slug,
      image: followsSlug ? (slug && defaultImagePath(game.slug, category.slug, slug)) : values.image,
    })
  }

  // « Copy structure from… » a lu le contenu d'une autre fiche
  function copyData(data, fromName) {
    setValues({ ...values, data: formatData(data) })
    setErrors({ ...errors, data: undefined })
    setNotice(`Data copied from ${fromName}. Change the values before saving.`)
  }

  async function handleSubmit(event) {
    event.preventDefault()
    const found = entryFormErrors(values, isNew)
    setErrors(found)
    setMessage(null)
    setNotice(null)
    setConflict(false)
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

`frontend/src/adminRules.js`, lignes 47 à 105

```javascript
// Lit le texte de la zone JSON. Renvoie { data } si c'est un objet JSON, sinon { error }.
// JSON.parse lance une erreur si le texte n'est pas du JSON : son message (qui dépend du navigateur)
// donne souvent la position de la faute, il est donc recopié.
export function parseData(text) {
  let data
  try {
    data = JSON.parse(text)
  } catch (error) {
    return { error: `must be valid JSON (${error.message})` }
  }
  // typeof null vaut "object", et une liste est aussi un "object" : on les écarte à part
  if (data === null || typeof data !== 'object' || Array.isArray(data)) {
    return { error: 'must be a JSON object, between { and }' }
  }
  return { data }
}

// Erreurs du formulaire, rangées par nom de champ (même forme que les erreurs 400 du back).
// isNew : le slug n'est demandé qu'à la création (il ne change plus ensuite).
export function entryFormErrors(values, isNew) {
  const errors = {}
  if (isNew) {
    if (!values.slug) errors.slug = 'must not be blank'
    else if (values.slug.length > SLUG_MAX) errors.slug = `must be at most ${SLUG_MAX} characters`
    else if (!SLUG_PATTERN.test(values.slug)) errors.slug = 'must contain only lowercase letters, digits and hyphens'
  }
  if (!values.name.trim()) errors.name = 'must not be blank'
  else if (values.name.length > NAME_MAX) errors.name = `must be at most ${NAME_MAX} characters`
  if (values.shortName.length > SHORT_NAME_MAX) errors.shortName = `must be at most ${SHORT_NAME_MAX} characters`
  // Rareté facultative. Number("4") = 4, Number("abc") = NaN ; Number.isInteger refuse NaN et 4.5
  if (values.rarity !== '' && !(Number.isInteger(Number(values.rarity)) && Number(values.rarity) >= 1)) {
    errors.rarity = 'must be a whole number, 1 or more'
  }
  if (values.image.trim() && !IMAGE_PATTERN.test(values.image.trim())) {
    errors.image = 'must be a path like /images/<game>/<folder>/<name>.webp'
  }
  const parsed = parseData(values.data)
  if (parsed.error) errors.data = parsed.error
  return errors
}

// Corps de la requête (POST ou PUT), à appeler seulement si entryFormErrors n'a rien trouvé.
// Les champs facultatifs laissés vides sont envoyés à null.
// Le jeu et la catégorie ne sont pas dans le corps : ils sont dans l'adresse (le back ignore
// de toute façon un champ en plus, protection contre le « mass assignment »).
//   isNew   : ajoute le slug (création)
//   version : la version lue en ouvrant le formulaire (modification, verrou optimiste)
export function entryRequestBody(values, { isNew, version }) {
  const body = {
    name: values.name.trim(),
    shortName: values.shortName.trim() || null,
    rarity: values.rarity === '' ? null : Number(values.rarity),
    image: values.image.trim() || null,
    // Champ date du navigateur : "2026-11-29", ou "" s'il est vide
    releaseDate: values.releaseDate || null,
    data: parseData(values.data).data,
  }
  return isNew ? { slug: values.slug, ...body } : { version, ...body }
}
```

`frontend/src/api/admin.js`, lignes 4 à 38

```javascript
// Appels de l'API d'administration des fiches (étape 4b côté back), réservés au rôle ADMIN.
// Le back répond 401 à un visiteur et 403 à un USER : c'est lui qui protège, pas ce fichier.
// Les écritures passent par sendJson, qui ajoute le token CSRF.

// GET /api/admin/audit : les 50 derniers événements du journal, du plus récent au plus ancien (4d)
export const AUDIT_PATH = '/admin/audit'

// GET /api/admin/consistency : documents MongoDB sans fiche, fiches sans document MongoDB (4e)
export const CONSISTENCY_PATH = '/admin/consistency'

// /api/admin/games/{game}/{category} : POST crée une fiche dans la catégorie
export function adminEntriesPath(gameSlug, categorySlug) {
  return `/admin${entriesPath(gameSlug, categorySlug)}`
}

// /api/admin/games/{game}/{category}/{slug} : GET (la fiche à modifier, avec sa version), PUT, DELETE
// encodeURIComponent : un caractère spécial dans un slug ne peut pas casser l'URL
export function adminEntryPath(gameSlug, categorySlug, entrySlug) {
  return `${adminEntriesPath(gameSlug, categorySlug)}/${encodeURIComponent(entrySlug)}`
}

// POST : 201 avec la fiche créée ; 400 (champs), 404, 409 (slug déjà pris)
export function createEntry(gameSlug, categorySlug, body) {
  return sendJson('POST', adminEntriesPath(gameSlug, categorySlug), body)
}

// PUT : 200 avec la fiche modifiée ; 409 si la fiche a changé depuis l'ouverture du formulaire (version)
export function updateEntry(gameSlug, categorySlug, entrySlug, body) {
  return sendJson('PUT', adminEntryPath(gameSlug, categorySlug, entrySlug), body)
}

// DELETE : 204 (la fiche disparaît aussi des favoris et des tier lists)
export function deleteEntry(gameSlug, categorySlug, entrySlug) {
  return sendJson('DELETE', adminEntryPath(gameSlug, categorySlug, entrySlug))
}
```

`frontend/src/api/client.js`, lignes 64 à 92

```javascript
// Token CSRF : lu dans le cookie XSRF-TOKEN. S'il n'existe pas encore (première visite),
// GET /api/auth/csrf demande au back de le poser, puis on le relit.
async function csrfToken() {
  const token = readCookie(CSRF_COOKIE)
  if (token) return token
  await fetch('/api/auth/csrf', { headers: { Accept: 'application/json' } })
  return readCookie(CSRF_COOKIE)
}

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

## Annexe C : code des composants métier {-}

`AdminEntryService` écrit une fiche dans les deux bases (« PostgreSQL décide, MongoDB suit »). `AuditService` enregistre chaque action dans la même transaction et purge le journal après un an. `TransactionHooks` lance la compensation quand PostgreSQL annule, ou la suppression MongoDB après le commit.

`backend/src/main/java/me/gamebase/service/AdminEntryService.java`, lignes 26 à 229

```java
// Création, modification et suppression des fiches par l'admin.
//
// Une fiche = une ligne PostgreSQL (entries) + un document MongoDB (entry_details), sans transaction
// commune. Règle : PostgreSQL décide, MongoDB suit (plan-etape-4.md, partie 2).
//   - Création et modification : PostgreSQL d'abord, avec flush pour que les erreurs de contraintes
//     arrivent tout de suite ; puis MongoDB ; puis le commit. Si MongoDB échoue, l'exception annule
//     PostgreSQL. Si c'est le commit qui échoue, l'écriture MongoDB est défaite (compensation).
//   - Suppression : PostgreSQL seulement dans la transaction ; MongoDB APRÈS le commit. Au pire,
//     il reste un document orphelin, invisible sur le site.
// Chaque action écrit aussi un événement d'audit, dans la même transaction (AuditService).
@Service
public class AdminEntryService {

    private static final Logger log = LoggerFactory.getLogger(AdminEntryService.class);

    static final String SLUG_TAKEN = "An entry with this slug already exists in this category.";
    static final String VERSION_CONFLICT = "This entry was changed by someone else. Reload it.";

    private final EntryService entryService;
    private final EntryRepository entryRepository;
    private final EntryDetailRepository entryDetailRepository;
    private final AuditService auditService;
    private final TransactionHooks transactionHooks;
    private final Clock clock;

    public AdminEntryService(EntryService entryService, EntryRepository entryRepository,
                             EntryDetailRepository entryDetailRepository, AuditService auditService,
                             TransactionHooks transactionHooks, Clock clock) {
        this.entryService = entryService;
        this.entryRepository = entryRepository;
        this.entryDetailRepository = entryDetailRepository;
        this.auditService = auditService;
        this.transactionHooks = transactionHooks;
        this.clock = clock;
    }

    // La fiche à modifier, avec sa version (404 si le jeu, la catégorie ou la fiche n'existe pas)
    @Transactional(readOnly = true)
    public AdminEntryDto getEntry(String game, String category, String slug) {
        Entry entry = entryService.findEntry(game, category, slug);
        return AdminEntryDto.from(entry, game, category, currentData(game, category, slug));
    }

    @Transactional
    public AdminEntryDto createEntry(long adminId, String game, String category, EntryCreateRequest request) {
        Category target = entryService.findCategory(game, category);
        String slug = request.slug();
        if (entryRepository.findByCategoryIdAndSlug(target.getId(), slug).isPresent()) {
            throw new ConflictException(SLUG_TAKEN);
        }

        // 1. PostgreSQL : la fiche et sa trace
        Entry entry = new Entry(target, slug, request.name().strip(), request.rarity(), blankToNull(request.image()));
        entry.setShortName(blankToNull(request.shortName()));
        entry.setReleaseDate(request.releaseDate());
        entry.setUpdatedAt(Instant.now(clock));
        try {
            // saveAndFlush : l'INSERT part maintenant. Si un autre admin a créé le même slug entre la
            // vérification ci-dessus et cette ligne, uq_entries_category_slug le refuse ici, avant MongoDB.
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

    @Transactional
    public AdminEntryDto updateEntry(long adminId, String game, String category, String slug,
                                     EntryUpdateRequest request) {
        Entry entry = entryService.findEntry(game, category, slug);
        // Verrou optimiste : le formulaire a été ouvert sur une autre version de la fiche.
        // Rien n'est écrit, ni dans PostgreSQL ni dans MongoDB.
        if (entry.getVersion() != request.version()) {
            throw new ConflictException(VERSION_CONFLICT);
        }

        String name = request.name().strip();
        String shortName = blankToNull(request.shortName());
        String image = blankToNull(request.image());
        Map<String, Object> oldData = currentData(game, category, slug);

        // Les champs qui changent vraiment, pour le journal ("name, rarity, data")
        List<String> changed = new ArrayList<>();
        addIfChanged(changed, "name", entry.getName(), name);
        addIfChanged(changed, "shortName", entry.getShortName(), shortName);
        addIfChanged(changed, "rarity", entry.getRarity(), request.rarity());
        addIfChanged(changed, "image", entry.getImage(), image);
        addIfChanged(changed, "releaseDate", entry.getReleaseDate(), request.releaseDate());
        addIfChanged(changed, "data", oldData, request.data());

        // Rien ne change : rien n'est écrit (ni date, ni version, ni événement d'audit)
        if (changed.isEmpty()) {
            return AdminEntryDto.from(entry, game, category, oldData);
        }

        // 1. PostgreSQL : la fiche (version augmentée par Hibernate) et sa trace
        entry.setName(name);
        entry.setShortName(shortName);
        entry.setRarity(request.rarity());
        entry.setImage(image);
        entry.setReleaseDate(request.releaseDate());
        entry.setUpdatedAt(Instant.now(clock));
        // flush : l'UPDATE part maintenant, avec "WHERE version = ?". Si une autre transaction vient de
        // modifier la ligne, Hibernate lance une exception ici (409, GlobalExceptionHandler), avant MongoDB.
        entryRepository.saveAndFlush(entry);
        auditService.record(adminId, AuditAction.UPDATE, game, category, slug, entry.getId(),
                String.join(", ", changed));

        // 2. MongoDB, seulement si data change
        if (changed.contains("data")) {
            writeData(game, category, slug, request.data());
        }

        log.info("Admin {} updated entry {}/{}/{} ({})", adminId, game, category, slug, String.join(", ", changed));
        return AdminEntryDto.from(entry, game, category, request.data());
    }

    @Transactional
    public void deleteEntry(long adminId, String game, String category, String slug) {
        Entry entry = entryService.findEntry(game, category, slug);
        Long entryId = entry.getId();

        // 1. PostgreSQL : la base supprime aussi les favoris et les places dans les tier lists
        //    (ON DELETE CASCADE). flush : les erreurs arrivent maintenant.
        entryRepository.delete(entry);
        entryRepository.flush();
        auditService.record(adminId, AuditAction.DELETE, game, category, slug, entryId, null);

        // 2. MongoDB seulement après le commit : si PostgreSQL annule, le détail est toujours là
        transactionHooks.afterCommit(() -> {
            try {
                entryDetailRepository.deleteByGameAndCategoryAndSlug(game, category, slug);
            } catch (RuntimeException exception) {
                // La fiche est supprimée ; il reste un document orphelin, invisible sur le site.
                // Il sera listé par le contrôle de cohérence (4e).
                log.error("Entry {}/{}/{} deleted, but its MongoDB detail could not be deleted (orphan)",
                        game, category, slug, exception);
            }
        });

        log.info("Admin {} deleted entry {}/{}/{}", adminId, game, category, slug);
    }

    // Écrit le document MongoDB (création ou remplacement de data), puis enregistre la compensation :
    // si la transaction PostgreSQL est annulée ensuite, l'ancien contenu est remis (ou le document
    // supprimé s'il n'existait pas). La compensation n'est enregistrée qu'après une écriture réussie :
    // si MongoDB échoue, il n'y a rien à défaire.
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

    // Compensation : remet MongoDB dans l'état d'avant la transaction annulée
    void restoreData(String game, String category, String slug, Map<String, Object> previous) {
        try {
            if (previous == null) {
                entryDetailRepository.deleteByGameAndCategoryAndSlug(game, category, slug);
            } else {
                EntryDetail detail = entryDetailRepository.findByGameAndCategoryAndSlug(game, category, slug)
                        .orElse(new EntryDetail(game, category, slug, previous));
                detail.setData(previous);
                entryDetailRepository.save(detail);
            }
            log.warn("PostgreSQL rolled back: MongoDB detail of {}/{}/{} restored", game, category, slug);
        } catch (RuntimeException exception) {
            // Les deux bases se contredisent : à corriger à la main (contrôle de cohérence, 4e)
            log.error("PostgreSQL rolled back, but the MongoDB detail of {}/{}/{} could not be restored",
                    game, category, slug, exception);
        }
    }

    // Le contenu MongoDB actuel d'une fiche, {} si elle n'a pas de détail
    private Map<String, Object> currentData(String game, String category, String slug) {
        return entryDetailRepository.findByGameAndCategoryAndSlug(game, category, slug)
                .map(EntryDetail::getData)
                .orElse(Map.of());
    }

    private static void addIfChanged(List<String> changed, String field, Object before, Object after) {
        if (!Objects.equals(before, after)) {
            changed.add(field);
        }
    }

    // Un champ texte facultatif laissé vide dans le formulaire est enregistré comme absent (NULL)
    private static String blankToNull(String value) {
        return value == null || value.isBlank() ? null : value.strip();
    }
}
```

`backend/src/main/java/me/gamebase/service/AuditService.java`, lignes 23 à 82

```java
// Journal des modifications faites par les admins (table audit_events, OWASP A09).
@Service
public class AuditService {

    private static final Logger log = LoggerFactory.getLogger(AuditService.class);

    // Durée de conservation du journal, annoncée dans la Privacy Policy (RGPD, article 5 :
    // limitation de la conservation). Period (et pas Duration) : « un an » suit le calendrier,
    // le 29 février 2028 moins un an donne le 28 février 2027.
    static final Period RETENTION = Period.ofYears(1);

    private final AuditEventRepository auditEventRepository;
    private final UserRepository userRepository;
    private final Clock clock;

    public AuditService(AuditEventRepository auditEventRepository, UserRepository userRepository, Clock clock) {
        this.auditEventRepository = auditEventRepository;
        this.userRepository = userRepository;
        this.clock = clock;
    }

    // Enregistre un événement.
    // MANDATORY : la méthode doit être appelée DANS la transaction de la modification, sinon Spring
    // lance une exception. La modification et sa trace sont donc validées ou annulées ensemble :
    // il ne peut pas y avoir de changement sans trace, ni de trace d'un changement annulé.
    // Le pseudo est recopié depuis le compte (l'id vient du token, le pseudo de la base).
    @Transactional(propagation = Propagation.MANDATORY)
    public void record(long userId, AuditAction action, String game, String category, String slug,
                       Long entryId, String changedFields) {
        User user = userRepository.findById(userId)
                .orElseThrow(() -> new IllegalStateException("Unknown user " + userId));
        auditEventRepository.save(new AuditEvent(userId, user.getUsername(), action, game, category, slug,
                entryId, changedFields, Instant.now(clock)));
    }

    // Les 50 derniers événements, du plus récent au plus ancien, en DTO (jamais l'entité)
    @Transactional(readOnly = true)
    public List<AuditEventDto> recentEvents() {
        return auditEventRepository.findTop50ByOrderByCreatedAtDescIdDesc().stream()
                .map(AuditEventDto::from)
                .toList();
    }

    // Purge : supprime les événements de plus d'un an et écrit leur nombre dans les logs.
    // Lancée chaque nuit par Spring (@Scheduled, activé par @EnableScheduling dans GamebaseApplication).
    // L'heure est réglée dans application.properties (gamebase.audit.purge-cron), en UTC comme le reste
    // des dates de l'application. Un cron mal écrit empêche le back de démarrer : l'erreur se voit tout de suite.
    // @Transactional : la requête DELETE (@Modifying) doit tourner dans une transaction. Spring passe par
    // le proxy du service pour lancer la tâche, donc la transaction s'applique aussi ici.
    // Renvoie le nombre d'événements supprimés (utile aux tests).
    @Scheduled(cron = "${gamebase.audit.purge-cron}", zone = "UTC")
    @Transactional
    public int purgeOldEvents() {
        // La Clock de l'application (UTC) : les tests la remplacent par une horloge fixe
        Instant limit = OffsetDateTime.now(clock).minus(RETENTION).toInstant();
        int deleted = auditEventRepository.deleteOlderThan(limit);
        log.info("Audit purge: {} event(s) older than {} deleted", deleted, limit);
        return deleted;
    }
}
```

`backend/src/main/java/me/gamebase/service/TransactionHooks.java`, lignes 7 à 39

```java
// Du code à lancer quand la transaction PostgreSQL en cours se termine.
// Sert à garder MongoDB cohérent avec PostgreSQL, qui n'ont pas de transaction commune
// (voir plan-etape-4.md, partie 2 : « PostgreSQL décide, MongoDB suit ») :
//   - afterRollback : PostgreSQL a annulé, on défait l'écriture MongoDB déjà faite (compensation) ;
//   - afterCommit : PostgreSQL a validé, on peut faire l'écriture MongoDB qui doit venir après (suppression).
//
// Spring garde ces actions avec la transaction en cours (TransactionSynchronizationManager).
// C'est une classe à part, plutôt qu'un appel direct dans le service, pour que les tests unitaires
// du service puissent la remplacer par un mock et vérifier ce qui est enregistré.
// À appeler seulement dans une méthode @Transactional : sinon Spring lance une IllegalStateException.
@Component
public class TransactionHooks {

    public void afterRollback(Runnable action) {
        TransactionSynchronizationManager.registerSynchronization(new TransactionSynchronization() {
            @Override
            public void afterCompletion(int status) {
                if (status == STATUS_ROLLED_BACK) {
                    action.run();
                }
            }
        });
    }

    public void afterCommit(Runnable action) {
        TransactionSynchronizationManager.registerSynchronization(new TransactionSynchronization() {
            @Override
            public void afterCommit() {
                action.run();
            }
        });
    }
}
```

## Annexe D : code des composants d'accès aux données {-}

Les repositories JPA et MongoDB, les entités et le document utilisés par la fonctionnalité, puis les scripts SQL de création (V1) et de modification (V11) de la base.

`backend/src/main/java/me/gamebase/repository/EntryRepository.java`, lignes 12 à 41

```java
// Accès à la table "entries".
// Le service retrouve d'abord la catégorie (CategoryRepository), puis cherche les fiches
// avec son id : ça permet de renvoyer un message 404 précis (jeu, catégorie ou fiche introuvable).
public interface EntryRepository extends JpaRepository<Entry, Long> {

    // SELECT ... FROM entries WHERE category_id = ? ORDER BY rarity DESC, name ASC
    // Comme la maquette : 5★ d'abord, puis par nom. Les fiches sans rareté vont à la fin
    // grâce au réglage hibernate.order_by.default_null_ordering=last (application.properties).
    List<Entry> findByCategoryIdOrderByRarityDescNameAsc(Long categoryId);

    // SELECT ... FROM entries WHERE category_id = ? AND slug = ?
    // Il faut la catégorie : un slug n'est unique que dans sa catégorie.
    Optional<Entry> findByCategoryIdAndSlug(Long categoryId, String slug);

    // La fiche la plus récente d'une catégorie, parmi celles qui ont une date de sortie :
    // SELECT ... WHERE category_id = ? AND release_date IS NOT NULL
    // ORDER BY release_date DESC, id DESC LIMIT 1
    // (id DESC départage deux fiches sorties le même jour : la dernière créée gagne)
    Optional<Entry> findFirstByCategoryIdAndReleaseDateIsNotNullOrderByReleaseDateDescIdDesc(Long categoryId);

    // Les trois slugs de toutes les fiches, pour le contrôle de cohérence avec MongoDB (admin, 4e).
    // "new EntryKeyDto(...)" : JPQL crée directement le record, sans charger les entités entières
    // (une seule requête avec deux jointures, seulement trois colonnes lues).
    @Query("""
            SELECT new me.gamebase.dto.EntryKeyDto(g.slug, c.slug, e.slug)
            FROM Entry e JOIN e.category c JOIN c.game g
            ORDER BY g.slug, c.slug, e.slug
            """)
    List<EntryKeyDto> findAllKeys();
}
```

`backend/src/main/java/me/gamebase/repository/AuditEventRepository.java`, lignes 13 à 34

```java
// Accès à la table audit_events. Le service n'ajoute que des lignes : aucune méthode du code
// ne modifie un événement, et seule la purge automatique (plus d'un an) en supprime.
public interface AuditEventRepository extends JpaRepository<AuditEvent, Long> {

    // Purge (RGPD, conservation limitée à un an) : DELETE FROM audit_events WHERE created_at < ?
    // Une seule requête, qui utilise l'index idx_audit_events_created_at. Une méthode dérivée
    // (deleteByCreatedAtBefore) chargerait d'abord chaque ligne en mémoire pour la supprimer une par une.
    // @Modifying : la requête modifie la base, Spring renvoie le nombre de lignes supprimées.
    // :limit est un paramètre, jamais collé dans la requête.
    @Modifying
    @Query("DELETE FROM AuditEvent e WHERE e.createdAt < :limit")
    int deleteOlderThan(@Param("limit") Instant limit);

    // Les événements d'une fiche, du plus ancien au plus récent (tests)
    List<AuditEvent> findByGameSlugAndCategorySlugAndEntrySlugOrderByIdAsc(
            String gameSlug, String categorySlug, String entrySlug);

    // Les 50 derniers événements, du plus récent au plus ancien (section « Recent changes » de /admin).
    // Requête dérivée du nom : "Top50" donne LIMIT 50, "OrderByCreatedAtDesc" utilise l'index
    // idx_audit_events_created_at (V11). L'id départage deux événements de la même date.
    List<AuditEvent> findTop50ByOrderByCreatedAtDescIdDesc();
}
```

`backend/src/main/java/me/gamebase/repository/EntryDetailRepository.java`, lignes 11 à 33

```java
// Accès à la collection MongoDB "entry_details".
// MongoRepository fonctionne comme JpaRepository, mais pour MongoDB :
// Spring sait lequel utiliser grâce à l'interface étendue (MongoRepository ou JpaRepository).
public interface EntryDetailRepository extends MongoRepository<EntryDetail, String> {

    // { game: ?, category: ?, slug: ? } : utilise l'index unique uq_entry_details_game_category_slug
    Optional<EntryDetail> findByGameAndCategoryAndSlug(String game, String category, String slug);

    // { game: ?, category: ? } : tous les détails d'une catégorie en une seule requête (pour les listes).
    // Utilise aussi l'index unique, dont game et category sont les deux premiers champs.
    List<EntryDetail> findByGameAndCategory(String game, String category);

    // Supprime le détail d'une fiche (suppression par l'admin, compensation d'une création annulée)
    void deleteByGameAndCategoryAndSlug(String game, String category, String slug);

    // Les clés de tous les documents, pour le contrôle de cohérence avec PostgreSQL (admin, 4e).
    // value = "{}" : aucun filtre. fields : « projection », MongoDB ne renvoie que game, category et slug
    // (data reste null) ; un document peut peser jusqu'à 100 Ko, inutile de tout lire.
    // sort : même ordre que la requête PostgreSQL, pour une liste lisible.
    @Query(value = "{}", fields = "{ 'game': 1, 'category': 1, 'slug': 1 }",
           sort = "{ 'game': 1, 'category': 1, 'slug': 1 }")
    List<EntryDetail> findAllKeys();
}
```

`backend/src/main/java/me/gamebase/model/Entry.java`, lignes 16 à 53 (champs ; le constructeur et les accesseurs ne sont pas reproduits)

```java
// Une fiche (une arme, un personnage, ...). Table "entries".
// Les données communes à toutes les fiches sont ici. Le détail propre à chaque jeu
// (stats, effets, ...) est dans MongoDB (voir EntryDetail).
@Entity
@Table(name = "entries")
public class Entry {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    // Plusieurs fiches dans une même catégorie (même logique que Category -> Game)
    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "category_id")
    private Category category;

    // Unique seulement dans sa catégorie : une arme et un personnage peuvent avoir le même slug
    private String slug;
    private String name;
    // Nom court pour les cartes (V4), facultatif : "Bloodbath" pour "The Bloodbath Mystery"
    private String shortName;
    // Short pour correspondre exactement au SMALLINT de la base.
    // Objet (et pas "short") pour accepter null : les catalysts n'ont pas de rareté.
    private Short rarity;
    // Facultatif : le front affiche une image par défaut
    private String image;
    // Date de sortie (V3), facultative : sert au bloc "Latest character" de la page jeu.
    // LocalDate = une date seule, sans heure (type SQL DATE). Hibernate associe releaseDate à release_date.
    // Pas dans le constructeur : elle est facultative, on la règle avec setReleaseDate.
    private LocalDate releaseDate;
    // Dernière modification par l'admin (V11). null = jamais modifiée par l'admin :
    // « Last updated » est caché, et le jeu d'essai peut encore mettre la fiche à jour.
    private Instant updatedAt;
    // Verrou optimiste (V11). @Version : à chaque UPDATE, Hibernate ajoute "WHERE version = ?"
    // et augmente la valeur. Si une autre transaction a modifié la ligne entre-temps, aucune ligne
    // ne correspond et Hibernate lance une exception au lieu d'écraser la modification de l'autre.
    @Version
    private int version;
```

`backend/src/main/java/me/gamebase/model/EntryDetail.java`, lignes 10 à 47 (les accesseurs ne sont pas reproduits)

```java
// Détail d'une fiche, stocké dans MongoDB (collection "entry_details").
// Le contenu change selon le jeu et la catégorie (une arme n'a pas les mêmes champs qu'un personnage) :
// c'est pour ça qu'il est dans une base NoSQL, sans schéma fixe.
//
// Lien avec PostgreSQL : game = games.slug, category = categories.slug, slug = entries.slug.
// Un slug n'est unique que dans sa catégorie, donc il faut les trois champs pour retrouver une fiche.
@Document(collection = "entry_details")
// Index unique sur les trois champs : MongoDB refuse deux détails pour la même fiche.
// Il est créé au démarrage grâce à spring.data.mongodb.auto-index-creation=true.
// Le nom suit la même convention que les contraintes PostgreSQL (uq_<collection>_<champs>).
@CompoundIndexes({
    @CompoundIndex(name = "uq_entry_details_game_category_slug",
                   def = "{ 'game': 1, 'category': 1, 'slug': 1 }",
                   unique = true)
})
public class EntryDetail {

    // Identifiant technique généré par MongoDB (_id)
    @Id
    private String id;

    private String game;
    private String category;
    private String slug;

    // Contenu libre : stats, effets, textes traduits ({ "name": { "en": "..." } }), ...
    // Une Map accepte n'importe quelle forme, sans avoir à créer une classe par type de fiche.
    private Map<String, Object> data;

    protected EntryDetail() {
    }

    public EntryDetail(String game, String category, String slug, Map<String, Object> data) {
        this.game = game;
        this.category = category;
        this.slug = slug;
        this.data = data;
    }
```

`backend/src/main/java/me/gamebase/model/AuditEvent.java`, lignes 13 à 54 (les accesseurs ne sont pas reproduits)

```java
// Un événement du journal des modifications (table audit_events, V11) :
// qui a créé, modifié ou supprimé quelle fiche, et quand (OWASP A09).
//
// Pas de relation JPA vers User ni vers Entry, seulement leurs ids :
//   - le compte peut être supprimé (la base met alors user_id à NULL), l'événement reste ;
//   - la fiche peut être supprimée, l'événement doit rester.
// Le pseudo et les trois slugs sont recopiés pour cette raison.
// Pas de setter : un événement n'est jamais modifié après sa création.
@Entity
@Table(name = "audit_events")
public class AuditEvent {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    private Long userId;
    private String username;
    @Enumerated(EnumType.STRING)
    private AuditAction action;
    private String gameSlug;
    private String categorySlug;
    private String entrySlug;
    private Long entryId;
    private String changedFields;
    private Instant createdAt;

    protected AuditEvent() {
    }

    public AuditEvent(Long userId, String username, AuditAction action, String gameSlug, String categorySlug,
                      String entrySlug, Long entryId, String changedFields, Instant createdAt) {
        this.userId = userId;
        this.username = username;
        this.action = action;
        this.gameSlug = gameSlug;
        this.categorySlug = categorySlug;
        this.entrySlug = entrySlug;
        this.entryId = entryId;
        this.changedFields = changedFields;
        this.createdAt = createdAt;
    }
```

`backend/src/main/resources/db/migration/V1__create_tables.sql`, fichier complet

```sql
-- V1 : création des 7 tables de Gamebase.
-- Flyway exécute ce fichier une seule fois, puis le note dans sa table flyway_schema_history.
-- On ne le modifie plus jamais après l'avoir commité : un changement se fera dans un V2.
--
-- Chaque contrainte a un nom explicite (pk_, fk_, uq_, chk_, idx_) : quand une contrainte
-- est violée, PostgreSQL affiche ce nom dans l'erreur, ce qui dit tout de suite quelle règle
-- a été enfreinte (au lieu d'un nom généré comme "users_check").

-- Jeux (Silver Palace, ...)
CREATE TABLE games (
    id     BIGINT GENERATED BY DEFAULT AS IDENTITY,
    slug   VARCHAR(100) NOT NULL,          -- utilisé dans l'URL : /silver-palace
    name   VARCHAR(100) NOT NULL,
    logo   VARCHAR(255),                   -- chemin de l'image (jamais l'image elle-même), facultatif
    banner VARCHAR(255),
    CONSTRAINT pk_games      PRIMARY KEY (id),
    CONSTRAINT uq_games_slug UNIQUE (slug)
);

-- Catégories d'un jeu (characters, weapons, artefacts, ...)
CREATE TABLE categories (
    id      BIGINT GENERATED BY DEFAULT AS IDENTITY,
    game_id BIGINT       NOT NULL,
    slug    VARCHAR(100) NOT NULL,
    name    VARCHAR(100) NOT NULL,
    CONSTRAINT pk_categories PRIMARY KEY (id),
    -- RESTRICT : impossible de supprimer un jeu qui a encore des catégories
    CONSTRAINT fk_categories_game FOREIGN KEY (game_id) REFERENCES games (id) ON DELETE RESTRICT,
    -- un seul "weapons" par jeu (cet index sert aussi aux recherches par game_id)
    CONSTRAINT uq_categories_game_slug UNIQUE (game_id, slug)
);

-- Fiches (une arme, un personnage, ...)
CREATE TABLE entries (
    id          BIGINT GENERATED BY DEFAULT AS IDENTITY,
    category_id BIGINT       NOT NULL,
    slug        VARCHAR(100) NOT NULL,
    name        VARCHAR(150) NOT NULL,
    rarity      SMALLINT,                  -- nombre d'étoiles (3, 4, 5), vide pour les catalysts
    image       VARCHAR(255),              -- facultatif : le front affiche une image par défaut
    CONSTRAINT pk_entries PRIMARY KEY (id),
    -- RESTRICT : impossible de supprimer une catégorie qui contient encore des fiches
    CONSTRAINT fk_entries_category FOREIGN KEY (category_id) REFERENCES categories (id) ON DELETE RESTRICT,
    -- slug unique dans sa catégorie, pas dans tout le jeu (sert aussi aux recherches par category_id)
    CONSTRAINT uq_entries_category_slug UNIQUE (category_id, slug),
    CONSTRAINT chk_entries_rarity CHECK (rarity > 0)
);

-- Utilisateurs
CREATE TABLE users (
    id            BIGINT GENERATED BY DEFAULT AS IDENTITY,
    email         VARCHAR(255) NOT NULL,   -- enregistré en minuscules par le service
    password_hash VARCHAR(255),            -- hash BCrypt, vide si le compte n'utilise que Discord
    username      VARCHAR(30)  NOT NULL,
    role          VARCHAR(10)  NOT NULL DEFAULT 'USER',
    discord_id    VARCHAR(30),
    created_at    TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_users             PRIMARY KEY (id),
    CONSTRAINT uq_users_email       UNIQUE (email),
    CONSTRAINT uq_users_username    UNIQUE (username),
    CONSTRAINT uq_users_discord_id  UNIQUE (discord_id),   -- plusieurs NULL sont autorisés
    CONSTRAINT chk_users_role       CHECK (role IN ('USER', 'ADMIN')),
    -- un compte doit avoir au moins un moyen de connexion
    CONSTRAINT chk_users_login_method CHECK (password_hash IS NOT NULL OR discord_id IS NOT NULL)
);

-- Favoris : lien entre un utilisateur et une fiche
CREATE TABLE favorites (
    user_id    BIGINT      NOT NULL,
    entry_id   BIGINT      NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    -- une fiche ne peut être mise en favori qu'une fois par utilisateur
    CONSTRAINT pk_favorites PRIMARY KEY (user_id, entry_id),
    -- CASCADE : un favori n'a pas de sens sans son utilisateur ou sa fiche
    CONSTRAINT fk_favorites_user  FOREIGN KEY (user_id)  REFERENCES users (id)   ON DELETE CASCADE,
    CONSTRAINT fk_favorites_entry FOREIGN KEY (entry_id) REFERENCES entries (id) ON DELETE CASCADE
);
-- PostgreSQL ne crée pas d'index automatiquement sur une clé étrangère.
-- La clé primaire (user_id, entry_id) sert pour chercher par user_id (colonne en tête),
-- mais pas par entry_id seul. Cet index accélère :
--   - le nombre de favoris d'une fiche ;
--   - la suppression d'une fiche (le CASCADE doit retrouver ses favoris sans lire toute la table).
CREATE INDEX idx_favorites_entry ON favorites (entry_id);

-- Tier lists d'un jeu
CREATE TABLE tier_lists (
    id         BIGINT GENERATED BY DEFAULT AS IDENTITY,
    game_id    BIGINT       NOT NULL,
    title      VARCHAR(150) NOT NULL,
    updated_at TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_tier_lists      PRIMARY KEY (id),
    CONSTRAINT fk_tier_lists_game FOREIGN KEY (game_id) REFERENCES games (id) ON DELETE RESTRICT
);
-- game_id n'est en tête d'aucune clé primaire ni d'aucun UNIQUE de cette table.
-- Cet index accélère la liste des tier lists d'un jeu (page /silver-palace/tier-list)
-- et la vérification du RESTRICT quand on essaie de supprimer un jeu.
CREATE INDEX idx_tier_lists_game ON tier_lists (game_id);

-- Une ligne = une fiche placée dans un tier d'une tier list
CREATE TABLE tier_list_items (
    id           BIGINT GENERATED BY DEFAULT AS IDENTITY,
    tier_list_id BIGINT     NOT NULL,
    entry_id     BIGINT     NOT NULL,
    tier         VARCHAR(3) NOT NULL,
    position     INTEGER    NOT NULL,      -- ordre d'affichage dans le tier
    CONSTRAINT pk_tier_list_items PRIMARY KEY (id),
    -- CASCADE : supprimer une tier list supprime ses lignes ; supprimer une fiche la retire des tier lists
    CONSTRAINT fk_tier_list_items_tier_list FOREIGN KEY (tier_list_id) REFERENCES tier_lists (id) ON DELETE CASCADE,
    CONSTRAINT fk_tier_list_items_entry     FOREIGN KEY (entry_id)     REFERENCES entries (id)    ON DELETE CASCADE,
    -- une fiche n'apparaît qu'une fois dans une tier list (sert aussi aux recherches par tier_list_id)
    CONSTRAINT uq_tier_list_items_list_entry UNIQUE (tier_list_id, entry_id),
    CONSTRAINT chk_tier_list_items_tier      CHECK (tier IN ('SSS', 'S', 'A', 'B', 'C', 'D')),
    CONSTRAINT chk_tier_list_items_position  CHECK (position >= 0)
);
-- Même raison que pour favorites : l'index unique (tier_list_id, entry_id) ne sert pas
-- pour chercher par entry_id seul. Celui-ci accélère la suppression d'une fiche (CASCADE)
-- et la recherche des tier lists où apparaît une fiche.
CREATE INDEX idx_tier_list_items_entry ON tier_list_items (entry_id);
```

`backend/src/main/resources/db/migration/V11__add_entry_audit.sql`, fichier complet

```sql
-- V11 : espace admin (étape 4b).
--   - entries.updated_at : date de la dernière modification par l'admin (« Last updated ») ;
--   - entries.version : verrou optimiste, une modification ne peut pas en écraser une autre sans le savoir ;
--   - audit_events : qui a créé, modifié ou supprimé quelle fiche, et quand (OWASP A09).

-- Pas de DEFAULT : les fiches déjà en base gardent NULL (jamais modifiées par l'admin).
-- Avec DEFAULT now(), toutes afficheraient « Last updated » à la date de cette migration, ce qui serait faux.
-- Le jeu d'essai ne touche plus une fiche dont updated_at n'est pas vide (DevDataSeeder).
ALTER TABLE entries ADD COLUMN updated_at TIMESTAMPTZ;

-- DEFAULT 0 : les lignes existantes restent valides (même raison que categories.position en V2).
-- Hibernate l'augmente à chaque modification de la ligne (@Version).
ALTER TABLE entries ADD COLUMN version INTEGER NOT NULL DEFAULT 0;
ALTER TABLE entries ADD CONSTRAINT chk_entries_version CHECK (version >= 0);

CREATE TABLE audit_events (
    id             BIGINT GENERATED BY DEFAULT AS IDENTITY,
    -- NULL si le compte a été supprimé depuis (ON DELETE SET NULL) : l'événement reste
    user_id        BIGINT,
    -- Recopié au moment de l'action : on sait encore qui c'était après la suppression du compte
    username       VARCHAR(30)  NOT NULL,
    action         VARCHAR(10)  NOT NULL,
    -- Les trois slugs sont recopiés : on sait de quelle fiche il s'agit même après sa suppression
    game_slug      VARCHAR(100) NOT NULL,
    category_slug  VARCHAR(100) NOT NULL,
    entry_slug     VARCHAR(100) NOT NULL,
    -- Pas de clé étrangère : la trace d'une fiche supprimée doit rester
    entry_id       BIGINT,
    -- Noms des champs modifiés ("name, rarity, data"), pas leur contenu : la table reste légère
    changed_fields VARCHAR(500),
    created_at     TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT pk_audit_events PRIMARY KEY (id),
    CONSTRAINT fk_audit_events_user FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE SET NULL,
    CONSTRAINT chk_audit_events_action CHECK (action IN ('CREATE', 'UPDATE', 'DELETE'))
);
-- PostgreSQL ne crée pas d'index sur une clé étrangère. Celui-ci sert au SET NULL quand un compte
-- est supprimé (retrouver ses événements sans lire toute la table).
CREATE INDEX idx_audit_events_user ON audit_events (user_id);
-- Liste des derniers événements (ORDER BY created_at DESC), pour la page admin (4d)
CREATE INDEX idx_audit_events_created_at ON audit_events (created_at);
```

## Annexe E : code des autres composants {-}

Le contrôleur de création, le DTO reçu, la validation du contenu libre `data`, la transformation des erreurs en réponses 409, 400 et 500, et les routes protégées de `SecurityConfig` (la chaîne de filtres est en partie 7).

`backend/src/main/java/me/gamebase/controller/AdminEntryController.java`, lignes 24 à 56 (création ; la modification et la suppression suivent le même modèle)

```java
// Gestion des fiches par l'admin. Routes sous /api/admin : réservées au rôle ADMIN (SecurityConfig,
// 401 pour un visiteur, 403 pour un USER), et POST, PUT, DELETE demandent le token CSRF.
// L'id de l'admin vient du token (CurrentUser), jamais du corps : c'est lui qui est écrit dans le journal.
// Le jeu, la catégorie et le slug viennent de l'adresse.
@RestController
@RequestMapping("/api/admin/games/{game}/{category}")
public class AdminEntryController {

    private final AdminEntryService adminEntryService;

    public AdminEntryController(AdminEntryService adminEntryService) {
        this.adminEntryService = adminEntryService;
    }

    // GET /api/admin/games/silver-palace/weapons/bloodbath -> la fiche à modifier, avec sa version
    @GetMapping("/{slug}")
    public AdminEntryDto getEntry(
            @PathVariable @Size(max = SlugRules.MAX) @Pattern(regexp = SlugRules.REGEX, message = SlugRules.MESSAGE) String game,
            @PathVariable @Size(max = SlugRules.MAX) @Pattern(regexp = SlugRules.REGEX, message = SlugRules.MESSAGE) String category,
            @PathVariable @Size(max = SlugRules.MAX) @Pattern(regexp = SlugRules.REGEX, message = SlugRules.MESSAGE) String slug) {
        return adminEntryService.getEntry(game, category, slug);
    }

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

`backend/src/main/java/me/gamebase/dto/EntryCreateRequest.java`, lignes 14 à 30

```java
// Corps de POST /api/admin/games/{game}/{category} : une nouvelle fiche.
// Seuls ces champs peuvent être envoyés. Le jeu et la catégorie viennent de l'adresse, jamais du corps :
// un champ "game" ou "category" ajouté au JSON est ignoré (protection contre le « mass assignment »).
// Les tailles maximales sont celles des colonnes de la base.
public record EntryCreateRequest(
        // Ne pourra plus changer : il sert de clé dans PostgreSQL, dans MongoDB et dans le nom des images
        @NotNull @Size(max = SlugRules.MAX) @Pattern(regexp = SlugRules.REGEX, message = SlugRules.MESSAGE)
        String slug,
        @NotBlank @Size(max = 150) String name,
        @Size(max = 100) String shortName,
        // SMALLINT et chk_entries_rarity (rarity > 0)
        @Min(1) @Max(Short.MAX_VALUE) Short rarity,
        @Pattern(regexp = ImageRules.REGEX, message = ImageRules.MESSAGE) String image,
        LocalDate releaseDate,
        // Le document MongoDB : obligatoire, {} pour une fiche sans détail
        @NotNull @ValidEntryData Map<String, Object> data) {
}
```

`backend/src/main/java/me/gamebase/dto/EntryDataValidator.java`, lignes 26 à 103

```java
public class EntryDataValidator implements ConstraintValidator<ValidEntryData, Map<String, Object>> {

    static final int MAX_DEPTH = 10;
    static final int MAX_SIZE = 100_000;
    private static final int SIMPLE_VALUE_SIZE = 8;
    private static final Pattern KEY = Pattern.compile("^[A-Za-z0-9_-]{1,64}$");
    private static final Pattern IMAGE = Pattern.compile(ImageRules.REGEX);

    // Compte la taille pendant le parcours (un objet, pour être modifié par les appels récursifs)
    private static final class Size {
        int value;
    }

    @Override
    public boolean isValid(Map<String, Object> data, ConstraintValidatorContext context) {
        // Champ absent : c'est @NotNull qui le signale
        if (data == null) {
            return true;
        }
        String error = check(data, "", 1, false, new Size());
        if (error == null) {
            return true;
        }
        context.disableDefaultConstraintViolation();
        context.buildConstraintViolationWithTemplate(error).addConstraintViolation();
        return false;
    }

    // Renvoie le message d'erreur, ou null si la valeur (et tout ce qu'elle contient) est valide.
    //   path        : où se trouve la valeur ("" pour la racine)
    //   depth       : niveau de la valeur (1 pour la racine)
    //   underImages : vrai si la valeur est rangée sous une clé "images"
    private static String check(Object value, String path, int depth, boolean underImages, Size size) {
        if (value instanceof Map<?, ?> map) {
            if (depth > MAX_DEPTH) {
                return at(path, "is nested too deeply (max " + MAX_DEPTH + " levels)");
            }
            for (Map.Entry<?, ?> field : map.entrySet()) {
                // La clé n'est jamais recopiée dans le message tant qu'elle n'est pas vérifiée
                if (!(field.getKey() instanceof String key) || !KEY.matcher(key).matches()) {
                    return at(path, "keys must contain only letters, digits, '_' and '-' (max 64)");
                }
                size.value += key.length();
                String error = check(field.getValue(), join(path, key), depth + 1,
                        underImages || key.equals("images"), size);
                if (error != null) {
                    return error;
                }
            }
            return tooLarge(size);
        }
        if (value instanceof List<?> list) {
            if (depth > MAX_DEPTH) {
                return at(path, "is nested too deeply (max " + MAX_DEPTH + " levels)");
            }
            for (int i = 0; i < list.size(); i++) {
                String error = check(list.get(i), path + "[" + i + "]", depth + 1, underImages, size);
                if (error != null) {
                    return error;
                }
            }
            return tooLarge(size);
        }
        if (value instanceof String text) {
            if (underImages && !IMAGE.matcher(text).matches()) {
                return at(path, ImageRules.MESSAGE);
            }
            size.value += text.length();
            return tooLarge(size);
        }
        if (value == null || value instanceof Boolean || value instanceof Integer
                || value instanceof Long || value instanceof Double) {
            size.value += SIMPLE_VALUE_SIZE;
            return tooLarge(size);
        }
        // BigInteger, BigDecimal, ou un type que Jackson ne produit pas pour du JSON
        return at(path, "unsupported value (numbers must fit in 64 bits)");
    }
```

`backend/src/main/java/me/gamebase/controller/GlobalExceptionHandler.java`, lignes 71 à 84

```java
    // Pseudo déjà pris, slug de fiche déjà pris, version de fiche dépassée -> 409 Conflict
    @ExceptionHandler(ConflictException.class)
    public ProblemDetail handleConflict(ConflictException exception) {
        return ProblemDetail.forStatusAndDetail(HttpStatus.CONFLICT, exception.getMessage());
    }

    // Verrou optimiste (@Version de Entry) : une autre transaction a modifié la fiche entre sa lecture
    // et l'UPDATE. Même réponse que la version dépassée détectée par le service.
    // Le message est fixe : le détail technique de Hibernate n'est pas renvoyé.
    @ExceptionHandler(OptimisticLockingFailureException.class)
    public ProblemDetail handleOptimisticLock(OptimisticLockingFailureException exception) {
        return ProblemDetail.forStatusAndDetail(HttpStatus.CONFLICT,
                "This entry was changed by someone else. Reload it.");
    }
```

`backend/src/main/java/me/gamebase/controller/GlobalExceptionHandler.java`, lignes 105 à 147

```java
    // Paramètre invalide (@Pattern, @Size sur un @PathVariable) -> 400.
    // Par défaut, Spring répond seulement "Validation failure" : on remplace ce texte par un message
    // qui dit quel paramètre est faux et pourquoi, par exemple "game: must contain only lowercase letters...".
    //
    // Quand une méthode a des contraintes sur ses @PathVariable ET un @Valid @RequestBody (routes admin),
    // Spring valide tout ensemble et les erreurs du corps arrivent ici, et pas dans
    // handleMethodArgumentNotValid. Elles sont alors rangées par champ ("errors"), comme ci-dessus,
    // pour que le front affiche chaque message sous son champ.
    @Override
    protected ResponseEntity<Object> handleHandlerMethodValidationException(
            HandlerMethodValidationException exception, HttpHeaders headers,
            HttpStatusCode status, WebRequest request) {
        Map<String, String> fieldErrors = new TreeMap<>();
        List<String> parameterErrors = new ArrayList<>();
        for (ParameterValidationResult result : exception.getParameterValidationResults()) {
            if (result instanceof ParameterErrors bodyErrors) {
                // Erreurs dans les champs d'un objet (le corps de la requête)
                bodyErrors.getFieldErrors()
                        .forEach(error -> fieldErrors.putIfAbsent(error.getField(), error.getDefaultMessage()));
            } else {
                // Erreur sur un paramètre simple (un slug de l'adresse)
                result.getResolvableErrors().forEach(error -> parameterErrors.add(
                        result.getMethodParameter().getParameterName() + ": " + error.getDefaultMessage()));
            }
        }

        String detail = parameterErrors.isEmpty() ? "Invalid request." : String.join("; ", parameterErrors);
        ProblemDetail problem = ProblemDetail.forStatusAndDetail(HttpStatus.BAD_REQUEST, detail);
        if (!fieldErrors.isEmpty()) {
            problem.setProperty("errors", fieldErrors);
        }
        return handleExceptionInternal(exception, problem, headers, HttpStatus.BAD_REQUEST, request);
    }

    // Toute autre erreur (une base injoignable, un bug) -> 500 avec un message général.
    // Le détail technique (classe, message, trace) ne part jamais dans la réponse : il est écrit
    // dans les logs, où on peut le lire. Les erreurs connues (404, 400, 409…) ont leur propre méthode
    // ci-dessus, que Spring choisit en priorité parce qu'elle est plus précise.
    @ExceptionHandler(Exception.class)
    public ProblemDetail handleUnexpected(Exception exception) {
        log.error("Unexpected error", exception);
        return ProblemDetail.forStatusAndDetail(HttpStatus.INTERNAL_SERVER_ERROR, "An unexpected error occurred.");
    }
```

`backend/src/main/java/me/gamebase/config/SecurityConfig.java`, lignes 34 à 52

```java
    // Routes accessibles sans être connecté. Toutes les autres demandent une connexion (refus par défaut) :
    // une route oubliée ici est protégée, pas ouverte.
    // Cette liste sert à deux endroits : les règles d'accès, et resolveToken (plus bas).
    static final RequestMatcher PUBLIC_ROUTES = new OrRequestMatcher(
            pathPattern(HttpMethod.GET, "/api/games/**"),       // tout le contenu du site
            pathPattern(HttpMethod.GET, "/api/auth/csrf"),
            pathPattern(HttpMethod.POST, "/api/auth/register"),
            pathPattern(HttpMethod.POST, "/api/auth/login"),
            pathPattern(HttpMethod.POST, "/api/auth/logout"),
            // Healthcheck de Docker (étape 5d) : appelé sans connexion depuis le conteneur lui-même.
            // Il ne répond que {"status":"UP"} ; Caddy ne transmet que /api/*, donc il n'est pas joignable
            // depuis Internet.
            pathPattern(HttpMethod.GET, "/actuator/health"),
            // page d'erreur de Spring Boot : sans elle, une erreur 400 ou 404 deviendrait un 401
            pathPattern("/error"));

    // Espace admin : réservé au rôle ADMIN. Sert aussi à SecurityErrorHandler, qui écrit dans les logs
    // chaque refus sur ces routes.
    static final RequestMatcher ADMIN_ROUTES = pathPattern("/api/admin/**");
```

## Annexe F : jeu d'essai 1, captures complémentaires {-}

Cas 1 (vérifications complémentaires), cas 5 (accès refusé) et cas 6 (suppression) du jeu d'essai 1 (partie 10).

![Cas 1 : la fiche publique, sur le site](../images/jeu-essai/view-entry-weapon.png){width=13cm}

![Cas 1 : l'événement CREATE dans la table audit_events (DBeaver)](../images/jeu-essai/data-audit-events.png){width=15cm}

![Cas 5 : le compte USER créé pour le test, avec un hash BCrypt (DBeaver)](../images/jeu-essai/new-user-dbeaver.png){width=15cm}

![Cas 6 : la fiche n'apparaît plus dans la liste](../images/jeu-essai/weapon-deleted-list.png){width=14cm}

![Cas 6 : l'événement DELETE de jeu-essai-weapon dans la table audit_events (DBeaver)](../images/jeu-essai/deleted-weapon-dbeaver.png){width=15cm}

## Annexe G : jeu d'essai 2, contraintes PostgreSQL {-}

Requêtes exécutées directement dans DBeaver, sans passer par l'application. Les erreurs affichent des `id` réservés par la séquence pour des lignes refusées : une insertion refusée consomme un numéro, ce qui explique les trous dans les `id`.

![Préparation : un jeu de test et deux catégories](../images/jeu-essai/sql-creation-game-categories.png){width=13cm}

![Préparation : résultat](../images/jeu-essai/sql-creation-game-categories-resultat.png){width=13cm}

![Test 1 : même slug dans deux catégories](../images/jeu-essai/sql-creation-entries.png){width=13cm}

![Test 1 : accepté](../images/jeu-essai/sql-creation-entries-resultat.png){width=13cm}

![Test 2 : même slug deux fois dans une catégorie, refusé par uq_entries_category_slug](../images/jeu-essai/sql-creation-entries-error.png){width=13cm}

![Test 3 : compte sans mot de passe ni Discord, refusé par chk_users_login_method](../images/jeu-essai/sql-creation-user-error.png){width=13cm}

![Test 4 : rareté à 0, refusée par chk_entries_rarity](../images/jeu-essai/sql-creation-entries-rarity-error.png){width=13cm}

![Test 5 : suppression d'un jeu qui a des catégories, refusée par fk_categories_game](../images/jeu-essai/sql-delete-game-error.png){width=13cm}

![Nettoyage : fiches, catégories, puis jeu](../images/jeu-essai/sql-delete-all.png){width=13cm}

![Nettoyage : le jeu de test n'existe plus](../images/jeu-essai/sql-delete-all-resultat.png){width=13cm}

## Annexe H : jeu d'essai 3, document MongoDB orphelin {-}

Un document sans fiche est inséré à la main dans MongoDB Compass, détecté par le contrôle de cohérence de l'espace admin, puis supprimé.

![Insertion du document weapon-essai dans entry_details (Compass)](../images/jeu-essai/mongodb-insert-weapon.png){width=13cm}

![Le document est dans la collection](../images/jeu-essai/mongodb-insert-weapon-resultat.png){width=13cm}

![Le contrôle de cohérence signale 1 document orphelin](../images/jeu-essai/mongodb-insert-weapon-error-site.png){width=13cm}

![Suppression du document dans Compass](../images/jeu-essai/mongodb-delete-weapon.png){width=13cm}

![Le document n'est plus dans la collection](../images/jeu-essai/mongodb-delete-weapon-resultat.png){width=13cm}

![Le contrôle de cohérence ne signale plus d'orphelin](../images/jeu-essai/mongodb-delete-clean.png){width=13cm}

## Annexe I : glossaire {-}

| Terme | Définition |
|---|---|
| API REST | interface qui permet au front de lire et d'écrire des données par des requêtes HTTP (`GET`, `POST`, `PUT`, `DELETE`) |
| BCrypt | algorithme de hash lent exprès, avec un sel aléatoire, pour stocker les mots de passe |
| CI (intégration continue) | lancement automatique des tests à chaque envoi de code sur le dépôt |
| CLS | *Cumulative Layout Shift* : mesure de ce qui « saute » pendant le chargement d'une page |
| Compensation | action qui défait une écriture déjà faite, quand la suite de l'opération échoue |
| CSP | *Content Security Policy* : en-tête qui dit au navigateur d'où peuvent venir les scripts, styles et images |
| CSRF | *Cross-Site Request Forgery* : attaque où un autre site fait envoyer une requête par le navigateur de la victime |
| DTO | *Data Transfer Object* : objet envoyé ou reçu par l'API, distinct des entités de la base |
| Flyway | outil qui crée et modifie la base avec des scripts SQL versionnés |
| HSTS | en-tête qui oblige le navigateur à n'utiliser que HTTPS pour le site |
| IDOR | *Insecure Direct Object Reference* : accès aux données d'un autre en changeant un identifiant dans l'adresse |
| JPA, JPQL | standard Java d'accès aux bases relationnelles, et son langage de requêtes sur les entités |
| JWT | *JSON Web Token* : jeton signé qui contient l'identité de l'utilisateur connecté |
| LCP | *Largest Contentful Paint* : temps avant l'affichage du plus grand élément visible |
| *Mass assignment* | faille où un champ ajouté au JSON modifie une donnée qui ne devait pas l'être |
| Orphelin | document MongoDB qui ne correspond à aucune fiche PostgreSQL |
| ProblemDetail | format standard des réponses d'erreur d'une API (RFC 9457) |
| Slug | identifiant lisible utilisé dans les adresses (`bloodbath`, `silver-palace`) |
| Upsert | création ou mise à jour selon que l'élément existe déjà |
| Verrou optimiste | numéro de version qui empêche d'écraser sans le savoir une modification faite entre-temps |
