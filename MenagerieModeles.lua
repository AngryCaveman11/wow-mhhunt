-- MHHunt — MenagerieModeles.lua : charger AVANT MenagerieBiomes.lua
-- Une créature « posée » dans le décor : caméra plongeante comme le fond,
-- lumière du biome, pattes calées au sol. Utilise ModelScene ; si le
-- client ne suit pas, on retombe sur l'ancien PlayerModel.
local CHAMP = 0.6             -- champ de la caméra (diagonale)
local TAN_V = math.tan(CHAMP / 2) / math.sqrt(2)
local MARGE = 1.7             -- le cadre est plus grand que la bête (rien de coupé)

-- soleil de chaque décor : direction, couleur, ambiance
local LUMIERE = {
    savane = { { -0.65, 0.55, -0.35 }, { 1.00, 0.88, 0.66 }, { 0.55, 0.52, 0.52 } },
    marais = { { 0.55, 0.60, -0.30 }, { 0.78, 0.86, 0.62 }, { 0.38, 0.50, 0.46 } },
    montagne = { { -0.60, 0.50, -0.40 }, { 0.72, 0.76, 0.86 }, { 0.46, 0.56, 0.78 } },
    volcan = { { 0.60, 0.45, -0.45 }, { 1.00, 0.62, 0.40 }, { 0.55, 0.32, 0.30 } },
}
local biome = "savane"
local tous = {}

-- ombres : teinte du sol et intensité
local OMBRE = "Interface\\AddOns\\MHHunt\\Textures\\Vie\\point.tga"
local SOL = {
    savane = { 0.20, 0.10, 0.01, 0.90 }, marais = { 0.00, 0.04, 0.01, 0.90 },
    montagne = { 0.07, 0.13, 0.30, 0.85 }, volcan = { 0.05, 0.00, 0.00, 0.95 },
}

local Acteur = {}
Acteur.__index = Acteur

local function Eclairer(a)
    local l, ms = LUMIERE[biome] or LUMIERE.savane, a.ms
    if not ms then return end
    local s = l[1]
    pcall(ms.SetLightVisible, ms, true)
    -- repère de la scène : x vers le fond, y vers la gauche, z vers le haut
    pcall(ms.SetLightDirection, ms, -s[3], -s[1], -s[2])
    pcall(ms.SetLightDiffuseColor, ms, l[2][1], l[2][2], l[2][3])
    pcall(ms.SetLightAmbientColor, ms, l[3][1], l[3][2], l[3][3])
end

local function Boite(acteur)
    local r = { pcall(acteur.GetActiveBoundingBox, acteur) }
    if not r[1] or r[2] == nil then return end
    local x1, y1, z1, x2, y2, z2
    if type(r[2]) == "number" then
        -- ce client renvoie six nombres
        x1, y1, z1, x2, y2, z2 = r[2], r[3], r[4], r[5], r[6], r[7]
    elseif r[3] then
        -- d'autres renvoient deux vecteurs
        x1, y1, z1, x2, y2, z2 = r[2].x, r[2].y, r[2].z, r[3].x, r[3].y, r[3].z
    end
    if type(x1) ~= "number" or type(z2) ~= "number" or z2 - z1 <= 0.01 then return end
    return x1, y1, z1, x2, y2, z2
end

