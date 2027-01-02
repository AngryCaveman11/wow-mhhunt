-- MHHunt — Boss.lua : charger APRÈS mhhunt.lua et AVANT Habillage.lua
-- Page « Boss » du carnet : chaque boss de donjon ou de raid vaincu, avec
-- le nombre de victoires, le meilleur temps et les morts du groupe.
-- Tout vient des annonces du jeu : aucun autre addon n'est nécessaire.
-- Données : MHH_DB.boss["numéro:difficulté"], créé à la première victoire.
local carnet = MHH_Carnet
if not carnet then return end
local L = MHH_L or function(s) return s end
local Clair = MHH_Clair or function(v) return v end
local TEX = "Interface\\AddOns\\MHHunt\\Textures\\"

if MH_TEXTES then
    MH_TEXTES.fr.tab_boss = "Boss"
    for fr, en in pairs({
        tab_boss = "Bosses",
        ["BOSS VAINCUS"] = "BOSSES SLAIN",
        ["Victoires"] = "Kills",
        ["Record"] = "Best time",
        ["Morts"] = "Deaths",
        ["DONJON"] = "DUNGEON",
        ["RAID"] = "RAID",
        [" vaincu en "] = " slain in ",
        [" vaincu"] = " slain",
        ["aucune mort"] = "no deaths",
        [" mort"] = " death",
        [" morts"] = " deaths",
        [" — nouveau record !"] = " — new best time!",
        ["Aucun boss au tableau pour l'instant."] = "No boss on the board yet.",
        ["Chaque boss de donjon ou de raid vaincu s'inscrira ici."] = "Every dungeon or raid boss you defeat will be listed here.",
        ["Première victoire"] = "First kill",
        ["Dernière victoire"] = "Last kill",
        ["Meilleur temps"] = "Best time",
        ["Essais ratés"] = "Failed attempts",
        ["Victoires sans aucune mort"] = "Deathless kills",
    }) do
        MH_TEXTES.en[fr] = MH_TEXTES.en[fr] or en
    end
end

local function Duree(s)
    if s < 60 then return s .. " s" end
    return ("%d min %02d s"):format(math.floor(s / 60), s % 60)
end
local function Morts(n)
    if n == 0 then return L("aucune mort") end
    return n .. (n == 1 and L(" mort") or L(" morts"))
end

-- ================= LE COMBAT EN COURS =================
-- Le journal de combat est illisible sur ce client : on regarde le groupe
-- deux fois par seconde. Une valeur masquée est ignorée.
local combat

local function Regarder(c)
    local function Un(u)
        if not Clair(UnitExists(u)) then return end
        local mort = Clair(UnitIsDeadOrGhost(u))
        if mort == nil and issecretvalue then
            if issecretvalue((UnitIsDeadOrGhost(u))) then return end
        end
        mort = mort and true or false
        -- un chasseur qui feint la mort n'est pas mort
        if mort and UnitIsFeignDeath and Clair(UnitIsFeignDeath(u)) then mort = false end
        local cle = Clair((UnitGUID(u))) or u
        if mort and c.etat[cle] == false then c.morts = c.morts + 1 end
        c.etat[cle] = mort
        c.lu = true
    end
    if IsInRaid and IsInRaid() then
        for i = 1, (GetNumGroupMembers and GetNumGroupMembers() or 40) do pcall(Un, "raid" .. i) end
    else
        pcall(Un, "player")
        for i = 1, 4 do pcall(Un, "party" .. i) end
    end
end

-- numéro du boss, pour accrocher sa tête dans la salle des trophées
local function Identifier(c)
    local function Essayer(u)
        if c.npc or not Clair(UnitExists(u)) then return end
        if Clair((UnitName(u))) ~= c.nom then return end
        local guid = Clair((UnitGUID(u)))
        if type(guid) ~= "string" or guid:match("^Player") then return end
        c.npc = tonumber(guid:match("^%a+%-%d+%-%d+%-%d+%-%d+%-(%d+)%-") or guid:match("%-(%d+)$"))
    end
    for i = 1, 5 do Essayer("boss" .. i) end
    Essayer("target")
    for i = 1, 4 do Essayer("party" .. i .. "target") end
    for i = 1, 40 do Essayer("raid" .. i .. "target") end
