local addonName, ns = ...

-- =====================================================================
-- Warpath :: Core
-- A PvP rank + gear route for the character you are on. The route is
-- built from the class kit and the role chosen in Setup (Route.lua,
-- Classes.lua); this file reads the live character (rank, honor, marks,
-- reputation, bags), scores every step against it, and learns real item
-- IDs / prices from the PvP vendors whenever one is opened.
--   /wp            toggle the window
--   /wp help       all commands
-- =====================================================================

ns.name = addonName
local D = ns.data

local DEFAULTS = {
    shown = false,
    scale = 1,
    alpha = 0.92,   -- window background opacity
    greet = true,   -- one "next step" line at login
}

function ns:Print(msg)
    print("|cffffd14dWarpath|r: " .. tostring(msg))
end

-- Forever hands out "secret" values in combat; arithmetic on them errors.
function ns.IsSecret(v)
    return issecretvalue ~= nil and issecretvalue(v) or false
end

local GAME_RP = 62.5   -- 100 win / 25 loss at a 50% win rate, until real matches are logged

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
-- Profile: who the guide is for. Class, race and faction are read from
-- the character; the role (spec) is the player's choice on the Setup tab.
-- ---------------------------------------------------------------------
ns.profile = { faction = "Horde", class = "GENERIC", role = "melee", bg = "melee" }

function ns:ResolveProfile()
    local p = self.profile
    local className, classToken = UnitClass("player")
    local raceName, raceFile = UnitRace("player")
    p.class = classToken or p.class
    p.className = className or p.className or "?"
    p.raceName = raceName or p.raceName or "?"
    p.race = ((raceFile or "") .. " " .. (raceName or "")):lower()
    p.faction = UnitFactionGroup("player") or p.faction
    D.reps = D.repsBySide[p.faction] or D.repsBySide.Horde
    p.kit = D.classes[p.class] or D.classes.GENERIC
    p.hasKit = D.classes[p.class] ~= nil
    -- The saved role must belong to this class's kit; otherwise take its first.
    local saved = ns.db and ns.db.role
    p.roleInfo = p.kit.roles[1]
    for _, info in ipairs(p.kit.roles) do
        if info.key == saved then p.roleInfo = info end
    end
    p.role, p.bg = p.roleInfo.key, p.roleInfo.bg
    return p
end

function ns:HasRace(name)
    return self.profile.race ~= nil and self.profile.race:find(name:lower(), 1, true) ~= nil
end

-- Rebuild the route for the current profile (login, or a role change).
function ns:BuildRoute()
    local ok, err = pcall(function()
        D.Build(ns:ResolveProfile())
        index()
        applyLearned()
    end)
    if not ok then self:Print("|cffff5555could not build the route:|r " .. tostring(err)) end
end

function ns:SetRole(key)
    ns.db.role = key
    ns.db.setupDone = true
    self:BuildRoute()
    for id in pairs(byID) do
        if C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, id) end
    end
    self:ReadState()
    if self.ui then self.ui:Refresh() end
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
    -- Reputations with a guide of their own (Data_Rep.lua) that are not battleground factions.
    for key, guide in pairs(D.repGuides or {}) do
        if not D.reps[key] and guide.faction then
            local f = guide.faction
            local standing, value, top = readReputation(type(f) == "table" and (f[ns.profile.faction] or f.Horde) or f)
            S.rep[key] = { standing = standing, value = value, top = top }
        end
    end
    S.rankTotal = (D.ranks[S.rank] and D.ranks[S.rank].total or 0) + (S.rankInto or 0)
    S.levelCap = D.LevelRankCap(S.level)
    local DT = C_DateAndTime
    local okReset, left = pcall(function() return DT and DT.GetSecondsUntilWeeklyReset and DT.GetSecondsUntilWeeklyReset() end)
    S.resetIn = okReset and num(left) or nil
    self:TrackWeek()
end

-- ---------------------------------------------------------------------
-- Weekly ledger: what was EARNED this reset week (spending is ignored),
-- plus per-match averages so "room left" can be turned into games.
-- ---------------------------------------------------------------------
local function newWeek(key)
    return { key = key, rp = 0, honor = 0, games = 0, wins = 0, marks = {} }
end

