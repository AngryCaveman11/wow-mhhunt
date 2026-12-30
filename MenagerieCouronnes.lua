-- MHHunt — MenagerieCouronnes.lua : charger APRÈS MenageriePlus.lua
-- Tableau des couronnes : collection des spécimens capturés, couronnes
-- de taille (miniature / argent / or), variantes (albinos / doré) et
-- un titre par planche complétée.
if not MHH_pageMenagerie or not MHH_menagerieFond or not MHH_ENCLOS then return end

local L = MHH_L or function(s) return s end
local T = "Interface\\AddOns\\MHHunt\\Textures\\"
local TC = T .. "Couronnes\\"
local CHANCE_DORE, CHANCE_ALBINOS = 0.02, 0.05
local SEUIL_MINI = 0.88 -- ~7 %, aussi rare que la couronne d'or
local PAR_PAGE = 6

local TEINTE = {
    mini = { 0.82, 0.48, 0.26 }, argent = { 0.86, 0.89, 0.94 },
    dor = { 1.0, 0.79, 0.20 }, vide = { 0.36, 0.26, 0.17 },
}
local ANNEAU = { normal = { 0.70, 0.50, 0.30 }, albinos = { 0.96, 0.96, 1.0 }, dore = { 1.0, 0.78, 0.24 } }
local NOM_VARIANTE = { normal = "normal", albinos = "albinos", dore = "doré" }
local TITRE_PLANCHE = {
    savane = "Seigneur de la savane", marais = "Maître des marais",
    montagne = "Conquérant des cimes", volcan = "Dompteur du volcan",
}
local NOM_PLANCHE = { savane = "Savane", marais = "Marais", montagne = "Montagne", volcan = "Volcan" }

-- ================= DONNÉES =================
local function Tables()
    local db = MHH_DB
    if not db then return nil end
    db.couronnes = db.couronnes or {}
    db.variantes = db.variantes or {}
    db.planches = db.planches or {}
    return db
end

local function Fiche(db, cle)
    db.couronnes[cle] = db.couronnes[cle] or {}
    return db.couronnes[cle]
end

local function CleDe(nom)
    return MHH_SpecimenDe and MHH_SpecimenDe(nom) or nil
end

-- Prises et tailles extrêmes, toutes graphies du monstre confondues
local function Mesures(db, cle)
    local prises, petit, grand = 0, nil, nil
    for nom, info in pairs(db.chasses or {}) do
        if type(info) == "table" and CleDe(nom) == cle then
            prises = prises + (info.kills or 0)
            if info.tailleMin and (not petit or info.tailleMin < petit) then petit = info.tailleMin end
            if info.tailleRecord and (not grand or info.tailleRecord > grand) then grand = info.tailleRecord end
        end
    end
    return prises, petit, grand
end

-- Reprise de la sauvegarde existante (une seule fois)
local function Reprise()
    local db = Tables()
    if not db or db.couronnesReprises then return end
    for nom, info in pairs(db.chasses or {}) do
        local cle = type(info) == "table" and CleDe(nom)
        if cle then
            local f = Fiche(db, cle)
            if (info.kills or 0) > 0 then f.capture = true end
            if info.couronne == "or" then f.dor, f.argent = true, true end
            if info.couronne == "argent" then f.argent = true end
            if info.tailleMin and info.rayonBase and info.rayonBase > 0
                and info.tailleMin / info.rayonBase <= SEUIL_MINI then
                f.mini = true
            end
        end
    end
    for cle in pairs(db.menagerie or {}) do Fiche(db, cle).capture = true end
    db.couronnesReprises = true
end

