-- MHHunt — Missions.lua : charger APRÈS mhhunt.lua
-- Le tableau des missions : trois offres par jour, selon le niveau et la
-- faction. Un dossier du camp (MHH_MISSIONS, avec son souvenir pour la salle
-- des trophées) et des missions souples, qui n'attendent pas une bête précise.
-- L'affichage et la récompense sont dans mhhunt.lua, page Missions.
local L = MHH_L or function(s) return s end
local function DB() return MHH_DB end

if MH_TEXTES and MH_TEXTES.en then
    for fr, en in pairs({
        ["Abandonner"] = "Give up",
        ["OBJECTIF"] = "OBJECTIVE",
        ["INDICE"] = "HINT",
        ["RÉCOMPENSE"] = "REWARD",
        ["Mission abandonnée : "] = "Quest given up: ",
        ["Avancement : "] = "Progress: ",
        ["Le camp Nesingwary"] = "The Nesingwary camp",
        ["Prime du tableau"] = "Board bounty",
        ["Le gibier du coin"] = "Local game",
        ["Les gens d'ici ferment leurs volets avant la nuit. Montre-leur qu'il y a encore des chasseurs."] = "Folk here bolt their shutters before nightfall. Show them there are still hunters around.",
        ["Abats un rare dans cette région : "] = "Slay a rare in this region: ",
        ["Pas une égratignure"] = "Not a scratch",
        ["Hemet dit que les cicatrices racontent des histoires. Moi, je préfère les vêtements propres."] = "Hemet says scars tell stories. I prefer clean clothes.",
        ["Abats un rare sans perdre un seul point de vie."] = "Slay a rare without losing a single hit point.",
        ["Contre la montre"] = "Against the clock",
        ["J'ai mis ma soupe à chauffer. Reviens avant qu'elle déborde."] = "I have put my soup on. Be back before it boils over.",
        ["Abats un rare en moins de 2 minutes de chasse."] = "Slay a rare within 2 minutes of hunting.",
        ["La tournée"] = "The rounds",
        ["Une prise, c'est de la chance. Trois, c'est un métier."] = "One catch is luck. Three is a trade.",
        ["Réussis trois chasses."] = "Complete three hunts.",
        ["Changer d'air"] = "A change of scenery",
        ["À force de tourner au même endroit, c'est toi que les bêtes finissent par pister."] = "Keep circling the same spot and the beasts end up tracking you.",
        ["Réussis une chasse dans deux régions différentes."] = "Complete a hunt in two different regions.",
        ["Gros gibier"] = "Big game",
        ["Les petites proies nourrissent la marmite. Les grosses nourrissent la légende."] = "Small prey feeds the pot. Big prey feeds the legend.",
        ["Abats un rare de ton niveau ou plus."] = "Slay a rare of your level or higher.",
        ["DÉFI"] = "CHALLENGE",
        [" — relevé !"] = " — done!",
        [" — manqué"] = " — missed",
        ["Trois missions par jour, à ton niveau. Les trois accomplies : +50 points."] = "Three quests a day, at your level. Complete all three: +50 points.",
        ["Tableau vidé : +50 points empochés. Reviens demain, chasseur."] = "Board cleared: +50 points earned. Come back tomorrow, hunter.",
        ["Tableau vidé !"] = "Board cleared!",
        ["Défi relevé !"] = "Challenge met!",
        ["Sans perdre un seul point de vie"] = "Without losing a single hit point",
        ["En moins de 2 minutes"] = "In under 2 minutes",
        ["Entre 20 h et 6 h (heure du jeu)"] = "Between 8 pm and 6 am (game time)",
        ["Sans aucune mort dans le groupe"] = "With no death in the group",
        ["En moins de 3 minutes"] = "In under 3 minutes",
        ["Le maître des lieux"] = "Lord of the place",
        ["Un rare, ça se piste. Un boss, ça t'attend assis. Ne le fais pas patienter."] = "A rare has to be tracked. A boss sits and waits for you. Do not keep it waiting.",
        ["Abats un boss de donjon ou de raid."] = "Slay a dungeon or raid boss.",
        ["Tous debout"] = "All standing",
        ["Je compte les chasseurs au départ. Je les recompte au retour. J'aime quand ça tombe juste."] = "I count the hunters going out. I count them again coming back. I like it when the numbers match.",
        ["Abats un boss sans aucune mort dans le groupe."] = "Slay a boss with no death in the group.",
        ["La page blanche"] = "The blank page",
        ["Ton carnet a des pages vides. Ça me démange rien qu'à le regarder."] = "Your journal has empty pages. It itches just looking at it.",
        ["Abats un rare que tu n'as encore jamais vaincu."] = "Slay a rare you have never beaten before.",
        ["La revanche"] = "The rematch",
        ["Tu l'as déjà eue, d'accord. Mais tu as traîné."] = "You got it once, fine. But you took your time.",
        ["Retrouve une bête déjà vaincue et bats ton record de temps."] = "Find a beast you have already beaten and beat your best time.",
        ["Oiseau de nuit"] = "Night owl",
        ["La journée, tout le monde regarde. La nuit, il n'y a plus que toi et elle."] = "By day, everyone is watching. By night, it is just you and the beast.",
        ["Réussis une chasse entre 20 h et 6 h (heure du jeu)."] = "Complete a hunt between 8 pm and 6 am (game time).",
    }) do
        MH_TEXTES.en[fr] = MH_TEXTES.en[fr] or en
    end