function ns:TrackWeek()
    local S, db = self.state, ns.db
    -- The hour of the next weekly reset identifies the week.
    local key = S.resetIn and math.floor((time() + S.resetIn) / 3600 + 0.5) or (db.week and db.week.key) or 0
    if not db.week or math.abs(db.week.key - key) > 2 then
        if db.week then
            table.insert(db.history, 1, db.week)
            db.history[9] = nil
        end
        db.week = newWeek(key)
    end
    local week, last = db.week, db.last or {}
    local now = { rp = S.rankKnown and S.rankTotal or last.rp, honor = S.honor or last.honor, marks = {} }
    if last.rp and now.rp and now.rp > last.rp then week.rp = week.rp + (now.rp - last.rp) end
    if last.honor and now.honor and now.honor > last.honor then week.honor = week.honor + (now.honor - last.honor) end
    for mark, have in pairs(S.marks) do
        now.marks[mark] = have
        local before = last.marks and last.marks[mark]
        if before and have > before then week.marks[mark] = (week.marks[mark] or 0) + (have - before) end
    end
    db.last = now
end

-- Called when the loading screen ends: entering a battleground opens a
-- match record, leaving one closes it and feeds the averages.
function ns:TrackMatch()
    local _, kind = IsInInstance()
    if kind == "pvp" then
        if not self.match then
            self:ReadState()
            local S, key = self.state, nil
            local name = GetInstanceInfo and GetInstanceInfo()
            for _, bg in ipairs(D.bgs) do
                if name == bg.name then key = bg.key end
            end
            ns.currentBG = key
            if key then ns.bgui:LearnCurrentMap(key) end
            self.match = { bg = key, t = time(), rp = S.rankTotal, honor = S.honor, marks = key and S.marks[key],
                           rep = key and S.rep[key] and S.rep[key].value }
        end
    elseif self.match then
        local match = self.match
        self.match, ns.currentBG = nil, nil
        C_Timer.After(4, function()
            if InCombatLockdown() then return end
            ns:ReadState()
            local S, st, week = ns.state, ns.db.stats, ns.db.week
            local rp = math.max(0, (S.rankTotal or 0) - (match.rp or S.rankTotal or 0))
            local honor = (S.honor and match.honor) and math.max(0, S.honor - match.honor) or match.scoreHonor or 0
            local marks = (match.bg and match.marks) and ((S.marks[match.bg] or 0) - match.marks) or 0
            -- Reputation the match itself paid (turn-ins happen outside it): feeds the Rep tab's plan.
            local repNow = match.bg and S.rep[match.bg] and S.rep[match.bg].value
            local rep = (match.rep and repNow) and math.max(0, repNow - match.rep) or nil
            local win = match.win
            if win == nil then win = rp >= 100 or marks >= 3 end   -- the scoreboard never said: infer from the payout
            st.games, st.rp, st.honor = st.games + 1, st.rp + rp, st.honor + honor
            week.games = week.games + 1
            if win then week.wins = week.wins + 1 end
            table.insert(ns.db.matches, {
                bg = match.bg, t = match.t, win = win, rp = rp, honor = honor, rep = rep,
                dur = match.dur or (time() - match.t),
                kb = match.kb, deaths = match.deaths, hk = match.hk,
            })
            if #ns.db.matches > 400 then table.remove(ns.db.matches, 1) end
            if ns.ui then ns.ui:Refresh() end
        end)
    end
end

-- PVP_MATCH_COMPLETE: the scoreboard is up - read the result and my own row.
function ns:MatchComplete()
    local match = self.match
    if not (match and C_PvP) then return end
    local okWinner, winner = pcall(C_PvP.GetActiveMatchWinner)
    winner = okWinner and num(winner) or nil
    if winner then match.win = winner == (UnitFactionGroup("player") == "Alliance" and 1 or 0) end
    local okTime, seconds = pcall(C_PvP.GetActiveMatchDuration)
    seconds = okTime and num(seconds) or nil
    if seconds and seconds > 0 then match.dur = seconds end
    local okScore, score = pcall(C_PvP.GetScoreInfoByPlayerGuid, UnitGUID("player"))
    if okScore and type(score) == "table" then
        match.kb, match.deaths, match.hk = num(score.killingBlows), num(score.deaths), num(score.honorableKills)
        match.scoreHonor = num(score.honorGained)
    end
end

