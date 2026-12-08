# Questions probables du jury (préparation de l'oral)

Ce fichier ne fait pas partie du dossier et n'est pas inclus dans le fichier Word. Les questions suivent la numérotation du dossier (version du 06/12/2026). Les réponses marquées « réponse personnelle » sont à préparer à l'oral, avec mes propres mots.

## Compétences et résumé

1. **Quelle compétence est la moins couverte par votre projet ?**
   La mise en production (DevOps, parties 7.2 et 7.3) : le site n'est pas encore en ligne. J'ai la CI, Dependabot, le script `deploy.sh`, la procédure complète et la pile de production testée sur mon PC. Je peux la montrer en direct.
2. **Quelle compétence vous a demandé le plus d'efforts ?**
   Réponse personnelle. Pistes : les composants métier de l'admin, avec deux bases sans transaction commune (4.3), ou la sécurité, avec le CSRF et le JWT en cookie (5.1, 8.3).
3. **Où voit-on l'accès aux données NoSQL ?**
   Partie 4.2 : la méthode `currentData`, qui lit un document par ses trois slugs. Dans le code : `EntryDetail` (document, index unique composé) et `EntryDetailRepository` (méthodes dérivées, projection) ; partie 4.3 : `writeData`.
4. **Lisez votre summary en anglais.**
   Relire le Summary à voix haute avant l'examen.

## 1. Présentation du projet

1. **Pourquoi un projet personnel, et qui l'a validé ?**
   Projet personnel réalisé seul pendant la formation (1.1). Mon formateur a validé le sujet et m'a aidé à valider mes diagrammes. Je suis le commanditaire : les critères de validation étaient écrits à l'avance dans chaque plan d'étape.
2. **Qui sont les utilisateurs, et que peuvent-ils faire ?**
   Les trois personas (1.2) : visiteur (consulter), USER (favoris, mot de passe, suppression du compte), ADMIN (fiches, journal, contrôle de cohérence).
3. **Pourquoi le site est-il en anglais ?**
   Public de joueurs qui lisent l'anglais ; V1 en anglais, français prévu. Les textes du contenu sont déjà prévus pour plusieurs langues (`"name": { "en": "…" }`).
4. **Qu'avez-vous laissé hors du périmètre, et pourquoi ?**
   Connexion Discord, emails, français, guides, admin des jeux et des catégories, SonarCloud (1.3). Priorité : un site complet et sécurisé dans le délai.

## 2. Organisation du travail

1. **Votre historique Git couvre 6 jours : comment l'expliquez-vous ?**
   Réponse personnelle à préparer honnêtement. Le dossier dit seulement que le développement a suivi la phase de conception (besoins, maquette, diagrammes), sans dates pour cette phase.
2. **Comment avez-vous organisé le travail seul ?**
   5 étapes et des sous-étapes, un plan écrit et validé avant chaque étape, un commit par petite étape, un tag en fin d'étape, un bilan dans `journal.md`, un tableau Trello (2.1).
3. **Comment avez-vous suivi la qualité ?**
   Tests avec chaque fonctionnalité, test d'accès refusé, test qui doit pouvoir échouer, ESLint, CI, Dependabot, Lighthouse, WCAG et RGAA (2.3).
4. **Que mesure Lighthouse, et pourquoi vos scores varient-ils ?**
   Performance, accessibilité, bonnes pratiques, SEO ; simulation d'un téléphone, donc quelques points de variation. On compare des écarts nets (tier list 48 → 86).

## 3. Conception

1. **Différence entre `include` et `extend` dans votre diagramme de cas d'utilisation ?**
   `include` : toujours exécuté (confirmer avec son mot de passe, enregistrer dans le journal). `extend` : facultatif (filtrer une liste) (3.1).
2. **Pourquoi deux bases de données ?**
   PostgreSQL pour les données liées et contraintes ; MongoDB pour le détail des fiches, dont la forme change d'une catégorie à l'autre (3.4). Règle « PostgreSQL décide, MongoDB suit » (3.3).
3. **Expliquez une cardinalité de votre MCD.**
   CATÉGORIE (0,n) – FICHE (1,1) : une catégorie peut être vide ; une fiche est toujours dans une seule catégorie, d'où `entries.category_id NOT NULL`.
