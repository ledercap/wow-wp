local _, ns = ...

-- =====================================================================
-- Warpath :: Route
-- Builds the gear route (D.phases) for one character from its profile:
-- { faction, class, role }. The skeleton - ranks, banks, the honor set
-- in buy order, seals by rank - is the same for every class; the class
-- kit (Classes.lua, Classes_All.lua) supplies the item IDs, the buy
-- order for the role and the class-only extras.
--
-- Step kinds: item | rank | bank | marks | rep | todo
--   level/rank/rep/honor/marks = requirements, untilLevel = replaced then,
--   optional = shown but never the "next step", upgrade = epic version ID,
--   needs = key of the blue piece an epic is made from,
--   autoName = show the client's own item name once it is cached.
-- =====================================================================

local D = ns.data
local V = D.V

-- Honor-set prices are per slot, identical for every class and faction.
D.slotCost = {
    head     = { honor = 9000, marks = { av = 15 } },
    shoulder = { honor = 6350, marks = { ab = 10 } },
    chest    = { honor = 9350, marks = { ab = 15 } },
    hands    = { honor = 7500, marks = { wsg = 10 } },
    legs     = { honor = 9000, marks = { wsg = 15 } },
    feet     = { honor = 7500, marks = { di = 10 } },
    wrist    = { honor = 4500, marks = { wsg = 10 } },
    waist    = { honor = 6000, marks = { ab = 10 } },
}
-- Premier Emboldened Seals: rank needed and honor, per slot.
D.seal = {
    wrist = { rank = 8,  honor = 1200 }, waist = { rank = 8,  honor = 1500 },
    feet  = { rank = 9,  honor = 1500 }, hands = { rank = 10, honor = 2250 },
    shoulder = { rank = 12, honor = 2250 }, legs  = { rank = 12, honor = 2650 },
    head  = { rank = 13, honor = 2650 }, chest = { rank = 13, honor = 2650 },
}

-- What differs by faction: the officer items and who sells them.
D.sides = {
    Horde = {
        insignia = { 274444, "Greater Insignia of the Horde" },
        cloak = 272578, cape = 272589,
        neck = { 274968, "Premier Senior Sergeant's Insignia" },
        standard = { 18607, "Horde Battle Standard" },
        armor = V.armor, officer = V.officer, weapons = V.weapons,
        turnin = "Horde Warbringer, Orgrimmar 80.7, 30.5 (Valley of Honor)",
    },
    Alliance = {
        insignia = { 274445, "Greater Insignia of the Alliance" },
        cloak = 272698, cape = 272699,
        neck = { 274969, "Premier Master Sergeant's Insignia" },
        standard = { 18606, "Alliance Battle Standard" },
        armor = "Captain Dirgehammer, Champions' Hall (Stormwind, Old Town)",
        officer = "Master Sergeant Biggins, Champions' Hall (Stormwind 75.1, 67.5)",
        weapons = "Captain O'Neal, Champions' Hall (Stormwind 74.3, 67.6)",
        turnin = "Alliance Brigadier General, Hall of Arms (Ironforge 69.8, 89.4)",
    },
}

local SLOT = {
    head = { key = "head", label = "Head" }, shoulder = { key = "shoulders", label = "Shoulder" },
    chest = { key = "chest", label = "Chest" }, hands = { key = "gloves", label = "Hands" },
    legs = { key = "legs", label = "Legs" }, feet = { key = "boots", label = "Feet" },
    wrist = { key = "bracers", label = "Wrist" }, waist = { key = "belt", label = "Waist" },
}
-- Gloves, legs, chest and boots first: those four are the pieces every
-- database agrees belong to the set, so the 2- and 4-piece bonuses land.
local DEFAULT_ORDER = { "hands", "legs", "chest", "feet", "head", "shoulder" }
local SET_DOUBT = "Wowhead's set page lists only gloves, boots, legs and chest as set members. Check the set list on the vendor tooltip before counting this piece toward a bonus."

local CLOAK = {
    cape  = { name = "Premier Sergeant's Cape",  stats = "43 armor, +67 bonus armor, +16 Stamina." },
    cloak = { name = "Premier Sergeant's Cloak", stats = "43 armor, +8 to all stats." },
}

local function pick(t, role)
    if type(t) ~= "table" then return t end
    return t[role] or t.default
end

