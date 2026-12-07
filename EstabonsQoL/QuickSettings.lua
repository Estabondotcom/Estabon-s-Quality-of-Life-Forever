local _, Q = ...
local P = {}
Q.QuickSettings = P

local function public(value)
    return not issecretvalue or not issecretvalue(value)
end

local function read(entry)
    local ok, value = pcall(entry.get)
    if ok and public(value) then return value end
end

local function cvar(name, target)
    return {
        target = target,
        get = function()
            local api = C_CVar
            local get, set = api and api.GetCVar or GetCVar, api and api.SetCVar or SetCVar
            if not get or not set then return end
            if api and api.GetCVarInfo then
                local value, _, _, _, locked, secure, readOnly = api.GetCVarInfo(name)
                if locked or secure or readOnly then return end
                if public(value) then return type(target) == "number" and tonumber(value) or value end
                return
            end
            local value = get(name)
            if public(value) then return type(target) == "number" and tonumber(value) or value end
        end,
        set = function(value) return (C_CVar and C_CVar.SetCVar or SetCVar)(name, tostring(value)) end,
    }
end

local function flag(cvarName, enumName, flagName)
    local function index()
        return Enum and Enum[enumName] and Enum[enumName][flagName]
    end
    return {
        target = true,
        get = function()
            local bitIndex = index()
            if not bitIndex or not C_CVar or not C_CVar.SetCVarBitfield
                or not C_CVar.GetCVarBitfield or not C_CVar.GetCVar(cvarName) then return end
            return C_CVar.GetCVarBitfield(cvarName, bitIndex)
        end,
        set = function(value) return C_CVar.SetCVarBitfield(cvarName, index(), value) end,
    }
end

local function alternatives(...)
    local candidates = { ... }
    local function available()
        for _, candidate in ipairs(candidates) do
            if read(candidate) ~= nil then return candidate end
        end
    end
    return {
        target = true,
        get = function()
            local entry = available()
            if entry then return read(entry) == entry.target end
        end,
        set = function()
            local entry = available()
            if entry then return entry.set(entry.target) end
            return false
        end,
    }
end

local function binding(key, target)
    return {
        key = key, target = target, saveBindings = true,
        get = function()
            if GetBindingAction and SetBinding and GetCurrentBindingSet and SaveBindings then
                return GetBindingAction(key, false) or ""
            end
        end,
        set = function(value) return SetBinding(key, value ~= "" and value or nil) end,
    }
end

local function modifier(action, target)
    return {
        target = target, saveBindings = true,
        get = function()
            if GetModifiedClick and SetModifiedClick and GetCurrentBindingSet and SaveBindings then
                return GetModifiedClick(action)
            end
        end,
        set = function(value) return SetModifiedClick(action, value) end,
    }
end

local lowQuests = {
    target = true,
    get = function()
        local setting = Settings and Settings.GetSetting and Settings.GetSetting("PROXY_TRIVIAL_QUEST_FILTERING")
        if setting and setting.GetValue and setting.SetValue then return setting:GetValue() end
    end,
    set = function(value) Settings.GetSetting("PROXY_TRIVIAL_QUEST_FILTERING"):SetValue(value) end,
}

local function partyFrameSetting()
    local enums = Enum
    if not (C_EditMode and C_EditMode.GetLayouts and C_EditMode.SaveLayouts and enums
        and enums.EditModeSystem and enums.EditModeUnitFrameSystemIndices and enums.EditModeUnitFrameSetting
        and enums.EditModeLayoutType) then return end
    local layouts = C_EditMode.GetLayouts()
    local layout = layouts and layouts.layouts and layouts.layouts[layouts.activeLayout]
    if not layout then return end
    for _, system in ipairs(layout.systems) do
        if system.system == enums.EditModeSystem.UnitFrame and system.systemIndex == enums.EditModeUnitFrameSystemIndices.Party then
            for _, setting in ipairs(system.settings) do
                if setting.setting == enums.EditModeUnitFrameSetting.UseRaidStylePartyFrames then
                    return setting, layouts, layout.layoutType == enums.EditModeLayoutType.Preset
                end
            end
        end
    end
