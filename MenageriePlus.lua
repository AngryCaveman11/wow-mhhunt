-- ================================================================
-- MHHunt — MenageriePlus.lua : fiche 3D, liens d'affinité, gâterie
-- au miel et expéditions. Charger APRÈS Menagerie.lua.
-- ================================================================
local DUREE_EXPE = 4 * 3600
local MAX_EXPE = 2
local SEUIL_EXPE = 60
local DELAI_REPAS, DELAI_MIEL = 8 * 3600, 20 * 3600

local function Dire(msg)
    DEFAULT_CHAT_FRAME:AddMessage("|cffffd100[MH Hunt]|r " .. msg)
end
local function Pensionnaire(nom)
    return nom and MHH_DB and MHH_DB.menagerie and MHH_DB.menagerie[nom]
end
local function Palier(v)
    if v >= 100 then return "Dévoué", 1, 0.53, 0
    elseif v >= 60 then return "Attaché", 1, 0.82, 0
    elseif v >= 25 then return "Apprivoisé", 0.65, 0.55, 0.33
    end
    return "Méfiant", 0.6, 0.45, 0.3
end
local function Duree(s)
    return string.format("%d h %02d", math.floor(s / 3600), math.floor(s % 3600 / 60))
end

-- ---------------- cadre ----------------
local c = CreateFrame("Frame", "MHH_CartePension", MHH_enclosMenagerie, MHH_TEMPLATE_BACKDROP)
c:SetSize(230, 250)
c:SetPoint("TOPLEFT", MHH_enclosMenagerie, "TOPLEFT", 8, -8)
c:SetFrameLevel(70)
c:EnableMouse(true)
c:Hide()
c:SetBackdrop({
    bgFile = "Interface\\Buttons\\WHITE8X8",
    edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Gold-Border",
    edgeSize = 16, insets = { left = 4, right = 4, top = 4, bottom = 4 },
})
c:SetBackdropColor(0.07, 0.05, 0.03, 0.96)

local function Texte(taille, y, r, g, b)
    local t = c:CreateFontString(nil, "OVERLAY")
    MHH_Police(t, taille)
    t:SetPoint("TOP", c, "TOP", 0, y)
    t:SetWidth(210)
    t:SetTextColor(r, g, b)
    return t
end
local titre = Texte(13, -10, 1, 0.82, 0.4)
local infos = Texte(10, -27, 0.8, 0.74, 0.55)

local socle = c:CreateTexture(nil, "ARTWORK")
socle:SetPoint("TOP", 0, -42)
socle:SetSize(206, 104)
socle:SetColorTexture(0.20, 0.15, 0.08, 0.9)

local modele = CreateFrame("PlayerModel", nil, c)
modele:SetPoint("TOPLEFT", socle, "TOPLEFT", 2, -2)
modele:SetPoint("BOTTOMRIGHT", socle, "BOTTOMRIGHT", -2, 2)

local palierTxt = Texte(10, -151, 1, 0.82, 0)
local fond = c:CreateTexture(nil, "ARTWORK")
fond:SetPoint("TOPLEFT", 15, -166)
fond:SetSize(200, 8)
fond:SetColorTexture(0, 0, 0, 0.8)
local jauge = c:CreateTexture(nil, "OVERLAY")
jauge:SetPoint("TOPLEFT", fond, "TOPLEFT")
jauge:SetHeight(8)
for _, seuil in ipairs({ 25, 60 }) do -- crans des paliers
    local cran = c:CreateTexture(nil, "OVERLAY", nil, 2)
    cran:SetPoint("TOPLEFT", fond, "TOPLEFT", seuil * 2, 0)
    cran:SetSize(1, 8)
    cran:SetColorTexture(1, 0.9, 0.6, 0.8)
end
local etatTxt = Texte(10, -179, 0.8, 0.74, 0.55)

local function Bouton(label, x, y)
    local b = CreateFrame("Button", nil, c, "UIPanelButtonTemplate")
    b:SetSize(100, 20)
    b:SetPoint("BOTTOMLEFT", x, y)
    b:SetText(label)
    return b
end
local bNourrir = Bouton("Nourrir", 14, 34)
local bGater = Bouton("Gâter (miel)", 116, 34)
local bExpe = Bouton("Expédition", 14, 10)
local bRelacher = Bouton("Relâcher", 116, 10)
local fermer = CreateFrame("Button", nil, c, "UIPanelCloseButton")
fermer:SetSize(22, 22)
fermer:SetPoint("TOPRIGHT", 0, 0)

local courant
local function NbExpeditions()
    local n = 0
    for _, m in pairs(MHH_DB.menagerie) do
        if m.expedition then n = n + 1 end
    end
    return n
end

