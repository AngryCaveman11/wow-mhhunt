-- MHHunt — Trophees.lua : charger EN DERNIER (après Quete, Refuge et Boss)
-- La salle des trophées : une plaque par boss vaincu, donjon par donjon, et
-- les souvenirs de missions sur l'étagère.
-- /mhtrophees pour l'ouvrir, /mhtrophees test pour un exemple,
-- /mhtrophees marque ou tetes pour choisir ce que montrent les plaques.
local U = MHH_UI
if not U then return end
local L = MHH_L or function(s) return s end
local T = "Interface\\AddOns\\MHHunt\\Textures\\"
local OR, BRONZE = { 0.91, 0.71, 0.33 }, { 0.59, 0.41, 0.24 }

if MH_TEXTES and MH_TEXTES.en then
    for fr, en in pairs({
        ["SALLE DES TROPHÉES"] = "TROPHY HALL", ["Trophées"] = "Trophies",
        ["Aucun trophée au mur"] = "No trophy on the wall yet",
        ["Chaque boss de donjon ou de raid vaincu y aura sa plaque."] = "Every dungeon or raid boss you defeat gets a plaque.",
        ["Victoires"] = "Kills", ["Meilleur temps"] = "Best time", ["Première victoire"] = "First kill",
        ["Victoires sans aucune mort"] = "Deathless kills",
        ["Plaque dorée : vaincu sans aucune mort"] = "Golden plaque: defeated without a single death",
        ["Souvenir de mission, à gagner"] = "Quest keepsake, yet to be earned",
        ["Obtenu le "] = "Earned on ",
    }) do
        MH_TEXTES.en[fr] = MH_TEXTES.en[fr] or en
    end
end

-- Numéro du PNJ, pour montrer sa tête. Boss.lua le relève pendant le combat ;
-- cette liste sert aux victoires d'avant.
local PNJ = {
    ["Rhahk'Zor"] = 644, ["Sneed"] = 643, ["Gilnid"] = 1763, ["Mr. Smite"] = 646, ["Captain Greenskin"] = 647,
    ["Edwin VanCleef"] = 639, ["Cookie"] = 645,
    ["Rethilgore"] = 3914, ["Razorclaw the Butcher"] = 3886, ["Baron Silverlaine"] = 3887,
    ["Commander Springvale"] = 4278, ["Odo the Blindwatcher"] = 4279, ["Fenrus the Devourer"] = 4274,
    ["Fenrus le Dévoreur"] = 4274, ["Wolf Master Nandos"] = 3927, ["Archmage Arugal"] = 4275, ["Archimage Arugal"] = 4275,
    ["Interrogator Vishas"] = 3983, ["Bloodmage Thalnos"] = 4543, ["Houndmaster Loksey"] = 3974,
    ["Arcanist Doan"] = 6487, ["Herod"] = 3975, ["Scarlet Commander Mograine"] = 3976,
    ["High Inquisitor Whitemane"] = 3977,
}

local exemple
local function DB() return MHH_DB end

local function Duree(s)
    if s < 60 then return s .. " s" end
    return ("%d min %02d s"):format(math.floor(s / 60), s % 60)
end

