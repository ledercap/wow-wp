local addonName, ns = ...

-- =====================================================================
-- Warpath :: Panels
-- The two corner panels of the window: Settings (the gear) and About
-- (the "i"). Same build as WoW AI's: sliders, tick boxes, one pick list,
-- all applied as you touch them. Only one panel is open at a time.
-- =====================================================================

local T = ns.theme
local P = {}
ns.panels = P

local W = 280

-- Everything by the same author, shown on the About panel of each of them.
-- One line here adds an addon to the list.
P.ADDONS = {
    { name = "Warpath", folder = "Warpath", command = "/wp", url = "github.com/ledercap/wow-wp",
      blurb = "PvP rank and gear guide: what to buy and in what order, caps, battleground maps, reputation plans." },
    { name = "WoW AI", folder = "WoWAI", command = "/ai", url = "github.com/ledercap/wow-ai",
      blurb = "Talk to Claude and other coding agents from inside the game: ask about your character, make macros, build addons." },
}
P.AUTHOR = "Hadrian Maarlowe"
P.AUTHOR_LINE = "Horde warrior of <Blood n Honor>. I build addons for WoW: Forever. Ideas and bug reports are welcome: whisper or mail me in game."

local function meta(folder, field)
    local get = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
    return get and get(folder, field) or nil
end

local function loaded(folder)
    local is = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
    return is and is(folder) and true or false
end

-- A solid, gold-bordered panel hanging under the header's buttons.
local function panel(f, name, title)
    local p = CreateFrame("Frame", name, f, "BackdropTemplate")
    p:SetFrameStrata("DIALOG")
    p:SetToplevel(true)
    p:SetPoint("TOPRIGHT", f, "TOPRIGHT", -14, -62)
    T.Skin(p, "window", 1, "frame", 16)
    local solid = p:CreateTexture(nil, "BACKGROUND", nil, -8)
    solid:SetPoint("TOPLEFT", 4, -4)
    solid:SetPoint("BOTTOMRIGHT", -4, 4)
    solid:SetColorTexture(0.05, 0.035, 0.035, 1)
    p:EnableMouse(true)
    p:Hide()
    local head = p:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    head:SetPoint("TOPLEFT", 16, -14)
    head:SetText(title)
    local close = CreateFrame("Button", nil, p, "UIPanelCloseButton")
    close:SetSize(24, 24)
    close:SetPoint("TOPRIGHT", -4, -4)
    close:SetScript("OnClick", function() p:Hide() end)
    p.refreshers = {}
    function p.Refresh()
        for _, fn in ipairs(p.refreshers) do fn() end
    end
    return p
end

function P:Toggle(which)
    for name, p in pairs({ settings = self.settings, about = self.about }) do
        if name == which and p then
            local show = not p:IsShown()
            if show then p.Refresh() end
            p:SetShown(show)
        elseif p then
            p:Hide()
        end
    end
end

-- ---------------------------------------------------------------------
-- Settings
-- ---------------------------------------------------------------------
P.OPEN_ON = { "last", "route", "week", "rep" }
P.OPEN_LABEL = { last = "Where I left it", route = "The route", week = "This week", rep = "Reputation" }

