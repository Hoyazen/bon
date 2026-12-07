-- Filtre Pandoc utilisé par generer-word.sh (dossier de projet, brouillon).
-- 1. Repères d'images : une ligne seule « [IMAGE : nom.png — ce qu'elle montre] ».
--    Si nom.png existe dans docs/dossier/images/ (ou images/jeu-essai/, ou docs/preuves/),
--    l'image est insérée à sa place. Sinon, un encadré rouge rappelle la capture à prendre.
-- 2. Images déjà présentes (![](chemin)) : un encadré rouge si le fichier n'existe pas.
-- 3. Bloc « ::: {.cote-a-cote} » : ses deux images sont mises côte à côte (si elles existent toutes).
-- 4. Un paragraphe entièrement en italique est une légende (style « Image Caption »).
-- 5. Un paragraphe entièrement en gras est un intertitre (style « Intertitre »).
-- 6. Saut de page avant les pages non numérotées, avant la partie 1 et avant les annexes.
-- Il écrit aussi, sur la sortie d'erreur, une ligne par image (INSEREE ou MANQUANTE),
-- que generer-word.sh relit pour afficher le bilan.
--
-- Variable d'environnement facultative GAMEBASE_FACTICES=<dossier> : les images manquantes sont
-- remplacées par des images grises de même taille (grande.png, code.png, mobile.png de ce dossier).
-- Elle sert seulement à estimer le nombre de pages final.

-- ---------- Outils ----------

local function existe(chemin)
  local f = io.open(chemin, 'rb')
  if f then f:close() return true end
  return false
end

local function echapper_xml(texte)
  return (texte:gsub('&', '&amp;'):gsub('<', '&lt;'):gsub('>', '&gt;'):gsub('"', '&quot;'))
end

-- Dossiers où chercher une image d'un repère (chemins vus depuis docs/dossier/brouillon)
local DOSSIERS = { '../images/', '../images/jeu-essai/', '../../preuves/' }

local function trouver(nom)
  for _, dossier in ipairs(DOSSIERS) do
    if existe(dossier .. nom) then return dossier .. nom end
  end
  return nil
end

local FACTICES = os.getenv('GAMEBASE_FACTICES')

-- Largeur d'une image : téléphone plus étroit, deux images côte à côte à demi-largeur
local function largeur(nom, cote_a_cote)
  if nom:match('mobile') then return '6cm' end
  if cote_a_cote then return '8cm' end
  return '15cm'
end

local function image(chemin, nom, cote_a_cote)
  return pandoc.Image({}, chemin, '', pandoc.Attr('', {}, { width = largeur(nom, cote_a_cote) }))
end

-- Repère : renvoie le nom du fichier et la description, ou nil
local function repere(bloc)
  if bloc.t ~= 'Para' then return nil end
  local texte = pandoc.utils.stringify(bloc)
  return texte:match('^%[IMAGE : (%S+%.png) — (.*)%]$')
end

local function encadre(nom, desc)
  local texte = '[IMAGE À CAPTURER : ' .. nom .. ' — ' .. desc .. ']'
  local bord = 'w:val="single" w:sz="18" w:space="6" w:color="C00000"'
  return pandoc.RawBlock('openxml',
    '<w:p><w:pPr><w:pBdr><w:top ' .. bord .. '/><w:left ' .. bord .. '/><w:bottom ' .. bord ..
    '/><w:right ' .. bord .. '/></w:pBdr><w:shd w:val="clear" w:color="auto" w:fill="FFF2CC"/>' ..
    '<w:spacing w:before="240" w:after="240"/><w:jc w:val="center"/></w:pPr>' ..
    '<w:r><w:rPr><w:b/><w:color w:val="C00000"/></w:rPr><w:t xml:space="preserve">' ..
    echapper_xml(texte) .. '</w:t></w:r></w:p>')
end

-- Image manquante : image grise de même taille (estimation des pages) ou encadré rouge
local function manquante(nom, desc)
  io.stderr:write('IMAGE MANQUANTE: ' .. nom .. '\n')
  if FACTICES then
    local modele = 'grande.png'
    if nom:match('^code%-') then modele = 'code.png' elseif nom:match('mobile') then modele = 'mobile.png' end
    return pandoc.Para({ image(FACTICES .. '/' .. modele, nom, false) })
  end
  return encadre(nom, desc)
