# Veille technologique et sécurité

## Méthodologie de veille

[À COMPLÉTER : ma démarche de veille réelle et sa fréquence. Exemple : « Je consacre une demi-heure par semaine à la veille : je lis les alertes reçues, je trie ce qui concerne mes outils, et je note ce qui peut changer le projet. »]

Pendant le projet, j'ai appliqué trois habitudes :
- **vérifier à la source** : avant un choix technique, je lisais la documentation officielle et les notes de version de la version utilisée. Pour Spring Boot 4, beaucoup d'exemples en ligne étaient écrits pour la version 3 : j'ai vérifié les noms directement dans les jars ;
- **vérifier le calendrier de support** des outils, pour ne pas construire sur une version qui ne reçoit plus de correctifs ;
- **noter ce que je trouve** dans `docs/journal.md` et `docs/securite.md`, avec la référence (OWASP, CWE, CNIL), pour pouvoir l'expliquer et le retrouver.

## Sources et outils utilisés

[À COMPLÉTER : mes sources de veille réelles. Exemple : « le site du CERT-FR (alertes et avis), les notes de version de Spring (spring.io/blog), les alertes de sécurité de GitHub, la newsletter X, le compte Y ».]

[À COMPLÉTER : mes outils de veille. Exemple : « un lecteur de flux RSS (Feedly), les notifications de GitHub, un dossier de favoris classé par thème ».]

Les références que j'ai utilisées pendant tout le projet :
- **OWASP Top 10 2021** : la liste des dix catégories de failles les plus fréquentes, qui m'a servi de grille pour chaque protection (partie 8) ;
- **les références CWE** (Common Weakness Enumeration), citées dans `docs/securite.md` pour préciser chaque faille ;
- **les recommandations de la CNIL** : mots de passe (délibération 2022-100), cookies (lignes directrices de 2020), comptes à privilèges ;
- **WCAG 2.2 et RGAA 4.1** pour l'accessibilité ;
- **les notes de version et le calendrier de support** de Spring Boot ;
- **les documentations officielles** de Spring, React, Docker, Caddy et Debian.

## Veille sur les vulnérabilités

La veille sur les vulnérabilités des dépendances est en partie **automatisée** :
- **Dependabot** ouvre une pull request dès qu'une faille est publiée sur une dépendance Maven, npm, une action GitHub ou une image Docker du projet ;
- **`npm audit`** tourne dans la CI : elle devient rouge si une dépendance livrée aux visiteurs a une faille grave ;
- **les images Docker** sont reconstruites à chaque déploiement avec les dernières images de base (`docker compose build --pull`), qui contiennent les correctifs de sécurité ;
- **le serveur** recevra les mises à jour de sécurité automatiquement (`unattended-upgrades`, section 6 de `docs/deploiement.md`).

L'automatisation ne remplace pas la lecture : chaque proposition de Dependabot est vérifiée par la CI avant d'être fusionnée, et une faille dans un comportement du framework (comme celle de la sous-partie 11.5) ne se voit pas dans une liste de versions.

## Application de la veille au projet

| Information | Ce que j'ai fait |
|---|---|
| La branche 3.5 de Spring Boot ne reçoit plus de correctifs de sécurité gratuits depuis mi-2026 | passage à Spring Boot 4.2 dès le squelette du projet, quand la migration ne coûtait presque rien (étape 1) |
| Le support JWT de Spring Security désactive la protection CSRF pour toute requête qui contient un token | la règle CSRF standard est remise dans `SecurityConfig`, et un test prouve qu'elle sert (étape 3, sous-partie 11.5) |
| Bean Validation interprète `{…}` et `${…}` dans les messages d'erreur (CWE-917, injection dans un modèle de message) | une clé refusée dans `data` n'est jamais recopiée dans le message ; testé avec la clé `${1+1}{evil}` (étape 4) |
| En janvier 2022, un tribunal allemand (LG München) a condamné un site qui chargeait Google Fonts depuis les serveurs de Google : l'adresse IP du visiteur était transmise sans son consentement | la police Inter Tight est hébergée par le site (étape 2) |
| MockMvc n'écrit pas l'attribut `SameSite` du cookie CSRF, alors que Tomcat le fait | ce point est testé sur un vrai serveur Tomcat, pas avec MockMvc (étape 5) |
| La CNIL recommande, quand les tentatives sont limitées, une longueur suffisante plutôt que des règles de composition | mot de passe de 12 caractères minimum, sans règle de composition, et limite des tentatives (étape 3) |
| Les recommandations de la CNIL sur les cookies (2020) exemptent de consentement les cookies strictement nécessaires | deux cookies seulement, sans bandeau, listés dans la Privacy Policy (étape 3) |
| Dependabot et `npm audit` signalent les failles connues des dépendances | Dependabot activé, `npm audit` bloquant dans la CI pour les dépendances livrées aux visiteurs (étape 5) |

## Recherche technique en anglais

**Le contexte**

À l'étape 3, j'ai mis en place la connexion avec un JWT rangé dans un cookie `HttpOnly`, et la protection CSRF de Spring Security. En écrivant les tests de sécurité, j'ai voulu vérifier qu'une requête `POST` d'un utilisateur connecté, **sans** token CSRF, était bien refusée (403). Elle ne l'était pas : la requête passait les filtres de sécurité.

**La recherche**

[À COMPLÉTER : les mots-clés que j'ai cherchés (en anglais), et les pages réellement consultées : titre de la page, site, adresse. Exemple : « J'ai cherché "spring security csrf disabled jwt resource server" et j'ai lu la page "Cross Site Request Forgery (CSRF)" de la documentation de référence de Spring Security (docs.spring.io). »]

D'après mon journal, j'ai trouvé la cause en lisant le code compilé de la classe `OAuth2ResourceServerConfigurer` de Spring Security (méthode `registerDefaultCsrfOverride`) : quand une requête contient un token, le support JWT désactive la protection CSRF. C'est logique pour un token envoyé dans l'en-tête `Authorization`, qu'un autre site ne peut pas ajouter. Mais dans Gamebase, le token est dans un cookie, que le navigateur envoie tout seul, même si la requête vient d'un autre site : la protection CSRF reste donc nécessaire.

**Extrait de la documentation en anglais**

[À COMPLÉTER : recopier ici un court extrait (environ 5 à 10 lignes) de la page en anglais que j'ai consultée, avec sa source (titre, site, adresse, date de consultation).]

**Ma traduction**

[À COMPLÉTER : ma propre traduction de l'extrait en français, faite sans traducteur automatique.]

**Ce que j'en ai fait**

- J'ai remis la règle CSRF standard (toujours vérifier `POST`, `PUT`, `PATCH`, `DELETE`) avec un post-processeur du filtre CSRF, dans `SecurityConfig` (sous-partie 8.2).
- J'ai écrit le test `csrfResteActifQuandLaRequeteContientUnToken`. Sans la correction, il échoue : la requête répondait 405 au lieu de 403.
- J'ai ajouté une ligne dans `docs/securite.md` (A01, CSRF, CWE-352).

Ce que j'en retiens : un réglage par défaut d'un framework est pensé pour le cas le plus courant. Quand on s'en écarte (ici, un token dans un cookie au lieu d'un en-tête), il faut vérifier par un test que la protection fonctionne vraiment.
