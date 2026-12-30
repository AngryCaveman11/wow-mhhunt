-- MHHunt — MenagerieBiomes.lua : charger APRÈS MenagerieCouronnes.lua
-- Vue « Enclos » : un biome par écran, grandes bêtes, fiche permanente
-- et places en bas. L'ancienne scène reste disponible (bouton Ranch).
if not MHH_pageMenagerie or not MHH_ENCLOS or not MHH_CartePour or not MHH_Acteur then return end

local T = "Interface\\AddOns\\MHHunt\\Textures\\"
local TC, UI = T .. "Couronnes\\", T .. "UI\\"
local NOM_BIOME = { savane = "Savane", marais = "Marais", montagne = "Montagne", volcan = "Volcan" }
local LARG, HAUT = 406, 264

-- positions { x (part de la largeur), sol (depuis le bas), taille }
local PLACES = {
    [1] = { { 0.55, 36, 100 } },
    [2] = { { 0.38, 30, 96 }, { 0.71, 62, 82 } },
    [3] = { { 0.28, 28, 86 }, { 0.53, 76, 72 }, { 0.76, 30, 86 } },
}
local RANGEES = { -- 4 à 8 bêtes : devant puis derrière
    { 0.24, 22, 88 }, { 0.44, 22, 88 }, { 0.64, 22, 88 }, { 0.84, 22, 88 },
    { 0.33, 90, 70 }, { 0.49, 90, 70 }, { 0.65, 90, 70 }, { 0.25, 60, 70 },
}

-- ombres douces : teinte du sol, côté opposé au soleil, et intensité
local OMBRES = {
    savane = { 0.24, 0.12, 0.02, cote = 1, force = 0.85 },
    marais = { 0.01, 0.06, 0.02, cote = -1, force = 0.85 },
    montagne = { 0.08, 0.15, 0.32, cote = 1, force = 0.78 },
    volcan = { 0.07, 0.00, 0.00, cote = -1, force = 0.92 },
}
local OMBRE_DOUCE = T .. "Vie\\point.tga"
local function Teinter(t, cle, part)
    local o = OMBRES[cle] or OMBRES.savane
    t:SetVertexColor(o[1], o[2], o[3], o.force * (part or 1))
    return o
end
MHH_TeinterOmbre = Teinter

local page = MHH_pageMenagerie
local V = CreateFrame("Frame", nil, page)
V:SetAllPoints(page)
V:Hide()
MHH_VueBiomes = V
local BASE = V:GetFrameLevel() + 1

local biome, selection, biomeChoisi = 1, nil, false
local Rafraichir

-- Hauteur et taille réglables à la molette, par bête.
local function Reglage(nom)
    local r = MHH_DB and MHH_DB.ajustements and MHH_DB.ajustements[nom]
    return (r and r.dy) or 0, (r and r.t) or 1, (r and r.rot) or 0
end
local function Regler(nom, delta)
    if not (MHH_DB and nom) then return end
    MHH_DB.ajustements = MHH_DB.ajustements or {}
    local r = MHH_DB.ajustements[nom] or { dy = 0, t = 1 }
    if IsControlKeyDown() then
        r.rot = ((r.rot or 0) + delta * 0.4) % (2 * math.pi)
    elseif IsShiftKeyDown() then
        r.t = math.max(0.5, math.min(1.6, r.t + delta * 0.07))
    else
        r.dy = math.max(-0.35, math.min(0.35, r.dy + delta * 0.03))
    end
    MHH_DB.ajustements[nom] = r
    Rafraichir()
end
local function AideMolette(self, titre)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(titre)
    GameTooltip:AddLine("Molette : monter ou descendre. Maj + molette : taille. Ctrl + molette : tourner.", 1, 1, 1, true)
    local dy, t = Reglage(self.cleReglage)
    GameTooltip:AddLine(string.format("Hauteur %+d, taille %d %%", math.floor(dy / 0.03 + 0.5), math.floor(t * 100 + 0.5)), 0.7, 0.7, 0.7)
    GameTooltip:Show()