end

local function nom_de(chemin)
  return chemin:match('([^/]+)$')
end

local saut_de_page = pandoc.RawBlock('openxml', '<w:p><w:r><w:br w:type="page"/></w:r></w:p>')

-- ---------- Passage 1 : images côte à côte ----------

-- Deux images d'un bloc .cote-a-cote, dans un seul paragraphe, si elles existent toutes.
-- Sinon le bloc est rendu tel quel : le passage 2 traite chaque image (ou encadré) à part.
local function cote_a_cote(div)
  if not div.classes:includes('cote-a-cote') then return nil end
  local images = pandoc.Inlines({})
  for _, bloc in ipairs(div.content) do
    local nom = repere(bloc)
    local chemin = nil
    if nom then
      chemin = trouver(nom)
    elseif bloc.t == 'Para' and #bloc.content == 1 and bloc.content[1].t == 'Image' then
      chemin = bloc.content[1].src
      if not existe(chemin) then chemin = nil end
      nom = nom_de(bloc.content[1].src)
    end
    if not chemin and FACTICES then
      chemin = FACTICES .. '/' .. (nom and nom:match('mobile') and 'mobile.png' or 'grande.png')
    end
    if not chemin then return div.content end
    if #images > 0 then images:insert(pandoc.Str('\u{2003}')) end
    images:insert(image(chemin, nom, true))
  end
  return pandoc.Para(images)
end

-- ---------- Passage 2 : paragraphes et titres ----------

local function paragraphe(p)
  -- Repère d'image
  local nom, desc = repere(p)
  if nom then
    local chemin = trouver(nom)
    if chemin then
      io.stderr:write('IMAGE INSEREE: ' .. nom .. '\n')
      return pandoc.Para({ image(chemin, nom, false) })
    end
    return manquante(nom, desc)
  end

  -- Paragraphe d'images (image déjà présente, ou deux images côte à côte)
  local seulement_images, vues = true, {}
  for _, el in ipairs(p.content) do
    if el.t == 'Image' then table.insert(vues, el)
    elseif el.t ~= 'Space' and el.t ~= 'Str' and el.t ~= 'SoftBreak' then seulement_images = false end
  end
  if #vues > 0 and seulement_images then
    for _, img in ipairs(vues) do
      if existe(img.src) then
        io.stderr:write('IMAGE INSEREE: ' .. nom_de(img.src) .. '\n')
      else
        return manquante(nom_de(img.src), 'fichier attendu : ' .. img.src)
      end
    end
    return nil
  end

  -- Légende et intertitre
  if #p.content == 1 and p.content[1].t == 'Emph' then
    return pandoc.Div({ pandoc.Para(p.content[1].content) },
      pandoc.Attr('', {}, { ['custom-style'] = 'Image Caption' }))
  end
  if #p.content == 1 and p.content[1].t == 'Strong' then
    return pandoc.Div({ pandoc.Para(p.content[1].content) },
      pandoc.Attr('', {}, { ['custom-style'] = 'Intertitre' }))
  end
  return nil
end

-- Une image seule avec un texte alternatif devient une « Figure » dans Pandoc
local function figure(f)
  local resultat = nil
  f:walk({ Image = function(img)
    if existe(img.src) then
      io.stderr:write('IMAGE INSEREE: ' .. nom_de(img.src) .. '\n')
    else
      resultat = manquante(nom_de(img.src), pandoc.utils.stringify(f.caption))
    end
  end })
  return resultat
end

local premiere_partie_vue = false
local function titre(h)
  if h.level ~= 1 then return nil end
  local saut = false
  if h.classes:includes('unnumbered') then
    saut = true
  elseif not premiere_partie_vue then
    premiere_partie_vue = true
    saut = true
  end
  if saut then return { saut_de_page, h } end
  return nil
end

return {
  { Div = cote_a_cote },
  { Para = paragraphe, Figure = figure, Header = titre },
}
