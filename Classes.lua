local _, ns = ...

-- =====================================================================
-- Warpath :: Classes
-- One kit per class (Horde item IDs). Route.lua reads:
--   roles    the choices offered in Setup; `bg` picks the battleground
--            notes (carrier | melee | hunter | caster | healer)
--   set      the blue honor set: pieces by slot (id, epic id, names,
--            stats), buy order and wording per role, bonuses by count
--   cloak / neck / weapons   per role (`default` = every other role)
--   extra    class-only steps, slotted in at an anchor:
--            early, earlyOptional, mid, afterSet, lateOptional, sixty,
--            sixtyOptional
--   text     per-role wording for shared steps, by step key
-- Adding a class = adding a table here; nothing else needs to change.
-- =====================================================================

local D = ns.data
local V = D.V

-- Shared by every physical-damage class.
local function insurgentsBand(roles)
    return { at = "early", roles = roles, key = "band48", id = 272065, name = "Insurgent's Band", slot = "Ring",
             level = 48, untilLevel = 58, rep = { "di", 6 }, vendor = V.di,
             stats = "+14 Stamina, +15 attack power.",
             why = "Best stamina ring in the 40-49 bracket. Darkspear Islands mark turn-ins pay 150 reputation each." }
end
local function donJulio(optional)
    return { at = "lateOptional", key = "julio", id = 19325, name = "Don Julio's Band", slot = "Ring", optional = optional,
             level = 55, rep = { "av", 8 }, vendor = V.av,
             stats = "+10 Stamina, +14 attack power, +1% hit, +1% crit. About 75 gold.",
             why = "One of the best rings in the game for physical damage and tanks. Frostwolf Exalted is a long grind." }
end
D.shared = { insurgentsBand = insurgentsBand, donJulio = donJulio }

-- ---------------------------------------------------------------------
-- Fallback for a class without a kit: ladder, banks, shared trinkets and
-- the per-slot prices, with the class set left to the vendor.
-- ---------------------------------------------------------------------
D.classes.GENERIC = {
    label = "Any class",
    roles = {
        { key = "melee",  label = "Melee damage",  sub = "Kills, flag returns, escorting the carrier.", bg = "melee" },
        { key = "caster", label = "Ranged damage", sub = "Casters and ranged: pressure, control, node defence.", bg = "caster" },
        { key = "healer", label = "Healer",        sub = "Keep the flag carrier and the node defenders alive.", bg = "healer" },
    },
}

