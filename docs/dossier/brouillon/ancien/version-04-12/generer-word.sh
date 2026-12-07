#!/usr/bin/env bash
# Assemble le brouillon du dossier de projet en un seul fichier Word : dossier-brouillon.docx
#
# Lancement, dans Git Bash, depuis la racine du projet :
#   bash docs/dossier/brouillon/generer-word.sh
#
# À relancer après chaque ajout d'image dans docs/dossier/images/ ou chaque correction d'une partie.
# Fichiers utilisés (tous dans ce dossier) :
#   garde.yaml        page de garde et réglages (titre, sommaire en français)
#   filtre.lua        surbrillance des [À COMPLÉTER] / [À VÉRIFIER], encadrés des images manquantes,
#                     une partie par page
#   reference-a4.docx modèle Word : A4, marges 2 cm, police 11, tableaux bordés, numéros de page
# Ne sont pas inclus : 00-plan.md, questions-jury.md et le dossier ancien/.

# -e : arrêt à la première erreur ; -u : variable inconnue = erreur ; pipefail : erreur dans un pipe
set -euo pipefail

# On travaille dans le dossier du script : les chemins des images (../images/…) partent de là
cd "$(dirname "$0")"

SORTIE="dossier-brouillon.docx"
PARTIES=(
  00-competences.md
  01-presentation.md
  02-analyse-besoins.md
  03-gestion-projet.md
  04-conception-fonctionnelle.md
  05-conception-graphique.md
  06-conception-technique.md
  07-developpement.md
  08-securite.md
  09-tests.md
  10-deploiement.md
  11-veille.md
  12-bilan.md
  13-annexes.md
)

if ! command -v pandoc > /dev/null; then
  echo "ERREUR : Pandoc n'est pas installé (https://pandoc.org/installing.html)." >&2
  exit 1
fi
for f in "${PARTIES[@]}" garde.yaml filtre.lua reference-a4.docx; do
  if [ ! -f "$f" ]; then
    echo "ERREUR : fichier introuvable : docs/dossier/brouillon/$f" >&2
    exit 1
  fi
done

# Les messages de Pandoc et du filtre sont gardés dans un fichier temporaire, supprimé à la fin
JOURNAL="$(mktemp)"
trap 'rm -f "$JOURNAL"' EXIT

echo "Assemblage de $SORTIE avec $(pandoc --version | head -n 1)…"
#   --toc              sommaire automatique jusqu'au niveau 3 : les seuls titres de niveau 3
#                      sont 13.4.1 à 13.4.4 ; les autres intertitres sont des lignes en gras
#   --number-sections  titres numérotés (la page des compétences, marquée {-}, ne l'est pas)
if ! pandoc "${PARTIES[@]}" \
    --from markdown \
    --to docx \
    --metadata-file=garde.yaml \
    --toc --toc-depth=3 \
    --number-sections \
    --reference-doc=reference-a4.docx \
    --lua-filter=filtre.lua \
    --output "$SORTIE" 2> "$JOURNAL"; then
  grep -v '^IMAGE ' "$JOURNAL" >&2 || true
  echo "ERREUR : Pandoc a échoué. Si le fichier Word est ouvert, ferme-le puis relance." >&2
  exit 1
fi

# Avertissements de Pandoc (tout ce qui n'est pas une ligne IMAGE du filtre)
AVERTISSEMENTS="$(grep -v '^IMAGE ' "$JOURNAL" || true)"
INSEREES="$(grep '^IMAGE INSEREE: ' "$JOURNAL" | sed 's/^IMAGE INSEREE: //' || true)"
MANQUANTES="$(grep '^IMAGE MANQUANTE: ' "$JOURNAL" | sed 's/^IMAGE MANQUANTE: //' || true)"

compter() { if [ -z "$1" ]; then echo 0; else printf '%s\n' "$1" | wc -l | tr -d ' '; fi; }

echo
echo "Fichier créé : docs/dossier/brouillon/$SORTIE"
echo "Images insérées : $(compter "$INSEREES")"
echo "Images manquantes (encadré rouge dans le Word) : $(compter "$MANQUANTES")"
if [ -n "$MANQUANTES" ]; then printf '  - %s\n' $MANQUANTES; fi
if [ -n "$AVERTISSEMENTS" ]; then
  echo
  echo "Avertissements de Pandoc :"
  printf '%s\n' "$AVERTISSEMENTS"
else
  echo "Aucun avertissement de Pandoc."
fi
echo
echo "À l'ouverture, Word propose de mettre à jour les champs : réponds Oui pour remplir le sommaire."