4. **Comment passe-t-on d'une association (n,n) au modèle physique ?**
   Elle devient une table : `favorites (#user_id, #entry_id, created_at)`, clé primaire composée des deux clés étrangères (`pk_favorites`).
5. **Pourquoi le journal n'a-t-il pas de clé étrangère vers la fiche ?**
   L'événement DELETE doit survivre à la fiche (RG12). Les slugs et le pseudo sont recopiés : historisation volontaire. Vers `users` : `ON DELETE SET NULL`.
6. **Que signifie « des données, pas du code » ?**
   Les réglages par catégorie sont en base (filtres, forme des cartes, textes) ; aucun nom de catégorie dans le front. Genshin Impact ajouté par un seul fichier JSON (3.3).
7. **Avez-vous respecté la maquette ?**
   Oui, avec des écarts justifiés (3.2) : largeur du contenu, onglet Review en « Coming soon », bouton Discord désactivé. Comparaison de trois pages en 4.4.

## 4. Réalisations

1. **Pourquoi Flyway plutôt que laisser Hibernate créer les tables ?**
   Scripts versionnés, historique clair, même base partout ; `ddl-auto=validate`. Une migration commitée ne se modifie jamais (4.1).
2. **Que se passe-t-il si MongoDB tombe pendant la création d'une fiche ?**
   L'exception sort de la méthode `@Transactional`, Spring annule PostgreSQL : ni fiche ni événement d'audit. Réponse 500 avec un message général (4.3, 6.2).
3. **Pourquoi `saveAndFlush` et pas `save` ?**
   L'`INSERT` part tout de suite : une violation de `uq_entries_category_slug` est détectée avant d'écrire dans MongoDB.
4. **Qu'est-ce que le verrou optimiste ?**
   Colonne `version` (`@Version`). Le formulaire envoie la version lue ; si elle a changé, 409. Hibernate ajoute `WHERE version = ?` à l'`UPDATE`.
5. **Qu'est-ce que le problème N+1, et comment l'avez-vous évité ?**
   Une requête par élément d'une liste. Évité par `findByGameAndCategory` : une seule requête MongoDB par liste (4.2).
6. **Pourquoi filtrer les listes dans le navigateur ?**
   Quelques dizaines de fiches par catégorie : instantané, sans appel à l'API à chaque lettre (4.4).
7. **Qu'est-ce qu'un DTO, et pourquoi ne jamais renvoyer les entités ?**
   Objet de transfert ; on choisit les champs qui sortent (jamais `password_hash`), et l'API ne dépend pas de la structure de la base (3.3).

8. **Avez-vous écrit des requêtes à la main ?**
   Deux, toujours avec des paramètres. La purge du journal après un an (`@Modifying`) : une seule requête `DELETE`, alors que la méthode dérivée équivalente chargerait chaque ligne en mémoire avant de la supprimer. Et `findAllKeys`, une requête JPQL qui crée directement un DTO avec les trois slugs, pour le contrôle de cohérence ; son équivalent MongoDB utilise une projection (`fields`) qui ne lit pas `data` (4.2).
9. **Comment garantissez-vous un seul document MongoDB par fiche ?**
   Index unique composé `uq_entry_details_game_category_slug` sur `game`, `category` et `slug`, déclaré avec `@CompoundIndex` dans `EntryDetail` et créé au démarrage (auto-index-creation). Son nom suit la même convention que les contraintes PostgreSQL (4.2).
10. **Que se passe-t-il si le slug est déjà pris ?**
   `createEntry` appelle d'abord `checkSlugIsFree`, qui cherche avec `findByCategoryIdAndSlug` : une `ConflictException` donne une réponse 409. Si deux admins créent le même slug au même moment, `saveAndFlush` (dans `saveNewEntry`) fait partir l'`INSERT` tout de suite et la contrainte `uq_entries_category_slug` refuse le second, avant l'écriture dans MongoDB (4.3).
11. **Comment fonctionne la compensation ?**
   `writeData` lit l'ancien contenu du document avant de l'écrire, puis enregistre auprès de la transaction l'action qui défait l'écriture : si le commit PostgreSQL échoue, l'ancien contenu est remis, ou le document est supprimé. Elle n'est enregistrée qu'après une écriture MongoDB réussie (4.3).
