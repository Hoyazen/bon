# Éléments de sécurité

## Ma démarche

J'ai pris l'**OWASP Top 10 2021** comme référence. C'est la liste des dix catégories de failles les plus fréquentes dans les applications web. Pour chaque protection ajoutée, j'ai suivi trois règles :
1. écrire **une ligne dans `docs/securite.md`** : ce qui est fait, et contre quelle faille ;
2. écrire **un test** qui prouve que la protection fonctionne ;
3. vérifier que ce test **peut échouer** : j'ai retiré la protection une fois, vu le test échouer, puis remis la protection.

`docs/securite.md` contient aujourd'hui une ligne par mesure, de l'étape 1 à l'étape 5.

## Les failles traitées

| Faille (OWASP 2021) | Ce que j'ai fait dans Gamebase | Preuve (test) |
|---|---|---|
| **A01 Broken Access Control** | refus par défaut (`anyRequest().authenticated()`) ; `/api/admin/**` réservé au rôle ADMIN ; l'utilisateur vient toujours du token, jamais de l'adresse (pas d'IDOR) ; DTO d'écriture limités aux champs modifiables (*mass assignment*) ; aucune route ne donne le rôle ADMIN | 401 visiteur et 403 USER sur chaque route admin ; test IDOR entre deux comptes ; `leCorpsNePeutPasDeplacerNiRenommerLaFiche` |
| **A01 — CSRF** | cookie `XSRF-TOKEN` + en-tête `X-XSRF-TOKEN` sur chaque écriture ; protection remise alors que le support JWT de Spring la désactivait | `csrfResteActifQuandLaRequeteContientUnToken` (échoue sans la correction) ; écritures sans token → 403 |
| **A02 Cryptographic Failures** | mots de passe hashés avec **BCrypt** (sel aléatoire, calcul lent exprès) ; JWT signé en HS256 avec une clé d'au moins 256 bits, vérifiée au démarrage ; cookies `Secure` en production ; HTTPS par Caddy | mot de passe jamais renvoyé ni enregistré en clair ; attributs des cookies vérifiés |
| **A03 Injection** | requêtes uniquement par Spring Data et JPQL à paramètres ; slugs validés (`@Pattern`) ; clés `$…` et `.` refusées dans `data` (injection NoSQL) ; chemins d'images limités à `/images/…webp` ; token illisible en JavaScript (`HttpOnly`) | `EntryDataValidatorTest` (`$where`, `a.b`, `${1+1}{evil}`) ; slug invalide → 400 |
| **A04 Insecure Design** | taille et profondeur de `data` limitées ; verrou optimiste (409) ; table des tentatives bornée ; le token ne contient pas l'email ; suppression en deux temps | 409 d'un vieux formulaire ; tests de la table pleine |
| **A05 Security Misconfiguration** | erreurs sans détail technique (ProblemDetail, 500 avec un message fixe) ; CORS limité au front ; seul `/actuator/health` exposé ; en-têtes de sécurité ; aucun port de base ouvert | `lesAutresPointsDActuatorNeSontPasAccessibles` ; `ProdProfileTest` |
| **A06 Vulnerable and Outdated Components** | passage à Spring Boot 4.2 ; Dependabot ; `npm audit` dans la CI | CI rouge si une dépendance livrée a une faille grave |
| **A07 Identification and Authentication Failures** | mot de passe de 12 caractères minimum (CNIL) ; limite des tentatives (5 par email, 20 par IP) ; même message que l'email existe ou non ; `token_version` vérifiée à chaque requête ; mot de passe actuel redemandé pour le changer | tokens modifiés, expirés, `alg: none`, d'une ancienne version → 401 ; 6ᵉ tentative → 429 |
| **A08 Software and Data Integrity Failures** | algorithme du JWT imposé ; ordre des écritures et compensation entre les deux bases ; police hébergée par le site | MongoDB en panne → rien dans PostgreSQL ; orphelin détecté |
| **A09 Security Logging and Monitoring Failures** | journal `audit_events` dans la même transaction ; refus sur `/api/admin/**` écrits dans les logs avec l'id et l'IP ; jamais de mot de passe ni de texte venu de l'extérieur dans les logs (CWE-117) | `refusAdminEcritsDansLesLogs` |

## Les points les plus importants

### L'authentification : BCrypt, JWT en cookie et révocation
- **BCrypt** est un algorithme de hash lent exprès (environ 0,1 seconde par calcul), avec un sel aléatoire différent pour chaque mot de passe. Deux comptes avec le même mot de passe ont donc des hash différents, et une base volée ne donne pas les mots de passe.
- **Règle du mot de passe** : au moins 12 caractères, sans règle de composition. La CNIL (délibération 2022-100) conseille la longueur plutôt que la complexité quand les tentatives sont limitées. Le maximum est de 72 **octets**, la limite de BCrypt (un « é » fait 2 octets, un emoji 4).
- **Le JWT** est dans un cookie `HttpOnly`, `SameSite=Strict`, `Secure` en production. Il ne contient que l'id, le rôle et `token_version`, car un JWT se lit sans la clé.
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

### Pas d'énumération des comptes
À la connexion, la réponse est la même (« Invalid email or password. ») que l'email existe ou non. Le temps de réponse est aussi le même : si l'email est inconnu, BCrypt est quand même calculé sur un hash factice. À l'inscription, un email déjà utilisé reçoit la même réponse qu'une inscription réussie, et rien n'est créé.

### La vraie adresse IP derrière le proxy
En production, toutes les requêtes arrivent par Caddy. Sans réglage, le back verrait l'adresse de Caddy pour tous les visiteurs, et la limite de 20 échecs par IP bloquerait tout le site. J'ai donc demandé à Tomcat de lire l'en-tête `X-Forwarded-For`, mais **seulement** si la requête vient du réseau Docker, où seul Caddy peut parler au back. Un client ne peut donc pas inventer une adresse pour contourner la limite. Deux tests le prouvent avec un vrai serveur Tomcat (`TrustedProxyIntegrationTest`, `UntrustedProxyIntegrationTest`).

### Les en-têtes de sécurité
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

### Les comptes à moindre privilège
- **Bases de données** : en production, le back utilise un compte PostgreSQL propriétaire de la seule base gamebase, sans être super-utilisateur, et un compte MongoDB qui n'a que le rôle `readWrite` sur la base gamebase. Une injection ne donnerait ni les autres bases, ni la gestion des comptes.
- **Administrateurs** : aucune route de l'API ne donne le rôle ADMIN. On s'inscrit normalement, puis on lance un script SQL sur le serveur (`backend/scripts/promote-admin.sql`). Il faut donc déjà avoir accès au serveur. `docs/admin.md` recommande un compte ADMIN dédié, distinct du compte personnel (recommandation de la CNIL sur les comptes à privilèges).
- **Conteneur du back** : il tourne avec un utilisateur sans droits (`uid=100`), pas en root.
- **CI** : le jeton de GitHub Actions ne peut que lire le dépôt (`permissions: contents: read`).

### Les secrets
Aucun secret n'est dans le code ni dans Git. Les mots de passe des bases et la clé du JWT sont dans `.env` (développement) ou `.env.prod` (production), exclus de Git. Le dépôt ne contient que des modèles (`.env.example`, `.env.prod.example`) sans vraies valeurs. En production, `.env.prod` doit avoir les droits `600`, et le script de déploiement refuse de continuer sinon.

## RGPD

| Principe | Ce qui est fait |
|---|---|
| Minimisation | seuls l'email, le pseudo et le hash du mot de passe sont collectés ; le journal des admins ne renvoie ni l'id du compte ni l'id de la fiche |
| Information | page Privacy Policy, qui décrit ce que fait vraiment le code (hash, durées, cookies) |
| Droit à l'effacement | suppression réelle du compte ; la base supprime ses favoris (`ON DELETE CASCADE`) |
| Limitation de la conservation | journal des admins purgé après un an ; logs gardés 6 mois au plus ; sauvegardes gardées 14 jours |
| Cookies | seulement deux cookies, strictement nécessaires (connexion, protection CSRF) : exemptés de consentement, donc pas de bandeau |
| Transfert à un tiers | police hébergée par le site, au lieu de Google Fonts qui recevait l'adresse IP de chaque visiteur |
| Hébergement | datacenter dans l'Union européenne prévu (critère du choix de l'hébergeur) |