end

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
    b.fond = Image(b, "BACKGROUND", UI .. "cartouche.tga")
    b.fond:SetAllPoints()
    b.texte = Texte(b, taille or 10, 1, 0.91, 0.70)
    b.texte:SetPoint("CENTER")
    b.texte:SetText(libelle)
    local s = Image(b, "HIGHLIGHT")
    s:SetAllPoints()
    s:SetColorTexture(1, 0.85, 0.4, 0.22)
    function b:Actif(oui)
        self.fond:SetTexture(UI .. (oui and "cartouche_actif" or "cartouche") .. ".tga")
    end
    function b:Permis(oui)
        if oui then self:Enable() self:SetAlpha(1) else self:Disable() self:SetAlpha(0.45) end
    end
    return b
end

local function Pensionnaires(cle)
    local l = {}
    for nom, m in pairs((MHH_DB and MHH_DB.menagerie) or {}) do
        if MHH_ENCLOS_DU_SPECIMEN[nom] == cle then l[#l + 1] = { nom = nom, m = m } end
    end
    table.sort(l, function(a, b)
        local x, y = a.m.capture or 0, b.m.capture or 0
        if x ~= y then return x < y end
        return a.nom < b.nom
    end)
    return l
end

-- ===== Onglets de biome =====
local onglets = {}
for i = 1, #MHH_ENCLOS do
    local b = Bouton(V, 86, 21, "")
    b:SetPoint("TOPLEFT", V, "TOPLEFT", 38 + (i - 1) * 89, -48)
    b:SetScript("OnClick", function()
        biome, selection, biomeChoisi = i, nil, true
        Rafraichir()
    end)
    onglets[i] = b
end

-- ===== Scène =====
local scene = CreateFrame("Frame", nil, V)
scene:SetPoint("TOPLEFT", V, "TOPLEFT", 40, -74)
scene:SetSize(LARG, HAUT)
scene:SetFrameLevel(BASE)
local bois = Image(scene, "BACKGROUND")
bois:SetPoint("TOPLEFT", -4, 4)
bois:SetPoint("BOTTOMRIGHT", 4, -4)
bois:SetColorTexture(0.24, 0.15, 0.08, 1)
local decor = Image(scene, "ARTWORK")
decor:SetAllPoints()
decor:SetTexCoord(0.13, 0.87, 0, 1)

-- ===== Campement : il grandit avec le rang de chasseur =====
local CAMPS = {
    { rang = 1, nom = "Tente" }, { rang = 2, nom = "Poste de guet" },
    { rang = 3, nom = "Maison de chasse" }, { rang = 5, nom = "Manoir de la guilde" },
}
local camp = scene:CreateTexture(nil, "ARTWORK", nil, 1)
camp:SetPoint("TOPLEFT", scene, "TOPLEFT", 78.7, -31)
camp:SetSize(137, 132)

local function RangChasseur()
    local points, rang = (MHH_DB and MHH_DB.points) or 0, 1
    for i, r in ipairs(MHH_RANGS or {}) do
        if points >= r.seuil then rang = i end
    end
    return rang
end
local niveauCamp = 1
local function MajCamp(cle)
    local rang = RangChasseur()
    for i, c in ipairs(CAMPS) do
        if rang >= c.rang then niveauCamp = i end
    end
    camp:SetTexture(T .. "Menagerie\\camp" .. niveauCamp .. "_" .. cle .. ".tga")
end

local campClic = CreateFrame("Button", nil, scene)
campClic:SetSize(52, 56)
campClic:SetPoint("BOTTOM", scene, "BOTTOMLEFT", 145, 126)
campClic:SetFrameLevel(BASE + 1)
campClic:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText("Campement : " .. CAMPS[niveauCamp].nom)
    local suivant = CAMPS[niveauCamp + 1]
    local r = suivant and MHH_RANGS and MHH_RANGS[suivant.rang]
    if r then
        GameTooltip:AddLine(suivant.nom .. " au rang " .. r.nom .. " (" .. r.seuil .. " points)", 0.8, 0.8, 0.8, true)
    else
        GameTooltip:AddLine("La guilde ne peut rien bâtir de plus grand.", 0.8, 0.8, 0.8, true)
    end
    GameTooltip:Show()
end)
campClic:SetScript("OnLeave", function() GameTooltip:Hide() end)

local function Calque(niveau)
    local f = CreateFrame("Frame", nil, scene)
    f:SetAllPoints(scene)
    f:SetFrameLevel(BASE + niveau)
    f:EnableMouse(false)
    return f
