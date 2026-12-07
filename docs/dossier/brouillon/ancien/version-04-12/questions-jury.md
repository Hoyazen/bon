# Questions probables du jury (préparation de l'oral)

Ce fichier ne fait pas partie du dossier et n'est pas inclus dans le fichier Word. Les éléments de réponse renvoient aux parties du dossier et aux fichiers du dépôt.

## 1. Compétences

1. **Quelle compétence est la moins couverte par votre projet ?**
   La mise en production (DevOps) : le site n'est pas encore en ligne. J'ai la CI, Dependabot, le script `deploy.sh`, la procédure complète, et la pile de production testée sur mon PC. Je peux la montrer en direct.
2. **Quelle compétence vous a demandé le plus d'efforts ?**
   [À COMPLÉTER : ma réponse personnelle. Piste : les composants métier de l'admin (deux bases sans transaction commune), ou la sécurité (CSRF + JWT en cookie).]
3. **Où voit-on l'accès aux données NoSQL ?**
   `EntryDetail` (document, index unique composé), `EntryDetailRepository` (méthodes dérivées, projection), `writeData` dans `AdminEntryService`.

## 2. Entreprise et contexte

1. **Quel était votre rôle exact dans l'entreprise ?** [À COMPLÉTER.]
2. **Qui validait votre travail, et comment ?** [À COMPLÉTER : tuteur, fréquence des points, validation des plans d'étape.]
3. **Pourquoi ce projet plutôt qu'un projet interne de l'entreprise ?** [À COMPLÉTER.]

## 3. Expression des besoins

1. **Qui sont les utilisateurs, et que peuvent-ils faire ?**
   Visiteur (consulter, s'inscrire), USER (favoris, mot de passe, suppression du compte), ADMIN (fiches, journal, contrôle de cohérence).
2. **Pourquoi le site est-il en anglais ?**
   Public visé international ; V1 en anglais, français prévu. Les textes du contenu sont déjà prévus pour plusieurs langues (`"name": { "en": "…" }`).
3. **Qu'avez-vous laissé hors du périmètre, et pourquoi ?**
   Connexion Discord, emails, français, guides, admin des jeux et catégories, SonarCloud. Priorité : un site complet et sécurisé dans le délai.
4. **Comment avez-vous pris en compte le RGPD ?**
   Minimisation, Privacy Policy, suppression réelle du compte, purge du journal après un an, logs 6 mois, deux cookies strictement nécessaires, police hébergée par le site.

## 4. Gestion de projet

1. **Votre historique Git couvre 6 jours : comment l'expliquez-vous ?**
   [À COMPLÉTER : la vraie raison (travail antérieur, dépôt recréé, conception et maquette avant le premier commit). Préparer une réponse claire et honnête.]
2. **Comment avez-vous découpé le travail ?**
   5 étapes, des sous-étapes, un plan écrit et validé avant chaque étape, un commit par petite étape, un bilan dans `journal.md`.
3. **Comment avez-vous suivi la qualité ?**
   Tests avec chaque fonctionnalité, test d'accès refusé, test qui doit pouvoir échouer, ESLint, CI, Dependabot, Lighthouse, WCAG/RGAA.
4. **Pourquoi ne pas avoir pris un autre hébergeur pour mettre en ligne quand même ?**
   Trois à quatre fois plus cher pour quelques jours avant l'examen ; tout est déjà prêt et testé en local ; plan B (Scaleway) documenté. Décision argumentée avec un comparatif et une preuve datée.
5. **Que mesure Lighthouse, et pourquoi vos scores varient-ils ?**
   Performance, accessibilité, bonnes pratiques, SEO ; simulation d'un téléphone lent, donc variation de quelques points. On compare des écarts nets (tier list 48 → 86).

## 5. Spécifications fonctionnelles

1. **Pourquoi deux bases de données ?**
   PostgreSQL pour les données liées et contraintes (comptes, favoris, fiches) ; MongoDB pour le détail des fiches, dont la forme change d'une catégorie à l'autre.
2. **Expliquez une cardinalité de votre MCD.**
   RANGER : CATÉGORIE (0,n) – FICHE (1,1). Une catégorie peut être vide ; une fiche est toujours dans une seule catégorie → clé étrangère `entries.category_id NOT NULL`.
3. **Comment passe-t-on d'une association (n,n) au modèle physique ?**
   Elle devient une table : `favorites (#user_id, #entry_id, created_at)`, clé primaire composée des deux clés étrangères (`pk_favorites`).
4. **Pourquoi le journal n'a-t-il pas de clé étrangère vers la fiche ?**
   L'événement DELETE doit survivre à la fiche. Les slugs et le pseudo sont recopiés : historisation volontaire. Vers `users` : `ON DELETE SET NULL`.
5. **Différence entre `include` et `extend` dans votre diagramme de cas d'utilisation ?**
   `include` : toujours exécuté (confirmer avec son mot de passe, enregistrer dans le journal). `extend` : facultatif (filtrer une liste).

## 6. Spécifications techniques

1. **Pourquoi un JWT en cookie plutôt que dans le `localStorage` ?**
   `HttpOnly` : illisible en JavaScript, donc une faille XSS ne peut pas voler le token. Contrepartie : le cookie part tout seul, d'où la protection CSRF.
2. **Pourquoi Flyway plutôt que laisser Hibernate créer les tables ?**
   Scripts versionnés, historique clair, même base partout ; `ddl-auto=validate`. Une migration commitée ne se modifie jamais (somme de contrôle).
3. **Que signifie « des données, pas du code » ?**
   Les réglages par catégorie sont en base (filtres, forme des cartes, textes) ; aucun nom de catégorie dans le front. Genshin Impact ajouté sans code.
4. **Pourquoi Spring Boot 4.2 et pas 3.5 ?**
   Fin des correctifs gratuits de la 3.5 ; migration presque gratuite au moment du squelette.
5. **Qu'est-ce qu'un DTO, et pourquoi ne jamais renvoyer les entités ?**
   Objet de transfert ; on choisit les champs qui sortent (jamais `password_hash`), et l'API ne dépend pas de la structure de la base.

## 7. Réalisations

1. **Que se passe-t-il si MongoDB tombe pendant la création d'une fiche ?**
   L'exception sort de la méthode `@Transactional`, Spring annule PostgreSQL : ni fiche ni événement d'audit. Réponse 500 avec un message général. Test `mongoEnPanneRienNEstCreeDansPostgres`.
2. **Pourquoi `saveAndFlush` et pas `save` ?**
   L'`INSERT` part tout de suite : une violation de `uq_entries_category_slug` est détectée avant d'écrire dans MongoDB.
3. **Qu'est-ce que le verrou optimiste ?**
   Colonne `version` (`@Version`). Le formulaire envoie la version lue ; si elle a changé, 409. Hibernate ajoute `WHERE version = ?` à l'`UPDATE`.
4. **Pourquoi filtrer les listes dans le navigateur ?**
   Quelques dizaines de fiches par catégorie : instantané, sans appel à l'API à chaque lettre.
5. **Qu'est-ce que le problème N+1, et comment l'avez-vous évité ?**
   Une requête par élément d'une liste. Évité par `findByGameAndCategory` (une requête MongoDB par liste), `JOIN FETCH` pour les favoris, `@EntityGraph` pour la tier list.

## 8. Sécurité

1. **Expliquez une attaque CSRF et votre protection.**
   Un autre site fait envoyer une requête par le navigateur de la victime, avec ses cookies. Protection : cookie `XSRF-TOKEN` recopié dans l'en-tête `X-XSRF-TOKEN` ; un autre site ne peut ni lire le cookie ni écrire l'en-tête.
2. **Comment révoquez-vous un JWT ?**
   `token_version` en base, comparée à chaque requête par `TokenVersionConverter`. Changer de mot de passe l'augmente : tous les anciens tokens sont refusés.
3. **Comment empêchez-vous l'injection NoSQL ?**
   `EntryDataValidator` refuse les clés commençant par `$` ou contenant `.`, limite la profondeur et la taille ; requêtes Spring Data à paramètres.
4. **Pourquoi BCrypt et pas SHA-256 ?**
   BCrypt est lent exprès et salé : il ralentit la force brute ; SHA-256 est très rapide, donc mauvais pour des mots de passe.
5. **Pourquoi une page 404 plutôt qu'un 403 sur `/admin` côté front ?**
   Ne pas révéler l'existence de l'espace admin. La vraie protection est le 401/403 du back.

## 9. Plan de tests

1. **Différence entre test unitaire et test d'intégration dans votre projet ?**
   Unitaire : une classe seule, dépendances simulées avec Mockito, sans base. Intégration : vraies bases de test, vrais filtres de sécurité.
2. **Comment êtes-vous sûr qu'un test de sécurité sert à quelque chose ?**
   J'ai retiré la protection une fois et vu le test échouer (correctif CSRF : 405 au lieu de 403).
3. **Pourquoi des bases de test séparées ?**
   Ne jamais toucher la base de développement ; données en mémoire, vides à chaque démarrage ; profil `test` imposé par Maven.
4. **Quelles sont les limites de vos tests ?**
   Pas de mesure de couverture, pas de tests dans un vrai navigateur (Playwright), procédure serveur non exécutée.

## 10. Jeu d'essai

1. **Pourquoi cette fonctionnalité ?**
   Elle traverse toutes les couches et les deux bases, avec la sécurité et la traçabilité.
2. **Quel écart avez-vous rencontré, et comment l'avez-vous corrigé ?**
   Erreurs 400 sans leur champ (`HandlerMethodValidationException`) ; faux 409 au deuxième enregistrement (version non reprise) ; erreur imprévue sans 500.
3. **Pourquoi la base refuse-t-elle seule une rareté à 0 ?**
   `chk_entries_rarity CHECK (rarity > 0)` : même un bug du back ne peut pas enregistrer une donnée incohérente.
4. **Pourquoi « 89 entries without a MongoDB document » n'est-il pas une erreur ?**
   Une fiche sans détail est valide (catalysts, fiches non détaillées). Seul un document sans fiche est une vraie incohérence.

## 11. Déploiement et DevOps

1. **Pourquoi un `Dockerfile` en deux étapes ?**
   L'image livrée n'a que le JRE et le `.jar` : plus petite, moins de failles ; le JDK et Maven restent dans l'étape de build.
2. **Pourquoi seul Caddy publie-t-il des ports ?**
   Docker ouvre un port publié avant le pare-feu `ufw` : un port sur une base l'ouvrirait sur Internet.
3. **Pourquoi déployer un tag et pas la branche `main` ?**
   On sait exactement quelle version tourne, et on peut revenir à la précédente (`./deploy/deploy.sh <tag précédent>`).
4. **Comment avez-vous testé la restauration ?**
   Sauvegarde, suppression des volumes, restauration ; mêmes nombres avant et après (1 compte, 110 fiches, 1 favori, 21 documents).
5. **Que fait Dependabot ?**
   Propose les mises à jour des dépendances (sécurité immédiatement, le reste chaque mois), chacune vérifiée par la CI.

## 12. Veille et recherche en anglais

1. **Quelles sont vos sources de veille ?** [À COMPLÉTER : mes vraies sources et ma fréquence.]
2. **Donnez un exemple où la veille a changé votre code.**
   Fin du support de Spring Boot 3.5 → passage à 4.2 ; Google Fonts et RGPD → police hébergée par le site.
3. **Qu'est-ce que la CWE-917, et pourquoi vous concerne-t-elle ?**
   Injection dans un langage d'expression : Bean Validation interprète `{…}` et `${…}` dans les messages ; une clé envoyée ne doit jamais y être recopiée.
4. **Lisez et traduisez l'extrait anglais de votre dossier.** [À préparer : relire l'extrait et ma traduction à voix haute.]

## 13. Bilan

1. **Que feriez-vous différemment ?** [À COMPLÉTER. Piste : mettre en place la CI et les bases de test dès l'étape 1.]
2. **Quelle est la prochaine étape du projet ?**
   Mise en ligne, puis SonarCloud et couverture, connexion Discord, version française.
3. **Qu'avez-vous appris de plus important ?** [À COMPLÉTER : réponse personnelle.]