end

local function Suivre(c)
    if combat ~= c then return end
    if not c.npc and c.nom then pcall(Identifier, c) end
    if GetTime() - c.debut > 3600 then combat = nil return end -- fin jamais annoncée
    Regarder(c)
    C_Timer.After(0.5, function() Suivre(c) end)
end

-- lieux illustrés : nom ou numéro de l'instance -> Textures/Donjons/<image>.tga
-- Les images sont dans TropheesListe.lua ; Gnomeregan n'a pas encore de trophées.
local IMAGES
local function CleLieu(nom) -- « La Prison », « Prison » et « The Stockade » se valent
    return ((nom or ""):gsub("’", "'"):gsub("É", "é"):lower():gsub("^l[ea]s? ", ""):gsub("^the ", ""))
end
local function ImageLieu(nom, carte)
    if not IMAGES then
        IMAGES = { [90] = "gnomeregan", ["gnomeregan"] = "gnomeregan" }
        for _, l in ipairs(MHH_TROPHEES or {}) do
            if l.bandeau then
                if l.carte then IMAGES[l.carte] = l.bandeau end
                IMAGES[CleLieu(l.lieu)] = l.bandeau
                if l.en then IMAGES[CleLieu(l.en)] = l.bandeau end
                if l.aussi then IMAGES[CleLieu(l.aussi)] = l.bandeau end
            end
        end
        for _, r in ipairs(MHH_BANDEAUX_RAIDS or {}) do
            for _, id in ipairs(r[3]) do IMAGES[id] = r[1] end
            for i = 4, #r do IMAGES[CleLieu(r[i])] = r[1] end
        end
    end
    return IMAGES[CleLieu(nom)] or IMAGES[carte or 0]
end

-- nom du lieu, vrai si raid, difficulté (numéro et nom), numéro de l'instance
local function Lieu()
    local nom, genre, diff, nomDiff, carte
    pcall(function()
        local _
        nom, genre, diff, nomDiff, _, _, _, carte = GetInstanceInfo()
    end)
    nom, genre, diff, nomDiff = Clair(nom), Clair(genre), Clair(diff), Clair(nomDiff)
    if genre ~= "party" and genre ~= "raid" then return end
    if not nom or nom == "" then nom = GetZoneText() or "?" end
    return nom, genre == "raid", tonumber(diff) or 0, nomDiff, tonumber((Clair(carte)))
end

