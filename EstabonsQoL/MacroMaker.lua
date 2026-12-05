local _, Q = ...
local M = {}
Q.Register("macros", "Macro Maker", { refresh = true }, M)

local function recovery(id)
    if not (C_TooltipInfo and C_TooltipInfo.GetItemByID) then return end
    local data = C_TooltipInfo.GetItemByID(id)
    if not data or not data.lines then return end
    local health, mana, stats = 0, 0, false
    for _, line in ipairs(data.lines) do
        local text = (line.leftText or ""):lower()
        if text:find("well fed", 1, true) or text:find("increase", 1, true)
            or text:find("gain ", 1, true) or text:find("bonus", 1, true) then stats = true end
        if text:find("restores", 1, true) and text:find(" over ", 1, true) and not text:find("%%") then
            local h = text:match("restores ([%d,.]+) health") or text:match(" restores ([%d,.]+) health")
            local m = text:match("restores ([%d,.]+) mana") or text:match("and ([%d,.]+) mana")
            health = math.max(health, h and tonumber((h:gsub(",", ""))) or 0)
            mana = math.max(mana, m and tonumber((m:gsub(",", ""))) or 0)
        end
    end
    if stats then return end
    return health, mana
end

local function best()
    local food, water, hp, mp = nil, nil, 0, 0
    Q.BagItems(function(info)
        local id = info.itemID
        if not id then return end
        local _, _, _, _, required, _, _, _, _, _, _, class, subclass = Q.ItemInfo(id)
        if class ~= 0 or subclass ~= 5 or (required or 0) > UnitLevel("player") then return end
        if C_Item.IsUsableItem and not C_Item.IsUsableItem(id) then return end
        local health, mana = recovery(id)
        if health and health > hp then food, hp = id, health end
        if mana and mana > mp then water, mp = id, mana end
    end)
    return food, water
end

local function bodyFor(kind)
    if kind == "Healthstone" then
        return "#showtooltip\n/use Healthstone"
    end
    if kind == "Bandage" or kind == "Healing Potion" or kind == "Mana Potion" then
        local bestID, bestLevel, bestRequired = nil, -1, -1
        Q.BagItems(function(info)
            if not info.itemID then return end
            local name, _, _, level, required, _, _, _, _, _, _, class = Q.ItemInfo(info.itemID)
            level, required = level or 0, required or 0
            if class == 0 and name and name:lower():find(kind:lower(), 1, true) and required <= UnitLevel("player")
                and (not C_Item.IsUsableItem or C_Item.IsUsableItem(info.itemID))
                and (level > bestLevel or level == bestLevel and required > bestRequired) then
                bestID, bestLevel, bestRequired = info.itemID, level, required
            end
        end)
        if bestID then return "#showtooltip\n/use item:" .. bestID end
        return
    end
    local food, water = best()
    if kind == "Best Food" then water = nil end
    if kind == "Best Water" then food = nil end
    if not food and not water then return end
    return "#showtooltip" .. (food and "\n/use [nocombat] item:" .. food or "")
        .. (water and water ~= food and "\n/use [nocombat] item:" .. water or "")
end

local function macroName(kind, legacy)
    return (legacy and "FQ " or "EQL ") .. (kind == "Healing Potion" and "Heal Potion" or kind)
end

function M:PresetIndex(kind)
    local index = GetMacroIndexByName(macroName(kind))
    if index > 0 then return index end
    local managedBody = Q.character.macros and Q.character.macros[kind]
    index = GetMacroIndexByName(macroName(kind, true))
    if index > 0 and managedBody and select(3, GetMacroInfo(index)) == managedBody then return index end
end

function M:Create(kind)
    if InCombatLockdown() or not Q.Enabled("macros") then return end
    local body = bodyFor(kind)
    if not body then Q.Notify("no eligible " .. kind:lower() .. " found in bags.") return end
    local name = macroName(kind)
    if self:PresetIndex(kind) then
        Q.Notify("This preset already has a character macro.")
        return
    end
    local ok, index = pcall(CreateMacro, name, 134400, body, true)
    if ok and index and index > 0 then
        Q.character.macros = Q.character.macros or {}
        Q.character.macros[kind] = body
        Q.Notify("created " .. name .. " in character macros.")
        return index
    else Q.Notify("could not create the macro. Check your character macro slots.") end
end

function M:Refresh()
    if not Q.Enabled("macros") or InCombatLockdown() or not Q.Config("macros").refresh then return end
    for kind, oldBody in pairs(Q.character.macros or {}) do
        local index = GetMacroIndexByName(macroName(kind))
        if index <= 0 or select(3, GetMacroInfo(index)) ~= oldBody then
            index = GetMacroIndexByName(macroName(kind, true))
        end
        if index > 0 then
            local _, _, current = GetMacroInfo(index)
            if current == oldBody then
                local body = bodyFor(kind) or "#showtooltip"
                if body ~= oldBody then
                    local ok, editIndex = pcall(EditMacro, index, nil, nil, body)
                    if ok and editIndex then Q.character.macros[kind] = body end
                end
            end
        end
    end
end

function M:Apply(enabled)
    if not self.events then
        self.events = CreateFrame("Frame")
        self.events:SetScript("OnEvent", function()
            if self.pending then return end
            self.pending = true
            C_Timer.After(.3, function() self.pending = nil self:Refresh() end)
        end)
    end
    self.events:UnregisterAllEvents()
    if enabled then
        Q.Listen(self.events, "BAG_UPDATE_DELAYED", "GET_ITEM_INFO_RECEIVED", "ITEM_DATA_LOAD_RESULT", "PLAYER_LEVEL_UP", "PLAYER_REGEN_ENABLED")
        self:Refresh()
    end
end
