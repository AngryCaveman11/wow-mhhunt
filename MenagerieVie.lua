-- MHHunt — MenagerieVie.lua : charger APRÈS MenagerieBiomes.lua
-- La vie des décors : nuages, oiseaux, neige / braises / lucioles et
-- petits animaux qui se baladent. Ne tourne que quand l'enclos est affiché.
local scene, BASE = MHH_SceneBiome, MHH_SceneNiveau
if not scene then return end

local V = "Interface\\AddOns\\MHHunt\\Textures\\Vie\\"
local OMBRE = V .. "point.tga"
local LARG, HAUT = 406, 264
local alea = math.random
local function Entre(a, b) return a + (b - a) * alea() end

-- n particules ; couleur ; vitesses ; taille ; zone verticale
local AMBIANCE = {
    savane = { n = 18, c = { 1, 0.90, 0.62 }, vx = { 8, 22 }, vy = { -3, 4 }, t = { 2, 4 }, y = { 0, 170 }, a = 0.55,
        nuage = { 1, 0.96, 0.90, 0.40 }, oiseaux = true, betes = { 2620, 3300 } },
    marais = { n = 20, c = { 0.80, 1, 0.38 }, vx = { -7, 7 }, vy = { -5, 5 }, t = { 4, 8 }, y = { 10, 150 }, a = 0.9, lueur = true,
        nuage = { 0.75, 0.82, 0.70, 0.30 }, oiseaux = true, betes = { 1420, 13321 } },
    montagne = { n = 44, c = { 1, 1, 1 }, vx = { -9, 5 }, vy = { -42, -18 }, t = { 2, 5 }, y = { 0, 264 }, a = 0.85,
        nuage = { 1, 1, 1, 0.45 }, oiseaux = true, betes = { 721, 5951 } },
    volcan = { n = 34, c = { 1, 0.52, 0.14 }, vx = { -9, 9 }, vy = { 14, 40 }, t = { 2, 5 }, y = { 0, 220 }, a = 0.95, lueur = true,
        nuage = { 0.20, 0.12, 0.12, 0.55 }, cratere = true, betes = { 9699, 4076 } },
}
local actuel, cle = nil, nil

-- ===== Ciel : nuages et oiseaux, derrière les bêtes =====
local nuages = scene:CreateTexture(nil, "OVERLAY")
nuages:SetTexture(V .. "nuages.tga", "REPEAT", "CLAMP")
nuages:SetPoint("TOPLEFT", scene, "TOPLEFT")
nuages:SetSize(LARG, 58)
local oiseaux = {}
for i = 1, 3 do
    local t = scene:CreateTexture(nil, "OVERLAY")
    t:SetSize(14 - i * 2, 14 - i * 2)
    t:Hide()
    oiseaux[i] = { t = t }
end
local vol = { x = -40, attente = 3, y = 220, sens = 1 }

local cratere = scene:CreateTexture(nil, "OVERLAY")
cratere:SetTexture(V .. "point.tga")
cratere:SetBlendMode("ADD")
cratere:SetSize(110, 66)
cratere:SetPoint("CENTER", scene, "TOPLEFT", 256, -8)
cratere:SetVertexColor(1, 0.45, 0.10)

-- ===== Particules, devant les bêtes =====
local air = CreateFrame("Frame", nil, scene)
air:SetAllPoints(scene)
air:SetFrameLevel(BASE + 5)
air:EnableMouse(false)
local grains = {}
for i = 1, 44 do
    local t = air:CreateTexture(nil, "OVERLAY")
    t:SetTexture(V .. "point.tga")
    t:Hide()
    grains[i] = { t = t }
end