12. **Comment sont construits les filtres d'une liste ?**
   Ils viennent de la table `category_filters`, renvoyée par l'API. Un groupe qui n'a qu'une seule valeur est caché. Tous les filtres choisis et la recherche sont combinés dans le même `filter` (rareté, `every` pour les filtres, recherche par nom) (4.4).
13. **Qu'est-ce que le *mass assignment*, et comment l'évitez-vous ?**
   Un attaquant ajoute au JSON un champ qu'il ne devrait pas modifier (`role`, `game`…). Le DTO `EntryCreateRequest` ne contient que les champs modifiables : un champ en plus est ignoré ; le jeu et la catégorie viennent de l'adresse. `@Valid` dans le contrôleur déclenche la validation, et `@ValidEntryData` vérifie tout le contenu de `data` (4.5, 5.2).
14. **Pourquoi avoir découpé `createEntry` en petites méthodes ?**
   Pour que la méthode principale se lise comme la liste des étapes : vérifier le slug, enregistrer dans PostgreSQL, écrire le journal, écrire dans MongoDB. Les détails sont dans `checkSlugIsFree` et `saveNewEntry` (construction de l'objet `Entry`, `saveAndFlush` et son `try/catch`). Le comportement n'a pas changé : les mêmes tests passent (4.3).

## 5. Sécurité

1. **Pourquoi un JWT en cookie plutôt que dans le `localStorage` ?**
   `HttpOnly` : illisible en JavaScript, donc une faille XSS ne peut pas voler le jeton. Contrepartie : le cookie part tout seul, d'où la protection CSRF (5.1).
2. **Expliquez une attaque CSRF et votre protection.**
   Un autre site fait envoyer une requête par le navigateur de la victime, avec ses cookies. Protection : cookie `XSRF-TOKEN` recopié dans l'en-tête `X-XSRF-TOKEN` ; un autre site ne peut ni lire le cookie ni écrire l'en-tête.
3. **Comment révoquez-vous un JWT ?**
   `token_version` en base, comparée à chaque requête par `TokenVersionConverter`. Changer de mot de passe l'augmente : tous les anciens jetons sont refusés.
4. **Pourquoi BCrypt et pas SHA-256 ?**
   BCrypt est lent exprès et salé : il ralentit la force brute ; SHA-256 est très rapide, donc mauvais pour des mots de passe.
5. **Comment empêchez-vous l'injection NoSQL ?**
   `EntryDataValidator` refuse les clés qui commencent par `$` ou contiennent `.`, limite la profondeur et la taille ; requêtes Spring Data à paramètres (5.2).
6. **Pourquoi une page 404 plutôt qu'un 403 sur `/admin` côté front ?**
   Ne pas révéler l'existence de l'espace admin. La vraie protection est le 401 ou le 403 du back.
7. **Comment respectez-vous le RGPD ?**
   Minimisation, Privacy Policy, suppression réelle du compte, purge du journal après un an, logs 6 mois, sauvegardes 14 jours, deux cookies strictement nécessaires, police hébergée par le site (5.3).

8. **Où est configuré BCrypt ?**
   Dans `SecurityConfig`, le bean `passwordEncoder()` renvoie un `BCryptPasswordEncoder`. Les services reçoivent un `PasswordEncoder` et ne dépendent pas de l'algorithme choisi (5.1).
9. **Pourquoi calculer le hash même quand l'email est déjà utilisé ?**
   Pour que la réponse prenne le même temps dans les deux cas : on ne peut pas savoir si un email a un compte. À l'inscription, rien n'est créé et la réponse est la même ; à la connexion, un hash factice est comparé quand l'email est inconnu (4.3, 5.1).
10. **Quelle différence entre 401 et 403 ?**
   401 : pas connecté (pas de jeton, ou jeton invalide). 403 : connecté, mais sans le droit, par exemple un USER sur `/api/admin/**` (5.1).

## 6. Tests

1. **Différence entre test unitaire et test d'intégration dans votre projet ?**
   Unitaire : une classe seule, dépendances simulées avec Mockito, sans base. Intégration : vraies bases de test, vrais filtres de sécurité (6.1).
2. **Comment êtes-vous sûr qu'un test de sécurité sert à quelque chose ?**
   J'ai retiré la protection une fois et vu le test échouer (correction CSRF : 405 au lieu de 403).
3. **Pourquoi cette fonctionnalité pour le jeu d'essai ?**
   Elle traverse toutes les couches et les deux bases, avec la sécurité et le journal (6.2).
4. **Quel écart avez-vous rencontré, et comment l'avez-vous corrigé ?**
   Erreurs 400 sans leur champ ; faux 409 au deuxième enregistrement ; erreur imprévue sans 500. Chaque fois une correction et un test.
5. **Pourquoi « 89 entries without a MongoDB document » n'est-il pas une erreur ?**
   Une fiche sans détail est valide (catalysts, fiches non détaillées). Seul un document sans fiche est une vraie incohérence.
6. **Quelles sont les limites de vos tests ?**
   Pas de mesure de couverture, pas de tests dans un vrai navigateur, procédure serveur non exécutée.

## 7. Déploiement et démarche DevOps

1. **Pourquoi un `Dockerfile` en deux étapes ?**
   L'image livrée n'a que le JRE et le `.jar` : plus petite, moins de failles ; le JDK et Maven restent dans l'étape de build (7.1).
2. **Pourquoi seul Caddy publie-t-il des ports ?**
   Docker ouvre un port publié avant le pare-feu : un port sur une base l'ouvrirait sur Internet.
3. **Comment la CI gère-t-elle les secrets ?**
   Aucun secret stocké : la clé JWT est générée à chaque exécution ; le jeton GitHub ne peut que lire le dépôt (7.2).
4. **Pourquoi déployer un tag et pas la branche `main` ?**
   On sait exactement quelle version tourne, et on peut revenir à la précédente (7.3).
5. **Comment avez-vous testé la restauration ?**
   Sauvegarde, suppression des volumes, restauration ; mêmes nombres avant et après (1 compte, 110 fiches, 1 favori, 21 documents).
6. **Pourquoi ne pas avoir pris un autre hébergeur pour mettre en ligne quand même ?**
   Trois à quatre fois plus cher pour quelques jours avant l'examen ; tout est prêt et testé en local ; plan B (Scaleway) documenté ; preuve datée de la rupture de stock.

7. **Que fait exactement le job backend de la CI ?**
   Il récupère le code, installe Java 21 (`setup-java`, avec un cache des dépendances Maven), génère une clé JWT de test (`openssl rand`, écrite dans `$GITHUB_ENV`, jamais dans le dépôt), puis lance `./mvnw --batch-mode verify`, qui compile, teste et construit le `.jar`. Les bases de test sont des services du job. Le jeton GitHub n'a que le droit de lire le dépôt (7.2).

## 8. Veille sur les vulnérabilités

1. **Quelles sont vos sources de veille ?**
   OWASP, CNIL, documentation et avis de sécurité de Spring, CERT-FR, Dependabot et `npm audit` (8.1). Préparer un exemple concret de consultation.
2. **Donnez un exemple où la veille a changé votre code.**
   Fin du support de Spring Boot 3.5 → passage à 4.2 ; Google Fonts et RGPD → police hébergée par le site (8.2).
3. **Qu'est-ce que la CWE-917, et pourquoi vous concerne-t-elle ?**
   Injection dans un langage d'expression : Bean Validation interprète `{…}` et `${…}` dans les messages ; une clé envoyée ne doit jamais y être recopiée.
4. **Lisez et traduisez l'extrait anglais de votre dossier.**
   Relire l'extrait de la partie 8.3 et sa traduction à voix haute ; savoir expliquer pourquoi « stateless » ne protège pas du CSRF quand le jeton est dans un cookie.

## 9. Conclusion

1. **Que feriez-vous différemment ?**
   Réponse personnelle. Piste : mettre en place la CI et les bases de test dès l'étape 1.
2. **Quelle est la prochaine étape du projet ?**
   Mise en ligne, puis SonarCloud et couverture, connexion Discord, version française (9.3).
3. **Qu'avez-vous appris de plus important ?**
   Réponse personnelle, à partir du bilan (9.1).
