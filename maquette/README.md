# Maquette Gamebase (export Claude Design)

Ces fichiers sont **la référence visuelle** du site. Ils viennent de Claude Design et ne s'exécutent pas tels quels : ce n'est **pas** du code React à copier.

## Comment les lire
- Chaque fichier `*.dc.html` correspond à une page. Le bloc `<style>` contient le CSS commun : hovers, responsive, menu burger. Le HTML donne la structure et les styles de chaque élément. Le `class Component` en bas du fichier contient les données d'exemple et les petites interactions (filtres, sliders, onglets, burger).
- Les `{{variable}}` sont des valeurs dynamiques, `<sc-for>` est une boucle (→ `.map()` en React) et `<sc-if>` est une condition (→ `&&` en React).
- Les images apparaissent sous la forme `/_blob/<id>`. Ce sont des liens internes à Claude Design : il faut les remplacer par le vrai fichier du dossier `frontend/public/images/...`. Le nom de l'élément (arme, personnage…) est écrit juste à côté dans le code, et le fichier image porte le même nom.

## Pages
| Fichier | Route |
|---|---|
| Main.dc.html | `/` |
| Auth.dc.html | `/login` (connexion / inscription) |
| SilverPalace.dc.html | `/silver-palace` |
| SilverPalaceCharacters.dc.html | `/silver-palace/characters` |
| SilverPalaceCinderella.dc.html | `/silver-palace/characters/:slug` (modèle de fiche personnage) |
| SilverPalaceTierList.dc.html | `/silver-palace/tier-list` |
| SilverPalaceWeapons.dc.html | `/silver-palace/weapons` |
| SilverPalaceBloodbath.dc.html | `/silver-palace/weapons/:slug` (modèle de fiche arme) |
| SilverPalaceArtefacts.dc.html | `/silver-palace/artefacts` |
| SilverPalaceCityGrime.dc.html | `/silver-palace/artefacts/:slug` (modèle de fiche set d'artefacts) |
| SilverPalaceEpiphanies.dc.html | `/silver-palace/epiphanies` |
| SilverPalaceBloodlineFeud.dc.html | `/silver-palace/epiphanies/:slug` (modèle de fiche epiphany) |
| SilverPalaceCatalysts.dc.html | `/silver-palace/catalysts` |

Les fiches détaillées (Cinderella, Bloodbath, City Grime, Bloodline Feud) sont des **modèles** : en React, chacune devient une page générique qui affiche n'importe quelle fiche à partir des données de l'API.
