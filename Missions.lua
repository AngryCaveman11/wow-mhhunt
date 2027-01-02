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
        ["La patte d'Ursol'lok"] = "Ursol'lok's Paw",
        ["Il y a un arbre à Orneval, griffé à trois hauteurs d'homme. J'ai levé la tête, et je suis rentrée."] = "There is a tree in Ashenvale, clawed at three times a man's height. I looked up, and I went home.",
        ["Morceau d'écorce griffée"] = "Piece of clawed bark",
        ["Une dent contre lui"] = "A Bone to Pick",
        ["Il lui manque une dent. Trois chasseurs ont cru que ça le rendait moins dangereux. Ils sont trois à manquer, maintenant."] = "He is missing a tooth. Three hunters thought it made him less dangerous. Now those three are missing too.",
        ["Plus vif que tout ce que tu as chassé jusqu'ici"] = "Quicker than anything you have hunted so far",
        ["L'autre moitié du croc"] = "The other half of the fang",
        ["Le saut de l'ancien"] = "The Elder's Leap",
        ["Je l'ai vu sauter le ravin. Moi, j'ai fait le tour. Deux heures. Il m'attendait."] = "I saw him leap the ravine. I walked around. Two hours. He was waiting for me.",
        ["Cherche-le en hauteur, jamais au fond des vallons"] = "Look for him up high, never down in the vales",
        ["Caillou du bord du ravin"] = "Pebble from the ravine's edge",
        ["Le roi des vents"] = "King of the Winds",
        ["On ne tire pas sur une bête pareille. On la regarde passer. Et puis un jour, on tire."] = "You do not shoot a beast like that. You watch it go by. And then one day, you shoot.",
        ["Surveille le ciel autant que le sentier"] = "Watch the sky as much as the trail",
        ["Ramure polie par le vent"] = "Antlers polished by the wind",
        ["Plus dur que le fer"] = "Harder Than Iron",
        ["J'ai cassé deux lames et une amitié sur cette carapace. Prends une bonne arme, et viens seul."] = "I broke two blades and a friendship on that shell. Bring a good weapon, and come alone.",
        ["La patience use mieux une carapace que la force"] = "Patience wears a shell down better than strength",
        ["Écaille de la taille d'une assiette"] = "Scale the size of a plate",
        ["L'ombre qui tourne"] = "The Circling Shadow",
        ["Il tourne au-dessus de toi depuis ce matin. Je ne voulais rien dire."] = "It has been circling above you since this morning. I did not want to say anything.",
        ["Une élite : ne monte pas seul si tu peux l'éviter"] = "An elite: do not go alone if you can help it",
        ["Plume longue comme le bras"] = "Feather as long as your arm",
        ["Le froid bleu"] = "The Blue Cold",
        ["Ma barbe a gelé, mon fusil a gelé, et Barnil s'est tu. C'est dire."] = "My beard froze, my rifle froze, and Barnil went quiet. That says it all.",
        ["Une élite : prends de quoi te réchauffer, et de la compagnie"] = "An elite: bring something warm, and some company",
        ["Éclat de glace qui ne fond pas"] = "Shard of ice that never melts",
        ["La montagne en colère"] = "The Angry Mountain",
        ["Père dit qu'on ne chasse pas un volcan. Père n'a pas essayé."] = "Father says you cannot hunt a volcano. Father has not tried.",
        ["Une élite : la terre fume là où il est passé"] = "An elite: the ground smokes where it has walked",
        ["Braise qui refuse de s'éteindre"] = "Ember that refuses to die",
        ["Le capitaine des Mortemines"] = "Captain of the Deadmines",
        ["D'habitude je chasse à quatre pattes. Mais celui-là a volé mon cheval."] = "I usually hunt things on four legs. But this one stole my horse.",
        ["Au bout de la mine, sur le pont de son navire"] = "At the end of the mine, on the deck of his ship",
        ["Foulard rouge, un peu troué"] = "Red scarf, with a few holes",
        ["Le maître des loups"] = "Master of Wolves",
        ["Les worgs du bois fuient quelque chose. Quand les loups ont peur, c'est qu'il y a un homme derrière."] = "The worgs of the wood are running from something. When wolves are afraid, there is a man behind it.",
        ["Tout en haut du donjon, là où la lumière reste allumée"] = "At the very top of the keep, where the light stays on",
        ["Bougie de la plus haute tour"] = "Candle from the highest tower",
        ["La pierre qui veille"] = "The Watching Stone",
        ["Une statue, ça ne bouge pas. Alors pourquoi il y a des traces de pas ?"] = "A statue does not move. So why are there footprints?",
        ["Derrière la dernière porte, il dort encore"] = "Behind the last door, it is still asleep",
        ["Éclat de rune, encore tiède"] = "Rune shard, still warm",
        ["Sa Majesté des braises"] = "His Ember Majesty",
        ["Un empereur, c'est un gros gibier comme un autre. Il a juste plus de gardes."] = "An emperor is big game like any other. He just has more guards.",
        ["Sur son trône, au plus profond de la cité"] = "On his throne, in the deepest part of the city",
        ["Clou du trône impérial"] = "Nail from the imperial throne",
        ["LA GRANDE CHASSE"] = "THE GREAT HUNT",
        ["Étape 1 sur 3 — la piste"] = "Step 1 of 3 — the trail",
        ["Étape 2 sur 3 — la bande"] = "Step 2 of 3 — the pack",
        ["Étape 3 sur 3 — la bête"] = "Step 3 of 3 — the beast",
        ["Abats un rare pour trouver sa piste, dans cette région : "] = "Slay a rare to find its trail, in this region: ",
        ["Réussis trois chasses pour la priver de ses alliés"] = "Complete three hunts to strip it of its allies",
        ["La piste est chaude. Abats : "] = "The trail is hot. Slay: ",
        ["Une élite : viens à plusieurs si tu peux"] = "An elite: bring friends if you can",
        ["La proie se dévoile à la dernière étape"] = "The prey is revealed at the last step",
        ["Prime de la semaine"] = "Bounty of the week",
        ["Une par semaine, pas plus. Les légendes, ça se mérite, et ça se digère."] = "One a week, no more. Legends have to be earned, and digested.",
        ["Ramenée. Le camp en parlera jusqu'à la prochaine. Reviens la semaine prochaine."] = "Brought back. The camp will talk about it until the next one. Come back next week.",
        ["Grande chasse accomplie"] = "Great hunt complete",
        ["Grande chasse, étape franchie : "] = "Great hunt, step cleared: ",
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
    seigneur_criniere = "Horde", ombre_de_lorne = "Alliance", faux_mecanique = "Alliance",
    masque_vancleef = "Alliance", lune_arugal = "Horde" }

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

