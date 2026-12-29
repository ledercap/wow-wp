local _, ns = ...

-- =====================================================================
-- Warpath :: Reputation guides
-- One guide per reputation the gear route can ask for. The Rep tab
-- (Rep.lua) reads these: what the reputation unlocks comes from the
-- route itself, how far you are from the game, and everything else -
-- how to earn it, where, in what order - from here.
--
-- ADDING A REPUTATION: call D.RegisterRep with a table like the ones
-- below. Nothing else needs touching: the tab lists it, tracks it and
-- draws its maps. Route steps point at it with rep = { "<key>", standing }.
--
--   key      unique. For a battleground faction use the battleground's key
--            (wsg/ab/di/av): matches are then measured automatically.
--   faction  { Horde = factionID, Alliance = factionID } for a reputation
--            that is not one of D.reps (a world faction); with name/short.
--   bg       battleground key whose matches pay this reputation.
--   blurb    one or two lines: the shape of the grind.
--   est      { match = reputation a match pays, minutes = a match's length }
--            used until your own matches have been measured.
--   methods  ways to earn it: { name, rep, unit, minutes, marks, once,
--            minLevel, maxLevel, perMatch, where, note, check }
--              rep/unit   "+50 per turn-in"; perMatch = true means "use the
--                         measured match figure" instead of rep
--              minutes    time one unit takes (for the per-hour ranking)
--              marks      battleground marks one unit consumes
--              once       a one-time quest
--              check      why the number is not certain
--   rewards  what the quartermaster sells, by standing, beyond your route:
--            { standing, name, slot, level, note }
--   maps     drawn on the tab, click to switch:
--            { title, blurb, of = "<bg key>" (that battleground's map and
--              markers) or map = uiMapID + zone = "its name" + points,
--              routes = { { name, note, color, path = { id | {x, y} } } } }
--            points: { id, x, y, label, short, kind, side, note } as in
--            Data_BG.lua; kinds: home enemy node gy buff choke boss start
--            npc (a vendor or quest giver) step (a stop on a loop).
--   tips     { "headline", "detail" } rows, most important first.
--
-- Researched late December 2026. Blizzard has published no reputation
-- rate for any Forever battleground faction, so every number below is
-- player-reported and carries a `check` where sources disagree - and the
-- tab replaces the match figures with your own as soon as three of your
-- matches have been logged.
-- =====================================================================

local D = ns.data

local RED, BLUE, GOLD, GREEN = { 1, 0.3, 0.25 }, { 0.35, 0.65, 1 }, { 1, 0.82, 0 }, { 0.4, 1, 0.4 }

D.repGuides, D.repGuideOrder = {}, {}

function D.RegisterRep(guide)
    assert(type(guide) == "table" and guide.key, "RegisterRep: a guide needs a key")
    if not D.repGuides[guide.key] then D.repGuideOrder[#D.repGuideOrder + 1] = guide.key end
    D.repGuides[guide.key] = guide
    return guide
end

-- Shared by every battleground reputation: where the marks go and where
-- the gear is bought (Horde side; D.vendors holds the same places).
local ORGRIMMAR = {
    title = "Orgrimmar: queue, turn in, spend",
    blurb = "The loop between matches. Turn marks in only above what your gear still costs.",
    map = 1454, zone = "Orgrimmar",
    points = {
        { id = "bm",   x = 78.8, y = 28.8, label = "Battlemasters (Valley of Honor)", short = "QUEUE", kind = "step", side = "left", note = "Queue here, or from anywhere through the PvP window." },
        { id = "warb", x = 80.7, y = 30.5, label = "Horde Warbringer (Valley of Honor)", short = "TURN IN", kind = "npc", note = "Every 3-mark reputation quest is handed in here." },
        { id = "hall", x = 36.5, y = 65.9, label = "Hall of Legends (Valley of Strength)", short = "HONOR GEAR", kind = "npc", side = "left", note = "Brave Stonehide, Lady Palanseer, Sergeant Thunderhorn." },
    },
    routes = {
        { name = "Between matches", note = "Warbringer first (marks above your bank), then re-queue; the Hall of Legends only when honor is near its 25,000 cap.", color = GOLD, path = { "bm", "warb", "bm" } },
        { name = "Spending run", note = "Across the city to the Hall of Legends and back to the battlemasters.", color = GREEN, path = { "warb", "hall", "bm" } },
    },
}

-- =====================================================================
D.RegisterRep({
    key = "wsg", bg = "wsg",
    blurb = "Reputation is paid per flag capture, so only finished games count: a 3-0 pays three times what a 1-0 turtle does.",
    est = { match = 70, minutes = 20 },
    methods = {
        { name = "Flag captures in the match", perMatch = true, unit = "match",
          where = "Warsong Gulch", note = "+35 per capture your team makes: 105 for a 3-0. Returns and kills pay nothing." },
        { name = "Battle of Warsong Gulch", rep = 50, unit = "turn-in", marks = 3, minutes = 1,
          where = "Horde Warbringer, Orgrimmar", note = "3 WSG marks. The first turn-in pays 100. Below level 50 it also pays XP." },
        { name = "Mark of Honor", rep = 75, unit = "mark", marks = 1, minutes = 1,
          where = "Captain Shatterskull, Mor'shan (Barrens)", note = "1 WSG mark each - by far the best rate per mark if it works.",
          check = "Reported by one guide only. Try one mark before planning around it." },
        { name = "For Great Honor", rep = 100, unit = "turn-in", marks = 3, minutes = 1, minLevel = 51,
          where = "Horde Warbringer, Orgrimmar", note = "3 WSG + 3 AB + 3 AV marks: +100 Outriders, +100 Defilers and +150 Frostwolf at once." },
    },
    maps = {
        { title = "In the gulch: captures are the reputation", of = "wsg",
          blurb = "Nothing but a capture pays. Run the flag, and help end the game rather than farm midfield.",
          routes = {
              { name = "Fast capture: tunnel out, tunnel home", color = GOLD, path = { "aflag", "atunnel", "aboots", "mid", "htunnel", "hflag" },
                note = "The shortest line. Take the speed boots in their tunnel on the way out; capture only while our flag is home." },
              { name = "Their team is in the tunnel: ramp out, east side", color = GREEN, path = { "aflag", "aramp", "azerk", "hfood", "hgy", "hflag" },
                note = "Longer but past their graveyard's blind side; our graveyard covers the last stretch." },
              { name = "No capture coming: get our flag back", color = RED, path = { "hflag", "htunnel", "mid", "atunnel", "aroof" },
                note = "A standoff pays nothing. Their carrier usually sits on the roof: kill him so we can capture." },
          } },
        ORGRIMMAR,
        { title = "Mor'shan: quartermaster and the portal", map = 1413, zone = "The Barrens",
          blurb = "Kelm Hargunth sells the Outriders gear; Captain Shatterskull is the Mark of Honor turn-in.",
          points = {
              { id = "kelm", x = 46.7, y = 8.4, label = "Kelm Hargunth, Warsong Outriders quartermaster (Mor'shan Rampart)", short = "OUTRIDERS", kind = "npc", note = "Legionnaire's Band at Honored, and the rest of the Outriders gear for gold." },
              { id = "xr",   x = 51.5, y = 30.3, label = "Crossroads flight master", short = "Crossroads", kind = "start", estimated = true },
          },
          routes = { { name = "From the Crossroads", note = "North along the Gold Road to the rampart on the Ashenvale border.", color = GOLD, path = { "xr", "kelm" } } } },
    },
    tips = {
        { "A loss still pays 1 mark", "Three losses are a turn-in. Do not leave a losing game: the mark and any captures still count." },
        { "Turn in before 50", "The 40-49 version of the quest pays XP as well and disappears at 50." },
        { "Queue with a group", "Captures per hour is the whole rate; a premade that ends games in ten minutes doubles it." },
    },
})

-- =====================================================================
D.RegisterRep({
    key = "ab", bg = "ab",
    blurb = "Reputation ticks with resources: +10 for every 200 your team gathers. Holding bases earns it; fighting on the roads earns nothing.",
    est = { match = 80, minutes = 22 },
    methods = {
        { name = "Resources in the match", perMatch = true, unit = "match",
          where = "Arathi Basin", note = "+10 per 200 resources: about 100 for a 2,000 win, about half for a close loss. A loss with three bases held pays more than a fast one with none." },
        { name = "Conquering Arathi Basin", rep = 50, unit = "turn-in", marks = 3, minutes = 1,
          where = "Horde Warbringer, Orgrimmar", note = "3 AB marks. The first turn-in pays 100. Below level 50 it also pays XP." },
        { name = "For Great Honor", rep = 100, unit = "turn-in", marks = 3, minutes = 1, minLevel = 51,
          where = "Horde Warbringer, Orgrimmar", note = "3 WSG + 3 AB + 3 AV marks: +100 Defilers, +100 Outriders and +150 Frostwolf at once." },
        { name = "Cut Arathor Supply Lines", rep = 200, unit = "quest", once = true, minutes = 25,
          where = "Hammerfall, Arathi Highlands", note = "One per level tier: assault four bases in one match, then hand in at Hammerfall. Do each tier's version as you reach it." },
        { name = "More Resource Crates", rep = 75, unit = "quest",
          where = "Hammerfall, Arathi Highlands", note = "Crates picked up from bases your side holds: as many turn-ins as the matches give you crates, so no hourly figure." },
    },
    maps = {
        { title = "In the basin: hold three, defend, collect", of = "ab",
          blurb = "Three bases win and pay the most reputation per minute. The fourth base is how leads are thrown away.",
          routes = {
              { name = "Farm, Blacksmith, Lumber Mill - then stay", color = GOLD, path = { "hstart", "farm", "bss", "bs", "cliff", "lm" },
                note = "The triangle: every base is one road from the other two. Two defenders on each, the rest answer calls." },
              { name = "Stuck on two: Gold Mine by the east road", color = GREEN, path = { "hstart", "farm", "gmgy", "gm" },
                note = "If the Blacksmith is lost, the Gold Mine is the cheap third base: it is on our side and their reinforcements arrive last." },
              { name = "Defender's beat", color = BLUE, path = { "farm", "bss", "bs", "bsn" },
                note = "The job that actually earns the reputation: stand where you can see the flag, call incomings by count." },
          } },
        ORGRIMMAR,
        { title = "Hammerfall: quartermaster and the Arathi quests", map = 1417, zone = "Arathi Highlands",
          blurb = "Rutherford Twing sells the Defilers gear; the supply-line and crate quests are handed in beside him.",
          points = {
              { id = "twing", x = 73.6, y = 29.8, label = "Rutherford Twing, Defilers quartermaster (Hammerfall)", short = "DEFILERS", kind = "npc", side = "left", note = "Defiler's Talisman at Friendly, Plate Girdle at Honored, boots and shoulders above." },
              { id = "fp",    x = 73.1, y = 32.7, label = "Hammerfall flight master", short = "flight", kind = "start", estimated = true },
          },
          routes = { { name = "From the flight master", note = "Thirty yards north inside Hammerfall.", color = GOLD, path = { "fp", "twing" } } } },
    },
    tips = {
        { "Defend a flag", "A base that stays ours for the whole match is worth more reputation than any number of kills. Nobody else wants the job, which is why it is the valuable one." },
        { "Finish losing games", "A 1,400-point loss still paid about 70 reputation and a mark." },
        { "Do the Hammerfall quests as tiers open", "Cut Arathor Supply Lines is +200 once per level tier: four turn-ins' worth for one match." },
    },
})

-- =====================================================================
D.RegisterRep({
    key = "di", bg = "di",
    blurb = "The new battleground. Its mark quest is the richest turn-in in the game, which makes wins - three marks - the whole plan.",
    est = { match = 0, minutes = 15 },
    methods = {
        { name = "Conflict at Darkspear Islands", rep = 150, unit = "turn-in", marks = 3, minutes = 1,
          where = "Horde Warbringer, Orgrimmar", note = "3 Darkspear marks: three times what the other battlegrounds' quests pay. One win is one turn-in.",
          check = "One guide says the 150 is paid once and later turn-ins pay less. Watch the number on your second turn-in." },
        { name = "Care package quests", rep = 10, unit = "quest",
          where = "Merchant Coast, The Barrens", note = "Small repeatables at the battleground's base camp.",
          check = "Reported by one guide; not seen on the Horde side yet." },
        { name = "In the match", perMatch = true, unit = "match",
          where = "Darkspear Islands", note = "Nobody has documented in-match reputation here. Warpath measures yours: after three matches this line shows the real figure." },
    },
    rewards = {
        { standing = 5, name = "Darkspear Voodoo Seal", slot = "Trinket", level = 33 },
        { standing = 5, name = "Relentless Raider's Seal", slot = "Trinket", level = 48 },
        { standing = 6, name = "Darkspear Warding Pendant", slot = "Neck", level = 28 },
        { standing = 6, name = "Darkspear Raider's Cloak", slot = "Back", level = 38 },
        { standing = 6, name = "Darkspear Signet", slot = "Ring", level = 48 },
        { standing = 6, name = "Insurgent's Band", slot = "Ring", level = 58 },
        { standing = 7, name = "Darkspear Raider's Reaper", slot = "Two-hand axe", note = "Revered weapons come in level 28, 38, 48 and 58 versions." },
        { standing = 7, name = "Darkspear Insurgent's Spellblade", slot = "Main-hand dagger" },
        { standing = 7, name = "Darkspear Skirmisher's Bludgeon", slot = "Main-hand mace" },
        { standing = 7, name = "Tome of the Darkspear Prophecy", slot = "Off-hand" },
        { standing = 8, name = "Darkspear shoulders (plate, mail, leather, cloth)", slot = "Shoulder", level = 60 },
        { standing = 8, name = "Darkspear gloves (plate, mail, leather, cloth)", slot = "Hands", level = 50, note = "A level 60 version too." },
        { standing = 8, name = "Darkspear Battle Tabard", slot = "Tabard", note = "From a quest line at Exalted, not the vendor." },
    },
    maps = {
        { title = "On the islands: win quickly", of = "di",
          blurb = "The reputation is in the three marks a win pays, so the fastest win is the best rate.",
          routes = {
              { name = "Camp first, flag to Camp", color = GOLD, path = { "hstart", "camp", "flag", "camp" },
                note = "Take the Camp on the way in, then run the centre flag back to it. Hold; do not chase." },
              { name = "Third base: west bridge to the Cove", color = GREEN, path = { "camp", "wbridge", "cove" },
                note = "When Camp and Ruins are ours, the Cove ends the game sooner than defending two." },
              { name = "Where the answer comes from", color = RED, path = { "astart", "tower", "ebridge", "ruins" },
                note = "Their counter-push lands on the Ruins by the east bridge. One caller there saves the match." },
          } },
        ORGRIMMAR,
        { title = "Merchant Coast: quartermaster and the portal", map = 1413, zone = "The Barrens",
          blurb = "Creeg Bothunk sells the Darkspear Raiders gear next to the battleground portal.",
          points = {
              { id = "creeg",   x = 65.1, y = 34.5, label = "Creeg Bothunk, Darkspear Raiders quartermaster (Merchant Coast)", short = "RAIDERS", kind = "npc", side = "left", note = "Trinkets at Friendly, rings, neck and cloak at Honored, weapons at Revered." },
              { id = "ratchet", x = 63.1, y = 37.2, label = "Ratchet flight master", short = "Ratchet", kind = "start", estimated = true },
          },
          routes = { { name = "From Ratchet", note = "North along the shore.", color = GOLD, path = { "ratchet", "creeg" } } } },
    },
    tips = {
        { "Never sit on Darkspear marks", "At 150 a turn-in, Friendly is 20 turn-ins and Honored 60. Keep only the 20 your gear costs." },
        { "Check the second turn-in", "If it pays less than 150, tell Warpath nothing - the plan re-measures from your reputation bar - but switch your spare queues to Arathi Basin." },
    },
})

-- =====================================================================
D.RegisterRep({
    key = "av", bg = "av", minLevel = 51,
    blurb = "Since Nov 25 the reputation is in objectives - towers, graveyards, mines, lieutenants - and in holding them past 20 minutes. The General pays little.",
    est = { match = 900, minutes = 35 },
    methods = {
        { name = "Objectives in the match", perMatch = true, unit = "match",
          where = "Alterac Valley", note = "Guides put a full match at 700-1,200 and Neutral to Exalted at about 40 matches (one report: 39 matches, 25 wins, 12 hours). A tower is said to pay about 150 when it falls, a win about 175.",
          check = "Player estimates; Blizzard has published none of these." },
        { name = "For Great Honor", rep = 150, unit = "turn-in", marks = 3, minutes = 1, minLevel = 51,
          where = "Horde Warbringer, Orgrimmar", note = "3 WSG + 3 AB + 3 AV marks: +150 Frostwolf, +100 Outriders, +100 Defilers." },
        { name = "Invaders of Alterac Valley", rep = 100, unit = "turn-in", marks = 3, minutes = 1, minLevel = 58,
          where = "Horde Warbringer, Orgrimmar", note = "3 AV marks. The first turn-in pays 150. Keep the 15 your helm costs." },
        { name = "The Battle for Alterac Valley", rep = 200, unit = "quest", once = true, minLevel = 58, minutes = 35,
          where = "Frostwolf Keep, inside the valley", note = "The opening quest: handed in after a win.",
          check = "Era's number; not re-measured on Forever." },
        { name = "Graveyard, tower and mine quests", rep = 100, unit = "quest", once = true, minLevel = 58, minutes = 10,
          where = "Frostwolf Keep, inside the valley", note = "One each: capture a graveyard, burn a bunker, take a mine. All three fall out of a normal match.",
          check = "Era's numbers; not re-measured on Forever." },
    },
    rewards = {
        { standing = 5, name = "Frostwolf tabard, Alterac bandages and spring water", slot = "Tabard / consumables" },
        { standing = 6, name = "Major Healing and Mana Draughts", slot = "Consumable", note = "Battleground-only potions." },
        { standing = 6, name = "Frostwolf cloaks, necklaces and belts", slot = "Back / Neck / Waist", level = 55 },
        { standing = 7, name = "Whiteout Staff", slot = "Staff", note = "25 Stamina, 25 Intellect, up to 74 spell power. Revered, not Exalted." },
        { standing = 7, name = "Glacial Blade, Frostbite", slot = "Dagger / axe" },
        { standing = 7, name = "Frostwolf Battle Standard, ammo pouch and quiver", slot = "Usable / bag" },
        { standing = 8, name = "Don Julio's Band", slot = "Ring", level = 60 },
        { standing = 8, name = "The Unstoppable Force, The Immovable Object", slot = "Two-hand mace / shield", level = 60 },
        { standing = 8, name = "The Lobotomizer, Therazane's Touch, Lei of the Lifegiver, caster tomes", slot = "Weapons / off-hands", level = 60 },
        { standing = 8, name = "Frostwolf Howler", slot = "Mount" },
    },
    maps = {
        { title = "In the valley: every objective, the General last", of = "av",
          blurb = "Each stop on this line pays reputation; skipping them to rush Vanndar is the old plan and now the worst one.",
          routes = {
              { name = "The paying road north", color = GOLD,
                path = { "ibgy", "field", "bal", "shb", "shgy", "iwb", "spgy", "dbs", "dbn", "aid", "vann" },
                note = "Captain Balinda, Stonehearth Bunker and Graveyard, Icewing Bunker, Stormpike Graveyard, both Dun Baldar bunkers, the Aid Station, then Vanndar. Leave two on each burning bunker: it only pays when it falls." },
              { name = "Past 20 minutes: hold what pays", color = GREEN,
                path = { "fwgy", "tp", "ibgy", "ibt", "galv", "ctmine", "snow" },
                note = "The long-match bonus counts graveyards and mines you hold at the end. Tower Point, Iceblood, Snowfall and the Coldtooth Mine are ours to keep - defending them is paid work now." },
              { name = "Lieutenants", color = BLUE, path = { "field", "bal", "shgy", "spgy" },
                note = "Raised sharply on Nov 25: kill the lieutenants and commanders standing at each graveyard as you take it, do not run past them." },
          } },
        ORGRIMMAR,
        { title = "Alterac Mountains: the entrance and the quartermaster", map = 1416, zone = "Alterac Mountains",
          blurb = "Jekyll Flandring sells the Frostwolf gear at the tunnel into the valley.",
          points = {
              { id = "jekyll", x = 62.8, y = 59.6, label = "Jekyll Flandring, Frostwolf quartermaster", short = "FROSTWOLF", kind = "npc", side = "left", note = "Cloaks, necks and belts at Honored; Don Julio's Band and the epic weapons at Exalted." },
              { id = "tm",     x = 60.1, y = 81.0, label = "Tarren Mill (Hillsbrad) road north", short = "from Tarren Mill", kind = "start", side = "bottom", estimated = true },
          },
          routes = { { name = "From Tarren Mill", note = "North out of Hillsbrad into the mountains; the tunnel is on the east side.", color = GOLD, path = { "tm", "jekyll" } } } },
    },
    tips = {
        { "Stay for the end", "The bonus for holding graveyards and mines starts at 20 minutes. Leaving a long match early forfeits the best-paying part of it." },
        { "Defend a tower", "A bunker pays when it burns down, four minutes after it is taken. The players who stay inside are the ones who make it pay." },
        { "No rank points here", "Alterac Valley has paid 0 rank points since Nov 13. Queue it for reputation, marks and honor - when your rank is capped anyway." },
        { "Quests need level 58", "The valley opens at 51 but its quests were moved to 58 on Nov 17." },
    },
})

-- Applies to every reputation; shown at the foot of the tab.
D.repNotes = {
    { "Diplomat (Legacy perk)", "Resourcefulness tree: +2% reputation per rank, five ranks. Nothing switches it off in battlegrounds." },
    { "Exalted pays a Legacy Point", "Each battleground faction at Exalted awards one account-wide Legacy Point: four in all." },
    { "Reputation is per character", "Only the Legacy Point is shared across the account." },
}
