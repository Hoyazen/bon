# Sécurité

J'ai pris l'OWASP Top 10 2021 comme référence. Pour chaque protection, j'ai suivi trois règles : écrire une ligne dans `docs/securite.md` (ce qui est fait, et contre quelle faille), écrire un test qui prouve que la protection fonctionne, et vérifier que ce test peut échouer en retirant une fois la protection.

## Authentification et rôles

**Les mots de passe**

Les mots de passe sont hashés avec BCrypt, un algorithme lent exprès, avec un sel aléatoire différent pour chaque mot de passe : deux comptes avec le même mot de passe ont des hash différents, et une base volée ne donne pas les mots de passe. La règle demande au moins 12 caractères, sans règle de composition, comme le recommande la CNIL quand les tentatives sont limitées. Le maximum est de 72 octets, la limite de BCrypt. Le mot de passe n'est jamais renvoyé par l'API ni écrit dans les logs.

```java
// BCrypt : hash lent avec un sel aléatoire par mot de passe
@Bean
public PasswordEncoder passwordEncoder() {
    return new BCryptPasswordEncoder();
}
```

*Choix de BCrypt pour hasher les mots de passe – SecurityConfig.java*

Cette méthode choisit l'algorithme qui hashe les mots de passe : BCrypt. Grâce à `@Bean`, Spring crée cet objet une seule fois et le fournit au reste de l'application, qui s'en sert pour hasher le mot de passe à l'inscription et pour le vérifier à la connexion. Seul le hash est enregistré en base, jamais le mot de passe en clair. Pour changer d'algorithme un jour, il suffirait de modifier cette méthode.

**Le jeton JWT dans un cookie HttpOnly**

Après la connexion, le back crée un JWT signé, valable 7 jours, qui ne contient que l'id, le rôle et la version du jeton. Je l'ai rangé dans un cookie plutôt que dans le `localStorage` du navigateur.

Le cookie `access_token` a trois protections : `HttpOnly` le rend illisible par le JavaScript de la page, donc même une faille XSS ne pourrait pas voler le jeton ; `Secure` ne l'envoie qu'en HTTPS en production ; `SameSite=Strict` empêche le navigateur de l'envoyer avec une requête qui vient d'un autre site.

À chaque requête, le back relit le compte en base et compare la version et le rôle du jeton (`TokenVersionConverter`). Un changement de mot de passe augmente la version : tous les anciens jetons sont refusés tout de suite. Un jeton modifié, expiré ou signé avec une autre clé reçoit une réponse 401.

**La protection CSRF**

Un cookie part tout seul avec chaque requête, même si elle est déclenchée par un autre site : c'est l'attaque CSRF. Il faut donc une preuve que la requête vient bien de notre page. Le back pose un deuxième cookie, `XSRF-TOKEN`, que le front recopie dans un en-tête.

Le front lit ce token dans le cookie, ou le demande au back à la première visite, et le recopie dans l'en-tête `X-XSRF-TOKEN` de chaque requête d'écriture. Un autre site peut faire envoyer nos cookies par le navigateur, mais il ne peut ni lire ce cookie ni écrire cet en-tête : sa requête est refusée (403). Toutes les écritures vers l'API passent par une seule fonction du front, `sendJson`.

**Les règles d'accès et les rôles**

Les règles d'accès sont écrites une seule fois, dans `SecurityConfig`, et lues dans l'ordre : les routes publiques sont ouvertes à tous, `/api/admin/**` est réservé au rôle ADMIN, et toute autre route demande d'être connecté. Une route oubliée n'est donc jamais ouverte par erreur. Chaque règle est vérifiée par un test, par exemple pour le journal de l'espace admin :

```java
@Test
void journalRefuseAuxVisiteursEtAuxUtilisateurs() throws Exception {
    mockMvc.perform(get("/api/admin/audit")).andExpect(status().isUnauthorized());
    mockMvc.perform(get("/api/admin/audit").cookie(user)).andExpect(status().isForbidden());
}
```

*Test d'accès refusé au journal de l'espace admin – AdminEntryIntegrationTest.java*

Ce test vérifie que le journal de l'espace admin est bien protégé. `mockMvc.perform` envoie une vraie requête à l'API, d'abord sans être connecté, puis avec le cookie d'un compte USER (`cookie(user)`). Le test attend la réponse 401 (`isUnauthorized`) dans le premier cas, et 403 (`isForbidden`) dans le second. Si la règle d'accès était retirée par erreur, ce test échouerait tout de suite.

Dans `SecurityConfig`, j'ai aussi dû remettre la protection CSRF : le support JWT de Spring Security la désactive pour toute requête qui contient un jeton, car il suppose un jeton dans un en-tête, alors qu'ici il est dans un cookie. J'ai donc remis la règle standard (`POST`, `PUT`, `PATCH` et `DELETE` toujours protégés) ; la partie 8.3 raconte cette recherche.

Le site a deux rôles, USER et ADMIN. Le rôle ADMIN ne s'obtient jamais par l'API : on s'inscrit normalement, puis on lance un script SQL sur le serveur (`backend/scripts/promote-admin.sql`). Un bug de l'application ne peut donc pas donner ce rôle. La documentation (`docs/admin.md`) recommande un compte ADMIN distinct du compte personnel.