local function Maj()
    local m = Pensionnaire(courant)
    if not m then c:Hide() return end
    local v, t = Affinite(m), time()
    local lib, r, g, b = Palier(v)
    titre:SetText(MHH_NomAffiche(courant))
    local spec = MHH_SPECIMENS[courant]
    local niv = MHH_NIVEAUX[courant]
    infos:SetText((spec and spec.famille or "Bête") .. (niv and ("  ·  niv. " .. niv) or "")
        .. "  ·  repas : " .. (m.repas or 0))
    palierTxt:SetText(lib .. "  " .. math.floor(v) .. " / 100")
    palierTxt:SetTextColor(r, g, b)
    jauge:SetWidth(math.max(1, v * 2))
    jauge:SetColorTexture(r, g, b, 1)

    local attente = DELAI_REPAS - (t - (m.dernierRepas or 0))
    local dehors = m.expedition
    if dehors then
        local reste = dehors - t
        etatTxt:SetText(reste > 0 and ("En expédition : retour dans " .. Duree(reste))
            or "De retour, la gueule pleine !")
    elseif attente > 0 then
        etatTxt:SetText("Repu. Prochain repas utile dans " .. Duree(attente))
    else
        etatTxt:SetText("Il a faim et te regarde fixement.")
    end

    bNourrir:SetEnabled(not dehors and attente <= 0 and (MHH_DB.viande or 0) >= 1)
    bGater:SetEnabled(not dehors and t - (m.dernierMiel or 0) >= DELAI_MIEL
        and (MHH_DB.miel or 0) >= 1)
    if dehors then
        bExpe:SetText("Récupérer")
        bExpe:SetEnabled(dehors <= t)
    else
        bExpe:SetText(v >= SEUIL_EXPE and "Expédition" or "Expé. (60)")
        bExpe:SetEnabled(v >= SEUIL_EXPE and NbExpeditions() < MAX_EXPE)
    end
    bRelacher:SetEnabled(not dehors)
end

local function Rafraichir()
    Maj()
    if MHH_MajHudRanch then MHH_MajHudRanch() end
    RaffraichirMenagerie()
end

bNourrir:SetScript("OnClick", function()
    local m = Pensionnaire(courant)
    if not m or (MHH_DB.viande or 0) < 1 then return end
    MHH_DB.viande = MHH_DB.viande - 1
    MHH_Soigner(m, 4)
    m.nourri, m.dernierRepas, m.gate = time(), time(), time()
    m.repas = (m.repas or 0) + 1
    Rafraichir()
end)

bGater:SetScript("OnClick", function()
    local m = Pensionnaire(courant)
    if not m or (MHH_DB.miel or 0) < 1 then return end
    MHH_DB.miel = MHH_DB.miel - 1
    MHH_Soigner(m, 10)
    m.nourri, m.dernierMiel, m.gate = time(), time(), time()
    Dire(courant .. " se régale de miel (affinité +10).")
    Rafraichir()
end)

local function Gagner(cle, n)
    local max = CUISINE_INGREDIENTS[cle].max
    local avant = MHH_DB[cle] or 0
    MHH_DB[cle] = math.min(max, avant + n)
    return MHH_DB[cle] - avant
end

bExpe:SetScript("OnClick", function()
    local m = Pensionnaire(courant)
    if not m then return end
    if not m.expedition then
        m.expedition = time() + DUREE_EXPE
        Dire(courant .. " part fourrager (4 h).")
    elseif m.expedition <= time() then
        m.expedition = nil
        local viande = Gagner("viande", math.random(1, 2))
        local herbe = Gagner("herbe", math.random(100) <= 50 and 1 or 0)
        local miel = Gagner("miel", math.random(100) <= 15 and 1 or 0)
        MHH_Soigner(m, 2)
        Dire(courant .. " rapporte : " .. viande .. " viande, " .. herbe
            .. " herbe, " .. miel .. " miel.")
        if MHH_RetourExpedition then pcall(MHH_RetourExpedition, courant, m) end
    end
    Rafraichir()
end)

local arme
bRelacher:SetScript("OnClick", function()
    if not Pensionnaire(courant) then return end
    if not (arme and time() - arme < 3) then
        arme = time()
        bRelacher:SetText("Confirmer ?")
        return
    end
    MHH_DB.menagerie[courant] = nil
    local sp = MHH_spritesMenagerie[courant]
    if sp then
        if sp.f then sp.f:Hide() end
        if sp.ombre then sp.ombre:Hide() end
        MHH_spritesMenagerie[courant] = nil
    end
    Dire(courant .. " est relâché dans la nature.")
    if MHH_DebloquerSucces then MHH_DebloquerSucces("coeur_tendre") end
    c:Hide()
    Rafraichir()
end)

local angle, cumul = 0, 0
c:SetScript("OnUpdate", function(_, dt)
    angle = angle + dt * 0.6
    modele:SetFacing(angle)
    cumul = cumul + dt
    if cumul > 1 then cumul = 0 Maj() end
end)

-- Remplace l'ancienne petite fiche (clic sur la bête ou dans la liste)
function MHH_MajFichePensionnaire(nom)
    if not Pensionnaire(nom) then return end
    courant, arme = nom, nil
    bRelacher:SetText("Relâcher")
    MHH_fichePensionnaire:Hide()
    c:Show()
    local slug = MHH_SLUGS_SPRITES[nom]
    local d = slug and MHH_DISPLAYS[slug]
    modele:ClearModel()
    if d and d.npc then modele:SetCreature(d.npc) end
    Maj()
end

-- Pont vers MenagerieBiomes.lua : mêmes actions que la carte
function MHH_CartePour(nom)
    if not Pensionnaire(nom) then return nil end
    if courant ~= nom then
        courant, arme = nom, nil
        bRelacher:SetText("Relâcher")
    end
    Maj()
    return { nourrir = bNourrir, gater = bGater, expe = bExpe, relacher = bRelacher,
        etat = etatTxt, palier = palierTxt }
end

-- Les bêtes en expédition quittent l'enclos
local RaffraichirAvant = RaffraichirMenagerie
function RaffraichirMenagerie(...)
    RaffraichirAvant(...)
    for nom, sp in pairs(MHH_spritesMenagerie) do
        local m = Pensionnaire(nom)
        if m and m.expedition then
            if sp.f then sp.f:Hide() end
            if sp.ombre then sp.ombre:Hide() end
        end
    end
end
