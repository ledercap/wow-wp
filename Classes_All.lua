local _, ns = ...

-- =====================================================================
-- Warpath :: Classes (hunter + every other class)
-- Hunter is a full kit. The remaining classes get their honor set (rare
-- and epic IDs per role) so the route, tooltips and try-on work; their
-- reputation gear and weapons are left to the vendors for now.
--
-- IDs: hunter and warrior pieces were confirmed on Wowhead's Forever
-- tooltips; the other classes' IDs come from Wowhead's item database and
-- one guide's tables (names matched, tooltips not opened one by one).
-- Alliance IDs are from the same tables and are the least verified - the
-- vendor scan corrects whatever is wrong.
-- =====================================================================

local D = ns.data
local V = D.V

local SLOTS = { "head", "shoulder", "chest", "hands", "legs", "feet", "wrist", "waist" }

-- rows, in SLOTS order: { rare id, "rare name", epic id, "epic name" }
-- (names without the "Premier " every piece starts with).
local function set(name, rows, allianceRare, allianceEpic)
    local pieces = {}
    for i, slot in ipairs(SLOTS) do
        local row = rows[i]
        pieces[slot] = {
            id = row[1], name = "Premier " .. row[2], epic = row[3], epicName = "Premier " .. row[4],
            alliance = allianceRare and { id = allianceRare[i], epic = allianceEpic[i] } or nil,
        }
    end
    return { name = name, pieces = pieces }
end

-- Alliance pieces of the warrior set (kit defined in Classes.lua).
do
    local rare = { 272738, 272741, 272739, 272717, 272740, 272716, 272828, 273325 }
    local epic = { 272787, 272789, 272786, 272793, 272788, 272792, 272790, 272791 }
    local names = { "Plate Helm", "Plate Pauldrons", "Plate Chestguard", "Plate Gauntlets", "Plate Leggings", "Plate Boots", "Plate Wristguards", "Plate Girdle" }
    local epicNames = { "Field Marshal's Plate Helm", "Marshal's Plate Shoulderguards", "Field Marshal's Plate Armor", "Lieutenant Commander's Plate Gauntlets",
        "Marshal's Plate Legguards", "Knight-Champion's Plate Boots", "Knight-Captain's Plate Bracers", "Knight-Captain's Plate Girdle" }
    for i, slot in ipairs(SLOTS) do
        D.classes.WARRIOR.set.pieces[slot].alliance = { id = rare[i], epic = epic[i], name = "Premier " .. names[i], epicName = "Premier " .. epicNames[i] }
    end
end

