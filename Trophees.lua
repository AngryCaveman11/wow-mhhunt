-- MHHunt — Trophees.lua : charger EN DERNIER (après Quete, Refuge et Boss)
-- La salle des trophées : une plaque par boss vaincu, donjon par donjon, et
-- les souvenirs de missions sur l'étagère.
-- /mhtrophees pour l'ouvrir, /mhtrophees test pour un exemple.
local U = MHH_UI
if not U then return end
local L = MHH_L or function(s) return s end
local T = "Interface\\AddOns\\MHHunt\\Textures\\"
local OR = { 0.91, 0.71, 0.33 }

if MH_TEXTES and MH_TEXTES.en then
    for fr, en in pairs({
        ["SALLE DES TROPHÉES"] = "TROPHY HALL", ["Trophées"] = "Trophies",
        ["Aucun trophée au mur"] = "No trophy on the wall yet",
        ["Chaque boss de donjon ou de raid vaincu y aura sa plaque."] = "Every dungeon or raid boss you defeat gets a plaque.",
        ["Victoires"] = "Kills", ["Meilleur temps"] = "Best time", ["Première victoire"] = "First kill",
        ["Victoires sans aucune mort"] = "Deathless kills",
        ["Plaque dorée : vaincu sans aucune mort"] = "Golden plaque: defeated without a single death",
        ["Souvenir de mission, à gagner"] = "Quest keepsake, yet to be earned",
        ["Obtenu le "] = "Earned on ", ["Clic : voir en grand"] = "Click to enlarge",
        ["SOUVENIR"] = "KEEPSAKE", ["OBTENU LE"] = "EARNED ON", ["À GAGNER EN CHASSANT"] = "HUNT TO EARN IT",
    }) do
        MH_TEXTES.en[fr] = MH_TEXTES.en[fr] or en
    end
end

