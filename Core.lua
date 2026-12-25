local addonName, ns = ...

-- =====================================================================
-- Warpath :: Core
-- A personal PvP rank + gear route for one character (Horde Skyborne
-- Protection Warrior). The route itself lives in Data.lua; this file
-- reads the live character (rank, honor, marks, reputation, bags),
-- scores every step against it, and learns real item IDs / prices from
-- the PvP vendors whenever one is opened.
--   /wp            toggle the window
--   /wp help       all commands
-- =====================================================================

ns.name = addonName
local D = ns.data

local DEFAULTS = {
    shown = false,
    scale = 1,
    greet = true,   -- one "next step" line at login
}

function ns:Print(msg)
    print("|cffff7d0aWarpath|r: " .. tostring(msg))
end

-- Forever hands out "secret" values in combat; arithmetic on them errors.
function ns.IsSecret(v)
    return issecretvalue ~= nil and issecretvalue(v) or false
end

local function num(v)
    if v == nil or ns.IsSecret(v) then return nil end
    return tonumber(v)
end

function ns.Comma(n)
    local s = tostring(math.floor(n + 0.5))
    local out, k = s, 0
    repeat out, k = out:gsub("^(-?%d+)(%d%d%d)", "%1,%2") until k == 0
    return out
end

-- ---------------------------------------------------------------------
-- Indexes over the route
-- ---------------------------------------------------------------------
local byID, byName, byKey, markByID = {}, {}, {}, {}