-- ---------------------------------------------------------------------
-- Hunter
-- ---------------------------------------------------------------------
local hunterSet = {
    name = "Premier Chain",
    rareBonus = { [2] = "+20 Agility", [4] = "Concussive Shot cooldown -1 sec", [6] = "+20 Stamina" },
    epicBonus = "+20 Stamina (2), Concussive Shot cooldown -1 sec (3), +20 Agility (6)",
    order = { default = { "hands", "chest", "feet", "legs", "head", "shoulder" } },
    why = {
        default = {
            hands = "First piece: Multi-Shot damage +4%, and it is the first set seal you can upgrade (Rank 10).",
            chest = "Most attack power of any piece.",
            legs = "No attack power on this one - agility, stamina and dodge.",
            head = "Needs the 15 Alterac Valley marks.",
        },
    },
    pieces = {
        head     = { id = 272491, epic = 272531, name = "Premier Chain Headguard", epicName = "Premier Warlord's Chain Helmet",
                     stats = "288 armor, +10 Agility, +19 Stamina, +7 Intellect, +12 attack power.",
                     epicStats = "Item level 68. 353 armor, +18 Agility, +35 Stamina, +12 Intellect, +25 attack power.",
                     alliance = { id = 272737, epic = 272774, name = "Premier Chainmail Helmet", epicName = "Premier Field Marshal's Chainmail Helm" } },
        shoulder = { id = 272640, epic = 272533, name = "Premier Chain Shoulders", epicName = "Premier General's Chain Shoulders",
                     stats = "266 armor, +13 Agility, +19 Stamina, +12 attack power.",
                     epicStats = "Item level 68. 326 armor, +17 Agility, +27 Stamina, +19 attack power.",
                     alliance = { id = 272736, epic = 272777, name = "Premier Chainmail Pauldrons", epicName = "Premier Marshal's Chainmail Spaulders" } },
        chest    = { id = 272490, epic = 272530, name = "Premier Chain Breastplate", epicName = "Premier Warlord's Chain Chestpiece",
                     stats = "354 armor, +14 Agility, +19 Stamina, +8 Intellect, +14 attack power.",
                     epicStats = "Item level 70. 446 armor, +19 Agility, +35 Stamina, +13 Intellect, +25 attack power.",
                     alliance = { id = 272734, epic = 272775, name = "Premier Chainmail Hauberk", epicName = "Premier Field Marshal's Chainmail Breastplate" } },
        hands    = { id = 272495, epic = 272536, name = "Premier Chain Gauntlets", epicName = "Premier Champion's Chain Gloves",
                     stats = "221 armor, +8 Agility, +20 Stamina, +6 Intellect, +12 attack power. Multi-Shot damage +4%.",
                     epicStats = "Item level 68. 271 armor, +10 Agility, +28 Stamina, +10 Intellect, +19 attack power. Multi-Shot damage +4%.",
                     alliance = { id = 272715, epic = 272772, name = "Premier Chainmail Gauntlets", epicName = "Premier Lieutenant Commander's Chainmail Grips" } },
        legs     = { id = 272492, epic = 272532, name = "Premier Chain Leggings", epicName = "Premier General's Chain Legguards",
                     stats = "310 armor, +13 Agility, +19 Stamina, +9 Intellect, +0.5% dodge.",
                     epicStats = "Item level 70. 390 armor, +18 Agility, +35 Stamina, +13 Intellect, +1.1% dodge.",
                     alliance = { id = 272735, epic = 272776, name = "Premier Chainmail Leggings", epicName = "Premier Marshal's Chainmail Legguards" } },
        feet     = { id = 272496, epic = 272534, name = "Premier Chain Boots", epicName = "Premier Centurion's Chain Sabatons",
                     stats = "244 armor, +11 Agility, +19 Stamina, +5 Intellect, +12 attack power.",
                     epicStats = "Item level 68. 298 armor, +14 Agility, +27 Stamina, +7 Intellect, +19 attack power.",
                     alliance = { id = 272713, epic = 272771, name = "Premier Chainmail Boots", epicName = "Premier Knight-Champion's Chainmail Boots" } },
        wrist    = { id = 272483, epic = 272535, name = "Premier Chain Bracers", epicName = "Premier Legionnaire's Chain Wristguards",
                     stats = "155 armor, +15 Stamina, +7 Intellect, +8 attack power. No set bonus.",
                     epicStats = "Item level 68. 190 armor, +22 Stamina, +10 Intellect, +12 attack power.",
                     alliance = { id = 272830, epic = 272770, name = "Premier Chainmail Armguards", epicName = "Premier Knight-Captain's Chainmail Bracers" } },
        waist    = { id = 272494, epic = 272537, name = "Premier Chain Girdle", epicName = "Premier Legionnaire's Chain Girdle",
                     stats = "199 armor, +12 Agility, +19 Stamina, +7 Intellect. No set bonus.",
                     epicStats = "Item level 68. 244 armor, +17 Agility, +27 Stamina, +10 Intellect.",
                     alliance = { id = 272712, epic = 272773, name = "Premier Chainmail Girdle", epicName = "Premier Knight-Captain's Chainmail Girdle" } },
    },
}

local RANGED = { key = "ranged", id = 272595, name = "Premier High Warlord's Crossbow", slot = "Crossbow", honor = 12000, marks = { di = 10 },
    stats = "Item level 68. 90-135 damage, 2.90 speed (38.8 dps), +10 Stamina, +20 attack power.",
    why = "Buy this first at Rank 14: your shots scale off ranged weapon damage. The Street Sweeper (gun) is identical - pick by the ammo you carry. Both beat the Recurve (bow, 1.80 speed) for Aimed Shot and Multi-Shot." }
