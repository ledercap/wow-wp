local _, ns = ...

-- =====================================================================
-- Warpath :: Reputation tab
-- For every reputation the gear route asks for: where you stand, what it
-- still unlocks, the fastest way from here with numbers, and a map to
-- follow. The guides live in Data_Rep.lua; this file only reads them, the
-- route (D.phases) and the game. Match figures are your own once three
-- matches have been logged (Core.lua records the reputation each paid).
-- =====================================================================

local D = ns.data
local R = { map = {}, route = {} }
ns.rep = R

local GOLD, GREEN, RED, GREY = "|cffffd100", "|cff40ff40", "|cffff5555", "|cff888888"
local QUEUE_MINUTES = 3        -- waiting between matches, until measured otherwise
local MEASURED_AFTER = 3       -- matches before your own average replaces the guide's
local NOTE, MAPICON = "Interface\\Icons\\INV_Misc_Note_01", "Interface\\Icons\\INV_Misc_Map_01"

-- A guide's display names: battleground factions come from D.reps (already
-- pointed at the player's side), others carry their own.
function R:Name(key)
    local guide, rep = D.repGuides[key], D.reps[key]
    return (rep and rep.name) or (guide and guide.name) or key, (rep and rep.short) or (guide and guide.short) or key
end

function R:FactionID(key)
    local guide, rep = D.repGuides[key], D.reps[key]
    if rep then return rep.faction end
    local f = guide and guide.faction
    if type(f) == "table" then return f[ns.profile.faction] or f.Horde end
    return f
end

