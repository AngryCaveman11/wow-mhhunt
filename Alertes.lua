-- ================================================================
-- MHHunt — Alertes.lua : annonces de chasse, succès et primes
-- (ruban sombre, emblème de la bête, tampon de guilde). Charger APRÈS mhhunt.lua.
-- Test : /mhalerte engage | traque | victoire | capture | echec
-- ================================================================
local TEX = "Interface\\AddOns\\MHHunt\\Textures\\"
local UI = TEX .. "UI\\"
local OR = { 0.97, 0.80, 0.36 }
local STYLES = {
    victoire = { titre = OR, filet = { 0.90, 0.70, 0.30 }, icone = "INV_Misc_MonsterClaw_04", tampon = true },
    capture  = { titre = { 0.72, 0.95, 0.45 }, filet = { 0.50, 0.78, 0.30 }, icone = "Ability_Hunter_BeastTaming", tampon = true },
    traque   = { titre = { 1.00, 0.62, 0.25 }, filet = { 0.85, 0.42, 0.14 }, icone = "Ability_Hunter_SniperShot" },
    echec    = { titre = { 0.95, 0.38, 0.30 }, filet = { 0.62, 0.16, 0.12 }, icone = "Ability_Rogue_FeignDeath" },
    succes   = { titre = OR, filet = { 0.66, 0.50, 0.86 }, icone = "INV_Misc_Gem_01" },
    prime    = { titre = OR, filet = { 0.90, 0.70, 0.30 }, icone = "INV_Misc_MonsterClaw_04", tampon = true },
}

local function Vignette(nom)
    if not (nom and MHH_VignetteSpecimen) then return nil end
    local v = MHH_VignetteSpecimen(nom)
    if v and not v:find("inconnu") then return v end
end

local ECHELLE = 0.66 -- taille à l'écran des annonces
local MAXI = 4       -- lignes de récompense affichées