local BLADE = { key = "blade", id = 272452, name = "Premier High Warlord's Blade", slot = "One-hand sword", honor = 12000, marks = { di = 10 },
    stats = "Item level 68. +14 Stamina, +21 attack power, +0.5% crit (115-173 damage, 2.90 speed).",
    why = "Melee stat stick. Two of them give 42 attack power, 28 Stamina and 1% crit - more ranged damage than a two-hander, whose Strength does nothing for your shots. The Cleaver (axe) is identical." }
local POLEARM = { key = "polearm", id = 272602, name = "Premier High Warlord's Pig Sticker", slot = "Polearm", honor = 22500, marks = { av = 20 },
    stats = "Item level 68. 196-295 damage, 3.80 speed, +19 Strength, +36 Stamina, +1% crit.",
    why = "Survival fights in melee, so it wants the big two-hander. Needs 20 Alterac Valley marks." }

D.classes.HUNTER = {
    label = "Hunter",
    roles = {
        { key = "bm", label = "Beast Mastery", sub = "The leveling spec: pet stun (Intimidation), roaming, chasing the flag carrier.", bg = "hunter" },
        { key = "mm", label = "Marksmanship",  sub = "Rated the best hunter spec for battlegrounds at 60: range, Scatter Shot, Sniper Shot.", bg = "hunter" },
        { key = "sv", label = "Survival",      sub = "Trap defender: Entrapment, Deterrence, Counterattack. Holds a node or a flag room.", bg = "hunter" },
    },
    set = hunterSet,
    cloak = {
        default = { kind = "cloak", optional = true,
            why = "The only honor cloak with Agility. Skip it if you are Honored with Frostwolf: the Frostwolf Legionnaire's Cloak costs gold and has more attack power." },
    },
    neck = {
        default = { id = 274968, name = "Premier Senior Sergeant's Insignia", optional = true,
            stats = "+16 Stamina, +7 Spirit.",
            why = "Low priority for a hunter: Scout's Medallion (Agility) and the Frostwolf Legionnaire's Pendant (attack power) are better and cost gold." },
    },
    weapons = {
        default = { RANGED, BLADE },
        sv = { RANGED, POLEARM },
    },
    extra = {
        { at = "early", key = "medallion48", id = 19535, name = "Scout's Medallion", slot = "Neck",
          level = 48, untilLevel = 58, rep = { "wsg", 6 }, vendor = V.wsg,
          stats = "+12 Agility, +8 Stamina.",
          why = "Agility neck you can wear at 48. Needs Warsong Outriders Honored." },
        { at = "early", key = "chaingirdle48", id = 20151, name = "Defiler's Chain Girdle", slot = "Waist",
          level = 48, untilLevel = 58, rep = { "ab", 6 }, vendor = V.ab,
          stats = "178 armor, +8 Stamina, +1% crit, +20 attack power.",
          why = "Mail belt with crit and attack power. Needs Defilers Honored." },
        D.shared.insurgentsBand(),
        { at = "early", key = "legband48", id = 19511, name = "Legionnaire's Band", slot = "Ring",
          level = 48, untilLevel = 58, rep = { "wsg", 6 }, vendor = V.wsg,
          stats = "+10 Strength, +9 Agility, +6 Stamina.",
          why = "Second ring slot: the Agility is what you want. Same Outriders standing as the Medallion." },
        { at = "earlyOptional", key = "chaingreaves48", id = 20155, name = "Defiler's Chain Greaves", slot = "Feet", optional = true,
          level = 48, untilLevel = 58, rep = { "ab", 7 }, vendor = V.ab,
          stats = "218 armor, +12 Agility, +13 Stamina, +6 Intellect, minor run speed.",
          why = "Long shot: Revered is 21,000 reputation. Run speed on a hunter is worth a lot if you stay in the bracket." },
        { at = "earlyOptional", key = "bow48", id = 19559, name = "Outrider's Bow", slot = "Bow", optional = true,
          level = 48, untilLevel = 58, rep = { "wsg", 7 }, vendor = V.wsg,
          stats = "46-86 damage, 2.40 speed (27.5 dps), +3 Agility, +8 Stamina.",
          why = "Long shot (Outriders Revered). A dungeon ranged weapon will usually come first." },
        { at = "mid", key = "icearrow", id = 19316, name = "Ice Threaded Arrow", slot = "Ammo", optional = true,
          level = 51, rep = { "av", 6 }, vendor = V.av,
          stats = "Adds 16.5 damage per second. About 60 silver per 200. Ice Threaded Bullet is the gun version.",
          why = "Cheap, strong ammunition from Frostwolf Honored." },
        { at = "afterSet", key = "fwcloak", id = 19083, name = "Frostwolf Legionnaire's Cloak", slot = "Back",
          level = 55, rep = { "av", 6 }, vendor = V.av,
          stats = "43 armor, +11 Stamina, +24 attack power, +5 frost resistance.",
          why = "Better for a hunter than the honor cloak, and it costs gold. Frostwolf Honored." },
        { at = "afterSet", key = "fwpendant", id = 19095, name = "Frostwolf Legionnaire's Pendant", slot = "Neck",
          level = 55, rep = { "av", 6 }, vendor = V.av,
          stats = "+15 Stamina, +18 attack power.",
          why = "Attack-power neck for gold instead of 7,500 honor. Frostwolf Honored." },
        { at = "afterSet", key = "fwmailbelt", id = 19088, name = "Frostwolf Mail Belt", slot = "Waist",
          level = 55, rep = { "av", 6 }, vendor = V.av,
          stats = "199 armor, +12 Agility, +12 Stamina, +12 Intellect.",
          why = "Belt for gold; the Premier belt carries no set bonus, so keep that honor for seals." },
        { at = "afterSet", key = "quiver", id = 19319, name = "Harpy Hide Quiver", slot = "Quiver",
          level = 55, rep = { "av", 7 }, vendor = V.av,
          stats = "16 slots, +15% ranged attack speed. About 35 gold. The Gnoll Skin Bandolier is the ammo-pouch version for guns.",
          why = "The reason to push Frostwolf to Revered. The honor vendor sells no quiver." },
        { at = "lateOptional", key = "medallion58", id = 19534, name = "Scout's Medallion", slot = "Neck", optional = true,
          level = 58, rep = { "wsg", 6 }, vendor = V.wsg,
          stats = "+15 Agility, +10 Stamina.", why = "Level 58 version. The best Agility neck you can buy with gold." },
        { at = "lateOptional", key = "chaingirdle58", id = 20150, name = "Defiler's Chain Girdle", slot = "Waist", optional = true,
          level = 58, rep = { "ab", 6 }, vendor = V.ab,
          stats = "208 armor, +10 Stamina, +1% crit, +34 attack power.", why = "Level 58 version: more attack power than any honor belt." },
        { at = "lateOptional", key = "band58", id = 272064, name = "Insurgent's Band", slot = "Ring", optional = true,
          level = 58, rep = { "di", 6 }, vendor = V.di,
          stats = "+16 Stamina, +17 attack power.", why = "Level 58 version of the Darkspear ring." },
        D.shared.donJulio(true),
        { at = "sixtyOptional", key = "outriderlegs", id = 22673, name = "Outrider's Chain Leggings", slot = "Legs", optional = true,
          level = 60, rep = { "wsg", 8 }, vendor = V.wsg,
          stats = "364 armor, +35 Agility, +15 Stamina, +1% hit, +1% crit.",
          why = "Exalted long shot, but the best hunter legs outside raids - one guide's level-60 list takes them over the set legs." },
        { at = "sixtyOptional", key = "epaulets", id = 272106, name = "Darkspear Epaulets", slot = "Shoulder", optional = true,
          level = 60, rep = { "di", 8 }, vendor = V.di,
          stats = "312 armor, +27 Agility, +12 Stamina, +1% crit.", why = "Darkspear Raiders Exalted. Turn-ins pay 150 reputation each, so this is the most reachable Exalted." },
        { at = "sixtyOptional", key = "deathguard", id = 20068, name = "Deathguard's Cloak", slot = "Back", optional = true,
          level = 60, rep = { "ab", 8 }, vendor = V.ab,
          stats = "50 armor, +5 Agility, +11 Stamina, +34 attack power.", why = "Defilers Exalted long shot." },
    },
    text = {
        default = {
            insignia = "Your escape when melee reaches you: it removes roots, snares and stuns. No level requirement - buy it the moment you are Rank 2. Also costs about 1g 50s.",
            talisman48 = "Absorbs the first burst of a warrior or rogue who gets on top of you. Friendly with the Defilers is only 3,000 reputation.",
            frostwolf = "Honored: the Legionnaire's Cloak and Pendant, the Mail Belt and Ice Threaded ammo. Revered: the Harpy Hide Quiver (+15% ranged attack speed). Exalted: Don Julio's Band.",
            rank14 = "24,750 rank points in the season. Keep 10 Darkspear Islands marks in the bank for the ranged weapon.",
        },
    },
}