**Chacun n'agit que sur ses propres données**

Les routes des favoris ne contiennent que la fiche, jamais l'utilisateur : l'utilisateur vient toujours de son jeton signé (`CurrentUser.id(jwt)`). Il n'existe pas de route du type `/api/users/{id}/favorites`, où il suffirait de changer le numéro pour agir sur le compte d'un autre : c'est la protection contre la faille IDOR, vérifiée par un test entre deux comptes. L'ajout utilise `PUT` plutôt que `POST` : envoyer deux fois la requête ne crée pas deux favoris.

## Protection contre les vulnérabilités

| Faille (OWASP 2021) | Ce que j'ai fait | Preuve |
|---|---|---|
| A01 Contrôle d'accès | refus par défaut ; admin réservé au rôle ADMIN ; pas d'IDOR ; DTO limités aux champs modifiables ; CSRF sur chaque écriture | tests 401 et 403 sur chaque route admin ; test IDOR ; test CSRF |
| A02 Cryptographie | BCrypt ; JWT signé avec une clé d'au moins 256 bits ; cookies `Secure` ; HTTPS | mot de passe jamais renvoyé ; attributs des cookies testés |
| A03 Injection | Spring Data et JPQL à paramètres ; slugs validés ; clés `$` et `.` refusées dans `data` | tests du validateur ; slug invalide → 400 |
| A04 Conception | taille et profondeur de `data` limitées ; verrou optimiste ; suppression en deux temps | 409 d'un formulaire trop ancien |
| A05 Configuration | erreurs sans détail technique ; CORS limité au front ; en-têtes de sécurité ; aucun port de base ouvert | tests du profil de production |
| A06 Composants | Spring Boot 4.2 ; Dependabot ; `npm audit` dans la CI | CI rouge si une dépendance a une faille grave |
| A07 Authentification | 12 caractères ; limite des tentatives ; même réponse que l'email existe ou non ; révocation des jetons | 6ᵉ tentative → 429 ; jeton falsifié → 401 |
| A08 Intégrité | algorithme du JWT imposé ; ordre des écritures et compensation | MongoDB en panne → rien dans PostgreSQL |
| A09 Journalisation | journal des actions admin ; refus d'accès admin écrits dans les logs ; jamais de mot de passe dans les logs | test des logs de refus |

**L'injection NoSQL dans le contenu libre**

Le champ `data` d'une fiche accepte n'importe quelle forme. Il est donc vérifié en entier, avant d'être écrit dans MongoDB.

`EntryDataValidator` parcourt tout le contenu, à chaque niveau : un contenu trop imbriqué ou trop gros est refusé, et chaque clé doit être faite de lettres, de chiffres, de `_` et de `-`. Une clé qui commence par `$` ou contient un point, utilisée dans les injections MongoDB, donne donc une réponse 400. La clé refusée n'est jamais recopiée dans le message d'erreur, car Bean Validation interprète `{…}` et `${…}` dans les messages (CWE-917).

**Les en-têtes de sécurité**

En production, Caddy ajoute des en-têtes de sécurité à toutes les réponses.

HSTS oblige le navigateur à n'utiliser que HTTPS ; la durée commence à 5 minutes et passera à un an une fois le site stable. La CSP n'autorise que les scripts, styles et polices du site lui-même, ce qui est possible parce que le site n'a ni script dans la page, ni CDN, ni Google Fonts. `nosniff` et `X-Frame-Options` empêchent l'exécution d'un fichier mal typé et l'affichage du site dans une iframe, et le nom du serveur est retiré des réponses. Caddy refuse aussi un corps de plus de 512 Ko vers `/api`.

**Les secrets et les comptes des bases**

Aucun secret n'est dans Git : les mots de passe des bases et la clé du JWT sont dans `.env` ou `.env.prod`, exclus du dépôt. En production, le back utilise un compte PostgreSQL limité à la base gamebase, sans droits de super-utilisateur, et un compte MongoDB qui n'a que le rôle `readWrite` sur sa base.

## Données personnelles et RGPD

| Principe | Ce qui est fait |
|---|---|
| Minimisation | seuls l'email, le pseudo et le hash du mot de passe sont collectés |
| Information | une page Privacy Policy décrit ce que fait vraiment le code : hash, durées, cookies |
| Droit à l'effacement | l'utilisateur supprime son compte en redonnant son mot de passe ; ses favoris sont supprimés avec lui (`ON DELETE CASCADE`) |
| Conservation limitée | journal des admins purgé après un an ; logs gardés 6 mois au plus ; sauvegardes gardées 14 jours |
| Cookies | deux cookies strictement nécessaires (connexion, CSRF), exemptés de consentement : pas de bandeau |
| Transfert à un tiers | police hébergée par le site, au lieu de Google Fonts qui recevait l'adresse IP de chaque visiteur |
| Hébergement | serveur dans l'Union européenne, critère du choix de l'hébergeur (partie 7.3) |

[IMAGE : site-privacy-policy.png — la page Privacy Policy du site, sur la partie qui présente les données collectées, leurs durées de conservation et les cookies]

*Page Privacy Policy – Chrome*