local function Naitre(g, partout)
    local a = actuel
    g.x = Entre(4, LARG - 4)
    g.y = Entre(a.y[1], a.y[2])
    if not partout then
        -- la neige entre par le haut, les braises montent du sol
        if a.vy[2] < 0 then g.y = HAUT - 4 elseif a.vy[1] > 10 then g.y = Entre(2, 60) end
    end
    g.vx, g.vy = Entre(a.vx[1], a.vx[2]), Entre(a.vy[1], a.vy[2])
    g.s = Entre(a.t[1], a.t[2])
    g.phase = Entre(0, 6.28)
    g.age, g.vie = 0, Entre(3, 8)
    g.t:SetSize(g.s, g.s)
end

-- ===== Petits animaux =====
-- zone de promenade, à distance des palissades : devant / au fond
-- devant à droite, au fond à gauche : jamais sur la grande bête
local PRE = { { 325, 370 }, { 92, 138 } }
local betes = {}
for i = 1, 2 do
    local sol = i == 1 and 14 or 100
    local taille = i == 1 and 30 or 20
    local ombreF = CreateFrame("Frame", nil, scene)
    ombreF:SetSize(taille * 0.75, taille * 0.20)
    ombreF:SetFrameLevel(BASE + 1)
    local o = ombreF:CreateTexture(nil, "ARTWORK")
    o:SetTexture(OMBRE)
    o:SetAllPoints()
    local m = MHH_Acteur(scene)
    m.ancienne = ombreF
    betes[i] = { m = m, ombre = ombreF, tache = o, sol = sol, taille = taille, niveau = BASE + (i == 1 and 5 or 2),
        x = i == 1 and 350 or 115, but = 200, pause = i * 1.5, marche = false,
        angle = i == 1 and -0.6 or 0.6, vise = i == 1 and -0.6 or 0.6 }
end

local function Anim(b, marche)
    b.marche = marche
    b.m:Marche(marche)
end

local function Placer(b)
    b.m:Poser(b.x, b.sol, b.taille * 0.85)
    b.ombre:ClearAllPoints()
    b.ombre:SetPoint("CENTER", scene, "BOTTOMLEFT", b.x, b.sol)
end

local serie, peuple = 0, 0
local function Peupler()
    peuple = MHH_NbBetes or 0
    serie = serie + 1
    local courante = serie
    for i, b in ipairs(betes) do
        b.ombre:Hide()
        b.m:Niveau(b.niveau)
        Placer(b)
        b.angle = i == 1 and -0.6 or 0.6
        b.vise = b.angle
        b.m:Tourner(b.angle)
        -- enclos déjà occupé par plusieurs bêtes : on ne surcharge pas
        if peuple <= 1 then b.m:Charger(actuel.betes[i]) else b.m:Montrer(false) end
        b.marche, b.pause = false, i * 1.5
        Placer(b)
    end
    -- pas d'ombre sans animal (modèle pas encore connu du client)
    if C_Timer and C_Timer.After then
        C_Timer.After(2.5, function()
            if courante ~= serie then return end
            for _, b in ipairs(betes) do
                if b.m:Visible() then b.ombre:Show() end
            end
        end)
    end
end

function MHH_VieBiome(nouveau)
    if nouveau == cle and scene:IsVisible() and peuple == (MHH_NbBetes or 0) then return end
    cle = nouveau
    actuel = AMBIANCE[nouveau]
    if not actuel then return end
    local c = actuel.nuage
    nuages:SetVertexColor(c[1], c[2], c[3], c[4])
    cratere:SetShown(actuel.cratere or false)
    for _, b in ipairs(betes) do
        if MHH_TeinterOmbre then MHH_TeinterOmbre(b.tache, nouveau) end
    end
    for i, g in ipairs(grains) do
        local oui = i <= actuel.n
        g.t:SetShown(oui)
        if oui then
            g.t:SetBlendMode(actuel.lueur and "ADD" or "BLEND")
            Naitre(g, true)
        end
    end
    for _, o in ipairs(oiseaux) do o.t:Hide() end
    vol.attente = 2
    Peupler()
end

