local _, ns = ...

-- =====================================================================
-- Warpath :: Battlegrounds
-- One tab per battleground: the zone map drawn inside the window with
-- markers and the selected route, your own record there, then the notes.
-- The map art comes from the client (C_Map art layers), so nothing is
-- shipped; marker positions come from Data_BG.lua and can be corrected
-- in place with /wp fix <marker> while you stand on the spot.
-- =====================================================================

local D = ns.data
local B = { tiles = {}, markers = {}, lines = {}, route = {} }
ns.bgui = B

local MAP_W = 380
local WHITE = "Interface\\Buttons\\WHITE8X8"

-- marker kind -> colour and size
local KIND = {
    home  = { 1.00, 0.25, 0.20, 11 },   -- Horde base / flag
    enemy = { 0.30, 0.60, 1.00, 11 },   -- Alliance base / flag
    node  = { 1.00, 0.82, 0.00, 11 },   -- capturable objective
    gy    = { 0.85, 0.85, 0.85, 7 },    -- graveyard
    buff  = { 0.35, 1.00, 0.35, 7 },    -- power-up
    choke = { 1.00, 0.50, 0.00, 8 },    -- choke point / position to hold
    boss  = { 0.80, 0.35, 1.00, 9 },    -- NPC objective
    start = { 0.60, 0.60, 0.60, 7 },
    npc   = { 0.40, 1.00, 0.85, 10 },   -- a vendor or quest giver (Rep tab maps)
    step  = { 1.00, 0.82, 0.00, 9 },    -- a stop on a loop
}
B.KIND = KIND

function B:ByKey(key)
    for _, bg in ipairs(D.bgs) do
        if bg.key == key then return bg end
    end
end

-- ---------------------------------------------------------------------
-- Which uiMapID is this battleground on this client?
-- ---------------------------------------------------------------------
local function mapName(id)
    local ok, info = pcall(C_Map.GetMapInfo, id)
    return ok and info and info.name or nil
end

function B:MapID(bg)
    -- The Rep tab's maps: a battleground's own map, or a world zone known by ID.
    if bg.mapOf then
        local base = self:ByKey(bg.mapOf)
        return base and self:MapID(base) or nil
    end
    if bg.fixedMap then return bg.mapID end
    local maps = ns.db.maps
    if maps[bg.key] then return maps[bg.key] end
    if bg.mapID and mapName(bg.mapID) == bg.name then
        maps[bg.key] = bg.mapID
        return bg.mapID
    end
    if not self.scanned then   -- once per session: find maps by name (the new battleground has no known ID)
        self.scanned = true
        for id = 1, 3500 do
            local name = mapName(id)
            if name then
                for _, other in ipairs(D.bgs) do
                    if name == other.name and not maps[other.key] then maps[other.key] = id end
                end
            end
        end
    end
    return maps[bg.key]
end

-- Inside a battleground the client knows the map for certain.
function B:LearnCurrentMap(key)
    local ok, id = pcall(C_Map.GetBestMapForUnit, "player")
    if ok and id and key then ns.db.maps[key] = id end
end

-- Marker position, honouring in-game corrections.
function B:Point(bg, id)
    local fixes = ns.db.fixes[bg.mapOf or bg.key]   -- a Rep map over a battleground shares its corrections
    local fix = fixes and fixes[id]
    if fix then return fix[1], fix[2] end
    for _, p in ipairs(bg.points) do
        if p.id == id then return p.x, p.y end
    end
end

-- ---------------------------------------------------------------------
-- Canvas
-- ---------------------------------------------------------------------
function B:Create(parent)
    if self.frame then return end
    local f = CreateFrame("Frame", nil, parent)
    f:SetSize(600, 260)
    self.frame = f

    local canvas = CreateFrame("Frame", nil, f)
    canvas:SetPoint("TOPLEFT")
    canvas:SetSize(MAP_W, MAP_W * 2 / 3)
    canvas:SetClipsChildren(true)
    local back = canvas:CreateTexture(nil, "BACKGROUND", nil, -8)
    back:SetAllPoints()
    back:SetColorTexture(0.06, 0.05, 0.05, 1)
    self.canvas = canvas

    self.noArt = canvas:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    self.noArt:SetPoint("BOTTOM", 0, 6)
    self.noArt:SetText("map art loads after your first visit to this battleground")

    local dot = canvas:CreateTexture(nil, "OVERLAY", nil, 7)
    dot:SetSize(14, 14)
    dot:SetTexture("Interface\\Minimap\\MinimapArrow")
    dot:Hide()
    self.dot = dot

    self.stats = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    self.stats:SetPoint("TOPLEFT", canvas, "TOPRIGHT", 10, 0)
    self.stats:SetPoint("RIGHT", f, "RIGHT", -4, 0)
    self.stats:SetJustifyH("LEFT")
    self.stats:SetJustifyV("TOP")
    self.stats:SetSpacing(3)

    local elapsed = 0
    f:SetScript("OnUpdate", function(_, dt)
        elapsed = elapsed + dt
        if elapsed < 0.4 then return end
        elapsed = 0
        B:UpdateDot()
    end)