end
local voile = Calque(6)
Image(voile, "ARTWORK", UI .. "vignette.tga"):SetAllPoints()
local cadre = Calque(9)
for _, c in ipairs({ { "TOPLEFT", -5, 5, 0, 1, 0, 1 }, { "TOPRIGHT", 5, 5, 1, 0, 0, 1 },
    { "BOTTOMLEFT", -5, -5, 0, 1, 1, 0 }, { "BOTTOMRIGHT", 5, -5, 1, 0, 1, 0 } }) do
    local t = Image(cadre, "OVERLAY", UI .. "coin.tga", 22)
    t:SetPoint(c[1], scene, c[1], c[2], c[3])
    t:SetTexCoord(c[4], c[5], c[6], c[7])
end
local reserves = Bouton(cadre, 150, 20, "")
reserves:SetPoint("TOPLEFT", scene, "TOPLEFT", 8, -8)
reserves:EnableMouse(false)
local vide = Texte(cadre, 12, 1, 0.91, 0.70)
vide:SetPoint("CENTER", scene, "CENTER", 0, -30)
vide:SetWidth(320)
vide:SetShadowColor(0, 0, 0, 1)
vide:SetShadowOffset(1, -1)
-- encart derrière le message d'un enclos vide
local videFond = Image(cadre, "ARTWORK", UI .. "cartouche.tga")
videFond:SetPoint("CENTER", vide, "CENTER", 0, 0)
videFond:SetSize(352, 52)
videFond:Hide()

local betes = {}
for i = 1, 8 do
    local b = {}
    b.ombreF = CreateFrame("Frame", nil, scene)
    b.ombre = Image(b.ombreF, "ARTWORK", OMBRE_DOUCE)
    -- noyau plus sombre sous le ventre : c'est lui qui « pose » la bête
    b.noyau = Image(b.ombreF, "OVERLAY", OMBRE_DOUCE)
    b.noyau:SetPoint("CENTER")
    b.acteur = MHH_Acteur(scene)
    b.acteur.ancienne = b.ombreF -- repli si le client ne projette pas
    -- emblème de secours si le client ne connaît pas encore le modèle
    b.secoursF = CreateFrame("Frame", nil, scene)
    b.secours = Image(b.secoursF, "ARTWORK")
    b.secours:SetPoint("CENTER")
    b.clic = CreateFrame("Button", nil, scene)
    b.clic:SetFrameLevel(BASE + 10)
    b.nom = Bouton(scene, 90, 15, "", 9)
    b.nom:SetFrameLevel(BASE + 11)
    local function Choisir()
        selection = b.cle
        Rafraichir()
        -- le lien se voit : apprivoisée elle accourt, attachée elle rugit
        local m = b.cle and MHH_DB.menagerie[b.cle]
        local lien = m and m.affinite or 0
        if lien >= 25 then
            if b.flaneuse then b.pause, b.but = 2.5, b.x end
            b.acteur:Marche(false)
            b.acteur:Geste(lien >= 60 and 16 or 5)
            if MHH_UI then
                local cle = b.cle
                MHH_UI.Apres(1.8, function() if b.cle == cle then b.acteur:Marche(false) end end)
            end
        end
    end
    b.clic:SetScript("OnClick", Choisir)
    b.clic:EnableMouseWheel(true)
    b.clic:SetScript("OnMouseWheel", function(_, delta) Regler(b.cle, delta) end)
    b.clic:SetScript("OnEnter", function(self)
        self.cleReglage = b.cle
        if b.cle then AideMolette(self, MHH_NomAffiche(b.cle)) end
    end)
    b.clic:SetScript("OnLeave", function() GameTooltip:Hide() end)
    b.nom:SetScript("OnClick", Choisir)
    betes[i] = b
end

local gaz = MHH_Acteur(scene)
local gazOmbre = Calque(4)
gaz.ancienne = gazOmbre
local go = Image(gazOmbre, "ARTWORK", OMBRE_DOUCE, 34, 10)
go:SetPoint("CENTER", scene, "BOTTOMLEFT", 34, 16)
local gazClic = CreateFrame("Button", nil, scene)
gazClic:SetSize(48, 60)
gazClic:SetPoint("BOTTOMLEFT", scene, "BOTTOMLEFT", 10, 10)
gazClic:EnableMouseWheel(true)
gazClic:SetScript("OnMouseWheel", function(_, delta) Regler("Gazlowe", delta) end)
local function PlacerGaz()
    local dy, t, rot = Reglage("Gazlowe")
    gaz:Niveau(BASE + 5)
    gaz:Poser(34, 16, 58 * t, dy * 58 * t)
    gaz:Tourner(0.5 + rot)