-- ---------------------------------------------------------------------
-- The other classes: honor set per role. Anything the class kit does
-- not name (weapons, reputation gear) falls back to a "see the vendor"
-- step, and the shared steps still apply.
-- ---------------------------------------------------------------------
local PHYSICAL = { D.shared.insurgentsBand(), D.shared.donJulio(true) }

D.classes.ROGUE = {
    label = "Rogue",
    roles = { { key = "melee", label = "Rogue", sub = "Roamer and back-capper: healers, flag carriers, empty nodes.", bg = "melee" } },
    set = set("Premier Shadowhide", {
        { 272474, "Shadowhide Headguard", 272526, "Warlord's Shadowhide Helm" },
        { 272475, "Shadowhide Mantle",    272527, "General's Shadowhide Spaulders" },
        { 272473, "Shadowhide Hauberk",   272528, "Warlord's Shadowhide Breastplate" },
        { 272467, "Shadowhide Vices",     272525, "Champion's Shadowhide Mitts" },
        { 272476, "Shadowhide Leggings",  272529, "General's Shadowhide Legguards" },
        { 272608, "Shadowhide Walkers",   272523, "Centurion's Shadowhide Treads" },
        { 272465, "Shadowhide Armguards", 272524, "Legionnaire's Shadowhide Armsplints" },
        { 272468, "Shadowhide Girdle",    272522, "Legionnaire's Shadowhide Girdle" },
    }, { 272727, 272729, 272726, 272708, 272728, 272704, 272706, 272710 }, { 272764, 272766, 272762, 272763, 272765, 272755, 272769, 272767 }),
    extra = PHYSICAL,
}

