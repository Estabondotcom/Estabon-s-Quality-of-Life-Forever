local _, Q = ...
local G = {}
local appearance = { size = 84, intensity = .9, speed = 2, style = "GLOW", beam = true, height = -45, red = .25, green = .95, blue = .55 }
Q.Register("gather", "Gathering highlights", { herb = true, ore = true, chest = true, looks = {} }, G)

function G:Appearance(category)
    local looks = Q.Config("gather").looks
    looks[category] = looks[category] or {}
    return setmetatable(looks[category], { __index = appearance })
end

local art = Q.media .. "Gathering\\"

function G:NewGlow(parent)
    local frame = CreateFrame("Frame", nil, parent)
    frame:SetSize(1, 1)
    frame:Hide()
    local function layer(name, order, point)
        local texture = frame:CreateTexture(nil, order)
        texture:SetTexture(art .. name .. ".tga")
        texture:SetBlendMode("ADD")
        texture:SetPoint(point or "CENTER", frame, "CENTER")
        return texture
    end

    local beam = layer("Beam", "BACKGROUND", "BOTTOM")
    local halo = layer("Halo", "BORDER")
    local rays = layer("Rays", "ARTWORK")
    local ring = layer("Ring", "ARTWORK")
    local core = layer("Halo", "OVERLAY")
    local elapsed = 0
    local cfg

    local function animate(_, dt)
        elapsed = elapsed + math.min(dt, .1) * cfg.speed
        local pulse = cfg.speed > 0 and (.86 + .14 * math.sin(elapsed)) or 1
        frame:SetAlpha(cfg.intensity * pulse)
        if ring.SetRotation then
            ring:SetRotation(elapsed * .2)
            rays:SetRotation(-elapsed * .075)
        end
    end

    function frame:Configure(settings, scale, beamLimit)
        cfg = settings
        local size = cfg.size * scale
        halo:SetSize(size * 1.52, size * 1.52)
        ring:SetSize(size * 1.19, size * 1.19)
        rays:SetSize(size * 1.56, size * 1.56)
        core:SetSize(size * .36, size * .36)
        beam:SetSize(size * .54, math.min(size * 4.65, beamLimit or math.huge))
        beam:SetShown(cfg.beam)
        local r, g, b = cfg.red, cfg.green, cfg.blue
        halo:SetVertexColor(r, g, b, .55)
        ring:SetVertexColor(r, g, b, cfg.style == "RING" and 1 or .89)
        rays:SetVertexColor(r, g, b, cfg.style == "RING" and .44 or .82)
        beam:SetVertexColor(r, g, b, .79)
        core:SetVertexColor((r + 1) * .5, (g + 1) * .5, (b + 1) * .5, 1)
        if cfg.speed == 0 then elapsed = 0 end
        animate(self, 0)
        self:SetScript("OnUpdate", cfg.speed > 0 and animate or nil)
    end
    return frame
end

local chestWords = { "chest", "strongbox", "coffer", "lockbox", "cofre", "coffre", "truhe", "schatulle",
    "baule", "scrigno", "сундук", "ларец", "상자", "宝箱", "寶箱", "箱子" }

local function plain(value)
    return not issecretvalue or not issecretvalue(value)
end

local function read(reader, unit)
    if not reader then return end
    local ok, value = pcall(reader, unit)
    if ok and plain(value) then return value end
end

local function isObject(unit, guid)
    if type(guid) == "string" and not guid:match("^GameObject%-") then return false end
    return type(guid) == "string" or read(UnitIsGameObject, unit) == true
end

local function isChest(unit)
    local name = read(UnitName, unit)
    if type(name) ~= "string" or name == "" then
        local tooltip = read(C_TooltipInfo and C_TooltipInfo.GetUnit, unit)
        local line = tooltip and tooltip.lines and tooltip.lines[1]
        name = line and line.leftText
        if not plain(name) or type(name) ~= "string" then return false end
    end
    name = name:lower()
    for _, word in ipairs(chestWords) do
        if name:find(word, 1, true) then return true end
    end
    return false
