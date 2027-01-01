-- MHHunt — Refuge.lua : charger APRÈS Carte.lua
-- Expéditions et lien avec les pensionnaires, aménagement des enclos,
-- commande du jour et nouvelles de Gazleu.
local U = MHH_UI
local L = MHH_L or function(s) return s end
local T = "Interface\\AddOns\\MHHunt\\Textures\\"
local function DB() return MHH_DB end
local function Gazleu(m)
    DEFAULT_CHAT_FRAME:AddMessage("|cffffd100[MH Hunt]|r |cff7fd36b" .. L("Gazleu :") .. "|r " .. m)
end

local DUREE_EXPE, MAX_EXPE, SEUIL_EXPE = 4 * 3600, 2, 60
local DELAI_FESTIN = 12 * 3600

local function Pensionnaires()
    local l = {}
    for nom, m in pairs((DB() and DB().menagerie) or {}) do l[#l + 1] = { nom = nom, m = m } end
    table.sort(l, function(a, b)
        local x, y = a.m.affinite or 0, b.m.affinite or 0
        if x ~= y then return x > y end
        return a.nom < b.nom
    end)
    return l
end

local function Lien(m)
    local v = math.floor(m.affinite or 0)
    if v >= 100 then return v, L("Dévoué")
    elseif v >= 60 then return v, L("Attaché")
    elseif v >= 25 then return v, L("Apprivoisé") end
    return v, L("Méfiant")
end

-- ================= COMMANDE DU JOUR =================
local TACHES = {
    prise1  = { texte = L("Ramène-moi une prise aujourd'hui."), but = 1 },
    prise2  = { texte = L("Deux prises dans la journée, chasseur !"), but = 2 },
    intact  = { texte = L("Une prise sans la moindre égratignure."), but = 1 },
    nourrir = { texte = L("Nourris un pensionnaire, il te réclame."), but = 1, ferme = true },
    retour  = { texte = L("Accueille le retour d'une expédition."), but = 1, ferme = true },
}
local ORDRE = { "prise1", "prise2", "intact", "nourrir", "retour" }

local function Tache()
    local d = DB()
    local jour = date("%Y-%m-%d")
    if not d.tache or d.tache.jour ~= jour then
        local choix = {}
        local habite = next(d.menagerie or {}) ~= nil
        for _, c in ipairs(ORDRE) do
            if habite or not TACHES[c].ferme then choix[#choix + 1] = c end
        end
        d.tache = { jour = jour, cle = choix[math.random(#choix)], n = 0, debut = time() }
    end
    return d.tache, TACHES[d.tache.cle]
end

local function Avancer(cle)
    local t, def = Tache()
    if t.pris or t.cle ~= cle or t.n >= def.but then return end
    t.n = t.n + 1
    if t.n >= def.but then
        Gazleu(L("Commande remplie ! Passe au refuge chercher ta récompense (|cffffc44c/mhrefuge|r)."))
    end
end

local function VerifierRepas()
    local t = Tache()
    if t.cle ~= "nourrir" then return end
    for _, m in pairs(DB().menagerie or {}) do
        if (m.nourri or 0) >= t.debut and (m.nourri or 0) > (m.capture or 0) + 5 then Avancer("nourrir") end
    end
end

-- appelée par Quete.lua après chaque prise
function MHH_RefugePrise(info)
    Avancer("prise1")
    Avancer("prise2")
    if info.intact then Avancer("intact") end
    if info.couronne then
        U.Apres(9, function()
            Gazleu(info.couronne == "or"
                and L("Une couronne d'or ?! Ce ") .. U.Affiche(info.nom) .. L(" mérite d'être empaillé... euh, chouchouté !")
                or L("Couronne d'argent sur ") .. U.Affiche(info.nom) .. L(" : belle pièce, je l'inscris au registre."))
        end)
    end
end

-- ================= EXPÉDITIONS =================
function MHH_RetourExpedition(nom, m)
    local gains = {}
    local v = m.affinite or 0
    local sig = MHH_Signature(nom)
    gains[sig] = (v >= 100) and 3 or 2
    local autre = ({ "croc", "griffe", "peau", "os", "ecaille" })[math.random(5)]
    gains[autre] = (gains[autre] or 0) + 1
    if math.random() < (v >= 100 and 0.25 or 0.10) then gains.gemme = 1 end
    local t = {}
    for _, mat in ipairs(MHH_MATERIAUX) do
        local n = gains[mat.cle]
        if n then
            MHH_AjouterButin(mat.cle, n)
            t[#t + 1] = n .. " " .. mat.nom
        end
    end
    Gazleu(U.Affiche(nom) .. L(" dépose aussi à tes pieds : ") .. table.concat(t, ", ") .. ".")
    Avancer("retour")
end

local function Annoncer()
    local d = DB()
    if not d or not d.menagerie then return end
    for nom, m in pairs(d.menagerie) do
        if m.expedition and m.expedition <= time() and m.annonce ~= m.expedition then
            m.annonce = m.expedition
            Gazleu(U.Affiche(nom) .. L(" est rentré d'expédition, la gueule pleine !"))
            if MHH_AlerteEngage and not (UnitAffectingCombat and UnitAffectingCombat("player")) then
                MHH_AlerteEngage(L("DE RETOUR"), U.Affiche(nom))
            end
        end
    end
end
local function Veille()
    pcall(Annoncer)
    pcall(VerifierRepas)
    U.Apres(30, Veille)
end
U.Apres(12, Veille)

local function NbExpeditions()
    local n = 0
    for _, m in pairs(DB().menagerie or {}) do
        if m.expedition then n = n + 1 end
    end
    return n
end

local function Partir(nom, m)
    if m.expedition then
        if m.expedition > time() then return end
        m.expedition = nil
        -- ingrédients de cuisine, comme depuis l'enclos
        local function Ajouter(cle, n)
            local max = CUISINE_INGREDIENTS and CUISINE_INGREDIENTS[cle] and CUISINE_INGREDIENTS[cle].max or 99
            DB()[cle] = math.min(max, (DB()[cle] or 0) + n)
        end
        local viande, herbe = math.random(1, 2), math.random() < 0.5 and 1 or 0
        Ajouter("viande", viande)
        Ajouter("herbe", herbe)
        if MHH_Soigner then MHH_Soigner(m, 2) end
        Gazleu(U.Affiche(nom) .. L(" rapporte ") .. viande .. L(" viande et ") .. herbe .. L(" herbe."))
        MHH_RetourExpedition(nom, m)
    elseif (m.affinite or 0) >= SEUIL_EXPE and NbExpeditions() < MAX_EXPE then
        m.expedition = time() + DUREE_EXPE
        Gazleu(U.Affiche(nom) .. L(" part en expédition (4 h)."))
    end
end

local function Festin(nom, m)
    local d = DB()
    if m.expedition or time() - (m.dernierFestin or 0) < DELAI_FESTIN then return end
    if (d.viande or 0) < 2 or (d.herbe or 0) < 1 then
        Gazleu(L("Un festin demande 2 viandes et 1 herbe."))
        return
    end
    d.viande, d.herbe = d.viande - 2, d.herbe - 1
    if MHH_Soigner then MHH_Soigner(m, 12) end
    m.nourri, m.dernierFestin, m.gate = time(), time(), time()
    m.repas = (m.repas or 0) + 1
    Gazleu(U.Affiche(nom) .. L(" se régale d'un vrai festin (lien +12)."))
    VerifierRepas()
end

-- ================= AMÉNAGEMENT =================
-- x, sol : repère de la scène de l'enclos (406 x 264)
local DECORS = {
    { cle = "feu",      nom = L("Feu de camp"), x = 72,  sol = 62, t = 42, cout = { os = 2, peau = 2 } },
    { cle = "rochers",  nom = L("Rochers"),     x = 388, sol = 14, t = 56, cout = { os = 4, griffe = 2 } },
    { cle = "os",       nom = L("Ossuaire"),    x = 92,  sol = 6,  t = 46, cout = { os = 6, croc = 3 } },
    { cle = "banniere", nom = L("Bannière"),    x = 232, sol = 112, t = 50, cout = { peau = 6, griffe = 3 } },
    { cle = "mare",     nom = L("Mare"),        x = 278, sol = 82, t = 92, cout = { ecaille = 6, os = 4 } },
    { cle = "totem",    nom = L("Totem"),       x = 378, sol = 84, t = 64, cout = { gemme = 2, croc = 4, ecaille = 4 } },
}

local tex = {}
-- appelée par MenagerieBiomes.lua à chaque rafraîchissement
function MHH_AmenagerScene(biome)
    local scene = MHH_SceneBiome
    if not scene or not DB() then return end
    local a = DB().amenagements and DB().amenagements[biome]
    for i, dc in ipairs(DECORS) do
        if not tex[i] then
            local t = scene:CreateTexture(nil, "ARTWORK", nil, 3)
            t:SetTexture(T .. "Refuge\\" .. dc.cle .. ".tga")
            t:SetSize(dc.t, dc.t)
            t:SetPoint("BOTTOM", scene, "BOTTOMLEFT", dc.x, dc.sol)
            tex[i] = t
        end
        tex[i]:SetShown(a ~= nil and a[dc.cle] == true)
    end
end

-- ================= LA FENÊTRE =================
local W
local PAR_PAGE, page, iBiome = 4, 1, 1

local function Biomes()
    local l = {}
    for _, e in ipairs(MHH_ENCLOS or {}) do l[#l + 1] = e.cle end
    if #l == 0 then l = { "savane", "marais", "montagne", "volcan" } end
    return l
end
local NOM_BIOME = { savane = "Savane", marais = "Marais", montagne = "Montagne", volcan = "Volcan" }

local function Rafraichir()
    local d = DB()
    VerifierRepas()
    local t, def = Tache()
    W.tache:SetText(def.texte)
    W.prog:SetText(t.pris and "|cff1f5210" .. L("Récompense reçue. À demain !") .. "|r"
        or (L("Avancement : ") .. math.min(t.n, def.but) .. " / " .. def.but))
    W.prime:SetShown(not t.pris and t.n >= def.but)

    local liste = Pensionnaires()
    local pages = math.max(1, math.ceil(#liste / PAR_PAGE))
    page = math.max(1, math.min(pages, page))
    W.page:SetText(pages > 1 and (page .. " / " .. pages) or "")
    W.avant:SetShown(pages > 1)
    W.apres:SetShown(pages > 1)
    W.reserve:SetText(L("Viandes ") .. (d.viande or 0) .. L("   Herbes ") .. (d.herbe or 0)
        .. L("   Expéditions ") .. NbExpeditions() .. "/" .. MAX_EXPE)
    W.vide:SetShown(#liste == 0)
    for i, l in ipairs(W.lignes) do
        local e = liste[(page - 1) * PAR_PAGE + i]
        l.cadre:SetShown(e ~= nil)
        l.e = e
        if e then
            local m = e.m
            local v, rang = Lien(m)
            l.img:SetTexture(MHH_VignetteSpecimen and MHH_VignetteSpecimen(e.nom))
            l.nom:SetText(U.Affiche(e.nom))
            l.jauge:SetWidth(math.max(1, v * 1.1))
            local etat = rang .. "  " .. v .. "/100"
            if m.expedition then
                local reste = m.expedition - time()
                etat = reste > 0 and (L("En expédition : ") .. math.floor(reste / 3600) .. " h "
                    .. math.floor(reste % 3600 / 60)) or ("|cff1f5210" .. L("De retour !") .. "|r")
                l.expe.lbl:SetText(reste > 0 and "|cff9a8a70" .. L("Partie") .. "|r" or L("Accueillir"))
            else
                l.expe.lbl:SetText((v >= SEUIL_EXPE and NbExpeditions() < MAX_EXPE) and L("Expédition")
                    or "|cff9a8a70" .. L("Expédition") .. "|r")
            end
            l.etat:SetText(etat)
            local pret = not m.expedition and time() - (m.dernierFestin or 0) >= DELAI_FESTIN
                and (d.viande or 0) >= 2 and (d.herbe or 0) >= 1
            l.festin.lbl:SetText(pret and L("Festin") or "|cff9a8a70" .. L("Festin") .. "|r")
        end
    end

    local biomes = Biomes()
    local b = biomes[iBiome]
    W.biome:SetText(L("Enclos : ") .. L(NOM_BIOME[b] or b))
    d.amenagements = d.amenagements or {}
    local a = d.amenagements[b] or {}
    for i, dc in ipairs(DECORS) do
        local btn = W.decors[i]
        btn.img:SetDesaturated(false)
        btn.img:SetAlpha(a[dc.cle] and 1 or 0.62) -- pas encore bâti : pâle, mais en couleur
        btn.lbl:SetText(a[dc.cle] and "|cff1f5210" .. L("Posé") .. "|r"
            or (MHH_PeutPayer(dc.cout) and "|cff6a3a0a" .. L("Bâtir") .. "|r" or "|cff8a7a64" .. L("Bâtir") .. "|r"))
    end
end

local function Creer()
    W = U.Fenetre("MHH_Refuge", 460, 428, L("LE REFUGE"), { 0.20, 0.33, 0.17 })
    U.Image(W, 0, 0, 460, 428, T .. "UI\\fond_refuge.tga", "BACKGROUND", 1) -- le camp, en gravure
    -- commande du jour
    U.Txt(W, 10.5, { 0.16, 0.36, 0.10 }, 18, -40):SetText(L("La commande de Gazleu"))
    W.tache = U.Txt(W, 11, U.ENCRE, 18, -55, 320)
    W.prog = U.Txt(W, 10, U.BRUN, 18, -71, 320)
    W.prime = U.Bouton(W, 346, -50, 96, 24, L("Récompense"), function()
        local t = Tache()
        if t.pris then return end
        t.pris = true
        local c = { "croc", "griffe", "peau", "os", "ecaille" }
        local a, b = c[math.random(5)], c[math.random(5)]
        MHH_AjouterButin(a, 2)
        MHH_AjouterButin(b, 2)
        MHH_AjouterButin("gemme", 1)
        Gazleu(L("Comme promis : 2 ") .. MHH_MATERIAU[a].nom .. L(", 2 ") .. MHH_MATERIAU[b].nom .. L(" et une gemme."))
        Rafraichir()
    end)
    -- pensionnaires
    U.Aplat(W, 12, -88, 436, 1, 0.34, 0.20, 0.09, 1, "ARTWORK")
    U.Bouton(W, 358, -270, 86, 20, L("Trophées"), function() if MHH_OuvrirTrophees then MHH_OuvrirTrophees() end end)
    W.reserve = U.Txt(W, 9.5, U.BRUN, 18, -93)
    W.vide = U.Txt(W, 11, U.BRUN, 230, -160, 360, "CENTER")
    W.vide:SetText(L("Aucun pensionnaire pour l'instant : capture un spécimen à la chasse."))
    W.lignes = {}
    for i = 1, PAR_PAGE do
        local y = -108 - (i - 1) * 40
        local cadre = CreateFrame("Frame", nil, W)
        cadre:SetPoint("TOPLEFT", W, "TOPLEFT", 12, y)
        cadre:SetSize(436, 38)
        -- bande claire : les textes restent lisibles sur la gravure
        U.Aplat(cadre, 0, 0, 436, 36, 0.93, 0.86, 0.71, 0.62, "BORDER")
        U.Aplat(cadre, 0, -35, 436, 1, 0.55, 0.38, 0.18, 0.43, "BORDER", 1)
        local l = { cadre = cadre }
        -- portrait dans un petit cadre, avec son ombre
        U.Aplat(cadre, 5, -3, 34, 33, 0.17, 0.09, 0.03, 0.30, "BORDER", 2)
        U.Aplat(cadre, 3, -1, 34, 33, 0.34, 0.20, 0.09, 1, "BORDER", 3)
        U.Aplat(cadre, 4, -2, 32, 31, 0.72, 0.56, 0.28, 1, "BORDER", 4)
        U.Image(cadre, 5, -3, 30, 29, T .. "Vignettes\\parchemin.tga", "BORDER", 5)
        l.img = U.Image(cadre, 6, -3, 28, 28)
        l.nom = U.Txt(cadre, 11, U.ENCRE, 42, -5, 180)
        U.Aplat(cadre, 42, -23, 110, 6, 0.45, 0.33, 0.20, 1, "ARTWORK")
        l.jauge = U.Aplat(cadre, 42, -23, 1, 6, 0.68, 0.20, 0.13, 1, "OVERLAY")
        l.etat = U.Txt(cadre, 9.5, U.BRUN, 160, -20, 140)
        l.festin = U.Bouton(cadre, 280, -7, 62, 22, "", function()
            if l.e then Festin(l.e.nom, l.e.m) Rafraichir() end
        end)
        l.festin:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText(L("Festin : 2 viandes + 1 herbe"), 1, 0.82, 0.3)
            GameTooltip:AddLine(L("Lien +12, une fois toutes les 12 h."), 1, 1, 1)
            GameTooltip:Show()
        end)
        l.festin:SetScript("OnLeave", function() GameTooltip:Hide() end)
        l.expe = U.Bouton(cadre, 348, -7, 84, 22, "", function()
            if l.e then
                Partir(l.e.nom, l.e.m)
                Rafraichir()
                if RaffraichirMenagerie then pcall(RaffraichirMenagerie) end
            end
        end)
        l.expe:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText(L("Expédition : 4 h"), 1, 0.82, 0.3)
            GameTooltip:AddLine(L("Lien 60 requis. Rapporte ingrédients et matériaux."), 1, 1, 1)
            GameTooltip:Show()
        end)
        l.expe:SetScript("OnLeave", function() GameTooltip:Hide() end)
        W.lignes[i] = l
    end
    W.avant = U.Bouton(W, 180, -270, 24, 18, "<", function() page = page - 1 Rafraichir() end)
    W.page = U.Txt(W, 10, U.ENCRE, 230, -279, nil, "CENTER")
    W.apres = U.Bouton(W, 256, -270, 24, 18, ">", function() page = page + 1 Rafraichir() end)
    -- aménagement
    U.Aplat(W, 12, -295, 436, 22, 0.34, 0.20, 0.09, 1, "ARTWORK")
    W.biome = U.Txt(W, 11.5, U.CREME, 230, -306, nil, "CENTER")
    U.Bouton(W, 16, -297, 24, 18, "<", function() iBiome = (iBiome - 2) % #Biomes() + 1 Rafraichir() end)
    U.Bouton(W, 420, -297, 24, 18, ">", function() iBiome = iBiome % #Biomes() + 1 Rafraichir() end)
    W.decors = {}
    for i, dc in ipairs(DECORS) do
        local b = CreateFrame("Button", nil, W)
        b:SetPoint("TOPLEFT", W, "TOPLEFT", 14 + (i - 1) * 72, -322)
        b:SetSize(72, 100)
        b.img = U.Image(b, 8, 0, 56, 56, T .. "Refuge\\" .. dc.cle .. ".tga")
        U.Txt(b, 9.5, U.ENCRE, 36, -58, nil, "TOP"):SetText(dc.nom)
        b.lbl = U.Txt(b, 11, U.ENCRE, 36, -76, nil, "TOP")
        local s = b:CreateTexture(nil, "HIGHLIGHT")
        s:SetAllPoints()
        s:SetColorTexture(0.55, 0.90, 0.25, 0.18)
        b:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText(dc.nom, 1, 0.82, 0.3)
            for _, m in ipairs(MHH_MATERIAUX) do
                local n = dc.cout[m.cle]
                if n then
                    local ok = MHH_Stock(m.cle) >= n
                    GameTooltip:AddLine(n .. " " .. m.nom .. "  (" .. MHH_Stock(m.cle) .. ")",
                        ok and 0.6 or 1, ok and 0.9 or 0.35, 0.3)
                end
            end
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function() GameTooltip:Hide() end)
        b:SetScript("OnClick", function()
            local d, biome = DB(), Biomes()[iBiome]
            d.amenagements = d.amenagements or {}
            d.amenagements[biome] = d.amenagements[biome] or {}
            local a = d.amenagements[biome]
            if a[dc.cle] then return end
            if MHH_Payer(dc.cout) then
                a[dc.cle] = true
                Gazleu(dc.nom .. L(" : c'est posé, les bêtes adorent."))
                if PlaySound then pcall(PlaySound, 888) end
                MHH_AmenagerScene(biome)
            else
                Gazleu(L("Il manque des matériaux pour ça."))
            end
            Rafraichir()
        end)
        W.decors[i] = b
    end
end

function MHH_OuvrirRefuge()
    if not DB() then return end
    if not W then Creer() end
    Rafraichir()
    W:Show()
end

SLASH_MHHREFUGE1 = "/mhrefuge"
SlashCmdList.MHHREFUGE = function() MHH_OuvrirRefuge() end

if MHH_pageMenagerie then
    local CART = "Interface\\AddOns\\MHHunt\\Textures\\UI\\cartouche.tga"
    local b = CreateFrame("Button", nil, MHH_pageMenagerie)
    b:SetPoint("TOPLEFT", MHH_pageMenagerie, "TOPLEFT", 424, -47)
    b:SetSize(52, 18)
    local fond = b:CreateTexture(nil, "BACKGROUND")
    fond:SetAllPoints()
    fond:SetTexture(CART)
    local texte = b:CreateFontString(nil, "OVERLAY")
    MHH_Police(texte, 10)
    texte:SetTextColor(1, 0.91, 0.70)
    texte:SetPoint("CENTER")
    texte:SetText(L("Refuge"))
    local survol = b:CreateTexture(nil, "HIGHLIGHT")
    survol:SetAllPoints()
    survol:SetColorTexture(1, 0.85, 0.4, 0.25)
    b:SetScript("OnClick", function() MHH_OuvrirRefuge() end)
    b:SetFrameLevel(MHH_pageMenagerie:GetFrameLevel() + 20)
end