-- Everything measured against its ceiling.
function ns:Caps()
    local S, st = self.state, ns.db.stats
    local c = {}
    local levelCap, weekCap = S.levelCap or 14, S.weekCap or 14
    c.capRank = math.min(levelCap, weekCap)
    c.limit = levelCap <= weekCap and "level" or "season"
    c.rpCap = D.ranks[c.capRank] and D.ranks[c.capRank].total or 0
    c.rpRoom = math.max(0, c.rpCap - (S.rankTotal or 0))
    c.honorRoom = S.honor and math.max(0, D.HONOR_CAP - S.honor) or nil
    c.avgHonor = (st.games > 0 and st.honor > 0) and st.honor / st.games or nil
    c.avgRP = (st.games >= 3 and st.rp > 0) and st.rp / st.games or GAME_RP
    return c
end

-- The next route item a battleground reputation unlocks (lowest standing first).
function ns:RepGoal(key)
    local have = self.state.rep[key] and self.state.rep[key].standing or 4
    local best
    for _, phase in ipairs(D.phases) do
        for _, step in ipairs(phase.steps) do
            if step.rep and step.rep[1] == key and step.rep[2] > have and (not best or step.rep[2] < best.rep[2]) then
                local status = self:Evaluate(step).status
                if status ~= "done" and status ~= "out" then best = step end
            end
        end
    end
    return best
end

