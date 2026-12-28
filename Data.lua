local _, ns = ...

-- =====================================================================
-- Warpath :: Data
-- Facts every class shares: the rank ladder and its level gates, caps,
-- marks, battleground reputations, vendors. World of Warcraft: Forever,
-- PvP season 1 (client 1.60.1.71619, researched late December 2026).
--
-- Researched from Blizzard's PvP article + hotfix notes, Wowhead Forever
-- tooltips (item IDs/stats), and fan guides (warcrafttavern, rankedboost,
-- skill-capped, mmonster, wowforeveratlas, method, timesaver). Where the
-- sources disagree a step carries a `check` note, and Core.lua replaces
-- IDs and prices with the real ones the first time you open the vendor.
--
-- The route itself is built per character: Classes.lua holds one kit per
-- class, Route.lua turns class + role into D.phases.
-- =====================================================================

local D = {}
ns.data = D

D.RANK_FACTION = 2800               -- PvP rank is a renown track on this client
D.HONOR_CANDIDATES = { 1792, 1901 } -- honor currency IDs to try before a vendor confirms one
D.HONOR_CAP = 25000
D.MARK_CAP = 30

D.STANDING = { [4] = "Neutral", [5] = "Friendly", [6] = "Honored", [7] = "Revered", [8] = "Exalted" }

D.marks = {
    wsg = { id = 20558,  short = "WSG", match = "warsong" },
    ab  = { id = 20559,  short = "AB",  match = "arathi" },
    av  = { id = 20560,  short = "AV",  match = "alterac" },
    di  = { id = 274895, short = "DI",  match = "darkspear" },
}
D.markOrder = { "wsg", "ab", "di", "av" }

D.reps = {
    wsg = { faction = 889,  short = "Outriders", name = "Warsong Outriders" },
    ab  = { faction = 510,  short = "Defilers",  name = "The Defilers" },
    di  = { faction = 2798, short = "Raiders",   name = "Darkspear Raiders" },
    av  = { faction = 729,  short = "Frostwolf", name = "Frostwolf Clan" },
}
D.repOrder = { "wsg", "ab", "di", "av" }
-- Core points D.reps at the player's side once the faction is known.
D.repsBySide = {
    Horde = D.reps,
    Alliance = {
        wsg = { faction = 890,  short = "Sentinels", name = "Silverwing Sentinels" },
        ab  = { faction = 509,  short = "Arathor",   name = "The League of Arathor" },
        di  = { faction = 2799, short = "Theramore", name = "Theramore Expeditionary Force" },
        av  = { faction = 730,  short = "Stormpike", name = "Stormpike Guard" },
    },
}

-- Alliance titles for the same fourteen ranks.
D.allianceTitles = { "Private", "Corporal", "Sergeant", "Master Sergeant", "Sergeant Major", "Knight",
    "Knight-Lieutenant", "Knight-Captain", "Knight-Champion", "Lieutenant Commander", "Commander",
    "Marshal", "Field Marshal", "Grand Marshal" }

-- Horde ladder. total = season Rank Points needed. Thresholds are datamined
-- (five sites agree); Blizzard confirms 750 for rank 1 and 24,750 for rank 14.
D.ranks = {
    { title = "Scout",              total = 750,   unlock = "Scout's Tabard" },
    { title = "Grunt",              total = 1650,  unlock = "Greater Insignia of the Horde (PvP trinket)" },
    { title = "Sergeant",           total = 2700,  unlock = "Premier Sergeant's Cape (level 55)" },
    { title = "Senior Sergeant",    total = 3900,  unlock = "Premier Senior Sergeant's Insignia, neck (level 55)" },
    { title = "First Sergeant",     total = 5250,  unlock = "Combat Healing Potions" },
    { title = "Stone Guard",        total = 6750,  unlock = "Stone Guard's Herald (tabard)" },
    { title = "Blood Guard",        total = 8400,  unlock = "Horde Battle Standard" },
    { title = "Legionnaire",        total = 10200, unlock = "Epic seals: wrist, belt" },
    { title = "Centurion",          total = 12150, unlock = "Epic seal: boots" },
    { title = "Champion",           total = 14250, unlock = "Epic seal: gloves" },
    { title = "Lieutenant General", total = 16600, unlock = "Black War mounts (100g)" },
    { title = "General",            total = 19100, unlock = "Epic seals: shoulders, legs" },
    { title = "Warlord",            total = 21750, unlock = "Epic seals: head, chest" },
    { title = "High Warlord",       total = 24750, unlock = "Epic weapons and shield" },
}

-- Player-reported, never confirmed by Blizzard: rank points stop counting
-- at these ranks until you level, and points earned at the cap are LOST.
function D.LevelRankCap(level)
    if level < 40 then return 3 end
    if level < 50 then return 5 end
    if level < 60 then return 7 end
    return 14
end

function D.LevelForRank(rank)
    if rank <= 3 then return 10 end
    if rank <= 5 then return 40 end
    if rank <= 7 then return 50 end
    return 60
end

