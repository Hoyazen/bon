# Sécurité de l'application

J'ai pris l'**OWASP Top 10 2021** comme référence : c'est la liste des dix catégories de failles les plus fréquentes dans les applications web. Pour chaque protection ajoutée, j'ai suivi trois règles :
1. écrire **une ligne dans `docs/securite.md`** : ce qui est fait, et contre quelle faille ;
2. écrire **un test** qui prouve que la protection fonctionne ;
3. vérifier que ce test **peut échouer** : j'ai retiré la protection une fois, vu le test échouer, puis remis la protection.

## Authentification et autorisation

- **BCrypt** est un algorithme de hash lent exprès (environ 0,1 seconde par calcul), avec un sel aléatoire différent pour chaque mot de passe. Deux comptes avec le même mot de passe ont donc des hash différents, et une base volée ne donne pas les mots de passe.
- **Règle du mot de passe** : au moins 12 caractères, sans règle de composition. La CNIL (délibération 2022-100) conseille la longueur plutôt que la complexité quand les tentatives sont limitées. Le maximum est de 72 **octets**, la limite de BCrypt (un « é » fait 2 octets, un emoji 4).
- **Limite des tentatives** : 5 échecs par email, 20 par adresse IP, puis 15 minutes de blocage (sous-partie 7.3).
- **Le JWT** est dans un cookie `HttpOnly`, `SameSite=Strict`, `Secure` en production, valable 7 jours. Il ne contient que l'id, le rôle et `token_version`, car un JWT se lit sans la clé. Il est signé en HS256 avec une clé d'au moins 256 bits, vérifiée au démarrage, et l'algorithme est imposé : un token `alg: none` ou signé avec une autre clé est refusé.
- **La révocation** : `TokenVersionConverter` relit le compte à chaque requête. Si le compte est supprimé, si le mot de passe a changé (`token_version` augmente) ou si le rôle a changé, le token est refusé tout de suite.

`backend/src/main/java/me/gamebase/config/TokenVersionConverter.java`, lignes 31 à 54 (extrait)

```java
@Override
public AbstractAuthenticationToken convert(Jwt jwt) {
    long userId;
    long tokenVersion;
    String role = jwt.getClaimAsString(JwtService.CLAIM_ROLE);
    try {
        userId = Long.parseLong(jwt.getSubject());
        tokenVersion = ((Number) jwt.getClaim(JwtService.CLAIM_VERSION)).longValue();
    } catch (NumberFormatException | ClassCastException | NullPointerException e) {
        throw new InvalidBearerTokenException("Invalid token");
    }

    if (role == null || !authService.isTokenStillValid(userId, tokenVersion, role)) {
        // InvalidBearerTokenException : Spring Security répond 401 (SecurityErrorHandler)
        throw new InvalidBearerTokenException("Token revoked");
    }
    return new JwtAuthenticationToken(jwt, List.of(new SimpleGrantedAuthority("ROLE_" + role)),
            jwt.getSubject());
}
```

Ce code est appelé par Spring Security après la vérification de la signature et de l'expiration. Il compare la version et le rôle du token à ceux de la base. Le prix est une requête SQL de plus par appel connecté, mais cela permet de garder un token de 7 jours tout en pouvant le révoquer à tout moment.

**Pas d'énumération des comptes.** À la connexion, la réponse est la même (« Invalid email or password. ») que l'email existe ou non. Le temps de réponse est aussi le même : si l'email est inconnu, BCrypt est quand même calculé sur un hash factice. À l'inscription, un email déjà utilisé reçoit la même réponse qu'une inscription réussie, et rien n'est créé.

## Gestion des rôles et des permissions

Le site a deux rôles, `USER` et `ADMIN`, rangés dans la colonne `users.role` et recopiés dans le JWT. Les règles d'accès sont écrites dans `SecurityConfig` :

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

Les règles d'accès appliquent le **refus par défaut** : une route oubliée dans la liste des routes publiques est protégée, pas ouverte (`anyRequest().authenticated()`). Les routes `/api/admin/**` sont réservées au rôle ADMIN. Le post-processeur du filtre CSRF corrige un comportement de Spring Security découvert pendant le projet (sous-partie 11.5).

