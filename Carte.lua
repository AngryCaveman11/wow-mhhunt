-- MHHunt — Carte.lua : charger APRÈS Quete.lua
-- Carte de chasseur (façon carte de guilde MH) et fusée SOS.
local U = MHH_UI
local L = MHH_L or function(s) return s end
local PREFIXE = "MHHUNT"
local function DB() return MHH_DB end
local function Dire(m) DEFAULT_CHAT_FRAME:AddMessage("|cffffd100[MH Hunt]|r " .. m) end

pcall(function()
    if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then
        C_ChatInfo.RegisterAddonMessagePrefix(PREFIXE)
    elseif RegisterAddonMessagePrefix then
        RegisterAddonMessagePrefix(PREFIXE)
    end
end)

local function Envoyer(msg, canal, cible)
    local envoi = (C_ChatInfo and C_ChatInfo.SendAddonMessage) or SendAddonMessage
    if not envoi then return false end
    return pcall(envoi, PREFIXE, msg, canal, cible)
end

-- Ce qui vient d'un autre joueur est nettoyé : ni code couleur ni lien
local function Propre(s, n)
    s = tostring(s or ""):gsub("|", ""):gsub("[~%c]", "")
    if #s > n then s = s:sub(1, n):gsub("[\192-\255][\128-\191]*$", "") end
    return s
end
local function Nombre(s, max)
    return math.max(0, math.min(max or 9999999, math.floor(tonumber(s) or 0)))
end

local function IndexRang(points)
    local idx = 1
    for i, r in ipairs(MHH_RANGS or {}) do
        if points >= r.seuil then idx = i end
    end
    return idx
end

-- clé courte pour les messages entre joueurs <-> nom de l'arme
local ARMES = {
    ["Dagues"] = "dague", ["Epées"] = "epee", ["Epées à deux mains"] = "epee2m",
    ["Masses"] = "masse", ["Masses à deux mains"] = "masse2m",
    ["Haches"] = "hache", ["Haches à deux mains"] = "hache2m",
    ["Armes de pugilat"] = "poing", ["Armes d'hast"] = "hast", ["Arcs"] = "arc",
    ["Arbalètes"] = "arbalete", ["Bâtons"] = "baton", ["Baguettes"] = "baguette", ["Armes à feu"] = "fusil",
}
local NOM_ARME = {}
for nom, k in pairs(ARMES) do NOM_ARME[k] = nom end
-- seuls les décors peints à l'échelle d'un personnage (les enclos de la
-- ménagerie sont vus de trop loin)
local DECORS = { "campement", "vallee", "foret", "desert", "montagne", "volcan", "marais", "neige", "cote" }
local PEINT = {} -- Textures\\Carte
for _, k in ipairs(DECORS) do PEINT[k] = true end
local EST_DECOR = {}
for _, k in ipairs(DECORS) do EST_DECOR[k] = true end
-- poses : debout, salut, révérence, victoire, rugissement, garde-à-vous, danse
local POSES = { 0, 67, 66, 68, 74, 113, 69 }

-- WoW Forever : UnitName rend le prénom puis le nom de famille, là où les
-- autres versions rendent le royaume. Le joueur n'a jamais de royaume : une
-- seconde valeur sur lui veut donc dire qu'il y a des noms de famille.
local function NomComplet(unite)
    local prenom, suite = UnitName(unite)
    local _, famille = UnitName("player")
    if not prenom or not suite or suite == "" then return prenom end
    if famille and famille ~= "" then return prenom .. " " .. suite end
    return prenom .. "-" .. suite
end

-- ================= BOSS (page Boss, voir Boss.lua) =================
if MH_TEXTES and MH_TEXTES.en then
    for fr, en in pairs({
        ["Envoyer à"] = "Send to",
        [" boss vaincu"] = " boss slain", [" boss vaincus"] = " bosses slain",
        [" victoire"] = " kill", [" victoires"] = " kills",
        [" sans mort"] = " deathless", ["Dernier : "] = "Latest: ",
        ["Aucun boss vaincu"] = "No boss slain yet",
        ["Les donjons et raids t'attendent"] = "Dungeons and raids await",
    }) do
        MH_TEXTES.en[fr] = MH_TEXTES.en[fr] or en
    end
end

-- boss différents, victoires, victoires sans mort, puis le dernier vaincu et
-- son meilleur temps
local function MesBoss(d)
    local r = { n = 0, victoires = 0, parfaits = 0, nom = "", record = 0 }
    local vus, date = {}, -1
    for cle, b in pairs(d.boss or {}) do
        local id = tostring(cle):match("^%d+") or cle
        if not vus[id] then vus[id] = true r.n = r.n + 1 end
        r.victoires = r.victoires + (b.kills or 0)
        r.parfaits = r.parfaits + (b.parfaits or 0)
        if (b.derniere or 0) > date then
            date, r.nom, r.record = b.derniere or 0, b.nom or "", b.record or 0
        end
    end
    return r
end