-- Appelé par mhhunt.lua après chaque mesure de gabarit
function MHH_SuiviCouronnes(nom, facteur)
    Reprise()
    local db, cle = Tables(), CleDe(nom)
    if not db or not cle or not facteur then return end
    local f = Fiche(db, cle)
    local nouvelle
    if facteur >= 1.27 then
        if not f.dor then nouvelle = "d'or" end
        f.dor, f.argent = true, true
    elseif facteur >= 1.20 then
        if not f.argent then nouvelle = "d'argent" end
        f.argent = true
    elseif facteur <= SEUIL_MINI then
        if not f.mini then nouvelle = "miniature" end
        f.mini = true
    end
    if nouvelle then
        DEFAULT_CHAT_FRAME:AddMessage("|cffffd100[MH Hunt]|r Nouvelle couronne " .. nouvelle
            .. " au tableau : " .. MHH_NomAffiche(cle))
    end
end

local function Complete(db, enc)
    for _, cle in ipairs(enc.specimens) do
        if not (db.couronnes[cle] and db.couronnes[cle].capture) then return false end
    end
    return true
end

-- Appelé par mhhunt.lua quand un spécimen est capturé
function MHH_CaptureCouronnes(cle)
    Reprise()
    local db = Tables()
    if not db or not cle then return end
    Fiche(db, cle).capture = true
    local tirage, variante = math.random(), nil
    if tirage < CHANCE_DORE then variante = "dore"
    elseif tirage < CHANCE_DORE + CHANCE_ALBINOS then variante = "albinos" end
    if variante then
        db.variantes[cle] = db.variantes[cle] or {}
        if not db.variantes[cle][variante] then
            db.variantes[cle][variante] = true
            if MHH_Alerte then
                MHH_Alerte("capture", variante == "dore" and "VARIANTE DORÉE !" or "VARIANTE ALBINOS !", MHH_NomAffiche(cle))
            end
            DEFAULT_CHAT_FRAME:AddMessage("|cffffd100[MH Hunt]|r Variante " .. NOM_VARIANTE[variante]
                .. " capturée : " .. MHH_NomAffiche(cle) .. " !")
        end
    end
    for _, enc in ipairs(MHH_ENCLOS) do
        if not db.planches[enc.cle] and Complete(db, enc) then
            db.planches[enc.cle] = time()
            db.dernierePlanche = enc.cle
            DEFAULT_CHAT_FRAME:AddMessage("|cffffd100[MH Hunt]|r Planche complète ! Titre obtenu : « "
                .. (TITRE_PLANCHE[enc.cle] or enc.cle) .. " »")
        end
    end
end

-- Titre affiché par la famille « planches » du profil
function MHH_TitrePlanche()
    local db = Tables()
    return db and db.dernierePlanche and TITRE_PLANCHE[db.dernierePlanche] or nil
end

local function Vignette(cle)
    local v = MHH_VIGNETTES_CUSTOM and MHH_VIGNETTES_CUSTOM[cle]
    if not v and MHH_VIGNETTES_CUSTOM and MHH_SPECIMEN_CLE then
        for graphie, k in pairs(MHH_SPECIMEN_CLE) do
            if k == cle and MHH_VIGNETTES_CUSTOM[graphie] then v = MHH_VIGNETTES_CUSTOM[graphie] break end
        end
    end
    if v then return T .. "Vignettes\\" .. v .. ".tga" end
    return T .. "Specimens\\inconnu.tga"
end

-- ================= INTERFACE =================
local page = MHH_pageMenagerie
local P = CreateFrame("Frame", nil, page)
P:SetAllPoints(page)
P:Hide()

local enclosChoisi, pageNum, selection, vue = 1, 1, nil, nil
local Rafraichir

local function Image(parent, couche, fichier, w, h)
    local t = parent:CreateTexture(nil, couche)
    if fichier then t:SetTexture(fichier) end
    if w then t:SetSize(w, h or w) end
    return t
end

local function Texte(parent, taille, r, g, b)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    MHH_Police(fs, taille)
    fs:SetTextColor(r or 0.24, g or 0.14, b or 0.07, 1)
    return fs
end

