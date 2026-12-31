-- MHHunt — Titres.lua : charger EN DERNIER (après Alertes, Boss et Quete)
-- Grand titre posé sur le jeu, sans plaque : « Quête accomplie » pour une
-- chasse réussie, « Boss vaincu » pour un donjon ou un raid.
-- Test : /hunt test quete, /hunt test boss
local TEX = "Interface\\AddOns\\MHHunt\\Textures\\"
local L = MHH_L or function(s) return s end
if MH_TEXTES and MH_TEXTES.en then
    MH_TEXTES.en["Nouveau record !"] = MH_TEXTES.en["Nouveau record !"] or "New best time!"
end

local LARGE, HAUT = 720, 180 -- le titre à l'écran (image 1024 x 256)
local FILET = 560
local TRANCHES, PAS = 9, 14  -- l'éclat qui traverse les lettres
local MAXI = 4               -- lignes de récompense

local f = CreateFrame("Frame", "MHH_TitreFrame", UIParent)
f:SetSize(LARGE, 340)
f:SetPoint("TOP", UIParent, "TOP", 0, -90)
f:SetFrameStrata("HIGH")
f:EnableMouse(false)
f:Hide()

local voile = f:CreateTexture(nil, "BACKGROUND")
voile:SetTexture(TEX .. "Titres\\voile.tga")
voile:SetPoint("CENTER", f, "TOP", 0, -112)
voile:SetSize(980, 270)

local function Filet(y)
    local t = f:CreateTexture(nil, "BORDER")
    t:SetTexture(TEX .. "Titres\\filet.tga")
    t:SetPoint("CENTER", f, "TOP", 0, y)
    return t
end
local filets = { Filet(-42), Filet(-140) }

local titre = f:CreateTexture(nil, "ARTWORK")
titre:SetPoint("CENTER", f, "TOP", 0, -90)
-- la même image en lumière : l'éclair à l'impact
local eclair = f:CreateTexture(nil, "OVERLAY")
eclair:SetPoint("CENTER", titre, "CENTER")
eclair:SetBlendMode("ADD")
-- et en tranches fines : le reflet qui passe
local reflet = {}
for i = 1, TRANCHES do
    local t = f:CreateTexture(nil, "OVERLAY")
    t:SetBlendMode("ADD")
    t:SetSize(PAS, HAUT)
    reflet[i] = t
end

local function Texte(taille, r, v, b)
    local t = f:CreateFontString(nil, "OVERLAY", "MHHFontHighlight")
    pcall(function() MHH_Police(t, taille, "OUTLINE") end)
    t:SetTextColor(r, v, b)
    t:SetShadowColor(0, 0, 0, 1)
    t:SetShadowOffset(1, -1)
    return t
end
local nom = Texte(24, 0.98, 0.93, 0.83)
local detail = Texte(15, 0.86, 0.76, 0.58)
local record = Texte(17, 1.00, 0.81, 0.33)
local couronne = f:CreateTexture(nil, "OVERLAY")
couronne:SetTexture(TEX .. "Couronnes\\couronne.tga")
couronne:SetVertexColor(1, 0.80, 0.25)
couronne:SetSize(20, 20)
couronne:SetPoint("RIGHT", record, "LEFT", -3, 1)
local lignes = {}
for i = 1, MAXI do lignes[i] = Texte(15, 0.96, 0.82, 0.46) end

-- ================= CONTENU =================
local file, attente = {}, {}
local courant, age, duree = nil, 0, 4.5

local function Ecrire()
    local a = courant
    local y = -168
    local function Poser(t, texte, pas)
        if texte and texte ~= "" then
            t:SetText(texte)
            t:ClearAllPoints()
            t:SetPoint("CENTER", f, "TOP", 0, y)
            t:Show()
            y = y - pas
        else
            t:SetText("")
            t:Hide()
        end
    end
    Poser(nom, a.nom, 25)
    Poser(detail, a.detail, 24)
    Poser(record, a.record and L("Nouveau record !") or nil, 24)
    couronne:SetShown(a.record and true or false)
    if a.record then -- la couronne et le texte sont centrés ensemble
        local point, cadre, bord, _, yr = record:GetPoint()
        if point then record:SetPoint(point, cadre, bord, 11, yr) end
    end
    local n = #a.lignes
    for i = 1, MAXI do
        local texte = a.lignes[i]
        if i == MAXI and n > MAXI then texte = "+ " .. (n - MAXI + 1) .. L(" autres (voir le carnet)") end
        Poser(lignes[i], texte, 20)
    end
    duree = 4.5 + 0.5 * math.min(n, MAXI)
end

local function Part(debut, temps)
    local k = math.max(0, math.min(1, (age - debut) / temps))
    return 1 - (1 - k) * (1 - k) * (1 - k)
end

