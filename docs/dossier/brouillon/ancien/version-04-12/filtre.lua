-- Filtre Pandoc utilisé par generer-word.sh (dossier de projet, brouillon).
-- 1. Met en surbrillance jaune et en gras les marqueurs [À COMPLÉTER …] et [À VÉRIFIER …].
-- 2. Remplace chaque image absente par un encadré « [IMAGE MANQUANTE : … — …] ».
--    Dès que l'image existe au bon chemin, une nouvelle génération l'insère.
-- 3. Commence sur une nouvelle page la page des compétences, la partie 1 et les annexes.
-- Il écrit aussi, sur la sortie d'erreur, une ligne par image (INSEREE ou MANQUANTE),
-- que generer-word.sh relit pour afficher le bilan.

-- ---------- Outils ----------

local function existe(chemin)
  local f = io.open(chemin, 'rb')
  if f then f:close() return true end
  return false
end

local function echapper_xml(texte)
  return (texte:gsub('&', '&amp;'):gsub('<', '&lt;'):gsub('>', '&gt;'):gsub('"', '&quot;'))
end

-- Chemin de l'image vu depuis la racine du dépôt (le brouillon est dans docs/dossier/brouillon)
local function chemin_depot(src)
  if src:match('^%.%./%.%./') then return 'docs/' .. src:gsub('^%.%./%.%./', '') end
  if src:match('^%.%./') then return 'docs/dossier/' .. src:gsub('^%.%./', '') end
  return 'docs/dossier/brouillon/' .. src
end

-- Ce que chaque image doit montrer : relu dans le tableau « Images manquantes » de 00-plan.md
-- (ligne du type : | 2 | `docs/dossier/images/x.png` | partie 5 | ce qu'elle doit montrer |)
local descriptions = {}
do
  local f = io.open('00-plan.md', 'r')
  if f then
    for ligne in f:lines() do
      local chemin, desc = ligne:match('^|%s*%d+%s*|%s*`([^`]+)`%s*|[^|]*|%s*(.-)%s*|%s*$')
      if chemin then descriptions[chemin] = desc end
    end
    f:close()
  end
end

local saut_de_page = pandoc.RawBlock('openxml', '<w:p><w:r><w:br w:type="page"/></w:r></w:p>')

-- ---------- 1. Marqueurs en surbrillance ----------

-- Compte les crochets ; renvoie la nouvelle profondeur et, si elle retombe à 0, la position du « ] »
local function crochets(texte, profondeur)
  for k = 1, #texte do
    local c = texte:sub(k, k)
    if c == '[' then
      profondeur = profondeur + 1
    elseif c == ']' then
      profondeur = profondeur - 1
      if profondeur == 0 then return profondeur, k end
    end
  end
  return profondeur, nil
end

local function debut_de_marqueur(inlines, i)
  local el, suivant = inlines[i], inlines[i + 2]
  if el.t ~= 'Str' or not el.text:find('%[À$') then return nil end
  if not (inlines[i + 1] and inlines[i + 1].t == 'Space') then return nil end
  if not (suivant and suivant.t == 'Str') then return nil end
  if suivant.text:find('^COMPLÉTER') or suivant.text:find('^VÉRIFIER') then
    return el.text:find('%[À$')
  end
  return nil
end