local function index()
    wipe(byID); wipe(byName); wipe(byKey)
    for _, phase in ipairs(D.phases) do
        for _, step in ipairs(phase.steps) do
            step.phase = phase
            byKey[step.key] = step
            if step.kind == "item" then
                if step.id then byID[step.id] = step end
                -- Several level versions share one name (Defiler's Talisman 48/58).
                local name = step.name:lower()
                byName[name] = byName[name] or {}
                table.insert(byName[name], step)
            end
        end
    end
    for key, mark in pairs(D.marks) do markByID[mark.id] = key end
end
ns.byKey = byKey

-- A vendor row matches a route step by ID, else by name (+ required level
-- when the name is shared between level versions).
local function stepForMerchantItem(id, name)
    if id and byID[id] then return byID[id] end
    local list = type(name) == "string" and not ns.IsSecret(name) and byName[name:lower()]
    if not list then return end
    if #list == 1 then return list[1] end
    local minLevel = id and select(5, C_Item.GetItemInfo(id))
    for _, step in ipairs(list) do
        if step.level == minLevel then return step end
    end
end

-- Vendor-learned facts beat the researched ones (IDs, honor, marks).
local function applyLearned()
    for key, rec in pairs(ns.db.learned) do
        local step = byKey[key]
        if step then
            if rec.id then step.id = rec.id end
            if rec.honor then step.honor = rec.honor end
            if rec.marks and next(rec.marks) then step.marks = rec.marks end
            step.verified = true
        end
    end
    index()
end

-- ---------------------------------------------------------------------
-- Live character state
-- ---------------------------------------------------------------------
ns.state = { level = 1, rank = 0, rankInto = 0, marks = {}, rep = {} }

local function currencyQuantity(id)
    if not (C_CurrencyInfo and C_CurrencyInfo.GetCurrencyInfo) then return end
    local ok, info = pcall(C_CurrencyInfo.GetCurrencyInfo, id)
    if ok and type(info) == "table" and info.name and info.name ~= "" then
        return num(info.quantity), info.name
    end
end

local function itemCount(id)
    local ok, n = pcall(C_Item.GetItemCount, id, true)   -- true: include the bank
    return ok and num(n) or 0
end

local function readRank(S)
    local MF = C_MajorFactions
    if not (MF and MF.GetMajorFactionProgressionInfo) then return end
    local ok, info = pcall(MF.GetMajorFactionProgressionInfo, D.RANK_FACTION)
    if not ok or type(info) ~= "table" then return end
    local rank = num(info.renownLevel)
    if not rank then return end
    S.rank = rank
    S.rankInto = num(info.renownReputationEarned) or 0
    S.rankNeed = num(info.renownLevelThreshold)
    S.weekCap = num(info.currentWeekProgressiveMaxLevel)
    S.rankKnown = true
end

-- Honor is a currency whose ID Blizzard's UI never names. Trust, in order:
-- the ID seen at a PvP vendor, the player's own currency list, then the
-- two candidate constants (only when they actually hold something).
local function readHonor(S)
    local q = ns.db.honorCurrency and currencyQuantity(ns.db.honorCurrency)
    if q then S.honor = q; return end

    local CI = C_CurrencyInfo
    if CI and CI.GetCurrencyListSize and CI.GetCurrencyListInfo then
        local okSize, size = pcall(CI.GetCurrencyListSize)
        for i = 1, (okSize and num(size)) or 0 do
            local ok, info = pcall(CI.GetCurrencyListInfo, i)
            if ok and type(info) == "table" and not info.isHeader and type(info.name) == "string"
                and not ns.IsSecret(info.name) and info.name:lower():find("honor") then
                local qty = num(info.quantity)
                if qty then S.honor = qty; return end
            end
        end
    end

    for _, id in ipairs(D.HONOR_CANDIDATES) do
        local qty, name = currencyQuantity(id)
        if qty and not ns.IsSecret(name) and name:lower():find("honor") then S.honor = qty; return end
    end
    S.honor = ns.db.manualHonor   -- nil = unknown
end

local function readReputation(factionID)
    if C_Reputation and C_Reputation.GetFactionDataByID then
        local ok, d = pcall(C_Reputation.GetFactionDataByID, factionID)
        if ok and type(d) == "table" then
            return num(d.reaction), num(d.currentStanding), num(d.nextReactionThreshold)
        end
    end
    if GetFactionInfoByID then
        local ok, _, _, standing, _, top, value = pcall(GetFactionInfoByID, factionID)
        if ok then return num(standing), num(value), num(top) end
    end
end

function ns:ReadState()
    local S = self.state
    S.level = UnitLevel("player") or S.level
    readRank(S)
    readHonor(S)
    for key, mark in pairs(D.marks) do
        local learned = ns.db.markCurrency and ns.db.markCurrency[key]
        S.marks[key] = (learned and currencyQuantity(learned)) or itemCount(mark.id)
    end
    for key, rep in pairs(D.reps) do
        local standing, value, top = readReputation(rep.faction)
        S.rep[key] = { standing = standing, value = value, top = top }
    end
    S.rankTotal = (D.ranks[S.rank] and D.ranks[S.rank].total or 0) + (S.rankInto or 0)
    S.levelCap = D.LevelRankCap(S.level)
end

-- ---------------------------------------------------------------------
-- Scoring a step against the character
--   status: done | ready | blocked | later | out
-- ---------------------------------------------------------------------
local GAME_RP = 62.5   -- 100 win / 25 loss at a 50% win rate

function ns:Evaluate(step)
    local S = self.state
    local need = {}
    local r = { need = need }

    if ns.db.done[step.key] then
        r.status, r.text = "done", "Done (you marked it)"
        return r
    end

    local kind = step.kind
    if kind == "item" then
        if (step.id and itemCount(step.id) > 0) or (step.upgrade and itemCount(step.upgrade) > 0) then
            r.status, r.text = "done", "Owned"
            return r
        end
        if step.untilLevel and S.level >= step.untilLevel then
            r.status, r.text = "out", "Outleveled - skip"
            return r
        end
        local blue = step.needs and byKey[step.needs]
        if blue and blue.id and itemCount(blue.id) == 0 then need[#need + 1] = blue.name .. " first" end
        if step.level and S.level < step.level then need[#need + 1] = "level " .. step.level end
        if step.rank and S.rank < step.rank then need[#need + 1] = "Rank " .. step.rank end
        if step.rep then
            local have = S.rep[step.rep[1]] and S.rep[step.rep[1]].standing or 0
            if have < step.rep[2] then
                need[#need + 1] = D.reps[step.rep[1]].short .. " " .. D.STANDING[step.rep[2]]
            end
        end
        if step.honor and S.honor and S.honor < step.honor then
            need[#need + 1] = ns.Comma(step.honor - S.honor) .. " more honor"
        end
        for key, count in pairs(step.marks or {}) do
            local have = S.marks[key] or 0
            if have < count then
                need[#need + 1] = ("%d more %s marks"):format(count - have, D.marks[key].short)
            end
        end
    elseif kind == "rank" then
        if S.rank >= step.rank then r.status, r.text = "done", "Reached"; return r end
        local missing = D.ranks[step.rank].total - (S.rankTotal or 0)
        need[#need + 1] = ("%s RP (~%d games)"):format(ns.Comma(missing), math.ceil(missing / GAME_RP))
        if S.levelCap < step.rank then need[#need + 1] = "level " .. D.LevelForRank(step.rank) end
    elseif kind == "bank" then
        if S.honor and S.honor >= step.honor then r.status, r.text = "done", "Banked"; return r end
        need[#need + 1] = S.honor and (ns.Comma(step.honor - S.honor) .. " more honor") or "honor unknown - open a PvP vendor"
    elseif kind == "marks" then
        local short = true
        for key, count in pairs(step.marks) do
            local have = S.marks[key] or 0
            if have < count then
                short = false
                need[#need + 1] = ("%s %d/%d"):format(D.marks[key].short, have, count)
            end
        end
        if short then r.status, r.text = "done", "Banked"; return r end
    elseif kind == "rep" then
        local rep = S.rep[step.rep[1]] or {}
        if (rep.standing or 0) >= step.rep[2] then r.status, r.text = "done", "Reached"; return r end
        local progress = (rep.value and rep.top) and (" (%s/%s)"):format(ns.Comma(rep.value), ns.Comma(rep.top)) or ""
        need[#need + 1] = D.reps[step.rep[1]].short .. " " .. D.STANDING[step.rep[2]] .. progress
    elseif kind == "todo" then
        if S.level < step.phase.minLevel then
            r.status, r.text = "later", "At level " .. step.phase.minLevel
            return r
        end
        r.status, r.text = "blocked", step.short or "Do this"
        for _, questID in ipairs(step.quests or {}) do
            local ok, complete = pcall(C_QuestLog.IsComplete, questID)
            if ok and complete then
                r.status, r.text, r.urgent = "ready", "TURN IN NOW", true
            end
        end
        return r
    end

    if S.level < step.phase.minLevel then
        r.status = "later"
    elseif #need == 0 then
        r.status = "ready"
        r.text = kind == "item" and (S.honor == nil and step.honor and "BUY NOW (check honor)" or "BUY NOW") or "Ready"
        return r
    else
        r.status = "blocked"
    end
    r.text = "Need " .. table.concat(need, ", ")
    return r
end

-- What to do now: anything on the route you can act on this minute, else
-- the first unfinished step your level allows.
function ns:NextStep()
    local S = self.state
    local firstStep, firstResult
    -- Newest phase first: at 55 the honor set outranks leftover level-48 gear.
    for p = #D.phases, 1, -1 do
        local phase = D.phases[p]
        if S.level >= phase.minLevel then
            local phaseStep, phaseResult
            for _, step in ipairs(phase.steps) do
                if not step.optional then
                    local r = self:Evaluate(step)
                    if r.status == "ready" then return step, r end
                    if r.status == "blocked" and not phaseStep and step.kind ~= "todo" then
                        phaseStep, phaseResult = step, r
                    end
                end
            end
            if not firstStep then firstStep, firstResult = phaseStep, phaseResult end
        end
    end
    return firstStep, firstResult
end

-- ---------------------------------------------------------------------
-- Vendor learning: real IDs and prices for anything on the route
-- ---------------------------------------------------------------------
function ns:ScanMerchant()
    if not (C_MerchantFrame and C_MerchantFrame.GetItemInfo and GetMerchantNumItems) then return end
    local learned, changed = 0, {}
    for i = 1, GetMerchantNumItems() or 0 do
        local info = C_MerchantFrame.GetItemInfo(i)
        local id = GetMerchantItemID and GetMerchantItemID(i)
        local name = info and info.name
        local step = stepForMerchantItem(id, name)
        if step then
            local rec = { id = id, marks = {} }
            for c = 1, (GetMerchantItemCostInfo(i) or 0) do
                local _, value, link, currencyName = GetMerchantItemCostItem(i, c)
                if type(link) == "string" then
                    local currencyID = tonumber(link:match("currency:(%d+)"))
                    local costItem = tonumber(link:match("item:(%d+)"))
                    if currencyID and currencyName and currencyName:lower():find("honor") then
                        rec.honor = value
                        ns.db.honorCurrency = currencyID
                    elseif costItem and markByID[costItem] then
                        rec.marks[markByID[costItem]] = value
                    elseif currencyID and currencyName then
                        -- Marks turned out to be currencies: remember which.
                        for key, mark in pairs(D.marks) do
                            if currencyName:lower():find(mark.match) then
                                rec.marks[key] = value
                                ns.db.markCurrency = ns.db.markCurrency or {}
                                ns.db.markCurrency[key] = currencyID
                            end
                        end
                    end
                end
            end
            if rec.honor and step.honor and rec.honor ~= step.honor then
                changed[#changed + 1] = ("%s: %s honor (guide said %s)"):format(step.name, ns.Comma(rec.honor), ns.Comma(step.honor))
            end
            ns.db.learned[step.key] = rec
            learned = learned + 1
        end
    end
    if learned == 0 then return end
    applyLearned()
    if not self.scanAnnounced then
        self.scanAnnounced = true
        self:Print(("checked %d route items against this vendor - IDs and prices are now exact."):format(learned))
        for _, line in ipairs(changed) do self:Print("  price corrected - " .. line) end
    end
    self:Refresh()
end

-- ---------------------------------------------------------------------
-- Refresh plumbing
-- ---------------------------------------------------------------------
local pending = false

function ns:Refresh()
    if pending then return end
    pending = true
    C_Timer.After(0.3, function()
        pending = false
        if InCombatLockdown() then return end   -- values go secret in combat; PLAYER_REGEN_ENABLED refreshes
        ns:ReadState()
        if ns.ui then ns.ui:Refresh() end
    end)
end

function ns:NextLine()
    local step, r = self:NextStep()
    if not step then return "route complete - nothing left to buy." end
    return ("next: |cffffffff%s|r - %s"):format(step.name, r.text)
end

local frame = CreateFrame("Frame")
local events = {}

function events.ADDON_LOADED(loaded)
    if loaded ~= addonName then return end
    WarpathDB = WarpathDB or {}
    for k, v in pairs(DEFAULTS) do
        if WarpathDB[k] == nil then WarpathDB[k] = v end
    end
    WarpathDB.done = WarpathDB.done or {}
    WarpathDB.learned = WarpathDB.learned or {}
    ns.db = WarpathDB
    index()
    applyLearned()
    frame:UnregisterEvent("ADDON_LOADED")
end

function events.PLAYER_LOGIN()
    ns:ReadState()
    ns.ui:Create()
    -- Warm the item cache so names, icons and tooltips are instant later.
    for id in pairs(byID) do
        if C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, id) end
    end
    C_Timer.After(6, function()
        ns:ReadState()
        ns.ui:Refresh()
        if ns.db.greet then ns:Print(ns:NextLine() .. "  |cff888888(/wp)|r") end
    end)
end

local function refresh() ns:Refresh() end
events.PLAYER_LEVEL_UP = refresh
events.BAG_UPDATE_DELAYED = refresh
events.CURRENCY_DISPLAY_UPDATE = refresh
events.UPDATE_FACTION = refresh
events.MAJOR_FACTION_RENOWN_LEVEL_CHANGED = refresh
events.PLAYER_PVP_RANK_CHANGED = refresh
events.QUEST_LOG_UPDATE = refresh
events.PLAYER_REGEN_ENABLED = refresh
events.GET_ITEM_INFO_RECEIVED = function(id) if byID[id] then ns:Refresh() end end
events.MERCHANT_SHOW = function() ns.scanAnnounced = false; C_Timer.After(0.5, function() ns:ScanMerchant() end) end
events.MERCHANT_UPDATE = function() ns:ScanMerchant() end

frame:SetScript("OnEvent", function(_, event, ...)
    local ok, err = pcall(events[event], ...)
    if not ok then ns:Print("|cffff5555" .. event .. " failed:|r " .. tostring(err)) end
end)
for event in pairs(events) do
    pcall(frame.RegisterEvent, frame, event)   -- skip names this client lacks
end

-- ---------------------------------------------------------------------
-- Slash commands
-- ---------------------------------------------------------------------
local commands = {}

commands[""] = function() ns.ui:Toggle() end
commands.next = function() ns:ReadState(); ns:Print(ns:NextLine()) end
commands.honor = function(v)
    ns.db.manualHonor = tonumber(v)
    ns:Print(ns.db.manualHonor and ("honor set by hand to " .. ns.Comma(ns.db.manualHonor) .. " (used only when the game won't tell me)") or "manual honor cleared")
    ns:Refresh()
end
commands.scale = function(v)
    local n = tonumber(v)
    if n and n >= 0.6 and n <= 1.6 then ns.db.scale = n; ns.ui:ApplySettings() else ns:Print("scale must be 0.6-1.6") end
end
commands.greet = function()
    ns.db.greet = not ns.db.greet
    ns:Print("login reminder " .. (ns.db.greet and "on" or "off"))
end
commands.reset = function()
    wipe(ns.db.done)
    ns.db.point = nil
    ns.ui:ApplySettings()
    ns:Refresh()
    ns:Print("check-marks cleared, window re-centred")
end
commands.vendors = function()
    for _, v in ipairs(D.vendors) do
        ns:Print(("|cffffffff%s|r - %s, %s %.1f, %.1f"):format(v.name, v.sells, v.zone, v.x, v.y))
    end
end
commands.status = function()
    ns:ReadState()
    local S = ns.state
    ns:Print(("level %d, rank %d (%s RP total, level cap rank %d, week cap %s), honor %s"):format(
        S.level, S.rank, ns.Comma(S.rankTotal or 0), S.levelCap, tostring(S.weekCap or "?"),
        S.honor and ns.Comma(S.honor) or "unknown"))
    ns:Print(("marks: WSG %d, AB %d, DI %d, AV %d; honor currency id %s; rank API %s"):format(
        S.marks.wsg or 0, S.marks.ab or 0, S.marks.di or 0, S.marks.av or 0,
        tostring(ns.db.honorCurrency or "not learned"), S.rankKnown and "ok" or "NOT readable"))
end
commands.help = function()
    ns:Print("commands: |cffff7d0a/wp|r toggle - next - vendors - status - honor N - scale N - greet - reset")
    ns:Print("rows: hover = tooltip, click = try on, shift-click = link in chat, right-click = mark done")
end

SLASH_WARPATH1 = "/wp"
SLASH_WARPATH2 = "/warpath"
SlashCmdList.WARPATH = function(input)
    local cmd, rest = (input or ""):lower():match("^(%S*)%s*(.*)$")
    local fn = commands[cmd] or commands.help
    fn(rest)
end

-- Addon compartment (minimap dropdown) entry, named in the TOC.
function Warpath_OnCompartmentClick()
    ns.ui:Toggle()
end
