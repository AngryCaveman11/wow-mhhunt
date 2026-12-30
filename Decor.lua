-- MHHunt — Decor.lua : charger AVANT mhhunt.lua
-- Habillage commun des pages du carnet : fond de guilde, bandeaux, cuir.
local UI = "Interface\\AddOns\\MHHunt\\Textures\\UI\\"

-- Grain de cuir : teinté par la couleur de fond des cartes et boutons
MHH_CUIR = UI .. "cuir.tga"

-- Fond d'une page. L'image est posée sur la page elle-même pour rester
-- SOUS tous les textes, y compris ceux qui ne sont pas dans l'encart.
-- theme : croquis propres à l'onglet (Textures/UI/page_<theme>.tga)
-- bordure de page : montants de bois cerclés de bronze et ferrures d'angle
function MHH_BordPage(encart)
    local c = CreateFrame("Frame", nil, encart)
    c:SetAllPoints(encart)
    c:SetFrameLevel(encart:GetFrameLevel() + 15)
    local w, h = encart:GetWidth(), encart:GetHeight()
    if not w or w < 10 then w, h = 552, 336 end
    local function Piece(fichier, lw, lh, point, x, y, niveau)
        local t = c:CreateTexture(nil, "ARTWORK", nil, niveau or 0)
        t:SetTexture(UI .. fichier .. ".tga", "REPEAT", "REPEAT")
        t:SetSize(lw, lh)
        t:SetPoint(point, encart, point, x, y)
        return t
    end
    local lx, ly = w - 24, h - 24
    Piece("cadre_bord", lx, 9, "TOP", 0, 5):SetTexCoord(0, lx / 72, 0, 1)
    Piece("cadre_bord", lx, 9, "BOTTOM", 0, -5):SetTexCoord(0, lx / 72, 1, 0)
    Piece("cadre_montant", 9, ly, "LEFT", -5, 0):SetTexCoord(0, 1, 0, ly / 72)
    Piece("cadre_montant", 9, ly, "RIGHT", 5, 0):SetTexCoord(1, 0, 0, ly / 72)
    Piece("cadre_coin", 32, 32, "TOPLEFT", -6, 6, 2):SetTexCoord(0, 1, 0, 1)
    Piece("cadre_coin", 32, 32, "TOPRIGHT", 6, 6, 2):SetTexCoord(1, 0, 0, 1)
    Piece("cadre_coin", 32, 32, "BOTTOMLEFT", -6, -6, 2):SetTexCoord(0, 1, 1, 0)
    Piece("cadre_coin", 32, 32, "BOTTOMRIGHT", 6, -6, 2):SetTexCoord(1, 0, 1, 0)
    return c
end

function MHH_DecorPage(encart, theme)
    pcall(encart.SetBackdrop, encart, nil)
    local t = encart:GetParent():CreateTexture(nil, "BACKGROUND", nil, -8)
    t:SetAllPoints(encart)
    t:SetTexture(UI .. "page_" .. theme .. ".tga")
    MHH_BordPage(encart)
    return t
end

local function Bande(parent, fichier, x, y, largeur, hauteur, relatif)
    local t = parent:CreateTexture(nil, "BORDER")
    t:SetTexture(UI .. fichier)
    t:SetSize(largeur, hauteur)
    t:SetPoint("TOPLEFT", relatif or parent, "TOPLEFT", x, y)
    return t
end

-- couleur : "vert", "rouge", "brun" ou "violet"
function MHH_Bandeau(parent, couleur, x, y, largeur, hauteur, relatif)
    return Bande(parent, "bandeau_" .. couleur .. ".tga", x, y, largeur, hauteur or 20, relatif)
end

-- Ligne de registre : bande sombre soulignée d'un filet
function MHH_Registre(parent, x, y, largeur, hauteur, relatif)
    return Bande(parent, "registre.tga", x, y, largeur, hauteur or 22, relatif)
end

-- Cartouche de titre, centré en haut d'une page
function MHH_Titre(parent, relatif, y, largeur, hauteur)
    local t = parent:CreateTexture(nil, "BORDER")
    t:SetTexture(UI .. "titre.tga")
    t:SetSize(largeur, hauteur or 22)
    t:SetPoint("TOP", relatif, "TOP", 0, y)
    return t
end