function Inlines(inlines)
  local resultat = pandoc.Inlines({})
  local i = 1
  while i <= #inlines do
    local pos = debut_de_marqueur(inlines, i)
    if not pos then
      resultat:insert(inlines[i])
      i = i + 1
    else
      -- Texte éventuel avant le « [À » dans le même mot
      local avant = inlines[i].text:sub(1, pos - 1)
      if avant ~= '' then resultat:insert(pandoc.Str(avant)) end
      local marqueur = pandoc.Inlines({ pandoc.Str('[À') })
      local profondeur = 1
      local reste = nil
      local j = i + 1
      while j <= #inlines do
        local el = inlines[j]
        local texte = el.t == 'Str' and el.text or pandoc.utils.stringify(el)
        local fin
        profondeur, fin = crochets(texte, profondeur)
        if fin and el.t == 'Str' then
          marqueur:insert(pandoc.Str(texte:sub(1, fin)))
          if fin < #texte then reste = pandoc.Str(texte:sub(fin + 1)) end
          break
        end
        marqueur:insert(el)
        if fin then break end
        j = j + 1
      end
      resultat:insert(pandoc.Span({ pandoc.Strong(marqueur) }, pandoc.Attr('', { 'mark' })))
      if reste then resultat:insert(reste) end
      i = j + 1
    end
  end
  return resultat
end

-- ---------- 2. Images manquantes ----------

local function encadre(src, legende)
  local chemin = chemin_depot(src)
  local desc = descriptions[chemin] or legende
  local texte = '[IMAGE MANQUANTE : ' .. chemin .. ' — ' .. desc .. ']'
  local bord = 'w:val="single" w:sz="18" w:space="6" w:color="C00000"'
  return pandoc.RawBlock('openxml',
    '<w:p><w:pPr><w:pBdr><w:top ' .. bord .. '/><w:left ' .. bord .. '/><w:bottom ' .. bord ..
    '/><w:right ' .. bord .. '/></w:pBdr><w:shd w:val="clear" w:color="auto" w:fill="FFF2CC"/>' ..
    '<w:spacing w:before="240" w:after="240"/><w:jc w:val="center"/></w:pPr>' ..
    '<w:r><w:rPr><w:b/><w:color w:val="C00000"/></w:rPr><w:t xml:space="preserve">' ..
    echapper_xml(texte) .. '</w:t></w:r></w:p>')
end

-- Une image seule avec sa légende devient une « Figure » dans Pandoc
local function traiter_bloc(bloc)
  local images = {}
  bloc:walk({ Image = function(img) table.insert(images, img) end })
  if #images == 0 then return nil end
  local manquante = nil
  for _, img in ipairs(images) do
    if existe(img.src) then
      io.stderr:write('IMAGE INSEREE: ' .. chemin_depot(img.src) .. '\n')
    else
      io.stderr:write('IMAGE MANQUANTE: ' .. chemin_depot(img.src) .. '\n')
      manquante = manquante or img
    end
  end
  if manquante then
    return encadre(manquante.src, pandoc.utils.stringify(manquante.caption))
  end
  return nil
end

-- ---------- 3. Sauts de page ----------

-- Saut de page seulement avant la page des compétences (non numérotée), avant la partie 1
-- et avant les annexes : les autres parties s'enchaînent, pour tenir le nombre de pages.
local premiere_partie_vue = false
local function titre(h)
  if h.level ~= 1 then return nil end
  local saut = false
  if h.classes:includes('unnumbered') or h.identifier == 'annexes' then
    saut = true
  elseif not premiere_partie_vue then
    premiere_partie_vue = true
    saut = true
  end
  if saut then return { saut_de_page, h } end
  return nil
end

-- ---------- 4. Intertitres ----------

-- Un paragraphe fait d'une seule ligne en gras (**Titre**) est un intertitre :
-- style « Intertitre » du modèle, gras et toujours sur la même page que le paragraphe suivant.
-- Il n'est ni numéroté ni repris dans le sommaire (seuls les niveaux 1 et 2, et 13.4.1 à 13.4.4, le sont).
local function paragraphe(p)
  local r = traiter_bloc(p)
  if r then return r end
  if #p.content == 1 and p.content[1].t == 'Strong' then
    return pandoc.Div({ pandoc.Para(p.content[1].content) }, pandoc.Attr('', {}, { ['custom-style'] = 'Intertitre' }))
  end
  return nil
end

-- Les blocs sont traités dans un second passage, après les marqueurs
return {
  { Inlines = Inlines },
  { Figure = traiter_bloc, Para = paragraphe, Header = titre },
}
