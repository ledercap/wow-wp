local _, ns = ...

-- =====================================================================
-- Warpath :: Theme
-- The look shared with WoW AI: Blizzard's own dialog frame (the heavy
-- metal-and-gold border, the header plate, the red panel buttons) around
-- dark, see-through surfaces, in the player's faction colours - blood red
-- and iron for the Horde, blue and gold for the Alliance - with the
-- faction crest in the header. Every surface is painted from here, so a
-- new view only has to ask for a well, a chip or a glow.
-- =====================================================================

local T = {
    window = { 0.035, 0.030, 0.030 },
    well   = { 0.000, 0.000, 0.000 },   -- sunken, see-through areas: status block, the list
    raised = { 0.100, 0.080, 0.075 },   -- chips
    edge   = { 0.480, 0.400, 0.300 },   -- bronze: inner borders
    frame  = { 0.820, 0.670, 0.360 },   -- gold: selected chips
    gold   = { 1.000, 0.820, 0.300 },
    accent = { 0.850, 0.160, 0.110 },   -- the faction colour (see Apply)
    good   = { 0.250, 0.800, 0.300 },
    danger = { 0.860, 0.260, 0.220 },
    crest  = "Interface\\TargetingFrame\\UI-PVP-Horde",
    GOLD_HEX = "ffffd14d",              -- section headings in text
}
ns.theme = T

-- The window itself: the dialog border every WoW popup wears.
T.DIALOG_BACKDROP = {
    bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
    edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
    tile = true, tileSize = 32, edgeSize = 32,
    insets = { left = 11, right = 12, top = 12, bottom = 11 },
}

T.HORDE_CREST = "Interface\\TargetingFrame\\UI-PVP-Horde"

-- The colours follow the character's faction unless the crest in the header
-- was clicked to wear the other side's (WarpathDB.faction; nil = the character's).
function T.Faction()
    local own = UnitFactionGroup and UnitFactionGroup("player")
    local chosen = ns.db and ns.db.faction
    return (chosen == "Alliance" or chosen == "Horde") and chosen or (own == "Alliance" and "Alliance" or "Horde")
end

