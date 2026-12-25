local _, ns = ...

-- =====================================================================
-- Warpath :: UI
-- One window: live status on top (rank, honor, marks, reputation, the
-- next step), the whole route below. Rows: hover = item tooltip + why,
-- click = dressing room, shift-click = chat link, right-click = done.
-- Nothing here is secure, so it can stay open in combat.
-- =====================================================================

local D = ns.data
local U = { rows = {} }
ns.ui = U

local WIDTH, HEIGHT, TOP, BOTTOM = 640, 580, 132, 34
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
local function rowEnter(row)
    local step = row.step
    if not step then return end
    row.hover:Show()
    GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
    if step.kind == "item" and step.id then
        GameTooltip:SetHyperlink("item:" .. step.id)
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("Warpath", 1, 0.49, 0.04)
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
    row.hover:SetColorTexture(1, 1, 1, 0.08)
    row.hover:Hide()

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

local function fillPhase(row, phase, current)
    row.step, row.result = nil, nil
    row.icon:Hide()
    row.status:SetText(current and "|cff40ff40you are here|r" or "")
    row.title:ClearAllPoints()
    row.title:SetPoint("TOPLEFT", 8, -8)
    row.title:SetPoint("RIGHT", row.status, "LEFT", -6, 0)
    row.title:SetText("|cffff7d0a" .. phase.title .. "|r")
    row.sub:SetPoint("RIGHT", -8, 0)
    row.sub:SetWordWrap(true)
    row.sub:SetMaxLines(2)
    row.sub:SetText(phase.blurb)
    row.band:SetColorTexture(1, 0.49, 0.04, current and 0.22 or 0.10)
    row:SetAlpha(1)
    row:SetHeight(PHASE_H)
    row:EnableMouse(false)
end

local function fillStep(row, step, n)
    local r = ns:Evaluate(step)
    row.step, row.result = step, r
    row:EnableMouse(true)
    row:SetHeight(STEP_H)
    row.icon:Show()
    row.icon:SetTexture(stepIcon(step))
    row.title:ClearAllPoints()
    row.title:SetPoint("TOPLEFT", row.icon, "TOPRIGHT", 8, 0)
    row.title:SetPoint("RIGHT", row.status, "LEFT", -6, 0)
    row.sub:SetPoint("RIGHT", row.status, "LEFT", -6, 0)
    row.sub:SetWordWrap(false)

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
    row.band:SetColorTexture(0.1, 0.6, 0.1, r.status == "ready" and 0.25 or 0)
    row:SetAlpha((r.status == "done" or r.status == "out") and 0.5 or (r.status == "later" and 0.8 or 1))
end

