#!/usr/bin/env bash
# Assemble le brouillon du dossier de projet en un seul fichier Word : dossier-brouillon.docx
#
# Lancement, dans Git Bash, depuis la racine du projet :
#   bash docs/dossier/brouillon/generer-word.sh
#
# À relancer après chaque capture déposée dans docs/dossier/images/ ou chaque correction d'une partie.
# Une capture se dépose sous le nom indiqué dans son repère [IMAGE : nom.png — …] :
# elle remplace alors l'encadré rouge à la génération suivante.
#
# Fichiers utilisés (tous dans ce dossier) :
#   garde.yaml        réglages (langue, titre du sommaire) ; pas de page de garde, faite dans Word
#   filtre.lua        repères d'images, images côte à côte, légendes, intertitres, sauts de page
#   reference-a4.docx modèle Word : A4, marges 2 cm, police 11, tableaux bordés, numéros de page
# Ne sont pas inclus : textes-valides.md, questions-jury.md et le dossier ancien/.

# -e : arrêt à la première erreur ; -u : variable inconnue = erreur ; pipefail : erreur dans un pipe
set -euo pipefail

# On travaille dans le dossier du script : les chemins des images (../images/…) partent de là
cd "$(dirname "$0")"

SORTIE="dossier-brouillon.docx"
PARTIES=(
  00-competences.md
  00-resume.md
  01-presentation.md
  02-organisation.md
  03-conception.md
  04-realisations.md
  05-securite.md
  06-tests.md
  07-deploiement.md
  08-veille.md
  09-conclusion.md
  10-sources.md
  11-annexes.md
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
#   --toc              sommaire automatique, titres de niveau 1 et 2
#   --number-sections  titres numérotés (les pages marquées {-} ne le sont pas)
if ! pandoc "${PARTIES[@]}" \
    --from markdown \
    --to docx \
    --metadata-file=garde.yaml \
    --toc --toc-depth=2 \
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
echo "Captures à prendre (encadré rouge dans le Word) : $(compter "$MANQUANTES")"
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