-- Pose (une seule fois) puis remplit une annonce sur le cadre donné.
-- o = { genre, titre, nom, detail, icone, faction, lignes }
function MHH_PeindreAnnonce(f, o)
    local s = STYLES[o.genre] or STYLES.prime
    local R = f.annonce
    if not R then
        R = {}
        f.annonce = R
        f:SetScale(ECHELLE)
        local function Panneau(couche, fichier)
            local t = f:CreateTexture(nil, couche)
            t:SetPoint("TOP", f, "TOP", 0, -52)
            t:SetTexture(UI .. fichier)
            return t
        end
        local function Ligne(taille, drapeaux)
            local t = f:CreateFontString(nil, "OVERLAY", "MHHFontHighlight")
            pcall(function() MHH_Police(t, taille, drapeaux) end)
            t:SetWidth(470)
            t:SetJustifyH("CENTER")
            t:SetShadowColor(0, 0, 0, 1)
            t:SetShadowOffset(2, -2)
            return t
        end
        R.plaque = Panneau("BACKGROUND", "plaque_unie.tga")
        -- la rosace à part : elle reste ronde quelle que soit la hauteur
        R.soleil = f:CreateTexture(nil, "BACKGROUND", nil, 1)
        R.soleil:SetTexture(UI .. "plaque_soleil.tga")
        R.cadre = Panneau("BORDER", "annonce_cadre.tga")
        -- médaillon de la bête : à gauche, dans la plaque, sur fond clair
        local function Rond(couche, taille, fichier, niveau)
            local t = f:CreateTexture(nil, couche, nil, niveau or 0)
            t:SetSize(taille, taille)
            if fichier then t:SetTexture(TEX .. "Couronnes\\" .. fichier) end
            return t
        end
        R.disque = Rond("ARTWORK", 118, "disque.tga")
        R.icone = Rond("OVERLAY", 104)
        R.anneau = Rond("OVERLAY", 126, "anneau.tga", 2)
        R.titre = Ligne(30, "OUTLINE")
        R.nom = Ligne(21)
        R.detail = Ligne(15)
        R.lignes = {}
        for i = 1, MAXI do R.lignes[i] = Ligne(18) end
        R.tampon = f:CreateTexture(nil, "OVERLAY", nil, 3)
        R.tampon:SetSize(150, 150)
    end
    -- sans tampon à droite, le texte s'écarte un peu du médaillon
    local decalX = s.tampon and 0 or 30
    local function Placer(t, y, texte)
        t:ClearAllPoints()
        t:SetPoint("CENTER", f, "TOP", decalX, y)
        t:SetText(texte)
        -- entre le médaillon et le tampon : on rapetisse s'il le faut
        local police, taille, drapeaux
        if t.GetFont then police, taille, drapeaux = t:GetFont() end
        local large = t.GetStringWidth and t:GetStringWidth() or 0
        if police and taille and large > 270 then
            t:SetFont(police, math.max(12, math.floor(taille * 270 / large)), drapeaux)
        end
        t:Show()
    end
    local c = s.filet
    R.cadre:SetVertexColor(c[1], c[2], c[3])
    -- emblème : la vignette de la bête quand on l'a, sinon l'icône cerclée
    local bete = Vignette(o.nom)
    -- à l'engagement, une bête jamais vue garde son visage pour elle
    local inconnue = false
    if o.genre == "traque" and o.nom then
        local d = MHH_DB or LaChasseDB
        inconnue = not (d and ((d.decouverts and d.decouverts[o.nom])
            or (d.chasses and d.chasses[o.nom])))
    end
    R.disque:SetVertexColor(0.90, 0.80, 0.58, 1)
    R.anneau:SetVertexColor(c[1], c[2], c[3], 1)
    if bete then
        R.icone:SetTexture(bete)
        R.icone:SetTexCoord(0, 1, 0, 1)
        R.icone:SetSize(110, 110)
    else
        R.icone:SetTexture(o.icone or ("Interface\\Icons\\" .. s.icone))
        R.icone:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        R.icone:SetSize(64, 64)
    end
    -- à la place du visage : l'empreinte de la bête et ses navicioles
    if inconnue then
        R.icone:SetTexture(UI .. "vignette_traque.tga")
        R.icone:SetTexCoord(0, 1, 0, 1)
        R.icone:SetSize(104, 104)
    end
    -- les lignes reprennent leur police avant d'être ajustées
    pcall(function()
        MHH_Police(R.detail, 15)
        for i = 1, MAXI do MHH_Police(R.lignes[i], 18) end
    end)
    -- la plaque garde ses proportions : jamais plus basse que 160, et le
    -- texte est alors centré dedans
    local n = math.min(#(o.lignes or {}), MAXI)
    local naturelle = 105 + (o.detail and 23 or 0) + (n > 0 and (29 + 22 * (n - 1)) or 0)
    local decal = math.floor(math.max(0, 160 - naturelle) / 2)
    -- annonce courte (titre + nom) : titre remonté, nom en grand
    local courte = not o.detail and n == 0
    local titre = o.titre or ""
    pcall(function() MHH_Police(R.titre, (#titre <= 19 and 31) or (#titre <= 25 and 25) or 20, "OUTLINE") end)
    R.titre:SetTextColor(s.titre[1], s.titre[2], s.titre[3])
    Placer(R.titre, -99 - decal + (courte and 10 or 0), titre)
    local nom = o.nom or ""
    pcall(function() MHH_Police(R.nom, (#nom <= 26 and (courte and 28 or 21)) or (#nom <= 34 and 21) or 15) end)
    R.nom:SetTextColor(0.97, 0.92, 0.80)
    Placer(R.nom, -133 - decal - (courte and 2 or 0), nom)
    local y = -133 - decal
    if o.detail then
        R.detail:SetTextColor(0.80, 0.70, 0.50)
        y = -156 - decal
        Placer(R.detail, y, "— " .. o.detail .. " —")
    else
        R.detail:Hide()
    end
    local lignes = o.lignes or {}
    for i = 1, MAXI do
        local texte = lignes[i]
        if i == MAXI and #lignes > MAXI then texte = "+ " .. (#lignes - MAXI + 1) .. " autres (voir le carnet)" end
        if texte then
            y = y - ((i == 1) and 29 or 22)
            R.lignes[i]:SetTextColor(0.96, 0.82, 0.46)
            Placer(R.lignes[i], y, texte)
        else
            R.lignes[i]:Hide()
        end
    end
    local bas = math.min(y - 24, -212)
    R.plaque:SetSize(600, -52 - bas)
    local rond = math.min(220, -52 - bas)
    R.soleil:SetSize(2 * rond, rond)
    R.soleil:ClearAllPoints()
    R.soleil:SetPoint("CENTER", R.plaque, "CENTER", 0, 0)
    R.cadre:SetSize(600, -52 - bas)
    f:SetSize(600, -bas)
    local milieu = math.floor((bas - 52) / 2)
    for _, t in ipairs({ R.disque, R.icone, R.anneau }) do
        t:ClearAllPoints()
        t:SetPoint("CENTER", f, "TOPLEFT", 96, milieu)
    end
    -- le tampon mord sur le coin bas droit, comme frappé à la main
    R.tampon:ClearAllPoints()
    R.tampon:SetPoint("CENTER", f, "TOPLEFT", 502, milieu + 1)
    if s.tampon then
        R.tampon:SetTexture(UI .. "patte_victoire.tga")
        R.tampon:SetAlpha(1)
        R.tampon:Show()
    else
        R.tampon:Hide()
    end
    return R
end

local file, age, DUREE = {}, 0, 3.2
local courant -- l'annonce affichée

local f = CreateFrame("Frame", "MHH_AlerteFrame", UIParent)
f:SetSize(600, 200)
f:SetPoint("TOP", UIParent, "TOP", 0, -150)
f:SetFrameStrata("HIGH")
f:Hide()
local tampon -- créé par la première annonce
local frappe   -- temps écoulé depuis le coup de tampon (nil : pas encore)

-- Caché jusqu'au coup, puis il reste posé : une récompense ajoutée en
-- cours de route ne le fait ni apparaître en avance ni retomber
local function Tampon(dt)
    if not tampon or not tampon:IsShown() then return end
    if not frappe and age >= 1.0 then frappe = 0 end
    if not frappe then tampon:SetAlpha(0) return end
    frappe = frappe + dt
    local p = math.min(1, frappe / 0.18)
    local taille = 150 * (2.2 - 1.2 * p) -- il s'abat d'un coup
    tampon:SetSize(taille, taille)
    tampon:SetAlpha(p)
end

local function Peindre(a)
    local R = MHH_PeindreAnnonce(f, a)
    tampon = R.tampon
    -- une annonce chargée reste un peu plus longtemps
    DUREE = math.min(6.5, 3.2 + 0.7 * #(a.lignes or {}))
    Tampon(0)
end

local function Suivante()
    courant = table.remove(file, 1)
    if not courant then f:Hide() return end
    age, frappe = 0, nil
    Peindre(courant)
    f:SetAlpha(0)
    f:Show()
end

f:SetScript("OnUpdate", function(self, dt)
    age = age + dt
    local alpha = math.min(1, age / 0.25)
    if age > DUREE - 0.6 then alpha = math.max(0, (DUREE - age) / 0.6) end
    self:SetAlpha(alpha)
    Tampon(dt)
    if age >= DUREE then Suivante() end
end)

-- L'annonce de victoire en cours ou en attente, s'il y en a une
local function Victoire()
    if courant and f:IsShown() and courant.genre == "victoire" and age < DUREE - 0.6 then return courant end
    for _, a in ipairs(file) do
        if a.genre == "victoire" then return a end
    end
end

-- Ajoute une récompense à l'annonce de victoire. Renvoie false s'il n'y
-- en a pas : l'appelant affiche alors sa propre annonce.
function MHH_AlerteAjouter(texte)
    local a = Victoire()
    if not a or not texte then return false end
    a.lignes = a.lignes or {}
    a.lignes[#a.lignes + 1] = texte
    if a == courant then
        Peindre(a)
        age = math.min(age, 0.6)
    end
    return true
end

-- « En chasse ! » : petite cartouche à part (deux mots ne méritent pas la
-- grande plaque) : vignette à gauche, titre et nom à côté. 4 s puis fondu.
local engage = CreateFrame("Frame", "MHH_EngageFrame", UIParent)
engage:SetSize(245, 56)
engage:SetScale(1.35) -- taille à l'écran de la cartouche
engage:SetPoint("TOP", UIParent, "TOP", 0, -24)
engage:SetFrameStrata("HIGH")
engage:Hide()
local ageEngage = 0
engage:SetScript("OnUpdate", function(self, dt)
    -- un à-coup (chargement) ne doit pas avaler l'animation
    ageEngage = ageEngage + math.min(dt or 0, 0.05)
    if self.animer then self.animer(ageEngage) end
    local alpha = math.min(1, ageEngage / 0.2)
    if ageEngage > 3.4 then alpha = math.max(0, (4.2 - ageEngage) / 0.8) end
    self:SetAlpha(alpha)
    if ageEngage >= 4.2 then self:Hide() end
end)

local E
local function PoserEngage()
    E = {}
    local orange = STYLES.traque.filet
    -- en trois morceaux : les deux pointes gardent leur forme, seul le
    -- milieu s'étire
    local BOUT = 92 / 1024
    local function Trois(couche, fichier)
        local m = {}
        for i = 1, 3 do
            m[i] = engage:CreateTexture(nil, couche)
            m[i]:SetTexture(UI .. fichier)
        end
        m[1]:SetPoint("TOPLEFT")
        m[1]:SetPoint("BOTTOMLEFT")
        m[3]:SetPoint("TOPRIGHT")
        m[3]:SetPoint("BOTTOMRIGHT")
        m[2]:SetPoint("TOPLEFT", m[1], "TOPRIGHT")
        m[2]:SetPoint("BOTTOMRIGHT", m[3], "BOTTOMLEFT")
        m[1]:SetTexCoord(0, BOUT, 0, 1)
        m[2]:SetTexCoord(BOUT, 1 - BOUT, 0, 1)
        m[3]:SetTexCoord(1 - BOUT, 1, 0, 1)
        return {
            Bouts = function(_, h) m[1]:SetWidth(92 * h / 256) m[3]:SetWidth(92 * h / 256) end,
            SetVertexColor = function(_, r, v, b) for i = 1, 3 do m[i]:SetVertexColor(r, v, b) end end,
        }
    end
    E.plaque = Trois("BACKGROUND", "plaque_unie.tga")
    E.soleil = engage:CreateTexture(nil, "BACKGROUND", nil, 1)
    E.soleil:SetTexture(UI .. "plaque_soleil.tga")
    E.soleil:SetPoint("CENTER")
    E.cadre = Trois("BORDER", "annonce_cadre.tga")
    local function Rond(couche, taille, fichier, niveau)
        local t = engage:CreateTexture(nil, couche, nil, niveau or 0)
        t:SetSize(taille, taille)
        t:SetPoint("CENTER", engage, "LEFT", 36, 0)
        if fichier then t:SetTexture(TEX .. "Couronnes\\" .. fichier) end
        return t
    end
    E.disque = Rond("ARTWORK", 46, "disque.tga")
    E.icone = Rond("OVERLAY", 28)
    E.anneau = Rond("OVERLAY", 50, "anneau.tga", 2)
    E.disque:SetVertexColor(0.12, 0.07, 0.03, 1)
    E.anneau:SetVertexColor(orange[1], orange[2], orange[3], 1)
    local function Ligne(taille, drapeaux, y)
        local t = engage:CreateFontString(nil, "OVERLAY", "MHHFontHighlight")
        pcall(function() MHH_Police(t, taille, drapeaux) end)
        t:SetPoint("CENTER", engage, "CENTER", 43, y)
        t:SetShadowColor(0, 0, 0, 1)
        t:SetShadowOffset(1, -1)
        return t
    end
    E.titre = Ligne(22, "OUTLINE", 8)
    E.nom = Ligne(14, "", -12)
    E.titre:SetTextColor(1.00, 0.62, 0.25)
    E.nom:SetTextColor(0.97, 0.92, 0.80)
    -- filet entre le nom de la région et sa note
    E.filet = engage:CreateTexture(nil, "ARTWORK")
    E.filet:SetSize(120, 1)
    E.filet:SetPoint("CENTER", engage, "CENTER", 22, -2)
    E.filet:SetColorTexture(0.80, 0.64, 0.34, 0.65)
    E.filet:Hide()
end

-- entrée de région : même écriture que le carnet, plus posée, au milieu de la
-- place laissée libre à droite de la boussole
local function Composer(doux, taille)
    local x = doux and 20 or 43
    -- à l'entrée de région, la boussole se rapproche un peu du texte
    E.icone:ClearAllPoints()
    E.icone:SetPoint("CENTER", engage, "LEFT", doux and 44 or 36, 0)
    -- la plaque est dessinée en 4 pour 1 : on garde ses proportions
    local h = doux and math.min(70, math.max(62, engage:GetWidth() / 4)) or 56
    engage:SetHeight(h)
    E.plaque:Bouts(h)
    E.cadre:Bouts(h)
    E.soleil:SetSize(2 * h, h)
    E.titre:ClearAllPoints()
    E.titre:SetPoint("CENTER", engage, "CENTER", x, doux and 10 or 8)
    E.nom:ClearAllPoints()
    E.nom:SetPoint("CENTER", engage, "CENTER", x, doux and -13 or -12)
    E.filet:ClearAllPoints()
    E.filet:SetPoint("CENTER", engage, "CENTER", x, -2)
    E.filet:SetShown(doux and true or false)
    pcall(function() MHH_Police(E.nom, doux and 12.5 or 14, "") end)
    if doux then pcall(function() MHH_Police(E.titre, taille - 2, "", "titre") end) end
    for _, fs in ipairs({ E.titre, E.nom }) do
        fs:SetShadowColor(0, 0, 0, doux and 0.75 or 1)
    end
end

-- entrée de région : la boussole fait un tour et cherche le nord, le nom
-- tombe en place, le filet s'étire puis la note monte
local function Animation(x)
    local function Part(t, debut, duree)
        local k = math.max(0, math.min(1, (t - debut) / duree))
        return 1 - (1 - k) * (1 - k) * (1 - k)
    end
    return function(t)
        if E.icone.SetRotation then
            local angle = 6.2832 * (1 - Part(t, 0, 1.2))
            if t > 1.2 and t < 2.8 then
                angle = 0.55 * math.exp(-2.4 * (t - 1.2)) * math.sin(9 * (t - 1.2))
            end
            E.icone:SetRotation(angle)
        end
        local nom, filet, note = Part(t, 0.35, 0.8), Part(t, 0.8, 0.7), Part(t, 1.2, 0.7)
        E.titre:SetAlpha(nom)
        E.titre:SetPoint("CENTER", engage, "CENTER", x, 10 + 20 * (1 - nom))
        E.filet:SetWidth(math.max(1, 120 * filet))
        E.filet:SetAlpha(filet)
        E.nom:SetAlpha(note)
        E.nom:SetPoint("CENTER", engage, "CENTER", x, -13 - 14 * (1 - note))
    end
end

function MHH_CacherEngage() engage:Hide() end

-- La même petite cartouche sert à « En chasse » et à l'entrée de région
local function Cartouche(titreTxt, sousTxt, icone, couleur, bete, doux, mystere)
    if not E then PoserEngage() end
    local nom = sousTxt or ""
    E.titre:SetText(titreTxt or "")
    E.nom:SetText(nom)
    local bord = couleur
    if doux then bord = { 0.66, 0.52, 0.30 } end
    E.titre:SetTextColor(couleur[1], couleur[2], couleur[3])
    E.cadre:SetVertexColor(bord[1], bord[2], bord[3])
    E.anneau:SetVertexColor(bord[1], bord[2], bord[3], 1)
    E.nom:SetTextColor(0.97, 0.92, 0.80)
    if doux then E.nom:SetTextColor(0.78, 0.70, 0.54) end
    -- un long nom (bête ou région) élargit un peu la cartouche
    local nt = #(titreTxt or "")
    -- « doux » (entrée de région) : plus petit, sans contour, ça pique moins
    local taille = (nt <= 16 and 22) or 18
    if doux then taille = (nt <= 16 and 19) or 16 end
    pcall(function() MHH_Police(E.titre, taille, (not doux) and "OUTLINE" or "") end)
    local large = math.max(245, 100 + nt * ((nt <= 16 and 11) or 9.5), 120 + #nom * 7.5)
    engage:SetWidth(large + (doux and 0 or 24))
    Composer(doux, taille)
    engage.animer = nil
    if E.icone.SetRotation then E.icone:SetRotation(0) end
    E.titre:SetAlpha(1)
    E.nom:SetAlpha(1)
    E.disque:SetShown(not bete)
    E.anneau:SetShown(not bete)
    -- la boussole est déjà ronde : elle remplit le médaillon à elle seule
    local ronde = icone == "region_boussole.tga"
    if ronde then
        E.disque:Hide()
        E.anneau:Hide()
        E.icone:SetTexture(UI .. icone)
        E.icone:SetTexCoord(0, 1, 0, 1)
        E.icone:SetSize(46, 46)
    elseif bete then
        E.icone:SetTexture(bete)
        E.icone:SetTexCoord(0, 1, 0, 1)
        E.icone:SetSize(54, 54)
    else
        E.icone:SetTexture("Interface\\Icons\\" .. icone)
        E.icone:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        E.icone:SetSize(28, 28)
    end
    -- bête jamais vue : son empreinte, pas son visage
    E.disque:SetVertexColor(0.12, 0.07, 0.03, 1)
    if mystere then
        E.disque:SetVertexColor(0.90, 0.80, 0.58, 1)
        E.icone:SetTexture(UI .. "vignette_traque.tga")
        E.icone:SetTexCoord(0, 1, 0, 1)
        E.icone:SetSize(42, 42)
    end
    ageEngage = 0
    if doux then
        engage.animer = Animation(20)
        engage.animer(0)
    end
    engage:SetAlpha(0)
    engage:Show()
end

function MHH_AlerteEngage(titreTxt, nom, cle)
    cle = cle or nom -- clé du carnet (le nom affiché peut être traduit)
    local d = MHH_DB or LaChasseDB
    local vue = d and cle and ((d.decouverts and d.decouverts[cle]) or (d.chasses and d.chasses[cle]))
    local bete = cle and ((MHH_CATALOGUE and MHH_CATALOGUE[cle])
        or (MHH_NiveauDe and MHH_NiveauDe(cle) > 0))
    Cartouche(titreTxt, nom, STYLES.traque.icone, { 1.00, 0.62, 0.25 },
        vue and Vignette(cle) or nil, false, bete and not vue)
end

function MHH_AnnonceRegion(zone, sous)
    zone = (zone or ""):gsub("%s*%b()%s*$", "") -- « Gangrebois (Felwood) » : le nom seul
    Cartouche(zone, sous, "region_boussole.tga", { 0.90, 0.83, 0.66 }, nil, true)
end

function MHH_Alerte(genre, titreTxt, nom)
    if not STYLES[genre] then return end
    engage:Hide() -- une seule plaque à l'écran
    -- la capture fait partie de la prise : elle rejoint la victoire
    if genre == "capture" and Victoire() then return end
    file[#file + 1] = { genre = genre, titre = titreTxt, nom = nom }
    if not f:IsShown() then Suivante() end
end

function MHH_AlerteVisible() return f:IsShown() end

function MHH_CacherAlertes()
    file = {}
    courant = nil
    f:Hide()
    engage:Hide()
end

SLASH_MHALERTE1 = "/mhalerte"
SlashCmdList["MHALERTE"] = function(msg)
    local titres = { traque = "TRAQUE ENGAGÉE", victoire = "CHASSE RÉUSSIE",
        capture = "SPÉCIMEN CAPTURÉ !", echec = "CHASSE ÉCHOUÉE" }
    local g = (msg or ""):lower():match("%a+")
    if g == "engage" then MHH_AlerteEngage("EN CHASSE !", "Humar le Fier") return end
    if g == "cible" then -- rejouer la cible du jour
        if MHH_ToastCible then MHH_ToastCible("Marcus Bel", "Les Tarides") end
        return
    end
    if g == "region" then -- rejouer l'entrée de région
        MHH_AnnonceRegion((GetZoneText and GetZoneText()) or "Hurlevent", "1 gibier catalogué")
        return
    end
    if not titres[g] then g = "victoire" end
    MHH_Alerte(g, titres[g], "Humar le Fier")
    if g == "victoire" then
        MHH_AlerteAjouter("Succès : Sans une égratignure")
        MHH_AlerteAjouter("Couronne d'or — 309 cm")
    end
end

-- ================= CHRONO ET RAPPEL DE MISSION =================
-- En cuir, et déplaçables à la souris. /mhplacer montre les deux pour les
-- ranger hors combat ; /mhplacer reset les remet près de la minimap.
do
    local ORANGE, DORE = { 0.85, 0.42, 0.14 }, { 0.90, 0.70, 0.30 }
    local function Plaque(frame, fichier, couche, niveau, c)
        local t = frame:CreateTexture(nil, couche, nil, niveau)
        t:SetAllPoints()
        t:SetTexture(UI .. fichier)
        if c then t:SetVertexColor(c[1], c[2], c[3]) end
        return t
    end

    function MHH_PlacerCadre(frame, cle)
        local p = MHH_DB and MHH_DB.config and MHH_DB.config[cle]
        if not p then return end
        frame:ClearAllPoints()
        frame:SetPoint("CENTER", UIParent, "BOTTOMLEFT", p[1], p[2])
    end

    local function Deplacable(frame, cle)
        frame:SetMovable(true)
        frame:SetClampedToScreen(true)
        frame:EnableMouse(true)
        frame:RegisterForDrag("LeftButton")
        frame:SetScript("OnDragStart", function(self) self:StartMoving() end)
        frame:SetScript("OnDragStop", function(self)
            self:StopMovingOrSizing()
            local x, y = self:GetCenter()
            if x and MHH_DB and MHH_DB.config then
                MHH_DB.config[cle] = { x, y }
                MHH_PlacerCadre(self, cle)
            end
        end)
    end

    local rappelPlaque, rappelCadre
    function MHH_HabillerRappel(actif)
        local f = MHH_indicateurChasse
        if not f then return end
        if not rappelPlaque then
            if not actif then return end
            rappelPlaque = Plaque(f, "plaque_unie.tga", "BORDER", 0)
            rappelCadre = Plaque(f, "annonce_cadre.tga", "BORDER", 1, DORE)
        end
        rappelPlaque:SetShown(actif and true or false)
        rappelCadre:SetShown(actif and true or false)
    end

    local chrono = MHH_chronoMini
    local chronoDefaut = chrono and { chrono:GetPoint(1) }
    if chrono then
        local cadre = Plaque(chrono, "annonce_cadre.tga", "ARTWORK", 1, ORANGE)
        Deplacable(chrono, "posChrono")
        chrono:HookScript("OnShow", function(self)
            local cuir = MHH_chronoMiniFond and MHH_chronoMiniFond:IsShown()
            cadre:SetShown(cuir and true or false)
            if cuir then pcall(function() self:SetBackdrop(nil) end) end
            MHH_PlacerCadre(self, "posChrono")
        end)
    end
    if MHH_indicateurChasse then Deplacable(MHH_indicateurChasse, "posRappel") end

    local placement = false
    SLASH_MHPLACER1 = "/mhplacer"
    SlashCmdList["MHPLACER"] = function(msg)
        local function Dire(t) DEFAULT_CHAT_FRAME:AddMessage("|cffffd100[MH Hunt]|r " .. t) end
        if (msg or ""):lower():match("reset") then
            if MHH_DB and MHH_DB.config then
                MHH_DB.config.posChrono, MHH_DB.config.posRappel = nil, nil
            end
            if chrono and chronoDefaut[1] then
                chrono:ClearAllPoints()
                chrono:SetPoint(unpack(chronoDefaut))
            end
            placement = false
            if chrono then chrono:Hide() end
            if MHH_MajIndicateur then MHH_MajIndicateur() end
            Dire("Chrono et rappel de mission remis à leur place.")
            return
        end
        placement = not placement
        if not placement then
            if chrono then chrono:Hide() end
            if MHH_MajIndicateur then MHH_MajIndicateur() end
            Dire("Positions enregistrées.")
            return
        end
        local custom = MHH_DB and MHH_DB.config and MHH_DB.config.texUI == "custom"
        if chrono then
            if custom and MHH_chronoMiniFond then MHH_chronoMiniFond:Show() end
            MHH_chronoMiniTxt:SetText("|cffff7a1a0:42|r  |cffc9ad78(1:10)|r")
            chrono:Show()
        end
        local r = MHH_indicateurChasse
        if r then
            MHH_HabillerRappel(custom)
            if custom then pcall(function() r:SetBackdrop(nil) end) end
            r:SetSize(170, 30)
            for _, reg in ipairs({ r:GetRegions() }) do
                if reg.SetText then reg:SetText("|cffffd100Mission acceptée :|r\n|cffffff00Humar le Fier|r") end
            end
            r:SetAlpha(1)
            MHH_PlacerCadre(r, "posRappel")
            r:Show()
        end
        Dire("Glisse les deux plaques à la souris, puis retape /mhplacer. (/mhplacer reset pour annuler)")
    end
end