end
gazClic:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText("Gazlowe, régisseur")
    GameTooltip:AddLine("Nourris tes bêtes : une bête choyée devient dévouée, et une dévouée t'aide dans sa zone.", 1, 1, 1, true)
    GameTooltip:AddLine("Molette : monter ou descendre. Maj : taille. Ctrl : tourner.", 0.7, 0.7, 0.7, true)
    GameTooltip:Show()
end)
gazClic:SetScript("OnLeave", function() GameTooltip:Hide() end)

-- ===== Fiche =====
local pan = CreateFrame("Frame", nil, V)
pan:SetPoint("TOPLEFT", V, "TOPLEFT", 454, -74)
pan:SetSize(148, HAUT)
Image(pan, "BACKGROUND", TC .. "panneau.tga"):SetAllPoints()
local function A(fs, y) fs:SetPoint("TOP", pan, "TOP", 0, y) fs:SetWidth(136) return fs end
local embleme = Image(pan, "ARTWORK", nil, 52)
embleme:SetPoint("TOP", pan, "TOP", 0, -7)
local pNom = A(Texte(pan, 11), -62)
pcall(pNom.SetWordWrap, pNom, false)
local pPalier = A(Texte(pan, 9, 0.52, 0.22, 0.10), -77)
local jFond = Image(pan, "ARTWORK")
jFond:SetPoint("TOPLEFT", pan, "TOPLEFT", 14, -90)
jFond:SetSize(120, 6)
jFond:SetColorTexture(0.45, 0.33, 0.20, 1)
local jauge = Image(pan, "OVERLAY")
jauge:SetPoint("TOPLEFT", jFond, "TOPLEFT")
jauge:SetHeight(6)
jauge:SetColorTexture(0.68, 0.20, 0.13, 1)
local pEtat = A(Texte(pan, 8, 0.45, 0.32, 0.18), -99)
pEtat:SetHeight(20)
local pMesures = A(Texte(pan, 9), -122)
local couronnes = {}
for i, cle in ipairs({ "mini", "argent", "dor" }) do
    local t = Image(pan, "ARTWORK", TC .. "couronne.tga", 17)
    t:SetPoint("TOP", pan, "TOP", (i - 2) * 22, -136)
    couronnes[cle] = t
end
local TEINTE = { mini = { 0.82, 0.48, 0.26 }, argent = { 0.86, 0.89, 0.94 }, dor = { 1, 0.79, 0.20 } }

local actions = {}
local function Action(cle, y, libelle)
    local b = Bouton(pan, 128, 22, libelle)
    b:SetPoint("TOP", pan, "TOP", 0, y)
    b:SetScript("OnClick", function()
        if not selection then return end
        local carte = MHH_CartePour(selection)
        if not carte then return end
        local ok, err = pcall(carte[cle]:GetScript("OnClick"), carte[cle])
        if not ok then DEFAULT_CHAT_FRAME:AddMessage("|cffffd100[MH Hunt]|r " .. tostring(err)) end
        Rafraichir()
    end)
    actions[cle] = b
end
Action("nourrir", -158, "Nourrir")
Action("gater", -183, "Gâter (miel)")
Action("expe", -208, "Expédition")
Action("relacher", -235, "Relâcher")

-- ===== Places =====
local places = {}
for i = 1, 8 do
    local p = CreateFrame("Button", nil, V)
    p:SetSize(38, 38)
    p:SetPoint("TOPLEFT", V, "TOPLEFT", 40 + (i - 1) * 50, -346)
    local d = Image(p, "BACKGROUND", TC .. "disque.tga")
    d:SetAllPoints()
    p.disque = d
    p.icone = Image(p, "BORDER", nil, 30)
    p.icone:SetPoint("CENTER")
    local a = Image(p, "ARTWORK", TC .. "anneau.tga", 40)
    a:SetPoint("CENTER")
    p.anneau = a
    p.plus = Texte(p, 14, 0.45, 0.32, 0.18)
    p.plus:SetPoint("CENTER")
    p:SetScript("OnClick", function(self)
        if self.cle then selection = self.cle Rafraichir() end
    end)
    places[i] = p