- **Le rôle ADMIN ne s'obtient pas par l'API** : on s'inscrit normalement, puis on lance un script SQL sur le serveur (`backend/scripts/promote-admin.sql`). Il faut donc déjà avoir accès au serveur. `docs/admin.md` recommande un compte ADMIN dédié, distinct du compte personnel (recommandation de la CNIL sur les comptes à privilèges).
- **Le front affiche la page 404** à un non-administrateur qui ouvre `/admin`, pour ne pas révéler que la page existe. La vraie protection reste le 401 ou le 403 du back.
- **Chaque utilisateur n'agit que sur ses propres données** (pas de faille IDOR) :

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

Il n'existe pas de route du type `/api/users/{id}/favorites`, où il suffirait de changer le numéro pour agir sur le compte d'un autre. L'utilisateur vient toujours de son token signé (`CurrentUser.id(jwt)`). Un test d'intégration le vérifie entre deux comptes.

## Protection contre les vulnérabilités

| Faille (OWASP 2021) | Ce que j'ai fait dans Gamebase | Preuve (test) |
|---|---|---|
| **A01 Broken Access Control** | refus par défaut ; `/api/admin/**` réservé au rôle ADMIN ; pas d'IDOR ; DTO d'écriture limités aux champs modifiables (*mass assignment*) ; aucune route ne donne le rôle ADMIN | 401 visiteur et 403 USER sur chaque route admin ; test IDOR entre deux comptes ; `leCorpsNePeutPasDeplacerNiRenommerLaFiche` |
| **A01 — CSRF** | cookie `XSRF-TOKEN` + en-tête `X-XSRF-TOKEN` sur chaque écriture ; protection remise alors que le support JWT de Spring la désactivait | `csrfResteActifQuandLaRequeteContientUnToken` (échoue sans la correction) ; écritures sans token → 403 |
| **A02 Cryptographic Failures** | BCrypt ; JWT HS256 avec une clé d'au moins 256 bits ; cookies `Secure` en production ; HTTPS par Caddy | mot de passe jamais renvoyé ni enregistré en clair ; attributs des cookies vérifiés |
| **A03 Injection** | requêtes uniquement par Spring Data et JPQL à paramètres ; slugs validés ; injection NoSQL bloquée ; chemins d'images limités à `/images/…webp` ; token illisible en JavaScript | `EntryDataValidatorTest` (`$where`, `a.b`, `${1+1}{evil}`) ; slug invalide → 400 |
| **A04 Insecure Design** | taille et profondeur de `data` limitées ; verrou optimiste (409) ; table des tentatives bornée ; le token ne contient pas l'email ; suppression en deux temps | 409 d'un vieux formulaire ; tests de la table pleine |
| **A05 Security Misconfiguration** | erreurs sans détail technique ; CORS limité au front ; seul `/actuator/health` exposé ; en-têtes de sécurité ; aucun port de base ouvert | `lesAutresPointsDActuatorNeSontPasAccessibles` ; `ProdProfileTest` |
| **A06 Vulnerable and Outdated Components** | passage à Spring Boot 4.2 ; Dependabot ; `npm audit` dans la CI | CI rouge si une dépendance livrée a une faille grave |
| **A07 Identification and Authentication Failures** | 12 caractères minimum ; limite des tentatives ; même message que l'email existe ou non ; `token_version` ; mot de passe actuel redemandé pour le changer | tokens modifiés, expirés, `alg: none`, d'une ancienne version → 401 ; 6ᵉ tentative → 429 |
| **A08 Software and Data Integrity Failures** | algorithme du JWT imposé ; ordre des écritures et compensation entre les deux bases ; police hébergée par le site | MongoDB en panne → rien dans PostgreSQL ; orphelin détecté |
| **A09 Security Logging and Monitoring Failures** | journal `audit_events` dans la même transaction ; refus sur `/api/admin/**` écrits dans les logs avec l'id et l'IP ; jamais de mot de passe ni de texte venu de l'extérieur dans les logs (CWE-117) | `refusAdminEcritsDansLesLogs` |

**Les en-têtes de sécurité**

`frontend/Caddyfile`, lignes 18 à 43 (extrait)