local function Bouton(parent, w, h, libelle, taille)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(w, h)
    b.fond = Image(b, "BACKGROUND", T .. "UI\\cartouche.tga")
    b.fond:SetAllPoints()
    b.texte = Texte(b, taille or 11, 1, 0.91, 0.70)
    b.texte:SetPoint("CENTER")
    b.texte:SetText(libelle)
    local s = Image(b, "HIGHLIGHT")
    s:SetAllPoints()
    s:SetColorTexture(1, 0.85, 0.4, 0.25)
    function b:Actif(oui)
        self.fond:SetTexture(T .. "UI\\" .. (oui and "cartouche_actif" or "cartouche") .. ".tga")
    end
    b:Actif(false)
    return b
end

-- Bascule Enclos / Ranch / Couronnes
local bEnclos = Bouton(page, 52, 18, "Enclos", 10)
bEnclos:SetPoint("TOPLEFT", page, "TOPLEFT", 480, -47)
local bRanch = Bouton(page, 52, 19, "Ranch", 10)
bRanch:SetPoint("TOPLEFT", page, "TOPLEFT", 475, -24)
local bCouronnes = Bouton(page, 68, 18, "Couronnes", 10)
bCouronnes:SetPoint("TOPLEFT", page, "TOPLEFT", 536, -47)
bEnclos:SetFrameLevel(page:GetFrameLevel() + 20)
bCouronnes:SetFrameLevel(page:GetFrameLevel() + 20)
-- les trois vues sont posées sur leur propre plaque sombre à liseré doré,
-- à l'écart des onglets de biome
do
    local plaque = CreateFrame("Frame", nil, page)
    plaque:SetPoint("TOPLEFT", page, "TOPLEFT", 420, -44)
    plaque:SetSize(188, 24)
    plaque:SetFrameLevel(page:GetFrameLevel() + 19)
    local or_ = plaque:CreateTexture(nil, "BACKGROUND")
    or_:SetAllPoints()
    or_:SetColorTexture(0.76, 0.58, 0.27, 1)
    local cuir = plaque:CreateTexture(nil, "BORDER")
    cuir:SetPoint("TOPLEFT", 1.5, -1.5)
    cuir:SetPoint("BOTTOMRIGHT", -1.5, 1.5)
    cuir:SetColorTexture(0.17, 0.09, 0.04, 1)
end
function MHH_ModeMenagerie(mode)
    if mode == "enclos" and not MHH_VueBiomes then mode = "ranch" end
    P:SetShown(mode == "couronnes")
    MHH_menagerieFond:SetShown(mode == "ranch")
    if MHH_VueBiomes then MHH_VueBiomes:SetShown(mode == "enclos") end
    bEnclos:Actif(mode == "enclos")
    bRanch:Actif(mode == "ranch")
    bCouronnes:Actif(mode == "couronnes")
    if mode == "couronnes" then Rafraichir() end
end
bEnclos:SetScript("OnClick", function() MHH_ModeMenagerie("enclos") end)
bRanch:SetScript("OnClick", function() MHH_ModeMenagerie("ranch") end)
bCouronnes:SetScript("OnClick", function() MHH_ModeMenagerie("couronnes") end)
bRanch:Actif(true)
MHH_boutonEnclos, MHH_boutonRanch = bEnclos, bRanch

MHH_VignetteSpecimen = Vignette
function MHH_Mesures(cle)
    local db = Tables()
    if not db then return 0 end
    return Mesures(db, cle)
end

local titre = Texte(P, 16)
titre:SetPoint("TOPLEFT", P, "TOPLEFT", 40, -27)
titre:SetText("Tableau des couronnes")

local onglets = {}
for i, enc in ipairs(MHH_ENCLOS) do
    local b = Bouton(P, 86, 21, "", 10)
    b:SetPoint("TOPLEFT", P, "TOPLEFT", 36 + (i - 1) * 90, -48)
    b:SetScript("OnClick", function()
        enclosChoisi, pageNum, selection = i, 1, nil
        Rafraichir()
    end)
    onglets[i] = b