end
local tout = Bouton(V, 128, 24, "Nourrir tout")
tout:SetPoint("TOPLEFT", V, "TOPLEFT", 464, -353)
tout:SetScript("OnClick", function()
    if MHH_MajHudRanch then MHH_MajHudRanch() end
    if MHH_hudNourrir then
        MHH_hudNourrir:GetScript("OnClick")(MHH_hudNourrir)
        Rafraichir()
    end
end)

local function Cm(t)
    if type(t) ~= "number" then return "—" end
    return math.floor(t * 2 * 91.44 + 0.5) .. " cm"
end

local function Fiche()
    local carte = selection and MHH_CartePour(selection)
    local ok = carte ~= nil
    embleme:SetShown(ok)
    jFond:SetShown(ok)
    jauge:SetShown(ok)
    for _, t in pairs(couronnes) do t:SetShown(ok) end
    for _, b in pairs(actions) do b:SetShown(ok) end
    if not ok then
        pNom:SetText("Aucune bête")
        pPalier:SetText("")
        pEtat:SetText("")
        pMesures:SetText("")
        return
    end
    local m = MHH_DB.menagerie[selection]
    embleme:SetTexture(MHH_VignetteSpecimen(selection))
    pNom:SetText(MHH_NomAffiche(selection))
    pPalier:SetText(carte.palier:GetText() or "")
    pEtat:SetText(carte.etat:GetText() or "")
    jauge:SetWidth(math.max(1, math.min(100, Affinite(m)) * 1.2))
    local prises, _, grand = MHH_Mesures(selection)
    pMesures:SetText("Prises " .. prises .. "  ·  " .. Cm(grand))
    local f = (MHH_DB.couronnes and MHH_DB.couronnes[selection]) or {}
    for cle, t in pairs(couronnes) do
        local c = f[cle] and TEINTE[cle] or { 0.36, 0.26, 0.17 }
        t:SetVertexColor(c[1], c[2], c[3], 1)
    end
    for cle, b in pairs(actions) do b:Permis(carte[cle]:IsEnabled() and true or false) end
    actions.expe.texte:SetText(carte.expe:GetText() or "Expédition")
    actions.relacher.texte:SetText(carte.relacher:GetText() or "Relâcher")
end

-- une bête et tout ce qui l'accompagne : ombre, secours, clic, nom
local function Placer(b)
    local x, sol, taille = b.x, b.sol, b.taille
    b.ombreF:ClearAllPoints()
    b.ombreF:SetPoint("CENTER", scene, "BOTTOMLEFT", x, sol)
    b.acteur:Poser(x, sol, taille, b.decalage)
    b.secoursF:ClearAllPoints()
    b.secoursF:SetPoint("BOTTOM", scene, "BOTTOMLEFT", x, sol)
    b.clic:ClearAllPoints()
    b.clic:SetPoint("BOTTOM", scene, "BOTTOMLEFT", x, sol)
    b.nom:ClearAllPoints()
    b.nom:SetPoint("BOTTOM", scene, "BOTTOMLEFT", x, math.max(3, sol - 26))
end

-- à une ou deux, elles se promènent dans l'enclos
local function NouveauBut(b)
    -- seule : grande balade, aussi vers le fond ; à deux : on se gêne moins
    local gauche, droite, loin = -55, 80, 24
    if not b.seule then gauche, droite, loin = -34, 34, 8 end
    local but
    for _ = 1, 6 do -- un vrai déplacement, pas un piétinement
        but = b.x0 + math.random(gauche, droite)
        if math.abs(but - b.x) >= (b.seule and 45 or 22) then break end
    end
    b.departX, b.departSol, b.but = b.x, b.sol, but
    b.butSol = b.sol0 + math.random(-6, loin)
end

