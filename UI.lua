local _, ns = ...

-- =====================================================================
-- Warpath :: UI
-- One window: live status on top (rank, honor, marks, reputation, the
-- next step), the whole route below. Rows: hover = item tooltip + why,
-- click = dressing room, shift-click = chat link, right-click = done.
-- Nothing here is secure, so it can stay open in combat.
-- =====================================================================

local D = ns.data
local T = ns.theme
local U = { rows = {} }
ns.ui = U

-- Inside the dialog border: the header band (crest, rank), a row of tab chips,
-- the status well, the list well, then the try-on buttons.
local WIDTH, HEIGHT, TOP, BOTTOM = 672, 676, 212, 48
local PHASE_H, STEP_H = 54, 36
local QUESTION_MARK = 134400

local STATUS_COLOR = {
    done = "ff55aa55", ready = "ff40ff40", blocked = "ffffd100", later = "ff888888", out = "ff666666",
}
local KIND_ICON = {
    bank = "Interface\\Icons\\INV_BannerPVP_01",
    rep  = "Interface\\Icons\\INV_Misc_Note_02",
    todo = "Interface\\Icons\\INV_Misc_Note_01",
}

local function stepIcon(step)
    if step.kind == "item" and step.id then
        return (C_Item.GetItemIconByID and C_Item.GetItemIconByID(step.id)) or QUESTION_MARK
    elseif step.kind == "rank" then
        return ("Interface\\PvPRankBadges\\PvPRank%02d"):format(step.rank)
    elseif step.kind == "marks" then
        local key = next(step.marks)
        return (C_Item.GetItemIconByID and C_Item.GetItemIconByID(D.marks[key].id)) or QUESTION_MARK
    end
    return KIND_ICON[step.kind] or QUESTION_MARK
end

local function qualityHex(step)
    local quality = step.id and C_Item.GetItemQualityByID and C_Item.GetItemQualityByID(step.id)
    local color = quality and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality]
    return color and color.hex or "|cffffffff"
end