local function copy(t)
    local out = {}
    for k, v in pairs(t) do out[k] = v end
    return out
end

function D.RankTitle(rank, faction)
    local r = D.ranks[rank]
    if not r then return "Unranked" end
    return faction == "Alliance" and D.allianceTitles[rank] or r.title
end

-- profile = { faction = "Horde", class = "WARRIOR", role = "prot" }
function D.Build(profile)
    local kit = D.classes[profile.class] or D.classes.GENERIC
    local role = profile.role
    local faction = profile.faction == "Alliance" and "Alliance" or "Horde"
    local horde = faction == "Horde"
    local side = D.sides[faction]
    local set = (kit.sets and pick(kit.sets, role)) or kit.set

    -- The piece as this faction buys it (nil when the kit has no IDs for it).
    local function resolve(piece)
        if not piece then return nil end
        if horde then return piece end
        local a = piece.alliance
        if not (a and a.id) then return nil end
        return { id = a.id, epic = a.epic, name = a.name, epicName = a.epicName,
                 stats = piece.stats, epicStats = piece.epicStats, autoName = not a.name }
    end
    if set and not resolve(set.pieces.hands) then set = nil end

    local function rank(n, why)
        return { key = "rank" .. n, kind = "rank", rank = n, why = why,
                 name = ("Reach Rank %d - %s"):format(n, D.RankTitle(n, faction)) }
    end
    local function item(key, t)
        t.key, t.kind = key, "item"
        return t
    end
    -- Class extras slotted into the skeleton at a named anchor.
    local function extras(steps, anchor)
        for _, extra in ipairs(kit.extra or {}) do
            if extra.at == anchor and (not extra.roles or extra.roles[role]) then
                local step = copy(extra)
                step.at, step.roles, step.kind = nil, nil, step.kind or "item"
                steps[#steps + 1] = step
            end
        end
    end

    -- ---------------------------------------------------------------- 40+
    local p1 = {
        { key = "turnin49", kind = "todo", name = "Turn in mark quests before you ding 50",
          quests = horde and { 8437, 8433, 8428 } or nil, short = "Before level 50",
          why = side.turnin .. ". The 40-49 versions of the Warsong Gulch and Arathi Basin quests each take 3 marks and pay XP plus battleground reputation, and they disappear at 50. Turn in only what is above your 30-mark bank." },
        rank(2, "Unlocks the PvP trinket. 100 rank points per win, 25 per loss in Warsong Gulch, Arathi Basin and Darkspear Islands."),
        item("insignia", { id = side.insignia[1], name = side.insignia[2], slot = "Trinket",
            rank = 2, honor = 5250, vendor = side.officer,
            stats = "Use: removes movement impairment and loss of control, 5 min cooldown.",
            why = "The single most important battleground item for every class, and it has no level requirement - buy it the moment you are Rank 2. Also costs about 1g 50s.",
            check = "Warcraft Tavern lists a gold-only price; every other source says 5,250 honor." }),
        item("talisman48", { id = 21115, name = "Defiler's Talisman", slot = "Trinket",
            level = 48, untilLevel = 58, rep = { "ab", 5 }, vendor = V.ab,
            stats = "+10 Stamina. Use: absorbs 568-692 physical damage (+25% since Dec 8) for 15 sec, 3 min cooldown.",
            why = "A survival button for a few gold. Friendly with the Defilers is only 3,000 reputation." }),
    }
    extras(p1, "early")
    p1[#p1 + 1] = rank(5, "The ceiling below level 50: once you hit 5,250 rank points, further games give honor and marks but the rank points are thrown away. That is your signal to level. Ranks 3 and 4 on the way unlock the cloak and neck you buy at 55.")
    p1[#p1 + 1] = { key = "bankmarks", kind = "marks", marks = { wsg = 30, ab = 30, di = 20 }, name = "Bank marks: 30 WSG, 30 AB, 20 Darkspear",
        why = "The level-55 set costs 35 WSG, 45 AB, 20 Darkspear and 15 AV marks in total, but you can only hold 30 of each - so arrive at 55 full and keep earning while you buy." }
    p1[#p1 + 1] = { key = "bankhonor", kind = "bank", honor = 25000, name = "Bank 25,000 honor (the cap)",
        why = "After the Insignia nothing else costs honor until 55. A full purse at 55 buys the first pieces on the spot. Honor above 25,000 is lost, so once capped, level instead of queueing." }
    extras(p1, "earlyOptional")
    p1[#p1 + 1] = item("seal48", { id = 272060, name = "Relentless Raider's Seal", slot = "Trinket", optional = true,
        level = 48, untilLevel = 58, rep = { "di", 5 }, vendor = V.di,
        stats = "+10 Stamina, +4 all resistances.",
        why = "Filler trinket if you still have an empty slot before the Insignia and Talisman." })
    p1[#p1 + 1] = item("potion", { id = 18839, name = "Combat Healing Potion", slot = "Consumable", optional = true,
        level = 35, rank = 5, vendor = side.officer,
        stats = "Restores 875-1,125 health (+25% since Dec 1). 10 silver each.",
        why = "Cheap battleground-only healing potion once you are Rank 5." })

    -- ---------------------------------------------------------------- 50+
    local p2 = {
        rank(7, "The ceiling until level 60. Rank points only come from Warsong Gulch, Arathi Basin and Darkspear Islands - not Alterac Valley."),
        item("standard", { id = side.standard[1], name = side.standard[2], slot = "Usable",
            rank = 7, vendor = side.officer,
            stats = "+15% maximum health to your party within 45 yards for 2 min. Battlegrounds only, 10 min cooldown. 5 gold.",
            why = "Plant it at a flag room or a node fight." }),
        { key = "avmarks", kind = "marks", marks = { av = 15 }, name = "Bank 15 Alterac Valley marks",
          why = "The Premier helm costs 15 AV marks at 55. Alterac Valley is also your honor farm once rank points are capped." },
        { key = "frostwolf", kind = "rep", rep = { "av", 6 }, name = "Frostwolf Clan: Honored",
          why = "Alterac Valley's reputation. Honored opens the first rewards at 55; Exalted has Don Julio's Band and the epic weapons." },
    }
    extras(p2, "mid")
    p2[#p2 + 1] = { key = "greathonor", kind = "todo", optional = true, hordeOnly = true, name = "For Great Honor (3 WSG + 3 AB + 3 AV marks)",
        short = "From level 51", quests = { 8367, 8388 },
        why = "Horde Warbringer. Repeatable: reputation with all three battleground factions at once. Use it only for marks above your bank." }
    p2[#p2 + 1] = item("herald", { id = 272450, name = "Stone Guard's Herald", slot = "Tabard", optional = true, hordeOnly = true,
        rank = 6, vendor = V.officer, stats = "Cosmetic tabard, 4 gold.", why = "Rank 6 trophy. Purely looks." })

    -- ---------------------------------------------------------------- 55
    local p3, p4set = {}, {}
    local blueIDs, epicIDs = {}, {}
    local cloak = pick(kit.cloak, role) or { kind = "cloak", why = "Cheapest upgrade at 55: +8 to every stat. The Cape (armor + Stamina) is the tank and flag-carrier version." }
    do
        local kind = CLOAK[cloak.kind] and cloak.kind or "cloak"
        p3[#p3 + 1] = item("cape", {
            id = side[kind], name = CLOAK[kind].name, stats = CLOAK[kind].stats, slot = "Back",
            level = 55, rank = 3, honor = 4500, marks = { ab = 10 }, vendor = side.officer,
            why = cloak.why, optional = cloak.optional,
        })
        blueIDs[#blueIDs + 1] = side[kind]
        epicIDs[#epicIDs + 1] = side[kind]
    end
    if set then
        local order = pick(set.order, role) or DEFAULT_ORDER
        local whys = pick(set.why, role) or {}
        for n, slot in ipairs(order) do
            local piece, cost, info = resolve(set.pieces[slot]), D.slotCost[slot], SLOT[slot]
            local bonus = set.rareBonus and set.rareBonus[n]
            p3[#p3 + 1] = item(info.key, {
                id = piece.id, upgrade = piece.epic, name = piece.name or ("Honor set: " .. info.label), autoName = piece.autoName,
                slot = info.label, level = 55, honor = cost.honor, marks = copy(cost.marks), vendor = side.armor, stats = piece.stats,
                why = (whys[slot] or ("Set piece %d of %d."):format(n, #order))
                    .. (bonus and (" With %d pieces: %s."):format(n, bonus) or ""),
                check = (slot == "head" or slot == "shoulder") and SET_DOUBT or nil,
            })
            blueIDs[#blueIDs + 1] = piece.id
        end
        for _, slot in ipairs({ "feet", "hands", "shoulder", "legs", "head", "chest", "wrist", "waist" }) do
            local piece, seal, info = resolve(set.pieces[slot]), D.seal[slot], SLOT[slot]
            if piece and piece.epic then
                p4set[slot] = item("e" .. info.key, {
                    id = piece.epic, name = piece.epicName or ("Epic honor set: " .. info.label), autoName = piece.autoName,
                    slot = info.label, level = 60, rank = seal.rank, honor = seal.honor, needs = info.key, vendor = side.armor,
                    stats = piece.epicStats,
                    why = ("Emboldened Seal: %s, %s honor, applied to your blue piece."):format(info.label, ns.Comma(seal.honor)),
                })
                epicIDs[#epicIDs + 1] = piece.epic
            end
        end
    else
        p3[#p3 + 1] = { key = "classset", kind = "todo", name = "Your class's Premier honor set (8 pieces)",
            short = "At level 55",
            why = side.armor .. ". Warpath has no item list for this class on your faction yet: buy gloves and legs first, then chest, boots, head, shoulders. Per slot: head 9,000 honor + 15 AV marks, chest 9,350 + 15 AB, legs 9,000 + 15 WSG, gloves 7,500 + 10 WSG, boots 7,500 + 10 Darkspear, shoulders 6,350 + 10 AB." }
    end
    extras(p3, "afterSet")
    local neck = pick(kit.neck, role) or {
        stats = "+16 Stamina, +7 Spirit.",
        why = "Stamina neck for battlegrounds. Last in line: the set pieces give far more per honor." }
    p3[#p3 + 1] = item("neck", {
        id = side.neck[1], name = side.neck[2], slot = "Neck", optional = neck.optional ~= false,
        level = 55, rank = 4, honor = 7500, marks = { di = 10 }, vendor = side.officer,
        stats = neck.stats, why = neck.why,
    })
    p3[#p3 + 1] = item("talisman58", { id = 20072, name = "Defiler's Talisman", slot = "Trinket",
        level = 58, rep = { "ab", 5 }, vendor = V.ab,
        stats = "+12 Stamina. Use: absorbs 693-847 physical damage (+25%) for 15 sec.",
        why = "Level 58 version of the absorb trinket. A few gold." })
    extras(p3, "lateOptional")
    if set then
        for _, slot in ipairs({ "wrist", "waist" }) do
            local piece, cost, info = resolve(set.pieces[slot]), D.slotCost[slot], SLOT[slot]
            if piece then
                p3[#p3 + 1] = item(info.key, {
                    id = piece.id, upgrade = piece.epic, name = piece.name or ("Honor set: " .. info.label), autoName = piece.autoName,
                    slot = info.label, optional = true,
                    level = 55, honor = cost.honor, marks = copy(cost.marks), vendor = side.armor, stats = piece.stats,
                    why = "No set bonus on this slot. Buy it only if you want the epic version at Rank 8, or have nothing better.",
                })
                blueIDs[#blueIDs + 1] = piece.id
            end
        end
    end

    -- ---------------------------------------------------------------- 60
    local p4 = {
        { key = "fieldofhonor", kind = "todo", name = "Field of Honor weekly quests - do the whole backlog",
          short = "First thing at 60",
          why = "Wizzik Dustfizz, Gadgetzan (Tanaris 51.8, 27.2). 500+ rank points and 300 honor per week, and every missed week since November is still available, in order. That backlog alone is worth more than two ranks." },
    }
    local function seals(rankNumber, why, slots)
        p4[#p4 + 1] = rank(rankNumber, why)
        for _, slot in ipairs(slots) do
            if p4set[slot] then p4[#p4 + 1] = p4set[slot] end
        end
    end
    seals(9, "Rank 8 (bracer and belt seals) is on the way; the first set seal is here.", { "feet" })
    seals(10, "Glove seal.", { "hands" })
    extras(p4, "sixty")
    seals(12, "Rank 11 on the way unlocks the epic PvP mounts.", { "shoulder", "legs" })
    seals(13, "Head and chest seals" .. (set and set.epicBonus and (". Epic set bonuses: " .. set.epicBonus) or "") .. ".", { "head", "chest" })
    p4[#p4 + 1] = rank(14, "24,750 rank points in the season: about 250 wins without the weekly quests. The weekly cap first allowed it around the Jan 5 reset.")
    local weapons = horde and pick(kit.weapons, role)
    for n, weapon in ipairs(weapons or {}) do
        local step = copy(weapon)
        step.level, step.rank, step.vendor = 60, 14, side.weapons
        p4[#p4 + 1] = item(step.key or ("weapon" .. n), step)
        epicIDs[#epicIDs + 1] = step.id
    end
    if not weapons then
        p4[#p4 + 1] = { key = "weapons", kind = "todo", name = "Rank 14 weapons", short = "At Rank 14",
            why = side.weapons .. ". One-handers and ranged 12,000 honor + 10 Darkspear marks; two-handers 22,500 + 20 AV marks; shields and off-hands 10,500 + 10 Darkspear marks." }
    end
    for _, slot in ipairs({ "wrist", "waist" }) do
        if p4set[slot] then
            p4set[slot].optional = true
            p4[#p4 + 1] = p4set[slot]
        end
    end
    p4[#p4 + 1] = item("kodo", { id = 18247, name = "Black War Kodo", slot = "Mount", optional = true, hordeOnly = true,
        level = 40, rank = 11, vendor = V.mounts,
        stats = "Epic mount, 100 gold. Wolf, raptor and skeletal horse versions cost the same.", why = "Rank 11 trophy." })
    extras(p4, "sixtyOptional")

    local phases = {
        { title = "LEVEL 40-49 (40-49 bracket)", minLevel = 40, steps = p1,
          blurb = "Rank is capped at 5 until level 50. Honor caps at 25,000, marks at 30 each - nothing is lost by leveling." },
        { title = "LEVEL 50-54 (50-59 bracket)", minLevel = 50, steps = p2,
          blurb = "Rank cap lifts to 7. Alterac Valley opens at 51: honor, AV marks and reputation, but NO rank points (bugged since Nov 13)." },
        { title = "LEVEL 55 - the honor set opens", minLevel = 55, steps = p3,
          blurb = (set and (set.name .. " (blue, item level 60)") or "The blue Premier set")
              .. " needs no rank. Buy in this order; a banked 25,000 honor covers the first pieces." },
        { title = "LEVEL 60 - Ranks 8 to 14, epic upgrades", minLevel = 60, steps = p4,
          blurb = "Each epic = your blue piece + an Emboldened Seal (honor only) at the listed rank. The season cap is past Rank 12, so only play time limits you." },
    }

    -- Per-role wording for shared steps.
    local text = kit.text and (kit.text[role] or kit.text.default)
    for _, phase in ipairs(phases) do
        for _, step in ipairs(phase.steps) do
            if text and text[step.key] then step.why = text[step.key] end
        end
    end

    -- Alliance: the honor vendor's items mirror the Horde's, but the
    -- reputation vendors, their gear and the mark quests do not - drop
    -- every step that depends on a Horde reputation or NPC.
    if not horde then
        for _, phase in ipairs(phases) do
            local kept = {}
            for _, step in ipairs(phase.steps) do
                if not (step.rep or step.hordeOnly) then kept[#kept + 1] = step end
            end
            phase.steps = kept
        end
        table.insert(phases[1].steps, 1, { key = "alliance", kind = "todo", optional = true,
            name = "Alliance: honor-vendor route only", short = "Read me",
            why = "Warpath was written on the Horde side. On an Alliance character it shows the honor-vendor route (trinket, cloak, neck, your class set and its epic upgrades) with Alliance item IDs that are less checked than the Horde ones - opening the vendor corrects them. Reputation gear, the weekly reputation section and vendor map pins are Horde-only for now." })
    end

    local early = {}
    for _, step in ipairs(phases[1].steps) do
        if step.kind == "item" and step.id
            and step.slot ~= "Trinket" and step.slot ~= "Ring" and step.slot ~= "Neck" and step.slot ~= "Consumable" then
            early[#early + 1] = step.id
        end
    end
    D.phases = phases
    D.sets = {
        { label = "Try on: blue set", ids = blueIDs },
        { label = "Try on: epic set", ids = epicIDs },
        { label = "Try on: level 48", ids = early },
    }
    return phases
end