D.classes.MAGE = {
    label = "Mage",
    roles = { { key = "caster", label = "Mage", sub = "Control and burst: Polymorph, slows, area damage on flags.", bg = "caster" } },
    set = set("Premier Magus", {
        { 272457, "Magus Hood",      272498, "Warlord's Magus Cowl" },
        { 272680, "Magus Mantle",    272501, "General's Magus Amice" },
        { 272459, "Magus Robes",     272500, "Warlord's Magus Raiment" },
        { 272455, "Magus Gloves",    272505, "Champion's Magus Handguards" },
        { 272458, "Magus Pants",     272499, "General's Magus Trousers" },
        { 272453, "Magus Footwraps", 272504, "Centurion's Magus Boots" },
        { 272454, "Magus Cuffs",     272503, "Legionnaire's Magus Cuffs" },
        { 272456, "Magus Belt",      272502, "Legionnaire's Magus Sash" },
    }, { 272725, 272724, 272722, 272703, 272723, 272701, 272702, 272700 }, { 272750, 272753, 272752, 272749, 272751, 272746, 272747, 272748 }),
}

D.classes.WARLOCK = {
    label = "Warlock",
    roles = { { key = "caster", label = "Warlock", sub = "Dots, fear and drain: the node defender nobody wants to attack.", bg = "caster" } },
    set = set("Premier Felweave", {
        { 272643, "Felweave Cowl",      272559, "Warlord's Felweave Hood" },
        { 272549, "Felweave Shoulders", 272558, "General's Felweave Mantle" },
        { 272548, "Felweave Robe",      272560, "Warlord's Felweave Robe" },
        { 272553, "Felweave Gloves",    272556, "Champion's Felweave Gloves" },
        { 272630, "Felweave Legguards", 272561, "General's Felweave Pants" },
        { 272552, "Felweave Boots",     272554, "Centurion's Felweave Boots" },
        { 272551, "Felweave Bracers",   272555, "Legionnaire's Felweave Bracers" },
        { 272550, "Felweave Belt",      272557, "Legionnaire's Felweave Belt" },
    }, { 272671, 272801, 272800, 272796, 272657, 272794, 272795, 272797 }, { 272802, 272804, 272805, 272808, 272803, 272807, 272806, 272809 }),
}