-- ---------------------------------------------------------------------
-- Header
-- ---------------------------------------------------------------------
local function ladderTooltip(owner)
    local S = ns.state
    GameTooltip:SetOwner(owner, "ANCHOR_BOTTOM")
    GameTooltip:AddLine("Horde rank ladder (season rank points)", 1, 0.49, 0.04)
    for i, rank in ipairs(D.ranks) do
        local r, g, b = 0.6, 0.6, 0.6
        if i <= S.rank then r, g, b = 0.35, 0.8, 0.35 elseif i == S.rank + 1 then r, g, b = 1, 1, 1 end
        GameTooltip:AddDoubleLine(("%d. %s - %s"):format(i, rank.title, rank.unlock), ns.Comma(rank.total), r, g, b, r, g, b)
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
        self.rankText:SetText("|cffff5555Rank not readable from the game yet|r - open your character's PvP tab once, then /wp")
        self.bar:SetValue(0)
    elseif nextRank then
        local floor = rank and rank.total or 0
        self.rankText:SetText(("Rank %d  |cffffffff%s|r     %s / %s rank points to %s"):format(
            S.rank, rank and rank.title or "Unranked", ns.Comma(total), ns.Comma(nextRank.total), nextRank.title))
        self.bar:SetMinMaxValues(0, nextRank.total - floor)
        self.bar:SetValue(total - floor)
    else
        self.rankText:SetText("Rank 14  |cffffffffHigh Warlord|r - ladder complete")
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

    local honor
    if S.honor then
        local hex = S.honor >= D.HONOR_CAP and "ffff5555" or (S.honor >= D.HONOR_CAP * 0.9 and "ffffd100" or "ffffffff")
        honor = ("Honor |c%s%s|r / %s"):format(hex, ns.Comma(S.honor), ns.Comma(D.HONOR_CAP))
    else
        honor = "Honor |cffff5555?|r (open a PvP vendor, or /wp honor N)"
    end
    local marks = {}
    for _, key in ipairs(D.markOrder) do
        local have = S.marks[key] or 0
        marks[#marks + 1] = ("%s |c%s%d|r/%d"):format(D.marks[key].short, have >= D.MARK_CAP and "ffff5555" or "ffffffff", have, D.MARK_CAP)
    end
    self.purse:SetText(honor .. "     Marks: " .. table.concat(marks, "  "))

    local reps = {}
    for _, key in ipairs(D.repOrder) do
        local standing = S.rep[key] and S.rep[key].standing
        reps[#reps + 1] = ("%s |cffffffff%s|r"):format(D.reps[key].short, standing and (D.STANDING[standing] or (standing < 4 and "Hostile" or "?")) or "-")
    end
    self.repText:SetText("Reputation: " .. table.concat(reps, "   "))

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
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", function(frame)
        frame:StopMovingOrSizing()
        local point, _, relative, x, y = frame:GetPoint(1)
        ns.db.point = { point, relative, x, y }
    end)
    f:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        edgeSize = 14, insets = { left = 3, right = 3, top = 3, bottom = 3 },
    })
    f:SetBackdropColor(0.04, 0.04, 0.05, 0.94)
    f:SetBackdropBorderColor(1, 0.49, 0.04, 0.9)
    f:SetScript("OnShow", function() ns.db.shown = true; ns:ReadState(); U:Refresh() end)
    f:SetScript("OnHide", function() ns.db.shown = false end)
    tinsert(UISpecialFrames, "WarpathFrame")   -- Esc closes it
    self.frame = f

    local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -2, -2)

    local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 12, -10)
    title:SetText(("|cffff7d0aWarpath|r  -  %s's PvP route"):format(UnitName("player") or "your"))

    self.rankText = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    self.rankText:SetPoint("TOPLEFT", 12, -34)

    local bar = CreateFrame("StatusBar", nil, f)
    bar:SetPoint("TOPLEFT", 12, -52)
    bar:SetPoint("RIGHT", -12, 0)
    bar:SetHeight(10)
    bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
    bar:SetStatusBarColor(1, 0.49, 0.04)
    local barBack = bar:CreateTexture(nil, "BACKGROUND")
    barBack:SetAllPoints()
    barBack:SetColorTexture(1, 1, 1, 0.1)
    bar:EnableMouse(true)
    bar:SetScript("OnEnter", ladderTooltip)
    bar:SetScript("OnLeave", function() GameTooltip:Hide() end)
    self.bar = bar

    local function line(y, template)
        local text = f:CreateFontString(nil, "OVERLAY", template or "GameFontHighlightSmall")
        text:SetPoint("TOPLEFT", 12, y)
        text:SetPoint("RIGHT", -12, 0)
        text:SetJustifyH("LEFT")
        text:SetWordWrap(false)
        return text
    end
    self.capText = line(-66)
    self.purse = line(-82)
    self.repText = line(-97)
    self.nextText = line(-113, "GameFontNormal")

    local scroll = CreateFrame("ScrollFrame", "WarpathScroll", f, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 8, -TOP)
    scroll:SetPoint("BOTTOMRIGHT", -30, BOTTOM)
    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(WIDTH - 40, 10)
    scroll:SetScrollChild(content)
    self.scroll, self.content = scroll, content

    local previous
    for _, set in ipairs(D.sets) do
        local button = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
        button:SetSize(128, 22)
        if previous then button:SetPoint("LEFT", previous, "RIGHT", 6, 0) else button:SetPoint("BOTTOMLEFT", 10, 7) end
        button:SetText(set.label)
        button:SetScript("OnClick", function() tryOnSet(set.ids) end)
        previous = button
    end
    local hint = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    hint:SetPoint("BOTTOMRIGHT", -12, 12)
    hint:SetText("hover the bar for the rank ladder")

    self:ApplySettings()
end

function U:ApplySettings()
    local f = self.frame
    if not f then return end
    f:SetScale(ns.db.scale or 1)
    f:ClearAllPoints()
    local p = ns.db.point
    if p then f:SetPoint(p[1], UIParent, p[2], p[3], p[4]) else f:SetPoint("CENTER", 0, 20) end
    f:SetShown(ns.db.shown)
end

function U:Toggle()
    if not self.frame then return end
    self.frame:SetShown(not self.frame:IsShown())
end

function U:Refresh()
    if not (self.frame and self.frame:IsShown()) then return end
    self:RefreshHeader()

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

    for _, phase in ipairs(D.phases) do
        fillPhase(place(PHASE_H), phase, phase == currentPhase)
        local n = 0
        for _, step in ipairs(phase.steps) do
            if not step.optional then n = n + 1 end
            fillStep(place(STEP_H), step, n)
        end
        y = y + 6
    end
    for extra = i + 1, #self.rows do self.rows[extra]:Hide() end
    self.content:SetHeight(y)
end
