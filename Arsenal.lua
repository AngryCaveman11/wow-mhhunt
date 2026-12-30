-- MHHunt — Arsenal de chasse : la maîtrise de chaque arme (page Guilde)
local DOSSIER = "Interface\\AddOns\\MHHunt\\Textures\\Weapons\\"
local UI = "Interface\\AddOns\\MHHunt\\Textures\\UI\\"

local ICONES = {
    ["Dagues"] = "dague", ["Epées"] = "epee", ["Epées à deux mains"] = "epee2m",
    ["Masses"] = "masse", ["Masses à deux mains"] = "masse2m",
    ["Haches"] = "hache", ["Haches à deux mains"] = "hache2m",
    ["Armes de pugilat"] = "poing", ["Armes d'hast"] = "hast", ["Arcs"] = "arc",
    ["Arbalètes"] = "arbalete", ["Bâtons"] = "baton",
    ["Baguettes"] = "baguette", ["Armes à feu"] = "fusil",
}
local NOMS = {
    ["Dagues"] = { "Dagues", "Daggers" },
    ["Epées"] = { "Épées", "Swords" },
    ["Epées à deux mains"] = { "Épées à deux mains", "Two-handed swords" },
    ["Masses"] = { "Masses", "Maces" },
    ["Masses à deux mains"] = { "Masses à deux mains", "Two-handed maces" },
    ["Haches"] = { "Haches", "Axes" },
    ["Haches à deux mains"] = { "Haches à deux mains", "Two-handed axes" },
    ["Armes de pugilat"] = { "Armes de pugilat", "Fist weapons" },
    ["Armes d'hast"] = { "Armes d'hast", "Polearms" },
    ["Arcs"] = { "Arcs", "Bows" },
    ["Arbalètes"] = { "Arbalètes", "Crossbows" },
    ["Bâtons"] = { "Bâtons", "Staves" },
    ["Baguettes"] = { "Baguettes", "Wands" },
    ["Armes à feu"] = { "Armes à feu", "Guns" },
}
-- paliers de maîtrise : nombre de prises, titre, couleur (rareté)
local PALIERS = {
    { 0,  "Jamais maniée", "Never wielded", { 0.62, 0.57, 0.48 } },
    { 1,  "Novice", "Novice", { 0.84, 0.79, 0.66 } },
    { 5,  "Initié", "Initiate", { 0.50, 0.84, 0.38 } },
    { 15, "Adepte", "Adept", { 0.35, 0.67, 1.00 } },
    { 30, "Expert", "Expert", { 0.75, 0.50, 0.96 } },
    { 60, "Maître", "Master", { 1.00, 0.61, 0.20 } },
}

local function Anglais()
    return LaChasseDB and LaChasseDB.config and LaChasseDB.config.langue == "en"
end
local function T(fr, en) return Anglais() and en or fr end

local function Palier(n)
    local i = 1
    for k, p in ipairs(PALIERS) do if n >= p[1] then i = k end end
    return i
end

local page = MHH_armesBtn and MHH_armesBtn:GetParent()
if not page then return end

local panneau = CreateFrame("Frame", "MHH_Arsenal", page)
panneau:SetPoint("TOPLEFT", page, "TOPLEFT", 44, -42)
panneau:SetSize(552, 314)
panneau:EnableMouse(true)
panneau:Hide()

local function Aplat(parent, couche, r, v, b, a)
    local t = parent:CreateTexture(nil, couche)
    t:SetTexture("Interface\\Buttons\\WHITE8X8")
    t:SetVertexColor(r, v, b, a or 1)
    return t
end
local function Texte(parent, taille)
    local t = parent:CreateFontString(nil, "OVERLAY", "MHHFontHighlight")
    pcall(function() MHH_Police(t, taille) end)
    t:SetShadowColor(0, 0, 0, 0.7)
    t:SetShadowOffset(1, -1)
    return t
end

local fond = Aplat(panneau, "BACKGROUND", 0.23, 0.165, 0.10, 1)
fond:SetAllPoints(panneau)
for _, y in ipairs({ -2, -32, -311 }) do
    local filet = Aplat(panneau, "BORDER", 0.72, 0.55, 0.24, 0.9)
    filet:SetPoint("TOPLEFT", panneau, "TOPLEFT", 2, y)
    filet:SetSize(548, 1)
end
local titre = Texte(panneau, 18)
titre:SetPoint("CENTER", panneau, "TOP", 0, -17)
local total = Texte(panneau, 12)
total:SetPoint("LEFT", panneau, "TOPLEFT", 12, -17)

local retour = CreateFrame("Button", nil, panneau)
retour:SetSize(80, 22)
retour:SetPoint("RIGHT", panneau, "TOPRIGHT", -6, -17)
retour:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
local retourTxt = Texte(retour, 13)
retourTxt:SetPoint("CENTER")
retour:SetScript("OnClick", function() panneau:Hide() end)