end

function B:DrawArt(mapID)
    for _, tile in ipairs(self.tiles) do tile:Hide() end
    local okLayers, layers = pcall(C_Map.GetMapArtLayers, mapID or 0)
    local layer = okLayers and type(layers) == "table" and layers[1]
    local okTex, textures = pcall(C_Map.GetMapArtLayerTextures, mapID or 0, 1)
    if not (layer and okTex and type(textures) == "table" and #textures > 0) then
        self.height = MAP_W * 2 / 3
        self.canvas:SetHeight(self.height)
        self.noArt:Show()
        return
    end
    self.noArt:Hide()
    local scale = MAP_W / layer.layerWidth
    local cols = math.ceil(layer.layerWidth / layer.tileWidth)
    for i, fileID in ipairs(textures) do
        local tile = self.tiles[i]
        if not tile then
            tile = self.canvas:CreateTexture(nil, "BACKGROUND")
            self.tiles[i] = tile
        end
        local col, row = (i - 1) % cols, math.floor((i - 1) / cols)
        tile:ClearAllPoints()
        tile:SetSize(layer.tileWidth * scale, layer.tileHeight * scale)
        tile:SetPoint("TOPLEFT", col * layer.tileWidth * scale, -row * layer.tileHeight * scale)
        tile:SetTexture(fileID)
        tile:Show()
    end
    self.height = layer.layerHeight * scale
    self.canvas:SetHeight(self.height)
end

local function markerEnter(marker)
    local p = marker.point
    GameTooltip:SetOwner(marker, "ANCHOR_RIGHT")
    GameTooltip:AddLine(p.label, 1, 0.82, 0)
    if p.note then GameTooltip:AddLine(p.note, 1, 1, 1, true) end
    GameTooltip:AddLine(("%.1f, %.1f%s   (/wp fix %s moves it to where you stand)"):format(
        marker.x, marker.y, p.estimated and " - estimated" or "", p.id), 0.5, 0.5, 0.5, true)
    GameTooltip:Show()
end

function B:Marker(i)
    local m = self.markers[i]
    if m then return m end
    m = CreateFrame("Button", nil, self.canvas)
    m.edge = m:CreateTexture(nil, "ARTWORK", nil, 1)
    m.edge:SetAllPoints()
    m.edge:SetColorTexture(0, 0, 0, 1)
    m.fill = m:CreateTexture(nil, "ARTWORK", nil, 2)
    m.fill:SetPoint("TOPLEFT", 1.5, -1.5)
    m.fill:SetPoint("BOTTOMRIGHT", -1.5, 1.5)
    m.text = m:CreateFontString(nil, "OVERLAY")
    m.text:SetFont(STANDARD_TEXT_FONT, 9, "OUTLINE")
    m:SetScript("OnEnter", markerEnter)
    m:SetScript("OnLeave", function() GameTooltip:Hide() end)
    self.markers[i] = m
    return m
end

function B:Line(i)
    local line = self.lines[i]
    if not line then
        line = self.canvas:CreateLine(nil, "ARTWORK", nil, 0)
        self.lines[i] = line
    end
    return line
end

function B:Draw(bg)
    local mapID = self:MapID(bg)
    self.bg, self.mapID = bg, mapID
    self:DrawArt(mapID)
    local W, H = MAP_W, self.height

    -- Routes: the selected one bright, the others faint.
    local selected = self.route[bg.key] or 1
    local used = 0
    for r, route in ipairs(self:Routes(bg)) do
        local color = route.color or { 1, 1, 1 }
        local alpha = (r == selected) and 0.95 or 0.18
        local px, py
        for _, ref in ipairs(route.path) do
            local x, y
            if type(ref) == "string" then x, y = self:Point(bg, ref) else x, y = ref[1], ref[2] end
            if x then
                if px then
                    used = used + 1
                    local line = self:Line(used)
                    line:SetColorTexture(color[1], color[2], color[3], alpha)
                    line:SetThickness(r == selected and 3 or 2)
                    line:SetStartPoint("TOPLEFT", self.canvas, px / 100 * W, -py / 100 * H)
                    line:SetEndPoint("TOPLEFT", self.canvas, x / 100 * W, -y / 100 * H)
                    line:Show()
                end
                px, py = x, y
            end
        end
    end
    for i = used + 1, #self.lines do self.lines[i]:Hide() end

    local count = 0
    for _, p in ipairs(bg.points) do
        local x, y = self:Point(bg, p.id)
        count = count + 1
        local m = self:Marker(count)
        -- Markers are written from the Horde side: flip ours/theirs for the Alliance.
        local kindName, short = p.kind, p.short or ""
        if ns.profile.faction == "Alliance" then
            kindName = (kindName == "home" and "enemy") or (kindName == "enemy" and "home") or kindName
            short = short:gsub("OUR", "\1"):gsub("THEIR", "OUR"):gsub("\1", "THEIR")
                :gsub("our ", "\1"):gsub("their ", "our "):gsub("\1", "their ")
            if short == "START" then short = "Horde" elseif short == "Alliance" then short = "START" end
        end
        local kind = KIND[kindName] or KIND.start
        m.point, m.x, m.y = p, x, y
        m:SetSize(kind[4], kind[4])
        m:ClearAllPoints()
        m:SetPoint("CENTER", self.canvas, "TOPLEFT", x / 100 * W, -y / 100 * H)
        m.fill:SetColorTexture(kind[1], kind[2], kind[3], 1)
        m.text:ClearAllPoints()
        if p.side == "left" then
            m.text:SetPoint("RIGHT", m, "LEFT", -2, 0)
        elseif p.side == "top" then
            m.text:SetPoint("BOTTOM", m, "TOP", 0, 1)
        elseif p.side == "bottom" then
            m.text:SetPoint("TOP", m, "BOTTOM", 0, -1)
        else
            m.text:SetPoint("LEFT", m, "RIGHT", 2, 0)
        end
        m.text:SetText(short)
        m.text:SetTextColor(kind[1], kind[2], kind[3])
        m:Show()
    end
    for i = count + 1, #self.markers do self.markers[i]:Hide() end

    self.stats:SetText(bg.statsText or self:StatsText(bg))
    self.frame:SetHeight(math.max(H, self.stats:GetStringHeight() or 0) + 4)
    self:UpdateDot()
    return self.frame:GetHeight()
end

-- Your own arrow on the map while you are inside this battleground.
function B:UpdateDot()
    local dot = self.dot
    local bg = self.bg
    local here = bg and ns.currentBG and ns.currentBG == (bg.mapOf or bg.key)
    if bg and bg.fixedMap then   -- a world zone: show the arrow while you stand in it
        local okMap, id = pcall(C_Map.GetBestMapForUnit, "player")
        here = okMap and id == bg.mapID
    end
    if not (self.frame and self.frame:IsVisible() and self.mapID and here) then
        if dot then dot:Hide() end
        return
    end
    local ok, pos = pcall(C_Map.GetPlayerMapPosition, self.mapID, "player")
    local x, y
    if ok and pos and pos.GetXY then x, y = pos:GetXY() end
    if not x or ns.IsSecret(x) or ns.IsSecret(y) then return end   -- secret in combat: keep the last spot
    dot:ClearAllPoints()
    dot:SetPoint("CENTER", self.canvas, "TOPLEFT", x * MAP_W, -y * self.height)
    local facing = GetPlayerFacing and GetPlayerFacing()
    if facing and not ns.IsSecret(facing) then dot:SetRotation(facing) end
    dot:Show()
end

-- Where am I, in this battleground's map coordinates (0-100)?
function B:Here()
    local key = ns.currentBG
    local bg = key and self:ByKey(key)
    if not bg then return end
    local ok, id = pcall(C_Map.GetBestMapForUnit, "player")
    if not (ok and id) then return end
    local okPos, pos = pcall(C_Map.GetPlayerMapPosition, id, "player")
    if not (okPos and pos and pos.GetXY) then return end
    local x, y = pos:GetXY()
    if not x or ns.IsSecret(x) or ns.IsSecret(y) then return end
    return bg, x * 100, y * 100, id
end

-- ---------------------------------------------------------------------
-- Your record in one battleground
-- ---------------------------------------------------------------------
function B:Record(key, since)
    local r = { games = 0, wins = 0, honor = 0, rp = 0, seconds = 0, timed = 0, kb = 0, deaths = 0, hk = 0, scored = 0, rep = 0, repGames = 0 }
    for _, m in ipairs(ns.db.matches) do
        if m.bg == key and (not since or m.t >= since) then
            r.games = r.games + 1
            if m.win then r.wins = r.wins + 1 end
            r.honor = r.honor + (m.honor or 0)
            r.rp = r.rp + (m.rp or 0)
            if m.dur and m.dur > 0 then r.seconds, r.timed = r.seconds + m.dur, r.timed + 1 end
            if m.rep then r.rep, r.repGames = r.rep + m.rep, r.repGames + 1 end
            if m.kb then
                r.scored = r.scored + 1
                r.kb, r.deaths, r.hk = r.kb + m.kb, r.deaths + (m.deaths or 0), r.hk + (m.hk or 0)
            end
        end
    end
    return r
end

function B:StatsText(bg)
    local S = ns.state
    local out = {}
    local function line(text) out[#out + 1] = text end
    local all = self:Record(bg.key)
    local weekStart = (ns.db.week and ns.db.week.key or 0) * 3600 - 7 * 86400
    local week = self:Record(bg.key, weekStart)

    line("|cffffd14dYOUR RECORD|r")
    if all.games == 0 then
        line("|cff888888No matches logged yet - play one with Warpath loaded and this fills in.|r")
    else
        line(("Played |cffffffff%d|r  won |cffffffff%d|r (%d%%)"):format(all.games, all.wins, math.floor(all.wins / all.games * 100)))
        line(("This week: %d played, %d won"):format(week.games, week.wins))
        line(("Per match: |cffffffff%s|r honor, |cffffffff%d|r rank pts"):format(ns.Comma(all.honor / all.games), math.floor(all.rp / all.games)))
        if all.repGames > 0 then
            line(("Per match: |cffffffff%s|r %s reputation"):format(ns.Comma(all.rep / all.repGames), D.reps[bg.key].short))
        end
        if all.timed > 0 then
            local hours = all.seconds / 3600
            local share = all.timed / all.games   -- only timed matches count toward hourly rates
            line(("Average match: %d min"):format(math.floor(all.seconds / all.timed / 60)))
            line(("Per hour: |cffffffff%s|r honor, |cffffffff%d|r rank pts"):format(
                ns.Comma(all.honor * share / hours), math.floor(all.rp * share / hours)))
        end
        if all.scored > 0 then
            line(("Per match: %.1f killing blows, %.1f deaths, %d kills"):format(
                all.kb / all.scored, all.deaths / all.scored, math.floor(all.hk / all.scored)))
        end
    end

    line(" ")
    line("|cffffd14dHOLDINGS|r")
    line(("Marks: |cffffffff%d|r / %d"):format(S.marks[bg.key] or 0, D.MARK_CAP))
    local rep = S.rep[bg.key] or {}
    line(("%s: |cffffffff%s|r%s"):format(D.reps[bg.key].short,
        rep.standing and (D.STANDING[rep.standing] or "Hostile") or "not met",
        (rep.value and rep.top) and (" %s/%s"):format(ns.Comma(rep.value), ns.Comma(rep.top)) or ""))

    line(" ")
    line("|cffffd14dWHAT IT PAYS|r")
    for _, text in ipairs(bg.pays or {}) do line(text) end
    if S.level < (bg.minLevel or 0) then
        line(("|cffff5555Opens at level %d.|r"):format(bg.minLevel))
    end
    return table.concat(out, "\n")
end

-- A route, note section or note can be limited to some roles (`roles`)
-- or to one race (`race`, e.g. the Skyborne glide).
local function applies(entry)
    if entry.roles and not entry.roles[ns.profile.bg] then return false end
    if entry.race and not ns:HasRace(entry.race) then return false end
    return true
end

function B:Routes(bg)
    local out = {}
    for _, route in ipairs(bg.routes or {}) do
        if applies(route) then out[#out + 1] = route end
    end
    return out
end

-- Does any battleground carry notes written for this role?
function B:HasNotesFor(role)
    for _, bg in ipairs(D.bgs) do
        for _, section in ipairs(bg.notes or {}) do
            if section.roles and section.roles[role] then return true end
        end
    end
    return false
end

-- Rows under the map: routes (click to show), then the guide notes.
function B:Entries(bg)
    local out = {}
    local selected = self.route[bg.key] or 1
    local routes = self:Routes(bg)
    if #routes > 0 then
        out[#out + 1] = { phase = { title = "ROUTES - click one to draw it", blurb = bg.routeBlurb or "" } }
        for r, route in ipairs(routes) do
            local c = route.color or { 1, 1, 1 }
            out[#out + 1] = {
                icon = WHITE, iconColor = c, title = route.name, sub = route.note, good = (r == selected),
                status = r == selected and "|cff40ff40drawn on the map|r" or "|cff888888click to draw|r",
                onClick = function() B.route[bg.key] = r; ns.ui:Refresh() end,
            }
        end
    end
    for _, section in ipairs(bg.notes or {}) do
        if applies(section) then
            out[#out + 1] = { phase = { title = section.title, blurb = section.blurb or "" } }
            local n = 0
            for _, note in ipairs(section) do
                if applies(note) then
                    n = n + 1
                    out[#out + 1] = { wide = true, icon = note.icon or "Interface\\Icons\\INV_Misc_Note_01",
                                      title = ("%d. %s"):format(n, note[1]), sub = note[2] }
                end
            end
        end
    end
    return out
end