-- pages de cinq plaques : un donjon (ou raid) par page, une suite s'il en faut
local PAR_PAGE = 5
local function Pages()
    local lieux, ordre = {}, {}
    for _, b in pairs(exemple or (DB() and DB().boss) or {}) do
        local lieu = b.lieu or "?"
        local l = lieux[lieu]
        if not l then
            l = { lieu = lieu, raid = b.raid and true or false, noms = {}, liste = {} }
            lieux[lieu] = l
            ordre[#ordre + 1] = l
        end
        -- les difficultés d'un même boss partagent une plaque
        local e = l.noms[b.nom or "?"]
        if not e then
            e = { nom = b.nom or "?", kills = 0, parfaits = 0, premiere = b.premiere or 0 }
            l.noms[e.nom] = e
            l.liste[#l.liste + 1] = e
        end
        e.kills = e.kills + (b.kills or 0)
        e.parfaits = e.parfaits + (b.parfaits or 0)
        e.premiere = math.min(e.premiere, b.premiere or e.premiere)
        if b.record and (not e.record or b.record < e.record) then e.record = b.record end
        e.npc = e.npc or b.npc or PNJ[e.nom]
    end
    table.sort(ordre, function(a, b)
        if a.raid ~= b.raid then return not a.raid end
        return a.lieu < b.lieu
    end)
    local pages = {}
    for _, l in ipairs(ordre) do
        table.sort(l.liste, function(a, b)
            if a.premiere ~= b.premiere then return a.premiere < b.premiere end
            return a.nom < b.nom
        end)
        local n = math.ceil(#l.liste / PAR_PAGE)
        for i = 1, n do
            local p = { titre = l.lieu .. (n > 1 and ("  " .. i .. "/" .. n) or "") }
            for k = 1, PAR_PAGE do p[k] = l.liste[(i - 1) * PAR_PAGE + k] end
            pages[#pages + 1] = p
        end
    end
    return pages
end

-- ================= LA PIÈCE =================
-- positions relevées sur l'image, dans un repère de 640 x 400
local PLAQUES = { { 225.5, 127 }, { 328, 127 }, { 431.5, 127 }, { 274.5, 213.5 }, { 377, 213.5 } }
local LUEURS = { { 28, 296, 190, 0.34, 6 }, { 32, 304, 80, 0.34, 9 }, { 139, 145, 96, 0.34, 2.2 }, { 542, 145, 96, 0.34, 2.6 } }
local W, page = nil, 1
local Rafraichir

local function Creer()
    W = U.Fenetre("MHH_Trophees", 652, 446, L("SALLE DES TROPHÉES"), { 0.34, 0.20, 0.09 })
    U.Aplat(W, 5, -35, 642, 402, 0.78, 0.62, 0.30, 1, "BACKGROUND", 1)
    U.Image(W, 6, -36, 640, 400, T .. "Trophees\\salle.tga", "BACKGROUND", 2)
    local S = CreateFrame("Frame", nil, W) -- repère de la pièce
    S:SetPoint("TOPLEFT", W, "TOPLEFT", 6, -36)
    S:SetSize(640, 400)

    -- le foyer et les lanternes vivent
    local feux, age = {}, 0
    for i, p in ipairs(LUEURS) do
        local t = S:CreateTexture(nil, "BORDER")
        t:SetTexture(T .. "Carte\\halo.tga")
        t:SetBlendMode("ADD")
        t:SetPoint("CENTER", S, "TOPLEFT", p[1], -p[2])
        t:SetSize(p[3], p[3])
        feux[i] = t
    end
    S:SetScript("OnUpdate", function(_, dt)
        age = age + math.min(dt or 0, 0.1)
        for i, t in ipairs(feux) do
            local p = LUEURS[i]
            local k = 0.80 + 0.13 * math.sin(age * p[5] + i) + 0.07 * math.sin(age * p[5] * 2.7 + i * 3)
            t:SetVertexColor(1, 0.56, 0.18, p[4] * k)
        end
    end)

    -- le nom du lieu, sur la poutre
    W.lieu = U.Txt(S, 15, U.CREME, 340, -44, 300, "CENTER")
    pcall(function() W.lieu:SetWordWrap(false) end)
    W.avant = U.Bouton(S, 160, -34, 24, 20, "<", function() page = page - 1 Rafraichir() end)
    W.apres = U.Bouton(S, 496, -34, 24, 20, ">", function() page = page + 1 Rafraichir() end)
    W.vide = U.Txt(S, 15, U.CREME, 328, -166, 330, "CENTER")
    W.vide2 = U.Txt(S, 11, U.OR, 328, -188, 330, "CENTER")

    W.plaques = {}
    for i, p in ipairs(PLAQUES) do
        local f = CreateFrame("Frame", nil, S)
        f:SetSize(84, 84)
        f:SetPoint("CENTER", S, "TOPLEFT", p[1], -p[2])
        f:EnableMouse(true)
        -- la marque au fer : visible tant que la tête n'est pas chargée
        f.marque = f:CreateTexture(nil, "ARTWORK")
        f.marque:SetTexture(T .. "Trophees\\marque.tga")
        f.marque:SetSize(56, 56)
        f.marque:SetPoint("CENTER", 0, 3)
        f.tete = CreateFrame("PlayerModel", nil, f)
        f.tete:SetSize(72, 72)
        f.tete:SetPoint("CENTER", 0, 3)
        f.tete:SetFrameLevel(f:GetFrameLevel() + 1)
        f.tete:SetScript("OnModelLoaded", function(m)
            f.marque:Hide()
            pcall(function()
                m:SetPortraitZoom(1)
                m:SetFacing(0.25)
            end)
        end)
        -- anneau et étiquette passent devant
        local d = CreateFrame("Frame", nil, f)
        d:SetAllPoints()
        d:SetFrameLevel(f:GetFrameLevel() + 3)
        f.devant = d
        f.anneau = d:CreateTexture(nil, "ARTWORK")
        f.anneau:SetTexture(T .. "Couronnes\\anneau.tga")
        f.anneau:SetSize(92, 92)
        f.anneau:SetPoint("CENTER")
        f.liseret = U.Aplat(d, -5, -69, 94, 14, 0.78, 0.62, 0.30, 1, "OVERLAY", 1)
        U.Aplat(d, -4, -70, 92, 12, 0.13, 0.07, 0.03, 1, "OVERLAY", 2)
        f.nom = U.Txt(d, 8.5, U.CREME, 42, -76, 90, "CENTER")
        pcall(function() f.nom:SetDrawLayer("OVERLAY", 3) f.nom:SetWordWrap(false) end)
        f:SetScript("OnEnter", function(self)
            local e = self.boss
            if not e then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(e.nom, 1, 0.82, 0.3)
            local function Ligne(g, v) GameTooltip:AddDoubleLine(g, v, 0.94, 0.89, 0.75, 1, 1, 1) end
            Ligne(L("Victoires"), e.kills)
            if e.record then Ligne(L("Meilleur temps"), Duree(e.record)) end
            if e.premiere > 0 then Ligne(L("Première victoire"), date("%d/%m/%Y", e.premiere)) end
            if e.parfaits > 0 then
                Ligne(L("Victoires sans aucune mort"), e.parfaits)
                GameTooltip:AddLine(L("Plaque dorée : vaincu sans aucune mort"), OR[1], OR[2], OR[3])
            end
            GameTooltip:Show()
        end)
        f:SetScript("OnLeave", function() GameTooltip:Hide() end)
        W.plaques[i] = f
    end

    -- l'étagère : un souvenir par mission accomplie
    W.souvenirs = {}
    local n = math.min(8, #(MHH_MISSIONS or {}))
    for i = 1, n do
        local q = MHH_MISSIONS[i]
        local f = CreateFrame("Frame", nil, S)
        f:SetSize(24, 24)
        f:SetPoint("BOTTOM", S, "TOPLEFT", 334 + (i - (n + 1) / 2) * 42, -284)
        f:EnableMouse(true)
        f.bord = U.Aplat(f, 0, 0, 24, 24, 0.72, 0.56, 0.28, 1, "ARTWORK", 0)
        f.img = U.Image(f, 1, -1, 22, 22, "Interface\\Icons\\" .. (q.icone or "INV_Misc_Note_01"), "ARTWORK", 1)
        f.img:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        f:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            if self.date then
                GameTooltip:SetText(q.recompense or q.titre, 1, 0.82, 0.3)
                GameTooltip:AddLine(q.titre, 0.94, 0.89, 0.75)
                GameTooltip:AddLine(L("Obtenu le ") .. tostring(self.date), 0.8, 0.7, 0.5)
            else
                GameTooltip:SetText(q.titre, 0.7, 0.7, 0.7)
                GameTooltip:AddLine(L("Souvenir de mission, à gagner"), 0.8, 0.7, 0.5)
            end
            GameTooltip:Show()
        end)
        f:SetScript("OnLeave", function() GameTooltip:Hide() end)
        W.souvenirs[i] = { f = f, id = q.id }
    end
end

Rafraichir = function()
    local pages = Pages()
    page = math.max(1, math.min(#pages, page))
    local p = pages[page]
    W.lieu:SetText(p and p.titre or "")
    W.avant:SetShown(#pages > 1)
    W.apres:SetShown(#pages > 1)
    W.vide:SetText(p and "" or L("Aucun trophée au mur"))
    W.vide2:SetText(p and "" or L("Chaque boss de donjon ou de raid vaincu y aura sa plaque."))
    for i, f in ipairs(W.plaques) do
        local e = p and p[i]
        f.boss = e
        f.devant:SetShown(e ~= nil)
        f.marque:SetShown(e ~= nil)
        local tete = e ~= nil and e.npc ~= nil and not (DB().config and DB().config.trophees == "marque")
        f.tete:SetShown(tete)
        if e then
            local c = e.parfaits > 0 and OR or BRONZE
            f.anneau:SetVertexColor(c[1], c[2], c[3], 1)
            f.liseret:SetColorTexture(c[1], c[2], c[3], 1)
            f.nom:SetText(e.nom)
            if tete then
                pcall(function()
                    f.tete:ClearModel()
                    f.tete:SetCreature(e.npc)
                end)
            end
        end
    end
    local faites = DB() and DB().missions or {}
    for i, s in ipairs(W.souvenirs) do
        local fait = faites[s.id] or (exemple and i <= 3 and "31/12/26") or nil
        s.f.date = fait
        s.f:SetAlpha(fait and 1 or 0.35)
        pcall(function() s.f.img:SetDesaturated(not fait) end)
    end
end

function MHH_OuvrirTrophees(test)
    if not DB() then return end
    exemple = nil
    if test then
        local function B(nom, lieu, kills, record, parfaits, k)
            return { nom = nom, lieu = lieu, kills = kills, record = record, parfaits = parfaits, premiere = 1767200000 + k }
        end
        exemple = { B("Rhahk'Zor", "Les Mortemines", 3, 48, 3, 1), B("Sneed", "Les Mortemines", 2, 72, 0, 2),
            B("Gilnid", "Les Mortemines", 2, 55, 1, 3), B("Edwin VanCleef", "Les Mortemines", 3, 134, 1, 4),
            B("Archimage Arugal", "Donjon d'Ombrecroc", 1, 98, 0, 5), B("Herod", "Monastère écarlate", 1, 55, 1, 6) }
    end
    if not W then Creer() end
    page = 1
    Rafraichir()
    W:Show()
end

SLASH_MHHTROPHEES1 = "/mhtrophees"
SlashCmdList.MHHTROPHEES = function(arg)
    arg = (arg or ""):lower()
    -- « marque » : crâne gravé au fer ; « tetes » : la tête 3D du boss
    local choix = arg:match("marque") or arg:match("tete")
    if DB() and DB().config and choix then
        DB().config.trophees = arg:match("marque") and "marque" or nil
    end
    MHH_OuvrirTrophees(arg:match("test") ~= nil or (choix ~= nil and exemple ~= nil))
end

-- bouton sur la page Boss, au bout du bandeau rouge
if MHH_pageBoss then
    local b = U.Bouton(MHH_pageBoss, 44 + 462, -46 - 7, 80, 18, L("Trophées"), function() MHH_OuvrirTrophees() end)
    b:SetFrameLevel(MHH_pageBoss:GetFrameLevel() + 20)
end