-- Places worth a map pin. map = uiMapID (1454 Orgrimmar, 1413 Barrens,
-- 1417 Arathi, 1416 Alterac Mountains, 1446 Tanaris). minLevel hides
-- places that are no use yet.
D.vendors = {
    { name = "Horde Warbringer",     sells = "mark turn-in quests: 3 marks = reputation + XP", zone = "Orgrimmar (Valley of Honor)", map = 1454, x = 80.7, y = 30.5 },
    { name = "Battlemasters",        sells = "queue WSG / Arathi Basin / Darkspear Islands",   zone = "Orgrimmar (Valley of Honor)", map = 1454, x = 78.8, y = 28.8 },
    { name = "Brave Stonehide",      sells = "trinket, cloak, neck, tabards",  zone = "Orgrimmar (Hall of Legends)", map = 1454, x = 36.5, y = 65.9 },
    { name = "Lady Palanseer",       sells = "Premier armor + seals (55+)",    zone = "Orgrimmar (Hall of Legends)", map = 1454, x = 37.0, y = 65.0 },
    { name = "Sergeant Thunderhorn", sells = "rank 14 weapons, shield",        zone = "Orgrimmar (Hall of Legends)", map = 1454, x = 36.7, y = 67.3, minLevel = 60 },
    { name = "Rutherford Twing",     sells = "Defilers gear: Talisman (Friendly), Plate Girdle (Honored)", zone = "Arathi (Hammerfall)", map = 1417, x = 73.6, y = 29.8 },
    { name = "Creeg Bothunk",        sells = "Darkspear Raiders gear: Insurgent's Band (Honored); Darkspear Islands portal", zone = "The Barrens (Merchant Coast)", map = 1413, x = 65.1, y = 34.5 },
    { name = "Kelm Hargunth",        sells = "Warsong Outriders gear: Legionnaire's Band (Honored); WSG portal", zone = "The Barrens (Mor'shan)", map = 1413, x = 46.7, y = 8.4 },
    { name = "Jekyll Flandring",     sells = "Frostwolf gear; Alterac Valley entrance", zone = "Alterac Mountains", map = 1416, x = 62.8, y = 59.6, minLevel = 51 },
    { name = "Wizzik Dustfizz",      sells = "Field of Honor weekly quests",   zone = "Tanaris (Gadgetzan)", map = 1446, x = 51.8, y = 27.2, minLevel = 60 },
}

-- Absolute reputation needed for each standing (from Neutral 0).
D.REP_TOTAL = { [5] = 3000, [6] = 9000, [7] = 21000, [8] = 42000 }

-- How each battleground reputation is earned. turnin = reputation per
-- repeatable 3-mark turn-in at the Horde Warbringer (first one pays double).
D.repSources = {
    wsg = { bg = "Warsong Gulch", turnin = 50, game = 70, lines = {
        "Battle of Warsong Gulch (Warbringer): 3 WSG marks = +50 reputation and 2,250 XP at 40-49. First turn-in +100 and 4,550 XP.",
        "In the match: +35 reputation per flag your team captures (105 for a 3-0 win).",
        "Mark of Honor (Captain Shatterskull, Mor'shan): 1 WSG mark = +75 reputation (one guide only - try it).",
        "Flag captures also pay 180 honor each since Dec 10.",
    } },
    ab = { bg = "Arathi Basin", turnin = 50, game = 80, lines = {
        "Conquering Arathi Basin (Warbringer): 3 AB marks = +50 reputation. First turn-in +100.",
        "In the match: +10 reputation per 200 resources your team gathers (about 100 for a full 2,000 win) - hold nodes, do not just fight on roads.",
        "Hammerfall quests: Cut Arathor Supply Lines +200 (one per level tier), More Resource Crates +75.",
    } },
    di = { bg = "Darkspear Islands", turnin = 150, game = 0, lines = {
        "Conflict at Darkspear Islands (Warbringer): 3 Darkspear marks = +150 reputation - three times the other turn-ins. A win is a full turn-in.",
        "In-match reputation is not documented; the turn-ins alone reach Honored in 60.",
    } },
    av = { bg = "Alterac Valley", turnin = 100, game = 0, lines = {
        "Level 51+ to enter. Reputation comes from objectives: towers, graveyards, lieutenants and captains (raised Nov 25; the General kill was cut).",
        "For Great Honor (Warbringer, 51+): 3 WSG + 3 AB + 3 AV marks = +150 Frostwolf, +100 Outriders, +100 Defilers.",
        "Invaders of Alterac Valley: 3 AV marks = +100 (first +150). AV quests need level 58.",
        "AV pays honor and marks but no rank points.",
    } },
}

-- Where things are bought, as shown on a step's tooltip.
D.V = {
    armor   = "Lady Palanseer, Hall of Legends (Orgrimmar)",
    officer = "Brave Stonehide, Hall of Legends (Orgrimmar)",
    weapons = "Sergeant Thunderhorn, Hall of Legends (Orgrimmar)",
    mounts  = "Raider Bork, Hall of Legends (Orgrimmar)",
    ab  = "Rutherford Twing, Hammerfall (Arathi 73.6, 29.8) - gold",
    wsg = "Kelm Hargunth, Mor'shan (Barrens 46.7, 8.4) - gold",
    di  = "Creeg Bothunk, Merchant Coast (Barrens 65.1, 34.5) - gold",
    av  = "Jekyll Flandring, Alterac Mountains 62.8, 59.6 - gold",
}

-- Class kits register here (Classes.lua); Route.lua turns the player's
-- class + role into D.phases and D.sets.
D.classes = {}
D.phases = {}
D.sets = {}
