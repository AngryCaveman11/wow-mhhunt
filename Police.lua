-- MHHunt — Police.lua : charger AVANT les autres modules
-- Une seule police pour tout l'addon, modifiable en jeu : /mhhpolice
local F = "Interface\\AddOns\\MHHunt\\Fonts\\"
local DEFAUT = "Fonts\\FRIZQT__.TTF"

-- { fichier, facteur de taille } pour les titres et pour le texte
local STYLES = {
    mh        = { titre = { F .. "MHHSans-Bold.ttf", 0.97 },
                  texte = { F .. "MHHSans-SemiBold.ttf", 0.98 } },
    guilde    = { titre = { F .. "Cardo-Bold.ttf", 1.08 },
                  texte = { F .. "CrimsonText-SemiBold.ttf", 1.12 } },
    morpheus  = { titre = { "Fonts\\MORPHEUS.TTF", 1.12 },
                  texte = { F .. "MHHSans-SemiBold.ttf", 0.98 } },
    classique = { titre = { DEFAUT, 1 }, texte = { DEFAUT, 1 } },
}

-- Les polices latines n'ont pas les caractères cyrilliques ou asiatiques
local AUTRES = { ruRU = true, koKR = true, zhCN = true, zhTW = true }
local langue = GetLocale and GetLocale()

local style = "mh"
local textes = setmetatable({}, { __mode = "k" }) -- textes à police directe
local modeles = {}                               -- nos objets de police
local dispo = {}

-- Un fichier ajouté sans relancer le jeu ne se charge pas : on le teste
local essais = 0
local function Charge(chemin)
    if dispo[chemin] == nil then
        essais = essais + 1
        local sonde = CreateFont("MHHSonde" .. essais)
        pcall(sonde.SetFont, sonde, chemin, 12, "")
        local lu = sonde:GetFont()
        dispo[chemin] = (lu ~= nil and lu:lower():find(chemin:match("[^\\]+$"):lower(), 1, true) ~= nil)
    end
    return dispo[chemin]
end

local function Choix(genre)
    if AUTRES[langue] then return nil, 1 end
    local c = STYLES[style][genre]
    if Charge(c[1]) then return c[1], c[2] end
    return DEFAUT, 1
end

local function Poser(cible, info)
    local fichier, facteur = Choix(info.genre)
    if fichier then cible:SetFont(fichier, info.taille * facteur, info.drapeaux) end
end

-- Remplace SetFont sur un texte de l'addon
function MHH_Police(fs, taille, drapeaux, genre)
    local info = { taille = taille, drapeaux = drapeaux or "",
        genre = genre or (taille >= 13 and "titre" or "texte") }
    textes[fs] = info
    if AUTRES[langue] then
        fs:SetFont(DEFAUT, taille, info.drapeaux)
    else
        Poser(fs, info)
    end
end

-- Copies des polices du jeu : couleurs et ombres identiques
for _, nom in ipairs({ "Normal", "NormalSmall", "NormalLarge", "NormalHuge",
    "Highlight", "HighlightSmall", "DisableSmall", "YellowSmall" }) do
    local origine = _G["GameFont" .. nom]
    local objet = CreateFont("MHHFont" .. nom)
    if origine then
        objet:CopyFontObject(origine)
        local _, taille, drapeaux = origine:GetFont()
        modeles[objet] = { taille = taille or 12, drapeaux = drapeaux or "",
            genre = (nom:find("Large") or nom:find("Huge")) and "titre" or "texte" }
        Poser(objet, modeles[objet])
    end
end

local function Appliquer(nouveau)
    style = STYLES[nouveau] and nouveau or "mh"
    for objet, info in pairs(modeles) do Poser(objet, info) end
    for fs, info in pairs(textes) do Poser(fs, info) end
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function()
    Appliquer(MHH_DB and MHH_DB.stylePolice)
end)

SLASH_MHHPOLICE1 = "/mhhpolice"
SlashCmdList.MHHPOLICE = function(arg)
    arg = (arg or ""):lower():match("^%s*(.-)%s*$")
    local function Dire(m) DEFAULT_CHAT_FRAME:AddMessage("|cffffd100[MH Hunt]|r " .. m) end
    if not STYLES[arg] then
        Dire("police actuelle : " .. style .. ". Choix : /mhhpolice mh, guilde, morpheus ou classique")
        return
    end
    if MHH_DB then MHH_DB.stylePolice = arg end
    Appliquer(arg)
    local f = Choix("texte")
    if f == DEFAUT and arg ~= "classique" then
        Dire("police introuvable : ferme complètement le jeu puis relance-le.")
    else
        Dire("police : " .. arg)
    end
end