-- ---------------------------------------------------------------------
-- Warrior
-- ---------------------------------------------------------------------
D.classes.WARRIOR = {
    label = "Warrior",
    roles = {
        { key = "prot", label = "Protection", sub = "Sword and board: flag carrier, node defender, dungeon tank.", bg = "carrier" },
        { key = "dps",  label = "Arms / Fury", sub = "Two-hander or dual wield: kills, flag returns, escorting the carrier.", bg = "melee" },
    },
    set = {
        name = "Premier Mortarplate",
        rareBonus = { [2] = "+40 attack power", [4] = "Intercept cooldown -5 sec", [6] = "+20 Stamina" },
        epicBonus = "+20 Stamina (2), Intercept -5 sec (3), +40 attack power (6)",
        pieces = {
            head     = { id = 272480, epic = 272507, name = "Premier Mortarplate Headguard", epicName = "Premier Warlord's Mortarplate Headpiece",
                         stats = "509 armor, +16 Strength, +25 Stamina, +0.5% crit.",
                         epicStats = "Item level 68. 626 armor, +18 Strength, +35 Stamina, +1% crit." },
            shoulder = { id = 272637, epic = 272509, name = "Premier Mortarplate Shoulders", epicName = "Premier General's Mortarplate Shoulders",
                         stats = "470 armor, +12 Strength, +19 Stamina, +0.5% crit.",
                         epicStats = "Item level 68. 578 armor, +14 Strength, +27 Stamina, +1% crit." },
            chest    = { id = 272479, epic = 272506, name = "Premier Mortarplate Armor", epicName = "Premier Warlord's Mortarplate Armor",
                         stats = "627 armor, +11 Strength, +25 Stamina, +1% crit.",
                         epicStats = "Item level 70. 792 armor, +22 Strength, +35 Stamina, +1.1% crit." },
            hands    = { id = 272478, epic = 272513, name = "Premier Mortarplate Gloves", epicName = "Premier Champion's Mortarplate Gauntlets",
                         stats = "392 armor, +10 Strength, +10 Agility, +19 Stamina. Hamstring costs 3 less rage.",
                         epicStats = "Item level 68. 482 armor, +14 Strength, +14 Agility, +27 Stamina. Hamstring costs 3 less rage." },
            legs     = { id = 272481, epic = 272508, name = "Premier Mortarplate Legguards", epicName = "Premier General's Mortarplate Leggings",
                         stats = "548 armor, +15 Strength, +9 Agility, +25 Stamina.",
                         epicStats = "Item level 70. 693 armor, +22 Strength, +14 Agility, +35 Stamina." },
            feet     = { id = 272477, epic = 272510, name = "Premier Mortarplate Boots", epicName = "Premier Centurion's Mortarplate Boots",
                         stats = "431 armor, +9 Strength, +8 Agility, +20 Stamina.",
                         epicStats = "Item level 68. 530 armor, +13 Strength, +12 Agility, +29 Stamina." },
            wrist    = { id = 272579, epic = 272511, name = "Premier Mortarplate Bracers", epicName = "Premier Legionnaire's Mortarplate Armguards",
                         stats = "274 armor, +9 Strength, +15 Stamina. No set bonus.",
                         epicStats = "Item level 68. 337 armor, +13 Strength, +22 Stamina." },
            waist    = { id = 273324, epic = 272512, name = "Premier Mortarplate Girdle", epicName = "Premier Legionnaire's Mortarplate Girdle",
                         stats = "353 armor, +12 Strength, +7 Agility, +19 Stamina. No set bonus.",
                         epicStats = "Item level 68. 433 armor, +17 Strength, +10 Agility, +27 Stamina." },
        },
        order = { default = { "hands", "legs", "chest", "feet", "head", "shoulder" } },
        why = {
            default = {
                hands = "First set piece: cheap, and cheaper Hamstring keeps a target on you - or a chaser off you.",
                chest = "Biggest armor slot.",
                head = "Needs the 15 Alterac Valley marks.",
                shoulder = "Last piece: about 153 Stamina across the six slots (2,295 health at 15 per point).",
            },
        },
    },
    cloak = {
        prot = { kind = "cape", why = "Cheapest big upgrade and a real tank cloak - you will use it in dungeons too. Take the CAPE (armor + stamina), not the Cloak (+8 all stats)." },
        default = { kind = "cloak", why = "Cheapest big upgrade at 55. For damage the Cloak (+8 all stats) beats the Cape (armor + stamina)." },
    },
    weapons = {
        prot = {
            { key = "shieldwall", id = 272591, name = "Premier High Warlord's Shield Wall", slot = "Shield", honor = 10500, marks = { di = 10 },
              stats = "Item level 68. 2,575 armor, 47 block, +11 Strength, +19 Stamina. 5% when struck: 35-65 Nature damage.",
              why = "The warrior shield (the Barricade is the caster one). Buy before the weapon - you are sword and board.",
              check = "One guide prices shields at 12,000 honor; most say 10,500." },
            { key = "blade", id = 272452, name = "Premier High Warlord's Blade", slot = "One-hand sword", honor = 12000, marks = { di = 10 },
              stats = "Item level 68. 115-173 damage, 2.90 speed, +14 Stamina, +21 attack power, +0.5% crit.",
              why = "Slow one-hander for Shield Slam, Revenge and Heroic Strike. The Cleaver (axe) and Bludgeon (mace) have identical stats - pick by looks or weapon skill." },
        },
        dps = {
            { id = 272604, name = "Premier High Warlord's Greatsword", slot = "Two-hand sword", honor = 22500, marks = { av = 20 },
              stats = "Item level 68. 196-295 damage, 3.80 speed, +19 Strength, +36 Stamina, +1% crit.",
              why = "The slow two-hander Mortal Strike wants. The Battle Axe, Pulverizer (mace) and Pig Sticker (polearm) have identical stats - pick by weapon specialization. Needs 20 Alterac Valley marks." },
        },
    },
    extra = {
        { at = "early", key = "girdle48", id = 20205, name = "Defiler's Plate Girdle", slot = "Waist",
          level = 48, untilLevel = 55, rep = { "ab", 6 }, vendor = V.ab,
          stats = "313 armor, +10 Strength, +8 Stamina, +1% crit.",
          why = "Plate belt you can wear at 48. Needs Defilers Honored." },
        insurgentsBand(),
        { at = "early", key = "legband48", id = 19511, name = "Legionnaire's Band", slot = "Ring",
          level = 48, untilLevel = 58, rep = { "wsg", 6 }, vendor = V.wsg,
          stats = "+10 Strength, +9 Agility, +6 Stamina.",
          why = "Second ring slot. Needs Warsong Outriders Honored." },
        { at = "earlyOptional", key = "greaves48", id = 20211, name = "Defiler's Plate Greaves", slot = "Feet", optional = true,
          level = 48, untilLevel = 58, rep = { "ab", 7 }, vendor = V.ab,
          stats = "383 armor, +11 Strength, +10 Stamina, +10 Agility, minor run speed.",
          why = "Long shot: Revered is 21,000 reputation. Worth it only if you stay in this bracket for weeks." },
        { at = "earlyOptional", key = "sword48", id = 19551, name = "Legionnaire's Sword", slot = "One-hand sword", optional = true,
          level = 48, untilLevel = 58, rep = { "wsg", 7 }, vendor = V.wsg,
          stats = "66-124 damage, 2.70 speed (35.2 dps), +11 Strength, +5 Stamina.",
          why = "Long shot (Outriders Revered). A Zul'Farrak or Blackrock Depths drop will beat the wait." },
        { at = "afterSet", key = "fwbelt", id = 19087, name = "Frostwolf Plate Belt", slot = "Waist",
          level = 55, rep = { "av", 6 }, vendor = V.av,
          stats = "353 armor, +18 Strength, +7 Agility, +8 Stamina. About 5 gold.",
          why = "Belt for gold instead of 6,000 honor. The Premier belt and bracers carry no set bonus, so save that honor for seals." },
        { at = "lateOptional", key = "girdle58", id = 20204, name = "Defiler's Plate Girdle", slot = "Waist", optional = true,
          level = 58, rep = { "ab", 6 }, vendor = V.ab,
          stats = "369 armor, +17 Strength, +10 Stamina, +1% crit.",
          why = "Alternative belt if you are not Honored with Frostwolf." },
        donJulio(true),
        { at = "sixty", roles = { prot = true }, key = "immovable", id = 19321, name = "The Immovable Object", slot = "Shield",
          level = 60, rep = { "av", 8 }, vendor = V.av,
          stats = "2,291 armor, 41 block, +14 Stamina, +25 block value. About 80 gold.",
          why = "Method's best pre-raid Protection shield and what most top Protection PvP players carry. Your shield until Rank 14 - and it works for dungeons, unlike most of the PvP set." },
        { at = "sixtyOptional", roles = { dps = true }, key = "unstoppable", id = 19323, name = "The Unstoppable Force", slot = "Two-hand mace", optional = true,
          level = 60, rep = { "av", 8 }, vendor = V.av,
          stats = "Epic two-hand mace from Frostwolf Exalted.",
          why = "The two-hander to carry until Rank 14, if you grind Alterac Valley to Exalted.",
          check = "ID from one guide only." },
        { at = "sixtyOptional", key = "spaulders", id = 20212, name = "Defiler's Plate Spaulders", slot = "Shoulder", optional = true,
          level = 60, rep = { "ab", 8 }, vendor = V.ab,
          stats = "553 armor, +18 Strength, +20 Stamina, +17 Agility.", why = "Exalted long shot (42,000 reputation)." },
        { at = "sixtyOptional", key = "legguards", id = 22651, name = "Outrider's Plate Legguards", slot = "Legs", optional = true,
          level = 60, rep = { "wsg", 8 }, vendor = V.wsg,
          stats = "646 armor, +28 Strength, +27 Stamina, +1% crit, +1% hit.", why = "Exalted long shot; fewer than 1% of Horde 60s are even Revered." },
    },
    text = {
        prot = {
            talisman48 = "Flag-carrier trinket for a few gold. Friendly with the Defilers is only 3,000 reputation: about 30 Arathi mark turn-ins or wins.",
            talisman58 = "Level 58 version of your flag-carrier trinket. A few gold.",
            standard = "Plant it at a flag room or node fight. As the flag carrier you benefit most.",
            frostwolf = "Unlocks the Frostwolf Plate Belt at 55. Keep going toward Exalted for Don Julio's Band and The Immovable Object (the best tank shield before Rank 14).",
            neck = "Stamina neck for battlegrounds. For dungeon tanking both current guides prefer the quest neck Horn of Ve'han, so this is last in line.",
        },
    },
}
