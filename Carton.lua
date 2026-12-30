-- MHHunt — Carton.lua : charger APRÈS mhhunt.lua
-- Première rencontre avec une bête : bandes noires, surnom et nom en grand,
-- à la manière des présentations de monstres.
local L = MHH_L or function(s) return s end
local UI = "Interface\\AddOns\\MHHunt\\Textures\\UI\\"
local DUREE = 4.6

local SURNOMS = {
    Bete = { "Croc du crépuscule", "Fléau des sentiers", "Ombre affamée", "Terreur des fourrés", "Seigneur des terriers" },
    Humanoide = { "Lame des grands chemins", "Fléau des bivouacs", "Maître des embuscades", "Terreur des caravanes" },
    ["Mort-vivant"] = { "Murmure des tombes", "Veilleur sans repos", "Fléau des cryptes", "Souffle froid" },
    ["Élémentaire"] = { "Colère des éléments", "Cœur de tempête", "Fureur vivante", "Éclat indompté" },
    Draconien = { "Aile de cendre", "Souffle ancien", "Écaille souveraine", "Fléau du ciel" },
    ["Démon"] = { "Écho du Néant", "Braise maudite", "Fléau cornu", "Ombre ardente" },
    ["Géant"] = { "Pas de tonnerre", "Colosse des collines", "Briseur de rocs", "Ombre immense" },
    autre = { "Gibier de légende", "Proie insaisissable", "Ombre des terres sauvages", "Fléau sans nom" },
}
-- le type de créature arrive dans la langue du client
local TYPES = { ["Bête"] = "Bete", Beast = "Bete", ["Humanoïde"] = "Humanoide", Humanoid = "Humanoide",
    ["Mort-vivant"] = "Mort-vivant", Undead = "Mort-vivant", ["Élémentaire"] = "Élémentaire",
    Elemental = "Élémentaire", Draconien = "Draconien", Dragonkin = "Draconien", ["Démon"] = "Démon",
    Demon = "Démon", ["Géant"] = "Géant", Giant = "Géant" }