end

local gatheringCursors = { GatherHerbs = "herb", Mine = "ore" }

function G:GatheringCategory(unit)
    if not SetUnitCursorTexture then return end
    self.probe:SetTexture(nil)
    local ok, applied = pcall(SetUnitCursorTexture, self.probe, unit, nil, true)
    if not ok or not plain(applied) or not applied then return end
    local texture = self.probe:GetTexture()
    if plain(texture) and texture and self.textureIds[texture] then return self.textureIds[texture] end
    local atlas = self.probe:GetAtlas()
    local path = plain(texture) and type(texture) == "string" and texture or (plain(atlas) and atlas)
    if type(path) ~= "string" then return end
    local cursor = path:lower()
    for token, category in pairs(gatheringCursors) do
        if cursor:find(token:lower(), 1, true) then return category end
    end
end

function G:NoteNode(guid, plate, category, soundEnabled)
    local now = GetTime()
    local previous = self.lastNode
    local same = previous and previous.category == category
        and ((guid and previous.guid and guid == previous.guid)
            or ((not guid or not previous.guid) and previous.plate == plate))
    if not same or (self.nodeLostAt and now - self.nodeLostAt > .8) then
        if soundEnabled and PlaySoundFile then PlaySoundFile(art .. "NodeDing.ogg", "SFX") end
    end
    self.lastNode = { guid = guid, plate = plate, category = category }
    self.nodeLostAt = nil
end

function G:FindNode()
    if not Q.Enabled("gather") or not C_NamePlate then return end
    local unit = "softinteract"
    local guid = read(UnitGUID, unit)
    if not isObject(unit, guid) then return end
    local category = self:GatheringCategory(unit) or (isChest(unit) and "chest")
    if not category or not Q.Config("gather")[category] then return end
    local plate = read(C_NamePlate.GetNamePlateForUnit, unit)
    if plate then return plate, category, guid end
end

function G:Refresh()
    local plate, category, guid = self:FindNode()
    if not plate then
        self.halo:Hide()
        self.nodeLostAt = self.nodeLostAt or GetTime()
        return
    end
    local cfg = self:Appearance(category)
    local plateScale = plate:GetEffectiveScale()
    local uiScale = UIParent:GetEffectiveScale()
    local relative = plain(plateScale) and type(plateScale) == "number" and uiScale > 0 and plateScale / uiScale or 1
    self.halo:ClearAllPoints()
    self.halo:SetPoint("CENTER", plate, "CENTER", 0, cfg.height * relative)
    self.halo:Configure(cfg, 1)
    self.halo:Show()
    self:NoteNode(guid, plate, category, cfg.sound == true)
end

function G:Apply(enabled)
    if not self.halo and not enabled then return end
    if not self.halo then
        self.halo = self:NewGlow(UIParent)
        self.probe = UIParent:CreateTexture(nil, "BACKGROUND")
        self.probe:Hide()
        self.textureIds = {}
        if GetFileIDFromPath then
            for name, category in pairs(gatheringCursors) do
                for _, prefix in ipairs({ "", "Unable" }) do
                    local path = "Interface\\Cursor\\" .. prefix .. name
                    local id = read(GetFileIDFromPath, path) or read(GetFileIDFromPath, path .. ".blp")
                    if type(id) == "number" and id > 0 then self.textureIds[id] = category end
                end
            end
        end
        self.halo:SetScript("OnEvent", function() self:Refresh() end)
    end
    self.halo:UnregisterAllEvents()
    if not enabled then self.lastNode, self.nodeLostAt = nil, nil end
    if enabled then
        Q.Listen(self.halo, "PLAYER_SOFT_INTERACT_CHANGED", "NAME_PLATE_UNIT_ADDED", "NAME_PLATE_UNIT_REMOVED", "PLAYER_ENTERING_WORLD")
    end
    self:Refresh()
end
