# Sécurité

J'ai pris l'OWASP Top 10 2021 comme référence. Pour chaque protection, j'ai suivi trois règles : écrire une ligne dans `docs/securite.md` (ce qui est fait, et contre quelle faille), écrire un test qui prouve que la protection fonctionne, et vérifier que ce test peut échouer en retirant une fois la protection.

## Authentification et rôles

**Les mots de passe**

Les mots de passe sont hashés avec BCrypt, un algorithme lent exprès, avec un sel aléatoire différent pour chaque mot de passe : deux comptes avec le même mot de passe ont des hash différents, et une base volée ne donne pas les mots de passe. La règle demande au moins 12 caractères, sans règle de composition, comme le recommande la CNIL quand les tentatives sont limitées. Le maximum est de 72 octets, la limite de BCrypt. Le mot de passe n'est jamais renvoyé par l'API ni écrit dans les logs.

**Le jeton JWT dans un cookie HttpOnly**

Après la connexion, le back crée un JWT signé, valable 7 jours, qui ne contient que l'id, le rôle et la version du jeton. Je l'ai rangé dans un cookie plutôt que dans le `localStorage` du navigateur.

[IMAGE : code-auth-cookies.png — backend/src/main/java/me/gamebase/config/AuthCookies.java, lignes 52 à 62 : la construction du cookie access_token]

*Cookie qui contient le jeton de connexion – VS Code*

Ligne 55, `httpOnly(true)` rend le cookie illisible par le JavaScript de la page : même une faille XSS ne pourrait pas voler le jeton. Ligne 57, `secure` n'envoie le cookie qu'en HTTPS en production. Ligne 59, `SameSite=Strict` empêche le navigateur de l'envoyer avec une requête qui vient d'un autre site. Ligne 61, le cookie vaut pour tout le site.

À chaque requête, le back relit le compte en base et compare la version et le rôle du jeton (`TokenVersionConverter`). Un changement de mot de passe augmente la version : tous les anciens jetons sont refusés tout de suite. Un jeton modifié, expiré ou signé avec une autre clé reçoit une réponse 401.

**La protection CSRF**

Un cookie part tout seul avec chaque requête, même si elle est déclenchée par un autre site : c'est l'attaque CSRF. Il faut donc une preuve que la requête vient bien de notre page. Le back pose un deuxième cookie, `XSRF-TOKEN`, que le front recopie dans un en-tête.

[IMAGE : code-client-sendjson.png — frontend/src/api/client.js, lignes 64 à 92 : les fonctions csrfToken et sendJson]

*Envoi d'une requête avec le token CSRF – VS Code*

Lignes 66 à 71, le front lit le token dans le cookie, ou le demande au back à la première visite. Ligne 79, chaque requête d'écriture recopie ce token dans l'en-tête `X-XSRF-TOKEN`. Un autre site peut faire envoyer nos cookies par le navigateur, mais il ne peut ni lire ce cookie ni écrire cet en-tête : sa requête est refusée (lignes 75 et 76). Lignes 88 à 90, une réponse d'erreur devient une `ApiError`, utilisée par les pages pour afficher le bon message. `sendJson` est le seul endroit du front qui écrit vers l'API.

**Les règles d'accès et les rôles**

[IMAGE : code-security-config.png — backend/src/main/java/me/gamebase/config/SecurityConfig.java, lignes 82 à 106 : la protection CSRF et les règles d'accès]

*Protection CSRF et règles d'accès de Spring Security – VS Code*

Lignes 83 à 87, le commentaire explique un comportement que j'ai découvert : le support JWT de Spring Security désactive la protection CSRF pour toute requête qui contient un jeton, car il suppose un jeton dans un en-tête. Ici, le jeton est dans un cookie : lignes 90 à 96, je remets la règle standard (`POST`, `PUT`, `PATCH` et `DELETE` toujours protégés). La partie 8.3 raconte cette recherche. Lignes 102 à 106, les règles d'accès sont lues dans l'ordre. Ligne 103, les routes publiques sont ouvertes. Ligne 105, `/api/admin/**` est réservé au rôle ADMIN : un visiteur reçoit 401, un USER 403. Ligne 106, toute autre route demande d'être connecté : c'est le refus par défaut, une route oubliée est protégée et non ouverte.

Le site a deux rôles, USER et ADMIN. Le rôle ADMIN ne s'obtient jamais par l'API : on s'inscrit normalement, puis on lance un script SQL sur le serveur (`backend/scripts/promote-admin.sql`). Un bug de l'application ne peut donc pas donner ce rôle. La documentation (`docs/admin.md`) recommande un compte ADMIN distinct du compte personnel.

**Chacun n'agit que sur ses propres données**

[IMAGE : code-favorite-controller.png — backend/src/main/java/me/gamebase/controller/FavoriteController.java, lignes 51 à 60 : l'ajout d'un favori]

*Ajout d'une fiche aux favoris – VS Code*

Lignes 55 à 57, l'adresse ne contient que la fiche, jamais l'utilisateur. Ligne 58, l'utilisateur vient toujours de son jeton signé (`CurrentUser.id(jwt)`). Il n'existe pas de route du type `/api/users/{id}/favorites`, où il suffirait de changer le numéro pour agir sur le compte d'un autre : c'est la protection contre la faille IDOR, vérifiée par un test entre deux comptes. Ligne 53, `PUT` plutôt que `POST` : envoyer deux fois la requête ne crée pas deux favoris.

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

[IMAGE : code-entry-data-validator.png — backend/src/main/java/me/gamebase/dto/EntryDataValidator.java, lignes 58 à 76 : la vérification récursive des clés et de la profondeur]

*Vérification du contenu libre d'une fiche – VS Code*

Lignes 60 à 62, un contenu trop imbriqué est refusé. Lignes 65 et 66, chaque clé doit être faite de lettres, de chiffres, de `_` et de `-` : une clé qui commence par `$` ou contient un point, utilisée dans les injections MongoDB, est refusée. Ligne 64, la clé refusée n'est jamais recopiée dans le message d'erreur, car Bean Validation interprète `{…}` et `${…}` dans les messages (CWE-917). Lignes 69 et 70, la vérification descend dans chaque valeur, et ligne 75, la taille totale est limitée.

**Les en-têtes de sécurité**

En production, Caddy ajoute des en-têtes de sécurité à toutes les réponses.

[IMAGE : code-caddyfile-headers.png — frontend/Caddyfile, lignes 18 à 43 : le bloc header]

*En-têtes de sécurité ajoutés par Caddy – VS Code*

Ligne 24, HSTS oblige le navigateur à n'utiliser que HTTPS ; la durée commence à 5 minutes et passera à un an une fois le site stable. Ligne 32, la CSP n'autorise que les scripts, styles et polices du site lui-même, ce qui est possible parce que le site n'a ni script dans la page, ni CDN, ni Google Fonts. Lignes 34 et 36, `nosniff` et `X-Frame-Options` empêchent l'exécution d'un fichier mal typé et l'affichage du site dans une iframe. Ligne 42, `-Server` retire le nom du serveur. Caddy refuse aussi un corps de plus de 512 Ko vers `/api`.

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