local function Flaner(dt)
    for _, b in ipairs(betes) do
        if b.cle and b.flaneuse then
            local reste = b.vise - b.angle
            if reste ~= 0 then
                local tour = 4 * dt
                b.angle = math.abs(reste) <= tour and b.vise or b.angle + (reste > 0 and tour or -tour)
                b.acteur:Tourner(b.angle)
            end
            if b.pause > 0 then
                b.pause = b.pause - dt
                if b.pause <= 0 then
                    NouveauBut(b)
                    b.vise = b.but > b.x and 1.3 or -1.3
                    b.acteur:Marche(true)
                end
            elseif b.angle == b.vise then
                local pas = 19 * dt
                if math.abs(b.but - b.x) <= pas then
                    if b.but ~= b.x then
                        b.x = b.but
                        b.acteur:Marche(false)
                        b.vise = b.repos
                    end
                    b.pause = 1.5 + math.random() * 3.5
                else
                    b.x = b.x + (b.but > b.x and pas or -pas)
                end
                -- la profondeur suit l'avancée ; plus loin, plus petite
                local chemin = b.but - b.departX
                local part = chemin ~= 0 and (b.x - b.departX) / chemin or 1
                b.sol = b.departSol + (b.butSol - b.departSol) * part
                b.taille = b.taille0 * (1 - (b.sol - b.sol0) * 0.004)
                Placer(b)
            end
        end
    end
end

local serie = 0
local function Scene(presents, enc_cle)
    serie = serie + 1
    local n = #presents
    local dispo = PLACES[n] or RANGEES
    for i = 1, 8 do
        local b, e, pl = betes[i], presents[i], dispo[i]
        local oui = e ~= nil and pl ~= nil
        b.cle = oui and e.nom or nil
        b.ombreF:SetShown(oui)
        b.acteur:Montrer(oui)
        b.secoursF:Hide()
        b.clic:SetShown(oui)
        b.nom:SetShown(oui)
        if oui then
            local x, sol, taille = pl[1] * LARG, pl[2], pl[3]
            local slug = MHH_SLUGS_SPRITES and MHH_SLUGS_SPRITES[e.nom]
            local d = slug and MHH_DISPLAYS and MHH_DISPLAYS[slug]
            local ech = math.max(0.8, math.min(1.25, (d and d.echelle) or 1))
            local dy, mult, rot = Reglage(e.nom)
            taille = math.floor(taille * ech * mult)
            x = math.max(taille * 0.5, math.min(LARG - taille * 0.5, x))
            local niveau = sol < 60 and 4 or 2
            b.ombreF:SetSize(taille, taille * 0.30)
            local o = Teinter(b.ombre, enc_cle, 0.95)
            Teinter(b.noyau, enc_cle, 1.08)
            b.ombre:SetSize(taille * 1.05, taille * 0.24)
            b.ombre:ClearAllPoints()
            b.ombre:SetPoint("CENTER", b.ombreF, "CENTER", o.cote * taille * 0.09, 0)
            b.noyau:SetSize(taille * 0.58, taille * 0.13)
            b.ombreF:SetFrameLevel(BASE + niveau - 1)
            b.acteur:Niveau(BASE + niveau)
            b.x0, b.x, b.but, b.sol, b.taille, b.decalage = x, x, x, sol, taille, dy * taille
            b.sol0, b.butSol, b.departSol, b.departX = sol, sol, sol, x
            b.taille0, b.seule = taille, n == 1
            -- seule, elle regarde vers la droite ; à plusieurs, vers le centre
            b.repos = ((n == 1 or pl[1] <= 0.5) and 0.6 or -0.6) + rot
            b.angle, b.vise = b.repos, b.repos
            b.flaneuse, b.pause = n <= 2, i * 1.5
            b.acteur:Tourner(b.repos)
            b.acteur:Charger(d and d.npc, d and d.disp)
            b.secoursF:SetSize(taille, taille)
            b.secoursF:SetFrameLevel(BASE + niveau)
            b.secours:SetTexture(MHH_VignetteSpecimen(e.nom))
            b.secours:SetSize(taille * 0.6, taille * 0.6)
            b.clic:SetSize(taille * 0.7, taille * 0.8)
            local nom = MHH_NomAffiche(e.nom)
            b.nom.texte:SetText(MHH_TronquerTexte and MHH_TronquerTexte(nom, 16) or nom)
            b.nom:SetWidth(math.min(104, (b.nom.texte:GetStringWidth() or 70) + 16))
            b.nom:Actif(e.nom == selection)
            Placer(b)
        end
    end
    -- modèle absent du cache : on montre l'emblème à la place
    local courante = serie
    if C_Timer and C_Timer.After then
        C_Timer.After(2.5, function()
            if courante ~= serie then return end
            for _, b in ipairs(betes) do
                if b.cle and not b.acteur:Visible() then b.secoursF:Show() end
            end
        end)
    end
end