end

local planche = CreateFrame("Frame", nil, P)
planche:SetPoint("TOPLEFT", P, "TOPLEFT", 36, -74)
planche:SetSize(404, 298)
Image(planche, "BACKGROUND", TC .. "planche.tga"):SetAllPoints()

local function Couronne(parent, taille)
    return Image(parent, "OVERLAY", TC .. "couronne.tga", taille)
end
local function Teinter(t, cle, obtenue)
    local c = obtenue and TEINTE[cle] or TEINTE.vide
    t:SetVertexColor(c[1], c[2], c[3], 1)
end

local jetons = {}
for i = 1, PAR_PAGE do
    local j = CreateFrame("Button", nil, planche)
    j:SetSize(128, 122)
    j:SetPoint("TOPLEFT", planche, "TOPLEFT", 10 + ((i - 1) % 3) * 128, -8 - math.floor((i - 1) / 3) * 128)
    local disque = Image(j, "BACKGROUND", TC .. "disque.tga", 88)
    disque:SetPoint("TOP", j, "TOP", 0, 0)
    j.disque = disque
    j.vignette = Image(j, "BORDER", nil, 76)
    j.vignette:SetPoint("CENTER", disque, "CENTER")
    j.eclat = Image(j, "ARTWORK", nil, 76)
    j.eclat:SetPoint("CENTER", disque, "CENTER")
    pcall(function() j.eclat:SetBlendMode("ADD") end)
    j.anneau = Image(j, "OVERLAY", TC .. "anneau.tga", 90)
    j.anneau:SetPoint("CENTER", disque, "CENTER")
    local plaque = Image(j, "BACKGROUND")
    plaque:SetPoint("TOP", j, "TOP", 0, -91)
    plaque:SetSize(122, 14)
    plaque:SetColorTexture(0.89, 0.80, 0.59, 1)
    j.plaque = plaque
    j.nom = Texte(j, 9)
    j.nom:SetPoint("CENTER", plaque, "CENTER")
    j.nom:SetWidth(118)
    pcall(function() j.nom:SetWordWrap(false) end)
    j.couronnes = {}
    for k = 1, 3 do
        j.couronnes[k] = Couronne(j, 15)
        j.couronnes[k]:SetPoint("TOP", j, "TOP", (k - 2) * 19, -107)
    end
    j:SetScript("OnClick", function(self)
        if not self.cle then return end
        if selection == self.cle then
            vue = (vue or 1) + 1 -- reclic : variante suivante
        else
            selection, vue = self.cle, nil
        end
        Rafraichir()
    end)
    jetons[i] = j
end

local avant = Bouton(planche, 22, 18, "<")
avant:SetPoint("BOTTOM", planche, "BOTTOM", -50, 9)
local apres = Bouton(planche, 22, 18, ">")
apres:SetPoint("BOTTOM", planche, "BOTTOM", 50, 9)
local numero = Texte(planche, 10, 1, 0.91, 0.70)
numero:SetPoint("BOTTOM", planche, "BOTTOM", 0, 13)
avant:SetScript("OnClick", function() pageNum = pageNum - 1; selection = nil; Rafraichir() end)
apres:SetScript("OnClick", function() pageNum = pageNum + 1; selection = nil; Rafraichir() end)

-- Panneau de droite
local pan = CreateFrame("Frame", nil, P)
pan:SetPoint("TOPLEFT", P, "TOPLEFT", 448, -74)
pan:SetSize(156, 298)
Image(pan, "BACKGROUND", TC .. "panneau.tga"):SetAllPoints()

local function Ligne(y)
    local t = Image(pan, "ARTWORK")
    t:SetPoint("TOPLEFT", pan, "TOPLEFT", 10, y)
    t:SetSize(136, 1)
    t:SetColorTexture(0.55, 0.40, 0.22, 0.9)
