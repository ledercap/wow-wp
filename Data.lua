local _, ns = ...

-- =====================================================================
-- Warpath :: Data
-- The route for ONE character: Hadrian, Horde Windshaper Skyborne
-- Protection Warrior (flag carrier / dungeon tank), level 49 when this
-- was written (2026-12-25, client 1.60.1.71619, PvP season 1 week 8).
--
-- Researched from Blizzard's PvP article + hotfix notes, Wowhead Forever
-- tooltips (item IDs/stats), and fan guides (warcrafttavern, rankedboost,
-- skill-capped, mmonster, wowforeveratlas, method, timesaver). Where the
-- sources disagree the step carries a `check` note, and Core.lua replaces
-- IDs and prices with the real ones the first time you open the vendor.
--
-- Step kinds: item | rank | bank | marks | rep | todo
--   level/rank/rep/honor/marks = requirements, untilLevel = replaced then,
--   optional = shown but never the "next step", upgrade = epic version ID.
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

local PALANSEER = "Lady Palanseer, Hall of Legends"
local STONEHIDE = "Brave Stonehide, Hall of Legends"
local THUNDERHORN = "Sergeant Thunderhorn, Hall of Legends"
local TWING = "Rutherford Twing, Hammerfall (Arathi 73.6, 29.8) - gold"
local KELM = "Kelm Hargunth, Mor'shan (Barrens 46.7, 8.4) - gold"
local CREEG = "Creeg Bothunk, Merchant Coast (Barrens 65.1, 34.5) - gold"
local JEKYLL = "Jekyll Flandring, Alterac Mountains 62.8, 59.6 - gold"