D.classes.PRIEST = {
    label = "Priest",
    roles = {
        { key = "heal",   label = "Holy / Discipline", sub = "Healer: the flag carrier and the node defenders.", bg = "healer" },
        { key = "shadow", label = "Shadow",            sub = "Damage: dots, Silence and Psychic Scream on a flag.", bg = "caster" },
    },
    sets = {
        heal = set("Premier Silken (healing)", {
            { 272649, "Silken Hood",      273434, "Warlord's Silken Cowl" },
            { 272650, "Silken Mantle",    273433, "General's Silken Mantle" },
            { 272634, "Silken Tunic",     273435, "Warlord's Silken Robes" },
            { 272619, "Silken Handwraps", 273431, "Champion's Silken Gloves" },
            { 272663, "Silken Legguards", 273436, "General's Silken Leggings" },
            { 272611, "Silken Walkers",   273429, "Centurion's Silken Boots" },
            { 273450, "Silken Cuffs",     273430, "Legionnaire's Silken Bracers" },
            { 275437, "Silken Sash",      273432, "Legionnaire's Silken Cinch" },
        }, { 272677, 272678, 273448, 273445, 273447, 273443, 273444, 273449 }, { 273421, 273423, 273424, 273427, 273422, 273426, 273425, 273428 }),
        shadow = set("Premier Satin (damage)", {
            { 272562, "Satin Cowl",         272575, "Warlord's Satin Cowl" },
            { 272565, "Satin Shoulderpads", 272574, "General's Satin Mantle" },
            { 272564, "Satin Vestments",    272576, "Warlord's Satin Robes" },
            { 272569, "Satin Gloves",       272572, "Champion's Satin Gloves" },
            { 272563, "Satin Trousers",     272577, "General's Satin Leggings" },
            { 272568, "Satin Boots",        272570, "Centurion's Satin Boots" },
            { 272567, "Satin Cuffs",        272571, "Legionnaire's Satin Bracers" },
            { 272566, "Satin Sash",         272573, "Legionnaire's Satin Cinch" },
        }, { 272814, 272817, 272816, 272812, 272815, 272810, 272811, 272813 }, { 272818, 272820, 272821, 272824, 272819, 272823, 272822, 272825 }),
    },
}