end
local function A(fs, x, y) fs:SetPoint("TOPLEFT", pan, "TOPLEFT", x, y) return fs end

local pNom = A(Texte(pan, 11), 8, -9)
pNom:SetWidth(140)
pNom:SetJustifyH("CENTER")
local pVar = A(Texte(pan, 9, 0.52, 0.22, 0.10), 8, -38)
pVar:SetWidth(140)
pVar:SetJustifyH("CENTER")
local valeurs = {}
for i, lib in ipairs({ "Prises", "Plus petit", "Plus grand" }) do
    A(Texte(pan, 10), 12, -54 - (i - 1) * 16):SetText(lib)
    local v = Texte(pan, 10)
    v:SetPoint("TOPRIGHT", pan, "TOPRIGHT", -12, -54 - (i - 1) * 16)
    valeurs[i] = v
end
Ligne(-106)
A(Texte(pan, 11), 12, -112):SetText("Couronnes")
local rangs = {}
for i, d in ipairs({ { "mini", "Miniature" }, { "argent", "Argent" }, { "dor", "Or géante" } }) do
    local y = -130 - (i - 1) * 27
    local ic = Couronne(pan, 22)
    ic:SetPoint("TOPLEFT", pan, "TOPLEFT", 12, y)
    A(Texte(pan, 10), 40, y):SetText(d[2])
    rangs[i] = { cle = d[1], icone = ic, etat = A(Texte(pan, 8, 0.45, 0.32, 0.18), 40, y - 12) }
end
Ligne(-213)
local pPlanche = A(Texte(pan, 11), 12, -220)
local barreFond = Image(pan, "ARTWORK")
barreFond:SetPoint("TOPLEFT", pan, "TOPLEFT", 12, -237)
barreFond:SetSize(132, 8)
barreFond:SetColorTexture(0.45, 0.33, 0.20, 1)
local barre = Image(pan, "OVERLAY")
barre:SetPoint("TOPLEFT", barreFond, "TOPLEFT")
barre:SetHeight(8)
barre:SetColorTexture(0.76, 0.47, 0.17, 1)
local pCompte = A(Texte(pan, 9), 12, -250)
local pPrix = A(Texte(pan, 9, 0.52, 0.22, 0.10), 12, -264)
pPrix:SetWidth(134)
pPrix:SetJustifyH("LEFT")

local function Cm(t)
    if type(t) ~= "number" then return "—" end
    return math.floor(t * 2 * 91.44 + 0.5) .. " cm"
end