end

-- régions tenues par une faction : on n'y envoie pas l'autre camp
local CAMP = {
    ["Elwynn Forest"] = "Alliance", ["Westfall"] = "Alliance", ["Loch Modan"] = "Alliance", ["Dun Morogh"] = "Alliance",
    ["Teldrassil"] = "Alliance", ["Darkshore"] = "Alliance", ["Redridge Mountains"] = "Alliance",
    ["Duskwood"] = "Alliance", ["Wetlands"] = "Alliance", ["Stormwind City"] = "Alliance",
    ["Durotar"] = "Horde", ["Mulgore"] = "Horde", ["The Barrens"] = "Horde", ["Tirisfal Glades"] = "Horde",
    ["Silverpine Forest"] = "Horde",
}
-- camp de chaque dossier (rien = les deux)
local DOSSIER_CAMP = { premier_croc = "Horde", rateau_plateau = "Horde", crocs_crepuscule = "Horde",
    seigneur_criniere = "Horde", ombre_de_lorne = "Alliance", faux_mecanique = "Alliance" }

local function Niveau() return UnitLevel and UnitLevel("player") or 1 end
local function Faction()
    local ok, f = pcall(UnitFactionGroup, "player")
    return ok and f or nil
end
-- une région adverse redevient sûre quand on a largement dépassé son niveau
local function Accessible(camp, niveauBete)
    return not camp or camp == Faction() or Niveau() >= niveauBete + 15
end