local function Animer()
    -- le titre arrive en grand et se pose d'un coup
    local p = math.max(0, math.min(1, age / 0.20))
    local e = 1 + 0.9 * (1 - p) * (1 - p)
    if age > 0.20 and age < 0.42 then e = 1 - 0.035 * math.sin((age - 0.20) / 0.22 * math.pi) end
    titre:SetSize(LARGE * e, HAUT * e)
    titre:SetAlpha(p)
    eclair:SetSize(LARGE * e, HAUT * e)
    eclair:SetAlpha(age < 0.20 and 0 or 0.85 * math.max(0, 1 - (age - 0.20) / 0.45))
    voile:SetAlpha(Part(0, 0.35))
    -- les filets s'étirent depuis le centre
    local w = Part(0.25, 0.55)
    for _, t in ipairs(filets) do
        t:SetSize(math.max(1, FILET * w), 17.5)
        t:SetTexCoord(0.5 - w / 2, 0.5 + w / 2, 0, 1)
        t:SetAlpha(w)
    end
    nom:SetAlpha(Part(0.55, 0.35))
    detail:SetAlpha(Part(0.75, 0.35))
    record:SetAlpha(Part(0.95, 0.30))
    couronne:SetAlpha(Part(0.95, 0.30))
    for i = 1, MAXI do lignes[i]:SetAlpha(Part(0.95 + 0.15 * i, 0.30)) end
    -- le reflet passe de gauche à droite
    local q = (age - 0.75) / 0.85
    for i, t in ipairs(reflet) do
        local x = -TRANCHES * PAS + q * (LARGE + TRANCHES * PAS) + (i - 1) * PAS
        if q > 0 and q < 1 and x >= 0 and x + PAS <= LARGE then
            t:ClearAllPoints()
            t:SetPoint("TOPLEFT", f, "TOP", x - LARGE / 2, -90 + HAUT / 2)
            t:SetTexCoord(x / LARGE, (x + PAS) / LARGE, 0, 1)
            t:SetAlpha(0.75 * math.sin((i - 0.5) / TRANCHES * math.pi))
            t:Show()
        else
            t:Hide()
        end
    end
    f:SetAlpha(age > duree - 0.6 and math.max(0, (duree - age) / 0.6) or 1)
end

local alerteOrigine = MHH_Alerte
local function Suivant()
    courant = table.remove(file, 1)
    if not courant then
        f:Hide()
        -- les annonces reçues pendant le titre passent maintenant
        local t = attente
        attente = {}
        for _, a in ipairs(t) do alerteOrigine(a[1], a[2], a[3]) end
        return
    end
    local anglais = MHH_DB and MHH_DB.config and MHH_DB.config.langue == "en"
    local image = TEX .. "Titres\\" .. courant.genre .. (anglais and "_en" or "_fr") .. ".tga"
    titre:SetTexture(image)
    eclair:SetTexture(image)
    for _, t in ipairs(reflet) do t:SetTexture(image) end
    age = 0
    Ecrire()
    Animer()
    f:Show()
end

f:SetScript("OnUpdate", function(_, dt)
    -- un à-coup (chargement) ne doit pas avaler l'animation
    age = age + math.min(dt or 0, 0.05)
    if age >= duree then Suivant() else Animer() end
end)

local function Afficher(a)
    a.lignes = a.lignes or {}
    file[#file + 1] = a
    if not courant then Suivant() end
end

-- la chasse affichée ou en attente, tant qu'on peut encore y ajouter
local function Quete()
    if courant and courant.genre == "quete" and age < duree - 0.6 then return courant end
    for _, a in ipairs(file) do
        if a.genre == "quete" then return a end
    end
end

local function Duree(s)
    if s < 60 then return s .. " s" end
    return ("%d min %02d s"):format(math.floor(s / 60), s % 60)
end

function MHH_TitreBoss(nomBoss, texte, estRecord)
    Afficher({ genre = "boss", nom = nomBoss, detail = texte, record = estRecord })
end

function MHH_TitreTest(genre)
    if genre == "boss" then
        MHH_TitreBoss("Edwin VanCleef", "2 min 14 s  ·  " .. L("aucune mort"), true)
    else
        Afficher({ genre = "quete", nom = "Humar le Fier", detail = Duree(92),
            lignes = { L("Couronne d'or") .. " — 309 cm" } })
    end
end

-- ================= BRANCHEMENTS =================
-- La victoire d'une chasse prend le grand titre ; les autres annonces
-- gardent leur plaque et attendent qu'il ait fini.
if alerteOrigine then
    local visible, cacher, ajouter = MHH_AlerteVisible, MHH_CacherAlertes, MHH_AlerteAjouter
    function MHH_Alerte(genre, titreTxt, nomBete)
        if genre == "victoire" then
            cacher()
            Afficher({ genre = "quete", nom = nomBete })
        elseif genre == "capture" and Quete() then
            return -- la capture fait partie de la prise
        elseif courant then
            attente[#attente + 1] = { genre, titreTxt, nomBete }
        else
            alerteOrigine(genre, titreTxt, nomBete)
        end
    end
    function MHH_AlerteVisible() return courant ~= nil or visible() end
    function MHH_CacherAlertes()
        file, attente, courant = {}, {}, nil
        f:Hide()
        cacher()
    end
    function MHH_AlerteAjouter(texte)
        local a = Quete()
        if not a or not texte then return ajouter(texte) end
        a.lignes[#a.lignes + 1] = texte
        if a == courant then Ecrire() end
        return true
    end
end

-- le temps de la chasse, connu un instant après la victoire
local prise = MHH_QuetePrise
if prise then
    function MHH_QuetePrise(info)
        local a = Quete()
        if a and type(info) == "table" and tonumber(info.duree) then
            a.detail = Duree(math.floor(info.duree))
            if a == courant then Ecrire() end
        end
        return prise(info)
    end
end