D.classes.SHAMAN = {
    label = "Shaman",
    roles = {
        { key = "enh",   label = "Enhancement", sub = "Melee: purge, slows and burst on the flag carrier.", bg = "melee" },
        { key = "ele",   label = "Elemental",   sub = "Ranged burst, Earthbind and Grounding at the choke.", bg = "caster" },
        { key = "resto", label = "Restoration", sub = "Healer: chain heals, totems on the flag.", bg = "healer" },
    },
    sets = {
        enh = set("Premier Linked (enhancement)", {
            { 272647, "Linked Headguard",   272543, "Warlord's Linked Helm" },
            { 272489, "Linked Shoulders",   272545, "General's Linked Spaulders" },
            { 272625, "Linked Hauberk",     272542, "Warlord's Linked Armor" },
            { 272485, "Linked Grips",       272539, "Champion's Linked Gauntlets" },
            { 272488, "Linked Leggings",    272544, "General's Linked Leggings" },
            { 272609, "Linked Greaves",     272538, "Centurion's Linked Boots" },
            { 272497, "Linked Wristguards", 272541, "Legionnaire's Linked Bracers" },
            { 273352, "Linked Girdle",      272540, "Legionnaire's Linked Waistband" },
        }, { 274196, 274181, 274194, 274177, 274180, 274192, 274182, 274214 }, { 274188, 274190, 274187, 274184, 274189, 274183, 274186, 274185 }),
        ele = set("Premier Mail (elemental)", {
            { 272486, "Mail Helm",        273341, "Warlord's Mail Helm" },
            { 272648, "Mail Pauldrons",   273343, "General's Mail Spaulders" },
            { 272487, "Mail Chestpiece",  273340, "Warlord's Mail Armor" },
            { 272617, "Mail Vices",       273337, "Champion's Mail Gauntlets" },
            { 272636, "Mail Legguards",   273342, "General's Mail Leggings" },
            { 272484, "Mail Walkers",     273336, "Centurion's Mail Boots" },
            { 273353, "Mail Wristguards", 273339, "Legionnaire's Mail Bracers" },
            { 273372, "Mail Girdle",      273338, "Legionnaire's Mail Waistband" },
        }, { 274178, 274197, 274179, 274193, 274195, 274176, 274215, 274225 }, { 274203, 274205, 274202, 274199, 274204, 274198, 274201, 274200 }),
        resto = set("Premier Ringmail (restoration)", {
            { 273356, "Ringmail Helm",        273349, "Warlord's Ringmail Helm" },
            { 273360, "Ringmail Pauldrons",   273351, "General's Ringmail Spaulders" },
            { 273357, "Ringmail Chestpiece",  273348, "Warlord's Ringmail Armor" },
            { 273358, "Ringmail Vices",       273345, "Champion's Ringmail Gauntlets" },
            { 273359, "Ringmail Legguards",   273350, "General's Ringmail Leggings" },
            { 273355, "Ringmail Walkers",     273344, "Centurion's Ringmail Boots" },
            { 273361, "Ringmail Wristguards", 273347, "Legionnaire's Ringmail Bracers" },
            { 273362, "Ringmail Girdle",      273346, "Legionnaire's Ringmail Waistband" },
        }, { 274218, 274222, 274219, 274220, 274221, 274217, 274223, 274224 }, { 274211, 274213, 274210, 274207, 274212, 274206, 274209, 274208 }),
    },
    extra = { D.shared.insurgentsBand({ enh = true }) },
}

D.classes.DRUID = {
    label = "Druid",
    roles = {
        { key = "feral",   label = "Feral",       sub = "Rated the best flag carrier: shapeshifting breaks roots and snares.", bg = "melee" },
        { key = "balance", label = "Balance",     sub = "Ranged damage, roots and Hibernate.", bg = "caster" },
        { key = "resto",   label = "Restoration", sub = "Healer who can run the flag in a pinch.", bg = "healer" },
    },
    sets = {
        feral = set("Premier Dragonhide (feral)", {
            { 272471, "Dragonhide Helm",        272515, "Warlord's Dragonhide Helmet" },
            { 272469, "Dragonhide Spaulders",   272516, "General's Dragonhide Epaulets" },
            { 272472, "Dragonhide Breastplate", 272514, "Warlord's Dragonhide Hauberk" },
            { 272614, "Dragonhide Grips",       272520, "Champion's Dragonhide Gloves" },
            { 272470, "Dragonhide Trousers",    272517, "General's Dragonhide Leggings" },
            { 272462, "Dragonhide Boots",       272519, "Centurion's Dragonhide Boots" },
            { 272582, "Dragonhide Armguards",   272518, "Legionnaire's Dragonhide Bracers" },
            { 272463, "Dragonhide Waistband",   272521, "Legionnaire's Dragonhide Belt" },
        }, { 272733, 272732, 272730, 272709, 272731, 272705, 272707, 272711 }, { 272760, 272758, 272761, 272757, 272759, 272768, 272754, 272756 }),
        balance = set("Premier Wyrmhide (balance)", {
            { 273386, "Wyrmhide Headguard", 273406, "Warlord's Wyrmhide Helmet" },
            { 273387, "Wyrmhide Shoulders", 273407, "General's Wyrmhide Epaulets" },
            { 273384, "Wyrmhide Chestpiece", 273405, "Warlord's Wyrmhide Hauberk" },
            { 273382, "Wyrmhide Gauntlets", 273411, "Champion's Wyrmhide Gloves" },
            { 273385, "Wyrmhide Leggings",  273408, "General's Wyrmhide Leggings" },
            { 273383, "Wyrmhide Treads",    273410, "Centurion's Wyrmhide Boots" },
            { 273381, "Wyrmhide Armguards", 273409, "Legionnaire's Wyrmhide Bracers" },
            { 273388, "Wyrmhide Waistband", 273412, "Legionnaire's Wyrmhide Belt" },
        }, { 272669, 272670, 273371, 273368, 272656, 273370, 272835, 273369 }, { 273394, 273392, 273395, 273391, 273393, 273396, 273389, 273390 }),
        resto = set("Premier Kodohide (restoration)", {
            { 272641, "Kodohide Headguard", 273414, "Warlord's Kodohide Helmet" },
            { 272642, "Kodohide Shoulders", 273415, "General's Kodohide Epaulets" },
            { 272626, "Kodohide Chestpiece", 273413, "Warlord's Kodohide Hauberk" },
            { 272464, "Kodohide Gauntlets", 273419, "Champion's Kodohide Gloves" },
            { 272627, "Kodohide Leggings",  273416, "General's Kodohide Leggings" },
            { 272606, "Kodohide Treads",    273418, "Centurion's Kodohide Boots" },
            { 272461, "Kodohide Armguards", 273417, "Legionnaire's Kodohide Bracers" },
            { 273367, "Kodohide Waistband", 273420, "Legionnaire's Kodohide Belt" },
        }, { 273374, 273375, 273380, 273377, 273373, 273379, 272834, 273378 }, { 273402, 273400, 273403, 273399, 273401, 273404, 273397, 273398 }),
    },
    cloak = { feral = { kind = "cape", why = "Armor and Stamina: the flag-carrier cloak. Bear form multiplies the armor." } },
    extra = { D.shared.insurgentsBand({ feral = true }) },
}