function P:BuildSettings(f)
    local p = panel(f, "WarpathSettings", "Settings")
    self.settings = p
    local y = 40

    -- live = false applies when the mouse lets go (the window size: resizing
    -- the window under the cursor mid-drag would move the slider away from it).
    local function slider(label, min, max, step, get, set, live)
        local name = p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        name:SetPoint("TOPLEFT", 16, -y)
        name:SetText(label)
        local value = p:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        value:SetPoint("TOPRIGHT", -16, -y)
        local function fmt(v) return math.floor(v * 100 + 0.5) .. "%" end
        local sl = CreateFrame("Slider", nil, p, "BackdropTemplate")
        sl:SetOrientation("HORIZONTAL")
        sl:SetSize(W - 32, 16)
        sl:SetPoint("TOPLEFT", 16, -y - 15)
        sl:SetBackdrop({
            bgFile = "Interface\\Buttons\\UI-SliderBar-Background",
            edgeFile = "Interface\\Buttons\\UI-SliderBar-Border",
            tile = true, tileSize = 8, edgeSize = 8,
            insets = { left = 3, right = 3, top = 6, bottom = 6 },
        })
        sl:SetThumbTexture("Interface\\Buttons\\UI-SliderBar-Button-Horizontal")
        sl:SetMinMaxValues(min, max)
        sl:SetValueStep(step)
        if sl.SetObeyStepOnDrag then sl:SetObeyStepOnDrag(true) end
        sl:EnableMouse(true)
        sl:SetScript("OnValueChanged", function(self, v)
            if not v then return end
            v = math.floor(v / step + 0.5) * step
            value:SetText(fmt(v))
            if self.loading then return end
            if live then set(v) else self.pending = v end
        end)
        sl:SetScript("OnMouseUp", function(self)
            if self.pending then set(self.pending); self.pending = nil end
        end)
        p.refreshers[#p.refreshers + 1] = function()
            sl.loading = true
            sl:SetValue(get())
            value:SetText(fmt(get()))
            sl.loading = nil
        end
        y = y + 42
        return sl
    end

    local function check(label, tip, get, set)
        local cb = CreateFrame("CheckButton", nil, p, "UICheckButtonTemplate")
        cb:SetSize(24, 24)
        cb:SetPoint("TOPLEFT", 12, -y + 4)
        local text = p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        text:SetPoint("LEFT", cb, "RIGHT", 2, 0)
        text:SetText(label)
        -- From the setting, not the button: the click then always means "the other one".
        cb:SetScript("OnClick", function(self)
            local v = not get()
            set(v)
            self:SetChecked(v)
        end)
        cb:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_LEFT")
            GameTooltip:SetText(label)
            GameTooltip:AddLine(tip, 0.8, 0.8, 0.8, true)
            GameTooltip:Show()
        end)
        cb:SetScript("OnLeave", function() GameTooltip:Hide() end)
        p.refreshers[#p.refreshers + 1] = function() cb:SetChecked(get() and true or false) end
        y = y + 24
        return cb
    end

    p.opacity = slider("Background opacity", 0.2, 1, 0.05,
        function() return ns.db.alpha or 0.92 end,
        function(v) ns.db.alpha = v; ns.ui:ApplySettings() end, true)
    p.scale = slider("Window size", 0.6, 1.6, 0.05,
        function() return ns.db.scale or 1 end,
        function(v) ns.db.scale = v; ns.ui:ApplySettings() end, false)
    y = y + 2

    p.checks = {
        greet = check("Next step in chat at login", "One chat line when you log in, saying what to do next on your route.",
            function() return ns.db.greet end, function(v) ns.db.greet = v end),
        combat = check("Hide in combat", "The window closes when a fight starts and comes back after.",
            function() return ns.db.combatHide end, function(v) ns.db.combatHide = v end),
        lock = check("Lock the window in place", "Dragging no longer moves it.",
            function() return ns.db.locked end, function(v) ns.db.locked = v; ns.ui:ApplySettings() end),
    }
    y = y + 8

    -- Which view /wp opens on: every choice on show, one ticked.
    local name = p:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    name:SetPoint("TOPLEFT", 16, -y)
    name:SetText("/wp opens on")
    y = y + 18
    p.openOn = {}
    for _, mode in ipairs(P.OPEN_ON) do
        local cb = CreateFrame("CheckButton", nil, p, "UIRadioButtonTemplate")
        cb:SetSize(16, 16)
        cb:SetPoint("TOPLEFT", 18, -y)
        local text = p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        text:SetPoint("LEFT", cb, "RIGHT", 6, 0)
        text:SetText(P.OPEN_LABEL[mode])
        cb:SetScript("OnClick", function()
            ns.db.openOn = mode
            p.Refresh()
        end)
        local hit = CreateFrame("Button", nil, p)   -- the label is part of the target
        hit:SetPoint("TOPLEFT", cb, "TOPRIGHT", 0, 2)
        hit:SetPoint("BOTTOMRIGHT", text, "BOTTOMRIGHT", 4, -2)
        hit:SetScript("OnClick", function() cb:GetScript("OnClick")(cb) end)
        p.openOn[mode] = cb
        y = y + 20
    end
    p.refreshers[#p.refreshers + 1] = function()
        for mode, cb in pairs(p.openOn) do cb:SetChecked((ns.db.openOn or "last") == mode) end
    end
    y = y + 12

    -- Things you do once in a while.
    p.actions = {}
    local function action(label, tip, onClick)
        local b = CreateFrame("Button", nil, p, "UIPanelButtonTemplate")
        b:SetSize(W - 32, 22)
        b:SetPoint("TOPLEFT", 16, -y)
        b:SetText(label)
        b:SetScript("OnClick", onClick)
        b:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_LEFT")
            GameTooltip:SetText(label)
            GameTooltip:AddLine(tip, 0.8, 0.8, 0.8, true)
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function() GameTooltip:Hide() end)
        p.actions[#p.actions + 1] = b
        y = y + 26
    end
    action("Change my role", "Open the Setup tab, where the role is chosen.",
        function() p:Hide(); ns.ui:Show("setup") end)
    action("Clear my check-marks", "Forget every step you marked done with right-click. Items you own stay done.",
        function() wipe(ns.db.done); ns:Print("check-marks cleared."); ns.ui:Refresh() end)
    action("Clear map marker corrections", "Put every battleground marker back where Warpath shipped it (undoes /wp fix).",
        function() wipe(ns.db.fixes); ns:Print("marker corrections cleared."); ns.ui:Refresh() end)
    action("Reset window position and size", "Back to the middle of the screen at 100%.",
        function() ns.db.point, ns.db.scale = nil, 1; ns.ui:ApplySettings(); p.Refresh() end)
    y = y + 10
    p:SetSize(W, y)
end

-- ---------------------------------------------------------------------
-- About
-- ---------------------------------------------------------------------
function P:BuildAbout(f)
    local p = panel(f, "WarpathAbout", "About")
    self.about = p
    local y = 40

    local function text(template, str, gap)
        local fs = p:CreateFontString(nil, "OVERLAY", template)
        fs:SetPoint("TOPLEFT", 16, -y)
        fs:SetWidth(W - 32)
        fs:SetJustifyH("LEFT")
        fs:SetWordWrap(true)
        fs:SetText(str)
        y = y + math.max(fs:GetStringHeight() or 0, 12) + (gap or 6)
        return fs
    end
    local function rule()
        local r = p:CreateTexture(nil, "ARTWORK")
        r:SetPoint("TOPLEFT", 16, -y)
        r:SetSize(W - 32, 1)
        r:SetColorTexture(T.gold[1], T.gold[2], T.gold[3], 0.3)
        y = y + 10
    end

    local crest = p:CreateTexture(nil, "ARTWORK")
    crest:SetSize(34, 34)
    crest:SetPoint("TOPRIGHT", -18, -34)
    crest:SetTexture(T.HORDE_CREST)   -- the author's own colours, whichever side the window wears
    crest:SetTexCoord(0.02, 0.62, 0.02, 0.62)

    p.title = text("GameFontNormalLarge", ("Warpath |cff999999%s|r"):format(meta(addonName, "Version") or ""), 2)
    p.by = text("GameFontHighlightSmall", "by |cffffd14d" .. P.AUTHOR .. "|r", 8)
    p.author = text("GameFontDisableSmall", P.AUTHOR_LINE, 10)
    rule()
    text("GameFontNormalSmall", "ADDONS BY " .. P.AUTHOR:upper(), 8)

    -- Links cannot be clicked in the game, so each address sits in a box to copy from.
    p.entries = {}
    for _, a in ipairs(P.ADDONS) do
        local here = loaded(a.folder)
        local name = text("GameFontHighlight", a.name .. "  " .. (here and ("|cff40ff40installed|r  |cff999999" .. a.command .. "|r") or "|cff999999not installed|r"), 2)
        text("GameFontDisableSmall", a.blurb, 4)
        local box = CreateFrame("EditBox", nil, p, "BackdropTemplate")
        box:SetPoint("TOPLEFT", 16, -y)
        box:SetSize(W - 32, 20)
        T.Skin(box, "well", 0.6, "edge", 10)
        box:SetFontObject("GameFontHighlightSmall")
        box:SetTextInsets(8, 8, 0, 0)
        box:SetAutoFocus(false)
        box:SetText(a.url)
        box:SetCursorPosition(0)
        -- Read-only: whatever is typed, the address comes back.
        box:SetScript("OnTextChanged", function(self, user) if user then self:SetText(a.url); self:HighlightText() end end)
        box:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
        box:SetScript("OnEditFocusLost", function(self) self:HighlightText(0, 0) end)
        box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
        box:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_LEFT")
            GameTooltip:SetText("Click, then Ctrl+C to copy the address")
            GameTooltip:Show()
        end)
        box:SetScript("OnLeave", function() GameTooltip:Hide() end)
        y = y + 30
        p.entries[#p.entries + 1] = { name = name, box = box, addon = a }
    end
    y = y + 4
    p:SetSize(W, y)
end

-- The two header buttons, left of the close button: gear, then "i".
function P:Buttons(f, close)
    local function button(texture, tip, sub, which, anchor)
        local b = CreateFrame("Button", nil, f)
        b:SetSize(22, 22)
        b:SetPoint("RIGHT", anchor, "LEFT", -8, 0)
        b:SetNormalTexture(texture)
        b:SetHighlightTexture(texture, "ADD")
        b:SetScript("OnClick", function() P:Toggle(which) end)
        b:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_BOTTOMRIGHT")
            GameTooltip:SetText(tip)
            GameTooltip:AddLine(sub, 0.8, 0.8, 0.8, true)
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function() GameTooltip:Hide() end)
        return b
    end
    self.gear = button("Interface\\Buttons\\UI-OptionsButton", "Settings",
        "Opacity, size, what opens first, and the occasional clean-up.", "settings", close)
    self.info = button("Interface\\FriendsFrame\\InformationIcon", "About Warpath",
        "Who made this, and the other addons by the same author.", "about", self.gear)
    self:BuildSettings(f)
    self:BuildAbout(f)
end