local Rafraichir
local function Fin(id, nom, victoire)
    local c = combat
    combat = nil
    local d = MHH_DB
    id, nom = tonumber(Clair(id)), Clair(nom)
    if not d or not id then return end
    local lieu, raid, diff, nomDiff, carte = Lieu()
    if not lieu then return end
    local suivi = c and c.id == id
    if suivi then Regarder(c) end
    local cle = id .. ":" .. diff
    d.boss = d.boss or {}
    d.bossEssais = d.bossEssais or {}
    if not victoire then
        d.bossEssais[cle] = (d.bossEssais[cle] or 0) + 1
        return
    end
    local b = d.boss[cle]
    if not b then
        b = { kills = 0, premiere = time() }
        d.boss[cle] = b
    end
    b.nom, b.lieu, b.raid = nom or b.nom or "?", lieu, raid or nil
    b.diff = nomDiff ~= "" and nomDiff or nil
    b.carte = carte or b.carte
    b.npc = suivi and c.npc or b.npc
    b.kills, b.derniere = b.kills + 1, time()
    b.duree = suivi and math.floor(GetTime() - c.debut + 0.5) or nil
    b.morts = suivi and c.lu and c.morts or nil
    b.exploit = nil -- le dernier combat a battu l'ancien record
    if b.morts == 0 then b.parfaits = (b.parfaits or 0) + 1 end
    if b.duree and (not b.record or b.duree < b.record) then
        b.exploit = b.record and true or nil
        b.record, b.recordMorts = b.duree, b.morts
    end
    local msg = "|cffffd100[MH Hunt]|r |cffffff00" .. b.nom .. "|r"
        .. (b.duree and L(" vaincu en ") .. Duree(b.duree) or L(" vaincu"))
        .. (b.morts and " (" .. Morts(b.morts) .. ")" or "")
        .. (b.exploit and L(" — nouveau record !") or "")
    if MHH_Dire then MHH_Dire(msg) else DEFAULT_CHAT_FRAME:AddMessage(msg) end
    if Rafraichir then Rafraichir() end
    -- grand titre à l'écran (Titres.lua), avec le carillon de victoire
    local cfg = d.config or {}
    if MHH_TitreBoss and cfg.banniere ~= false then
        local infos = {}
        if b.duree then infos[#infos + 1] = Duree(b.duree) end
        if b.morts then infos[#infos + 1] = Morts(b.morts) end
        MHH_TitreBoss(b.nom, table.concat(infos, "  ·  "), b.exploit)
    end
    if cfg.son ~= false and MHH_JingleVictoire then pcall(MHH_JingleVictoire) end
    -- mission de boss en cours (Missions.lua)
    if MHH_VerifierMissions then
        local ok, err = pcall(MHH_VerifierMissions, b.nom, { boss = true, npc = b.npc, morts = b.morts, duree = b.duree })
        if not ok and MHH_ErreurUneFois then MHH_ErreurUneFois("missionboss", err) end
    end
    -- succès de boss
    if MHH_DebloquerSucces then
        local vus, n = {}, 0
        for k, v in pairs(d.boss) do
            local no = k:match("^%d+")
            if not vus[no] then vus[no] = true n = n + 1 end
            if (v.parfaits or 0) > 0 then MHH_DebloquerSucces("bossparfait") end
        end
        MHH_DebloquerSucces("boss1")
        if b.exploit then MHH_DebloquerSucces("bossrecord") end
        if n >= 10 then MHH_DebloquerSucces("boss10") end
    end
end

local ev = CreateFrame("Frame")
for _, e in ipairs({ "ENCOUNTER_START", "ENCOUNTER_END" }) do pcall(ev.RegisterEvent, ev, e) end
ev:SetScript("OnEvent", function(_, evenement, id, nom, _, _, succes)
    if evenement == "ENCOUNTER_START" then
        combat = { id = tonumber(Clair(id)), nom = Clair(nom), debut = GetTime(), morts = 0, etat = {} }
        Suivre(combat)
    else
        succes = Clair(succes)
        local ok, err = pcall(Fin, id, nom, succes == 1 or succes == true)
        if not ok and MHH_ErreurUneFois then MHH_ErreurUneFois("boss", err) end
    end
end)

-- ================= L'ONGLET =================
-- Juste sous « Gibier »
local onglet = CreateFrame("Button", nil, carnet, MHH_TEMPLATE_BACKDROP)
do
    -- dix étiquettes au lieu de neuf : on les resserre (32, leur hauteur)
    -- pour que la dernière reste où elle était, sous la ferrure du coin
    local rangs = {}
    for _, b in pairs(MHH_Onglets) do rangs[#rangs + 1] = b end
    table.sort(rangs, function(p, q) return p.decalageY < q.decalageY end)
    local bas = rangs[#rangs].decalageY
    for i = #rangs, 1, -1 do
        if rangs[i] == MHH_Onglets.monstres then
            table.insert(rangs, i + 1, onglet)
            break
        end
    end
    for i, b in ipairs(rangs) do
        b.decalageY = bas - 32 * (#rangs - i)
        b:ClearAllPoints()
        b:SetPoint("TOPRIGHT", carnet, "TOPLEFT", 2, -b.decalageY)
    end
    onglet:SetSize(88, 28)
    onglet.id = "boss"
    onglet:SetText(L("tab_boss"))
    onglet:SetNormalFontObject("MHHFontHighlight")
    local fs = onglet:GetFontString()
    if fs then fs:SetPoint("CENTER", onglet, "CENTER", 12, 0) end
    local t = onglet:CreateTexture(nil, "ARTWORK")
    t:SetSize(22, 22)
    t:SetPoint("LEFT", 6, 0)
    t:SetTexture("Interface\\Icons\\INV_Misc_Head_Dragon_01")
    onglet.icone = t
    onglet.fondTexture = onglet:CreateTexture(nil, "BACKGROUND")
    onglet.fondTexture:SetAllPoints()
    onglet.fondTexture:SetColorTexture(0.42, 0.35, 0.20, 0.9)
    onglet:SetScript("OnClick", function() AfficherOnglet("boss") end)
    MHH_Onglets.boss = onglet
end

-- ================= LA PAGE =================
local page = CreateFrame("Frame", nil, carnet)
page:Hide()
if MHH_Remonter then MHH_Remonter(page) else page:SetAllPoints() end
MHH_pageBoss = page

local fond = CreateFrame("Frame", nil, page)
fond:SetPoint("TOPLEFT", page, "TOPLEFT", 44, -46)
fond:SetSize(552, 332)
if MHH_DecorPage then
    MHH_DecorPage(fond, "boss") -- Textures/UI/page_boss.tga
    MHH_Bandeau(fond, "rouge", 6, -5, 540, 22, fond)
end

local function Texte(p, taille, r, v, b, just)
    local t = p:CreateFontString(nil, "OVERLAY", "MHHFontHighlight")
    pcall(function() MHH_Police(t, taille) end)
    t:SetTextColor(r, v, b)
    t:SetJustifyH(just or "LEFT")
    pcall(function() t:SetWordWrap(false) end)
    t:SetShadowColor(0, 0, 0, 1)
    t:SetShadowOffset(1, -1)
    return t
end
local titre = Texte(fond, 13, 1, 0.82, 0, "CENTER")
titre:SetPoint("CENTER", fond, "TOP", 0, -16)
titre:SetText(L("BOSS VAINCUS"))

-- bord droit des colonnes, dans une ligne de 512
local X_MORTS, X_RECORD, X_KILLS = 498, 428, 300
for _, c in ipairs({ { X_KILLS, "Victoires" }, { X_RECORD, "Record" }, { X_MORTS, "Morts" } }) do
    local t = Texte(fond, 11, 0.87, 0.74, 0.49, "RIGHT")
    t:SetPoint("TOPRIGHT", fond, "TOPLEFT", 14 + c[1], -32)
    t:SetText(L(c[2]))
end

local defile = CreateFrame("ScrollFrame", nil, page, "UIPanelScrollFrameTemplate")
defile:SetPoint("TOPLEFT", page, "TOPLEFT", 58, -94)
defile:SetSize(512, 264)
local contenu = CreateFrame("Frame", nil, defile)
contenu:SetSize(512, 1)
defile:SetScrollChild(contenu)

local vide = Texte(page, 14, 0.94, 0.89, 0.75, "CENTER")
vide:SetPoint("CENTER", fond, "CENTER", 0, 10)
local vide2 = Texte(page, 11.5, 0.80, 0.70, 0.50, "CENTER")
vide2:SetPoint("TOP", vide, "BOTTOM", 0, -8)

local lignes = {}
local function Ligne(n)
    local l = lignes[n]
    if l then return l end
    l = CreateFrame("Frame", nil, contenu)
    l:SetSize(512, 26)
    l.bandeau = MHH_Bandeau and MHH_Bandeau(l, "brun", 0, 0, 512, 22)
    -- en-tête illustré : l'image, filets d'or compris
    l.image = l:CreateTexture(nil, "BORDER")
    l.image:SetAllPoints()
    l.registre = MHH_Registre and MHH_Registre(l, 0, 0, 512, 26)
    l.lieu = Texte(l, 12.5, 1, 0.82, 0.30)
    l.genre = Texte(l, 10.5, 0.80, 0.70, 0.50, "RIGHT")
    l.nom = Texte(l, 13, 0.97, 0.92, 0.80)
    l.nom:SetPoint("LEFT", l, "LEFT", 14, 1)
    l.nom:SetWidth(222)
    l.kills = Texte(l, 12.5, 0.94, 0.89, 0.75, "RIGHT")
    l.kills:SetPoint("RIGHT", l, "LEFT", X_KILLS, 1)
    l.record = Texte(l, 12.5, 0.96, 0.82, 0.46, "RIGHT")
    l.record:SetPoint("RIGHT", l, "LEFT", X_RECORD, 1)
    l.morts = Texte(l, 12.5, 0.94, 0.89, 0.75, "RIGHT")
    l.morts:SetPoint("RIGHT", l, "LEFT", X_MORTS, 1)
    -- couronne d'or : le dernier combat a battu l'ancien record
    l.couronne = l:CreateTexture(nil, "OVERLAY")
    l.couronne:SetTexture(TEX .. "Couronnes\\couronne.tga")
    l.couronne:SetVertexColor(1, 0.80, 0.25)
    l.couronne:SetSize(16, 16)
    l.couronne:SetPoint("LEFT", l, "LEFT", X_RECORD + 6, 1)
    l.survol = l:CreateTexture(nil, "HIGHLIGHT")
    l.survol:SetAllPoints()
    l.survol:SetColorTexture(1, 0.82, 0.35, 0.10)
    l:SetScript("OnEnter", function(self)
        local b = self.boss
        if not b or not GameTooltip then return end
        local function Date(t) return t and date("%d/%m/%Y", t) or "?" end
        local function Combat(duree, morts)
            local s = duree and Duree(duree) or "?"
            return morts and s .. ", " .. Morts(morts) or s
        end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(b.nom, 1, 0.82, 0.3)
        GameTooltip:AddLine(b.lieu .. (b.diff and "  ·  " .. b.diff or ""), 0.8, 0.7, 0.5)
        local function Double(g, d) GameTooltip:AddDoubleLine(g, d, 0.94, 0.89, 0.75, 1, 1, 1) end
        Double(L("Première victoire"), Date(b.premiere))
        Double(L("Dernière victoire"), Date(b.derniere) .. " (" .. Combat(b.duree, b.morts) .. ")")
        if b.record then Double(L("Meilleur temps"), Combat(b.record, b.recordMorts)) end
        if b.parfaits then Double(L("Victoires sans aucune mort"), b.parfaits) end
        if self.essais then Double(L("Essais ratés"), self.essais) end
        GameTooltip:Show()
    end)
    l:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    lignes[n] = l
    return l
end

local HAUT_IMAGE = 84
local apercu -- exemple affiché par /hunt test page boss, jamais enregistré
Rafraichir = function()
    if not page:IsShown() then return end
    local d = apercu or MHH_DB
    local liste, nombre = {}, {}
    for cle, b in pairs(d and d.boss or {}) do
        liste[#liste + 1] = { cle = cle, b = b, id = tonumber(cle:match("^%d+")) or 0 }
        local g = b.lieu .. "\0" .. b.nom
        nombre[g] = (nombre[g] or 0) + 1
    end
    -- donjons puis raids, par lieu ; dans un lieu, l'ordre des premières victoires
    table.sort(liste, function(x, y)
        local a, b = x.b, y.b
        if (a.raid or false) ~= (b.raid or false) then return not a.raid end
        if a.lieu ~= b.lieu then return a.lieu < b.lieu end
        if (a.premiere or 0) ~= (b.premiere or 0) then return (a.premiere or 0) < (b.premiere or 0) end
        return x.cle < y.cle
    end)
    local n, y, lieu = 0, 0, nil
    local function Poser(enTete, image)
        n = n + 1
        local l = Ligne(n)
        l:ClearAllPoints()
        l:SetPoint("TOPLEFT", contenu, "TOPLEFT", 0, y)
        l:SetHeight(image and HAUT_IMAGE or enTete and 22 or 26)
        if l.bandeau then l.bandeau:SetShown(enTete and not image) end
        l.image:SetShown(image and true or false)
        if enTete then
            if image then l.image:SetTexture(TEX .. "Donjons\\" .. image .. ".tga") end
            pcall(function() MHH_Police(l.lieu, image and 17 or 12.5) end)
            l.lieu:ClearAllPoints()
            l.genre:ClearAllPoints()
            if image then
                l.lieu:SetPoint("BOTTOMLEFT", l, "BOTTOMLEFT", 14, 8)
                l.genre:SetPoint("BOTTOMRIGHT", l, "BOTTOMRIGHT", -14, 9)
            else
                l.lieu:SetPoint("LEFT", l, "LEFT", 14, 1)
                l.genre:SetPoint("RIGHT", l, "RIGHT", -14, 1)
            end
        end
        if l.registre then l.registre:SetShown(not enTete) end
        for _, k in ipairs({ "lieu", "genre" }) do l[k]:SetShown(enTete) end
        for _, k in ipairs({ "nom", "kills", "record", "morts", "couronne" }) do l[k]:SetShown(not enTete) end
        l:EnableMouse(not enTete)
        l.survol:SetAlpha(enTete and 0 or 1)
        l.boss, l.essais = nil, nil
        l:Show()
        return l
    end
    for _, e in ipairs(liste) do
        local b = e.b
        if b.lieu ~= lieu then
            if lieu then y = y - 10 end
            lieu = b.lieu
            local image = ImageLieu(lieu, b.carte)
            local l = Poser(true, image)
            l.lieu:SetText(b.lieu)
            l.genre:SetText(L(b.raid and "RAID" or "DONJON"))
            y = y - (image and HAUT_IMAGE + 4 or 25)
        end
        local l = Poser(false)
        l.boss, l.essais = b, d.bossEssais and d.bossEssais[e.cle]
        -- la difficulté n'est dite que si le boss figure plusieurs fois
        l.nom:SetText(b.nom .. (nombre[b.lieu .. "\0" .. b.nom] > 1 and b.diff
            and "  |cffc9ad78" .. b.diff .. "|r" or ""))
        l.kills:SetText(b.kills)
        l.record:SetText(b.record and Duree(b.record) or "—")
        l.morts:SetText(b.recordMorts or "—")
        l.couronne:SetShown(b.exploit and true or false)
        y = y - 28
    end
    for i = n + 1, #lignes do lignes[i]:Hide() end
    contenu:SetHeight(math.max(1, 10 - y))
    vide:SetText(#liste == 0 and L("Aucun boss au tableau pour l'instant.") or "")
    vide2:SetText(#liste == 0 and L("Chaque boss de donjon ou de raid vaincu s'inscrira ici.") or "")
end

local function DejaLa(boss, lieu)
    for _, b in pairs(boss) do if b.lieu == lieu then return true end end
end

-- /hunt test page boss : la page remplie d'un exemple, le temps de la regarder
function MHH_BossApercu()
    local function B(nom, lieu, carte, kills, duree, morts, exploit)
        return { nom = nom, lieu = lieu, carte = carte, kills = kills, record = duree, recordMorts = morts,
            duree = duree, morts = morts, exploit = exploit, premiere = time(), derniere = time() }
    end
    apercu = { bossEssais = { ["3:1"] = 2 }, boss = {
        ["1:1"] = B("Rhahk'Zor", "Les Mortemines", 36, 3, 48, 0),
        ["2:1"] = B("Sneed", "Les Mortemines", 36, 2, 72, 1),
        ["3:1"] = B("Edwin VanCleef", "Les Mortemines", 36, 3, 134, 0, true),
        ["6:1"] = B("Mekgénieur Thermojoncteur", "Gnomeregan", 90, 1, 112, 1),
        ["5:1"] = B("Archimage Arugal", "Donjon d'Ombrecroc", 33, 1, 98, 2),
        ["4:1"] = B("Herod", "Monastère écarlate", nil, 1, 55, 0),
    } }
    -- les autres lieux illustrés, un boss chacun
    for i, l in ipairs(MHH_TROPHEES or {}) do
        if l.bandeau and l[1] and not DejaLa(apercu.boss, l.lieu) then
            apercu.boss[(100 + i) .. ":1"] = B(l[1][3], l.lieu, l.carte, 1, 60 + i, 0)
        end
    end
    for i, r in ipairs(MHH_BANDEAUX_RAIDS or {}) do
        local b = B(r[2], r[4], r[3][1], 1, 240 + i, 1)
        b.raid = true
        apercu.boss[(200 + i) .. ":1"] = b
    end
    carnet:Show()
    AfficherOnglet("boss")
end
page:HookScript("OnHide", function() apercu = nil end)

local original = AfficherOnglet
AfficherOnglet = function(id)
    original(id)
    page:SetShown(id == "boss")
    if id == "boss" then
        onglet:SetText(L("tab_boss")) -- la langue est connue maintenant
        titre:SetText(L("BOSS VAINCUS"))
        Rafraichir()
    end
end