local function costText(step)
    local parts = {}
    if step.honor then parts[#parts + 1] = ns.Comma(step.honor) .. " honor" end
    for _, key in ipairs(D.markOrder) do
        local count = step.marks and step.marks[key]
        if count then parts[#parts + 1] = ("%d %s marks"):format(count, D.marks[key].short) end
    end
    if step.rank then parts[#parts + 1] = "Rank " .. step.rank end
    if step.rep then parts[#parts + 1] = D.reps[step.rep[1]].short .. " " .. D.STANDING[step.rep[2]] end
    if step.level then parts[#parts + 1] = "level " .. step.level end
    return table.concat(parts, " + ")
end

local function itemLink(id)
    local _, link = C_Item.GetItemInfo(id)
    return link
end

-- ---------------------------------------------------------------------
-- Viewing and trying on
-- ---------------------------------------------------------------------
local function pinTooltip(id)
    ShowUIPanel(ItemRefTooltip)
    if not ItemRefTooltip:IsShown() then ItemRefTooltip:SetOwner(UIParent, "ANCHOR_PRESERVE") end
    ItemRefTooltip:SetHyperlink("item:" .. id)
end

local function tryOn(id, quiet)
    if InCombatLockdown() then
        if not quiet then ns:Print("the dressing room can't open in combat.") end
        return
    end
    if C_Item.IsItemDataCachedByID and not C_Item.IsItemDataCachedByID(id) then
        C_Item.RequestLoadItemDataByID(id)
        if not quiet then ns:Print("loading that item from the server - click again in a second.") end
        return
    end
    if C_Item.IsDressableItemByID and not C_Item.IsDressableItemByID(id) then
        if not quiet then pinTooltip(id) end   -- trinkets, rings, necks: nothing to wear, show it instead
        return
    end
    local preview = DressUpLink or DressUpItemLink
    if preview then preview(itemLink(id) or ("item:" .. id)) end
end

local function tryOnSet(ids)
    if InCombatLockdown() then ns:Print("the dressing room can't open in combat.") return end
    local missing = 0
    for _, id in ipairs(ids) do
        if C_Item.IsItemDataCachedByID and not C_Item.IsItemDataCachedByID(id) then
            C_Item.RequestLoadItemDataByID(id)
            missing = missing + 1
        end
    end
    if missing > 0 then
        ns:Print(("loading %d items from the server - click again in a second."):format(missing))
        return
    end
    for i, id in ipairs(ids) do
        C_Timer.After((i - 1) * 0.05, function() tryOn(id, true) end)
    end
end

-- ---------------------------------------------------------------------
-- Rows
-- ---------------------------------------------------------------------
local function setWaypoint(place)
    local ok = pcall(function()
        C_Map.SetUserWaypoint(UiMapPoint.CreateFromCoordinates(place.map, place.x / 100, place.y / 100))
        C_SuperTrack.SetSuperTrackedUserWaypoint(true)
    end)
    ns:Print(("%s: %s %.1f, %.1f%s"):format(place.name, place.zone, place.x, place.y,
        ok and " - map pin set (open your map)." or " - couldn't place a pin here; use the coordinates."))
end

local function infoEnter(row)
    local info = row.info
    row.hover:Show()
    GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
    GameTooltip:AddLine(info.title, 1, 0.82, 0, true)
    if info.sub and info.sub ~= "" then GameTooltip:AddLine(info.sub, 1, 1, 1, true) end
    for _, text in ipairs(info.tip or {}) do GameTooltip:AddLine(text, 0.6, 0.8, 1, true) end
    if info.place then GameTooltip:AddLine("Click: put a pin on your map", 0.5, 0.5, 0.5) end
    GameTooltip:Show()
end

local function rowEnter(row)
    if row.info then return infoEnter(row) end
    local step = row.step
    if not step then return end
    row.hover:Show()
    GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
    if step.kind == "item" and step.id then
        GameTooltip:SetHyperlink("item:" .. step.id)
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("Warpath", 1, 0.82, 0.30)
    else
        GameTooltip:AddLine(step.name, 1, 0.82, 0)
        if step.stats then GameTooltip:AddLine(step.stats, 1, 1, 1, true) end
    end
    if step.why then GameTooltip:AddLine(step.why, 1, 1, 1, true) end
    local cost = costText(step)
    if cost ~= "" then GameTooltip:AddLine("Cost / needs: " .. cost, 0.6, 0.8, 1, true) end
    if step.vendor then GameTooltip:AddLine("From: " .. step.vendor, 0.6, 0.8, 1, true) end
    if step.check and not step.verified then
        GameTooltip:AddLine("Unverified: " .. step.check, 1, 0.5, 0.3, true)
    elseif step.verified then
        GameTooltip:AddLine("Price and ID confirmed at the vendor.", 0.4, 1, 0.4)
    end
    if row.result then GameTooltip:AddLine(row.result.text, 0.7, 0.7, 0.7, true) end
    if step.kind == "item" then
        GameTooltip:AddLine("Click: try on   Shift-click: link   Right-click: mark done", 0.5, 0.5, 0.5)
    else
        GameTooltip:AddLine("Right-click: mark done", 0.5, 0.5, 0.5)
    end
    GameTooltip:Show()
    if step.kind == "item" and IsShiftKeyDown() and GameTooltip_ShowCompareItem then
        GameTooltip_ShowCompareItem(GameTooltip)
    end
end

local function rowLeave(row)
    row.hover:Hide()
    GameTooltip:Hide()
end

local function rowClick(row, button)
    if row.info then
        if row.info.onClick then row.info.onClick() end
        if row.info.place then setWaypoint(row.info.place) end
        return
    end
    local step = row.step
    if not step then return end
    if button == "RightButton" then
        ns.db.done[step.key] = (not ns.db.done[step.key]) or nil
        U:Refresh()
        return
    end
    if step.kind ~= "item" or not step.id then return end
    if IsModifiedClick("CHATLINK") then
        local link = itemLink(step.id)
        if link and ChatFrameUtil and ChatFrameUtil.InsertLink and ChatFrameUtil.InsertLink(link) then return end
        if link and ChatEdit_InsertLink and ChatEdit_InsertLink(link) then return end
        pinTooltip(step.id)
        return
    end
    tryOn(step.id)
end

function U:Row(i)
    local row = self.rows[i]
    if row then return row end
    row = CreateFrame("Button", nil, self.content)
    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    row:SetScript("OnClick", rowClick)
    row:SetScript("OnEnter", rowEnter)
    row:SetScript("OnLeave", rowLeave)

    row.band = row:CreateTexture(nil, "BACKGROUND")
    row.band:SetAllPoints()
    row.hover = row:CreateTexture(nil, "BORDER")
    row.hover:SetAllPoints()
    T.Glow(row.hover, 1, 0.9, 0.7, 0.22)
    row.hover:Hide()
    -- Phase headings carry a gold rule along their left edge.
    row.mark = row:CreateTexture(nil, "ARTWORK")
    row.mark:SetPoint("TOPLEFT", 0, 0)
    row.mark:SetPoint("BOTTOMLEFT", 0, 0)
    row.mark:SetWidth(2)
    row.mark:SetColorTexture(T.gold[1], T.gold[2], T.gold[3], 0.8)
    row.mark:Hide()

    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(28, 28)
    row.icon:SetPoint("LEFT", 6, 0)
    row.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)

    row.status = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.status:SetPoint("RIGHT", -8, 0)
    row.status:SetWidth(210)
    row.status:SetJustifyH("RIGHT")
    row.status:SetMaxLines(2)

    row.title = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    row.title:SetPoint("TOPLEFT", row.icon, "TOPRIGHT", 8, 0)
    row.title:SetPoint("RIGHT", row.status, "LEFT", -6, 0)
    row.title:SetJustifyH("LEFT")
    row.title:SetWordWrap(false)

    row.sub = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    row.sub:SetPoint("TOPLEFT", row.title, "BOTTOMLEFT", 0, -2)
    row.sub:SetPoint("RIGHT", row.status, "LEFT", -6, 0)
    row.sub:SetJustifyH("LEFT")
    row.sub:SetWordWrap(false)

    self.rows[i] = row
    return row
end

local INFO_H = 46

-- The wash behind a row: strong at the left, fading out to the right.
local function band(row, c, alpha)
    if alpha and alpha > 0 then
        T.Gradient(row.band, "HORIZONTAL", c[1], c[2], c[3], alpha, alpha * 0.12)
        row.band:Show()
    else
        row.band:Hide()
    end
end

-- A free-form line of the "This week" view: { title, sub, status, icon, tip, place, good/bad }.
local function fillInfo(row, info)
    row.step, row.result, row.info = nil, nil, info
    row.mark:Hide()
    row:EnableMouse(true)
    row:SetHeight(INFO_H)
    row:SetAlpha(1)
    row.icon:Show()
    row.icon:SetTexture(info.icon or QUESTION_MARK)
    local c = info.iconColor
    row.icon:SetVertexColor(c and c[1] or 1, c and c[2] or 1, c and c[3] or 1)
    row.title:ClearAllPoints()
    row.title:SetPoint("TOPLEFT", row.icon, "TOPRIGHT", 8, 4)
    row.title:SetText("|cffffffff" .. info.title .. "|r")
    if info.wide then   -- guide notes: no status column, text runs the full width
        row.title:SetPoint("RIGHT", -8, 0)
        row.sub:SetPoint("RIGHT", -8, 0)
    else
        row.title:SetPoint("RIGHT", row.status, "LEFT", -6, 0)
        row.sub:SetPoint("RIGHT", row.status, "LEFT", -6, 0)
    end
    row.sub:SetWordWrap(true)
    row.sub:SetMaxLines(2)
    row.sub:SetText(info.sub or "")
    row.status:SetText(info.status or "")
    if info.bad then
        band(row, T.danger, 0.34)
    else
        band(row, T.good, info.good and 0.30 or 0)
    end
end

local function fillPhase(row, phase, current)
    row.step, row.result, row.info = nil, nil, nil
    row.icon:Hide()
    row.status:SetText(current and "|cff40ff40you are here|r" or "")
    row.title:ClearAllPoints()
    row.title:SetPoint("TOPLEFT", 10, -8)
    row.title:SetPoint("RIGHT", row.status, "LEFT", -6, 0)
    row.title:SetText("|c" .. T.GOLD_HEX .. phase.title .. "|r")
    row.sub:SetPoint("RIGHT", -8, 0)
    row.sub:SetWordWrap(true)
    row.sub:SetMaxLines(2)
    row.sub:SetText(phase.blurb)
    band(row, T.accent, current and 0.55 or 0.30)
    row.mark:Show()
    row:SetAlpha(1)
    row:SetHeight(PHASE_H)
    row:EnableMouse(false)
end

local function fillStep(row, step, n)
    local r = ns:Evaluate(step)
    row.step, row.result, row.info = step, r, nil
    row.mark:Hide()
    row:EnableMouse(true)
    row:SetHeight(STEP_H)
    row.icon:Show()
    row.icon:SetVertexColor(1, 1, 1)
    row.icon:SetTexture(stepIcon(step))
    row.title:ClearAllPoints()
    row.title:SetPoint("TOPLEFT", row.icon, "TOPRIGHT", 8, 0)
    row.title:SetPoint("RIGHT", row.status, "LEFT", -6, 0)
    row.sub:SetPoint("RIGHT", row.status, "LEFT", -6, 0)
    row.sub:SetWordWrap(false)

    -- Steps shipped without a name take the client's own once the item is cached.
    if step.autoName and step.id then
        local real = C_Item.GetItemInfo(step.id)
        if real then step.name, step.autoName = real, nil end
    end
    local name = step.kind == "item" and (qualityHex(step) .. step.name .. "|r") or ("|cffffffff" .. step.name .. "|r")
    row.title:SetText((step.optional and "" or (n .. ". ")) .. name)

    local sub
    if step.kind == "item" then
        sub = step.slot .. "  -  " .. costText(step)
    else
        sub = step.why or ""
    end
    row.sub:SetText((step.optional and "optional  -  " or "") .. sub)

    local mark = r.status == "done" and "|TInterface\\RaidFrame\\ReadyCheck-Ready:14|t " or ""
    row.status:SetText(mark .. "|c" .. STATUS_COLOR[r.status] .. r.text .. "|r")
    band(row, T.good, r.status == "ready" and 0.30 or 0)
    row:SetAlpha((r.status == "done" or r.status == "out") and 0.5 or (r.status == "later" and 0.8 or 1))
end

-- ---------------------------------------------------------------------
-- Header
-- ---------------------------------------------------------------------
local function ladderTooltip(owner)
    local S = ns.state
    GameTooltip:SetOwner(owner, "ANCHOR_BOTTOM")
    local faction = ns.profile.faction
    GameTooltip:AddLine(faction .. " rank ladder (season rank points)", T.gold[1], T.gold[2], T.gold[3])
    for i, rank in ipairs(D.ranks) do
        local r, g, b = 0.6, 0.6, 0.6
        if i <= S.rank then r, g, b = 0.35, 0.8, 0.35 elseif i == S.rank + 1 then r, g, b = 1, 1, 1 end
        local label = faction == "Horde" and ("%d. %s - %s"):format(i, rank.title, rank.unlock)
            or ("%d. %s"):format(i, D.RankTitle(i, faction))
        GameTooltip:AddDoubleLine(label, ns.Comma(rank.total), r, g, b, r, g, b)
    end
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine("Level gates (player-reported): Rank 3 below 40, Rank 5 below 50, Rank 7 below 60. Points earned at a gate are lost.", 1, 0.5, 0.3, true)
    GameTooltip:AddLine("Win 100 / loss 25 rank points in WSG, AB and Darkspear Islands. Alterac Valley gives none. No decay.", 0.7, 0.7, 0.7, true)
    GameTooltip:Show()
end

function U:RefreshHeader()
    local S = ns.state
    local rank = D.ranks[S.rank]
    local nextRank = D.ranks[S.rank + 1]
    local total = S.rankTotal or 0

    if not S.rankKnown then
        self.rankText:SetText("Warpath")
        self.rankSub:SetText("|cffff5555Rank not readable from the game yet|r - open your character's PvP tab once, then /wp")
        self.bar:SetValue(0)
    elseif nextRank then
        local floor = rank and rank.total or 0
        self.rankText:SetText(("Rank %d  |cffffffff%s|r"):format(S.rank, D.RankTitle(S.rank, ns.profile.faction)))
        self.rankSub:SetText(("%s / %s rank points to %s"):format(ns.Comma(total), ns.Comma(nextRank.total),
            D.RankTitle(S.rank + 1, ns.profile.faction)))
        self.bar:SetMinMaxValues(0, nextRank.total - floor)
        self.bar:SetValue(total - floor)
    else
        self.rankText:SetText(("Rank 14  |cffffffff%s|r"):format(D.RankTitle(14, ns.profile.faction)))
        self.rankSub:SetText("ladder complete")
        self.bar:SetMinMaxValues(0, 1); self.bar:SetValue(1)
    end

    local cap = S.levelCap or 14
    local capText
    if cap >= 14 then
        capText = "No level gate"
    elseif S.rank >= cap then
        capText = ("|cffff5555Rank %d is the ceiling until level %d - rank points are being wasted, go level|r"):format(cap, D.LevelForRank(cap + 1))
    else
        capText = ("Level %d: rank ceiling is %d until level %d"):format(S.level, cap, D.LevelForRank(cap + 1))
    end
    if S.weekCap then capText = capText .. ("   -   season cap this week: Rank %d"):format(S.weekCap) end
    self.capText:SetText(capText)

    -- Meters: gold with room to spare, orange in the last tenth, red at the cap.
    local function capColour(have, cap)
        if have >= cap then return T.danger elseif have >= cap * 0.9 then return { 1, 0.55, 0.1 } end
        return { 0.80, 0.62, 0.18 }
    end
    if S.honor then
        self.honorMeter:Set(S.honor, D.HONOR_CAP, ("Honor  %s / %s"):format(ns.Comma(S.honor), ns.Comma(D.HONOR_CAP)), capColour(S.honor, D.HONOR_CAP))
    else
        self.honorMeter:Set(0, 1, "Honor ?  -  open a PvP vendor, or /wp honor N", T.edge)
    end
    for _, key in ipairs(D.markOrder) do
        local have = S.marks[key] or 0
        self.markMeters[key]:Set(have, D.MARK_CAP, ("%s  %d / %d"):format(D.marks[key].short, have, D.MARK_CAP), capColour(have, D.MARK_CAP))
    end
    -- Reputation: how far through the current standing, in the game's own standing colours.
    local FLOOR = { -42000, -6000, -3000, 0, 3000, 9000, 21000, 42000 }
    for _, key in ipairs(D.repOrder) do
        local rep = S.rep[key] or {}
        local standing = rep.standing
        local meter = self.repMeters[key]
        if standing then
            local floor, top = FLOOR[standing] or 0, rep.top or 0
            local c = FACTION_BAR_COLORS and FACTION_BAR_COLORS[standing]
            local colour = c and { c.r, c.g, c.b } or T.good
            local span = top - floor
            if standing >= 8 or span <= 0 then
                meter:Set(1, 1, ("%s  %s"):format(D.reps[key].short, D.STANDING[standing] or "?"), colour)
            else
                meter:Set((rep.value or floor) - floor, span, ("%s  %s"):format(D.reps[key].short, D.STANDING[standing] or (standing < 4 and "Hostile" or "?")), colour)
            end
        else
            meter:Set(0, 1, D.reps[key].short .. "  -", T.edge)
        end
    end

    self.tryNow:SetText(("Try on: level %d"):format(S.level or 1))

    local step, r = ns:NextStep()
    if step then
        self.nextText:SetText(("|cff40ff40NEXT:|r |cffffffff%s|r - %s"):format(step.name, r.text))
    else
        self.nextText:SetText("|cff40ff40Route complete.|r")
    end
end

-- ---------------------------------------------------------------------
-- Window
-- ---------------------------------------------------------------------
function U:Create()
    if self.frame then return end
    local f = CreateFrame("Frame", "WarpathFrame", UIParent, "BackdropTemplate")
    f:SetSize(WIDTH, HEIGHT)
    f:SetFrameStrata("MEDIUM")
    f:SetToplevel(true)
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", function(frame) if not ns.db.locked then frame:StartMoving() end end)
    f:SetScript("OnDragStop", function(frame)
        frame:StopMovingOrSizing()
        local point, _, relative, x, y = frame:GetPoint(1)
        ns.db.point = { point, relative, x, y }
    end)
    T.Apply()
    f:SetBackdrop(T.DIALOG_BACKDROP)
    f:SetBackdropColor(1, 1, 1, 0.92)
    local solid = f:CreateTexture(nil, "BACKGROUND")
    solid:SetPoint("TOPLEFT", 11, -12)
    solid:SetPoint("BOTTOMRIGHT", -12, 11)
    self.solid = solid   -- coloured in ApplySettings, with the opacity setting
    -- The header plate with the addon's name, as on every Blizzard dialog.
    local plate = f:CreateTexture(nil, "OVERLAY")
    plate:SetTexture("Interface\\DialogFrame\\UI-DialogBox-Header")
    plate:SetSize(300, 64)
    plate:SetPoint("TOP", 0, 12)
    local plateText = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    plateText:SetPoint("TOP", plate, "TOP", 0, -14)
    plateText:SetText("Warpath")
    -- Light in the faction's colour falls on the header from above...
    local glow = f:CreateTexture(nil, "BORDER")
    glow:SetPoint("TOPLEFT", 11, -12)
    glow:SetPoint("TOPRIGHT", -12, -12)
    glow:SetHeight(46)
    T.Paint(function() T.Gradient(glow, "VERTICAL", T.accent[1], T.accent[2], T.accent[3], 0, 0.38) end)
    -- ...and a gold hairline closes it.
    local rule = f:CreateTexture(nil, "ARTWORK")
    rule:SetPoint("TOPLEFT", 14, -58)
    rule:SetPoint("TOPRIGHT", -14, -58)
    rule:SetHeight(1)
    rule:SetColorTexture(T.gold[1], T.gold[2], T.gold[3], 0.35)
    -- The faction crest next to the rank.
    -- A click on it swaps the window to the other faction's colours.
    local crest = CreateFrame("Button", nil, f)
    crest:SetSize(30, 30)
    crest:SetPoint("TOPLEFT", 18, -20)
    local emblem = crest:CreateTexture(nil, "ARTWORK")
    emblem:SetAllPoints()
    emblem:SetTexCoord(0.02, 0.62, 0.02, 0.62)
    local emblemGlow = crest:CreateTexture(nil, "HIGHLIGHT")
    emblemGlow:SetAllPoints()
    emblemGlow:SetTexCoord(0.02, 0.62, 0.02, 0.62)
    emblemGlow:SetBlendMode("ADD")
    emblemGlow:SetAlpha(0.35)
    T.Paint(function() emblem:SetTexture(T.crest); emblemGlow:SetTexture(T.crest) end)
    local function crestTip(button)
        local now = T.Faction()
        GameTooltip:SetOwner(button, "ANCHOR_BOTTOMRIGHT")
        GameTooltip:SetText(now .. " colours")
        GameTooltip:AddLine("Click for " .. (now == "Alliance" and "Horde" or "Alliance") .. " colours. The guide itself stays your character's.", 0.8, 0.8, 0.8, true)
        GameTooltip:Show()
    end
    crest:SetScript("OnClick", function(button)
        T.SetFaction(T.Faction() == "Alliance" and "Horde" or "Alliance")
        if button:IsMouseOver() then crestTip(button) end
    end)
    crest:SetScript("OnEnter", crestTip)
    crest:SetScript("OnLeave", function() GameTooltip:Hide() end)
    self.crest = crest
    f:SetScript("OnShow", function() ns.db.shown = true; T.Sound("IG_CHARACTER_INFO_OPEN"); ns:ReadState(); U:Refresh() end)
    f:SetScript("OnHide", function() ns.db.shown = false; T.Sound("IG_CHARACTER_INFO_CLOSE") end)
    tinsert(UISpecialFrames, "WarpathFrame")   -- Esc closes it
    self.frame = f

    -- A 22 px square centred in the header band, 12 px from its edges.
    local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    close:SetSize(22, 22)
    close:SetPoint("TOPRIGHT", -24, -24)
    ns.panels:Buttons(f, close)   -- the gear (settings) and the "i" (about) beside it

    self.rankText = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    self.rankText:SetPoint("TOPLEFT", 54, -20)
    self.rankSub = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    self.rankSub:SetPoint("TOPLEFT", 54, -40)
    self.rankSub:SetPoint("RIGHT", -116, 0)
    self.rankSub:SetJustifyH("LEFT")
    self.rankSub:SetWordWrap(false)

    -- The views, as a row of chips under the header.
    self.tabs = {}
    local tabX = 18
    local function tab(view, label, width)
        local chip = T.Chip(f, label, width, function() ns.db.view = view; self.scroll:SetVerticalScroll(0); U:Refresh() end)
        chip:SetPoint("TOPLEFT", tabX, -66)
        self.tabs[view] = chip
        tabX = tabX + width + 4
    end
    tab("setup", "Setup", 60)
    tab("route", "Route", 60)
    tab("rep", "Reputation", 84)
    tab("week", "This week", 78)
    tabX = tabX + 12   -- the battlegrounds stand a little apart
    for _, bg in ipairs(D.bgs) do tab(bg.key, bg.tab, 50) end

    -- Where you stand: rank bar, level gate, purse, reputations, the next step.
    local status = T.Well(f)
    status:SetPoint("TOPLEFT", 16, -94)
    status:SetPoint("TOPRIGHT", -16, -94)
    status:SetHeight(112)

    local bar = CreateFrame("StatusBar", nil, status)
    bar:SetPoint("TOPLEFT", 10, -10)
    bar:SetPoint("RIGHT", -10, 0)
    bar:SetHeight(12)
    bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
    T.Paint(function() bar:SetStatusBarColor(T.accent[1], T.accent[2], T.accent[3]) end)
    local barBack = bar:CreateTexture(nil, "BACKGROUND")
    barBack:SetPoint("TOPLEFT", -1, 1)
    barBack:SetPoint("BOTTOMRIGHT", 1, -1)
    barBack:SetColorTexture(T.edge[1], T.edge[2], T.edge[3], 0.35)
    bar:EnableMouse(true)
    bar:SetScript("OnEnter", ladderTooltip)
    bar:SetScript("OnLeave", function() GameTooltip:Hide() end)
    self.bar = bar

    local function line(y, template)
        local text = status:CreateFontString(nil, "OVERLAY", template or "GameFontHighlightSmall")
        text:SetPoint("TOPLEFT", 10, y)
        text:SetPoint("RIGHT", -10, 0)
        text:SetJustifyH("LEFT")
        text:SetWordWrap(false)
        return text
    end
    self.capText = line(-28)

    -- Purse and reputations as meters: honor, the four marks, then the four factions.
    local inner, gap = WIDTH - 32 - 20, 6
    local function meterRow(y, widths)
        local out, x = {}, 10
        for i, w in ipairs(widths) do
            local m = T.Meter(status, 14)
            m:SetPoint("TOPLEFT", x, y)
            m:SetWidth(w)
            out[i] = m
            x = x + w + gap
        end
        return out
    end
    local markW = 96
    local honorW = inner - #D.markOrder * (markW + gap)
    local widths = { honorW }
    for _ = 1, #D.markOrder do widths[#widths + 1] = markW end
    local top = meterRow(-44, widths)
    self.honorMeter, self.markMeters = top[1], {}
    for i, key in ipairs(D.markOrder) do self.markMeters[key] = top[i + 1] end
    local repW = (inner - (#D.repOrder - 1) * gap) / #D.repOrder
    widths = {}
    for _ = 1, #D.repOrder do widths[#widths + 1] = repW end
    local reps = meterRow(-63, widths)
    self.repMeters = {}
    for i, key in ipairs(D.repOrder) do
        self.repMeters[key] = reps[i]
        -- Hover for the number; click for that faction's plan.
        reps[i]:EnableMouse(true)
        reps[i]:SetScript("OnEnter", function(m)
            local rep = ns.state.rep[key] or {}
            GameTooltip:SetOwner(m, "ANCHOR_BOTTOM")
            GameTooltip:SetText(D.reps[key].name or D.reps[key].short, T.gold[1], T.gold[2], T.gold[3])
            if rep.standing and rep.value and rep.top then
                GameTooltip:AddLine(("%s: %s to the next standing"):format(D.STANDING[rep.standing] or "?", ns.Comma(math.max(0, rep.top - rep.value))), 1, 1, 1)
            end
            GameTooltip:AddLine("Click for the plan to raise it.", 0.8, 0.8, 0.8)
            GameTooltip:Show()
        end)
        reps[i]:SetScript("OnLeave", function() GameTooltip:Hide() end)
        reps[i]:SetScript("OnMouseUp", function()
            T.Sound("IG_CHARACTER_INFO_TAB")
            ns.db.repView = key
            U:Show("rep")
        end)
    end
    self.nextText = line(-88, "GameFontNormal")

    -- The list sits in its own well.
    local well = T.Well(f)
    well:SetPoint("TOPLEFT", 16, -(TOP - 4))
    well:SetPoint("BOTTOMRIGHT", -16, BOTTOM - 4)

    local scroll = CreateFrame("ScrollFrame", "WarpathScroll", f, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 22, -TOP)
    scroll:SetPoint("BOTTOMRIGHT", -46, BOTTOM)
    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(WIDTH - 68, 10)
    scroll:SetScrollChild(content)
    self.scroll, self.content = scroll, content
    ns.bgui:Create(content)

    -- Three outfits, in the order you get them: what the route has for your
    -- level today, then the blue set, then the epic set. All read at click
    -- time: the first follows your level, the other two your role.
    local previous
    local function tryButton(label, tip, ids)
        local button = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
        button:SetSize(128, 22)
        if previous then button:SetPoint("LEFT", previous, "RIGHT", 6, 0) else button:SetPoint("BOTTOMLEFT", 18, 18) end
        button:SetText(label)
        button:SetScript("OnClick", function()
            local list = ids()
            if list and #list > 0 then
                tryOnSet(list)
            else
                ns:Print("nothing to preview there for your class and role yet.")
            end
        end)
        button:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText(self:GetText())
            GameTooltip:AddLine(tip, 0.8, 0.8, 0.8, true)
            GameTooltip:Show()
        end)
        button:SetScript("OnLeave", function() GameTooltip:Hide() end)
        previous = button
        return button
    end
    self.tryNow = tryButton("Try on: my level", "The best piece on your route for each slot that your level lets you wear today. Changes as you level.",
        function() return ns:WearableAt(ns.state.level or 1) end)
    tryButton("Try on: blue set", "The level 55 honor set for your role.", function() return D.sets[1] and D.sets[1].ids end)
    tryButton("Try on: epic set", "The level 60 epic upgrades for your role.", function() return D.sets[2] and D.sets[2].ids end)
    local hint = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    hint:SetPoint("BOTTOMRIGHT", -22, 23)
    hint:SetText("hover the bar for the rank ladder")

    self:ApplySettings()
end

function U:ApplySettings()
    local f = self.frame
    if not f then return end
    f:SetScale(ns.db.scale or 1)
    local alpha = ns.db.alpha or 0.92
    f:SetBackdropColor(1, 1, 1, alpha)
    self.solid:SetColorTexture(0.035, 0.025, 0.025, alpha * 0.85)
    f:ClearAllPoints()
    local p = ns.db.point
    if p then f:SetPoint(p[1], UIParent, p[2], p[3], p[4]) else f:SetPoint("CENTER", 0, 20) end
    f:SetShown(ns.db.shown)
end

function U:Toggle()
    if not self.frame then return end
    local show = not self.frame:IsShown()
    -- Settings can pin the view /wp opens on; "last" leaves it where it was.
    local open = ns.db.openOn
    if show and open and open ~= "last" and ns.db.setupDone then ns.db.view = open end
    self.frame:SetShown(show)
end

function U:Show(view)
    if not self.frame then return end
    ns.db.view = view
    self.frame:Show()
    self:Refresh()
end

local function duration(seconds)
    local days, hours = math.floor(seconds / 86400), math.floor(seconds % 86400 / 3600)
    return days > 0 and ("%dd %dh"):format(days, hours) or ("%dh %dm"):format(hours, math.floor(seconds % 3600 / 60))
end

local function markIcon(key)
    return (C_Item.GetItemIconByID and C_Item.GetItemIconByID(D.marks[key].id)) or QUESTION_MARK
end

local RED, GREEN, GOLD = "|cffff5555", "|cff40ff40", "|cffffd100"

-- The "This week" view: every counter against its ceiling, what to farm,
-- how each reputation is earned, and where to go. Returns a list of
-- { phase = {...} } and info entries for the row renderer.
function U:WeekEntries()
    local S, c, week = ns.state, ns:Caps(), ns.db.week
    local out = {}
    local function head(title, blurb) out[#out + 1] = { phase = { title = title, blurb = blurb } } end
    local function add(info) out[#out + 1] = info end

    -- 1. Caps -----------------------------------------------------------
    head("THIS WEEK - everything against its ceiling",
        (S.resetIn and ("Weekly reset in %s. "):format(duration(S.resetIn)) or "")
        .. ("Earned this week: +%s rank points, +%s honor, %d matches (%d wins)."):format(
            ns.Comma(week.rp), ns.Comma(week.honor), week.games, week.wins))

    local reason = c.limit == "level"
        and ("Rank %d is your ceiling until level %d"):format(c.capRank, D.LevelForRank(c.capRank + 1))
        or ("Rank %d is this week's season ceiling - it rises at the reset"):format(c.capRank)
    if c.capRank >= 14 then reason = "No ceiling left but Rank 14 itself" end
    local games = math.ceil(c.rpRoom / c.avgRP)
    add({
        icon = ("Interface\\PvPRankBadges\\PvPRank%02d"):format(math.max(1, math.min(14, c.capRank))),
        title = ("Rank points  %s / %s"):format(ns.Comma(S.rankTotal or 0), ns.Comma(c.rpCap)),
        sub = reason .. ". Points earned past it are thrown away.",
        status = c.rpRoom > 0 and ("%s%s left|r\n~%d wins or %d games"):format(GOLD, ns.Comma(c.rpRoom), math.ceil(c.rpRoom / 100), games)
            or (RED .. "CAPPED|r\nmore matches = honor only"),
        bad = c.rpRoom == 0,
        tip = { "Win 100 / loss 25 rank points in Warsong Gulch, Arathi Basin and Darkspear Islands. Alterac Valley gives none.",
                "The season ceiling this week is Rank " .. tostring(S.weekCap or "?") .. "; level gates are 3 (below 40), 5 (below 50), 7 (below 60)." },
    })

    if S.honor then
        local perGame = c.avgHonor and ("~%d matches at your %s per match"):format(math.ceil(c.honorRoom / c.avgHonor), ns.Comma(c.avgHonor))
            or "per-match average appears after your next battleground"
        add({
            icon = "Interface\\Icons\\INV_BannerPVP_01",
            title = ("Honor  %s / %s"):format(ns.Comma(S.honor), ns.Comma(D.HONOR_CAP)),
            sub = "Honor has NO weekly limit - only this purse. Anything past 25,000 is lost, so spend before you fill it.",
            status = c.honorRoom > 0 and ("%s%s more fits|r\n%s"):format(GREEN, ns.Comma(c.honorRoom), perGame) or (RED .. "FULL - spend or stop|r"),
            bad = c.honorRoom == 0,
        })
    else
        add({ icon = "Interface\\Icons\\INV_BannerPVP_01", title = "Honor  ?", status = RED .. "unknown|r",
              sub = "The game hasn't told me your honor yet. Open any PvP vendor once (Hall of Legends), or type /wp honor 12345." })
    end

    for _, key in ipairs(D.markOrder) do
        if key ~= "av" or S.level >= 51 then
            local have = S.marks[key] or 0
            local room = D.MARK_CAP - have
            local needed, parts = ns:MarksNeeded(key)
            local status
            if room <= 0 then
                status = RED .. "FULL|r\nturn in 3 before you queue"
            elseif room < 3 then
                status = ("%sroom for %d|r\na win (3) overflows - turn in 3"):format(RED, room)
            else
                status = ("%sroom for %d|r\n%d wins before full"):format(GREEN, room, math.floor(room / 3))
            end
            add({
                icon = markIcon(key),
                title = ("%s marks  %d / %d"):format(D.repSources[key].bg, have, D.MARK_CAP),
                sub = (needed > 0 and ("Route still needs %d: %s. "):format(needed, parts) or "Nothing left on the route needs these. ")
                    .. ("This week +%d."):format(week.marks[key] or 0),
                status = status, bad = room < 3,
                tip = { "3 marks per win, 1 per loss. Spare marks: 3 at the Horde Warbringer = reputation" .. (S.level < 50 and " and XP." or ".") },
            })
        end
    end

    -- 2. What to farm ---------------------------------------------------
    head("WHAT TO FARM NOW", "Worked out from the caps above and the next items on your route.")
    local best, why = ns:BestQueue()
    if best then
        add({ icon = markIcon(best), good = true,
              title = "Queue " .. D.repSources[best].bg,
              sub = why, status = GREEN .. "best queue now|r",
              tip = D.repSources[best].lines })
    end
    for _, key in ipairs(D.markOrder) do
        local have = S.marks[key] or 0
        if have > D.MARK_CAP - 3 and (key ~= "av" or S.level >= 58) then
            local horde = ns.profile.faction == "Horde"
            add({ icon = markIcon(key), bad = true, place = horde and D.vendors[1] or nil,
                  title = ("Turn in 3 %s marks at the %s"):format(D.marks[key].short,
                      horde and "Horde Warbringer" or "Alliance Brigadier General (Ironforge 69.8, 89.4)"),
                  sub = ("You hold %d of %d: the next win would waste marks. 3 marks = +%d %s reputation%s."):format(
                      have, D.MARK_CAP, D.repSources[key].turnin, D.reps[key].short, S.level < 50 and " and XP" or ""),
                  status = GOLD .. "do before queueing|r" })
        end
    end
    if c.rpRoom == 0 and c.limit == "level" then
        add({ icon = "Interface\\Icons\\INV_Misc_Note_01", bad = true,
              title = ("Level to %d - your rank points are being wasted"):format(D.LevelForRank(c.capRank + 1)),
              sub = "Battlegrounds now only pay honor and marks. Mark turn-ins give XP at 40-49; otherwise quest or run Zul'Farrak.",
              status = GOLD .. "rank is stuck|r" })
    elseif c.rpRoom > 0 and c.rpRoom <= 300 then
        add({ icon = "Interface\\Icons\\INV_Misc_Note_01",
              title = ("Only %s rank points to the ceiling"):format(ns.Comma(c.rpRoom)),
              sub = "After that, queue for honor and marks only, or switch to leveling.", status = GOLD .. "almost capped|r" })
    end
    if c.honorRoom and c.honorRoom < 3000 then
        local step = ns:NextStep()
        add({ icon = "Interface\\Icons\\INV_BannerPVP_01", bad = true, title = "Honor purse nearly full",
              sub = (step and step.honor) and ("Spend it: " .. step.name .. " costs " .. ns.Comma(step.honor) .. ".")
                  or "Nothing on the route costs honor right now - stop farming honor and level instead.",
              status = GOLD .. "spend or stop|r" })
    end

    -- Reputation factions, vendors and turn-ins below are Horde-side.
    if ns.profile.faction ~= "Horde" then return out end

    -- 3. Reputation -----------------------------------------------------
    head("REPUTATION - what you need and how to earn it", "Hover a line for every source. Turn-ins are at the Horde Warbringer.")
    for _, key in ipairs(D.repOrder) do
        if key ~= "av" or S.level >= 51 then
            local rep, source, goal = S.rep[key] or {}, D.repSources[key], ns:RepGoal(key)
            local standing = rep.standing and (D.STANDING[rep.standing] or "Hostile") or "not met"
            local sub, status = "Nothing left on the route needs this reputation.", "|cff888888done|r"
            if goal then
                local missing = rep.value and math.max(0, D.REP_TOTAL[goal.rep[2]] - rep.value) or nil
                sub = ("%s unlocks %s%s."):format(D.STANDING[goal.rep[2]], goal.name, goal.optional and " (optional)" or "")
                if missing then
                    -- A match averages 2 marks (3 win / 1 loss) = two thirds of a turn-in, plus in-match reputation.
                    local perMatch = source.game + source.turnin * 2 / 3
                    status = ("%s%s reputation to go|r\n~%d matches, turning marks in"):format(GOLD, ns.Comma(missing), math.ceil(missing / perMatch))
                else
                    status = GOLD .. "progress unknown|r"
                end
            end
            add({ icon = "Interface\\Icons\\INV_Misc_Note_02",
                  title = ("%s: %s%s"):format(D.reps[key].name, standing,
                      (rep.value and rep.top) and (" %s / %s"):format(ns.Comma(rep.value), ns.Comma(rep.top)) or ""),
                  sub = sub, status = status, tip = source.lines })
        end
    end

    -- 4. Where to go ----------------------------------------------------
    head("WHERE TO GO - click a line for a map pin", "Vendors, turn-ins and battleground entrances for your level.")
    for _, place in ipairs(D.vendors) do
        if S.level >= (place.minLevel or 0) then
            add({ icon = "Interface\\Icons\\INV_Misc_Map_01", place = place,
                  title = place.name, sub = place.sells,
                  status = ("%s\n%.1f, %.1f"):format(place.zone, place.x, place.y) })
        end
    end
    return out
end

-- The Setup tab: role choice, what this class gets, and the few options.
function U:SetupEntries()
    local p, S = ns.profile, ns.state
    local out = {}
    local function head(title, blurb) out[#out + 1] = { phase = { title = title, blurb = blurb } } end
    local function add(info) out[#out + 1] = info end
    local classIcon = "Interface\\Icons\\ClassIcon_" .. p.class

    head("SETUP - who is this guide for?",
        ("Detected: level %d %s %s %s. Those are read from the character; the role is your choice and can be changed any time."):format(
            S.level, p.faction, p.raceName, p.className))
    for _, info in ipairs(p.kit.roles) do
        local selected = info.key == p.role
        add({ icon = p.hasKit and classIcon or "Interface\\Icons\\INV_Misc_Note_01",
              title = info.label, sub = info.sub, good = selected,
              status = selected and (GREEN .. "selected|r") or "|cff888888click to choose|r",
              onClick = function() ns:SetRole(info.key) end })
    end

    head("WHAT YOU GET", "How much of Warpath is written for this class and role.")
    local route, routeStatus
    if p.faction ~= "Horde" then
        route, routeStatus = "Honor-vendor route only (trinket, cloak, neck, class set, epic upgrades). Alliance item IDs are less checked - open the vendor once to correct them. No reputation gear yet.", GOLD .. "honor vendor|r"
    elseif p.hasKit and (p.kit.weapons or p.kit.text) then
        route, routeStatus = "Full route: the class honor set in buy order, epic upgrades by rank, weapons and the class's reputation gear.", GREEN .. "full|r"
    else
        route, routeStatus = p.hasKit and "The class honor set in buy order with epic upgrades by rank, plus the shared trinkets. Weapons and reputation gear for this class are not listed yet."
            or "Ranks, banks, shared trinkets and per-slot prices. No item list for this class yet - the vendor shows the pieces.", GOLD .. "set + basics|r"
    end
    add({ icon = "Interface\\Icons\\INV_Chest_Plate16", title = "Gear route", sub = route, status = routeStatus })
    local dedicated = ns.bgui:HasNotesFor(p.bg)
    add({ icon = "Interface\\Icons\\INV_Misc_Map_01", title = "Battleground tabs",
          sub = (dedicated and "Maps, routes and notes written for your role." or "Maps, routes and general notes; no role-specific notes for this class yet.")
              .. (p.faction ~= "Horde" and " Markers and routes are drawn from the Horde side." or ""),
          status = dedicated and (GREEN .. "role notes|r") or (GOLD .. "general notes|r") })
    add({ icon = "Interface\\Icons\\INV_BannerPVP_01", title = "Tracking",
          sub = "Rank points, honor and marks against their caps, the weekly ledger, and your record per battleground. Works for every class and both factions.",
          status = GREEN .. "always on|r" })

    head("OPTIONS", "")
    add({ icon = "Interface\\Buttons\\UI-OptionsButton", title = "Settings live under the gear",
          sub = "Opacity, window size, the login reminder, what /wp opens on and the clean-up buttons: the gear at the top right. The i beside it says who made this.",
          status = "|cff888888click|r",
          onClick = function() ns.panels:Toggle("settings") end })

    head("READY", "")
    add({ icon = "Interface\\RaidFrame\\ReadyCheck-Ready", title = "Open my route", good = true,
          sub = ("Build the route for %s - %s and start."):format(p.className, p.roleInfo.label),
          status = GREEN .. "go|r",
          onClick = function() ns.db.setupDone = true; U:Show("route") end })
    return out
end

function U:Refresh()
    if not (self.frame and self.frame:IsShown()) then return end
    self:RefreshHeader()
    local view = ns.db.view or "route"
    for name, tab in pairs(self.tabs) do tab:SetSelected(name == view) end

    local S = ns.state
    local currentPhase
    for _, phase in ipairs(D.phases) do
        if S.level >= phase.minLevel then currentPhase = phase end
    end

    local i, y, width = 0, 0, self.content:GetWidth()
    local function place(height)
        i = i + 1
        local row = self:Row(i)
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", 0, -y)
        row:SetWidth(width)
        row:Show()
        y = y + height + 2
        return row
    end

    local bg = ns.bgui:ByKey(view)
    -- The Rep tab borrows the battleground canvas for its own maps.
    local repMap = view == "rep" and ns.rep:MapObject(ns.rep:Selected()) or nil
    ns.bgui.frame:SetShown(bg ~= nil or repMap ~= nil)
    if view == "rep" then
        if repMap then
            ns.bgui.frame:ClearAllPoints()
            ns.bgui.frame:SetPoint("TOPLEFT", 4, -4)
            ns.bgui.frame:SetWidth(width - 8)
            y = ns.bgui:Draw(repMap) + 10
        end
        for _, entry in ipairs(ns.rep:Entries()) do
            if entry.phase then
                y = y + 6
                fillPhase(place(PHASE_H), entry.phase, false)
            else
                fillInfo(place(INFO_H), entry)
            end
        end
    elseif bg then
        -- Map + record on top, then the routes and notes as ordinary rows.
        ns.bgui.frame:ClearAllPoints()
        ns.bgui.frame:SetPoint("TOPLEFT", 4, -4)
        ns.bgui.frame:SetWidth(width - 8)
        y = ns.bgui:Draw(bg) + 10
        for _, entry in ipairs(ns.bgui:Entries(bg)) do
            if entry.phase then
                y = y + 6
                fillPhase(place(PHASE_H), entry.phase, false)
            else
                fillInfo(place(INFO_H), entry)
            end
        end
    elseif view == "week" or view == "setup" then
        for _, entry in ipairs(view == "week" and self:WeekEntries() or self:SetupEntries()) do
            if entry.phase then
                y = y + (i > 0 and 6 or 0)
                fillPhase(place(PHASE_H), entry.phase, false)
            else
                fillInfo(place(INFO_H), entry)
            end
        end
    else
        for _, phase in ipairs(D.phases) do
            fillPhase(place(PHASE_H), phase, phase == currentPhase)
            local n = 0
            for _, step in ipairs(phase.steps) do
                if not step.optional then n = n + 1 end
                fillStep(place(STEP_H), step, n)
            end
            y = y + 6
        end
    end
    for extra = i + 1, #self.rows do self.rows[extra]:Hide() end
    self.content:SetHeight(y)
end
