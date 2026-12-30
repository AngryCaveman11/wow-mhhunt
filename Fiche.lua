-- MHHunt — Fiche.lua : charger après Police.lua, AVANT mhhunt.lua
-- Fiche d'une bête façon panneau de mission Monster Hunter.
local UI = "Interface\\AddOns\\MHHunt\\Textures\\UI\\"
local K = 332 / 426 -- unités du dessin -> unités du jeu
local F = nil       -- pièces de la fiche, créées par MHH_FicheInit

local CREME, ENCRE, BRUN = { 0.98, 0.93, 0.82 }, { 0.23, 0.13, 0.05 }, { 0.40, 0.26, 0.13 }

local function Texte(taille, couleur, x, y, ancre, largeur)
    local t = F.fond:CreateFontString(nil, "OVERLAY")
    MHH_Police(t, taille, "", taille >= 13 and "titre" or "texte")
    t:SetTextColor(couleur[1], couleur[2], couleur[3])
    if couleur == CREME then
        t:SetShadowColor(0.15, 0.07, 0.02, 1)
        t:SetShadowOffset(1, -1)
    else
        t:SetShadowOffset(0, 0)
    end
    t:SetPoint(ancre or "LEFT", F.fond, "TOPLEFT", x * K, -y * K)
    t:SetJustifyH(ancre == "RIGHT" and "RIGHT" or ancre == "CENTER" and "CENTER" or "LEFT")
    if largeur then
        t:SetWidth(largeur * K)
        t:SetWordWrap(false)
    end
    F.pieces[#F.pieces + 1] = t
    return t
end

local function Image(fichier, taille, x, y, couche)
    local t = F.fond:CreateTexture(nil, couche or "OVERLAY")
    if fichier then t:SetTexture(fichier) end
    t:SetSize(taille * K, taille * K)
    t:SetPoint("CENTER", F.fond, "TOPLEFT", x * K, -y * K)
    F.pieces[#F.pieces + 1] = t
    return t
end

local function Bouton(b, x0, x1)
    pcall(b.SetBackdrop, b, nil) -- le bois est déjà peint dans le décor
    b:ClearAllPoints()
    b:SetPoint("TOPLEFT", F.fond, "TOPLEFT", x0 * K, -401 * K)
    b:SetSize((x1 - x0) * K, 18 * K)
end

function MHH_FicheInit(p)
    F = { fond = p.fond, pieces = {}, p = p, L = p.L or function(s) return s end }
    local fond, L = p.fond, F.L
    pcall(fond.SetBackdrop, fond, nil)
    fond:SetSize(362 * K, 426 * K)
    fond:ClearAllPoints()
    fond:SetPoint("TOPRIGHT", fond:GetParent(), "TOPRIGHT", -40, -38)

    local decor = fond:CreateTexture(nil, "BACKGROUND")
    decor:SetAllPoints(fond)
    decor:SetTexture(UI .. "fiche_fond.tga")
    F.decor = decor

    p.portrait:ClearAllPoints()
    p.portrait:SetPoint("TOPLEFT", fond, "TOPLEFT", 22 * K, -80 * K)
    p.portrait:SetSize(108 * K, 108 * K)

    -- les coins photo repassent au-dessus du portrait
    local coins = fond:CreateTexture(nil, "ARTWORK", nil, 6)
    coins:SetTexture(UI .. "fiche_coins.tga")
    coins:SetPoint("TOPLEFT", fond, "TOPLEFT", 12 * 362 / 512 * K, -85 * 426 / 512 * K)
    coins:SetSize(191 * 362 / 512 * K, 153 * 426 / 512 * K)

    F.nom = Texte(16, CREME, 181, 24, "CENTER", 334)
    F.rarete = Texte(11, CREME, 12, 56, "LEFT", 128)
    local menace = Texte(10, CREME, 240, 56)
    menace:SetText(L("Menace"))
    F.menace = {}
    for i = 1, 5 do F.menace[i] = Image(UI .. "fiche_etoile.tga", 13, 292 + (i - 1) * 13, 56) end

    F.zone = Texte(14, ENCRE, 164, 87, "LEFT", 188)
    F.coords = Texte(10, BRUN, 164, 107)
    F.valeurs = {}
    for k, nom in ipairs({ "Niveau", "Capture", "Statut" }) do
        local y = 132 + (k - 1) * 25
        Texte(11, BRUN, 164, y):SetText(L(nom))
        F.valeurs[k] = Texte(11, ENCRE, 350, y, "RIGHT")
    end

    Texte(10, CREME, 18, 213):SetText(L("Gabarit"))
    F.gabarit = Texte(11, CREME, 172, 213, "RIGHT")
    Texte(10, CREME, 190, 213):SetText(L("Record"))
    F.gabaritMax = Texte(11, CREME, 346, 213, "RIGHT")
    F.couronne = Image(UI .. "fiche_etoile.tga", 14, 270, 213)

    -- recherche : cinq losanges à droite de la ligne des coordonnées,
    -- pour laisser le portrait entier
    Texte(9.5, BRUN, 284, 107, "RIGHT"):SetText(L("Recherche"))
    F.pips = {}
    for i = 1, 5 do
        local t = F.fond:CreateTexture(nil, "OVERLAY", nil, 2)
        t:SetTexture(UI .. "pip.tga")
        t:SetSize(13 * K, 13 * K)
        t:SetPoint("CENTER", fond, "TOPLEFT", (294 + (i - 1) * 13) * K, -107 * K)
        F.pips[i] = t
        F.pieces[#F.pieces + 1] = t
    end
    local r = CreateFrame("Frame", nil, fond)
    r:SetPoint("TOPLEFT", fond, "TOPLEFT", 236 * K, -99 * K)
    r:SetSize(118 * K, 16 * K)
    r:EnableMouse(true)
    r:SetScript("OnEnter", function(self)
        if not F.aideRecherche then return end
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(F.aideRecherche, 1, 0.82, 0.3, 1, true)
        GameTooltip:Show()
    end)
    r:SetScript("OnLeave", function() GameTooltip:Hide() end)

    F.titreFaib = Texte(10.5, CREME, 20, 242)
    Texte(10.5, CREME, 194, 242):SetText(L("Tableau de chasse"))
    F.faib = {}
    for i = 1, 3 do
        local y = 266 + (i - 1) * 19
        local l = { icone = Image(nil, 14, 25, y, "ARTWORK"), nom = Texte(10.5, ENCRE, 38, y), etoiles = {} }
        for n = 1, 3 do l.etoiles[n] = Image(UI .. "fiche_etoile.tga", 12, 136 + (n - 1) * 14, y) end
        F.faib[i] = l
    end
    F.tableau = {}
    for k, nom in ipairs({ "Chasses", "Sans égratignure", "Meilleur temps", "Première", "Dernière" }) do
        local y = 264 + (k - 1) * 15
        Texte(9.5, BRUN, 192, y):SetText(L(nom))
        F.tableau[k] = Texte(10, ENCRE, 346, y, "RIGHT")
    end

    Texte(10.5, CREME, 20, 349.5):SetText(L("Notes du chasseur"))
    -- les notes défilent à la molette dans leur encart (trois lignes visibles)
    local vue = CreateFrame("ScrollFrame", nil, fond)
    vue:SetPoint("TOPLEFT", fond, "TOPLEFT", 16 * K, -363 * K)
    vue:SetSize(322 * K, 36 * K)
    local page = CreateFrame("Frame", nil, vue)
    page:SetSize(322 * K, 36 * K)
    vue:SetScrollChild(page)
    F.note = Texte(10, ENCRE, 18, 366, "TOPLEFT", 322)
    F.note:SetParent(page)
    F.note:ClearAllPoints()
    F.note:SetPoint("TOPLEFT", page, "TOPLEFT", 2 * K, -1)
    F.note:SetWidth(318 * K)
    F.note:SetWordWrap(true)
    F.note:SetJustifyV("TOP")

    local rail = fond:CreateTexture(nil, "OVERLAY")
    rail:SetColorTexture(0.45, 0.30, 0.14, 0.30)
    rail:SetPoint("TOPLEFT", fond, "TOPLEFT", 343 * K, -363 * K)
    rail:SetSize(4 * K, 36 * K)
    local curseur = fond:CreateTexture(nil, "OVERLAY", nil, 2)
    curseur:SetColorTexture(0.55, 0.30, 0.10, 0.95)
    local function Course()
        return math.max(0, (F.note:GetStringHeight() or 0) + 2 - 36 * K)
    end
    local function Placer(v)
        local course = Course()
        v = math.max(0, math.min(course, v))
        page:SetHeight(36 * K + course)
        if vue.UpdateScrollChildRect then vue:UpdateScrollChildRect() end
        vue:SetVerticalScroll(v)
        local montrer = course > 0 and vue:IsShown()
        rail:SetShown(montrer)
        curseur:SetShown(montrer)
        if montrer then
            local h = math.max(8 * K, 36 * K * 36 * K / (36 * K + course))
            curseur:SetSize(4 * K, h)
            curseur:ClearAllPoints()
            curseur:SetPoint("TOP", rail, "TOP", 0, -(36 * K - h) * v / course)
        end
    end
    vue:EnableMouseWheel(true)
    vue:SetScript("OnMouseWheel", function(self, sens)
        Placer(self:GetVerticalScroll() - sens * 12 * K)
    end)
    F.noteVue, F.noteRail, F.noteCurseur, F.noteRevenir = vue, rail, curseur, function() Placer(0) end
    F.pieces[#F.pieces + 1] = vue
    -- plus d'infobulle : la note se lit sur place
    if p.survolNote then p.survolNote:Hide() end

    -- Survol du gabarit : la plage de taille de l'espèce
    local s = CreateFrame("Frame", nil, fond)
    s:SetPoint("TOPLEFT", fond, "TOPLEFT", 8 * K, -201 * K)
    s:SetSize(346 * K, 24 * K)
    s:EnableMouse(true)
    s:SetScript("OnEnter", function(self)
        if not F.plage then return end
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(F.plage, 1, 0.82, 0.3)
        GameTooltip:Show()
    end)
    s:SetScript("OnLeave", function() GameTooltip:Hide() end)

    Bouton(p.carte, 12, 176)
    Bouton(p.favori, 186, 350)
end

-- Les anciens éléments restent remplis par mhhunt.lua : on les masque
local function MasquerAnciens()
    for _, o in ipairs(F.p.anciens) do o:Hide() end
    if F.p.survolNote then F.p.survolNote:Hide() end
end

local function Montrer(oui)
    F.decor:SetShown(oui)
    F.p.carte:SetShown(oui)
    F.p.favori:SetShown(oui)
    for _, o in ipairs(F.pieces) do o:SetShown(oui) end
    if not oui then
        F.noteRail:Hide()
        F.noteCurseur:Hide()
    end
end

-- d = nil : aucune bête choisie
function MHH_FicheMaj(d)
    if not F then return end
    MasquerAnciens()
    if not d then
        Montrer(false)
        return
    end
    Montrer(true)
    local L = F.L

    local taille = 13
    MHH_Police(F.nom, taille, "", "titre")
    F.nom:SetWidth(0)
    F.nom:SetText(d.nom)
    while F.nom:GetStringWidth() > 334 * K and taille > 10 do
        taille = taille - 1
        MHH_Police(F.nom, taille, "", "titre")
    end
    F.nom:SetWidth(338 * K)

    F.rarete:SetText(L("Chasse") .. "  ·  " .. (d.elite and L("Élite rare") or L("Rare")))
    for i = 1, 5 do
        F.menace[i]:SetShown(i <= d.menace)
        F.menace[i]:SetVertexColor(1, 0.78, 0.2)
    end
    for i, t in ipairs(F.pips) do
        if i <= (d.recherche or 0) then t:SetVertexColor(0.80, 0.26, 0.12, 1)
        else t:SetVertexColor(0.70, 0.58, 0.40, 1) end
    end
    F.aideRecherche = d.aideRecherche
    F.zone:SetText(d.zone)
    F.coords:SetText(d.coords or "")
    F.valeurs[1]:SetText(d.niveau or "?")
    F.valeurs[2]:SetText(d.capture or "—")
    F.valeurs[3]:SetText(d.statut)

    F.gabarit:SetText(d.gabarit or L("pas mesuré"))
    F.gabaritMax:SetText(d.gabaritMax or "?? cm")
    F.plage = d.plage
    F.couronne:SetShown(d.couronne ~= nil)
    if d.couronne == "or" then F.couronne:SetVertexColor(1, 0.82, 0.25)
    else F.couronne:SetVertexColor(0.80, 0.82, 0.90) end

    local faib = d.faiblesses or {}
    F.titreFaib:SetText(faib[1] and L("Sensibilités") or (L("Sensibilités") .. " : ?"))
    for i, l in ipairs(F.faib) do
        local f = faib[i]
        l.icone:SetShown(f ~= nil)
        l.nom:SetText(f and f.nom or "")
        if f then l.icone:SetTexture(f.icone) end
        for n = 1, 3 do
            l.etoiles[n]:SetShown(f ~= nil)
            if f and n <= f.niveau then l.etoiles[n]:SetVertexColor(0.82, 0.28, 0.12)
            else l.etoiles[n]:SetVertexColor(0.78, 0.66, 0.46) end
        end
    end
    for k = 1, 5 do F.tableau[k]:SetText(d.tableau[k]) end
    local texte = (d.note:gsub("|cff7fb2ff", "|cff1f4a80"))
    -- on ne remonte en haut que si la note change (autre bête)
    if texte ~= F.noteTexte then
        F.noteTexte = texte
        F.note:SetText(texte)
        F.noteRevenir()
    end
end