-- ===== Animation =====
local horloge, defile = 0, 0
local anim = CreateFrame("Frame", nil, scene)
anim:SetScript("OnShow", function() if actuel then Peupler() end end)
anim:SetScript("OnUpdate", function(_, dt)
    if not actuel then return end
    dt = math.min(dt, 0.1)
    horloge = horloge + dt

    defile = (defile + dt * 0.008) % 1
    nuages:SetTexCoord(defile, defile + 0.8, 0, 1)

    if actuel.cratere then cratere:SetAlpha(0.32 + 0.20 * math.sin(horloge * 1.7) + 0.06 * math.sin(horloge * 7)) end

    for i = 1, actuel.n do
        local g = grains[i]
        g.age = g.age + dt
        g.x = g.x + (g.vx + math.sin(horloge * 1.3 + g.phase) * 5) * dt
        g.y = g.y + g.vy * dt
        if g.age > g.vie or g.x < 2 or g.x > LARG - 2 or g.y < 2 or g.y > HAUT - 2 then
            Naitre(g)
        else
            local a = actuel.a * math.min(1, g.age * 1.5, (g.vie - g.age) * 1.5)
            if actuel.lueur then a = a * (0.55 + 0.45 * math.sin(horloge * 3 + g.phase * 3)) end
            g.t:SetPoint("CENTER", scene, "BOTTOMLEFT", g.x, g.y)
            g.t:SetVertexColor(actuel.c[1], actuel.c[2], actuel.c[3], math.max(0, a))
        end
    end

    if actuel.oiseaux then
        if vol.attente > 0 then
            vol.attente = vol.attente - dt
            if vol.attente <= 0 then
                vol.sens = alea() < 0.5 and 1 or -1
                vol.x = vol.sens > 0 and -10 or LARG + 10
                vol.y = Entre(240, 250)   -- au-dessus des cimes
            end
        else
            vol.x = vol.x + vol.sens * 38 * dt
            local fini = true
            for i, o in ipairs(oiseaux) do
                local x = vol.x - vol.sens * (i - 1) * 20
                local y = vol.y + (i == 2 and 9 or i == 3 and -7 or 0) + math.sin(horloge * 2 + i) * 2
                local dedans = x > 6 and x < LARG - 6
                o.t:SetShown(dedans)
                if dedans then
                    o.t:SetTexture(V .. (math.floor(horloge * 5 + i) % 2 == 0 and "oiseau1" or "oiseau2") .. ".tga")
                    o.t:SetPoint("CENTER", scene, "BOTTOMLEFT", x, y)
                end
                if (vol.sens > 0 and x < LARG + 10) or (vol.sens < 0 and x > -10) then fini = false end
            end
            if fini then vol.attente = Entre(8, 18) end
        end
    end

    for i, b in ipairs(betes) do
        -- demi-tour progressif : on ne repart qu'une fois tourné
        local reste = b.vise - b.angle
        if reste ~= 0 then
            local tour = 5 * dt
            b.angle = math.abs(reste) <= tour and b.vise or b.angle + (reste > 0 and tour or -tour)
            b.m:Tourner(b.angle)
        end
        if b.pause > 0 then
            b.pause = b.pause - dt
            if b.pause <= 0 then
                b.but = Entre(PRE[i][1], PRE[i][2])
                b.vise = b.but > b.x and 1.45 or -1.45
                Anim(b, true)
            end
        elseif b.angle == b.vise then
            local pas = 20 * dt
            if math.abs(b.but - b.x) <= pas then
                b.x, b.pause = b.but, Entre(3, 8)
                Anim(b, false)
            else
                b.x = b.x + (b.but > b.x and pas or -pas)
            end
            Placer(b)
        end
    end
end)

-- la scène a déjà pu être dessinée avant ce fichier : on relance
if MHH_VueBiomes and MHH_VueBiomes:IsShown() then
    local onShow = MHH_VueBiomes:GetScript("OnShow")
    if onShow then pcall(onShow, MHH_VueBiomes) end
end