local function Possedees(db, cle)
    local l = { "normal" }
    local v = db.variantes[cle]
    if v and v.albinos then l[#l + 1] = "albinos" end
    if v and v.dore then l[#l + 1] = "dore" end
    return l
end

local function Habiller(j, chemin, capture, variante)
    j.vignette:SetTexture(chemin)
    j.eclat:Hide()
    j.vignette:SetDesaturated(false)
    if not capture then
        j.vignette:SetVertexColor(0.27, 0.18, 0.11, 0.92)
        j.disque:SetVertexColor(0.55, 0.42, 0.30, 1)
        j.plaque:SetAlpha(0.75)
    else
        j.disque:SetVertexColor(1, 1, 1, 1)
        j.plaque:SetAlpha(1)
        if variante == "normal" then
            j.vignette:SetVertexColor(0.90, 0.84, 0.74, 1)
        else
            local r, g, b = 1, 0.98, 0.95
            if variante == "dore" then r, g, b = 1, 0.78, 0.28 end
            j.vignette:SetDesaturated(true)
            j.vignette:SetVertexColor(r, g, b, 1)
            j.eclat:SetTexture(chemin)
            j.eclat:SetDesaturated(true)
            j.eclat:SetVertexColor(r, g, b, variante == "dore" and 0.40 or 0.55)
            j.eclat:Show()
        end
    end
    local c = ANNEAU[capture and variante or "normal"]
    j.anneau:SetVertexColor(c[1], c[2], c[3], 1)
end

Rafraichir = function()
    local db = Tables()
    if not db then return end
    Reprise()
    for i, enc in ipairs(MHH_ENCLOS) do
        local n = 0
        for _, cle in ipairs(enc.specimens) do
            if db.couronnes[cle] and db.couronnes[cle].capture then n = n + 1 end
        end
        onglets[i].texte:SetText((NOM_PLANCHE[enc.cle] or enc.cle) .. "  " .. n .. "/" .. #enc.specimens)
        onglets[i]:Actif(i == enclosChoisi)
    end

    local enc = MHH_ENCLOS[enclosChoisi]
    -- Les bêtes capturées d'abord, puis les silhouettes
    local liste, reste = {}, {}
    for _, cle in ipairs(enc.specimens) do
        if db.couronnes[cle] and db.couronnes[cle].capture then liste[#liste + 1] = cle
        else reste[#reste + 1] = cle end
    end
    local nbPris = #liste
    for _, cle in ipairs(reste) do liste[#liste + 1] = cle end

    local nbPages = math.max(1, math.ceil(#liste / PAR_PAGE))
    pageNum = math.max(1, math.min(pageNum, nbPages))
    numero:SetText(pageNum .. " / " .. nbPages)
    avant:SetShown(pageNum > 1)
    apres:SetShown(pageNum < nbPages)
    local debut = (pageNum - 1) * PAR_PAGE
    selection = selection or liste[debut + 1]

    for i = 1, PAR_PAGE do
        local j, cle = jetons[i], liste[debut + i]
        j.cle = cle
        j:SetShown(cle ~= nil)
        if cle then
            local f = db.couronnes[cle] or {}
            local possedees = Possedees(db, cle)
            local variante = possedees[#possedees]
            if cle == selection and vue then
                variante = possedees[((vue - 1) % #possedees) + 1]
            end
            Habiller(j, Vignette(cle), f.capture, variante)
            j.nom:SetText(f.capture and MHH_NomAffiche(cle) or "? ? ?")
            for k, c in ipairs({ "mini", "argent", "dor" }) do Teinter(j.couronnes[k], c, f[c]) end
        end
    end

    local f = (selection and db.couronnes[selection]) or {}
    if selection and f.capture then
        pNom:SetText(MHH_NomAffiche(selection))
        local v = Possedees(db, selection)
        if #v == 1 then
            pVar:SetText("aucune variante")
        else
            local noms = {}
            for k = 2, #v do noms[#noms + 1] = NOM_VARIANTE[v[k]] end
            pVar:SetText("variantes : " .. table.concat(noms, ", "))
        end
        local prises, petit, grand = Mesures(db, selection)
        valeurs[1]:SetText(prises)
        valeurs[2]:SetText(Cm(petit))
        valeurs[3]:SetText(Cm(grand))
    else
        pNom:SetText("? ? ?")
        pVar:SetText("pas encore capturé")
        for i = 1, 3 do valeurs[i]:SetText("—") end
    end
    for _, r in ipairs(rangs) do
        Teinter(r.icone, r.cle, f[r.cle])
        r.etat:SetText(f[r.cle] and "obtenue" or "à trouver")
    end
    pPlanche:SetText("Planche " .. (NOM_PLANCHE[enc.cle] or enc.cle))
    barre:SetWidth(math.max(0.1, 132 * nbPris / math.max(1, #enc.specimens)))
    barre:SetShown(nbPris > 0)
    pCompte:SetText(nbPris .. " / " .. #enc.specimens .. " bêtes capturées")
    pPrix:SetText((db.planches[enc.cle] and "Titre obtenu : " or "Titre à gagner : ")
        .. (TITRE_PLANCHE[enc.cle] or "?"))
end

P:SetScript("OnShow", function() Rafraichir() end)

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function() pcall(Reprise) end)
