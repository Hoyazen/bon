# Annexes {-}

## Annexe 1 : modèle logique de données {-}

![](../images/MLD.png){width=17cm}

*Modèle logique de données – Looping*

## Annexe 2 : modèle physique de données {-}

![](../images/MPD.png){width=17cm}

*Modèle physique de données, base créée par les migrations Flyway – DBeaver*

## Annexe 3 : diagramme de classes des entités {-}

![](../images/UML.png){width=17cm}

*Diagramme de classes des entités et lien avec le document entry_details – Looping*

## Annexe 4 : captures complémentaires du jeu d'essai {-}

::: {.cote-a-cote}
![](../images/jeu-essai/myaccount-admin.png)

![](../images/jeu-essai/view-entry-weapon.png)
:::

*Préparation : page « My account » d'un compte ADMIN ; cas 1 : la fiche publique créée – Chrome*

::: {.cote-a-cote}
![](../images/jeu-essai/new-entry-slug-error-maj-space.png)

![](../images/jeu-essai/new-entry-error-rarity.png)
:::

*Cas 3 : slug invalide ; cas 4 : rareté invalide, bloqués avant l'envoi – Chrome*

::: {.cote-a-cote}
![](../images/jeu-essai/404-admin-user.png)

![](../images/jeu-essai/new-user-dbeaver.png)
:::

*Cas 6 : page 404 pour un compte USER (Chrome) et ce compte en base, avec son hash BCrypt (DBeaver)*

::: {.cote-a-cote}
![](../images/jeu-essai/delete-entry.png)

![](../images/jeu-essai/deleted-weapon-dbeaver.png)
:::

*Cas 7 : confirmation de la suppression (Chrome) et événement DELETE au journal (DBeaver)*

::: {.cote-a-cote}
![](../images/jeu-essai/sql-creation-entries-resultat.png)

![](../images/jeu-essai/sql-creation-user-error.png)
:::

*Jeu d'essai 2 : même slug accepté dans deux catégories ; compte sans moyen de connexion refusé – DBeaver*

::: {.cote-a-cote}
![](../images/jeu-essai/sql-creation-entries-rarity-error.png)

![](../images/jeu-essai/mongodb-insert-weapon.png)
:::

*Jeu d'essai 2 : rareté à 0 refusée (DBeaver) ; jeu d'essai 3 : insertion du document orphelin (MongoDB Compass)*

## Annexe 5 : glossaire {-}

| Terme | Définition |
|---|---|
| API REST | interface qui permet au front de lire et d'écrire des données par des requêtes HTTP |
| BCrypt | algorithme de hash lent exprès, avec un sel aléatoire, pour stocker les mots de passe |
| CI | intégration continue : les tests sont relancés automatiquement à chaque envoi de code |
| Compensation | action qui défait une écriture déjà faite, quand la suite de l'opération échoue |
| CSP | en-tête qui indique au navigateur d'où peuvent venir les scripts, styles et images |
| CSRF | attaque où un autre site fait envoyer une requête par le navigateur de la victime, avec ses cookies |
| DTO | objet envoyé ou reçu par l'API, distinct des entités de la base |
| Flyway | outil qui crée et modifie la base avec des scripts SQL numérotés |
| IDOR | accès aux données d'un autre en changeant un identifiant dans l'adresse |
| JWT | jeton signé qui contient l'identité de l'utilisateur connecté |
| Orphelin | document MongoDB qui ne correspond à aucune fiche PostgreSQL |
| Slug | identifiant lisible utilisé dans les adresses (`bloodbath`, `silver-palace`) |
| Upsert | création ou mise à jour, selon que l'élément existe déjà |
| Verrou optimiste | numéro de version qui empêche d'écraser sans le savoir une modification faite entre-temps |