-- région jouable à ce niveau, tirée au sort parmi celles qui ont du gibier
local function Region()
    local n, choix, vues = Niveau(), {}, {}
    for _, e in ipairs(type(MHHuntData) == "table" and MHHuntData or {}) do
        local niv = e.niveau or 0
        if e.zone and niv >= n - 7 and niv <= n + 1 and Accessible(CAMP[e.zoneEn or ""], niv) then
            local z = MHH_CLIENT_EN and (e.zoneEn or e.zone) or e.zone
            vues[z] = (vues[z] or 0) + 1
            if vues[z] == 2 then choix[#choix + 1] = z end -- deux rares au moins
        end
    end
    return #choix > 0 and choix[math.random(#choix)] or nil
end

-- verifier(ctx, offre) : vrai si cette prise fait avancer la mission
local SOUPLES = {
    { id = "s_region", titre = L("Le gibier du coin"), points = 25, etoiles = 2,
      citation = L("Les gens d'ici ferment leurs volets avant la nuit. Montre-leur qu'il y a encore des chasseurs."),
      objectif = L("Abats un rare dans cette région : "),
      preparer = function(o) o.zone = Region() return o.zone ~= nil end,
      verifier = function(c, o) return c.zone == o.zone or c.zoneBete == o.zone end },
    { id = "s_intact", titre = L("Pas une égratignure"), points = 35, etoiles = 4,
      citation = L("Hemet dit que les cicatrices racontent des histoires. Moi, je préfère les vêtements propres."),
      objectif = L("Abats un rare sans perdre un seul point de vie."),
      verifier = function(c) return c.viePerdue == 0 end },
    { id = "s_vite", titre = L("Contre la montre"), points = 25, etoiles = 2,
      citation = L("J'ai mis ma soupe à chauffer. Reviens avant qu'elle déborde."),
      objectif = L("Abats un rare en moins de 2 minutes de chasse."),
      verifier = function(c) return c.duree ~= nil and c.duree < 120 end },
    { id = "s_tournee", titre = L("La tournée"), points = 40, etoiles = 3, but = 3,
      citation = L("Une prise, c'est de la chance. Trois, c'est un métier."),
      objectif = L("Réussis trois chasses."),
      verifier = function() return true end },
    { id = "s_regions", titre = L("Changer d'air"), points = 35, etoiles = 3, but = 2,
      citation = L("À force de tourner au même endroit, c'est toi que les bêtes finissent par pister."),
      objectif = L("Réussis une chasse dans deux régions différentes."),
      verifier = function(c, o)
          local z = c.zone or c.zoneBete
          if not z or o.derniereZone == z then return false end
          o.derniereZone = z
          return true
      end },
    { id = "s_gros", titre = L("Gros gibier"), points = 35, etoiles = 4,
      citation = L("Les petites proies nourrissent la marmite. Les grosses nourrissent la légende."),
      objectif = L("Abats un rare de ton niveau ou plus."),
      preparer = function() return Niveau() < 60 end,
      verifier = function(c) return c.niveau ~= nil and c.niveauJoueur ~= nil and c.niveau >= c.niveauJoueur end },
    { id = "s_nuit", titre = L("Oiseau de nuit"), points = 25, etoiles = 2,
      citation = L("La journée, tout le monde regarde. La nuit, il n'y a plus que toi et elle."),
      objectif = L("Réussis une chasse entre 20 h et 6 h (heure du jeu)."),
      verifier = function(c) return c.heure ~= nil and (c.heure >= 20 or c.heure < 6) end },
    { id = "s_inedit", titre = L("La page blanche"), points = 40, etoiles = 3,
      citation = L("Ton carnet a des pages vides. Ça me démange rien qu'à le regarder."),
      objectif = L("Abats un rare que tu n'as encore jamais vaincu."),
      preparer = function()
          local n, faites = Niveau(), DB().chasses or {}
          local function Prise(nom) return nom and faites[nom] and (faites[nom].kills or 0) > 0 end
          for _, e in ipairs(type(MHHuntData) == "table" and MHHuntData or {}) do
              local niv = e.niveau or 0
              if niv >= n - 7 and niv <= n + 1 and Accessible(CAMP[e.zoneEn or ""], niv)
                  and not Prise(e.nom) and not Prise(e.nomEn) then return true end
          end
          return false
      end,
      verifier = function(c) return c.inedit == true end },
    { id = "s_record", titre = L("La revanche"), points = 40, etoiles = 3,
      citation = L("Tu l'as déjà eue, d'accord. Mais tu as traîné."),
      objectif = L("Retrouve une bête déjà vaincue et bats ton record de temps."),
      preparer = function()
          for _, c in pairs(DB().chasses or {}) do
              if type(c) == "table" and (c.recordMin or 0) > 15 then return true end
          end
          return false
      end,
      verifier = function(c) return c.record == true end },
    -- boss de donjon et de raid (Boss.lua) : une seule des deux au tableau
    { id = "s_boss", titre = L("Le maître des lieux"), points = 50, etoiles = 4, boss = true,
      citation = L("Un rare, ça se piste. Un boss, ça t'attend assis. Ne le fais pas patienter."),
      objectif = L("Abats un boss de donjon ou de raid."),
      preparer = function() return Niveau() >= 13 end,
      verifier = function() return true end },
    { id = "s_debout", titre = L("Tous debout"), points = 70, etoiles = 5, boss = true,
      citation = L("Je compte les chasseurs au départ. Je les recompte au retour. J'aime quand ça tombe juste."),
      objectif = L("Abats un boss sans aucune mort dans le groupe."),
      preparer = function() return Niveau() >= 13 end,
      verifier = function(c) return c.morts == 0 end },
}

-- ================= LES DÉFIS =================
-- Un petit plus sur la mission du jour : moitié des points en prime. Le
-- manquer n'empêche pas d'accomplir la mission.
local DEFIS = {
    intact = { texte = L("Sans perdre un seul point de vie"), sauf = { s_intact = true },
        verifier = function(c) return c.viePerdue == 0 end },
    vite = { texte = L("En moins de 2 minutes"), sauf = { s_vite = true, s_record = true },
        verifier = function(c) return c.duree ~= nil and c.duree < 120 end },
    nuit = { texte = L("Entre 20 h et 6 h (heure du jeu)"), sauf = { s_nuit = true },
        verifier = function(c) return c.heure ~= nil and (c.heure >= 20 or c.heure < 6) end },
    debout = { texte = L("Sans aucune mort dans le groupe"), boss = true, sauf = { s_debout = true },
        verifier = function(c) return c.morts == 0 end },
    bossvite = { texte = L("En moins de 3 minutes"), boss = true, sauf = {},
        verifier = function(c) return c.duree ~= nil and c.duree < 180 end },
}
local ORDRE_DEFIS = { "intact", "vite", "nuit", "debout", "bossvite" }
local PAR_ID = {}
for _, q in ipairs(SOUPLES) do q.souple = true PAR_ID[q.id] = q end
for _, q in ipairs(MHH_MISSIONS or {}) do PAR_ID[q.id] = q end

function MHH_MissionParId(id) return id and PAR_ID[id] or nil end

local function PrimeDefi(q) return math.max(10, math.floor((q.points or 0) / 10 + 0.5) * 5) end
-- les missions en plusieurs prises n'ont pas de défi
local function TirerDefi(o)
    local q, sac = PAR_ID[o.id], {}
    if not q or (q.but or 1) > 1 or o.fait or o.defi then return end
    for _, k in ipairs(ORDRE_DEFIS) do
        local f = DEFIS[k]
        if (f.boss or false) == (q.boss or false) and not f.sauf[q.id] then sac[#sac + 1] = k end
    end
    if #sac > 0 then o.defi = sac[math.random(#sac)] end
end

-- texte du défi pour la fiche, et s'il a été relevé
function MHH_DefiMission(o)
    local f, q = DEFIS[o.defi or ""], PAR_ID[o.id]
    if not f or not q then return end
    return f.texte .. " : +" .. PrimeDefi(q) .. L(" points")
        .. (o.fait and (o.defiReussi and L(" — relevé !") or L(" — manqué")) or ""), o.defiReussi
end

-- ================= LE TIRAGE DU JOUR =================
local function Dossier(sauf)
    local d, n, choix = DB(), Niveau(), {}
    for _, q in ipairs(MHH_MISSIONS or {}) do
        local niv = MHH_NiveauDe and MHH_NiveauDe(q.cible) or 0
        if not d.missions[q.id] and not sauf[q.id] and niv <= n + 3 and Accessible(DOSSIER_CAMP[q.id], niv) then
            choix[#choix + 1] = { q = q, ecart = math.abs(n - niv) }
        end
    end
    table.sort(choix, function(a, b)
        if a.ecart ~= b.ecart then return a.ecart < b.ecart end
        return a.q.id < b.q.id
    end)
    -- parmi les trois plus proches du niveau du chasseur
    local c = choix[math.random(math.max(1, math.min(3, #choix)))]
    return c and c.q.id or nil
end

local function Tirer(hier)
    local offres, pris = {}, {}
    local function Ajouter(o)
        TirerDefi(o)
        offres[#offres + 1] = o
        pris[o.id] = true
        local q = PAR_ID[o.id]
        if q and q.boss then pris.s_boss, pris.s_debout = true, true end
    end
    local active = DB().missionActive
    if active and PAR_ID[active] and not DB().missions[active] then
        -- la mission en cours reste au tableau, avec son avancement
        local garde
        for _, o in ipairs(hier or {}) do if o.id == active and not o.fait then garde = o end end
        Ajouter(garde or { id = active })
    end
    if not (offres[1] and not PAR_ID[active].souple) then
        local id = Dossier(pris)
        if id then Ajouter({ id = id }) end
    end
    -- le reste en missions souples, en évitant celles de la veille si possible
    local veille = {}
    for _, o in ipairs(hier or {}) do veille[o.id] = true end
    for tour = 1, 2 do
        local sac = {}
        for _, q in ipairs(SOUPLES) do
            if not pris[q.id] and (tour == 2 or not veille[q.id]) then sac[#sac + 1] = q end
        end
        while #offres < 3 and #sac > 0 do
            local q = table.remove(sac, math.random(#sac))
            local o = { id = q.id }
            if not pris[q.id] and (not q.preparer or q.preparer(o)) then Ajouter(o) end
        end
    end
    return offres
end

-- les trois offres du jour, tirées au premier appel de la journée
function MHH_TableauMissions()
    local d = DB()
    if not d then return {} end
    d.missions = d.missions or {}
    local jour = date("%Y-%m-%d")
    if not d.tableau or d.tableau.jour ~= jour then
        d.tableau = { jour = jour, offres = Tirer(d.tableau and d.tableau.offres), defis = true }
    elseif not d.tableau.defis then -- tableau tiré avant l'arrivée des défis
        d.tableau.defis = true
        for _, o in ipairs(d.tableau.offres) do TirerDefi(o) end
    end
    return d.tableau.offres
end

-- texte de l'objectif, avancement compris
function MHH_ObjectifMission(o)
    local q = PAR_ID[o.id]
    if not q.souple then
        return (MHH_NOM_AFFICHAGE and MHH_NOM_AFFICHAGE[q.cible]) or q.cible
    end
    return q.objectif .. (o.zone or "") .. (q.but and ("  (" .. (o.n or 0) .. "/" .. q.but .. ")") or "")
end

-- ================= À CHAQUE PRISE =================
-- renvoie la mission si cette prise l'achève (et ses gains), sinon son
-- avancement s'il change. Un boss ne compte que pour une mission de boss.
function MHH_AvancerMission(nom, ctx)
    local d = DB()
    local id = d and d.missionActive
    if not id then return end
    for _, o in ipairs(MHH_TableauMissions()) do
        local q = PAR_ID[id]
        if o.id == id and q and not o.fait then
            local ok
            ctx = ctx or {}
            if (ctx.boss or false) ~= (q.boss or false) then return end
            if q.souple then
                local sur, r = pcall(q.verifier, ctx, o)
                ok = sur and r
            else
                ok = MHH_MemeBete(q.cible, nom)
            end
            if not ok then return end
            o.n = (o.n or 0) + 1
            if o.n < (q.but or 1) then return nil, q, o.n .. "/" .. q.but end
            o.fait = date("%d/%m/%y")
            if not q.souple then d.missions[id] = o.fait end
            d.missionActive = nil
            local gains, f = { points = q.points or 0 }, DEFIS[o.defi or ""]
            if f then
                local sur, r = pcall(f.verifier, ctx)
                if sur and r then
                    o.defiReussi = true
                    gains.defi = PrimeDefi(q)
                    gains.points = gains.points + gains.defi
                end
            end
            -- les trois missions du jour accomplies : prime du tableau
            local reste = 0
            for _, p in ipairs(d.tableau.offres) do if not p.fait then reste = reste + 1 end end
            if reste == 0 and #d.tableau.offres >= 3 and not d.tableau.vide then
                d.tableau.vide = true
                gains.tableau = 50
                gains.points = gains.points + 50
            end
            return q, nil, nil, gains
        end
    end
end