Rafraichir = function(sansScene)
    if not MHH_DB then return end
    MHH_DB.menagerie = MHH_DB.menagerie or {}
    local total = 0
    for i, enc in ipairs(MHH_ENCLOS) do
        local nb = #Pensionnaires(enc.cle)
        total = total + nb
        -- première ouverture : on montre un biome occupé
        if not biomeChoisi and nb > 0 then biome, biomeChoisi = i, true end
    end
    for i, enc in ipairs(MHH_ENCLOS) do
        local cap = (MHH_CAPACITE_ENCLOS and MHH_CAPACITE_ENCLOS[enc.cle]) or 8
        onglets[i].texte:SetText((NOM_BIOME[enc.cle] or enc.cle) .. "  " .. #Pensionnaires(enc.cle) .. "/" .. cap)
        onglets[i]:Actif(i == biome)
    end
    local enc = MHH_ENCLOS[biome]
    local liste = Pensionnaires(enc.cle)
    local presents, dedans = {}, false
    for _, e in ipairs(liste) do
        if not e.m.expedition then presents[#presents + 1] = e end
        if e.nom == selection then dedans = true end
    end
    if not dedans then selection = liste[1] and liste[1].nom or nil end

    decor:SetTexture(T .. "Menagerie\\biome_" .. enc.cle .. ".tga")
    MajCamp(enc.cle)
    MHH_LumiereBiome(enc.cle)
    PlacerGaz()
    MHH_NbBetes = #presents
    if MHH_VieBiome then pcall(MHH_VieBiome, enc.cle) end
    Teinter(go, enc.cle)
    Scene(presents, enc.cle)
    Fiche()
    reserves.texte:SetText("Viandes " .. (MHH_DB.viande or 0) .. "   Miel " .. (MHH_DB.miel or 0))
    if #liste == 0 then
        vide:SetText("Aucune bête ici pour l'instant. Chasse un spécimen de ce biome pour le ramener.")
    elseif #presents == 0 then
        vide:SetText("Tout le monde est en expédition.")
    else
        vide:SetText("")
    end
    -- enclos vide : décor éteint, message encadré, pas de régisseur
    local occupe = #presents > 0
    if MHH_AmenagerScene then MHH_AmenagerScene(enc.cle) end
    videFond:SetShown(not occupe)
    local v = occupe and 1 or 0.62
    for _, t in ipairs({ decor, camp }) do
        pcall(t.SetDesaturation, t, occupe and 0 or 0.65)
        t:SetVertexColor(v, v, v, 1)
    end
    gaz:Montrer(occupe)
    gazOmbre:SetShown(occupe)
    gazClic:SetShown(occupe)
    if occupe then gaz:Charger(3391) end
    local cap = (MHH_CAPACITE_ENCLOS and MHH_CAPACITE_ENCLOS[enc.cle]) or 8
    for i = 1, 8 do
        local p, e = places[i], liste[i]
        p:SetShown(i <= cap)
        p.cle = e and e.nom or nil
        p.icone:SetShown(e ~= nil)
        p.plus:SetText(e and "" or "+")
        p.disque:SetAlpha(e and 1 or 0.55)
        if e then
            p.icone:SetTexture(MHH_VignetteSpecimen(e.nom))
            p.icone:SetAlpha(e.m.expedition and 0.4 or 1)
        end
        if e and e.nom == selection then p.anneau:SetVertexColor(1, 0.80, 0.28, 1)
        else p.anneau:SetVertexColor(0.55, 0.38, 0.22, 1) end
    end
end

V:SetScript("OnShow", function() Rafraichir() end)
-- l'état (faim, expédition) avance tout seul
local cumul = 0
V:SetScript("OnUpdate", function(_, dt)
    MHH_SuivreActeurs(dt)
    Flaner(math.min(dt, 0.1))
    cumul = cumul + dt
    if cumul > 2 then
        cumul = 0
        local ok = pcall(Fiche)
        if not ok then cumul = -30 end
    end
end)

MHH_SceneBiome, MHH_SceneNiveau = scene, BASE
-- le Ranch est remplacé par le campement : on retire son bouton
-- (son code reste, l'enclos s'en sert pour nourrir et expédier)
if MHH_boutonRanch then
    MHH_boutonRanch:Hide()
    MHH_boutonEnclos:ClearAllPoints()
    MHH_boutonEnclos:SetPoint("TOPLEFT", page, "TOPLEFT", 480, -47)
end
MHH_ModeMenagerie("enclos")