end

local raidPartyFrames = {
    target = true,
    get = function()
        local setting, _, preset = partyFrameSetting()
        if setting and (not preset or setting.value == 1) then return setting.value == 1 end
    end,
    set = function()
        local setting, layouts, preset = partyFrameSetting()
        if not setting or preset then return false end
        setting.value = 1
        C_EditMode.SaveLayouts(layouts)
    end,
}

local function interact()
    local flags = Enum and Enum.SoftTargetEnableFlags
    if not flags or flags.Kbm == nil or flags.Any == nil or flags.Gamepad == nil then return {} end
    local setting = cvar("softTargetInteract", flags.Kbm)
    return {
        target = true,
        get = function()
            local current = read(setting)
            if current ~= nil then return current == flags.Kbm or current == flags.Any end
        end,
        set = function()
            local current = read(setting)
            if current == nil then return false end
            return setting.set(current == flags.Gamepad and flags.Any or flags.Kbm)
        end,
    }
end

local function row(label, value, ...)
    return { label = label, value = value, operations = { ... } }
end

function P:Groups()
    return {
        { "Camera & Controls",
            row("Max Camera Distance", "Maximum", cvar("cameraDistanceMaxZoomFactor", 2)),
            row("Camera Following Style", "Never Adjust Camera", cvar("cameraSmoothStyle", 0)),
            row("Auto Loot", "On", cvar("autoLootDefault", 1)),
            row("Sticky Targeting", "Off", cvar("deselectOnClick", 1)),
            row("Enable Interact Key", "On", interact()),
            row("A/D Movement", "Strafe", binding("A", "STRAFELEFT"), binding("D", "STRAFERIGHT")),
        },
        { "Combat & Casting",
            row("Mouseover Cast", "On", cvar("enableMouseoverCast", 1)),
            row("Mouseover Cast Modifier", "None", modifier("MOUSEOVERCAST", "NONE")),
            row("Self Cast", "Auto and Key Press",
                cvar("autoSelfCast", 1), modifier("SELFCAST", "ALT")),
            row("Target of Target", "On", cvar("showTargetOfTarget", 1)),
            row("Scrolling Combat Text", "On", cvar("enableFloatingCombatText", 1)),
        },
        { "Nameplates",
            row("Enemy Nameplates", "On", cvar("nameplateShowEnemies", 1)),
            row("Friendly Nameplates", "Off", alternatives(cvar("nameplateShowFriendlyPlayers", 0), cvar("nameplateShowFriends", 0))),
            row("Friendly NPC Nameplates", "Off", cvar("nameplateShowFriendlyNpcs", 0)),
            row("Nameplate Motion", "Stacking",
                alternatives(flag("nameplateStackingTypes", "NamePlateStackType", "Enemy"), cvar("nameplateMotion", 1))),
            row("Enemy Cast Bars", "On", cvar("nameplateShowEnemyCastbar", 1)),
            row("Highlight Important Casts", "On", flag("nameplateCastBarDisplay", "NamePlateCastBarDisplay", "HighlightImportantCasts")),
            row("Aggro Display", "On", flag("nameplateThreatDisplay", "NamePlateThreatDisplay", "Progressive")),
            row("Aggro Health Bar Color", "On", flag("nameplateThreatDisplay", "NamePlateThreatDisplay", "HealthBarColor")),
        },
        { "Interface & Unit Frames",
            row("Status Text", "Numeric and Percentage", cvar("statusTextDisplay", "BOTH")),
            row("Raid-Style Party Frames", "On", alternatives(cvar("useCompactPartyFrames", 1), raidPartyFrames)),
            row("Display Class Colors", "On", cvar("raidFramesDisplayClassColor", 1)),
            row("Display Power Bars", "On", cvar("raidFramesDisplayPowerBars", 1)),
            row("Display Aggro Highlight", "On", cvar("raidFramesDisplayAggroHighlight", 1)),
            row("Display Dispellable Debuffs", "On",
                alternatives(cvar("raidFramesDisplayOnlyDispellableDebuffs", 1), cvar("showDispelDebuffs", 1))),
        },
        { "Chat & Social",
            row("Profanity Filter", "Off", cvar("profanityFilter", 0)),
            row("Chat Timestamps", "Hours and minutes", cvar("showTimestamps", TIMESTAMP_FORMAT_HHMM_24HR or "%H:%M")),
            row("Chat Bubbles", "On", cvar("chatBubbles", 1)),
        },
        { "Questing & Inventory",
            row("Show Low-Level Quests", "On", alternatives(lowQuests, cvar("showTrivialQuests", 1))),
            row("Map Coordinates", "Player and cursor", cvar("worldMapShowPlayerCoords", 1), cvar("worldMapShowCursorCoords", 1)),
            row("In-Game Navigation", "On", cvar("showInGameNavigation", 1)),
            row("Combine Bags", "On", cvar("combinedBags", 1)),
            row("Open Loot Window at Mouse", "On", cvar("lootUnderMouse", 1)),
            row("Quest Objective Markers", "On", cvar("questPOI", 1)),
        },
        { "Keybinds",
            row("Open All Bags", "B", binding("B", "OPENALLBAGS")),
            row("Interact Key", "Alt + Space", binding("ALT-SPACE", "INTERACTTARGET")),
        },
    }