-- où un point du monde tombe dans le cadre (pixels d'interface)
function Acteur:Projeter(x, y, z)
    local ms = self.ms
    if not ms.Project3DPointTo2D then return end
    local ok, px, py = pcall(ms.Project3DPointTo2D, ms, x, y, z)
    if not ok or type(px) ~= "number" or type(py) ~= "number" then return end
    local e = ms:GetEffectiveScale()
    px, py = px / e, py / e
    local c = self.cote
    if px < -c or px > 2 * c or py < -c or py > 2 * c then return end
    return px, py
end

-- Une seule ombre douce, de forme constante : elle suit la bête sans se
-- déformer quand elle tourne ou se déplace.
function Acteur:Ombrer()
    if self.etat ~= "pret" or not self.x then return end
    local o, t = SOL[biome] or SOL.savane, self.taille
    local function Poser(tache, w, h, force)
        tache:SetVertexColor(o[1], o[2], o[3], o[4] * force)
        tache:SetSize(w, h)
        tache:ClearAllPoints()
        tache:SetPoint("CENTER", self.parent, "BOTTOMLEFT", self.x, self.sol)
    end
    -- taille d'après le modèle : plus la bête est longue ou large, plus
    -- l'ombre l'est (valeur fixe, qui ne change pas quand elle tourne)
    local emprise = math.max(t * 0.75, math.min(t * 1.1, self.emprise or t * 0.9))
    -- l'image s'estompe vers ses bords : on la prend nettement plus large
    Poser(self.voile, emprise * 1.6, emprise * 0.46, 0.85)
    Poser(self.noyau, emprise * 1.05, emprise * 0.27, 1)
    self.ombreF:Show()
    if self.ancienne then self.ancienne:Hide() end
end

-- Place la caméra et le cadre pour que les pattes tombent sur (x, sol)
function Acteur:Cadrer()
    local ms, b = self.ms, self.boite
    if not (ms and b and self.x) then return end
    local hauteur = b[6] - b[3]
    local large = math.sqrt((b[4] - b[1]) ^ 2 + (b[5] - b[2]) ^ 2)
    local S = math.max(hauteur * 1.15, large * 0.75)
    local cote = self.taille * MARGE
    -- largeur au sol de la bête, en unités de l'interface
    local long, travers = b[4] - b[1], b[5] - b[2]
    self.emprise = math.max(long, travers, (long + travers) * 0.6) * self.taille * 0.9 / S
    local D = (cote / 2) * S / (TAN_V * self.taille * 0.9)
    local milieu = b[3] + hauteur / 2
    local c, s = 1, 0 -- caméra à l'horizontale
    pcall(ms.SetCameraFieldOfView, ms, CHAMP)
    pcall(ms.SetCameraNearClip, ms, 0.1)
    pcall(ms.SetCameraFarClip, ms, D * 4 + 100)
    pcall(ms.SetCameraOrientationByAxisVectors, ms, c, 0, -s, 0, -1, 0, s, 0, c)
    pcall(ms.SetCameraPosition, ms, -c * D, 0, milieu + s * D)
    -- où tombe le point au sol, sous le centre du cadre ?
    local dz = b[3] - milieu
    local profondeur = D - s * dz
    local ecart = (c * dz / profondeur) / TAN_V * (cote / 2)
    self.cote = cote
    ms:SetSize(cote, cote)
    -- le client sait où tombe le sol : on le lui demande plutôt que de
    -- s'en tenir au calcul
    local _, solY = self:Projeter(0, 0, b[3])
    local centreY = solY and (self.sol + cote / 2 - solY) or (self.sol - ecart)
    -- la hauteur réglée à la molette déplace la bête, pas son ombre
    ms:ClearAllPoints()
    ms:SetPoint("CENTER", self.parent, "BOTTOMLEFT", self.x, centreY + self.dy)
    self:Ombrer()
end

function Acteur:Secours()
    self.etat = "secours"
    if self.ms then self.ms:Hide() end
    self.ombreF:Hide()
    if self.ancienne then self.ancienne:Show() end
    local pm = self.pm
    pm:Show()
    if self.npc then
        pcall(function() pm:SetCreature(self.npc) pm:SetPosition(0, 0, 0) end)
    end
    self:Tourner(self.angle)
    self:PoserSecours()
end

function Acteur:PoserSecours()
    if not self.x then return end
    self.pm:SetSize(self.taille, self.taille)
    self.pm:ClearAllPoints()
    self.pm:SetPoint("BOTTOM", self.parent, "BOTTOMLEFT", self.x, self.sol - self.taille * 0.26 + self.dy)
end

function Acteur:Charger(npc, disp)
    self.npc, self.disp, self.boite, self.attente = npc, disp, nil, 0
    self.pm:ClearModel()
    self.pm:Hide()
    if not self.ms then self:Secours() return end
    self.ms:Show()
    self.ms:SetAlpha(0)
    self.ombreF:Hide()
    pcall(self.acteur.ClearModel, self.acteur)
    self.etat = "display"
    -- le numéro d'apparence vient du client lui-même, via un PlayerModel
    if npc then pcall(function() self.sonde:SetCreature(npc) end) end
end

function Acteur:Suivre(dt)
    if self.etat == "display" then
        self.attente = self.attente + dt
        local id
        if self.npc and self.sonde.GetDisplayInfo then
            local ok, v = pcall(self.sonde.GetDisplayInfo, self.sonde)
            if ok and type(v) == "number" and v > 0 then id = v end
        end
        if not id and (self.attente > 0.4 or not self.npc) then id = self.disp end
        if id then
            local ok = pcall(self.acteur.SetModelByCreatureDisplayID, self.acteur, id)
            if not ok then self:Secours() return end
            self.id, self.etat, self.attente = id, "boite", 0
            pcall(self.acteur.SetUseCenterForOrigin, self.acteur, true, true, false)
        elseif self.attente > 1.5 then
            self:Secours()
        end
    elseif self.etat == "boite" then
        self.attente = self.attente + dt
        local x1, y1, z1, x2, y2, z2 = Boite(self.acteur)
        if x1 then
            self.boite = { x1, y1, z1, x2, y2, z2 }
            self.etat, self.attente = "pret", 0
            self:Cadrer()
            self:Tourner(self.angle)
            self:Marche(self.marche)
            self.ms:SetAlpha(1)
        elseif self.attente > 2 then
            self:Secours()
        end
    elseif self.etat == "pret" then
        -- on revérifie de temps en temps, et l'ancienne ombre reste éteinte
        self.attente = self.attente + dt
        if self.attente > 0.3 then
            self.attente = 0
            self:Ombrer()
        end
        if self.ancienne and self.ombreF:IsShown() then self.ancienne:Hide() end
    end
end

-- x, sol : point au sol dans la scène ; dy : décalage réglé à la molette
function Acteur:Poser(x, sol, taille, dy)
    self.x, self.sol, self.taille, self.dy = x, sol, taille, dy or 0
    if self.etat == "secours" then self:PoserSecours() else self:Cadrer() end
end

function Acteur:Tourner(angle)
    self.angle = angle or 0
    if self.etat == "secours" then
        pcall(self.pm.SetFacing, self.pm, self.angle)
    elseif self.acteur then
        -- ce client voit la scène en miroir : angle positif = regarde à droite
        pcall(self.acteur.SetYaw, self.acteur, math.pi - self.angle)
    end
end

function Acteur:Marche(oui)
    self.marche = oui and true or false
    local anim = self.marche and 4 or 0
    if self.etat == "secours" then
        pcall(self.pm.SetAnimation, self.pm, anim)
    elseif self.acteur then
        -- vitesse précisée : sans elle, le modèle peut rester figé
        pcall(self.acteur.SetAnimation, self.acteur, anim, 0, 1.0)
    end
end

-- geste ponctuel (lien avec le chasseur) ; sans effet si le modèle ne l'a pas
function Acteur:Geste(anim)
    if self.etat == "secours" then
        pcall(self.pm.SetAnimation, self.pm, anim)
    elseif self.acteur then
        pcall(self.acteur.SetAnimation, self.acteur, anim, 0, 1.0)
    end
end

function Acteur:Niveau(n)
    if self.ms then self.ms:SetFrameLevel(n) end
    self.ombreF:SetFrameLevel(math.max(1, n - 1))
    self.pm:SetFrameLevel(n)
end

function Acteur:Montrer(oui)
    if oui then return end
    self.etat = "vide"
    if self.ms then self.ms:Hide() end
    self.pm:Hide()
    self.ombreF:Hide()
end

-- vrai tant qu'un modèle est là, ou qu'on l'attend encore
function Acteur:Visible()
    if self.etat == "secours" then
        if not self.pm.GetModelFileID then return true end
        local ok, id = pcall(self.pm.GetModelFileID, self.pm)
        return not ok or id ~= nil
    end
    return self.etat ~= "vide"
end

function MHH_Acteur(parent)
    local a = setmetatable({ parent = parent, etat = "vide", angle = 0, dy = 0 }, Acteur)
    a.pm = CreateFrame("PlayerModel", nil, parent)
    a.pm:Hide()
    a.ombreF = CreateFrame("Frame", nil, parent)
    a.ombreF:Hide()
    local function Tache()
        local t = a.ombreF:CreateTexture(nil, "ARTWORK")
        t:SetTexture(OMBRE)
        return t
    end
    a.voile, a.noyau = Tache(), Tache()
    local ok, ms = pcall(CreateFrame, "ModelScene", nil, parent)
    if ok and ms and ms.CreateActor and ms.SetCameraOrientationByAxisVectors and ms.SetCameraPosition then
        local ok2, acteur = pcall(ms.CreateActor, ms)
        if ok2 and acteur and acteur.SetModelByCreatureDisplayID and acteur.GetActiveBoundingBox then
            a.ms, a.acteur = ms, acteur
            pcall(ms.EnableMouse, ms, false)
            a.sonde = CreateFrame("PlayerModel", nil, parent)
            a.sonde:SetSize(1, 1)
            a.sonde:SetPoint("BOTTOMLEFT", parent, "BOTTOMLEFT")
            a.sonde:SetAlpha(0)
        else
            ms:Hide()
        end
    end
    tous[#tous + 1] = a
    Eclairer(a)
    return a
end

function MHH_LumiereBiome(cle)
    biome = cle
    for _, a in ipairs(tous) do Eclairer(a) end
end

function MHH_SuivreActeurs(dt)
    for _, a in ipairs(tous) do
        -- au moindre souci : ancien affichage, et une seule fois le message
        local ok, err = pcall(a.Suivre, a, dt)
        if not ok then
            if not MHH_erreurScene then
                MHH_erreurScene = tostring(err)
                DEFAULT_CHAT_FRAME:AddMessage("|cffffd100[MH Hunt]|r rendu 3D : " .. MHH_erreurScene)
            end
            if a.ms then a.ms:Hide() end
            a.ms = nil
            pcall(a.Secours, a)
        end
    end
end

-- /mhhscene : de quoi comprendre ce que le client accepte
SLASH_MHHSCENE1 = "/mhhscene"
SlashCmdList.MHHSCENE = function()
    local function dire(t) DEFAULT_CHAT_FRAME:AddMessage("|cffffd100[MH Hunt]|r " .. t) end
    local n = 0
    for i, a in ipairs(tous) do
        if a.etat ~= "vide" and n < 3 then
            n = n + 1
            local b = a.boite
            local proj = "-"
            if a.ms and b and a.ms.Project3DPointTo2D then
                local ok, px, py = pcall(a.ms.Project3DPointTo2D, a.ms, 0, 0, b[3])
                if ok and px then
                    proj = string.format("%.0f,%.0f (cadre %.0f,%.0f %.0fx%.0f éch %.2f)", px, py or 0,
                        a.ms:GetLeft() or 0, a.ms:GetBottom() or 0, a.ms:GetWidth(), a.ms:GetHeight(), a.ms:GetEffectiveScale())
                end
            end
            dire(string.format("#%d scène=%s état=%s id=%s haut=%s sol=%s", i, a.ms and "oui" or "non", a.etat,
                tostring(a.id), b and string.format("%.2f..%.2f", b[3], b[6]) or "-", proj))
        end
    end
    if n == 0 then dire("Ouvre d'abord l'enclos avec une bête dedans.") end
end