-- Marks the unbought, non-optional part of the route still costs.
function ns:MarksNeeded(key)
    local total, parts = 0, {}
    for _, phase in ipairs(D.phases) do
        for _, step in ipairs(phase.steps) do
            local count = step.kind == "item" and not step.optional and step.marks and step.marks[key]
            if count and self:Evaluate(step).status ~= "done" then
                total = total + count
                parts[#parts + 1] = ("%s %d"):format(step.slot:lower(), count)
            end
        end
    end
    return total, table.concat(parts, ", ")
end

-- Which battleground is worth the next queue, and why.
function ns:BestQueue()
    local S, caps = self.state, self:Caps()
    local best, bestScore, bestWhy
    for _, key in ipairs({ "ab", "di", "wsg", "av" }) do
        if key ~= "av" or S.level >= 51 then
            local why, score = {}, 0
            local have = S.marks[key] or 0
            if have <= D.MARK_CAP - 3 then
                score = score + 2
                why[#why + 1] = ("marks %d/%d"):format(have, D.MARK_CAP)
            else
                why[#why + 1] = ("marks FULL %d/%d - turn in 3 first"):format(have, D.MARK_CAP)
            end
            local goal = self:RepGoal(key)
            if goal and not goal.optional then
                score = score + 2
                why[#why + 1] = ("%s for %s"):format(D.STANDING[goal.rep[2]], goal.name)
            end
            if key ~= "av" and caps.rpRoom > 0 then score = score + 1 end
            if key == "di" and goal then score = score + 0.5 end   -- 150 reputation per turn-in
            if not best or score > bestScore then best, bestScore, bestWhy = key, score, table.concat(why, "; ") end
        end
    end
    return best, bestWhy
end

-- ---------------------------------------------------------------------
-- Scoring a step against the character
--   status: done | ready | blocked | later | out
-- ---------------------------------------------------------------------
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
        if not id and GetMerchantItemLink then
            local link = GetMerchantItemLink(i)
            id = type(link) == "string" and tonumber(link:match("item:(%d+)")) or nil
        end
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

-- Baganator's currency bar (bottom of the bag window) can show items as well
-- as currencies: it keeps a per-character list of { currencyID = } and
-- { itemID = } entries. Add each battleground mark the first time it is
-- owned. Only once per mark, so untracking one in Baganator's currency panel
-- (shift-click) sticks; `/wp bagbar` forgets that and adds them again.
function ns:TrackMarksInBagBar()
    local who = Syndicator and Syndicator.API and Syndicator.API.GetCurrentCharacter
        and Syndicator.API.GetCurrentCharacter()
    local store = BAGANATOR_CONFIG and BAGANATOR_CONFIG.CharacterSpecific
        and BAGANATOR_CONFIG.CharacterSpecific.currencies_tracked
    if not who or type(store) ~= "table" then return end
    ns.db.bagBar = ns.db.bagBar or {}
    local list
    for _, key in ipairs(D.markOrder) do
        local id = D.marks[key].id
        if not ns.db.bagBar[id] and itemCount(id) > 0 then
            list = list or CopyTable(store[who] or {})
            local found = false
            for _, entry in ipairs(list) do
                if entry.itemID == id then found = true break end
            end
            if not found then list[#list + 1] = { itemID = id } end
            ns.db.bagBar[id] = true
        end
    end
    if list then store[who] = list end   -- a new table, so Baganator sees a change
    return list ~= nil
end

function ns:Refresh()
    if pending then return end
    pending = true
    C_Timer.After(0.3, function()
        pending = false
        if InCombatLockdown() then return end   -- values go secret in combat; PLAYER_REGEN_ENABLED refreshes
        ns:ReadState()
        ns:TrackMarksInBagBar()
        if ns.ui then ns.ui:Refresh() end
    end)
end

function ns:NextLine()
    local step, r = self:NextStep()
    if not step then return "route complete - nothing left to buy." end
    return ("next: |cffffffff%s|r - %s"):format(step.name, r.text)
end

-- What the route would have you wearing at a given level: per slot, the piece
-- with the highest level requirement you already meet and have not outleveled.
-- Level only - rank, reputation and price are what the route itself is for.
-- Slots the dressing room does not show are left out.
local HIDDEN_SLOT = { Trinket = true, Ring = true, Neck = true, Consumable = true, Usable = true, Mount = true }
local ARMOR_SLOT = { Head = true, Shoulder = true, Chest = true, Hands = true, Legs = true, Feet = true,
    Wrist = true, Waist = true, Back = true, Tabard = true }
-- Every kind of weapon competes for the one place in your hands; shields and
-- held items for the other.
local function wornIn(slot)
    if ARMOR_SLOT[slot] then return slot end
    local low = slot:lower()
    -- Nothing to see in the dressing room, or several slots in one line.
    if low:find("ammo") or low:find("quiver") or low:find("usable") or low:find("consumable") or low:find(" / ") then return nil end
    if low:find("shield") or low:find("off") or low:find("held") then return "offhand" end
    if low:find("ranged") or low:find("bow") or low:find("gun") or low:find("wand") or low:find("relic") or low:find("libram") or low:find("totem") or low:find("idol") then return "ranged" end
    return "weapon"
end
function ns:WearableAt(level)
    local best, order = {}, {}
    for _, phase in ipairs(D.phases) do
        for _, step in ipairs(phase.steps) do
            if step.kind == "item" and step.id and step.slot and not HIDDEN_SLOT[step.slot]
                and (step.level or 0) <= level and not (step.untilLevel and level >= step.untilLevel) then
                local place = wornIn(step.slot)
                local had = place and best[place]
                if place and not had then order[#order + 1] = place end
                if place and (not had or (step.level or 0) >= (had.level or 0)) then best[place] = step end
            end
        end
    end
    local ids = {}
    for _, place in ipairs(order) do ids[#ids + 1] = best[place].id end
    return ids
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
    WarpathDB.history = WarpathDB.history or {}
    WarpathDB.matches = WarpathDB.matches or {}   -- one record per battleground match
    WarpathDB.maps = WarpathDB.maps or {}         -- battleground key -> uiMapID found on this client
    WarpathDB.fixes = WarpathDB.fixes or {}       -- marker positions corrected in game
    WarpathDB.stats = WarpathDB.stats or { games = 0, rp = 0, honor = 0 }
    ns.db = WarpathDB
    ns:BuildRoute()
    frame:UnregisterEvent("ADDON_LOADED")
end

function events.PLAYER_LOGIN()
    ns:BuildRoute()   -- class, race and faction are certain by now
    ns:ReadState()
    ns.ui:Create()
    if not ns.db.setupDone then
        -- First run on this character: open on the Setup tab once.
        C_Timer.After(3, function()
            if InCombatLockdown() then return end
            ns.ui:Show("setup")
            ns:Print("first run on this character - pick your role on the Setup tab (/wp setup).")
        end)
    end
    -- Warm the item cache so names, icons and tooltips are instant later.
    for id in pairs(byID) do
        if C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, id) end
    end
    ns:TrackMarksInBagBar()
    C_Timer.After(6, function()
        ns:ReadState()
        ns:TrackMarksInBagBar()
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
-- "Hide in combat" (Settings): the window steps out for the fight and comes back after.
local hiddenForCombat
events.PLAYER_REGEN_DISABLED = function()
    local f = ns.ui.frame
    if ns.db.combatHide and f and f:IsShown() then
        hiddenForCombat = true
        f:Hide()
        ns.db.shown = true   -- still "open" as far as the next login is concerned
    end
end
events.PLAYER_REGEN_ENABLED = function()
    if hiddenForCombat then
        hiddenForCombat = nil
        if ns.ui.frame then ns.ui.frame:Show() end
    end
    ns:Refresh()
end
events.PLAYER_ENTERING_WORLD = function() ns:TrackMatch() end
events.PVP_MATCH_COMPLETE = function() C_Timer.After(1, function() ns:MatchComplete() end) end
events.UPDATE_BATTLEFIELD_SCORE = function() if ns.match and C_PvP.IsMatchComplete and C_PvP.IsMatchComplete() then ns:MatchComplete() end end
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
commands.bagbar = function()
    ns.db.bagBar = nil
    if ns:TrackMarksInBagBar() then
        ns:Print("marks added to Baganator's currency bar - close and reopen your bags.")
    else
        ns:Print("nothing to add: no marks in your bags, or Baganator isn't loaded.")
    end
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
for _, bg in ipairs(D.bgs) do
    commands[bg.key] = function() ns.ui:Show(bg.key) end
end
-- Standing inside a battleground: print my map position / move a marker here.
commands.here = function()
    local bg, x, y, id = ns.bgui:Here()
    if not bg then ns:Print("only works inside a battleground, out of combat.") return end
    ns:Print(("%s (map %d): %.1f, %.1f"):format(bg.name, id, x, y))
end
commands.fix = function(pointID)
    local bg, x, y = ns.bgui:Here()
    if not bg then ns:Print("stand on the spot inside the battleground, out of combat, then /wp fix <marker>.") return end
    if pointID == "reset" then
        ns.db.fixes[bg.key] = nil
        ns:Print(bg.name .. ": marker corrections cleared.")
    else
        local known
        for _, p in ipairs(bg.points) do known = known or p.id == pointID end
        if not known then
            local ids = {}
            for _, p in ipairs(bg.points) do ids[#ids + 1] = p.id end
            ns:Print("markers here: " .. table.concat(ids, " "))
            return
        end
        ns.db.fixes[bg.key] = ns.db.fixes[bg.key] or {}
        ns.db.fixes[bg.key][pointID] = { x, y }
        ns:Print(("%s: marker '%s' moved to %.1f, %.1f"):format(bg.name, pointID, x, y))
    end
    ns.ui:Refresh()
end
commands.setup = function() ns.ui:Show("setup") end
commands.role = function(key)
    for _, info in ipairs(ns.profile.kit.roles) do
        if info.key == key then
            ns:SetRole(key)
            ns:Print(("role set to %s - route rebuilt."):format(info.label))
            return
        end
    end
    local keys = {}
    for _, info in ipairs(ns.profile.kit.roles) do keys[#keys + 1] = info.key .. " (" .. info.label .. ")" end
    ns:Print("roles for your class: " .. table.concat(keys, ", "))
end
commands.week = function() ns.ui:Show("week") end
-- /wp rep, or /wp rep ab to open one reputation's plan and map.
commands.rep = function(key)
    if key and D.repGuides[key] then ns.db.repView = key end
    ns.ui:Show("rep")
end
commands.route = function() ns.ui:Show("route") end
commands.caps = function()
    ns:ReadState()
    local S, c, week = ns.state, ns:Caps(), ns.db.week
    ns:Print(("rank points %s / %s (Rank %d ceiling, %s) - %s left, about %d games"):format(
        ns.Comma(S.rankTotal or 0), ns.Comma(c.rpCap), c.capRank, c.limit == "level" and "your level" or "season week",
        ns.Comma(c.rpRoom), math.ceil(c.rpRoom / c.avgRP)))
    ns:Print(S.honor and ("honor %s / %s - room for %s more (no weekly limit)"):format(
        ns.Comma(S.honor), ns.Comma(D.HONOR_CAP), ns.Comma(c.honorRoom)) or "honor unknown - open a PvP vendor once")
    local marks = {}
    for _, key in ipairs(D.markOrder) do marks[#marks + 1] = ("%s %d/%d"):format(D.marks[key].short, S.marks[key] or 0, D.MARK_CAP) end
    ns:Print("marks " .. table.concat(marks, ", ") .. (" - this week: +%s RP, +%s honor, %d games"):format(
        ns.Comma(week.rp), ns.Comma(week.honor), week.games))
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
    ns:Print("commands: |cffffd14d/wp|r toggle - setup - role KEY - route - week - rep - wsg - ab - di - av - caps - next - vendors - status - here - fix MARKER - honor N - scale N - greet - bagbar - reset")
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
