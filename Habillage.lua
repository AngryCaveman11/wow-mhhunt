-- MHHunt — Habillage.lua : charger EN DERNIER
-- Habillage façon guilde de chasseurs (bannière, onglets, coins des
-- encarts, cartouches) et fenêtre redimensionnable.
local carnet = MHH_Carnet
if not carnet then return end

local UI = "Interface\\AddOns\\MHHunt\\Textures\\UI\\"
local ECHELLE_MIN, ECHELLE_MAX = 0.8, 1.5

local function Image(parent, couche, nom, sous)
    local t = parent:CreateTexture(nil, couche)
    t:SetTexture(UI .. nom .. ".tga")
    if sous then pcall(t.SetDrawLayer, t, couche, sous) end
    return t
end

-- ===== Titre : bannière à la place de la plaque =====
local function Banniere()
    local plaque = MHH_Plaque
    if not plaque then return end
    pcall(plaque.SetBackdrop, plaque, nil)
    if MHH_PlaqueTrait then MHH_PlaqueTrait:Hide() end
    plaque:SetSize(260, 36)
    plaque:ClearAllPoints()
    plaque:SetPoint("TOP", carnet, "TOP", 0, 26)
    plaque:SetFrameLevel(carnet:GetFrameLevel() + 20)
    local t = Image(plaque, "BACKGROUND", "banniere")
    t:SetSize(300, 75)
    t:SetPoint("CENTER", plaque, "CENTER", 0, 0)
    t:SetVertexColor(0.82, 0.76, 0.70) -- ruban et dorures plus sourds
    local titre = MHH_PlaqueTitre
    if titre then
        pcall(MHH_Police, titre, 16, nil, "titre")
        titre:SetShadowColor(0, 0, 0, 1)
        titre:SetShadowOffset(2, -2)
        titre:ClearAllPoints()
        titre:SetPoint("CENTER", plaque, "CENTER", 0, -1)
        -- crème plutôt que jaune vif
        local nu = (titre:GetText() or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
        titre:SetText(nu)
        titre:SetTextColor(0.93, 0.86, 0.70)
    end
end

-- ===== Onglets : étiquettes de cuir =====
local function EtatOnglets(actif)
    for id, b in pairs(MHH_Onglets or {}) do
        local choisi = (id == actif)
        b.fondTexture:SetTexture(UI .. (choisi and "onglet_actif" or "onglet") .. ".tga")
        b.fondTexture:SetVertexColor(1, 1, 1, 1)
        b:ClearAllPoints()
        b:SetPoint("TOPRIGHT", carnet, "TOPLEFT", choisi and 10 or 3, -b.decalageY)
    end
end

local function Onglets()
    local actif
    for id, b in pairs(MHH_Onglets or {}) do
        pcall(b.SetBackdrop, b, nil)
        b:SetSize(128, 32) -- taille native de la texture
        local point = select(4, b:GetPoint(1))
        if point and point > 5 then actif = id end
    end
    EtatOnglets(actif)
    if AfficherOnglet then
        local original = AfficherOnglet
        AfficherOnglet = function(id)
            original(id)
            EtatOnglets(id)
        end
        for id, b in pairs(MHH_Onglets or {}) do
            b:SetScript("OnClick", function() AfficherOnglet(id) end)
        end
    end
end

-- ===== Encarts : coins métalliques =====
local function Coins(cadre, taille)
    local coins = {
        { "TOPLEFT", -3, 3, 0, 1, 0, 1 },
        { "TOPRIGHT", 3, 3, 1, 0, 0, 1 },
        { "BOTTOMLEFT", -3, -3, 0, 1, 1, 0 },
        { "BOTTOMRIGHT", 3, -3, 1, 0, 1, 0 },
    }
    for _, c in ipairs(coins) do
        local t = Image(cadre, "OVERLAY", "coin")
        t:SetSize(taille, taille)
        t:SetPoint(c[1], cadre, c[1], c[2], c[3])
        t:SetTexCoord(c[4], c[5], c[6], c[7])
    end
end

local function Encarts()
    for _, page in ipairs({ carnet:GetChildren() }) do
        for _, cadre in ipairs({ page:GetChildren() }) do
            local ok, bord = pcall(function() return cadre.GetBackdrop and cadre:GetBackdrop() end)
            if ok and bord and (cadre:GetWidth() or 0) >= 140 and (cadre:GetHeight() or 0) >= 60 then
                pcall(cadre.SetBackdropBorderColor, cadre, 0.36, 0.23, 0.10, 1)
                Coins(cadre, cadre:GetWidth() >= 300 and 26 or 16)
            end
        end
    end
end

-- ===== Cartouches de la ménagerie =====
local function Cartouche(cadre, nom)
    if not cadre then return end
    local t = Image(cadre, "BORDER", nom or "cartouche")
    t:SetAllPoints(cadre)
    return t
end

local function Menagerie()
    Cartouche(MHH_plaqueViande)
    Cartouche(MHH_plaquePension)
    Cartouche(MHH_hudRanch)
    -- Pénombre sur les bords : lie les modèles 3D au décor peint
    if MHH_enclosMenagerie then
        local v = CreateFrame("Frame", nil, MHH_enclosMenagerie)
        v:SetAllPoints(MHH_enclosMenagerie)
        v:SetFrameLevel(20)
        v:EnableMouse(false)
        Image(v, "ARTWORK", "vignette"):SetAllPoints(v)
    end
end

-- ===== Bouton fermer =====
local function Fermer()
    local x = carnet.CloseButton
    if not x then return end
    x:SetSize(30, 30)
    x:ClearAllPoints()
    x:SetPoint("TOPRIGHT", carnet, "TOPRIGHT", 7, 7)
    x:SetFrameLevel(carnet:GetFrameLevel() + 25)
    for _, m in ipairs({ "SetNormalTexture", "SetPushedTexture", "SetHighlightTexture" }) do
        pcall(x[m], x, UI .. "fermer.tga")
    end
    pcall(function()
        x:GetPushedTexture():SetVertexColor(0.7, 0.7, 0.7)
        x:GetHighlightTexture():SetBlendMode("ADD")
        x:GetHighlightTexture():SetAlpha(0.3)
    end)
end

-- ===== Fenêtre redimensionnable (coin bas droit) =====
local function Echelle()
    local e = MHH_DB and MHH_DB.config and MHH_DB.config.echelle
    return math.max(ECHELLE_MIN, math.min(ECHELLE_MAX, tonumber(e) or 1))
end

local function Redimension()
    local p = CreateFrame("Button", nil, carnet)
    p:SetSize(20, 20)
    p:SetPoint("BOTTOMRIGHT", carnet, "BOTTOMRIGHT", 3, -3)
    p:SetFrameLevel(carnet:GetFrameLevel() + 30)
    Image(p, "ARTWORK", "poignee"):SetAllPoints(p)

    local function Arreter()
        p:SetScript("OnUpdate", nil)
        if MHH_DB and MHH_DB.config then MHH_DB.config.echelle = carnet:GetScale() end
    end
    p:SetScript("OnMouseDown", function(_, bouton)
        if bouton == "RightButton" then
            carnet:SetScale(1)
            carnet:ClearAllPoints()
            carnet:SetPoint("CENTER")
            if MHH_DB and MHH_DB.config then MHH_DB.config.echelle = 1 end
            return
        end
        -- Le coin haut gauche reste fixe, le coin tiré suit la souris
        local ui = UIParent:GetEffectiveScale()
        local depart = carnet:GetScale()
        local gauche, haut = carnet:GetLeft() * depart, carnet:GetTop() * depart
        local x0 = GetCursorPosition() / ui - gauche
        if x0 <= 0 then return end
        p:SetScript("OnUpdate", function()
            if not IsMouseButtonDown("LeftButton") then Arreter() return end
            local x = GetCursorPosition() / ui - gauche
            local e = math.max(ECHELLE_MIN, math.min(ECHELLE_MAX, depart * x / x0))
            carnet:SetScale(e)
            carnet:ClearAllPoints()
            carnet:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", gauche / e, haut / e)
        end)
    end)
    pcall(p.RegisterForClicks, p, "LeftButtonUp", "RightButtonUp")
    p:SetScript("OnMouseUp", Arreter)
    p:SetScript("OnHide", function() p:SetScript("OnUpdate", nil) end)
    p:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText("Taille du carnet")
        GameTooltip:AddLine("Glisser pour agrandir ou réduire. Clic droit : taille d'origine.", 1, 1, 1, true)
        GameTooltip:Show()
    end)
    p:SetScript("OnLeave", function() GameTooltip:Hide() end)
    pcall(carnet.SetClampedToScreen, carnet, true)