-- Ce qui est accroché à la plaque : un objet pris sur le boss (une image de
-- Textures/Trophees, par nom ou numéro du PNJ relevé par Boss.lua), sinon le
-- crâne commun, gravé au fer.
-- (Les têtes 3D ont été essayées : ce client montre le mauvais personnage.)
local MARQUES = {
    [644] = "rhahkzor", ["Rhahk'Zor"] = "rhahkzor", [643] = "sneed", ["Sneed"] = "sneed",
    [1763] = "gilnid", ["Gilnid"] = "gilnid",
    [646] = "smite", ["Mr. Smite"] = "smite", ["M. Smite"] = "smite", ["Monsieur Smite"] = "smite",
    [639] = "vancleef", ["Edwin VanCleef"] = "vancleef",
    [645] = "cuistot", ["Cookie"] = "cuistot", ["Cuistot"] = "cuistot",
    -- Donjon d'Ombrecroc
    [3886] = "tranchegriffe", ["Razorclaw the Butcher"] = "tranchegriffe", ["Tranchegriffe le Boucher"] = "tranchegriffe",
    [3887] = "argelaine", ["Baron Silverlaine"] = "argelaine", ["Baron d'Argelaine"] = "argelaine",
    [4278] = "printeval", ["Commander Springvale"] = "printeval", ["Commandant Printeval"] = "printeval",
    [4279] = "odo", ["Odo the Blindwatcher"] = "odo", ["Odo l'Aveugle"] = "odo",
    [4274] = "fenrus", ["Fenrus the Devourer"] = "fenrus", ["Fenrus le Dévoreur"] = "fenrus",
    [4275] = "arugal", ["Archmage Arugal"] = "arugal", ["Archimage Arugal"] = "arugal",
    -- Monastère écarlate
    [3983] = "vishas", ["Interrogator Vishas"] = "vishas", ["Interrogateur Vishas"] = "vishas",
    [4543] = "thalnos", ["Bloodmage Thalnos"] = "thalnos", ["Mage de sang Thalnos"] = "thalnos",
    [3974] = "loksey", ["Houndmaster Loksey"] = "loksey", ["Maître-chien Loksey"] = "loksey",
    [6487] = "doan", ["Arcanist Doan"] = "doan", ["Arcaniste Doan"] = "doan",
    [3975] = "herod", ["Herod"] = "herod", ["Hérode"] = "herod",
    [3976] = "mograine", ["Scarlet Commander Mograine"] = "mograine", ["Commandant écarlate Mograine"] = "mograine",
    [3977] = "mograine", ["High Inquisitor Whitemane"] = "mograine", ["Grand Inquisiteur Blanchetête"] = "mograine",
    -- Gouffre de Ragefeu
    [11517] = "lorgnesilex", ["Oggleflint"] = "lorgnesilex", ["Lorgnesilex"] = "lorgnesilex",
    [11520] = "taragaman", ["Taragaman the Hungerer"] = "taragaman", ["Taragaman l'Affameur"] = "taragaman",
    [11518] = "jergosh", ["Jergosh the Invoker"] = "jergosh", ["Jergosh l'Invocateur"] = "jergosh",
    [11519] = "bazzalan", ["Bazzalan"] = "bazzalan",
    -- Cavernes des lamentations
    [3671] = "anacondra", ["Lady Anacondra"] = "anacondra", ["Dame Anacondra"] = "anacondra",
    [3669] = "cobrahn", ["Lord Cobrahn"] = "cobrahn", ["Seigneur Cobrahn"] = "cobrahn",
    [3670] = "pythas", ["Lord Pythas"] = "pythas", ["Seigneur Pythas"] = "pythas",
    [3673] = "serpentis", ["Lord Serpentis"] = "serpentis", ["Seigneur Serpentis"] = "serpentis",
    [5775] = "verdan", ["Verdan the Everliving"] = "verdan", ["Verdan l'Immortel"] = "verdan",
    [3654] = "mutanus", ["Mutanus the Devourer"] = "mutanus", ["Mutanus le Dévoreur"] = "mutanus",
    -- La Prison
    [1696] = "targorr", ["Targorr the Dread"] = "targorr", ["Targorr le Terrifiant"] = "targorr",
    [1666] = "kam", ["Kam Deepfury"] = "kam",
    [1717] = "hamhock", ["Hamhock"] = "hamhock",
    [1716] = "thredd", ["Bazil Thredd"] = "thredd",
    [1663] = "dextren", ["Dextren Ward"] = "dextren",
    [1720] = "bruegal", ["Bruegal Ironknuckle"] = "bruegal", ["Bruegal Poing-de-Fer"] = "bruegal",
    -- Profondeurs de Brassenoire
    [4887] = "ghamoora", ["Ghamoo-ra"] = "ghamoora", ["Ghamoo-Ra"] = "ghamoora",
    [4831] = "sarevess", ["Lady Sarevess"] = "sarevess", ["Dame Sarevess"] = "sarevess",
    [6243] = "gelihast", ["Gelihast"] = "gelihast",
    [12902] = "lorgus", ["Lorgus Jett"] = "lorgus",
    [4832] = "kelris", ["Twilight Lord Kelris"] = "kelris", ["Seigneur du crépuscule Kelris"] = "kelris",
    [4829] = "akumai", ["Aku'mai"] = "akumai",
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
        e.npc = e.npc or b.npc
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
-- Ce qui vit sur certains trophées. Positions depuis le centre du cercle.
--   lueur : image additive qui respire ; grains : sources de feux follets ;
--   vapeur : sources de fumée ; eclats : reflets brefs sur le métal
local EFFETS = {
    thalnos = { lueur = { 0.30, 0.95, 1.5 }, grains = { { -6.2, -1 }, { 7.3, -2 } }, teinte = { 0.30, 0.68, 1 } },
    arugal = { lueur = { 0.20, 0.80, 1.1 }, grains = { { 5, -18 }, { 9, -20 } }, teinte = { 0.80, 0.38, 1 } },
    gilnid = { lueur = { 0.05, 0.45, 0.7 } },
    cuistot = { vapeur = { { -5, -9 }, { 4, -10 } } },
    vancleef = { eclats = { { -17.5, -22 }, { 17, -22 } } },
    mograine = { eclats = { { 18, -21 }, { -11, -15 } } },
    herod = { eclats = { { 2.5, -22 }, { 21, -5 } } },
    sneed = { eclats = { { -14, -15 }, { 13, -12 } } },
    tranchegriffe = { eclats = { { 9, -3 } } },
    argelaine = { eclats = { { -10, -19 } } },
    printeval = { eclats = { { -0.5, -13 } } },
    lorgnesilex = { lueur = { 0.15, 0.95, 1.3 }, grains = { { 3, -10 }, { -1, -5 } }, teinte = { 1, 0.50, 0.14 } },
    taragaman = { lueur = { 0.15, 0.85, 1.8 }, grains = { { -11, 7 }, { 11, 7 } }, teinte = { 1, 0.55, 0.18 } },
    bazzalan = { lueur = { 0.15, 0.95, 1.2 }, eclats = { { 19, -23 } } },
    serpentis = { lueur = { 0.20, 0.85, 1.0 }, grains = { { -1, -22 }, { 1, -19 } }, teinte = { 0.35, 1, 0.45 } },
    verdan = { lueur = { 0.05, 0.50, 0.8 }, grains = { { 2, -12 }, { 8, -22 } }, teinte = { 0.40, 1, 0.50 } },
    mutanus = { eclats = { { 19, -21 } } },
    kam = { eclats = { { -18, 18 } } },
    targorr = { eclats = { { -7, -14 } } },
    thredd = { eclats = { { -5.5, -20 } } },
    bruegal = { eclats = { { 6, -2 } } },
    sarevess = { eclats = { { 19, -23 }, { 22, -17 } } },
    lorgus = { lueur = { 0.10, 0.90, 2.0 } },
    kelris = { lueur = { 0.05, 0.60, 0.5 } },
    akumai = { lueur = { 0.05, 0.55, 0.7 }, eclats = { { -4, -2 } } },
}
-- Taille à l'écran : une arme de guerre déborde de l'écusson, un crâne non
local TAILLES = { mograine = 102, herod = 102, vancleef = 102, arugal = 92, tranchegriffe = 92, rhahkzor = 84,
    thalnos = 66, argelaine = 68, doan = 68, vishas = 68,
    bazzalan = 88, taragaman = 74, serpentis = 86, mutanus = 86, kam = 80, hamhock = 100, thredd = 68,
    targorr = 84, sarevess = 104, gelihast = 98, ghamoora = 90, lorgus = 70, akumai = 72 }
local W, page = nil, 1
local Rafraichir

-- ================= UN SOUVENIR EN GRAND =================
local function Voir(q, obtenu)
    local v = W.vue
    if not v then
        v = CreateFrame("Button", nil, W) -- le voile : un clic à côté referme
        v:SetPoint("TOPLEFT", W, "TOPLEFT", 6, -36)
        v:SetSize(640, 400)
        v:SetFrameLevel(W:GetFrameLevel() + 14)
        U.Aplat(v, 0, 0, 640, 400, 0.03, 0.015, 0.005, 0.66, "BACKGROUND")
        v:SetScript("OnClick", function() v:Hide() end)
        local c = CreateFrame("Button", nil, v)
        c:SetPoint("CENTER")
        c:SetSize(380, 232)
        c:SetScript("OnClick", function() v:Hide() end)
        v.papier = U.Image(c, 0, 0, 380, 232, T .. "UI\\carte_avis.tga", "BACKGROUND", 1)
        U.Image(c, 24, -24, 124, 124, T .. "Vignettes\\parchemin.tga", "ARTWORK", 1)
        v.img = U.Image(c, 28, -28, 116, 116, T .. "Vignettes\\parchemin.tga", "ARTWORK", 2)
        U.Image(c, 12, -12, 148, 148, T .. "UI\\avis_cadre.tga", "ARTWORK", 3)
        local function Encre(taille, r, g, b, x, largeur)
            local fs = U.Txt(c, taille, { r, g, b }, x, -20, largeur)
            fs:SetShadowOffset(0, 0)
            fs:SetJustifyH("LEFT")
            return fs
        end
        v.titre = Encre(16, 0.50, 0.08, 0.03, 172, 184)
        v.pnj = Encre(11, 0.42, 0.29, 0.14, 172, 184)
        v.nomA = Encre(9.5, 0.45, 0.29, 0.11, 172, 184)
        v.valA = Encre(12, 0.11, 0.06, 0.02, 172, 184)
        v.nomB = Encre(9.5, 0.45, 0.29, 0.11, 172, 184)
        v.valB = Encre(12, 0.11, 0.29, 0.07, 172, 184)
        v.mots = Encre(11.5, 0.42, 0.29, 0.14, 30, 322)
        v.trait = U.Aplat(c, 24, -168, 332, 1, 0.60, 0.42, 0.17, 0.75, "ARTWORK", 1)
        v.carte = c
        W.vue = v
    end
    v.img:SetTexture(T .. "Missions\\" .. q.id .. ".tga")
    pcall(v.img.SetDesaturated, v.img, not obtenu)
    v.img:SetAlpha(obtenu and 1 or 0.45)
    local y = -24
    local function Ligne(fs, txt, apres)
        fs:SetText(txt)
        fs:ClearAllPoints()
        fs:SetPoint("TOPLEFT", v.carte, "TOPLEFT", 172, y)
        y = y - math.ceil(fs:GetStringHeight() or 12) - apres
    end
    Ligne(v.titre, q.titre, 3)
    Ligne(v.pnj, q.pnj or L("Le camp Nesingwary"), 9)
    if obtenu then
        Ligne(v.nomA, L("SOUVENIR"), 2)
        Ligne(v.valA, q.recompense or q.titre, 8)
        Ligne(v.nomB, L("OBTENU LE"), 2)
        Ligne(v.valB, tostring(obtenu), 0)
    else
        local cible = (MHH_NOM_AFFICHAGE and MHH_NOM_AFFICHAGE[q.cible]) or q.cible or "?"
        Ligne(v.nomA, L("À GAGNER EN CHASSANT"), 2)
        Ligne(v.valA, cible .. (q.zone and ("\n" .. q.zone) or ""), 8)
        Ligne(v.nomB, L("SOUVENIR"), 2)
        Ligne(v.valB, q.recompense or "", 0)
    end
    -- la citation suit la plus longue des deux colonnes
    local bas = math.min(-168, y - 8)
    v.trait:ClearAllPoints()
    v.trait:SetPoint("TOPLEFT", v.carte, "TOPLEFT", 24, bas)
    v.mots:SetText(MHH_Insecable("« " .. (q.citation or "") .. " »"))
    v.mots:ClearAllPoints()
    v.mots:SetPoint("TOPLEFT", v.carte, "TOPLEFT", 30, bas - 10)
    local h = -bas + 10 + math.ceil(v.mots:GetStringHeight() or 30) + 22
    v.carte:SetHeight(h)
    v.papier:SetHeight(h)
    v:Show()
end

local function Creer()
    W = U.Fenetre("MHH_Trophees", 652, 446, L("SALLE DES TROPHÉES"), { 0.34, 0.20, 0.09 })
    U.Aplat(W, 5, -35, 642, 402, 0.78, 0.62, 0.30, 1, "BACKGROUND", 1)
    U.Image(W, 6, -36, 640, 400, T .. "Trophees\\salle.tga", "BACKGROUND", 2)
    local S = CreateFrame("Frame", nil, W) -- repère de la pièce
    S:SetPoint("TOPLEFT", W, "TOPLEFT", 6, -36)
    S:SetSize(640, 400)

    -- Le foyer : 32 images de flammes, fondues l'une dans l'autre. La lumière
    -- reprend la peinture là où elle est éclairée : le bois et la pierre
    -- s'avivent, pas l'air devant eux.
    local function Calque(nom, n, x, y, l, h)
        local t = S:CreateTexture(nil, "BORDER", nil, n)
        t:SetTexture(T .. "Trophees\\" .. nom .. ".tga")
        t:SetPoint("TOPLEFT", S, "TOPLEFT", x, y)
        t:SetSize(l, h)
        return t
    end
    local flammeA = Calque("flammes", 0, 0.25, -232.375, 63.5, 95.25)
    local flammeB = Calque("flammes", 1, 0.25, -232.375, 63.5, 95.25)
    local function Image(t, n)
        local c, l = n % 8, math.floor(n / 8)
        t:SetTexCoord((c * 128 + 0.5) / 1024, (c * 128 + 127.5) / 1024, (l * 128 + 0.5) / 512, (l * 128 + 127.5) / 512)
    end
    local lueurFeu = Calque("lueur_feu", 2, 0, 0, 640, 400)
    local lampes = { Calque("lueur_lanternes", 2, 0, 0, 320, 400), Calque("lueur_lanternes", 2, 320, 0, 320, 400) }
    lampes[1]:SetTexCoord(0, 0.5, 0, 1)
    lampes[2]:SetTexCoord(0.5, 1, 0, 1)
    lueurFeu:SetBlendMode("ADD")
    lampes[1]:SetBlendMode("ADD")
    lampes[2]:SetBlendMode("ADD")
    local meches = {}
    for i = 1, 2 do
        local m = S:CreateTexture(nil, "BORDER", nil, 3)
        m:SetTexture(T .. "Carte\\halo.tga")
        m:SetBlendMode("ADD")
        m:SetVertexColor(1, 0.80, 0.42)
        meches[i] = m
    end
    -- braises : naissent dans le foyer, meurent sous la voûte
    local braises = {}
    for i = 1, 16 do
        local b = S:CreateTexture(nil, "BORDER", nil, 3)
        b:SetTexture(T .. "Carte\\halo.tga")
        b:SetBlendMode("ADD")
        b:Hide()
        braises[i] = { t = b, age = -i * 0.35, vie = 0 }
    end
    -- bruit doux : un feu ne bat pas la mesure
    local function Alea(n) local v = math.sin(n * 127.1) * 43758.5453 return v - math.floor(v) end
    local function Bruit(t, graine)
        local n = math.floor(t)
        local f = t - n
        f = f * f * (3 - 2 * f)
        return Alea(n + graine) * (1 - f) + Alea(n + 1 + graine) * f
    end
    local age, derniere = 0, -1
    S:SetScript("OnUpdate", function(_, dt)
        dt = math.min(dt or 0, 0.1)
        age = age + dt
        local p = age * 17
        local n = math.floor(p) % 32
        if n ~= derniere then
            derniere = n
            Image(flammeA, n)
            Image(flammeB, (n + 1) % 32)
        end
        flammeB:SetAlpha(p - math.floor(p))
        lueurFeu:SetAlpha(0.14 + 0.50 * Bruit(age * 2.6, 11) + 0.28 * Bruit(age * 7.3, 57))
        for i, l in ipairs(lampes) do
            local k = 0.65 * Bruit(age * 1.7, i * 31) + 0.35 * Bruit(age * 5.3, i * 83)
            l:SetAlpha(0.08 + 0.74 * k)
            -- la flamme derrière le verre : elle s'étire, se tasse et penche
            local m = meches[i]
            m:SetSize(13 + 5 * k, 19 + 15 * k)
            m:SetPoint("CENTER", S, "TOPLEFT", (i == 1 and 139 or 542) + 2.4 * (Bruit(age * 2.9, i * 47) - 0.5), -(149 - 3 * k))
            m:SetAlpha(0.30 + 0.65 * k)
        end
        for i, b in ipairs(braises) do
            b.age = b.age + dt
            if b.age >= b.vie then
                if b.vie > 0 or b.age >= 0 then
                    b.age, b.vie = b.vie > 0 and -math.random() * 1.6 or 0, 0.9 + math.random() * 0.9
                    b.x, b.y, b.haut = 10 + math.random() * 42, 308 - math.random() * 14, 38 + math.random() * 20
                    b.pas, b.taille = math.random() * 6, 3.2 + math.random() * 2.6
                end
            end
            if b.age > 0 and b.vie > 0 and b.x then
                local k = b.age / b.vie
                b.t:ClearAllPoints()
                b.t:SetPoint("CENTER", S, "TOPLEFT", b.x + math.sin(k * 5 + b.pas) * 3.5, -(b.y - b.haut * k))
                b.t:SetSize(b.taille, b.taille)
                b.t:SetVertexColor(1, 0.72 - 0.38 * k, 0.30 - 0.22 * k, math.min(1, k * 8) * (1 - k) ^ 0.7)
                b.t:Show()
            else
                b.t:Hide()
            end
        end
    end)

    -- Les trophées eux-mêmes
    local function Animer(f, rang)
        local e = f.effet
        if not e then return end
        local z = f.echelle or 1
        if e.lueur then
            local a, b, v = e.lueur[1], e.lueur[2], e.lueur[3]
            f.lueur:SetAlpha(a + (b - a) * (0.75 * Bruit(age * v, rang * 17) + 0.25 * Bruit(age * v * 4, rang * 29)))
        end
        local sources = e.grains or e.vapeur
        if sources then
            for i, g in ipairs(f.grains) do
                local s = sources[i % #sources + 1]
                local k = (age * (e.vapeur and 0.22 or 0.38) + i * 0.27) % 1
                local x = s[1] + math.sin(k * 5 + i * 2) * (e.vapeur and 3 or 1.8)
                g:ClearAllPoints()
                g:SetPoint("CENTER", f, "CENTER", x * z, -s[2] * z + k * (e.vapeur and 17 or 15))
                if e.vapeur then
                    g:SetSize(7 + 11 * k, 7 + 11 * k)
                    g:SetVertexColor(0.86, 0.82, 0.76, 0.26 * math.sin(k * math.pi))
                else
                    g:SetSize(4.5 - 2.5 * k, 4.5 - 2.5 * k)
                    g:SetVertexColor(e.teinte[1], e.teinte[2], e.teinte[3], 0.85 * math.sin(k * math.pi))
                end
            end
        end
        if e.eclats then
            local p = (age + rang * 2.3) / 6.5 -- un reflet toutes les 6 secondes environ
            local k = (p - math.floor(p)) * 6.5 / 0.75
            if k < 1 then
                local s = e.eclats[math.floor(p) % #e.eclats + 1]
                local force = math.sin(k * math.pi)
                f.eclat:ClearAllPoints()
                f.eclat:SetPoint("CENTER", f, "CENTER", s[1] * z, -s[2] * z)
                f.eclat:SetSize(8 + 14 * force, 8 + 14 * force)
                f.eclat:SetAlpha(0.9 * force)
            else
                f.eclat:SetAlpha(0)
            end
        end
    end
    S:HookScript("OnUpdate", function()
        for rang, f in ipairs(W.plaques or {}) do
            if f.boss then Animer(f, rang) end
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
        -- anneau et étiquette passent devant
        local d = CreateFrame("Frame", nil, f)
        d:SetAllPoints()
        d:SetFrameLevel(f:GetFrameLevel() + 3)
        f.devant = d
        f.anneau = d:CreateTexture(nil, "ARTWORK")
        f.anneau:SetSize(92, 92)
        f.anneau:SetPoint("CENTER")
        f.marque = d:CreateTexture(nil, "OVERLAY", nil, 0) -- devant l'anneau
        f.lueur = d:CreateTexture(nil, "OVERLAY", nil, 1)
        f.lueur:SetBlendMode("ADD")
        f.lueur:SetSize(78, 78)
        f.lueur:SetPoint("CENTER")
        f.grains = {}
        for k = 1, 4 do
            f.grains[k] = d:CreateTexture(nil, "OVERLAY", nil, 1)
            f.grains[k]:SetTexture(T .. "Carte\\halo.tga")
        end
        f.eclat = d:CreateTexture(nil, "OVERLAY", nil, 1)
        f.eclat:SetTexture(T .. "Trophees\\eclat.tga")
        f.eclat:SetBlendMode("ADD")
        f.liseret = d:CreateTexture(nil, "OVERLAY", nil, 2) -- étiquette de métal
        f.liseret:SetSize(100, 16)
        f.liseret:SetPoint("CENTER", f, "TOPLEFT", 42, -81.5)
        f.nom = U.Txt(d, 8.5, U.CREME, 42, -80.5, 90, "CENTER")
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
        f.ombre = U.Image(f, -7, 6, 42, 42, T .. "Trophees\\ombre_vignette.tga", "BACKGROUND")
        local survol = f:CreateTexture(nil, "HIGHLIGHT")
        survol:SetAllPoints()
        survol:SetColorTexture(1, 0.85, 0.5, 0.16)
        f:SetScript("OnMouseUp", function(self) Voir(q, self.date) end)
        f.bord = U.Aplat(f, 0, 0, 24, 24, 0.45, 0.29, 0.14, 1, "ARTWORK", 0)
        f.papier = U.Image(f, 1, -1, 22, 22, T .. "Vignettes\\parchemin.tga", "ARTWORK", 1)
        f.img = U.Image(f, 2, -2, 20, 20, T .. "Missions\\" .. q.id .. ".tga", "ARTWORK", 2)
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
            GameTooltip:AddLine(L("Clic : voir en grand"), 0.6, 0.55, 0.45)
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
        if e then
            local metal = e.parfaits > 0 and "or" or "fer"
            f.anneau:SetTexture(T .. "Trophees\\cercle_" .. metal .. ".tga")
            f.liseret:SetTexture(T .. "Trophees\\etiquette_" .. metal .. ".tga")
            f.nom:SetText(e.nom)
            local objet = MARQUES[e.npc or 0] or MARQUES[e.nom]
            f.marque:SetTexture(T .. "Trophees\\" .. (objet or "marque") .. ".tga")
            local effet = EFFETS[objet or ""]
            f.effet = effet
            f.lueur:SetShown(effet ~= nil and effet.lueur ~= nil)
            if effet and effet.lueur then f.lueur:SetTexture(T .. "Trophees\\" .. objet .. "_lueur.tga") end
            for _, g in ipairs(f.grains) do
                g:SetShown(effet ~= nil and (effet.grains or effet.vapeur) ~= nil)
                g:SetBlendMode(effet and effet.vapeur and "BLEND" or "ADD")
            end
            f.eclat:SetShown(effet ~= nil and effet.eclats ~= nil)
            local taille = objet and (TAILLES[objet] or 78) or 58
            f.marque:SetSize(taille, taille)
            f.lueur:SetSize(taille, taille)
            f.echelle = taille / 78
            f.marque:ClearAllPoints()
            f.marque:SetPoint("CENTER", f, "CENTER", 0, objet and 0 or 2)
        end
    end
    local faites = DB() and DB().missions or {}
    for i, s in ipairs(W.souvenirs) do
        local fait = faites[s.id] or (exemple and i <= 3 and "31/12/26") or nil
        s.f.date = fait
        -- pas encore gagné : sa marque au fer sur la planche, rien d'autre
        for _, t in ipairs({ s.f.ombre, s.f.bord, s.f.papier }) do t:SetShown(fait ~= nil) end
        pcall(s.f.img.SetDesaturated, s.f.img, not fait)
        if fait then s.f.img:SetVertexColor(1, 1, 1, 1) else s.f.img:SetVertexColor(0.16, 0.10, 0.07, 0.60) end
    end
end

function MHH_OuvrirTrophees(test)
    if not DB() then return end
    exemple = nil
    if test then
        local function B(nom, lieu, kills, record, parfaits, k, npc)
            return { nom = nom, npc = npc, lieu = lieu, kills = kills, record = record, parfaits = parfaits, premiere = 1767200000 + k }
        end
        exemple = { B("Rhahk'Zor", "Les Mortemines", 3, 48, 3, 1), B("Sneed", "Les Mortemines", 2, 72, 0, 2),
            B("Gilnid", "Les Mortemines", 2, 55, 1, 3), B("M. Smite", "Les Mortemines", 2, 90, 0, 4), B("Edwin VanCleef", "Les Mortemines", 3, 134, 1, 5),
            B("Tranchegriffe", "Donjon d'Ombrecroc", 1, 48, 0, 6, 3886),
            B("Baron d'Argelaine", "Donjon d'Ombrecroc", 2, 55, 1, 7, 3887),
            B("Printeval", "Donjon d'Ombrecroc", 3, 62, 0, 8, 4278),
            B("Odo l'Aveugle", "Donjon d'Ombrecroc", 1, 69, 1, 9, 4279),
            B("Fenrus", "Donjon d'Ombrecroc", 2, 76, 0, 10, 4274),
            B("Archimage Arugal", "Donjon d'Ombrecroc", 3, 83, 1, 11, 4275),
            B("Vishas", "Monastère écarlate", 1, 90, 0, 12, 3983),
            B("Thalnos", "Monastère écarlate", 2, 97, 1, 13, 4543),
            B("Loksey", "Monastère écarlate", 3, 104, 0, 14, 3974),
            B("Doan", "Monastère écarlate", 1, 111, 1, 15, 6487),
            B("Herod", "Monastère écarlate", 2, 118, 0, 16, 3975),
            B("Mograine", "Monastère écarlate", 3, 125, 1, 17, 3976),
            B("Lorgnesilex", "Gouffre de Ragefeu", 1, 130, 0, 18, 11517),
            B("Taragaman l'Affameur", "Gouffre de Ragefeu", 2, 135, 1, 19, 11520),
            B("Jergosh l'Invocateur", "Gouffre de Ragefeu", 3, 140, 0, 20, 11518),
            B("Bazzalan", "Gouffre de Ragefeu", 1, 145, 1, 21, 11519),
            B("Dame Anacondra", "Cavernes des lamentations", 2, 150, 0, 22, 3671),
            B("Seigneur Cobrahn", "Cavernes des lamentations", 3, 155, 1, 23, 3669),
            B("Seigneur Pythas", "Cavernes des lamentations", 1, 160, 0, 24, 3670),
            B("Seigneur Serpentis", "Cavernes des lamentations", 2, 165, 1, 25, 3673),
            B("Verdan l'Immortel", "Cavernes des lamentations", 3, 170, 0, 26, 5775),
            B("Mutanus le Dévoreur", "Cavernes des lamentations", 1, 175, 1, 27, 3654),
            B("Targorr le Terrifiant", "La Prison", 2, 180, 0, 28, 1696),
            B("Kam Deepfury", "La Prison", 3, 185, 1, 29, 1666),
            B("Hamhock", "La Prison", 1, 190, 0, 30, 1717),
            B("Bazil Thredd", "La Prison", 2, 195, 1, 31, 1716),
            B("Dextren Ward", "La Prison", 3, 200, 0, 32, 1663),
            B("Bruegal Poing-de-Fer", "La Prison", 1, 205, 1, 33, 1720),
            B("Ghamoo-Ra", "Profondeurs de Brassenoire", 2, 210, 0, 34, 4887),
            B("Dame Sarevess", "Profondeurs de Brassenoire", 3, 215, 1, 35, 4831),
            B("Gelihast", "Profondeurs de Brassenoire", 1, 220, 0, 36, 6243),
            B("Lorgus Jett", "Profondeurs de Brassenoire", 2, 225, 1, 37, 12902),
            B("Seigneur du crépuscule Kelris", "Profondeurs de Brassenoire", 3, 230, 0, 38, 4832),
            B("Aku'mai", "Profondeurs de Brassenoire", 1, 235, 1, 39, 4829) }
    end
    if not W then Creer() end
    if W.vue then W.vue:Hide() end
    page = 1
    Rafraichir()
    W:Show()
end

SLASH_MHHTROPHEES1 = "/mhtrophees"
SlashCmdList.MHHTROPHEES = function(arg)
    MHH_OuvrirTrophees((arg or ""):lower():match("test") ~= nil)
end

-- bouton sur la page Boss, au bout du bandeau rouge
if MHH_pageBoss then
    local b = U.Bouton(MHH_pageBoss, 44 + 462, -46 - 7, 80, 18, L("Trophées"), function() MHH_OuvrirTrophees() end)
    b:SetFrameLevel(MHH_pageBoss:GetFrameLevel() + 20)
end