-- Everything painted in the faction's colours registers here and is painted
-- again when the side changes.
T.painters = {}
function T.Paint(fn)
    T.painters[#T.painters + 1] = fn
    fn()
end

function T.Apply()
    if T.Faction() == "Alliance" then
        T.accent = { 0.300, 0.560, 1.000 }
        T.crest = "Interface\\TargetingFrame\\UI-PVP-Alliance"
    else
        T.accent = { 0.850, 0.160, 0.110 }
        T.crest = T.HORDE_CREST
    end
    for _, paint in ipairs(T.painters) do paint() end
end

-- Wear a faction's colours: "Horde", "Alliance", or nil for the character's own.
function T.SetFaction(faction)
    local own = UnitFactionGroup and UnitFactionGroup("player")
    if faction ~= "Alliance" and faction ~= "Horde" then faction = nil end
    if faction == (own == "Alliance" and "Alliance" or "Horde") then faction = nil end
    ns.db.faction = faction
    T.Apply()
    if ns.ui then ns.ui:Refresh() end
end

-- The rounded backdrop at a given edge thickness (16 = a panel, 10 = a chip).
local backdrops = {}
function T.Rounded(edge)
    local b = backdrops[edge]
    if not b then
        local inset = math.max(2, math.floor(edge / 4 + 0.5))
        b = {
            bgFile = "Interface\\Buttons\\WHITE8x8",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            tile = true, tileSize = 16, edgeSize = edge,
            insets = { left = inset, right = inset, top = inset, bottom = inset },
        }
        backdrops[edge] = b
    end
    return b
end

-- Paint a BackdropTemplate frame: a theme surface at some opacity inside a
-- rounded border of a theme colour.
function T.Skin(frame, surface, alpha, edge, size)
    local c, e = T[surface] or T.window, T[edge or "edge"] or T.edge
    frame:SetBackdrop(T.Rounded(size or 16))
    frame:SetBackdropColor(c[1], c[2], c[3], alpha or 1)
    frame:SetBackdropBorderColor(e[1], e[2], e[3], 1)
end

-- A colour ramp on a texture, from alpha a1 to a2 (bottom to top, or left to
-- right). The gradient call changed between clients; with neither, the
-- texture is filled at the mean.
function T.Gradient(tex, orientation, r, g, b, a1, a2)
    tex:SetColorTexture(1, 1, 1, 1)
    local ok = pcall(function() tex:SetGradient(orientation, CreateColor(r, g, b, a1), CreateColor(r, g, b, a2)) end)
    if not ok then ok = pcall(function() tex:SetGradientAlpha(orientation, r, g, b, a1, r, g, b, a2) end) end
    if not ok then tex:SetColorTexture(r, g, b, (a1 + a2) / 2) end
end

-- The soft glow the quest log puts behind a selected line.
function T.Glow(tex, r, g, b, a)
    tex:SetTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
    tex:SetBlendMode("ADD")
    tex:SetVertexColor(r, g, b, a)
end

-- A sunken panel with a bronze rounded border.
function T.Well(parent, alpha)
    local w = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    T.Skin(w, "well", alpha or 0.35, "edge", 14)
    return w
end

-- A chip: the small rounded button the tabs are made of. chip:SetSelected(true)
-- lights it in the faction colour with a gold border.
function T.Chip(parent, label, width, onClick)
    local b = CreateFrame("Button", nil, parent, "BackdropTemplate")
    b:SetSize(width, 22)
    T.Skin(b, "raised", 0.85, "edge", 10)
    b.glow = b:CreateTexture(nil, "ARTWORK")
    b.glow:SetPoint("TOPLEFT", 3, -3)
    b.glow:SetPoint("BOTTOMRIGHT", -3, 3)
    T.Paint(function() T.Glow(b.glow, T.accent[1], T.accent[2], T.accent[3], 0.9) end)
    b.glow:Hide()
    local hover = b:CreateTexture(nil, "HIGHLIGHT")
    hover:SetPoint("TOPLEFT", 3, -3)
    hover:SetPoint("BOTTOMRIGHT", -3, 3)
    T.Glow(hover, 1, 1, 1, 0.25)
    b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    b.text:SetPoint("CENTER", 0, 0)
    b.text:SetText(label)
    b:SetScript("OnClick", function(...) T.Sound("IG_CHARACTER_INFO_TAB"); onClick(...) end)
    function b:SetSelected(on)
        self.selected = on and true or false
        self.glow:SetShown(self.selected)
        local e = self.selected and T.frame or T.edge
        self:SetBackdropBorderColor(e[1], e[2], e[3], 1)
        if self.selected then
            self.text:SetTextColor(T.gold[1], T.gold[2], T.gold[3])
        else
            self.text:SetTextColor(0.85, 0.82, 0.76)
        end
    end
    b:SetSelected(false)
    return b
end

-- A meter: a small bar with its reading written inside it.
-- meter:Set(value, max, text, colour) - colour is a { r, g, b }.
function T.Meter(parent, height)
    local m = CreateFrame("StatusBar", nil, parent)
    m:SetHeight(height or 14)
    m:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
    m:SetMinMaxValues(0, 1)
    local edge = m:CreateTexture(nil, "BACKGROUND", nil, -2)
    edge:SetPoint("TOPLEFT", -1, 1)
    edge:SetPoint("BOTTOMRIGHT", 1, -1)
    edge:SetColorTexture(T.edge[1], T.edge[2], T.edge[3], 0.55)
    local back = m:CreateTexture(nil, "BACKGROUND", nil, -1)
    back:SetAllPoints()
    back:SetColorTexture(0.05, 0.04, 0.04, 0.9)
    m.text = m:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    m.text:SetPoint("LEFT", 5, 0)
    m.text:SetPoint("RIGHT", -5, 0)
    m.text:SetJustifyH("CENTER")
    m.text:SetWordWrap(false)
    function m:Set(value, max, text, colour)
        max = (max and max > 0) and max or 1
        self:SetMinMaxValues(0, max)
        self:SetValue(math.max(0, math.min(value or 0, max)))
        self:SetStatusBarColor(colour[1], colour[2], colour[3], 0.85)
        self.text:SetText(text or "")
    end
    return m
end

-- The click of a tab and the swish of a window, where the client has them.
function T.Sound(name)
    local id = SOUNDKIT and SOUNDKIT[name]
    if id and PlaySound then pcall(PlaySound, id) end
end