-- ================= MA CARTE =================
local function MaCarte()
    local d = DB()
    local c = { nom = NomComplet("player"), points = d.points or 0, niveau = UnitLevel("player") or 0 }
    c.rang = IndexRang(c.points)
    c.classe = select(2, UnitClass("player")) or ""
    local proies, total = {}, 0
    for nom, v in pairs(d.chasses or {}) do
        local k = type(v) == "table" and v.kills or 0
        if k > 0 then
            total = total + k
            if not (MHH_EstNonRare and MHH_EstNonRare(nom)) then
                proies[#proies + 1] = { nom = nom, n = k }
            end
        end
    end
    table.sort(proies, function(a, b) if a.n ~= b.n then return a.n > b.n end return a.nom < b.nom end)
    c.chasses, c.proies = total, { proies[1], proies[2], proies[3] }
    local captures, couronnes = 0, 0
    for _ in pairs(d.menagerie or {}) do captures = captures + 1 end
    for _, v in pairs(d.couronnes or {}) do if v.dor then couronnes = couronnes + 1 end end
    c.captures, c.couronnes = captures, couronnes
    local arme, n = "", 0
    for a, k in pairs(d.armes or {}) do if k > n then arme, n = a, k end end
    c.arme = arme
    c.titre = (MHH_TitreCourant and MHH_TitreCourant()) or ""
    c.derniere = d.dernierePriseNom or ""
    if MHH_EstNonRare and MHH_EstNonRare(c.derniere) then c.derniere = "" end
    c.cadre = d.finitions and d.finitions.carte or ""
    local armes = {}
    for a, k in pairs(d.armes or {}) do
        if ARMES[a] and k > 0 then armes[#armes + 1] = { nom = a, n = k } end
    end
    table.sort(armes, function(a, b) if a.n ~= b.n then return a.n > b.n end return a.nom < b.nom end)
    c.armes = { armes[1], armes[2], armes[3] }
    c.argent, c.mini = 0, 0
    for _, v in pairs(d.couronnes or {}) do
        if v.argent then c.argent = c.argent + 1 end
        if v.mini then c.mini = c.mini + 1 end
    end
    c.succes = 0
    for _ in pairs(d.succes or {}) do c.succes = c.succes + 1 end
    -- le compagnon : le pensionnaire le plus attaché
    local lien = -1
    c.compagnon = ""
    for nom, m in pairs(d.menagerie or {}) do
        local v = m.affinite or 0
        if v > lien or (v == lien and nom < c.compagnon) then c.compagnon, lien = nom, v end
    end
    c.boss = MesBoss(d)
    local reglage = d.carte or {}
    c.decor = EST_DECOR[reglage.decor] and reglage.decor or "campement"
    c.pose = reglage.pose or 1
    return c
end

local function Coder(c)
    local p = {}
    for i = 1, 3 do
        local v = c.proies[i]
        p[i] = v and (Propre(v.nom, 26):gsub("[:;]", "") .. ":" .. v.n) or ""
    end
    local msg = table.concat({ "C2", c.rang, c.points, c.chasses, c.captures, c.couronnes, c.niveau,
        c.classe, Propre(c.titre, 30), Propre(c.arme, 20), table.concat(p, ";"), Propre(c.derniere, 26), c.cadre, c.decor, c.argent, c.mini, c.succes, "" , "" }, "~")
    -- les champs longs ne partent que s'il reste de la place (255 octets)
    local armes = {}
    for _, a in ipairs(c.armes) do armes[#armes + 1] = ARMES[a.nom] .. ":" .. a.n end
    msg = msg:sub(1, -2)
    local fin = table.concat(armes, ";") .. "~" .. Propre(c.compagnon, 26)
    -- les boss, en dernier : les versions d'avant ignorent ce champ
    local b = c.boss
    local chiffres = "~" .. b.n .. ":" .. b.victoires .. ":" .. b.parfaits
    local dernier = b.nom ~= "" and (":" .. b.record .. ":" .. Propre(b.nom, 26):gsub("[:;]", "")) or ""
    if #msg + #fin + #chiffres + #dernier <= 255 then msg = msg .. fin .. chiffres .. dernier
    elseif #msg + #fin + #chiffres <= 255 then msg = msg .. fin .. chiffres
    elseif #msg + #chiffres + 1 <= 255 then msg = msg .. "~" .. chiffres end
    if #msg > 255 then msg = msg:sub(1, 255):gsub("[\192-\255][\128-\191]*$", "") end
    return msg
end

local function Decoder(msg, expediteur)
    local t = {}
    for champ in (msg .. "~"):gmatch("([^~]*)~") do t[#t + 1] = champ end
    if t[1] ~= "C2" or #t < 12 then return nil end
    local c = { nom = Propre(expediteur, 40), rang = math.max(1, Nombre(t[2], #(MHH_RANGS or { 1 }))),
        points = Nombre(t[3]), chasses = Nombre(t[4]), captures = Nombre(t[5], 999), couronnes = Nombre(t[6], 999),
        niveau = Nombre(t[7], 99), classe = Propre(t[8], 12):upper(), titre = Propre(t[9], 30),
        arme = Propre(t[10], 20), derniere = Propre(t[12], 26), cadre = Propre(t[13], 10), proies = {}, armes = {},
        decor = EST_DECOR[t[14]] and t[14] or "campement", argent = Nombre(t[15], 999), mini = Nombre(t[16], 999),
        succes = Nombre(t[17], 999), compagnon = Propre(t[19], 26), pose = 1 }
    for k, n in (t[18] or ""):gmatch("(%w+):(%d+)") do
        if NOM_ARME[k] and #c.armes < 3 then c.armes[#c.armes + 1] = { nom = NOM_ARME[k], n = Nombre(n) } end
    end
    local n, v, p, suite = (t[20] or ""):match("^(%d+):(%d+):(%d+)(.*)$")
    if n then
        local record, nomB = suite:match("^:(%d+):(.+)$")
        c.boss = { n = Nombre(n, 999), victoires = Nombre(v, 99999), parfaits = Nombre(p, 99999),
            nom = Propre(nomB, 26), record = Nombre(record, 7200) }
    end
    for nom, n in t[11]:gmatch("([^:;]+):(%d+)") do
        if #c.proies < 3 then c.proies[#c.proies + 1] = { nom = Propre(nom, 26), n = Nombre(n) } end
    end
    return c
end

-- ================= LA FENÊTRE =================
local W, courant, rang = nil, nil, 0 -- rang : 0 = moi, i = i-ème carte reçue

local T = "Interface\\AddOns\\MHHunt\\Textures\\"

-- panneau sombre translucide à liseré d'or, posé sur le décor
local function Panneau(p, x, y, w, h, titre)
    U.Aplat(p, x, y, w, h, 0.09, 0.05, 0.02, 0.80, "BACKGROUND", 1)
    U.Aplat(p, x, y, w, 1, 0.78, 0.62, 0.30, 0.9, "BORDER")
    U.Aplat(p, x, y - h + 1, w, 1, 0.78, 0.62, 0.30, 0.9, "BORDER")
    for _, c in ipairs({ { x, y }, { x + w - 3, y }, { x, y - h + 3 }, { x + w - 3, y - h + 3 } }) do
        U.Aplat(p, c[1], c[2], 3, 3, 0.95, 0.80, 0.42, 1, "ARTWORK")
    end
    if titre then
        U.Aplat(p, x + 1, y - 1, w - 2, 15, 0.42, 0.15, 0.08, 0.95, "BORDER", 1)
        U.Txt(p, 9.5, U.CREME, x + w / 2, y - 9, nil, "CENTER"):SetText(titre)
    end
end

-- zone survolable sur une vignette : le nom de la bête et son nombre de prises
local function Bulle(P, x, y, taille)
    local z = CreateFrame("Frame", nil, P)
    z:SetPoint("TOPLEFT", P, "TOPLEFT", x, y)
    z:SetSize(taille, taille)
    z:EnableMouse(true)
    z:SetScript("OnEnter", function(self)
        if not self.bete then return end
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(U.Affiche(self.bete))
        if self.n then GameTooltip:AddLine(self.n .. L(" prises"), 0.87, 0.74, 0.49) end
        GameTooltip:Show()
    end)
    z:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return z
end

-- bouton à plat, fondu dans la barre du bas
local function Onglet(p, x, y, w, libelle, clic)
    local b = CreateFrame("Button", nil, p)
    b:SetPoint("TOPLEFT", p, "TOPLEFT", x, y)
    b:SetSize(w, 24)
    -- cartouche de bois en trois morceaux : les bouts ne sont pas étirés
    local BOUT, morceaux = 10, {}
    for i, m in ipairs({ { 0, BOUT, 0, 0.125 }, { BOUT, w - 2 * BOUT, 0.125, 0.875 }, { w - BOUT, BOUT, 0.875, 1 } }) do
        local t = b:CreateTexture(nil, "ARTWORK")
        t:SetPoint("TOPLEFT", b, "TOPLEFT", m[1], 0)
        t:SetSize(m[2], 24)
        t:SetTexCoord(m[3], m[4], 0, 1)
        morceaux[i] = t
    end
    local function Bois(survol)
        for _, t in ipairs(morceaux) do
            t:SetTexture(T .. "UI\\" .. (survol and "cartouche_actif" or "cartouche") .. ".tga")
        end
    end
    Bois(false)
    b.lbl = U.Txt(b, w < 30 and 15 or 11.5, U.CREME, w / 2, -12, nil, "CENTER")
    b.lbl:SetText(libelle)
    b:SetScript("OnEnter", function() Bois(true) end)
    b:SetScript("OnLeave", function() Bois(false) end)
    b:SetScript("OnHide", function() Bois(false) end)
    b:SetScript("OnClick", clic)
    return b
end

-- ================= LE DÉCOR VIT =================
-- Feu, lanternes, lucioles, feuilles, oiseaux... entre le décor et les modèles.
-- Positions en points du décor (568 x 320), depuis son coin haut gauche.
local alea = math.random
local function Entre(a, b) return a + (b - a) * alea() end

local FEU = { 198, 188 }
local LANTERNES = { { 48, 129 }, { 79, 119 }, { 110, 129 }, { 170, 140 }, { 186, 141 }, { 210, 146 },
    { 238, 148 }, { 277, 133 }, { 290, 127 }, { 322, 146 } }
local AMBIANCES = {
    campement = { feu = true, lanternes = true, braises = 14 },
    vallee = { oiseaux = 4, poussieres = 16 },
    foret = { lucioles = 16, feuilles = 9, brume = 2 },
    desert = { oiseaux = 2, poussieres = 34 },
    marais = { lucioles = 12, brume = 4 },
    montagne = { neige = 34 },
    neige = { neige = 40 },
    cote = { oiseaux = 5, poussieres = 10, brume = 1 },
    volcan = { braises = 26, brume = 2, brumeTeinte = { 0.20, 0.10, 0.08 } },
}

local function Animer(W, decor)
    local V = W.vie
    if not V then
        V = CreateFrame("Frame", nil, W)
        V:SetAllPoints(W)
        V:SetFrameLevel(W:GetFrameLevel() + 1) -- sous les modèles et les panneaux
        V.pool, V.actifs, V.t = {}, {}, 0
        W.vie = V
        V:SetScript("OnUpdate", function(self, dt)
            dt = math.min(dt or 0, 0.1)
            self.t = self.t + dt
            for i = 1, #self.actifs do
                local g = self.actifs[i]
                g.maj(g, dt, self.t)
            end
        end)
    end
    for _, t in ipairs(V.pool) do t:Hide() end
    V.actifs = {}
    local n = 0
    local function Grain(fichier, lueur, maj)
        n = n + 1
        local t = V.pool[n]
        if not t then
            t = V:CreateTexture(nil, "ARTWORK")
            V.pool[n] = t
        end
        t:SetTexture(T .. (fichier == "halo" and "Carte\\" or "Vie\\") .. fichier .. ".tga")
        t:SetBlendMode(lueur and "ADD" or "BLEND")
        t:SetAlpha(1)
        t:Show()
        local g = { tex = t, maj = maj, phase = Entre(0, 6.28) }
        V.actifs[#V.actifs + 1] = g
        return g
    end
    local function Poser(g, x, y, w, h)
        g.tex:SetSize(w, h or w)
        g.tex:ClearAllPoints()
        g.tex:SetPoint("CENTER", W, "TOPLEFT", 6 + x, -36 - y)
    end
    local a = AMBIANCES[decor]
    if not a then return end
    local FEU = type(a.feu) == "table" and a.feu or FEU -- place du feu dans l'image

    local function Lueur(x, y, taille, r, v, b, force, vit, ecrase)
        local g = Grain("halo", true, function(g, _, t)
            local k = 0.78 + 0.16 * math.sin(t * vit + g.phase) + 0.09 * math.sin(t * vit * 2.7 + g.phase * 3)
            g.tex:SetVertexColor(r, v, b, force * k)
            Poser(g, x, y, taille * (0.94 + 0.08 * k), taille * (ecrase or 1) * (0.94 + 0.08 * k))
        end)
        g.maj(g, 0, 0)
    end
    if a.feu then
        -- la clarté s'étale au sol, plus large que haute : pas de dôme
        Lueur(FEU[1], FEU[2] + 6, 190, 1.0, 0.46, 0.10, 0.30, 5.5, 0.48)
        Lueur(FEU[1], FEU[2] - 3, 54, 1.0, 0.68, 0.22, 0.48, 9, 0.85)
        Lueur(FEU[1], FEU[2] - 6, 24, 1.0, 0.90, 0.50, 0.55, 13)
    end
    if a.lanternes then
        for _, p in ipairs(LANTERNES) do Lueur(p[1], p[2], 30, 1.0, 0.66, 0.22, 0.50, Entre(1.6, 3.2)) end
    end

    -- braises : montent du feu (ou du sol au volcan) et s'éteignent
    for i = 1, a.braises or 0 do
        local function Naitre(g, age)
            if a.feu then g.x, g.y, g.duree = FEU[1] + Entre(-9, 9), FEU[2] - 6, Entre(1.4, 3.2)
            else g.x, g.y, g.duree = Entre(10, 320), Entre(220, 310), Entre(2.5, 5.5) end
            g.age, g.vy, g.vx, g.taille = age or 0, Entre(18, 38), Entre(-6, 6), Entre(3, 6)
        end
        local g = Grain("point", true, function(g, dt, t)
            g.age = g.age + dt
            if g.age > g.duree then Naitre(g) end
            local k = g.age / g.duree
            g.tex:SetVertexColor(1.0, 0.62 - 0.3 * k, 0.15, 1 - k)
            Poser(g, g.x + g.vx * g.age + 4 * math.sin(t * 3 + g.phase), g.y - g.vy * g.age, g.taille)
        end)
        Naitre(g, Entre(0, 1.4))
        g.maj(g, 0, 0)
    end

    -- lucioles : errent et clignotent
    for i = 1, a.lucioles or 0 do
        local x, y = Entre(20, 320), Entre(90, 280)
        local vx, vy, taille = Entre(0.25, 0.7), Entre(0.3, 0.9), Entre(5, 9)
        local g = Grain("point", true, function(g, _, t)
            local eclat = math.max(0, math.sin(t * 1.3 + g.phase * 2))
            g.tex:SetVertexColor(0.80, 1.0, 0.40, 0.15 + 0.80 * eclat)
            Poser(g, x + 22 * math.sin(t * vx + g.phase), y + 12 * math.sin(t * vy + g.phase * 1.7), taille)
        end)
        g.maj(g, 0, 0)
    end

    -- poussières dorées qui dérivent dans la lumière
    for i = 1, a.poussieres or 0 do
        local x0, y, v, taille = Entre(0, 568), Entre(120, 300), Entre(4, 12), Entre(2, 5)
        local g = Grain("point", true, function(g, _, t)
            local x = (x0 + v * t) % 568
            g.tex:SetVertexColor(1.0, 0.90, 0.62, 0.20 + 0.25 * math.abs(math.sin(t * 0.8 + g.phase)))
            Poser(g, x, y + 6 * math.sin(t * 0.6 + g.phase), taille)
        end)
        g.maj(g, 0, 0)
    end

    -- feuilles qui tombent en se balançant
    for i = 1, a.feuilles or 0 do
        local x, y0, v, taille = Entre(10, 320), Entre(0, 320), Entre(16, 30), Entre(6, 10)
        local g = Grain("point", false, function(g, _, t)
            local y = (y0 + v * t) % 300
            local bascule = math.sin(t * 1.8 + g.phase)
            g.tex:SetVertexColor(0.55, 0.62, 0.18, math.min(0.9, y / 40, (300 - y) / 40))
            Poser(g, x + 18 * math.sin(t * 0.9 + g.phase), y, taille, math.max(2, taille * 0.45 * math.abs(bascule) + 2))
        end)
        g.maj(g, 0, 0)
    end

    for i = 1, a.neige or 0 do
        local x, y0, v, taille = Entre(0, 560), Entre(0, 320), Entre(14, 34), Entre(2, 5)
        local g = Grain("point", false, function(g, _, t)
            g.tex:SetVertexColor(1, 1, 1, 0.75)
            Poser(g, x + 10 * math.sin(t * 0.7 + g.phase), (y0 + v * t) % 316, taille)
        end)
        g.maj(g, 0, 0)
    end

    -- nappes de brume, très légères, qui glissent
    for i = 1, a.brume or 0 do
        local c = a.brumeTeinte or { 0.82, 0.88, 0.80 }
        local x0, y, v = Entre(0, 340), Entre(200, 270), Entre(5, 11)
        local g = Grain("point", false, function(g, _, t)
            local x = 80 + (x0 + v * t) % 300
            g.tex:SetVertexColor(c[1], c[2], c[3], 0.16 * math.min(1, (x - 80) / 60, (380 - x) / 60))
            Poser(g, x, y, 190, 46)
        end)
        g.maj(g, 0, 0)
    end

    -- un vol d'oiseaux au loin
    for i = 1, a.oiseaux or 0 do
        local y, dx, taille = Entre(30, 90), i * Entre(14, 26), Entre(9, 14)
        local g = Grain("oiseau1", false, function(g, _, t)
            local x = (dx + 22 * t) % 640 - 30
            local haut = math.floor((t * 4 + g.phase) % 2) == 0
            g.tex:SetTexture(T .. "Vie\\" .. (haut and "oiseau1" or "oiseau2") .. ".tga")
            g.tex:SetVertexColor(1, 1, 1, (x > 0 and x < 556) and 0.75 or 0)
            Poser(g, math.max(0, math.min(560, x)), y + 7 * math.sin(t * 0.7 + g.phase), taille)
        end)
        g.maj(g, 0, 0)
    end
end

-- Lumière des modèles accordée au décor (nil = lumière du jeu)
local LUMIERES = {
    neige = { amb = { 0.55, 0.64, 0.86 }, fa = 0.85, dir = { 1.0, 0.74, 0.52 }, fd = 0.70 },
}
local LUMIERE_NEUTRE = { amb = { 1, 1, 1 }, fa = 0.70, dir = { 1, 0.96, 0.86 }, fd = 0.80 }

local function Eclairer(m, l)
    if not m or not m.SetLight then return end
    -- la forme de SetLight change d'un client à l'autre : on essaie les deux
    local ok = CreateColor and CreateVector3D and pcall(m.SetLight, m, true, {
        omnidirectional = false, point = CreateVector3D(-0.4, 0.8, -0.45),
        ambientIntensity = l.fa, ambientColor = CreateColor(l.amb[1], l.amb[2], l.amb[3]),
        diffuseIntensity = l.fd, diffuseColor = CreateColor(l.dir[1], l.dir[2], l.dir[3]),
    })
    if not ok then
        pcall(m.SetLight, m, true, false, -0.4, 0.8, -0.45,
            l.fa, l.amb[1], l.amb[2], l.amb[3], l.fd, l.dir[1], l.dir[2], l.dir[3])
    end
end

-- congères devant les pieds et flocons au premier plan
local function PremierPlan(W)
    local f = CreateFrame("Frame", nil, W)
    f:SetAllPoints(W)
    f:SetFrameLevel(W:GetFrameLevel() + 6)
    local c = U.Image(f, 6, -36, 568, 320, T .. "Carte\\neige_devant.tga", "ARTWORK", 1)
    c:SetAlpha(0.97)
    local flocons = {}
    for i = 1, 18 do
        local t = f:CreateTexture(nil, "ARTWORK", nil, 2)
        t:SetTexture(T .. "Vie\\point.tga")
        flocons[i] = { t = t, x = math.random(8, 320), y = math.random(0, 316),
            v = math.random(24, 48), c = math.random(3, 6) }
    end
    local age = 0
    f:SetScript("OnUpdate", function(_, dt)
        age = age + math.min(dt or 0, 0.1)
        for i, g in ipairs(flocons) do
            g.t:SetSize(g.c, g.c)
            g.t:SetVertexColor(1, 1, 1, 0.6)
            g.t:ClearAllPoints()
            g.t:SetPoint("CENTER", W, "TOPLEFT", 6 + g.x + 9 * math.sin(age * 0.8 + i), -36 - (g.y + g.v * age) % 316)
        end
    end)
    return f
end

local function Accorder(W, decor)
    local neige = decor == "neige"
    if neige and not W.devant then W.devant = PremierPlan(W) end
    if W.devant then W.devant:SetShown(neige) end
    -- dans la neige, les ombres sont bleues et fuient le couchant
    for _, o in ipairs(W.ombres) do
        o.t:ClearAllPoints()
        o.t:SetPoint("TOPLEFT", W, "TOPLEFT", o.x + (neige and -14 or 0), o.y)
        o.t:SetWidth(o.w * (neige and 1.15 or 1))
        if neige then o.t:SetVertexColor(0.04, 0.07, 0.18, o.a)
        else o.t:SetVertexColor(0.03, 0.015, 0, o.a) end
    end
    -- un contact serré sous chaque patte du compagnon (dans la neige)
    if neige and not W.pattes then
        W.pattes = {}
        for i, p in ipairs({ { 213, -321, 54, 15 }, { 273, -317, 50, 13 } }) do
            local t = U.Image(W, p[1] - p[3] / 2, p[2] + p[4] / 2, p[3], p[4], T .. "Carte\\ombre.tga", "ARTWORK", 5)
            t:SetVertexColor(0.02, 0.04, 0.12, 0.95)
            W.pattes[i] = t
        end
    end
    for _, t in ipairs(W.pattes or {}) do t:SetShown(neige and W.compagnon:IsShown()) end
    local l = LUMIERES[decor]
    if l or W.eclaire then
        W.eclaire = l ~= nil
        Eclairer(W.modele, l or LUMIERE_NEUTRE)
        Eclairer(W.compagnon, l or LUMIERE_NEUTRE)
    end
end

local function Creer()
    W = U.Fenetre("MHH_CarteChasseur", 580, 392, L("CARTE DE CHASSEUR"))
    -- le décor du fond
    W.lisere = U.Aplat(W, 5, -35, 570, 322, 0.78, 0.62, 0.30, 1, "ARTWORK", 0)
    W.decor = U.Image(W, 6, -36, 568, 320, nil, "ARTWORK", 2)
    -- ombres de contact, sous les pieds : une large et douce, un cœur plus dense
    W.ombres = {}
    local function Ombre(cx, cy, w, h, a, n)
        local t = U.Image(W, cx - w / 2, cy + h / 2, w, h, T .. "Carte\\ombre.tga", "ARTWORK", n)
        t:SetVertexColor(0.03, 0.015, 0, a)
        W.ombres[#W.ombres + 1] = { t = t, x = cx - w / 2, y = cy + h / 2, w = w, a = a }
        return t
    end
    W.sol = Ombre(96, -330, 160, 36, 0.70, 3)
    Ombre(96, -330, 94, 17, 0.85, 4)
    W.sol2 = Ombre(247, -321, 132, 30, 0.70, 3)
    W.sol2b = Ombre(247, -321, 80, 15, 0.85, 4)
    W.embleme = U.Image(W, 46, -130, 160, 160, nil, "ARTWORK", 4)
    -- le chasseur et son compagnon
    local function Modele(x, y, w, h, niveau)
        local m = CreateFrame("PlayerModel", nil, W)
        m:SetPoint("TOPLEFT", W, "TOPLEFT", x, y)
        m:SetSize(w, h)
        m:SetFrameLevel(W:GetFrameLevel() + niveau)
        return m
    end
    -- deux cases côte à côte, sans recouvrement
    W.modele = Modele(6, -123, 176, 243, 2)
    W.compagnon = Modele(178, -186, 136, 156, 5) -- devant le chasseur
    local P = CreateFrame("Frame", nil, W)
    P:SetAllPoints(W)
    P:SetFrameLevel(W:GetFrameLevel() + 6)
    W.P = P

    -- nom, en haut à gauche
    Panneau(P, 14, -44, 240, 42)
    W.nom = U.Txt(P, 18, U.CREME, 134, -50, 226, "TOP")
    W.titreJ = U.Txt(P, 10, U.OR, 134, -70, 226, "TOP")
    W.nomCompagnon = U.Txt(P, 10, U.CREME, 248, -346, nil, "CENTER")

    -- boss de donjon et de raid, sous le nom
    local B = CreateFrame("Frame", nil, P)
    B:SetAllPoints(P)
    W.boss = B
    Panneau(B, 14, -89, 240, 32)
    U.Image(B, 19, -94, 22, 22, "Interface\\Icons\\INV_Misc_Head_Dragon_01", "ARTWORK"):SetTexCoord(0.08, 0.92, 0.08, 0.92)
    W.bossTotal = U.Txt(B, 10, U.CREME, 47, -94, 202)
    W.bossDernier = U.Txt(B, 9, U.OR, 47, -107, 202)
    for _, t in ipairs({ W.bossTotal, W.bossDernier }) do pcall(function() t:SetWordWrap(false) end) end

    -- rang : emblème, niveau en grand, progression
    Panneau(P, 316, -44, 250, 66)
    W.medaille = U.Image(P, 320, -48, 58, 58, nil, "OVERLAY")
    W.rang = U.Txt(P, 13, U.CREME, 386, -53, 130)
    U.Txt(P, 9, U.OR, 540, -52, nil, "TOP"):SetText(L("NIVEAU"))
    W.niveau = U.Txt(P, 22, U.CREME, 540, -64, nil, "TOP")
    U.Aplat(P, 386, -76, 124, 7, 0.30, 0.20, 0.10, 1, "ARTWORK")
    W.jauge = U.Aplat(P, 386, -76, 1, 7, 0.55, 0.82, 0.25, 1, "OVERLAY")
    W.suite = U.Txt(P, 9, U.OR, 386, -90, 178) -- sur une seule ligne

    -- chiffres
    Panneau(P, 316, -116, 250, 42)
    W.cases = {}
    for i, lib in ipairs({ L("Points"), L("Chasses"), L("Captures"), L("Succès") }) do
        local x = 316 + (i - 1) * 62.5 + 31
        U.Txt(P, 9, U.OR, x, -121, nil, "TOP"):SetText(lib)
        W.cases[i] = U.Txt(P, 15, U.CREME, x, -135, nil, "TOP")
    end

    -- arsenal : trois armes favorites avec leur part
    Panneau(P, 316, -164, 250, 80, L("ARMES DE PRÉDILECTION"))
    W.armes = {}
    for i = 1, 3 do
        local y = -182 - (i - 1) * 20
        local l = { img = U.Image(P, 322, y, 18, 18), nom = U.Txt(P, 9.5, U.CREME, 346, y - 4, 104),
            n = U.Txt(P, 10, U.OR, 558, y - 4, nil, "TOPRIGHT") }
        l.fond = U.Aplat(P, 456, y - 6, 74, 6, 0.30, 0.20, 0.10, 1, "ARTWORK")
        l.barre = U.Aplat(P, 456, y - 6, 1, 6, 0.90, 0.68, 0.25, 1, "OVERLAY")
        W.armes[i] = l
    end

    -- proies
    Panneau(P, 316, -250, 250, 74, L("PROIES FAVORITES"))
    W.proies = {}
    for i = 1, 3 do
        local x = 322 + (i - 1) * 50
        U.Aplat(P, x, -269, 40, 40, 0.78, 0.62, 0.30, 1, "ARTWORK", 1)
        U.Aplat(P, x + 1, -270, 38, 38, 0.93, 0.86, 0.68, 1, "ARTWORK", 2)
        W.proies[i] = { bulle = Bulle(P, x, -269, 40), img = U.Image(P, x + 2, -271, 36, 36, nil, "ARTWORK", 4),
            n = U.Txt(P, 9.5, U.CREME, x + 20, -311, nil, "TOP") }
    end
    U.Aplat(P, 474, -268, 1, 52, 0.78, 0.62, 0.30, 0.6, "ARTWORK")
    U.Txt(P, 9, U.OR, 520, -268, nil, "TOP"):SetText(L("Dernière"))
    U.Aplat(P, 501, -279, 38, 38, 0.78, 0.62, 0.30, 1, "ARTWORK", 1)
    U.Aplat(P, 502, -280, 36, 36, 0.93, 0.86, 0.68, 1, "ARTWORK", 2)
    W.derImg = U.Image(P, 503, -281, 34, 34, nil, "ARTWORK", 4)
    W.derBulle = Bulle(P, 501, -279, 38)

    -- couronnes
    Panneau(P, 316, -330, 250, 22)
    W.couronnes = {}
    for i, teinte in ipairs({ { 1, 0.79, 0.20 }, { 0.86, 0.89, 0.94 }, { 0.82, 0.48, 0.26 } }) do
        local x = 334 + (i - 1) * 80
        local t = U.Image(P, x, -333, 16, 16, T .. "Couronnes\\couronne.tga")
        t:SetVertexColor(teinte[1], teinte[2], teinte[3], 1)
        W.couronnes[i] = U.Txt(P, 11, U.CREME, x + 22, -335)
    end

    -- barre du bas, dans le même bois que les panneaux : navigation, réglages, envoi
    Panneau(P, 6, -359, 568, 28)
    W.avant = Onglet(P, 10, -361, 24, "‹", function() MHH_Carte(rang - 1) end)
    W.moi = Onglet(P, 36, -361, 80, L("Ma carte"), function() MHH_Carte(0) end)
    W.apres = Onglet(P, 118, -361, 24, "›", function() MHH_Carte(rang + 1) end)
    W.fondBtn = Onglet(P, 158, -361, 68, L("Décor"), function()
        local d = DB()
        d.carte = d.carte or {}
        local suivant = 1
        for i, k in ipairs(DECORS) do if k == (d.carte.decor or "campement") then suivant = i % #DECORS + 1 end end
        d.carte.decor = DECORS[suivant]
        MHH_Carte(0)
    end)
    W.poseBtn = Onglet(P, 230, -361, 62, L("Pose"), function()
        local d = DB()
        d.carte = d.carte or {}
        d.carte.pose = (d.carte.pose or 1) % #POSES + 1
        MHH_Carte(0)
    end)
    local envoyer = U.Txt(P, 10.5, U.OR, 336, -373, nil, "CENTER")
    envoyer:SetText(L("Envoyer à"))
    W.envois = {
        Onglet(P, 370, -361, 62, L("Cible"), function() MHH_EnvoyerCarte("cible") end),
        Onglet(P, 436, -361, 64, L("Groupe"), function() MHH_EnvoyerCarte("groupe") end),
        Onglet(P, 504, -361, 66, L("Guilde"), function() MHH_EnvoyerCarte("guilde") end),
    }
    W.envoiDeco = { envoyer }
end

-- le joueur d'une carte reçue, s'il est dans le groupe
local function UniteDe(nom)
    for i = 1, 40 do
        for _, u in ipairs({ "party" .. i, "raid" .. i }) do
            if UnitExists(u) and (NomComplet(u) == nom or UnitName(u) == nom) then return u end
        end
    end
end

local function Remplir(i)
    local d = DB()
    if not d then return end
    if not W then Creer() end
    d.cartes = d.cartes or {}
    rang = math.max(0, math.min(#d.cartes, i or 0))
    courant = (rang == 0) and MaCarte() or d.cartes[rang]
    local c = courant
    local coul = MHH_RangHex and MHH_RangHex(c.rang) or ""
    W:Show()
    W.titre:SetText(rang == 0 and L("MA CARTE DE CHASSEUR") or (L("CARTE REÇUE ") .. rang .. "/" .. #d.cartes))
    local decor = EST_DECOR[c.decor] and c.decor or "campement"
    if PEINT[decor] then
        W.decor:SetTexture(T .. "Carte\\" .. decor .. ".tga")
        W.decor:SetTexCoord(0, 1, 0, 1)
    else
        W.decor:SetTexture(T .. "Menagerie\\biome_" .. decor .. ".tga")
        W.decor:SetTexCoord(0.055, 0.945, 0, 1)
    end

    -- on ne relance l'ambiance que si le décor change
    if W.ambiance ~= decor then
        W.ambiance = decor
        Animer(W, decor)
    end

    local teinte = MHH_CouleurFinition and MHH_CouleurFinition(c.cadre)
    local l = teinte or { 0.78, 0.62, 0.30 }
    W.lisere:SetColorTexture(l[1], l[2], l[3], 1)

    -- le chasseur
    local unite = (rang == 0) and "player" or UniteDe(c.nom)
    local embleme = MHH_Embleme(c.rang)
    W.medaille:SetTexture(embleme)
    W.embleme:SetTexture(embleme)
    W.embleme:SetShown(unite == nil)
    W.modele:SetShown(unite ~= nil)
    if unite then
        pcall(function()
            W.modele:ClearModel()
            W.modele:SetUnit(unite)
            W.modele:SetPortraitZoom(0)
            W.modele:SetFacing(0.35)
            W.modele:SetAnimation(POSES[c.pose or 1] or 0)
        end)
    end
    -- le compagnon
    local nomC = c.compagnon or ""
    local slug = MHH_SLUGS_SPRITES and MHH_SLUGS_SPRITES[nomC]
    local modele = slug and MHH_DISPLAYS and MHH_DISPLAYS[slug]
    local present = modele and modele.npc and true or false
    W.compagnon:SetShown(present)
    W.sol2:SetShown(present)
    W.sol2b:SetShown(present)
    W.nomCompagnon:SetText(present and U.Affiche(nomC) or "")
    if present then
        pcall(function()
            W.compagnon:ClearModel()
            W.compagnon:SetCreature(modele.npc)
            W.compagnon:SetFacing(-0.15)
            -- un peu de recul : l'animation reste dans sa case
            if W.compagnon.SetCamDistanceScale then W.compagnon:SetCamDistanceScale(1.1) end
        end)
    end

    -- après le chargement des modèles, qui remet la lumière à zéro
    Accorder(W, decor)
    W.modele:SetScript("OnModelLoaded", function(m) if LUMIERES[decor] then Eclairer(m, LUMIERES[decor]) end end)
    W.compagnon:SetScript("OnModelLoaded", function(m) if LUMIERES[decor] then Eclairer(m, LUMIERES[decor]) end end)

    -- prénom et nom : la taille baisse un peu si c'est long
    pcall(function() MHH_Police(W.nom, #(c.nom or "") > 20 and 15 or 18) end)
    W.nom:SetText(c.nom or "?")
    W.titreJ:SetText(c.titre ~= "" and ("« " .. c.titre .. " »") or "")
    -- une carte d'une ancienne version ne dit rien des boss : pas de panneau
    local b = c.boss
    W.boss:SetShown(b ~= nil)
    if b and b.n > 0 then
        W.bossTotal:SetText(b.n .. (b.n == 1 and L(" boss vaincu") or L(" boss vaincus"))
            .. "  ·  " .. b.victoires .. (b.victoires == 1 and L(" victoire") or L(" victoires"))
            .. (b.parfaits > 0 and ("  ·  " .. b.parfaits .. L(" sans mort")) or ""))
        local temps = ""
        if b.record > 0 then
            temps = "  |cfff0d07a" .. (b.record < 60 and (b.record .. " s")
                or ("%d min %02d s"):format(math.floor(b.record / 60), b.record % 60)) .. "|r"
        end
        W.bossDernier:SetText(b.nom ~= "" and (L("Dernier : ") .. b.nom .. temps) or "")
    elseif b then
        W.bossTotal:SetText(L("Aucun boss vaincu"))
        W.bossDernier:SetText(rang == 0 and L("Les donjons et raids t'attendent") or "")
    end
    local rangs = MHH_RANGS or {}
    local ici, apres = rangs[c.rang], rangs[c.rang + 1]
    W.rang:SetText(coul .. (ici and ici.nom or "?") .. "|r")
    W.niveau:SetText(c.niveau)
    local part = 1
    if ici and apres then part = math.max(0, math.min(1, (c.points - ici.seuil) / (apres.seuil - ici.seuil))) end
    W.jauge:SetWidth(math.max(1, 124 * part))
    W.suite:SetText(apres and ((apres.seuil - c.points) .. L(" points avant le rang suivant")) or L("Rang ultime"))
    local v = { c.points, c.chasses, c.captures, c.succes or 0 }
    for k = 1, 4 do W.cases[k]:SetText(v[k]) end

    local armes = c.armes or {}
    local max = armes[1] and armes[1].n or 1
    for k = 1, 3 do
        local a, lg = armes[k], W.armes[k]
        lg.img:SetShown(a ~= nil)
        lg.fond:SetShown(a ~= nil)
        lg.barre:SetShown(a ~= nil)
        if a then
            lg.img:SetTexture(T .. "Weapons\\arm_" .. ARMES[a.nom] .. ".tga")
            lg.nom:SetText(a.nom)
            lg.n:SetText(a.n)
            lg.barre:SetWidth(math.max(1, 74 * a.n / math.max(1, max)))
        else
            lg.nom:SetText(k == 1 and L("Aucune encore") or "")
            lg.n:SetText("")
        end
    end
    for k = 1, 3 do
        local p, lg = c.proies[k], W.proies[k]
        lg.img:SetShown(p ~= nil)
        if p then lg.img:SetTexture(MHH_VignetteSpecimen and MHH_VignetteSpecimen(p.nom)) end
        lg.n:SetText(p and ("x" .. p.n) or "—")
        lg.bulle.bete, lg.bulle.n = p and p.nom, p and p.n
    end
    local der = c.derniere or ""
    W.derImg:SetShown(der ~= "")
    W.derBulle.bete = der ~= "" and der or nil
    if der ~= "" then W.derImg:SetTexture(MHH_VignetteSpecimen and MHH_VignetteSpecimen(der)) end
    for k, n in ipairs({ c.couronnes or 0, c.argent or 0, c.mini or 0 }) do W.couronnes[k]:SetText(n) end

    W.fondBtn:SetShown(rang == 0)
    W.poseBtn:SetShown(rang == 0)
    for _, btn in ipairs(W.envois) do btn:SetShown(rang == 0) end
    for _, t in ipairs(W.envoiDeco) do t:SetShown(rang == 0) end
end

-- si la carte ne se remplit pas, l'erreur exacte s'affiche dans le chat
function MHH_Carte(i)
    local ok, err = pcall(Remplir, i)
    if not ok then Dire("|cffff5040Erreur carte :|r " .. tostring(err)) end
end

local dernierEnvoi = 0
local function CanalGroupe()
    if LE_PARTY_CATEGORY_INSTANCE and IsInGroup and IsInGroup(LE_PARTY_CATEGORY_INSTANCE) then return "INSTANCE_CHAT" end
    if IsInRaid and IsInRaid() then return "RAID" end
    if IsInGroup and IsInGroup() then return "PARTY" end
end

function MHH_EnvoyerCarte(vers, nom)
    if GetTime() - dernierEnvoi < 5 then
        Dire(L("Doucement : une carte toutes les 5 secondes."))
        return
    end
    local canal, cible
    if vers == "cible" then
        if not (UnitExists("target") and UnitIsPlayer("target")) then
            Dire(L("Cible d'abord un joueur."))
            return
        end
        canal, cible = "WHISPER", NomComplet("target")
    elseif vers == "nom" then
        canal, cible = "WHISPER", nom
    elseif vers == "groupe" then
        canal = CanalGroupe()
        if not canal then Dire(L("Tu n'es dans aucun groupe.")) return end
    else
        if not (IsInGuild and IsInGuild()) then Dire(L("Tu n'as pas de guilde.")) return end
        canal = "GUILD"
    end
    if Envoyer(Coder(MaCarte()), canal, cible) then
        dernierEnvoi = GetTime()
        Dire(L("Carte envoyée") .. (cible and (L(" à ") .. cible) or "") .. L(" — seuls ceux qui ont MHHunt la verront."))
    else
        Dire(L("Envoi impossible sur ce client."))
    end
end

-- ================= FUSÉE SOS =================
local dernierSOS = 0
function MHH_SOS()
    local nom = MHH_ChasseEnCours and MHH_ChasseEnCours()
    if not nom and UnitExists("target") and not UnitIsPlayer("target") then nom = UnitName("target") end
    if not nom then
        Dire(L("Fusée SOS : engage ou cible d'abord une bête."))
        return
    end
    local canal = CanalGroupe() or (IsInGuild and IsInGuild() and "GUILD")
    if not canal then
        Dire(L("Personne à appeler : ni groupe ni guilde."))
        return
    end
    if GetTime() - dernierSOS < 30 then
        Dire(L("La fusée se recharge (30 secondes)."))
        return
    end
    local ou = (GetZoneText and GetZoneText()) or ""
    pcall(function()
        local carte = C_Map.GetBestMapForUnit("player")
        local x, y = C_Map.GetPlayerMapPosition(carte, "player"):GetXY()
        ou = ou .. " (" .. math.floor(x * 100) .. ", " .. math.floor(y * 100) .. ")"
    end)
    if Envoyer("SOS~" .. Propre(nom, 40) .. "~" .. Propre(ou, 60), canal) then
        dernierSOS = GetTime()
        Dire("|cffff7a1a" .. L("Fusée SOS tirée !") .. "|r " .. nom .. " — " .. ou)
    end
end

-- ================= RÉCEPTION =================
local vus = {}
local ecoute = CreateFrame("Frame")
ecoute:RegisterEvent("CHAT_MSG_ADDON")
ecoute:SetScript("OnEvent", function(_, _, prefixe, msg, _, expediteur)
    if issecretvalue and (issecretvalue(msg) or issecretvalue(prefixe) or issecretvalue(expediteur)) then return end
    if prefixe ~= PREFIXE or type(msg) ~= "string" or type(expediteur) ~= "string" then return end
    local qui = expediteur:match("^[^-]+") or expediteur
    if qui == UnitName("player") then return end
    local d = DB()
    if not d then return end
    if msg:sub(1, 3) == "C2~" then
        if vus[qui] and GetTime() - vus[qui] < 3 then return end
        vus[qui] = GetTime()
        local c = Decoder(msg, qui)
        if not c then return end
        d.cartes = d.cartes or {}
        for i = #d.cartes, 1, -1 do
            if d.cartes[i].nom == c.nom then table.remove(d.cartes, i) end
        end
        table.insert(d.cartes, 1, c)
        while #d.cartes > 30 do table.remove(d.cartes) end
        Dire(L("Carte de chasseur reçue de |cffffff00") .. c.nom .. L("|r — |cffffc44c/mhcarte recue|r pour la voir."))
        if MHH_AlerteEngage and not (UnitAffectingCombat and UnitAffectingCombat("player")) then
            MHH_AlerteEngage(L("CARTE REÇUE"), c.nom)
        end
    elseif msg:sub(1, 4) == "SOS~" then
        if vus["sos" .. qui] and GetTime() - vus["sos" .. qui] < 20 then return end
        vus["sos" .. qui] = GetTime()
        local bete, ou = msg:match("^SOS~([^~]*)~(.*)$")
        if not bete then return end
        bete, ou = Propre(bete, 40), Propre(ou, 60)
        Dire("|cffff7a1aSOS !|r |cffffff00" .. qui .. L("|r appelle à l'aide contre ") .. U.Affiche(bete) .. " — " .. ou)
        if MHH_AlerteEngage then MHH_AlerteEngage("|cffff7a1aSOS|r", qui .. " · " .. U.Affiche(bete)) end
        if d.config.son and PlaySound then pcall(PlaySound, 8959) end
    end
end)

SLASH_MHHCARTE1 = "/mhcarte"
SlashCmdList.MHHCARTE = function(arg)
    arg = (arg or ""):match("^%s*(.-)%s*$")
    if arg == "" then MHH_Carte(0)
    elseif arg:lower() == "recue" then MHH_Carte(1)
    else MHH_EnvoyerCarte("nom", arg) end
end
SLASH_MHHSOS1 = "/sos"
SLASH_MHHSOS2 = "/mhsos"
SlashCmdList.MHHSOS = function() MHH_SOS() end

-- Boutons sur la page Guilde : à droite des statistiques, sans les recouvrir
if MHH_pageProfil then
    U.Bouton(MHH_pageProfil, 248, -216, 82, 22, L("Ma carte"), function() MHH_Carte(0) end)
    U.Bouton(MHH_pageProfil, 248, -242, 82, 22, L("Fusée SOS"), function() MHH_SOS() end)
end
