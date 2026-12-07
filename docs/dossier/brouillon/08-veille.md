# Veille sur les vulnérabilités

## Mes sources et ma méthode

Ma veille repose sur des sources officielles, que je consulte avant un choix technique et quand une alerte concerne un outil du projet :

| Source | Ce que j'y cherche |
|---|---|
| OWASP Top 10 | la grille des failles les plus fréquentes, qui m'a servi pour chaque protection (partie 5.2) |
| CNIL | les recommandations sur les mots de passe, les cookies et la journalisation |
| Documentation et avis de sécurité de Spring | le comportement exact de Spring Security, le calendrier de support des versions, les failles publiées |
| CERT-FR | les alertes et avis de sécurité publiés par l'État |
| Dependabot et `npm audit` | les failles connues des dépendances du projet, signalées automatiquement |

Une partie de la veille est automatisée. Dependabot ouvre une pull request dès qu'une faille est publiée sur une dépendance Maven, npm, une action GitHub ou une image Docker du projet. `npm audit` rend la CI rouge si une dépendance livrée aux visiteurs a une faille grave. Les images Docker sont reconstruites à chaque déploiement avec les dernières images de base. L'automatisation ne remplace pas la lecture : une faille dans le comportement d'un framework, comme celle de la partie 8.3, ne se voit pas dans une liste de versions. Je note ce que je trouve dans `docs/journal.md` et `docs/securite.md`, avec sa référence (OWASP, CWE, CNIL).

## Ce que la veille a changé dans le projet

| Information | Ce que j'ai fait |
|---|---|
| La branche 3.5 de Spring Boot ne reçoit plus de correctifs de sécurité gratuits | passage à Spring Boot 4.2 dès le squelette du projet, quand la migration ne coûtait presque rien |
| Le support JWT de Spring Security désactive la protection CSRF pour toute requête qui contient un jeton | règle CSRF remise dans `SecurityConfig`, prouvée par un test (partie 8.3) |
| Bean Validation interprète `{…}` et `${…}` dans les messages d'erreur (CWE-917) | une clé refusée dans `data` n'est jamais recopiée dans le message ; testé avec la clé `${1+1}{evil}` |
| Un tribunal allemand (Munich, 2022) a condamné un site qui chargeait Google Fonts : l'adresse IP du visiteur était transmise à Google sans son accord | la police Inter Tight est hébergée par le site |
| La CNIL recommande la longueur plutôt que la complexité quand les tentatives sont limitées | 12 caractères minimum, sans règle de composition, et limite des tentatives |
| La CNIL exempte de consentement les cookies strictement nécessaires | deux cookies seulement, sans bandeau, listés dans la Privacy Policy |
| MockMvc, l'outil de test de Spring, n'écrit pas l'attribut `SameSite` du cookie CSRF | ce point est testé sur un vrai serveur Tomcat |

## Une recherche dans la documentation anglaise de Spring Security

**Le problème**

À l'étape 3, j'ai rangé le JWT dans un cookie `HttpOnly` et activé la protection CSRF de Spring Security. En écrivant les tests de sécurité, j'ai voulu vérifier qu'une requête `POST` d'un utilisateur connecté, sans token CSRF, était refusée. Elle ne l'était pas : elle passait les filtres de sécurité. J'ai trouvé la cause en lisant le code de Spring Security : le support JWT désactive la protection CSRF dès qu'une requête contient un jeton, car il suppose un jeton envoyé dans un en-tête. Je devais donc décider si mon application avait encore besoin de cette protection.

**La recherche**

J'ai lu la page « Cross Site Request Forgery (CSRF) » de la documentation de référence de Spring Security, en anglais.

[IMAGE : spring-doc-csrf.png — la page https://docs.spring.io/spring-security/reference/features/exploits/csrf.html ouverte sur la section « When to use CSRF protection »]

*Documentation de Spring Security sur le CSRF – Chrome*

**L'extrait en anglais**

> « When should you use CSRF protection? Our recommendation is to use CSRF protection for any request that could be processed by a browser by normal users. If you are creating a service that is used only by non-browser clients, you likely want to disable CSRF protection. »
>
> « What if my application is stateless? That does not necessarily mean you are protected. »
>
> « This happens because, while the evil website cannot see your cookies, the cookies associated with your bank are still sent along with the request. »

Source : Spring Security Reference, « Cross Site Request Forgery (CSRF) », sections « When to use CSRF protection », « CSRF and Stateless Browser Applications » et « What is a CSRF Attack? », https://docs.spring.io/spring-security/reference/features/exploits/csrf.html.

**Ma traduction**

> « Quand faut-il utiliser la protection CSRF ? Nous recommandons d'utiliser la protection CSRF pour toute requête qui pourrait être traitée par un navigateur, par des utilisateurs ordinaires. Si vous créez un service utilisé uniquement par des clients qui ne sont pas des navigateurs, vous voudrez sans doute désactiver la protection CSRF. »
>
> « Et si mon application est sans état ? Cela ne veut pas forcément dire que vous êtes protégé. »
>
> « Cela se produit parce que, même si le site malveillant ne peut pas voir vos cookies, les cookies associés à votre banque sont quand même envoyés avec la requête. »

**Ce que j'en ai fait**

Gamebase est utilisé par des navigateurs, et son jeton est dans un cookie, que le navigateur envoie tout seul : d'après la documentation, la protection CSRF reste nécessaire, même si l'application est sans état. J'ai donc remis la règle CSRF standard dans `SecurityConfig` (partie 5.1), écrit le test `csrfResteActifQuandLaRequeteContientUnToken`, qui échoue sans la correction, et ajouté une ligne dans `docs/securite.md` (A01, CWE-352). Ce que j'en retiens : un réglage par défaut est pensé pour le cas le plus courant ; quand on s'en écarte, il faut vérifier par un test que la protection fonctionne vraiment.