D.classes.PALADIN = {
    label = "Paladin",
    roles = {
        { key = "holy", label = "Holy",                     sub = "Healer in plate. Freedom on the flag carrier; never bubble him.", bg = "healer" },
        { key = "ret",  label = "Retribution / Protection", sub = "Melee: Hammer of Justice, Freedom, and a very hard node defender.", bg = "melee" },
    },
    sets = {
        holy = set("Premier Lamellar (holy)", {
            { 274246, "Lamellar Headguard",   274253, "Warlord's Lamellar Faceguard" },
            { 274247, "Lamellar Shoulders",   274255, "General's Lamellar Pauldrons" },
            { 274244, "Lamellar Breastplate", 274252, "Warlord's Lamellar Chestplate" },
            { 274256, "Lamellar Gauntlets",   274250, "Champion's Lamellar Gloves" },
            { 274245, "Lamellar Leggings",    274254, "General's Lamellar Legplates" },
            { 274258, "Lamellar Sabatons",    274251, "Centurion's Lamellar Boots" },
            { 274257, "Lamellar Armsplints",  274248, "Legionnaire's Lamellar Armguards" },
            { 274259, "Lamellar Cinch",       274249, "Legionnaire's Lamellar Belt" },
        }, { 272854, 272855, 272852, 273363, 272853, 273365, 273364, 273366 }, { 273332, 273334, 273331, 273329, 273333, 273330, 273327, 273328 }),
        ret = set("Premier Scaled (retribution)", {
            { 274231, "Scaled Headguard",   274239, "Warlord's Scaled Faceguard" },
            { 274233, "Scaled Shoulders",   274241, "General's Scaled Pauldrons" },
            { 274230, "Scaled Breastplate", 274238, "Warlord's Scaled Chestplate" },
            { 274227, "Scaled Gauntlets",   274236, "Champion's Scaled Gloves" },
            { 274232, "Scaled Leggings",    274240, "General's Scaled Legplates" },
            { 274226, "Scaled Sabatons",    274237, "Centurion's Scaled Boots" },
            { 274229, "Scaled Armsplints",  274234, "Legionnaire's Scaled Armguards" },
            { 274228, "Scaled Cinch",       274235, "Legionnaire's Scaled Belt" },
        }, { 272743, 272745, 272742, 272719, 272744, 272718, 272721, 272720 }, { 272783, 272785, 272782, 272780, 272784, 272781, 272778, 272779 }),
    },
    extra = { D.shared.insurgentsBand({ ret = true }) },
}