local forge = CreateFrame("Button", nil, panneau)
forge:SetSize(70, 22)
forge:SetPoint("RIGHT", retour, "LEFT", -4, 0)
forge:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
local forgeTxt = Texte(forge, 13)
forgeTxt:SetPoint("CENTER")
forgeTxt:SetText("|cffe9ddc0Forge|r")
forge:SetScript("OnClick", function()
    if MHH_OuvrirForge then panneau:Hide() MHH_OuvrirForge() end
end)

local cartes = {}
local function Carte(i)
    if cartes[i] then return cartes[i] end
    local c = CreateFrame("Frame", nil, panneau)
    c:EnableMouse(true)
    c.fond = Aplat(c, "BACKGROUND", 0.31, 0.23, 0.14, 1)
    c.fond:SetAllPoints(c)
    c.trait = Aplat(c, "BORDER", 1, 1, 1, 1)
    c.trait:SetPoint("TOPLEFT", c, "TOPLEFT", 0, 0)
    c.tuile = c:CreateTexture(nil, "BORDER")
    c.tuile:SetTexture(DOSSIER .. "arm_tuile.tga")
    c.bord = c:CreateTexture(nil, "ARTWORK")
    c.bord:SetTexture(DOSSIER .. "arm_bord.tga")
    c.icone = c:CreateTexture(nil, "OVERLAY")
    c.nom = Texte(c, 13)
    c.grade = Texte(c, 11)
    c.nombre = Texte(c, 11)
    c.piste = Aplat(c, "BORDER", 0.16, 0.11, 0.065, 1)
    c.jauge = Aplat(c, "ARTWORK", 1, 1, 1, 1)
    c:SetScript("OnEnter", function(self)
        if not GameTooltip then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText("|cffffd100" .. self.libelle .. "|r")
        GameTooltip:AddLine(self.aide, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    c:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    cartes[i] = c
    return c
end

-- les armes de la classe, plus celles déjà utilisées pour une prise
local function Liste()
    local pris = (LaChasseDB and LaChasseDB.armes) or {}
    local classe
    pcall(function()
        local _, jeton = UnitClass("player")
        classe = MHH_ARMES_PAR_CLASSE[(jeton or ""):upper()]
    end)
    local liste, vu = {}, {}
    local function Ajouter(t)
        if ICONES[t] and not vu[t] then
            vu[t] = true
            liste[#liste + 1] = { type = t, n = tonumber(pris[t]) or 0, rang = #liste }
        end
    end
    for _, t in ipairs(classe or MHH_TYPES_ARMES or {}) do Ajouter(t) end
    for t, n in pairs(pris) do if (tonumber(n) or 0) > 0 then Ajouter(t) end end
    table.sort(liste, function(a, b)
        if a.n ~= b.n then return a.n > b.n end
        return a.rang < b.rang
    end)
    return liste
end

local function Peindre()
    -- nettoie d'anciennes entrées parasites de la base avant de lire
    if MHH_RaffraichirArmesHistogramme then pcall(MHH_RaffraichirArmesHistogramme) end
    local liste = Liste()
    local lignes = math.max(1, math.ceil(#liste / 2))
    local pas = math.min(68, math.floor(272 / lignes))
    local h = pas - 3
    local cote = math.min(52, h - 4)
    local somme = 0
    for i, e in ipairs(liste) do
        local c = Carte(i)
        local col, lig = (i - 1) % 2, math.floor((i - 1) / 2)
        c:ClearAllPoints()
        c:SetPoint("TOPLEFT", panneau, "TOPLEFT", 8 + col * 270, -36 - lig * pas)
        c:SetSize(266, h)
        local ip = Palier(e.n)
        local p, suivant = PALIERS[ip], PALIERS[ip + 1]
        local coul = p[4]
        c.trait:SetVertexColor(coul[1], coul[2], coul[3], 1)
        c.trait:SetSize(3, h)
        for _, t in ipairs({ c.tuile, c.bord, c.icone }) do
            t:ClearAllPoints()
            t:SetPoint("CENTER", c, "LEFT", 8 + cote / 2, 0)
            t:SetSize(cote, cote)
        end
        c.icone:SetSize(cote * 0.86, cote * 0.86)
        c.icone:SetTexture(DOSSIER .. "arm_" .. ICONES[e.type] .. ".tga")
        c.icone:SetVertexColor(coul[1], coul[2], coul[3], 1)
        c.bord:SetVertexColor(coul[1], coul[2], coul[3], 1)
        -- finition forgée (Quete.lua) : teinte l'arme et son cadre
        local fini = MHH_Finition and MHH_Finition(e.type)
        if fini then
            c.icone:SetVertexColor(fini[1], fini[2], fini[3], 1)
            c.bord:SetVertexColor(fini[1], fini[2], fini[3], 1)
        end
        local x = cote + 18
        local haut = math.max(1, math.floor((h - 40) / 2))
        local large = 266 - x - 10
        local nom = NOMS[e.type][Anglais() and 2 or 1]
        c.nom:ClearAllPoints()
        c.nom:SetPoint("TOPLEFT", c, "TOPLEFT", x, -haut)
        c.nom:SetText("|cffe9ddc0" .. nom .. "|r")
        c.grade:ClearAllPoints()
        c.grade:SetPoint("TOPLEFT", c, "TOPLEFT", x, -(haut + 18))
        c.grade:SetText(T(p[2], p[3]))
        c.grade:SetTextColor(coul[1], coul[2], coul[3])
        c.nombre:ClearAllPoints()
        c.nombre:SetPoint("TOPRIGHT", c, "TOPRIGHT", -10, -(haut + 18))
        local mot = e.n > 1 and T("prises", "hunts") or T("prise", "hunt")
        c.nombre:SetText("|cffd7be8c" .. e.n .. " " .. mot .. "|r")
        c.piste:ClearAllPoints()
        c.piste:SetPoint("TOPLEFT", c, "TOPLEFT", x, -(haut + 35))
        c.piste:SetSize(large, 4)
        local part = 1
        if suivant then part = (e.n - p[1]) / (suivant[1] - p[1]) end
        c.jauge:ClearAllPoints()
        c.jauge:SetPoint("TOPLEFT", c, "TOPLEFT", x, -(haut + 35))
        c.jauge:SetSize(math.max(1, large * part), 4)
        c.jauge:SetVertexColor(coul[1], coul[2], coul[3], 1)
        c.jauge:SetShown(part > 0)
        c.libelle = nom
        if suivant then
            c.aide = T("Encore ", "") .. (suivant[1] - e.n) .. T(" prise(s) pour le rang « ", " more hunt(s) to reach “")
                .. T(suivant[2], suivant[3]) .. T(" ».", "”.")
        else
            c.aide = T("Maîtrise totale.", "Fully mastered.")
        end
        somme = somme + e.n
        c:Show()
    end
    for i = #liste + 1, #cartes do cartes[i]:Hide() end
    titre:SetText("|cffddbd7c" .. T("ARSENAL DE CHASSE", "HUNTING ARSENAL") .. "|r")
    total:SetText("|cffd7be8c" .. somme .. " " .. T("prise(s) à l'arme", "weapon hunt(s)") .. "|r")
    retourTxt:SetText("|cffe9ddc0" .. T("‹ Retour", "‹ Back") .. "|r")
end

local function Ouvrir()
    if panneau:IsShown() then panneau:Hide() return end
    panneau:SetFrameLevel(page:GetFrameLevel() + 60)
    Peindre()
    panneau:Show()
end

-- l'ancien histogramme laisse sa place
MHH_armesPan:Hide()
MHH_armesBtn:SetScript("OnClick", Ouvrir)
MHH_armesBtn:SetScript("OnEnter", function(self)
    if not GameTooltip then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText("|cffffd100" .. T("Arsenal de chasse", "Hunting arsenal") .. "|r")
    GameTooltip:Show()
end)
page:HookScript("OnHide", function() panneau:Hide() end)

-- bouton d'accès, à côté de « Changer le titre » sur la plaque du chasseur
local acces = CreateFrame("Button", nil, page, MHH_TEMPLATE_BACKDROP)
acces:SetSize(56, 18)
acces:SetPoint("TOPLEFT", page, "TOPLEFT", 232, -156)
pcall(function()
    acces:SetBackdrop({
        bgFile = MHH_CUIR or "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = false, edgeSize = 8,
        insets = { left = 2, right = 2, top = 2, bottom = 2 },
    })
    acces:SetBackdropColor(0.30, 0.22, 0.10, 0.75)
    acces:SetBackdropBorderColor(0.62, 0.48, 0.22, 0.9)
end)
acces:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
local accesTxt = acces:CreateFontString(nil, "OVERLAY", "MHHFontHighlightSmall")
accesTxt:SetPoint("CENTER")
accesTxt:SetShadowColor(0, 0, 0, 0.7)
accesTxt:SetShadowOffset(1, -1)
accesTxt:SetText("|cffddbd7cArsenal|r")
acces:SetScript("OnClick", Ouvrir)

-- la forge, juste à côté
local atelier = CreateFrame("Button", nil, page, MHH_TEMPLATE_BACKDROP)
atelier:SetSize(46, 18)
atelier:SetPoint("TOPLEFT", page, "TOPLEFT", 292, -156)
pcall(function()
    atelier:SetBackdrop({
        bgFile = MHH_CUIR or "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = false, edgeSize = 8,
        insets = { left = 2, right = 2, top = 2, bottom = 2 },
    })
    atelier:SetBackdropColor(0.30, 0.22, 0.10, 0.75)
    atelier:SetBackdropBorderColor(0.62, 0.48, 0.22, 0.9)
end)
atelier:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
local atelierTxt = atelier:CreateFontString(nil, "OVERLAY", "MHHFontHighlightSmall")
atelierTxt:SetPoint("CENTER")
atelierTxt:SetShadowColor(0, 0, 0, 0.7)
atelierTxt:SetShadowOffset(1, -1)
atelierTxt:SetText("|cffddbd7cForge|r")
atelier:SetScript("OnClick", function()
    if MHH_OuvrirForge then MHH_OuvrirForge() end
end)