D.phases = {
    -- -----------------------------------------------------------------
    {
        title = "NOW - level 49 (40-49 bracket)", minLevel = 40,
        blurb = "Rank is capped at 5 until level 50. Honor caps at 25,000, marks at 30 each - nothing is lost by leveling.",
        steps = {
            { key = "turnin49", kind = "todo", name = "Turn in mark quests before you ding 50",
              quests = { 8437, 8433, 8428 }, short = "Before level 50",
              why = "Horde Warbringer, Orgrimmar 80.7, 30.5 (you are standing next to him in the Hall of the Brave). The 40-49 versions (Battle of Warsong Gulch, Conquering Arathi Basin) each take 3 marks and pay XP plus battleground reputation, and they disappear at 50. Turn in only what is above your 30-mark bank." },
            { key = "rank2", kind = "rank", rank = 2, name = "Reach Rank 2 - Grunt",
              why = "Unlocks the PvP trinket. 100 rank points per win, 25 per loss in WSG, Arathi Basin and Darkspear Islands." },
            { key = "insignia", kind = "item", id = 274444, name = "Greater Insignia of the Horde", slot = "Trinket",
              rank = 2, honor = 5250, vendor = STONEHIDE,
              stats = "Use: removes movement impairment and loss of control, 5 min cooldown.",
              why = "The single most important battleground item, and it has no level requirement - buy it the moment you are Rank 2. Also costs about 1g 50s.",
              check = "Warcraft Tavern lists a gold-only price; every other source says 5,250 honor." },
            { key = "talisman48", kind = "item", id = 21115, name = "Defiler's Talisman", slot = "Trinket",
              level = 48, untilLevel = 58, rep = { "ab", 5 }, vendor = TWING,
              stats = "+10 Stamina. Use: absorbs 568-692 physical damage (+25% since Dec 8) for 15 sec, 3 min cooldown.",
              why = "Flag-carrier trinket for a few gold. Friendly with the Defilers is only 3,000 reputation: about 30 Arathi mark turn-ins or wins." },
            { key = "girdle48", kind = "item", id = 20205, name = "Defiler's Plate Girdle", slot = "Waist",
              level = 48, untilLevel = 55, rep = { "ab", 6 }, vendor = TWING,
              stats = "313 armor, +10 Strength, +8 Stamina, +1% crit.",
              why = "Plate belt you can wear today. Needs Defilers Honored." },
            { key = "band48", kind = "item", id = 272065, name = "Insurgent's Band", slot = "Ring",
              level = 48, untilLevel = 58, rep = { "di", 6 }, vendor = CREEG,
              stats = "+14 Stamina, +15 attack power.",
              why = "Best stamina ring in the bracket. Darkspear Islands mark turn-ins pay 150 reputation each." },
            { key = "legband48", kind = "item", id = 19511, name = "Legionnaire's Band", slot = "Ring",
              level = 48, untilLevel = 58, rep = { "wsg", 6 }, vendor = KELM,
              stats = "+10 Strength, +9 Agility, +6 Stamina.",
              why = "Second ring slot. Needs Warsong Outriders Honored." },
            { key = "rank5", kind = "rank", rank = 5, name = "Reach Rank 5 - First Sergeant",
              why = "The ceiling at level 49: once you hit 5,250 rank points, further games give honor and marks but the rank points are thrown away. That is your signal to level to 50. Ranks 3 and 4 on the way unlock the cloak and neck you buy at 55." },
            { key = "bankmarks", kind = "marks", marks = { wsg = 30, ab = 30, di = 20 }, name = "Bank marks: 30 WSG, 30 AB, 20 Darkspear",
              why = "The level-55 set costs 35 WSG, 45 AB, 20 Darkspear and 15 AV marks in total, but you can only hold 30 of each - so arrive at 55 full and keep earning while you buy." },
            { key = "bankhonor", kind = "bank", honor = 25000, name = "Bank 25,000 honor (the cap)",
              why = "After the Insignia nothing else costs honor until 55. A full purse at 55 buys the cloak, gloves and legs on the spot. Honor above 25,000 is lost, so once capped, level instead of queueing." },
            { key = "greaves48", kind = "item", id = 20211, name = "Defiler's Plate Greaves", slot = "Feet", optional = true,
              level = 48, untilLevel = 58, rep = { "ab", 7 }, vendor = TWING,
              stats = "383 armor, +11 Strength, +10 Stamina, +10 Agility, minor run speed.",
              why = "Long shot: Revered is 21,000 reputation. Worth it only if you stay in this bracket for weeks. Your Skysight racial may not stack with the run speed." },
            { key = "sword48", kind = "item", id = 19551, name = "Legionnaire's Sword", slot = "One-hand sword", optional = true,
              level = 48, untilLevel = 58, rep = { "wsg", 7 }, vendor = KELM,
              stats = "66-124 damage, 2.70 speed (35.2 dps), +11 Strength, +5 Stamina.",
              why = "Long shot (Outriders Revered). A Zul'Farrak or Blackrock Depths drop will beat the wait." },
            { key = "seal48", kind = "item", id = 272060, name = "Relentless Raider's Seal", slot = "Trinket", optional = true,
              level = 48, untilLevel = 58, rep = { "di", 5 }, vendor = CREEG,
              stats = "+10 Stamina, +4 all resistances.",
              why = "Filler trinket if you still have an empty slot before the Insignia and Talisman." },
            { key = "potion", kind = "item", id = 18839, name = "Combat Healing Potion", slot = "Consumable", optional = true,
              level = 35, rank = 5, vendor = STONEHIDE,
              stats = "Restores 875-1,125 health (+25% since Dec 1). 10 silver each.",
              why = "Cheap battleground-only healing potion once you are Rank 5." },
        },
    },
    -- -----------------------------------------------------------------
    {
        title = "LEVEL 50-54 (50-59 bracket)", minLevel = 50,
        blurb = "Rank cap lifts to 7. Alterac Valley opens at 51: honor, AV marks and Frostwolf reputation, but NO rank points (bugged since Nov 13).",
        steps = {
            { key = "rank7", kind = "rank", rank = 7, name = "Reach Rank 7 - Blood Guard",
              why = "The ceiling until level 60. Rank points only come from WSG, Arathi Basin and Darkspear Islands - not Alterac Valley." },
            { key = "standard", kind = "item", id = 18607, name = "Horde Battle Standard", slot = "Usable",
              rank = 7, vendor = STONEHIDE,
              stats = "+15% maximum health to your party within 45 yards for 2 min. Battlegrounds only, 10 min cooldown. 5 gold.",
              why = "Plant it at a flag room or node fight. As the flag carrier you benefit most." },
            { key = "avmarks", kind = "marks", marks = { av = 15 }, name = "Bank 15 Alterac Valley marks",
              why = "The Premier helm costs 15 AV marks at 55. AV is also your honor farm now that rank points are capped." },
            { key = "frostwolf", kind = "rep", rep = { "av", 6 }, name = "Frostwolf Clan: Honored",
              why = "Unlocks the Frostwolf Plate Belt at 55. Keep going toward Exalted for Don Julio's Band and The Immovable Object (the best tank shield before Rank 14)." },
            { key = "greathonor", kind = "todo", optional = true, name = "For Great Honor (3 WSG + 3 AB + 3 AV marks)",
              short = "From level 51", quests = { 8367, 8388 },
              why = "Horde Warbringer. Repeatable: reputation with all three battleground factions at once. Use it only for marks above your bank." },
            { key = "herald", kind = "item", id = 272450, name = "Stone Guard's Herald", slot = "Tabard", optional = true,
              rank = 6, vendor = STONEHIDE, stats = "Cosmetic tabard, 4 gold.", why = "Rank 6 trophy. Purely looks." },
        },
    },
    -- -----------------------------------------------------------------
    {
        title = "LEVEL 55 - the honor set opens", minLevel = 55,
        blurb = "Premier Mortarplate (blue, item level 60) needs no rank. Buy in this order; your banked 25,000 honor covers the first three.",
        steps = {
            { key = "cape", kind = "item", id = 272699, name = "Premier Sergeant's Cape", slot = "Back",
              level = 55, rank = 3, honor = 4500, marks = { ab = 10 }, vendor = STONEHIDE,
              stats = "43 armor, +67 bonus armor, +16 Stamina.",
              why = "Cheapest big upgrade and a real tank cloak - you will use it in dungeons too. Take the CAPE (armor + stamina), not the Cloak (+8 all stats).",
              check = "Two IDs exist for the Cape (272699 / 272589); the vendor will show which one is Horde." },
            { key = "gloves", kind = "item", id = 272478, upgrade = 272513, name = "Premier Mortarplate Gloves", slot = "Hands",
              level = 55, honor = 7500, marks = { wsg = 10 }, vendor = PALANSEER,
              stats = "392 armor, +10 Strength, +10 Agility, +19 Stamina. Hamstring costs 3 less rage.",
              why = "First set piece: cheap, and cheaper Hamstring is what keeps a flag chaser on you... or off you." },
            { key = "legs", kind = "item", id = 272481, upgrade = 272508, name = "Premier Mortarplate Legguards", slot = "Legs",
              level = 55, honor = 9000, marks = { wsg = 15 }, vendor = PALANSEER,
              stats = "548 armor, +15 Strength, +9 Agility, +25 Stamina.",
              why = "Second piece = 2-set bonus: +40 attack power." },
            { key = "chest", kind = "item", id = 272479, upgrade = 272506, name = "Premier Mortarplate Armor", slot = "Chest",
              level = 55, honor = 9350, marks = { ab = 15 }, vendor = PALANSEER,
              stats = "627 armor, +11 Strength, +25 Stamina, +1% crit.",
              why = "Third piece. Biggest armor slot." },
            { key = "head", kind = "item", id = 272480, upgrade = 272507, name = "Premier Mortarplate Headguard", slot = "Head",
              level = 55, honor = 9000, marks = { av = 15 }, vendor = PALANSEER,
              stats = "509 armor, +16 Strength, +25 Stamina, +0.5% crit.",
              why = "Fourth piece = 4-set bonus: Intercept cooldown -5 sec. Needs the 15 Alterac Valley marks." },
            { key = "boots", kind = "item", id = 272477, upgrade = 272510, name = "Premier Mortarplate Boots", slot = "Feet",
              level = 55, honor = 7500, marks = { di = 10 }, vendor = PALANSEER,
              stats = "431 armor, +9 Strength, +8 Agility, +20 Stamina.",
              why = "Fifth piece.",
              check = "One guide says 10 AV marks; six sources and a live vendor scan say 10 Darkspear Islands." },
            { key = "shoulders", kind = "item", id = 272637, upgrade = 272509, name = "Premier Mortarplate Shoulders", slot = "Shoulder",
              level = 55, honor = 6350, marks = { ab = 10 }, vendor = PALANSEER,
              stats = "470 armor, +12 Strength, +19 Stamina, +0.5% crit.",
              why = "Sixth piece = 6-set bonus: +20 Stamina. Set complete: about 153 Stamina across six slots (2,295 health at 15 per point)." },
            { key = "fwbelt", kind = "item", id = 19087, name = "Frostwolf Plate Belt", slot = "Waist",
              level = 55, rep = { "av", 6 }, vendor = JEKYLL,
              stats = "353 armor, +18 Strength, +7 Agility, +8 Stamina. About 5 gold.",
              why = "Belt for gold instead of 6,000 honor. The Premier belt and bracers carry no set bonus, so save that honor for seals." },
            { key = "neck", kind = "item", id = 274968, name = "Premier Senior Sergeant's Insignia", slot = "Neck", optional = true,
              level = 55, rank = 4, honor = 7500, marks = { di = 10 }, vendor = STONEHIDE,
              stats = "+16 Stamina, +7 Spirit (a Strength variant may exist - look at the vendor).",
              why = "Stamina neck for battlegrounds. For dungeon tanking both current guides prefer the quest neck Horn of Ve'han, so this is last in line." },
            { key = "talisman58", kind = "item", id = 20072, name = "Defiler's Talisman", slot = "Trinket",
              level = 58, rep = { "ab", 5 }, vendor = TWING,
              stats = "+12 Stamina. Use: absorbs 693-847 physical damage (+25%) for 15 sec.",
              why = "Level 58 version of your flag-carrier trinket. A few gold." },
            { key = "girdle58", kind = "item", id = 20204, name = "Defiler's Plate Girdle", slot = "Waist", optional = true,
              level = 58, rep = { "ab", 6 }, vendor = TWING,
              stats = "369 armor, +17 Strength, +10 Stamina, +1% crit.",
              why = "Alternative belt if you are not Honored with Frostwolf." },
            { key = "julio", kind = "item", id = 19325, name = "Don Julio's Band", slot = "Ring", optional = true,
              level = 55, rep = { "av", 8 }, vendor = JEKYLL,
              stats = "+10 Stamina, +14 attack power, +1% hit, +1% crit. About 75 gold.",
              why = "Pre-raid best ring on Method's Protection list; worn by 3 in 4 top Protection PvP players. Frostwolf Exalted is a long grind." },
            { key = "bracers", kind = "item", id = 272579, upgrade = 272511, name = "Premier Mortarplate Bracers", slot = "Wrist", optional = true,
              level = 55, honor = 4500, marks = { wsg = 10 }, vendor = PALANSEER,
              stats = "274 armor, +9 Strength, +15 Stamina. No set bonus.",
              why = "Only if you want the epic bracers at Rank 8. Wristguards of Heroism beat these for tanking." },
            { key = "belt", kind = "item", id = 273324, upgrade = 272512, name = "Premier Mortarplate Girdle", slot = "Waist", optional = true,
              level = 55, honor = 6000, marks = { ab = 10 }, vendor = PALANSEER,
              stats = "353 armor, +12 Strength, +7 Agility, +19 Stamina. No set bonus.",
              why = "Only if you want the epic belt at Rank 8." },
        },
    },
    -- -----------------------------------------------------------------
    {
        title = "LEVEL 60 - Ranks 8 to 14, epic upgrades", minLevel = 60,
        blurb = "Each epic = your blue piece + an Emboldened Seal (honor only) at the listed rank. The season cap is already past Rank 12, so only your play time limits you.",
        steps = {
            { key = "fieldofhonor", kind = "todo", name = "Field of Honor weekly quests - do the whole backlog",
              short = "First thing at 60",
              why = "Wizzik Dustfizz, Gadgetzan (Tanaris 51.8, 27.2). 500+ rank points and 300 honor per week, and every missed week since November is still available, in order. That backlog alone is worth more than two ranks." },
            { key = "rank9", kind = "rank", rank = 9, name = "Reach Rank 9 - Centurion",
              why = "Rank 8 (bracer and belt seals) is on the way; the first set seal is here." },
            { key = "eboots", kind = "item", id = 272510, name = "Premier Centurion's Mortarplate Boots", slot = "Feet",
              level = 60, rank = 9, honor = 1500, needs = "boots", vendor = PALANSEER,
              stats = "Item level 68. 530 armor, +13 Strength, +12 Agility, +29 Stamina.",
              why = "Seal: Feet, 1,500 honor. Applied to your blue boots." },
            { key = "rank10", kind = "rank", rank = 10, name = "Reach Rank 10 - Champion", why = "Glove seal." },
            { key = "egloves", kind = "item", id = 272513, name = "Premier Champion's Mortarplate Gauntlets", slot = "Hands",
              level = 60, rank = 10, honor = 2250, needs = "gloves", vendor = PALANSEER,
              stats = "Item level 68. 482 armor, +14 Strength, +14 Agility, +27 Stamina. Hamstring costs 3 less rage.",
              why = "Seal: Hands, 2,250 honor." },
            { key = "immovable", kind = "item", id = 19321, name = "The Immovable Object", slot = "Shield",
              level = 60, rep = { "av", 8 }, vendor = JEKYLL,
              stats = "2,291 armor, 41 block, +14 Stamina, +25 block value. About 80 gold.",
              why = "Method's best pre-raid Protection shield and what most top Protection PvP players carry. Your shield until Rank 14 - and it works for dungeons, unlike most of the PvP set." },
            { key = "rank12", kind = "rank", rank = 12, name = "Reach Rank 12 - General",
              why = "Rank 11 on the way unlocks the Black War mounts." },
            { key = "eshoulders", kind = "item", id = 272509, name = "Premier General's Mortarplate Shoulders", slot = "Shoulder",
              level = 60, rank = 12, honor = 2250, needs = "shoulders", vendor = PALANSEER,
              stats = "Item level 68. 578 armor, +14 Strength, +27 Stamina, +1% crit.",
              why = "Seal: Shoulder, 2,250 honor." },
            { key = "elegs", kind = "item", id = 272508, name = "Premier General's Mortarplate Leggings", slot = "Legs",
              level = 60, rank = 12, honor = 2650, needs = "legs", vendor = PALANSEER,
              stats = "Item level 70. 693 armor, +22 Strength, +14 Agility, +35 Stamina.",
              why = "Seal: Legs, 2,650 honor." },
            { key = "rank13", kind = "rank", rank = 13, name = "Reach Rank 13 - Warlord", why = "Head and chest seals." },
            { key = "ehead", kind = "item", id = 272507, name = "Premier Warlord's Mortarplate Headpiece", slot = "Head",
              level = 60, rank = 13, honor = 2650, needs = "head", vendor = PALANSEER,
              stats = "Item level 68. 626 armor, +18 Strength, +35 Stamina, +1% crit.",
              why = "Seal: Head, 2,650 honor." },
            { key = "echest", kind = "item", id = 272506, name = "Premier Warlord's Mortarplate Armor", slot = "Chest",
              level = 60, rank = 13, honor = 2650, needs = "chest", vendor = PALANSEER,
              stats = "Item level 70. 792 armor, +22 Strength, +35 Stamina, +1.1% crit.",
              why = "Seal: Chest, 2,650 honor. Epic set complete: +20 Stamina (2), Intercept -5 sec (3), +40 attack power (6)." },
            { key = "rank14", kind = "rank", rank = 14, name = "Reach Rank 14 - High Warlord",
              why = "24,750 rank points in the season: about 250 wins without the weekly quests. The weekly cap first allows it around the Jan 5 reset." },
            { key = "shieldwall", kind = "item", id = 272591, name = "Premier High Warlord's Shield Wall", slot = "Shield",
              level = 60, rank = 14, honor = 10500, marks = { di = 10 }, vendor = THUNDERHORN,
              stats = "Item level 68. 2,575 armor, 47 block, +11 Strength, +19 Stamina. 5% when struck: 35-65 Nature damage.",
              why = "The warrior shield (the Barricade is the caster one). Buy before the weapon - you are sword and board.",
              check = "One guide prices shields at 12,000 honor; most say 10,500." },
            { key = "blade", kind = "item", id = 272452, name = "Premier High Warlord's Blade", slot = "One-hand sword",
              level = 60, rank = 14, honor = 12000, marks = { di = 10 }, vendor = THUNDERHORN,
              stats = "Item level 68. 115-173 damage, 2.90 speed, +14 Stamina, +21 attack power, +0.5% crit.",
              why = "Slow one-hander for Shield Slam / Revenge / Heroic Strike. The Cleaver (axe) and Bludgeon (mace) have identical stats - pick by looks or weapon skill." },
            { key = "ebracers", kind = "item", id = 272511, name = "Premier Legionnaire's Mortarplate Armguards", slot = "Wrist", optional = true,
              level = 60, rank = 8, honor = 1200, needs = "bracers", vendor = PALANSEER,
              stats = "Item level 68. 337 armor, +13 Strength, +22 Stamina.", why = "Seal: Wrist, 1,200 honor - plus 4,500 for the blue bracers first." },
            { key = "ebelt", kind = "item", id = 272512, name = "Premier Legionnaire's Mortarplate Girdle", slot = "Waist", optional = true,
              level = 60, rank = 8, honor = 1500, needs = "belt", vendor = PALANSEER,
              stats = "Item level 68. 433 armor, +17 Strength, +10 Agility, +27 Stamina.", why = "Seal: Belt, 1,500 honor - plus 6,000 for the blue belt first." },
            { key = "kodo", kind = "item", id = 18247, name = "Black War Kodo", slot = "Mount", optional = true,
              level = 40, rank = 11, vendor = "Raider Bork, Hall of Legends",
              stats = "Epic mount, 100 gold. Wolf, raptor and skeletal horse versions cost the same.", why = "Rank 11 trophy." },
            { key = "spaulders", kind = "item", id = 20212, name = "Defiler's Plate Spaulders", slot = "Shoulder", optional = true,
              level = 60, rep = { "ab", 8 }, vendor = TWING,
              stats = "553 armor, +18 Strength, +20 Stamina, +17 Agility.", why = "Exalted long shot (42,000 reputation)." },
            { key = "legguards", kind = "item", id = 22651, name = "Outrider's Plate Legguards", slot = "Legs", optional = true,
              level = 60, rep = { "wsg", 8 }, vendor = KELM,
              stats = "646 armor, +28 Strength, +27 Stamina, +1% crit, +1% hit.", why = "Exalted long shot; fewer than 1% of Horde 60s are even Revered." },
        },
    },
}

-- Outfits for the "try on" buttons (item IDs, previewed together).
D.sets = {
    { label = "Try on: blue set",  ids = { 272480, 272637, 272479, 272478, 272481, 272477, 272579, 273324, 272699 } },
    { label = "Try on: epic set",  ids = { 272507, 272509, 272506, 272513, 272508, 272510, 272511, 272512, 272699, 272591, 272452 } },
    { label = "Try on: level 48",  ids = { 20205, 20211, 19551 } },
}
