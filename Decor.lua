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

-- Espaces insécables : un « » » ou un point d'interrogation ne passe jamais
-- seul à la ligne
function MHH_Insecable(txt)
    local I = "\194\160"
    txt = txt:gsub("« ", "«" .. I):gsub(" »", I .. "»"):gsub(" ([%?!;:])", I .. "%1")
    return txt
end

-- ================= FICHE DE MISSION =================
-- Le texte d'une carte de mission, rangé comme sur une fiche de quête :
-- objectif, indice, récompense, puis la citation. Une ligne vide disparaît.
--   fiche.Remplir({ objectif, lieu, indice, points, cadeau, citation, violet })
--   fiche.Hauteur() : place prise sous le bandeau
function MHH_FicheMission(c, x, largeur)
    local COL = 82 -- largeur de la colonne des intitulés
    local function Texte(genre, taille, r, g, b, l)
        local fs = c:CreateFontString(nil, "OVERLAY", "MHHFontHighlightSmall")
        if genre == "titre" then
            pcall(MHH_Police, fs, taille, "", "titre")
        else
            pcall(fs.SetFont, fs, "Fonts\\FRIZQT__.TTF", taille, "")
            pcall(fs.SetSpacing, fs, 1)
        end
        fs:SetTextColor(r, g, b)
        fs:SetShadowOffset(0, 0)
        fs:SetJustifyH("LEFT")
        fs:SetWidth(l)
        return fs
    end
    local function Trait(h, r, g, b, a, n)
        local tr = c:CreateTexture(nil, "ARTWORK", nil, n or 0)
        tr:SetSize(largeur, h)
        tr:SetColorTexture(r, g, b, a)
        return tr
    end
    local function Ligne(genre, taille, r, g, b)
        return { nom = Texte("titre", 9.5, 0.45, 0.29, 0.11, COL), val = Texte(genre, taille, r, g, b, largeur - COL - 4) }
    end
    local but = Ligne("titre", 14, 0.50, 0.08, 0.03)
    local lieu = Texte("texte", 11.5, 0.11, 0.06, 0.02, largeur - COL - 4)
    local indice = Ligne("texte", 11.5, 0.11, 0.06, 0.02)
    local defi = Ligne("texte", 11.5, 0.58, 0.26, 0.02)
    local gain = Ligne("titre", 12.5, 0.11, 0.29, 0.07)
    local cadeau = Texte("texte", 11.5, 0.11, 0.06, 0.02, 100)
    local fond = Trait(22, 0.34, 0.20, 0.09, 0.17)
    local haut, bas = Trait(1, 0.60, 0.42, 0.17, 0.75, 1), Trait(1, 0.60, 0.42, 0.17, 0.75, 1)
    local mots = Texte("texte", 11, 0.42, 0.29, 0.14, largeur - 12)
    local marge = Trait(1, 0.60, 0.42, 0.17, 0.75, 1)
    marge:SetWidth(2)

    local total = 0
    local fiche = {}
    function fiche.Remplir(d)
        local L = MHH_L or function(s) return s end
        local y = -36
        local function Poser(o, dx, dy, txt)
            o:ClearAllPoints()
            o:SetPoint("TOPLEFT", c, "TOPLEFT", x + dx, y + dy)
            if txt then o:SetText(MHH_Insecable(txt)) end
            o:Show()
        end
        local function Haut(fs) return math.ceil(fs:GetStringHeight() or 12) end
        for _, o in ipairs({ but.nom, but.val, lieu, indice.nom, indice.val, defi.nom, defi.val, gain.nom, gain.val, cadeau,
            fond, haut, bas, mots, marge }) do o:Hide() end
        if d.objectif then
            Poser(but.nom, 0, -3, L("OBJECTIF"))
            Poser(but.val, COL, 0, d.objectif)
            y = y - Haut(but.val) - 2
            if d.lieu then
                Poser(lieu, COL, 0, d.lieu)
                y = y - Haut(lieu) - 1
            end
            y = y - 5
        end
        if d.indice and d.indice ~= "" then
            Poser(indice.nom, 0, -2.7, L("INDICE"))
            Poser(indice.val, COL, 0, d.indice)
            y = y - Haut(indice.val) - 6
        end
        if d.defi then
            Poser(defi.nom, 0, -2.7, L("DÉFI"))
            Poser(defi.val, COL, 0, d.defi)
            if d.defiReussi then defi.val:SetTextColor(0.11, 0.29, 0.07) else defi.val:SetTextColor(0.58, 0.26, 0.02) end
            y = y - Haut(defi.val) - 6
        end
        if d.points then
            -- trois polices, une seule ligne de base
            Poser(fond, -4, 0)
            Poser(haut, -4, 0)
            Poser(bas, -4, -21)
            Poser(gain.nom, 0, -7.7, L("RÉCOMPENSE"))
            Poser(gain.val, COL, -5.7, "+" .. d.points .. L(" points"))
            local pris = math.ceil(gain.val:GetStringWidth() or 70) + 12
            cadeau:SetWidth(largeur - COL - pris - 6)
            pcall(cadeau.SetWordWrap, cadeau, false)
            Poser(cadeau, COL + pris, -5, d.cadeau or "")
            y = y - 29
        end
        if d.citation then
            if d.violet then mots:SetTextColor(0.35, 0.16, 0.48) end
            Poser(mots, 8, 0, d.citation)
            marge:SetHeight(Haut(mots))
            Poser(marge, 0, 0)
            y = y - Haut(mots)
        end
        total = -y
    end
    function fiche.Hauteur() return total end
    return fiche
end