end

-- ===== Rang de chasseur : ferrures aux coins =====
-- fer, bronze, argent, or, or serti : remplace le liseré uni
local function Rang()
    if not MHH_RANGS then return end
    for _, t in ipairs(carnetLisere or {}) do t:Hide() end

    local f = CreateFrame("Frame", nil, carnet)
    f:SetAllPoints(carnet)
    f:SetFrameLevel(carnet:GetFrameLevel() + 22)
    f:EnableMouse(false)
    local coins = {}
    for i, c in ipairs({ { "TOPLEFT", -9, 9, 0, 1, 0, 1 }, { "TOPRIGHT", 9, 9, 1, 0, 0, 1 },
        { "BOTTOMLEFT", -9, -9, 0, 1, 1, 0 }, { "BOTTOMRIGHT", 9, -9, 1, 0, 1, 0 } }) do
        local t = f:CreateTexture(nil, "OVERLAY")
        t:SetSize(52, 52)
        t:SetPoint(c[1], carnet, c[1], c[2], c[3])
        t:SetTexCoord(c[4], c[5], c[6], c[7])
        coins[i] = t
    end

    local rang, points, affiche = 1, 0, nil
    local function MiseAJour()
        points = (MHH_DB and MHH_DB.points) or 0
        rang = 1
        for i, r in ipairs(MHH_RANGS) do
            if points >= r.seuil then rang = i end
        end
        rang = math.min(rang, 5)
        local embleme = MHH_Embleme(rang)
        if embleme == affiche then return end
        affiche = embleme
        -- métal patiné : le rang se lit sans que les coins brillent
        local patine = ({ { 0.92, 0.86, 0.80 }, { 0.80, 0.72, 0.64 }, { 0.66, 0.58, 0.46 },
            { 0.76, 0.66, 0.46 }, { 0.82, 0.71, 0.52 } })[rang]
        for _, t in ipairs(coins) do
            t:SetTexture(UI .. "rang" .. rang .. "_coin.tga")
            t:SetVertexColor(patine[1], patine[2], patine[3])
        end
    end

    local cumul = 0
    f:SetScript("OnUpdate", function(_, dt)
        cumul = cumul + dt
        if cumul > 1 then cumul = 0 MiseAJour() end
    end)
    carnet:HookScript("OnShow", MiseAJour)
    MiseAJour()
end

-- ===== Application =====
for _, f in ipairs({ Banniere, Onglets, Encarts, Menagerie, Fermer, Redimension, Rang }) do
    local ok, err = pcall(f)
    if not ok then DEFAULT_CHAT_FRAME:AddMessage("|cffffd100[MH Hunt]|r habillage : " .. tostring(err)) end
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function() carnet:SetScale(Echelle()) end)