-- ================= LA SUITE DES DOSSIERS =================
-- Les quatre derniers visent un boss de donjon : npc est son numéro, niveau
-- celui à partir duquel (à trois près) la mission peut sortir.
for _, q in ipairs({
    { id = "patte_ursollok", titre = L("La patte d'Ursol'lok"), pnj = "Ajeck Roundact",
      citation = L("Il y a un arbre à Orneval, griffé à trois hauteurs d'homme. J'ai levé la tête, et je suis rentrée."),
      cible = "Ursol'lok", zone = "Orneval",
      points = 110, recompense = L("Morceau d'écorce griffée"), },
    { id = "croc_brechedent", titre = L("Une dent contre lui"), pnj = "Hemet Nesingwary Jr.",
      citation = L("Il lui manque une dent. Trois chasseurs ont cru que ça le rendait moins dangereux. Ils sont trois à manquer, maintenant."),
      cible = "Brèchedent", zone = "Terres ingrates", condition = L("Plus vif que tout ce que tu as chassé jusqu'ici"),
      points = 125, recompense = L("L'autre moitié du croc"), },
    { id = "saute_falaise", titre = L("Le saut de l'ancien"), pnj = "Barnil Stonepot",
      citation = L("Je l'ai vu sauter le ravin. Moi, j'ai fait le tour. Deux heures. Il m'attendait."),
      cible = "Vieux Saute-falaise", zone = "Les Hinterlands", condition = L("Cherche-le en hauteur, jamais au fond des vallons"),
      points = 140, recompense = L("Caillou du bord du ravin"), },
    { id = "bois_antilos", titre = L("Le roi des vents"), pnj = "Ajeck Roundact",
      citation = L("On ne tire pas sur une bête pareille. On la regarde passer. Et puis un jour, on tire."),
      cible = "Antilos", zone = "Azshara", condition = L("Surveille le ciel autant que le sentier"),
      points = 170, recompense = L("Ramure polie par le vent"), },
    { id = "carapace_dosdefer", titre = L("Plus dur que le fer"), pnj = "Hemet Nesingwary",
      citation = L("J'ai cassé deux lames et une amitié sur cette carapace. Prends une bonne arme, et viens seul."),
      cible = "Dos-de-fer", zone = "Les Hinterlands", condition = L("La patience use mieux une carapace que la force"),
      points = 170, recompense = L("Écaille de la taille d'une assiette"), },
    { id = "ailes_zaricotl", titre = L("L'ombre qui tourne"), pnj = "Barnil Stonepot",
      citation = L("Il tourne au-dessus de toi depuis ce matin. Je ne voulais rien dire."),
      cible = "Zaricotl", zone = "Terres ingrates", condition = L("Une élite : ne monte pas seul si tu peux l'éviter"),
      points = 200, recompense = L("Plume longue comme le bras"), },
    { id = "glace_azurous", titre = L("Le froid bleu"), pnj = "Hemet Nesingwary",
      citation = L("Ma barbe a gelé, mon fusil a gelé, et Barnil s'est tu. C'est dire."),
      cible = "Azurous", zone = "Berceau-de-l'Hiver", condition = L("Une élite : prends de quoi te réchauffer, et de la compagnie"),
      points = 230, recompense = L("Éclat de glace qui ne fond pas"), },
    { id = "braise_volchan", titre = L("La montagne en colère"), pnj = "Hemet Nesingwary Jr.",
      citation = L("Père dit qu'on ne chasse pas un volcan. Père n'a pas essayé."),
      cible = "Volchan", zone = "Steppes Ardentes", condition = L("Une élite : la terre fume là où il est passé"),
      points = 250, recompense = L("Braise qui refuse de s'éteindre"), },
    { id = "masque_vancleef", titre = L("Le capitaine des Mortemines"), pnj = "Hemet Nesingwary Jr.",
      citation = L("D'habitude je chasse à quatre pattes. Mais celui-là a volé mon cheval."),
      cible = "Edwin VanCleef", zone = "Les Mortemines", condition = L("Au bout de la mine, sur le pont de son navire"),
      points = 120, recompense = L("Foulard rouge, un peu troué"), boss = true, npc = 639, niveau = 18, etoiles = 2, },
    { id = "lune_arugal", titre = L("Le maître des loups"), pnj = "Ajeck Roundact",
      citation = L("Les worgs du bois fuient quelque chose. Quand les loups ont peur, c'est qu'il y a un homme derrière."),
      cible = "Archimage Arugal", zone = "Donjon d'Ombrecroc", condition = L("Tout en haut du donjon, là où la lumière reste allumée"),
      points = 140, recompense = L("Bougie de la plus haute tour"), boss = true, npc = 4275, noms = { ["Archmage Arugal"] = true }, niveau = 23, etoiles = 2, },
    { id = "sceau_archaedas", titre = L("La pierre qui veille"), pnj = "Barnil Stonepot",
      citation = L("Une statue, ça ne bouge pas. Alors pourquoi il y a des traces de pas ?"),
      cible = "Archaedas", zone = "Uldaman", condition = L("Derrière la dernière porte, il dort encore"),
      points = 180, recompense = L("Éclat de rune, encore tiède"), boss = true, npc = 2748, niveau = 44, etoiles = 4, },
    { id = "marteau_thaurissan", titre = L("Sa Majesté des braises"), pnj = "Hemet Nesingwary",
      citation = L("Un empereur, c'est un gros gibier comme un autre. Il a juste plus de gardes."),
      cible = "Empereur Dagran Thaurissan", zone = "Profondeurs de Rochenoire", condition = L("Sur son trône, au plus profond de la cité"),
      points = 240, recompense = L("Clou du trône impérial"), boss = true, npc = 9019, noms = { ["Emperor Dagran Thaurissan"] = true }, niveau = 57, etoiles = 5, },
}) do MHH_MISSIONS[#MHH_MISSIONS + 1] = q end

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
        local niv = q.niveau or MHH_NiveauDe and MHH_NiveauDe(q.cible) or 0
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
            elseif q.boss then
                ok = ctx.npc == q.npc or nom == q.cible or (q.noms and q.noms[nom])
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

-- ================= LA GRANDE CHASSE =================
-- Une par semaine, en trois étapes, sans rien à accepter : trouver la piste
-- dans une région, réussir trois chasses, puis abattre la bête, une élite
-- dévoilée à la fin. Entamée, elle reste jusqu'à ce qu'on en vienne à bout.
local ETAPES = { L("Étape 1 sur 3 — la piste"), L("Étape 2 sur 3 — la bande"), L("Étape 3 sur 3 — la bête") }
local POINTS_GRANDE = 200

function MHH_GrandeChasse()
    local d, n = DB(), Niveau()
    if not d then return end
    local semaine, g = date("%Y-%W"), d.grandeChasse
    if g and (g.semaine == semaine or (not g.fait and (g.etape > 1 or g.n > 0))) then return g end
    local sac = {}
    for _, e in ipairs(type(MHHuntData) == "table" and MHHuntData or {}) do
        local niv, nom = e.niveau or 0, MHH_CLIENT_EN and (e.nomEn or e.nom) or (e.nom or e.nomEn)
        if e.elite and nom and niv >= n - 6 and niv <= n and Accessible(CAMP[e.zoneEn or ""], niv)
            and not (g and g.cible == nom) then
            sac[#sac + 1] = { nom = nom, zone = MHH_CLIENT_EN and (e.zoneEn or e.zone) or e.zone }
        end
    end
    if #sac == 0 then return end
    local c = sac[math.random(#sac)]
    d.grandeChasse = { semaine = semaine, etape = 1, n = 0, cible = c.nom, lieu = c.zone, zone = Region() or c.zone }
    return d.grandeChasse
end

-- contenu de la fiche
function MHH_FicheGrande(g)
    if g.fait then
        return { citation = "« " .. L("Ramenée. Le camp en parlera jusqu'à la prochaine. Reviens la semaine prochaine.") .. " »",
            objectif = g.cible, lieu = g.lieu, points = POINTS_GRANDE, cadeau = L("Prime de la semaine") }
    end
    local f = { points = POINTS_GRANDE, cadeau = L("Prime de la semaine"), indice = L("La proie se dévoile à la dernière étape"),
        citation = "« " .. L("Une par semaine, pas plus. Les légendes, ça se mérite, et ça se digère.") .. " »" }
    if g.etape == 1 then
        f.objectif = L("Abats un rare pour trouver sa piste, dans cette région : ") .. g.zone
    elseif g.etape == 2 then
        f.objectif = L("Réussis trois chasses pour la priver de ses alliés") .. "  (" .. g.n .. "/3)"
    else
        f.objectif, f.lieu, f.indice = L("La piste est chaude. Abats : ") .. g.cible, g.lieu, L("Une élite : viens à plusieurs si tu peux")
    end
    return f
end
function MHH_EtapeGrande(g) return ETAPES[g.etape] end

-- à chaque prise de rare : renvoie les points si la bête tombe, et un message
function MHH_AvancerGrande(nom, ctx)
    local g = MHH_GrandeChasse()
    if not g or g.fait or (ctx and ctx.boss) then return end
    if g.etape == 1 then
        if ctx.zone ~= g.zone and ctx.zoneBete ~= g.zone then return end
        g.etape = 2
    elseif g.etape == 2 then
        g.n = g.n + 1
        if g.n < 3 then return nil, L("LA GRANDE CHASSE") .. " : " .. g.n .. "/3" end
        g.etape = 3
    else
        if not MHH_MemeBete(g.cible, nom) then return end
        g.fait = date("%d/%m/%y")
        return POINTS_GRANDE, L("Grande chasse accomplie") .. " : " .. g.cible
    end
    return nil, L("Grande chasse, étape franchie : ") .. ETAPES[g.etape]
end