```
header {
    defer
    Strict-Transport-Security "max-age={$HSTS_MAX_AGE:300}"
    Content-Security-Policy "default-src 'self'; script-src 'self'; style-src 'self'; img-src 'self' data:; font-src 'self'; connect-src 'self'; object-src 'none'; base-uri 'self'; form-action 'self'; frame-ancestors 'none'"
    X-Content-Type-Options "nosniff"
    X-Frame-Options "DENY"
    Referrer-Policy "strict-origin-when-cross-origin"
    Permissions-Policy "camera=(), microphone=(), geolocation=(), payment=()"
    -Server
}
```

- **HSTS** oblige le navigateur à n'utiliser que HTTPS. La durée commence à 5 minutes, puis passera à un an quand tout fonctionnera : une erreur avec une longue durée bloquerait le site.
- **CSP** : le navigateur n'exécute que les scripts, styles et polices venant du site lui-même. C'est possible parce que le site n'a ni script écrit dans la page, ni CDN, ni Google Fonts.
- `frame-ancestors 'none'` et `X-Frame-Options` empêchent d'afficher le site dans une iframe (*clickjacking*). `-Server` retire le nom du serveur.
- Caddy refuse aussi un corps de plus de 512 Ko vers `/api` (réponse 413), avant qu'il atteigne Java.

**La vraie adresse IP derrière le proxy**

En production, toutes les requêtes arrivent par Caddy. Sans réglage, le back verrait l'adresse de Caddy pour tous les visiteurs, et la limite de 20 échecs par IP bloquerait tout le site. J'ai donc demandé à Tomcat de lire l'en-tête `X-Forwarded-For`, mais **seulement** si la requête vient du réseau Docker, où seul Caddy peut parler au back. Un client ne peut donc pas inventer une adresse pour contourner la limite. Deux tests le prouvent avec un vrai serveur Tomcat (`TrustedProxyIntegrationTest`, `UntrustedProxyIntegrationTest`).

## Validation et sécurisation des données

- **Tout est validé par le serveur**, même si le front a déjà vérifié : le navigateur peut être modifié par l'utilisateur. Les DTO reçus portent des contraintes Bean Validation (`@NotBlank`, `@Size`, `@Pattern`), et les slugs de l'adresse sont validés de la même façon. Une donnée invalide donne une réponse 400 avec un message par champ.
- **Le contenu libre `data` est vérifié en entier** par `EntryDataValidator` (sous-partie 7.5) : clés `$…` et `.` refusées (injection NoSQL), profondeur et taille limitées, chemins d'images contrôlés.
- **Les DTO d'écriture ne contiennent que les champs modifiables** : un champ ajouté au JSON (un id, un rôle) est ignoré.
- **La base refuse seule les données incohérentes** : `UNIQUE`, `CHECK` et clés étrangères nommées (sous-partie 6.5), testées en 9.5.
- **Les comptes des bases ont le moins de droits possible** : en production, le back utilise un compte PostgreSQL propriétaire de la seule base gamebase, sans être super-utilisateur, et un compte MongoDB qui n'a que le rôle `readWrite` sur la base gamebase. Une injection ne donnerait ni les autres bases, ni la gestion des comptes.
- **Aucun secret dans le code ni dans Git** : les mots de passe des bases et la clé du JWT sont dans `.env` (développement) ou `.env.prod` (production), exclus de Git. Le dépôt ne contient que des modèles sans vraies valeurs. En production, `.env.prod` doit avoir les droits `600`, et le script de déploiement refuse de continuer sinon.

## Protection des données personnelles et RGPD

| Principe | Ce qui est fait |
|---|---|
| Minimisation | seuls l'email, le pseudo et le hash du mot de passe sont collectés ; le journal des admins ne renvoie ni l'id du compte ni l'id de la fiche |
| Information | page Privacy Policy, qui décrit ce que fait vraiment le code (hash, durées, cookies) |
| Droit à l'effacement | suppression réelle du compte ; la base supprime ses favoris (`ON DELETE CASCADE`) |
| Limitation de la conservation | journal des admins purgé après un an ; logs gardés 6 mois au plus ; sauvegardes gardées 14 jours |
| Cookies | seulement deux cookies, strictement nécessaires (connexion, protection CSRF) : exemptés de consentement, donc pas de bandeau |
| Transfert à un tiers | police hébergée par le site, au lieu de Google Fonts qui recevait l'adresse IP de chaque visiteur |
| Hébergement | datacenter dans l'Union européenne prévu (critère du choix de l'hébergeur, sous-partie 10.4) |