end

function P:Status(item)
    local matched = true
    for _, entry in ipairs(item.operations) do
        local current = read(entry)
        if current == nil then return "Unavailable" end
        if current ~= entry.target then matched = false end
    end
    return matched and "Already set" or "Ready"
end

function P:BindingScope()
    local scope = GetCurrentBindingSet and GetCurrentBindingSet()
    if scope == (ACCOUNT_BINDINGS or 1) then return "Account bindings" end
    if scope == (CHARACTER_BINDINGS or 2) then return "Character bindings" end
    return "Binding scope unavailable"
end

function P:Plan(groups, selected)
    local plan, conflicts, signature = {}, {}, { self:BindingScope() }
    for _, group in ipairs(groups) do
        for index = 2, #group do
            local item = group[index]
            if selected[item.label] and self:Status(item) ~= "Unavailable" then
                for _, entry in ipairs(item.operations) do
                    local current = read(entry)
                    if current ~= nil and current ~= entry.target then
                        plan[#plan + 1] = { entry = entry, label = item.label, previous = current }
                        if entry.key and current ~= "" then
                            local key = GetBindingText and GetBindingText(entry.key) or entry.key
                            conflicts[#conflicts + 1] = key .. " replaces " .. (_G["BINDING_NAME_" .. current] or current)
                            signature[#signature + 1] = entry.key .. "=" .. current
                        end
                    end
                end
            end
        end
    end
    return plan, conflicts, table.concat(signature, "|")
end

function P:Apply(groups, selected, approved)
    if InCombatLockdown() then return nil, "Leave combat before applying Quick Settings." end
    local plan, conflicts, signature = self:Plan(groups, selected)
    if #conflicts > 0 and approved ~= signature then return false, conflicts, signature end
    local changed, failures, bindings = 0, {}, {}
    local bindingSet = GetCurrentBindingSet and GetCurrentBindingSet()
    for _, change in ipairs(plan) do
        local entry = change.entry
        local ok, result = pcall(entry.set, entry.target)
        if ok and result ~= false and read(entry) == entry.target then
            if entry.saveBindings then bindings[#bindings + 1] = change else changed = changed + 1 end
        else
            failures[#failures + 1] = change.label
        end
    end
    if #bindings > 0 then
        local ok, saved = pcall(SaveBindings, bindingSet)
        if ok and saved ~= false then
            changed = changed + #bindings
        else
            for i = #bindings, 1, -1 do
                local change = bindings[i]
                pcall(change.entry.set, change.previous)
            end
            failures[#failures + 1] = "Save keyboard bindings"
        end
    end
    return changed, failures
end
