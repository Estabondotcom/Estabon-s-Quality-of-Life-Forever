local _, Q = ...
local M = {}
Q.Register("macros", "Macro Maker", { refresh = true }, M)

local function recovery(id, bag, slot)
    local api = C_TooltipInfo
    local data = api and ((api.GetItemByID and api.GetItemByID(id))
        or (api.GetBagItem and api.GetBagItem(bag, slot)))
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
    if stats then return 0, 0 end
    return health, mana
end

local function best()
    local food, water, hp, mp, pending = nil, nil, 0, 0, false
    Q.BagItems(function(info, bag, slot)
        local id = info.itemID
        if not id then return end
        local _, _, _, _, required, _, _, _, _, _, _, class, subclass = Q.ItemInfo(id)
        if not class then pending = true return end
        if class ~= 0 or subclass ~= 5 or (required or 0) > UnitLevel("player") then return end
        local health, mana = recovery(id, bag, slot)
        if health == nil and mana == nil then pending = true end
        if health and health > hp then food, hp = id, health end
        if mana and mana > mp then water, mp = id, mana end
    end, true)
    return food, water, pending
end

local function bodyFor(kind)
    if kind == "Healthstone" then
        return "#showtooltip\n/use Healthstone"
    end
    if kind == "Bandage" or kind == "Healing Potion" or kind == "Mana Potion" then
        local bestID, bestLevel, bestRequired, pending = nil, -1, -1, false
        Q.BagItems(function(info)
            if not info.itemID then return end
            local name, _, _, level, required, _, _, _, _, _, _, class = Q.ItemInfo(info.itemID)
            if not name then pending = true return end
            level, required = level or 0, required or 0
            if class == 0 and name and name:lower():find(kind:lower(), 1, true) and required <= UnitLevel("player")
                and (not C_Item.IsUsableItem or C_Item.IsUsableItem(info.itemID))
                and (level > bestLevel or level == bestLevel and required > bestRequired) then
                bestID, bestLevel, bestRequired = info.itemID, level, required
            end
        end, true)
        if bestID then return "#showtooltip\n/use item:" .. bestID end
        return nil, pending
    end
    local food, water, pending = best()
    if kind == "Best Food" then water = nil end
    if kind == "Best Water" then food = nil end
    if not food and not water then return nil, pending end
    return "#showtooltip" .. (food and "\n/use [nocombat] item:" .. food or "")
        .. (water and water ~= food and "\n/use [nocombat] item:" .. water or "")
end

local function macroName(kind, legacy)
    return (legacy and "FQ " or "EQL ") .. (kind == "Healing Potion" and "Heal Potion" or kind)
end

local function sameBody(first, second)
    if type(first) ~= "string" or type(second) ~= "string" then return false end
    return first:gsub("\r\n", "\n"):gsub("%s+$", "") == second:gsub("\r\n", "\n"):gsub("%s+$", "")
end

function M:PresetIndex(kind)
    local index = GetMacroIndexByName(macroName(kind))
    if index > 0 then return index end
    local managedBody = Q.character.macros and Q.character.macros[kind]
    index = GetMacroIndexByName(macroName(kind, true))
    if index > 0 and sameBody(select(3, GetMacroInfo(index)), managedBody) then return index end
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

function M:RefreshPreset(kind, manual)
    local saved = Q.character.macros
    local previous = saved and saved[kind]
    local index = self:PresetIndex(kind)
    if not previous or not index then
        if manual then Q.Notify("Only presets created by EQoL can be refreshed.") end
        return
    end
    if InCombatLockdown() then
        if manual then Q.Notify("Refresh this macro after combat.") end
        return
    end
    local _, _, current = GetMacroInfo(index)
    if not manual and not sameBody(current, previous) then return end
    local body, pending = bodyFor(kind)
    if not body and pending then
        if manual then Q.Notify("Item data is still loading. Try refreshing again in a moment.") end
        return
    end
    body = body or "#showtooltip"
    if not sameBody(current, body) then
        local ok, edited = pcall(EditMacro, index, nil, nil, body)
        if not ok or not sameBody(select(3, GetMacroInfo(type(edited) == "number" and edited or index)), body) then
            if manual then Q.Notify("WoW could not refresh that macro.") end
            return
        end
    end
    saved[kind] = body
    return true
end

function M:Refresh()
    if not Q.Enabled("macros") or InCombatLockdown() or not Q.Config("macros").refresh then return end
    for kind in pairs(Q.character.macros or {}) do self:RefreshPreset(kind) end
end

function M:DeletePreset(kind, index)
    if InCombatLockdown() then Q.Notify("Delete this macro after combat.") return end
    local saved = Q.character.macros
    if not saved or not saved[kind] or index ~= self:PresetIndex(kind) then
        Q.Notify("Only presets created by EQoL can be deleted here.")
        return
    end
    local name = GetMacroInfo(index)
    local ok = pcall(DeleteMacro, index)
    if not ok or not name or GetMacroIndexByName(name) > 0 then
        Q.Notify("WoW could not delete that macro.")
        return
    end
    saved[kind] = nil
    return true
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
        Q.Listen(self.events, "BAG_UPDATE", "BAG_UPDATE_DELAYED", "GET_ITEM_INFO_RECEIVED", "ITEM_DATA_LOAD_RESULT", "PLAYER_LEVEL_UP", "PLAYER_REGEN_ENABLED")
        self:Refresh()
    end
end