-- Everything on the route this reputation gates, lowest standing first:
-- { standing, step, status, optional }.
function R:Unlocks(key)
    local out = {}
    for _, phase in ipairs(D.phases) do
        for _, step in ipairs(phase.steps) do
            if step.rep and step.rep[1] == key then
                out[#out + 1] = { standing = step.rep[2], step = step, status = ns:Evaluate(step).status, optional = step.optional }
            end
        end
    end
    table.sort(out, function(a, b)
        if a.standing ~= b.standing then return a.standing < b.standing end
        return (a.step.level or 0) < (b.step.level or 0)
    end)
    return out
end

-- The standing to aim for: the highest a still-wanted, non-optional step
-- needs; failing that the highest an optional one needs. nil = nothing left.
function R:Target(key)
    local need, optional
    for _, u in ipairs(self:Unlocks(key)) do
        if u.status ~= "done" and u.status ~= "out" then
            if u.optional then optional = math.max(optional or 0, u.standing) else need = math.max(need or 0, u.standing) end
        end
    end
    return need or optional, need == nil and optional ~= nil
end

-- What a match pays and how long it takes: yours when measured, the guide's until then.
function R:Rate(key)
    local guide = D.repGuides[key]
    local est = guide.est or {}
    local rate = { rep = est.match or 0, minutes = est.minutes or 20, winRate = 0.5, measured = false, games = 0 }
    if guide.bg and ns.bgui then
        local rec = ns.bgui:Record(guide.bg)
        rate.games = rec.games
        if rec.games > 0 then rate.winRate = rec.wins / rec.games end
        if rec.timed and rec.timed > 0 then rate.minutes = rec.seconds / rec.timed / 60 end
        if (rec.repGames or 0) >= MEASURED_AFTER then
            rate.rep, rate.measured, rate.repGames = rec.rep / rec.repGames, true, rec.repGames
        end
    end
    rate.marks = 1 + 2 * rate.winRate   -- 3 a win, 1 a loss
    return rate
end

-- The repeatable mark turn-in that pays this reputation best at this level.
function R:Turnin(key)
    local level, best = ns.state.level or 1, nil
    for _, m in ipairs(D.repGuides[key].methods or {}) do
        if m.marks == 3 and not m.once and not m.check and level >= (m.minLevel or 0) and level <= (m.maxLevel or 99)
            and m.unit == "turn-in" and (not best or m.rep > best.rep) then
            -- "For Great Honor" spends three kinds of marks at once: not the default.
            if not m.name:find("Great Honor") then best = m end
        end
    end
    if best then return best end
    for _, m in ipairs(D.repGuides[key].methods or {}) do
        if m.marks == 3 and m.unit == "turn-in" and level >= (m.minLevel or 0) then return m end
    end
end

-- Where you are and what is left: the numbers every row is built from.
function R:Plan(key)
    local guide, S = D.repGuides[key], ns.state
    local rep = S.rep[key] or {}
    local target, optionalOnly = self:Target(key)
    local plan = { key = key, guide = guide, standing = rep.standing, value = rep.value, top = rep.top,
                   target = target, optionalOnly = optionalOnly, rate = self:Rate(key) }
    plan.locked = guide.minLevel and (S.level or 1) < guide.minLevel
    if not target then return plan end
    plan.need = D.REP_TOTAL[target] or 0
    plan.missing = math.max(0, plan.need - (rep.value or 0))
    if rep.standing and rep.standing >= target then plan.missing = 0 end

    -- Marks above what the gear still costs can go to the Warbringer today.
    local turnin = self:Turnin(key)
    plan.turnin = turnin
    if turnin and guide.bg and D.marks[guide.bg] then
        local have = S.marks[guide.bg] or 0
        local reserved = math.min(D.MARK_CAP, (ns:MarksNeeded(guide.bg)))
        plan.spare = math.max(0, have - reserved)
        plan.reserved = reserved
        plan.turninsNow = math.floor(plan.spare / 3)
        plan.repNow = math.min(plan.missing, plan.turninsNow * turnin.rep)
    end
    local left = plan.missing - (plan.repNow or 0)
    -- Per match: what the match itself pays, plus its marks handed in.
    local rate = plan.rate
    plan.perMatch = rate.rep + (turnin and rate.marks / 3 * turnin.rep or 0)
    if left > 0 and plan.perMatch > 0 then
        plan.matches = math.ceil(left / plan.perMatch)
        plan.hours = plan.matches * (rate.minutes + QUEUE_MINUTES) / 60
    elseif left <= 0 then
        plan.matches, plan.hours = 0, 0
    end
    plan.left = left
    return plan
end

-- Guides in the order worth reading: still needed (closest first), then
-- optional only, then finished.
function R:Order()
    local keys, rank = {}, {}
    for _, key in ipairs(D.repGuideOrder) do
        local plan = self:Plan(key)
        keys[#keys + 1] = key
        if not plan.target or plan.missing == 0 then
            rank[key] = 3e9
        else
            rank[key] = (plan.optionalOnly and 1e9 or 0) + (plan.locked and 5e8 or 0) + plan.missing
        end
    end
    table.sort(keys, function(a, b) return rank[a] < rank[b] end)
    return keys
end

function R:Selected()
    local key = ns.db.repView
    if key and D.repGuides[key] then return key end
    return self:Order()[1]
end

-- ---------------------------------------------------------------------
-- The map: one of the guide's maps as something Battlegrounds.lua can draw
-- ---------------------------------------------------------------------
function R:MapObject(key)
    local guide = D.repGuides[key]
    local maps = guide and guide.maps
    if not (maps and #maps > 0) then return nil end
    local index = math.min(self.map[key] or 1, #maps)
    local m = maps[index]
    local id = ("rep:%s:%d"):format(key, index)
    local base = m.of and ns.bgui:ByKey(m.of)
    return {
        key = id, repKey = key, repMap = true,
        name = m.zone or (base and base.name) or m.title,
        mapOf = m.of, fixedMap = not m.of or nil, mapID = m.map,
        points = m.points or (base and base.points) or {},
        routes = m.routes or {},
        statsText = self:StatsText(key, m),
    }, index
end

local function hours(h)
    if not h then return "?" end
    if h < 1 then return ("%d min"):format(math.max(1, math.floor(h * 60 + 0.5))) end
    return ("%.1f h"):format(h)
end

function R:StandingText(plan)
    local standing = plan.standing and (D.STANDING[plan.standing] or "Hostile") or "not met yet"
    if plan.value and plan.top then
        return ("%s  %s / %s"):format(standing, ns.Comma(plan.value), ns.Comma(plan.top))
    end
    return standing
end

-- The panel beside the map.
function R:StatsText(key, map)
    local plan = self:Plan(key)
    local name = self:Name(key)
    local out = {}
    local function line(text) out[#out + 1] = text end
    line("|cffff7d0a" .. name:upper() .. "|r")
    line("|cffffffff" .. self:StandingText(plan) .. "|r")
    if plan.locked then
        line(("%sOpens at level %d.|r"):format(RED, plan.guide.minLevel))
    end
    if not plan.target then
        line(GREY .. "Nothing left on your route needs it.|r")
    elseif plan.missing == 0 then
        line(("%s%s reached.|r"):format(GREEN, D.STANDING[plan.target]))
    else
        line(("Goal: |cffffffff%s|r%s"):format(D.STANDING[plan.target], plan.optionalOnly and " (optional items only)" or ""))
        line(("To go: %s%s|r"):format(GOLD, ns.Comma(plan.missing)))
        if plan.repNow and plan.repNow > 0 then
            line(("Marks you can hand in now: %s+%s|r"):format(GREEN, ns.Comma(plan.repNow)))
        end
        if plan.matches and plan.matches > 0 then
            line(("Then about |cffffffff%d|r matches, %s"):format(plan.matches, hours(plan.hours)))
        end
    end
    line(" ")
    line("|cffff7d0aPER MATCH|r")
    local rate = plan.rate
    if rate.measured then
        line(("|cffffffff%s|r reputation %s(your %d matches)|r"):format(ns.Comma(rate.rep), GREY, rate.repGames))
    else
        line(("|cffffffff~%s|r reputation %s(guide figure; yours after %d matches)|r"):format(ns.Comma(rate.rep), GREY, MEASURED_AFTER))
    end
    line(("%.1f marks, %d min%s"):format(rate.marks, math.floor(rate.minutes + 0.5),
        rate.games > 0 and (" - you win %d%%"):format(math.floor(rate.winRate * 100 + 0.5)) or ""))
    if map then
        line(" ")
        line("|cffff7d0aON THE MAP|r")
        line(map.blurb or map.title)
    end
    return table.concat(out, "\n")
end

-- ---------------------------------------------------------------------
-- Rows under the map
-- ---------------------------------------------------------------------
local function perHour(method, plan)
    if method.perMatch then
        local minutes = plan.rate.minutes + QUEUE_MINUTES
        return plan.rate.rep > 0 and plan.rate.rep / minutes * 60 or nil, plan.rate.rep
    end
    -- A turn-in is only as fast as the marks arrive: one match's marks at a time.
    if method.marks and plan.guide.bg then
        local perMatch = plan.rate.marks / method.marks * method.rep
        return perMatch / (plan.rate.minutes + QUEUE_MINUTES) * 60, method.rep
    end
    if method.minutes and method.minutes > 0 then return method.rep / method.minutes * 60, method.rep end
    return nil, method.rep
end

function R:Entries()
    local out = {}
    local S = ns.state
    local function head(title, blurb) out[#out + 1] = { phase = { title = title, blurb = blurb or "" } } end
    local function add(info) out[#out + 1] = info end
    local selected = self:Selected()

    -- 1. Every reputation, the one being shown marked -------------------
    head("REPUTATIONS ON YOUR ROUTE - click one",
        "Closest first. Numbers come from your reputation bar, your marks and your own matches.")
    for _, key in ipairs(self:Order()) do
        local plan = self:Plan(key)
        local name = self:Name(key)
        local sub, status
        if not plan.target then
            sub, status = "Nothing left on your route needs this reputation.", GREY .. "done|r"
        elseif plan.missing == 0 then
            sub, status = D.STANDING[plan.target] .. " reached: everything it gates is open.", GREEN .. "reached|r"
        else
            local unlocks, names = self:Unlocks(key), {}
            for _, u in ipairs(unlocks) do
                if u.status ~= "done" and u.status ~= "out" and #names < 3 then
                    names[#names + 1] = ("%s (%s)"):format(u.step.name, D.STANDING[u.standing])
                end
            end
            sub = ("Aim for %s%s: %s."):format(D.STANDING[plan.target], plan.optionalOnly and ", optional" or "", table.concat(names, ", "))
            if plan.locked then
                status = ("%s%s to go|r\nopens at level %d"):format(GOLD, ns.Comma(plan.missing), plan.guide.minLevel)
            else
                status = ("%s%s to go|r\n%s"):format(GOLD, ns.Comma(plan.missing),
                    plan.matches and ("~%d matches, %s"):format(plan.matches, hours(plan.hours)) or "see the plan")
            end
        end
        add({ icon = "Interface\\Icons\\INV_Misc_Note_02", good = (key == selected),
              title = ("%s: %s"):format(name, self:StandingText(plan)), sub = sub, status = status,
              onClick = function() ns.db.repView = key; ns.ui.scroll:SetVerticalScroll(0); ns.ui:Refresh() end })
    end

    local key = selected
    local guide = key and D.repGuides[key]
    if not guide then return out end
    local plan = self:Plan(key)
    local name, short = self:Name(key)
    local horde = ns.profile.faction == "Horde"

    -- 2. The plan from here -----------------------------------------------
    if plan.target and plan.missing > 0 then
        head(("PLAN: %s TO %s"):format(name:upper(), D.STANDING[plan.target]:upper()), guide.blurb)
        local n = 0
        local function step(info)
            n = n + 1
            info.title = ("%d. %s"):format(n, info.title)
            add(info)
        end
        if plan.locked then
            step({ icon = NOTE, bad = true, title = ("Reach level %d"):format(guide.minLevel),
                   sub = "This reputation's battleground is closed to you until then. Bank marks for its turn-ins meanwhile.",
                   status = GOLD .. "level first|r" })
        end
        if plan.turninsNow and plan.turninsNow > 0 then
            step({ icon = MAPICON, good = true, place = horde and D.vendors[1] or nil,
                   title = ("Hand in %d marks now: %s x%d"):format(plan.turninsNow * 3, plan.turnin.name, plan.turninsNow),
                   sub = ("You hold %d %s marks and your gear still needs %d: the other %d are free. %s."):format(
                       S.marks[guide.bg] or 0, D.marks[guide.bg].short, plan.reserved, plan.spare, plan.turnin.where),
                   status = ("%s+%s now|r\n%s left after"):format(GREEN, ns.Comma(plan.repNow), ns.Comma(plan.left)) })
        elseif plan.turnin and plan.reserved and plan.reserved > 0 then
            step({ icon = NOTE, title = "Keep your marks for now",
                   sub = ("Your gear still costs %d %s marks and you hold %d. Marks above %d go to the %s."):format(
                       plan.reserved, D.marks[guide.bg].short, S.marks[guide.bg] or 0, plan.reserved, plan.turnin.name),
                   status = GREY .. "no spare marks|r" })
        end
        for _, m in ipairs(guide.methods or {}) do
            if m.once and (S.level or 1) >= (m.minLevel or 0) then
                step({ icon = NOTE, title = ("Once: %s"):format(m.name),
                       sub = ("%s. %s"):format(m.where or "", m.note or ""),
                       status = ("%s+%s|r\none time"):format(GREEN, ns.Comma(m.rep)),
                       tip = m.check and { "Unverified: " .. m.check } or nil })
            end
        end
        if plan.matches and plan.matches > 0 and guide.bg then
            local bg = ns.bgui:ByKey(guide.bg)
            local rate = plan.rate
            step({ icon = MAPICON,
                   title = ("Play about %d matches of %s"):format(plan.matches, bg and bg.name or guide.bg),
                   sub = ("%s%s reputation a match%s, plus its %.1f marks handed in%s. Follow the route drawn above."):format(
                       rate.measured and "" or "about ", ns.Comma(rate.rep),
                       rate.measured and " over your last matches" or " by the guides",
                       rate.marks, plan.turnin and (" (+%d per 3)"):format(plan.turnin.rep) or ""),
                   status = ("%s%s|r\n%s a match"):format(GOLD, hours(plan.hours), ns.Comma(plan.perMatch)),
                   onClick = function() R.map[key] = 1; ns.ui.scroll:SetVerticalScroll(0); ns.ui:Refresh() end })
        elseif plan.left > 0 then
            step({ icon = NOTE, title = "Earn the rest from the sources below",
                   sub = "No match figure yet for this reputation: play one with Warpath loaded and the plan fills in.",
                   status = GOLD .. ns.Comma(plan.left) .. " left|r" })
        end
    else
        head(name:upper(), guide.blurb)
    end

    -- 3. Maps and routes ----------------------------------------------------
    local maps = guide.maps or {}
    if #maps > 0 then
        head("MAPS - click a line to draw it above", "The first is the grind itself; the others are where the marks and the gold go.")
        local shownMap = math.min(self.map[key] or 1, #maps)
        for i, m in ipairs(maps) do
            local id = ("rep:%s:%d"):format(key, i)
            local chosen = ns.bgui.route[id] or 1
            for r, route in ipairs(m.routes or {}) do
                local c = route.color or { 1, 1, 1 }
                local drawn = (i == shownMap and r == chosen)
                add({ icon = "Interface\\Buttons\\WHITE8X8", iconColor = c, good = drawn,
                      title = ("%s - %s"):format(m.title, route.name), sub = route.note,
                      status = drawn and (GREEN .. "drawn on the map|r") or (GREY .. "click to draw|r"),
                      onClick = function()
                          R.map[key] = i
                          ns.bgui.route[id] = r
                          ns.ui.scroll:SetVerticalScroll(0)
                          ns.ui:Refresh()
                      end })
            end
        end
    end

    -- 4. Every way to earn it, best rate first -------------------------------
    head("WAYS TO EARN " .. short:upper() .. " REPUTATION - best rate first",
        "Per-hour figures use your match length and win rate. Hover a line for the fine print.")
    local methods = {}
    for _, m in ipairs(guide.methods or {}) do
        local rate, per = perHour(m, plan)
        methods[#methods + 1] = { m = m, rate = rate, per = per }
    end
    table.sort(methods, function(a, b) return (a.rate or -1) > (b.rate or -1) end)
    for _, entry in ipairs(methods) do
        local m = entry.m
        local level = S.level or 1
        local closed = level < (m.minLevel or 0) and ("level %d"):format(m.minLevel) or (level > (m.maxLevel or 99) and "outgrown") or nil
        local per = m.perMatch and ((plan.rate.measured and "" or "~") .. ns.Comma(plan.rate.rep)) or ns.Comma(m.rep)
        local tip = {}
        if m.where then tip[#tip + 1] = "Where: " .. m.where end
        if m.marks then tip[#tip + 1] = ("Costs %d mark%s each."):format(m.marks, m.marks == 1 and "" or "s") end
        if m.check then tip[#tip + 1] = "Unverified: " .. m.check end
        add({ icon = m.once and NOTE or "Interface\\Icons\\INV_Misc_Note_02",
              title = m.name .. (m.check and "  |cffff8040(unverified)|r" or ""),
              sub = m.note or "",
              status = closed and ("%s%s|r\n+%s per %s"):format(RED, closed, per, m.unit or "time")
                  or ("%s+%s per %s|r\n%s"):format(GREEN, per, m.unit or "time",
                      m.once and "one time" or (entry.rate and ("~%s an hour"):format(ns.Comma(entry.rate)) or "rate unknown")),
              tip = tip })
    end

    -- 5. What it unlocks -----------------------------------------------------
    head("WHAT " .. short:upper() .. " UNLOCKS", "Your route's items first, then the rest of the quartermaster's list.")
    local have = plan.standing or 4
    for _, u in ipairs(self:Unlocks(key)) do
        local step = u.step
        local open = have >= u.standing
        local state = (u.status == "done" and GREY .. "bought|r") or (u.status == "out" and GREY .. "outgrown|r")
            or (open and GREEN .. "open - buy it|r") or (GOLD .. "needs " .. D.STANDING[u.standing] .. "|r")
        add({ icon = (step.id and C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(step.id)) or NOTE,
              title = ("%s%s"):format(step.name, u.optional and "  |cff888888(optional)|r" or ""),
              sub = ("%s%s. %s"):format(step.slot or "", step.level and (", level " .. step.level) or "", step.stats or ""),
              status = ("%s\n%s"):format(D.STANDING[u.standing], state),
              tip = { step.why, step.vendor and ("From: " .. step.vendor) or nil } })
    end
    for _, reward in ipairs(guide.rewards or {}) do
        local open = have >= reward.standing
        add({ icon = NOTE, title = reward.name,
              sub = ("%s%s%s"):format(reward.slot or "", reward.level and (", level " .. reward.level) or "", reward.note and (". " .. reward.note) or ""),
              status = ("%s\n%s"):format(D.STANDING[reward.standing], open and (GREEN .. "open|r") or (GREY .. "not yet|r")) })
    end

    -- 6. Tips ---------------------------------------------------------------
    if guide.tips and #guide.tips > 0 then
        head("WORTH KNOWING", "")
        for n, tip in ipairs(guide.tips) do
            add({ wide = true, icon = NOTE, title = ("%d. %s"):format(n, tip[1]), sub = tip[2] })
        end
    end
    head("EVERY REPUTATION", "")
    for _, note in ipairs(D.repNotes or {}) do
        add({ wide = true, icon = NOTE, title = note[1], sub = note[2] })
    end
    if not horde then
        add({ wide = true, icon = NOTE, bad = true, title = "Written from the Horde side",
              sub = "Turn-in NPCs, quartermasters and quest names here are the Horde's; the in-battleground routes read the same from either end." })
    end
    return out
end