local function Surnom(nom, genre)
    local liste = SURNOMS[TYPES[genre or ""] or "autre"] or SURNOMS.autre
    local h = 0
    for i = 1, #(nom or "") do h = (h * 31 + nom:byte(i)) % 100003 end
    return L(liste[h % #liste + 1]) -- toujours le même pour une même bête
end

local C
local function Construire()
    C = CreateFrame("Frame", nil, UIParent)
    C:SetAllPoints(UIParent)
    C:SetFrameStrata("HIGH")
    C:Hide()
    -- les bandes passent sous les barres d'action : on garde la main
    local fond = CreateFrame("Frame", nil, UIParent)
    fond:SetAllPoints(UIParent)
    fond:SetFrameStrata("BACKGROUND")
    fond:Hide()
    C.fond = fond
    local function Bande(point)
        local t = fond:CreateTexture(nil, "BACKGROUND")
        t:SetColorTexture(0, 0, 0, 1)
        t:SetPoint(point .. "LEFT")
        t:SetPoint(point .. "RIGHT")
        t:SetHeight(1)
        return t
    end
    C.haut, C.bas = Bande("TOP"), Bande("BOTTOM")
    local function Ligne(taille, famille, drapeaux)
        local t = C:CreateFontString(nil, "OVERLAY", "MHHFontHighlight")
        pcall(function() MHH_Police(t, taille, drapeaux or "OUTLINE", famille) end)
        t:SetShadowColor(0, 0, 0, 1)
        t:SetShadowOffset(2, -2)
        return t
    end
    C.ombre = C:CreateTexture(nil, "ARTWORK")
    C.ombre:SetTexture("Interface\\AddOns\\MHHunt\\Textures\\Carte\\halo.tga")
    C.ombre:SetVertexColor(0, 0, 0)
    C.ombre:SetSize(760, 230)
    C.ombre:SetPoint("CENTER", C, "CENTER", 0, -150)
    C.surnom = Ligne(20, "titre")
    C.surnom:SetTextColor(0.93, 0.78, 0.42)
    C.nom = Ligne(44, "titre", "THICKOUTLINE")
    C.nom:SetTextColor(0.99, 0.95, 0.85)
    C.filet = C:CreateTexture(nil, "OVERLAY")
    C.filet:SetColorTexture(0.86, 0.66, 0.30, 1)
    C.filet:SetHeight(2)
    C.sous = Ligne(15)
    C.sous:SetTextColor(0.85, 0.78, 0.62)

    local age = 0
    local function Part(debut, duree)
        local k = math.max(0, math.min(1, (age - debut) / duree))
        return 1 - (1 - k) * (1 - k) * (1 - k)
    end
    C.peindre = function()
        local entree, sortie = Part(0, 0.45), Part(DUREE - 0.6, 0.6)
        local h = math.max(1, 78 * entree * (1 - sortie))
        C.haut:SetHeight(h)
        C.bas:SetHeight(h)
        local nom, surnom = Part(0.45, 0.45), Part(0.95, 0.6)
        C.ombre:SetAlpha(0.75 * nom)
        C.nom:SetAlpha(nom)
        C.nom:SetPoint("CENTER", C, "CENTER", 60 * (1 - nom), -150)
        C.surnom:SetAlpha(surnom)
        C.surnom:SetPoint("CENTER", C, "CENTER", 0, -114 + 12 * (1 - surnom))
        C.filet:SetPoint("CENTER", C, "CENTER", 0, -178)
        C.filet:SetWidth(math.max(1, 360 * Part(0.8, 0.7)))
        C.sous:SetAlpha(Part(1.4, 0.6))
        C.sous:SetPoint("CENTER", C, "CENTER", 0, -196)
        C:SetAlpha(1 - sortie)
    end
    C:SetScript("OnUpdate", function(_, dt)
        age = age + math.min(dt or 0, 0.05)
        C.peindre()
        if age >= DUREE then
            C:Hide()
            C.fond:Hide()
        end
    end)
    C.jouer = function()
        age = 0
        C.peindre()
        C.fond:Show()
        C:Show()
    end
end

function MHH_CartonVisible() return C and C:IsShown() or false end

function MHH_Carton(nom, genre, zone, niveau)
    if not nom then return end
    if not C then Construire() end
    local affiche = (MHH_NomAffiche and MHH_NomAffiche(nom)) or nom
    C.surnom:SetText("«  " .. Surnom(nom, genre) .. "  »")
    C.nom:SetText(affiche)
    local sous = zone or ""
    if niveau and niveau > 0 then
        sous = sous .. (sous ~= "" and "  ·  " or "") .. L("niveau ") .. niveau
    end
    C.sous:SetText(sous)
    C.jouer()
end

SLASH_MHCARTON1 = "/mhcarton"
SlashCmdList.MHCARTON = function(arg)
    arg = (arg or ""):lower()
    local d = MHH_DB
    local function Dire(m) DEFAULT_CHAT_FRAME:AddMessage("|cffffd100[MH Hunt]|r " .. m) end
    if arg:match("off") and d then
        d.config.carton = false
        Dire(L("Carton d'apparition désactivé (/mhcarton on pour le remettre)."))
    elseif arg:match("on") and d then
        d.config.carton = true
        Dire(L("Carton d'apparition activé."))
    else
        MHH_Carton("Marcus Bel", "Humanoïde", "Les Tarides", 19)
    end
end

-- ===== Les trois cœurs, sous le chrono de chasse =====
if MHH_chronoMini then
    local rang = CreateFrame("Frame", nil, MHH_chronoMini)
    rang:SetSize(66, 20)
    rang:SetPoint("TOP", MHH_chronoMini, "BOTTOM", 0, -1)
    local coeurs = {}
    for i = 1, 3 do
        coeurs[i] = rang:CreateTexture(nil, "OVERLAY")
        coeurs[i]:SetSize(20, 20)
        coeurs[i]:SetPoint("LEFT", rang, "LEFT", (i - 1) * 23, 0)
    end
    local vu
    local function Peindre()
        local actif = not (MHH_DB and MHH_DB.config and MHH_DB.config.troisChances == false)
        local n = actif and (MHH_Vies or 3) or 0
        if n == vu then return end
        vu = n
        for i = 1, 3 do
            coeurs[i]:SetTexture(UI .. (i <= n and "coeur_plein" or "coeur_vide") .. ".tga")
            coeurs[i]:SetShown(actif)
        end
    end
    rang:SetScript("OnShow", function() vu = nil; Peindre() end)
    rang:SetScript("OnUpdate", Peindre)
    Peindre()
end
