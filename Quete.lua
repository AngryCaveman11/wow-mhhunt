-- MHHunt — Quete.lua : charger APRÈS mhhunt.lua
-- Matériaux, résultat de quête, bêtes redoutables, recherche et forge.
local UI = "Interface\\AddOns\\MHHunt\\Textures\\UI\\"
local L = MHH_L or function(s) return s end
local function DB() return MHH_DB end
local function Dire(m) DEFAULT_CHAT_FRAME:AddMessage("|cffffd100[MH Hunt]|r " .. m) end

-- ================= OUTILS D'INTERFACE (repris par Carte et Refuge) =========
local U = {}
MHH_UI = U
U.CREME, U.OR, U.ENCRE, U.BRUN = { 0.94, 0.89, 0.75 }, { 0.87, 0.74, 0.49 }, { 0.14, 0.08, 0.03 }, { 0.40, 0.26, 0.13 }

local minuteurs, horloge = {}, CreateFrame("Frame")
horloge:Hide()
horloge:SetScript("OnUpdate", function(self)
    local t = GetTime()
    for i = #minuteurs, 1, -1 do
        if t >= minuteurs[i][1] then
            local f = table.remove(minuteurs, i)[2]
            pcall(f)
        end
    end
    if #minuteurs == 0 then self:Hide() end
end)
function U.Apres(s, f)
    minuteurs[#minuteurs + 1] = { GetTime() + s, f }
    horloge:Show()
end

function U.Aplat(p, x, y, w, h, r, g, b, a, couche, n)
    local t = p:CreateTexture(nil, couche or "BORDER", nil, n or 0)
    t:SetPoint("TOPLEFT", p, "TOPLEFT", x, y)
    t:SetSize(w, h)
    t:SetColorTexture(r, g, b, a or 1)
    return t
end

function U.Image(p, x, y, w, h, fichier, couche, n)
    local t = p:CreateTexture(nil, couche or "ARTWORK", nil, n or 0)
    t:SetPoint("TOPLEFT", p, "TOPLEFT", x, y)
    t:SetSize(w, h)
    if fichier then t:SetTexture(fichier) end
    return t
end

-- ancre : point du texte posé sur le coin haut gauche du parent
function U.Txt(p, taille, c, x, y, largeur, ancre)
    local fs = p:CreateFontString(nil, "OVERLAY", "MHHFontHighlight")
    pcall(function() MHH_Police(fs, taille) end)
    fs:SetPoint(ancre or "TOPLEFT", p, "TOPLEFT", x, y)
    if largeur then fs:SetWidth(largeur) end
    local j = "LEFT"
    if ancre == "TOP" or ancre == "CENTER" then j = "CENTER" elseif ancre == "TOPRIGHT" or ancre == "RIGHT" then j = "RIGHT" end
    fs:SetJustifyH(j)
    fs:SetTextColor(c[1], c[2], c[3])
    if c == U.ENCRE or c == U.BRUN then
        fs:SetShadowOffset(0, 0)
    else
        fs:SetShadowColor(0, 0, 0, 1)
        fs:SetShadowOffset(1, -1)
    end
    return fs
end

function U.Bouton(p, x, y, w, h, libelle, clic)
    local b = CreateFrame("Button", nil, p)
    b:SetPoint("TOPLEFT", p, "TOPLEFT", x, y)
    b:SetSize(w, h)
    U.Aplat(b, 0, 0, w, h, 0.72, 0.56, 0.28, 1, "BACKGROUND")
    U.Aplat(b, 1, -1, w - 2, h - 2, 0.28, 0.16, 0.07, 1, "BORDER")
    b.lbl = U.Txt(b, 10.5, U.CREME, w / 2, -h / 2, nil, "CENTER")
    b.lbl:SetText(libelle or "")
    local s = b:CreateTexture(nil, "HIGHLIGHT")
    s:SetAllPoints()
    s:SetColorTexture(0.55, 0.90, 0.25, 0.28)
    if clic then b:SetScript("OnClick", clic) end
    return b
end

-- cadre de bronze sculpté posé par-dessus la fenêtre : ferrures aux angles,
-- montants de bois cerclé, plaque de titre et sceau de fermeture
local function Cadre(f, w, h, teinte, titre)
    local c = CreateFrame("Frame", nil, f)
    c:SetAllPoints()
    c:SetFrameLevel(f:GetFrameLevel() + 20)
    local function Piece(fichier, x, y, lw, lh, niveau)
        return U.Image(c, x, y, lw, lh, UI .. fichier .. ".tga", "ARTWORK", niveau or 0)
    end
    local haut = Piece("cadre_bord", 20, 9, w - 40, 12)
    haut:SetTexCoord(0, (w - 40) / 96, 0, 1)
    local bas = Piece("cadre_bord", 20, -h + 3, w - 40, 12)
    bas:SetTexCoord(0, (w - 40) / 96, 1, 0)
    local gauche = Piece("cadre_montant", -9, -20, 12, h - 40)
    gauche:SetTexCoord(0, 1, 0, (h - 40) / 96)
    local droite = Piece("cadre_montant", w - 3, -20, 12, h - 40)
    droite:SetTexCoord(1, 0, 0, (h - 40) / 96)
    pcall(function()
        haut:SetTexture(UI .. "cadre_bord.tga", "REPEAT", "CLAMP")
        bas:SetTexture(UI .. "cadre_bord.tga", "REPEAT", "CLAMP")
        gauche:SetTexture(UI .. "cadre_montant.tga", "CLAMP", "REPEAT")
        droite:SetTexture(UI .. "cadre_montant.tga", "CLAMP", "REPEAT")
    end)
    local T = 44
    Piece("cadre_coin", -11, 11, T, T, 2):SetTexCoord(0, 1, 0, 1)
    Piece("cadre_coin", w + 11 - T, 11, T, T, 2):SetTexCoord(1, 0, 0, 1)
    Piece("cadre_coin", -11, -h - 11 + T, T, T, 2):SetTexCoord(0, 1, 1, 0)
    Piece("cadre_coin", w + 11 - T, -h - 11 + T, T, T, 2):SetTexCoord(1, 0, 1, 0)
    local lp = math.min(w - 90, 340)
    local fond = Piece("titre_fond", (w - lp) / 2, 3, lp, 40, 3)
    fond:SetVertexColor(math.min(1, teinte[1] * 1.25), math.min(1, teinte[2] * 1.25), math.min(1, teinte[3] * 1.25))
    Piece("titre_bronze", (w - lp) / 2, 3, lp, 40, 4)
    f.titre = U.Txt(c, 14, U.CREME, w / 2, -17, nil, "CENTER")
    f.titre:SetText(titre or "")
    -- le sceau de fermeture, à cheval sur l'angle
    local x = CreateFrame("Button", nil, c)
    x:SetSize(30, 30)
    x:SetPoint("CENTER", f, "TOPRIGHT", -5, -5)
    x:SetFrameLevel(c:GetFrameLevel() + 2)
    local sceau = x:CreateTexture(nil, "ARTWORK")
    sceau:SetAllPoints()
    sceau:SetTexture(UI .. "fermer.tga")
    local survol = x:CreateTexture(nil, "HIGHLIGHT")
    survol:SetAllPoints()
    survol:SetTexture(UI .. "fermer.tga")
    survol:SetBlendMode("ADD")
    survol:SetAlpha(0.35)
    x:SetScript("OnClick", function() f:Hide() end)
end

function U.Fenetre(nom, w, h, titre, couleur)
    local f = CreateFrame("Frame", nom, UIParent)
    f:SetSize(w, h)
    f:SetPoint("CENTER", 0, 40)
    f:SetFrameStrata("DIALOG")
    f:SetToplevel(true)
    f:EnableMouse(true)
    f:SetMovable(true)
    f:SetClampedToScreen(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    U.Aplat(f, -4, 4, w + 8, h + 8, 0.16, 0.09, 0.04, 1, "BACKGROUND", -2)
    U.Image(f, 0, 0, w, h, UI .. "carte_avis.tga", "BACKGROUND", 0)
    local c = couleur or { 0.34, 0.20, 0.09 }
    f.bande = U.Aplat(f, 3, -3, w - 6, 30, c[1] * 0.5, c[2] * 0.5, c[3] * 0.5, 1, "BORDER")
    Cadre(f, w, h, c, titre)
    f:Hide()
    if nom and UISpecialFrames then table.insert(UISpecialFrames, nom) end
    return f
end

function U.Vignette(nom)
    local d = DB()
    local vu = d and ((d.decouverts and d.decouverts[nom]) or (d.chasses and d.chasses[nom]))
    return (vu and MHH_VignetteSpecimen and MHH_VignetteSpecimen(nom))
        or "Interface\\AddOns\\MHHunt\\Textures\\Specimens\\inconnu.tga"
end

function U.Affiche(nom)
    return (MHH_NomAffiche and MHH_NomAffiche(nom)) or nom or "?"
end

-- ================= MATÉRIAUX =================
MHH_MATERIAUX = {
    { cle = "croc",   nom = L("Croc"),           icone = "INV_Misc_MonsterFang_01" },
    { cle = "griffe", nom = L("Griffe"),         icone = "INV_Misc_MonsterClaw_04" },
    { cle = "peau",   nom = L("Peau"),           icone = "INV_Misc_Pelt_Wolf_01" },
    { cle = "os",     nom = L("Os"),             icone = "INV_Misc_Bone_01" },
    { cle = "ecaille", nom = L("Écaille"),       icone = "INV_Misc_MonsterScales_05" },
    { cle = "gemme",  nom = L("Gemme de chasse"), icone = "INV_Misc_Gem_Ruby_01" },
    { cle = "eclat",  nom = L("Éclat redoutable"), icone = "INV_Misc_Gem_Amethyst_02" },
}
local PAR_CLE = {}
for _, m in ipairs(MHH_MATERIAUX) do PAR_CLE[m.cle] = m end
MHH_MATERIAU = PAR_CLE

function MHH_Stock(cle)
    local d = DB()
    return d and d.butin and d.butin[cle] or 0
end

function MHH_AjouterButin(cle, n)
    local d = DB()
    if not d or not PAR_CLE[cle] then return end
    d.butin = d.butin or {}
    d.butin[cle] = math.max(0, (d.butin[cle] or 0) + n)
end

function MHH_PeutPayer(cout)
    for cle, n in pairs(cout) do
        if MHH_Stock(cle) < n then return false end
    end
    return true
end

function MHH_Payer(cout)
    if not MHH_PeutPayer(cout) then return false end
    for cle, n in pairs(cout) do MHH_AjouterButin(cle, -n) end
    return true
end

-- « 3 Croc, 2 Os » : en rouge ce qui manque
function MHH_CoutTexte(cout)
    local t = {}
    for _, m in ipairs(MHH_MATERIAUX) do
        local n = cout[m.cle]
        if n then
            local ok = MHH_Stock(m.cle) >= n
            t[#t + 1] = (ok and "|cff1f5210" or "|cff8a1c0c") .. n .. " " .. m.nom .. "|r"
        end
    end
    return table.concat(t, ", ")
end

-- ================= RECHERCHE =================
local SEUILS = { 1, 2, 4, 7, 10 }
function MHH_Recherche(nom)
    local d = DB()
    local c = d and d.chasses and d.chasses[nom]
    local n = c and c.kills or 0
    local niv = 0
    for i, s in ipairs(SEUILS) do
        if n >= s then niv = i end
    end
    return niv, n, SEUILS[niv + 1]
end

-- la matière signature d'une espèce ne change jamais
local SIGNATURES = { "croc", "griffe", "peau", "os", "ecaille" }
function MHH_Signature(nom)
    local h = 0
    for i = 1, #(nom or "") do h = (h * 31 + nom:byte(i)) % 100003 end
    return SIGNATURES[h % #SIGNATURES + 1]
end

-- ================= FINITIONS (FORGE) : cosmétique uniquement =================
MHH_FINITIONS = {
    { cle = "os",     nom = L("Os"),        coul = { 0.96, 0.90, 0.72 }, cout = { os = 6, croc = 2 } },
    { cle = "ecaille", nom = L("Écaille"),  coul = { 0.30, 0.85, 0.66 }, cout = { ecaille = 6, peau = 3 } },
    { cle = "rubis",  nom = L("Rubis"),     coul = { 1.00, 0.36, 0.30 }, cout = { gemme = 2, griffe = 5 } },
    { cle = "abysse", nom = L("Redoutable"), coul = { 0.80, 0.50, 1.00 }, cout = { eclat = 2, gemme = 1 } },
}
local FINITION = {}
for _, f in ipairs(MHH_FINITIONS) do FINITION[f.cle] = f end

-- couleur portée par une arme (ou par la carte : cible « carte »)
function MHH_Finition(cible)
    local d = DB()
    local cle = d and d.finitions and d.finitions[cible]
    return cle and FINITION[cle] and FINITION[cle].coul, cle
end
function MHH_CouleurFinition(cle)
    return FINITION[cle] and FINITION[cle].coul
end

-- ================= BÊTES REDOUTABLES =================
local redoutables = {}
function MHH_TempereDebut(nom)
    if not nom or redoutables[nom] then return end
    if math.random() >= 0.10 then
        redoutables[nom] = false
        return
    end
    redoutables[nom] = true
    U.Apres(6, function()
        if MHH_AlerteEngage then MHH_AlerteEngage("|cffe07bffBÊTE REDOUTABLE|r", U.Affiche(nom)) end
        Dire("|cffe07bff" .. U.Affiche(nom) .. L(" est d'une espèce redoutable : butin doublé et éclat rare à la clé.|r"))
    end)
end

-- ================= RÉSULTAT DE QUÊTE =================
local R
local function Resultat()
    if R then return R end
    R = U.Fenetre("MHH_ResultatQuete", 340, 380, L("RÉSULTAT DE QUÊTE"), { 0.20, 0.33, 0.17 })
    -- sur le côté droit, pour laisser le milieu de l'écran libre
    local large = UIParent.GetWidth and tonumber(UIParent:GetWidth()) or 1600
    R:ClearAllPoints()
    R:SetPoint("CENTER", UIParent, "CENTER", math.floor(large * 0.25), 30)
    U.Aplat(R, 14, -40, 66, 66, 0.34, 0.20, 0.09, 1, "ARTWORK", 1)
    U.Aplat(R, 16, -42, 62, 62, 0.72, 0.56, 0.28, 1, "ARTWORK", 2)
    U.Image(R, 17, -43, 60, 60, "Interface\\AddOns\\MHHunt\\Textures\\Vignettes\\parchemin.tga", "ARTWORK", 3)
    R.img = U.Image(R, 17, -43, 60, 60, nil, "ARTWORK", 4)
    -- balafres, couteau à dépecer et empreintes dans le parchemin
    U.Image(R, 0, 0, 340, 380, UI .. "fond_depecage.tga", "BACKGROUND", 1)
    R.nom = U.Txt(R, 13.5, U.ENCRE, 92, -43, 232)
    R.infos = U.Txt(R, 10.5, U.BRUN, 92, -62, 232)
    R.infos:SetSpacing(2)
    U.Aplat(R, 14, -124, 312, 20, 0.34, 0.20, 0.09, 1, "ARTWORK")
    U.Txt(R, 11.5, U.CREME, 170, -134, nil, "CENTER"):SetText(L("DÉPEÇAGE"))
    -- le butin posé sur son feuillet, bordé de cuir, une ligne sur deux teintée
    R.boite = {
        fond = U.Aplat(R, 14, -144, 312, 136, 0.93, 0.85, 0.68, 0.92, "BORDER", 1),
        g = U.Aplat(R, 14, -144, 2, 136, 0.34, 0.20, 0.09, 1, "BORDER", 3),
        d = U.Aplat(R, 324, -144, 2, 136, 0.34, 0.20, 0.09, 1, "BORDER", 3),
        b = U.Aplat(R, 14, -278, 312, 2, 0.34, 0.20, 0.09, 1, "BORDER", 3),
    }
    R.lignes = {}
    for i = 1, 6 do
        local y = -150 - (i - 1) * 22
        local l = {}
        if i % 2 == 0 then l.raie = U.Aplat(R, 16, y + 2, 308, 21, 0.55, 0.38, 0.18, 0.16, "BORDER", 2) end
        l.icone = U.Image(R, 22, y, 18, 18)
        l.icone:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        l.icone:ClearAllPoints() -- par le centre : elle grossit sur place
        l.icone:SetPoint("CENTER", R, "TOPLEFT", 31, y - 9)
        l.nom = U.Txt(R, 11, U.ENCRE, 48, y - 3, 200)
        l.qte = U.Txt(R, 11.5, U.ENCRE, 316, y - 3, nil, "TOPRIGHT")
        l.eclat = U.Aplat(R, 16, y + 2, 308, 21, 1, 0.82, 0.35, 0, "ARTWORK", 1)
        R.lignes[i] = l
    end
    U.Bouton(R, 60, -284, 104, 22, L("La forge"), function() MHH_OuvrirForge() end)
    U.Bouton(R, 176, -284, 104, 22, L("Fermer"), function() R:Hide() end)
    -- chaque trouvaille arrive à son tour, avec un éclair (plus long si rare)
    local anim = CreateFrame("Frame", nil, R)
    anim:SetScript("OnUpdate", function(_, dt)
        if not R.age then return end
        R.age = R.age + math.min(dt or 0, 0.05)
        local fini = true
        for i = 1, R.nombre or 0 do
            local l = R.lignes[i]
            local t = R.age - 0.5 - (i - 1) * 0.42
            local a = math.max(0, math.min(1, t / 0.18))
            l.icone:SetAlpha(a)
            l.nom:SetAlpha(a)
            l.qte:SetAlpha(a)
            local taille = 18 + 12 * math.max(0, 1 - math.max(0, t) / 0.25)
            l.icone:SetSize(taille, taille)
            local duree = l.rare and 1.4 or 0.45
            local force = 0
            if t > 0 and t < duree then force = (l.rare and 0.75 or 0.45) * (1 - t / duree) end
            if l.rare and t >= duree then force = 0.18 end
            l.eclat:SetAlpha(force)
            if t < duree then fini = false end
        end
        if fini then R.age = nil end
    end)
    return R
end

local function Montrer(q)
    local f = Resultat()
    f.img:SetTexture(U.Vignette(q.nom))
    f.nom:SetText(U.Affiche(q.nom) .. (q.redoutable and "  |cff6a1a8a(redoutable)|r" or ""))
    local infos = {}
    if q.duree then infos[#infos + 1] = L("Temps : ") .. math.floor(q.duree / 60) .. " min " .. (q.duree % 60) .. " s" end
    if q.couronne then infos[#infos + 1] = L("Couronne ") .. (q.couronne == "or" and L("d'or") or L("d'argent")) end
    if q.intact then infos[#infos + 1] = L("Sans une égratignure") end
    local niv = MHH_Recherche(q.nom)
    infos[#infos + 1] = L("Recherche : niveau ") .. niv .. "/5" .. (q.montee and "  |cff1f5210" .. L("(en hausse !)") .. "|r" or "")
    f.infos:SetText(table.concat(infos, "\n"))
    local i = 0
    for _, m in ipairs(MHH_MATERIAUX) do
        local n = q.gains[m.cle]
        if n and i < 6 then
            i = i + 1
            local l = f.lignes[i]
            l.icone:SetTexture("Interface\\Icons\\" .. m.icone)
            l.icone:Show()
            l.nom:SetText(m.nom)
            l.qte:SetText("x" .. n)
            l.rare = (m.cle == "gemme" or m.cle == "eclat")
            if m.cle == "eclat" then l.eclat:SetColorTexture(0.62, 0.30, 0.85, 1)
            else l.eclat:SetColorTexture(1, 0.78, 0.25, 1) end
            l.eclat:SetAlpha(0)
            l.icone:SetAlpha(0)
            l.nom:SetAlpha(0)
            l.qte:SetAlpha(0)
        end
    end
    for k = i + 1, 6 do
        f.lignes[k].icone:Hide()
        f.lignes[k].nom:SetText("")
        f.lignes[k].qte:SetText("")
        f.lignes[k].eclat:SetAlpha(0)
    end
    for k = 1, 6 do
        local raie = f.lignes[k].raie
        if raie then if k <= i then raie:Show() else raie:Hide() end end
    end
    -- le feuillet s'arrête sous la dernière trouvaille
    local haut = i * 22 + 10
    for cle, t in pairs(f.boite) do
        if cle ~= "b" then t:SetHeight(haut) end
        if i > 0 then t:Show() else t:Hide() end
    end
    f.boite.b:ClearAllPoints()
    f.boite.b:SetPoint("TOPLEFT", f, "TOPLEFT", 14, -142 - haut)
    f.nombre, f.age = i, 0
    f:Show()
end

-- après la bannière de victoire, et jamais en plein combat
local function Programmer(q, delai)
    U.Apres(delai, function()
        if UnitAffectingCombat and UnitAffectingCombat("player") then
            Programmer(q, 3)
        else
            Montrer(q)
        end
    end)
end

local dernier
function MHH_QuetePrise(info)
    local d = DB()
    if not d or not info or not info.nom then return end
    local nom = info.nom
    local niv = MHH_Recherche(nom)
    local c = d.chasses and d.chasses[nom]
    local montee = false
    for _, s in ipairs(SEUILS) do
        if c and c.kills == s then montee = true end
    end
    local redoutable = redoutables[nom] == true
    redoutables[nom] = nil

    local gains = {}
    local function Gain(cle, n) gains[cle] = (gains[cle] or 0) + n end
    Gain(MHH_Signature(nom), 2)
    local tirages = 2
    if niv >= 3 then tirages = tirages + 1 end
    for _ = 1, tirages do Gain(SIGNATURES[math.random(#SIGNATURES)], 1) end
    local chanceGemme = 0.12
    if info.couronne then chanceGemme = chanceGemme + 0.35 end
    if info.intact then chanceGemme = chanceGemme + 0.10 end
    if niv >= 4 then chanceGemme = chanceGemme + 0.10 end
    if math.random() < chanceGemme then Gain("gemme", 1) end
    if redoutable then
        for cle, n in pairs(gains) do gains[cle] = n * 2 end
        Gain("eclat", 1)
    end
    for cle, n in pairs(gains) do MHH_AjouterButin(cle, n) end

    dernier = { nom = nom, duree = info.duree, couronne = info.couronne, intact = info.intact,
        redoutable = redoutable, montee = montee, gains = gains }
    if MHH_RefugePrise then pcall(MHH_RefugePrise, dernier) end
    if d.config.resultat ~= false then Programmer(dernier, 5) end
end

SLASH_MHHBUTIN1 = "/mhbutin"
SlashCmdList.MHHBUTIN = function(arg)
    if (arg or ""):lower():match("off") then
        DB().config.resultat = false
        Dire(L("Écran de résultat désactivé (/mhbutin on pour le remettre)."))
    elseif (arg or ""):lower():match("on") then
        DB().config.resultat = true
        Dire(L("Écran de résultat activé."))
    elseif (arg or ""):lower():match("test") then
        Montrer({ nom = "Bjarn", duree = 87, couronne = "or", intact = true, montee = true,
            gains = { croc = 3, os = 1, peau = 2, gemme = 1 } })
    elseif dernier then
        Montrer(dernier)
    else
        MHH_OuvrirForge()
    end
end

-- ================= LA FORGE =================
local F
local function CiblesForge()
    local liste, vu = {}, {}
    local function Ajouter(c, lib)
        if not vu[c] then
            vu[c] = true
            liste[#liste + 1] = { cle = c, nom = lib or L(c) }
        end
    end
    Ajouter("carte", L("Cadre de ta carte"))
    local _, jeton = UnitClass("player")
    for _, t in ipairs((MHH_ARMES_PAR_CLASSE and MHH_ARMES_PAR_CLASSE[(jeton or ""):upper()]) or MHH_TYPES_ARMES or {}) do
        Ajouter(t)
    end
    local autres = {}
    for t, n in pairs(DB().armes or {}) do if (tonumber(n) or 0) > 0 then autres[#autres + 1] = t end end
    table.sort(autres)
    for _, t in ipairs(autres) do Ajouter(t) end
    return liste
end

local PAR_PAGE, pageF = 7, 1
local function Rafraichir()
    for i, m in ipairs(MHH_MATERIAUX) do F.stock[i]:SetText(MHH_Stock(m.cle)) end
    local d = DB()
    d.forge, d.finitions = d.forge or {}, d.finitions or {}
    local cibles = CiblesForge()
    local pages = math.max(1, math.ceil(#cibles / PAR_PAGE))
    pageF = math.max(1, math.min(pages, pageF))
    F.page:SetText(pageF .. " / " .. pages)
    for i, l in ipairs(F.lignes) do
        local c = cibles[(pageF - 1) * PAR_PAGE + i]
        l.cible = c
        l.cadre:SetShown(c ~= nil)
        if c then
            l.nom:SetText(c.nom)
            for k, f in ipairs(MHH_FINITIONS) do
                local b, possede = l.btn[k], d.forge[c.cle .. ":" .. f.cle]
                if d.finitions[c.cle] == f.cle then
                    b.lbl:SetText("|cffa9d86e> " .. f.nom .. " <|r")
                elseif possede then
                    b.lbl:SetText(f.nom)
                else
                    b.lbl:SetText((MHH_PeutPayer(f.cout) and "|cffddbd7c" or "|cff8c7c62") .. f.nom .. "|r")
                end
            end
        end
    end
end

local function Choisir(c, f)
    if not c then return end
    local d = DB()
    local id = c.cle .. ":" .. f.cle
    if d.forge[id] then
        d.finitions[c.cle] = (d.finitions[c.cle] ~= f.cle) and f.cle or nil
    elseif MHH_Payer(f.cout) then
        d.forge[id], d.finitions[c.cle] = true, f.cle
        Dire(L("Forgé : ") .. c.nom .. " (" .. f.nom .. ").")
        if PlaySound then pcall(PlaySound, 888) end
    else
        Dire(L("Il manque des matériaux : ") .. MHH_CoutTexte(f.cout))
    end
    Rafraichir()
end

-- quelques braises qui montent du lingot
local function Braises(f)
    local c = CreateFrame("Frame", nil, f)
    c:SetAllPoints()
    local b = {}
    for i = 1, 16 do
        local t = c:CreateTexture(nil, "ARTWORK", nil, 2)
        t:SetTexture("Interface\\AddOns\\MHHunt\\Textures\\Vie\\point.tga")
        t:SetBlendMode("ADD")
        t:SetSize(3 + i % 3, 3 + i % 3)
        t:SetVertexColor(1, 0.55 + 0.04 * (i % 5), 0.15)
        b[i] = t
    end
    local age = 0
    c:SetScript("OnUpdate", function(_, dt)
        age = age + math.min(dt or 0, 0.05)
        for i, t in ipairs(b) do
            local p = (age / (2.2 + (i % 4) * 0.5) + i * 0.137) % 1
            local x = 147 + ((i * 17) % 40) - 20 + math.sin(age * 1.7 + i) * 6 * p
            local y = -184 + 120 * p
            if i > 9 then -- celles du foyer
                p = (age / (1.3 + (i % 3) * 0.4) + i * 0.291) % 1
                x = 24 + ((i * 13) % 24) - 12 + math.sin(age * 2.6 + i) * 9 * p
                y = -228 + 92 * p
            end
            t:ClearAllPoints()
            t:SetPoint("CENTER", f, "TOPLEFT", x, y)
            t:SetAlpha(math.sin(math.pi * p) * 0.85)
        end
    end)
end

-- le feu de la fournaise : 32 images en boucle, fondues deux à deux,
-- déjà découpées pour passer derrière la grille et l'enclume
local function Feu(f)
    local c = CreateFrame("Frame", nil, f)
    c:SetAllPoints()
    local function Lueur(x, y, w, h, r, g, b)
        local t = c:CreateTexture(nil, "ARTWORK", nil, 0)
        t:SetTexture("Interface\\AddOns\\MHHunt\\Textures\\Vie\\point.tga")
        t:SetBlendMode("ADD")
        t:SetSize(w, h)
        t:SetPoint("CENTER", f, "TOPLEFT", x, y)
        t:SetVertexColor(r, g, b)
        return t
    end
    local halo = Lueur(30, -232, 170, 150, 1, 0.42, 0.08)
    local lingot = Lueur(147, -183, 76, 34, 1, 0.50, 0.12)
    local flamme = {}
    for k = 1, 2 do
        local t = c:CreateTexture(nil, "ARTWORK", nil, 1)
        t:SetTexture(UI .. "feu_forge.tga")
        t:SetBlendMode("ADD")
        t:SetPoint("TOPLEFT", f, "TOPLEFT", 5, -177)
        t:SetSize(62, 90)
        flamme[k] = t
    end
    local function Image(t, n)
        local col, lig = n % 8, math.floor(n / 8)
        t:SetTexCoord(col / 8, (col + 1) / 8, lig / 4, (lig + 1) / 4)
    end
    local age = 0
    local function Animer(_, dt)
        age = (age + math.min(dt or 0, 0.05)) % 1000
        local pos = age * 17
        local n = math.floor(pos) % 32
        local reste = pos - math.floor(pos)
        Image(flamme[1], n)
        Image(flamme[2], (n + 1) % 32)
        flamme[1]:SetAlpha(0.85 * (1 - reste))
        flamme[2]:SetAlpha(0.85 * reste)
        local vacille = math.sin(age * 9.1) * 0.5 + math.sin(age * 14.3 + 1) * 0.3 + math.sin(age * 3.7) * 0.4
        halo:SetAlpha(0.20 + 0.07 * vacille)
        lingot:SetAlpha(0.28 + 0.12 * math.sin(age * 2.1) + 0.04 * vacille)
    end
    c:SetScript("OnUpdate", Animer)
    Animer(c, 0)
end

function MHH_OuvrirForge()
    local d = DB()
    if not d then return end
    if not F then
        F = U.Fenetre("MHH_Forge", 660, 360, L("LA FORGE DU CAMP"), { 0.50, 0.17, 0.11 })
        -- l'atelier : enclume à gauche, l'établi à droite
        U.Image(F, 0, 0, 660, 360, UI .. "fond_forge.tga", "BACKGROUND", 1)
        local G = CreateFrame("Frame", nil, F)
        G:SetPoint("TOPLEFT", F, "TOPLEFT", 228, 0)
        G:SetSize(428, 360)
        U.Image(G, 2, -104, 422, 212, UI .. "carte_avis.tga", "BACKGROUND", 2)
        Feu(F)
        Braises(F)
        F.stock = {}
        for i, m in ipairs(MHH_MATERIAUX) do
            local x = 10 + (i - 1) * 59
            local b = CreateFrame("Frame", nil, G)
            b:SetPoint("TOPLEFT", G, "TOPLEFT", x, -44)
            b:SetSize(50, 44)
            U.Aplat(b, 10, 3, 30, 30, 0.72, 0.56, 0.28, 0.9, "BACKGROUND", 3)
            U.Aplat(b, 11, 2, 28, 28, 0.10, 0.06, 0.03, 1, "BORDER")
            b:EnableMouse(true)
            b:SetScript("OnEnter", function(self)
                GameTooltip:SetOwner(self, "ANCHOR_TOP")
                GameTooltip:SetText(m.nom, 1, 0.82, 0.3)
                GameTooltip:Show()
            end)
            b:SetScript("OnLeave", function() GameTooltip:Hide() end)
            U.Image(b, 13, 0, 24, 24, "Interface\\Icons\\" .. m.icone):SetTexCoord(0.08, 0.92, 0.08, 0.92)
            F.stock[i] = U.Txt(b, 12, U.CREME, 25, -30, nil, "TOP")
        end
        U.Txt(G, 9.5, U.OR, 214, -90, nil, "TOP"):SetText(L("Teinte armes ou carte avec tes trophées. Décoratif : survole pour le coût."))
        F.lignes = {}
        for i = 1, PAR_PAGE do
            local y = -112 - (i - 1) * 28
            local cadre = CreateFrame("Frame", nil, G)
            cadre:SetPoint("TOPLEFT", G, "TOPLEFT", 6, y)
            cadre:SetSize(414, 24)
            U.Aplat(cadre, 0, 0, 414, 1, 0.45, 0.30, 0.15, 0.5, "ARTWORK")
            local l = { cadre = cadre, btn = {} }
            l.nom = U.Txt(cadre, 10.5, U.ENCRE, 6, -7, 122)
            for k, f in ipairs(MHH_FINITIONS) do
                local x = 130 + (k - 1) * 71
                local b = U.Bouton(cadre, x, -3, 69, 20, "", function() Choisir(l.cible, f) end)
                U.Aplat(b, 3, -16, 63, 2, f.coul[1], f.coul[2], f.coul[3], 1, "ARTWORK")
                b:SetScript("OnEnter", function(self)
                    GameTooltip:SetOwner(self, "ANCHOR_TOP")
                    GameTooltip:SetText(f.nom, f.coul[1], f.coul[2], f.coul[3])
                    local c = l.cible
                    if c and DB().forge[c.cle .. ":" .. f.cle] then
                        GameTooltip:AddLine(L("Déjà forgé : clic pour porter ou retirer."), 1, 1, 1)
                    else
                        for _, m in ipairs(MHH_MATERIAUX) do
                            local n = f.cout[m.cle]
                            if n then
                                local ok = MHH_Stock(m.cle) >= n
                                GameTooltip:AddLine(n .. " " .. m.nom .. "  (" .. MHH_Stock(m.cle) .. ")",
                                    ok and 0.6 or 1, ok and 0.9 or 0.35, 0.3)
                            end
                        end
                    end
                    GameTooltip:Show()
                end)
                b:SetScript("OnLeave", function() GameTooltip:Hide() end)
                l.btn[k] = b
            end
            F.lignes[i] = l
        end
        U.Bouton(G, 166, -328, 24, 20, "<", function() pageF = pageF - 1 Rafraichir() end)
        F.page = U.Txt(G, 10.5, U.CREME, 214, -338, nil, "CENTER")
        U.Bouton(G, 238, -328, 24, 20, ">", function() pageF = pageF + 1 Rafraichir() end)
    end
    Rafraichir()
    F:Show()
end

SLASH_MHHFORGE1 = "/mhforge"
SlashCmdList.MHHFORGE = function() MHH_OuvrirForge() end
