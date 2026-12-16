local project = arg[1] or "EstabonsQoL"
local folder = project .. "/"
local files = {}
for line in io.lines(folder .. "EstabonsQoL.toc") do
    if line:match("%.lua$") then
        local chunk, err = loadfile(folder .. line)
        assert(chunk, err)
        files[#files + 1] = chunk
        print("Parsed " .. line)
    end
end
assert(#files == 15)
local frames = {}
local methods = {
    SetScript = function(self, key, fn) self.scripts[key] = fn end,
    RegisterEvent = function(self, event) self.events[event] = true end,
    UnregisterAllEvents = function(self) self.events = {} end,
    UnregisterEvent = function(self, event) self.events[event] = nil end,
    SetAttribute = function(self, key, value) self.attrs[key] = value end,
    GetAttribute = function(self, key) return self.attrs[key] end,
    SetText = function(self, value) self.text = value end,
    AddMessage = function(self, value) self.lastMessage = value end,
    GetText = function(self) return self.text end,
    GetStringHeight = function() return 40 end,
    SetupMenu = function(self, generator) self.menuGenerator = generator end,
    GetStringWidth = function(self) return #(self.text or "") * 6 end,
    SetTexture = function(self, texture) self.texture = texture end,
    SetAlpha = function(self, alpha) self.alpha = alpha end,
    GetFontString = function(self) return self end,
    SetValue = function(self, value) self.value = value end,
    GetValue = function(self) return self.value end,
    GetVerticalScroll = function(self) return self.scrollOffset or 0 end,
    SetVerticalScroll = function(self, value) self.scrollOffset = value end,
    SetSize = function(self, w, h) self.width, self.height = w, h end,
    SetPoint = function(self, ...) self.points = self.points or {} self.points[#self.points + 1] = { ... } end,
    ClearAllPoints = function(self) self.points = {} end,
    SetColorTexture = function(self, ...) self.color = { ... } end,
    SetHeight = function(self, h) self.height = h end,
    SetWidth = function(self, w) self.width = w end,
    SetChecked = function(self, value) self.checked = value end,
    GetChecked = function(self) return self.checked end,
    GetFont = function() return "Fonts/FRIZQT__.TTF", 12 end,
    GetFrameLevel = function() return 1 end,
    GetEffectiveScale = function() return 1 end,
    GetCenter = function() return 640, 360 end,
    GetWidth = function(self) return self.width or 450 end,
    GetHeight = function(self) return self.height or 185 end,
    GetCVar = function() return "0" end,
    GetName = function(self) return self.name end,
    GetParent = function(self) return self.parent end,
    SetParent = function(self, parent) self.parent = parent end,
    SetOwner = function(self, owner) self.owner = owner end,
    SetScale = function(self, scale) self.scale = scale end,
    ClearLines = function(self) self.tooltipLines = {} end,
    AddLine = function(self, text) self.tooltipLines[#self.tooltipLines + 1] = text end,
    SetShown = function(self, shown) self.shown = shown end,
    Show = function(self) self.shown = true end,
    Hide = function(self) self.shown = false end,
    IsShown = function(self) return self.shown end,
}
local function noop() end
local function frame(_, name)
    local o = setmetatable({ name = name, scripts = {}, events = {}, attrs = {} }, { __index = function(_, key) return methods[key] or (key:match("^[A-Z]") and noop or nil) end })
    frames[#frames + 1] = o
    if name then _G[name] = o end
    return o
end
methods.CreateTexture, methods.CreateFontString, methods.CreateMaskTexture = frame, frame, frame
methods.CreateLine = frame
CreateFrame = frame
UIParent, GameFontHighlight = frame(), frame()
SlashCmdList = {}
local now = 120
function GetTime() return now end
function UnitName() return "Test" end
function GetRealmName() return "Mock Forever" end
local xp = 100
function UnitXP() return xp end
function UnitXPMax() return 400 end
function UnitLevel() return 10 end
function UnitFactionGroup() return "Alliance" end
function GetXPExhaustion() return 70 end
function SecondsToTime() return "time" end
function InCombatLockdown() return false end
function GetCVar() return "1" end
function SetCVar() end
function GetBindingKey() return "F" end
function GetBindingText(key) return key end
function GetCVarBool() return false end
function GetSpellInfo() return "Fishing" end
function UnitExists() return false end
function GetInventoryItemID() end
function GetCursorInfo() end
function UnitCastingInfo() end
function UnitChannelInfo() end
function UnitIsDeadOrGhost() return false end
function canaccessvalue() return true end
function wipe(t) for k in pairs(t) do t[k] = nil end return t end
unpack = table.unpack or unpack
function strtrim(s) return s:match("^%s*(.-)%s*$") end
C_Timer = { NewTicker = function() return { Cancel = noop } end, After = noop }
C_Texture = { GetAtlasInfo = function() return nil end }
C_CVar = { GetCVar = GetCVar, SetCVar = SetCVar }
C_GamePad = { IsEnabled = function() return false end }
C_Container = { GetContainerNumSlots = function() return 0 end, GetContainerNumFreeSlots = function() return 20, 0 end }
C_Container.UseContainerItem = noop
C_Container.GetContainerItemInfo = noop
function hooksecurefunc(object, name, callback)
    local original = object[name]
    object[name] = function(...)
        original(...)
        callback(...)
    end
end
C_Item = { GetItemInfo = function() return "Trout", nil, 1, nil, nil, nil, nil, nil, nil, 12345, 15 end, GetItemCount = function() return 0 end }
ClearOverrideBindings, SetOverrideBindingClick, RegisterStateDriver = noop, noop, noop
SecureHandlerSetFrameRef = function(owner, key, reference)
    owner.refs = owner.refs or {}
    owner.refs[key] = reference
end
SecureHandlerWrapScript = function(target, script, owner, snippet)
    target.wrapped = target.wrapped or {}
    target.wrapped[script] = { owner = owner, snippet = snippet }
end
SecureHandlerExecute = noop
math.atan2 = math.atan2 or math.atan
LOOT_ITEM_SELF_MULTIPLE = "You receive loot: %sx%d."
YOU_LOOT_MONEY = "You loot %s."
SILVER_AMOUNT = "%d Silver"
COMBATLOG_XPGAIN_FIRSTPERSON = "%s dies, you gain %d experience."
local Q
local simulateSpacing = true
local function send(event, ...)
    if simulateSpacing and Q and (event == "CHAT_MSG_MONEY" or event == "CHAT_MSG_LOOT") then
        now = math.max(now, Q.modules.loot.nextFeedAt or now)
    end
    for _, f in ipairs(frames) do
        if f.events[event] and f.scripts.OnEvent then f.scripts.OnEvent(f, event, ...) end
    end
end
Minimap = CreateFrame("Frame")
Minimap:SetSize(140, 140)
local builtinCoins = os.getenv("FQOL_MOCK_COIN_TEXTURES") == "1"
GetFileIDFromPath = function(path)
    if not builtinCoins then return end
    return ({ ["UI-GoldIcon.blp"] = 101, ["UI-SilverIcon.blp"] = 102, ["UI-CopperIcon.blp"] = 103 })[path:match("[^\\]+$")]
end
Q = {}
for _, chunk in ipairs(files) do chunk(project, Q) end
assert(#Q.order == 9)
send("PLAYER_LOGIN")
assert(Q.character and not Q.character.setup)
for _, f in ipairs(frames) do
    if f.text == "Save my choices" then f.scripts.OnClick(f) break end
end
assert(Q.character.setup)
for _, module in ipairs(Q.order) do Q.character.enabled[module.key] = true end
Q.Apply()
xp = 140
send("PLAYER_XP_UPDATE", "player")
send("CHAT_MSG_COMBAT_XP_GAIN", "Mob 1 dies, you gain 10 experience. (+5 rested)")
send("CHAT_MSG_COMBAT_XP_GAIN", "Mob 2 dies, you gain 30 experience.")
send("QUEST_TURNED_IN", 55, 25)
assert(Q.modules.xp.gained == 40 and Q.modules.xp.sampleXP == 40 and Q.modules.xp.questXP == 25)
local link = "|cffffffff|Hitem:101|h[Trout]|h|r"
send("CHAT_MSG_LOOT", "You receive loot: " .. link .. "x3.")
send("CHAT_MSG_MONEY", "You loot 5 Silver.")
assert(Q.modules.loot.items[link] == 3 and Q.modules.loot.money == 500)
Q.modules.loot.session:Toggle()
send("CHAT_MSG_LOOT", "You receive loot: " .. link .. "x2.")
assert(Q.modules.loot.items[link] == 3)
Q.modules.fishing:Toggle()
assert(Q.modules.fishing.active and Q.character.fishingAudio)
Q.modules.fishing:Toggle()
assert(not Q.modules.fishing.active and not Q.character.fishingAudio)
assert(Q.SaveSharedProfile("Test preset"))
Q.LoadSharedProfile("Test preset")
Q.UseCharacterProfile()
assert(Q.Config("xp").width == 440)
Q.modules.loot:Reset()
Q.modules.xp:Reset()
assert(Q.modules.loot.money == 0 and Q.modules.xp.sampleXP == 0)
-- Settings pages and the editor use ordinary, non-secure click handlers.
local function click(text, last)
    local found
    for _, frame in ipairs(frames) do
        if frame.text == text and frame.scripts.OnClick then
            found = frame
            if not last then break end
        end
    end
    assert(found, text)
    found.scripts.OnClick(found)
end
local quickPageStart = #frames + 1
click("Quick Settings")
local quickPageText = {}
for i = quickPageStart, #frames do
    local text = frames[i].text
    if text then quickPageText[text] = true end
end
assert(quickPageText["WoW Forever New Character Settings"] and quickPageText["Auto Loot - On"]
    and quickPageText["Select All"] and quickPageText["Save & Reload"])
click("Loot scroll and tracker")
click("Experience bar")
click("✓ Default · Aa 123", true)
click("Gathering highlights")
click("Radial menus")
local radial = Q.modules.radial.engine
local data = radial:GetRadial(radial:GetDefaultRadialID())
assert(data.name == "Default" and #data.buttons == 10)
assert(data.buttons[1].panel == "character" and data.buttons[6].id == 6948 and data.buttons[10].panel == "groupfinder")
Q.modules.radial:Apply(true)
assert(#radial:GetRadialOrder() == 1 and #data.buttons == 10)
local starterID = radial:GetDefaultRadialID()
assert(radial:IsStarterRadial(starterID) and not radial:GetRadialKey(starterID))
radial:RenameRadial(starterID, "Should stay Default")
radial:DeleteRadial(starterID)
assert(radial:GetRadial(starterID) == data and data.name == "Default")
click("Remove slot", true)
assert(#data.buttons == 10)
click("Apply", true)
for _, field in ipairs(frames) do
    if field.text == "Custom wheel" and field.scripts.OnEnterPressed then
        field:SetText("Fishing shortcuts")
        field.scripts.OnEnterPressed(field)
        break
    end
end
local copyID = radial:GetRadialOrder()[2]
assert(copyID and radial:GetRadial(copyID).name == "Fishing shortcuts" and #radial:GetRadial(copyID).buttons == 9)
assert(#data.buttons == 10 and not radial:GetRadialKey(copyID))
radial:SetRadialKey(starterID, "G")
radial:SetRadialKey(copyID, "H")
local testBindings = radial:ResolveKeys()
assert(testBindings.G == starterID and testBindings.H == copyID)
radial:SetRadialKey(starterID, "")
radial:DeleteRadial(copyID)
click("Radial menus", true)
print("Default edits save a named copy and both wheels can be bound independently.")
data.buttons = {} -- Exercise the existing editor flow on an empty wheel.

local editor = Q.CreateRadialEditor(UIParent, radial, radial:GetDefaultRadialID(), Q.Config("radial"))
for _ = 1, 6 do
    for i = #frames, 1, -1 do
        local frame = frames[i]
        if frame.text and frame.text:find("  ›", 1, true) and frame.scripts.OnClick then
            frame.scripts.OnClick(frame)
            break
        end
    end
end
for i = #frames, 1, -1 do
    local frame = frames[i]
    if frame.result and frame.result.name == "Fishing mode" then frame.scripts.OnClick(frame) break end
end
assert(data.buttons[1] and data.buttons[1].kind == "fishing" and not Q.modules.fishing.active)
click("Choose icon", true)
for i = #frames, 1, -1 do
    local frame = frames[i]
    if frame.result and frame.result.icon == 134414 then frame.scripts.OnClick(frame) break end
end
assert(data.buttons[1].customIcon == 134414)
click("Use action icon", true)
assert(data.buttons[1].customIcon == nil)
click("Remove slot", true)
assert(#data.buttons == 0)
local loot = Q.modules.loot
loot.session:Toggle()
for i = 1, 30 do
    local item = ("|cffffffff|Hitem:%d|h[Item %02d]|h|r"):format(1000 + i, i)
    send("CHAT_MSG_LOOT", "You receive loot: " .. item .. "x1.")
end
assert(#loot.entries == 30 and loot.itemRows[1].link:find("1001"))
loot.scroll:SetVerticalScroll(230)
loot:DrawItems()
assert(loot.itemRows[1].link:find("1011"))
loot:Reset()
assert(#loot.entries == 0 and loot.empty.shown and not loot.itemRows[1].shown)
print("Mock login, first-run save, all module enable, XP/loot events, fishing audio, profiles and resets passed.")
local fish = Q.modules.fishing
local rank, bonus
C_TradeSkillUI = { GetProfessionInfoBySkillLineID = function() return { skillLevel = 0, skillModifier = 0 } end }
C_SkillInfo = {
    GetNumSkillLines = function() return 1 end,
    GetSkillLineInfo = function() return { skillID = 356, rank = 300, modifier = 125 } end,
}
rank, bonus = Q.ReadFishingSkill()
assert(rank == 300 and bonus == 125)
C_Map = { GetBestMapForUnit = function() return 1447 end }
local minimum, reliable = Q.ReadFishingArea()
assert(minimum == 205 and reliable == 300)
GetSubZoneText = function() return "Bay of Storms" end
minimum, reliable = Q.ReadFishingArea()
assert(minimum == 330 and reliable == 425)
fish.fishButton.scripts.OnClick(fish.fishButton)
assert(fish.active and fish.text.text:find("425 effective", 1, true) and fish.text.text:find("330 minimum", 1, true))
fish.fishButton.scripts.OnClick(fish.fishButton)
assert(not fish.active)
GuildMicroButton = frame()
MICRO_BUTTONS = { "GuildMicroButton", "ExtraMicroButton" }
ExtraMicroButton = frame()
click("Mini menu", true)
for i = #frames, 1, -1 do
    local f = frames[i]
    if f.result and f.result.entry and f.result.entry.panel == "guild" then f.scripts.OnClick(f) break end
end
assert(data.buttons[1].panel == "guild")
assert(radial:ResolveEntry(data.buttons[1]).attributes.macrotext == "/click GuildMicroButton")
assert(radial:MiniMenuPanels().ExtraMicroButton)
print("Fishing skill fallback, zone exceptions, on-screen toggle, and radial mini-menu assignment passed.")
local activeBinding
SetOverrideBinding = function(_, _, key, action) activeBinding = { key, action } end
SetOverrideBindingClick = function(_, _, key, action) activeBinding = { key, action } end
ClearOverrideBindings = function() activeBinding = nil end
local config = Q.Config("fishing")
config.actionKey = "BUTTON4"
fish:Toggle()
assert(activeBinding and activeBinding[1] == "BUTTON4" and activeBinding[2] == "ForeverQoLFishingAction")
assert(fish.bindingText.text:find("BUTTON4", 1, true))
UnitChannelInfo = function() return "Fishing" end
fish:Update()
assert(activeBinding and activeBinding[1] == "BUTTON4" and activeBinding[2] == "INTERACTTARGET")
fish:Toggle()
assert(not activeBinding)
config.actionKey = ""
UnitChannelInfo = function() end
fish:Toggle()
assert(activeBinding and activeBinding[1] == "F")
fish:Toggle()
print("Custom fishing cast, native catch, cleanup, and default binding passed.")
click("Fishing")
local cursor
GetCursorInfo = function()
    if cursor then return "item", cursor, "item:" .. cursor end
end
ClearCursor = function() cursor = nil end
local previousItemInfo = C_Item.GetItemInfo
C_Item.GetItemInfo = function(value)
    local id = tonumber(tostring(value):match("%d+"))
    if id == 6256 then return "Fishing Pole", "item:6256", nil, nil, nil, nil, nil, nil, "INVTYPE_2HWEAPON", 133887, 1, 2, 20 end
    if id == 100 then return "Sword", "item:100", nil, nil, nil, nil, nil, nil, "INVTYPE_WEAPON", 134400, 1, 2, 7 end
    if id == 101 then return "Shield", "item:101", nil, nil, nil, nil, nil, nil, "INVTYPE_SHIELD", 134401, 1, 4, 6 end
    return previousItemInfo(value)
end
local function drop(label, id)
    for _, f in ipairs(frames) do
        if f.text == label and f.parent and f.parent.scripts.OnReceiveDrag then
            cursor = id
            f.parent.scripts.OnReceiveDrag(f.parent)
            assert(not cursor)
            return
        end
    end
    error(label)
end
local drops = {}
for _, f in ipairs(frames) do if f.scripts.OnReceiveDrag then drops[#drops + 1] = f end end
assert(#drops >= 3)
for index, id in ipairs({ 6256, 100, 101 }) do
    cursor = id
    drops[#drops - 3 + index].scripts.OnReceiveDrag()
    assert(not cursor)
end
assert(Q.character.fishingSlots.pole == "item:6256" and Q.character.fishingSlots.main == "item:100" and Q.character.fishingSlots.off == "item:101")
local equipped = { [16] = 100, [17] = 101 }
GetInventoryItemID = function(_, slot) return equipped[slot] end
GetInventoryItemLink = function(_, slot) return equipped[slot] and "item:" .. equipped[slot] end
C_Item.GetItemCount = function() return 1 end
C_Item.EquipItemByName = function(item, slot)
    local id = tonumber(tostring(item):match("%d+"))
    equipped[slot] = id
    if id == 6256 then equipped[17] = nil end
end
GetWeaponEnchantInfo = function() return true end
fish:Toggle()
assert(fish.active and equipped[16] == 6256 and not equipped[17])
fish:Toggle()
assert(not fish.active and equipped[16] == 100 and equipped[17] == 101 and not Q.character.fishingGear)
print("Drag-and-drop gear and two-handed pole round trip passed.")
IsAltKeyDown = function() return false end
IsControlKeyDown = function() return false end
IsShiftKeyDown = function() return true end
click("Radial menus")
click("Click to record", true)
local capture
for _, f in ipairs(frames) do if f.record then capture = f end end
assert(capture and not capture.controller)
capture.scripts.OnKeyDown(capture, "G")
capture.scripts.OnKeyUp(capture, "G")
assert(radial:GetRadialKey(radial:GetDefaultRadialID()) == "SHIFT-G")
click("Fishing")
click("Click to record", true)
assert(capture.controller)
capture.scripts.OnGamePadButtonUp(capture, "PAD1")
assert(config.controllerActionKey == "PAD1")
config.actionKey = "BUTTON4"
local recorded = {}
SetOverrideBinding = function(_, _, key, action) recorded[key] = action end
SetOverrideBindingClick = function(_, _, key, action) recorded[key] = action end
ClearOverrideBindings = function() recorded = {} end
fish:Toggle()
assert(recorded.PAD1 == "ForeverQoLFishingAction" and recorded.BUTTON4 == recorded.PAD1)
UnitChannelInfo = function() return "Fishing" end
fish:Update()
assert(recorded.PAD1 == "INTERACTTARGET" and recorded.BUTTON4 == recorded.PAD1)
fish:Toggle()
assert(next(recorded) == nil)
config.actionKey, config.controllerActionKey = "PAD2", ""
fish:Apply(true)
assert(config.actionKey == "" and config.controllerActionKey == "PAD2")
print("Recorded radial chord, fishing controller, both active keys, and migration passed.")

loot:Reset()
loot.money = 3
loot.session.started = GetTime() - 3600
loot.session.elapsed = 0
loot:Apply(true)
assert(loot.text.text:find(builtinCoins and "3|T103:13:13|t/hr" or "3c/hr", 1, true))
loot.money = 10203
loot:Apply(true)
assert(loot.text.text:find(builtinCoins and "1|T101:13:13|t 2|T102:13:13|t 3|T103:13:13|t/hr" or "1g 2s 3c/hr", 1, true))
GetCoinTextureString = function(amount, size)
    assert(size > 0)
    return tostring(amount) .. "|Tcoin:13|t"
end
loot.money = 3
loot:Apply(true)
assert(loot.text.text:find("3|Tcoin:13|t/hr", 1, true))
send("CHAT_MSG_MONEY", "You loot 5 Silver.")
assert(loot.feedRows[1].coins[1].label.text == "5" and loot.feedRows[1].coins[1].icon.shown)
assert(not loot.feedRows[1].name.shown)
GetCoinTextureString = function() return "plain text" end
loot.money = 0
loot:Apply(true)
assert(loot.text.text:find(builtinCoins and "0|T103:13:13|t/hr" or "0c/hr", 1, true))
print("Loot coin icons, text fallback, mixed denominations, and 3 copper per hour passed.")
local glowModule = Q.modules.gather
local glow = glowModule:NewGlow(UIParent)
local appearance = glowModule:Appearance("herb")
assert(appearance.beam and appearance.height == -45)
glow:Configure(appearance, 1)
assert(glow.scripts.OnUpdate)
glow.scripts.OnUpdate(glow, .05)
appearance.beam, appearance.speed = false, 0
glow:Configure(appearance, .72, 110)
assert(not glow.scripts.OnUpdate)
print("Layered gathering glow and static preview configuration passed.")
local uiCaster = ForeverQoL_RadialCaster
local uiCatcher = ForeverQoL_RadialCatcher
local header = uiCatcher.wrapped.OnClick.owner
local attrs = header.attrs
local env = setmetatable({
    ACTIVE = "test", ROOT = "test", MODE = "click", OPENX = 225, OPENY = 100, CHILD = {},
    gmatch = string.gmatch, newtable = function() return {} end,
}, { __index = _G })
attrs["test-count"], attrs["test-clickradius"], attrs["test-clickhit"] = 4, 70, 30
attrs["test-s1-1-type"], attrs["test-s1-1-spell"] = "spell", 7620
attrs["test-mousekey"] = nil
local wasClosed, opened
local control = {}
function control:GetAttribute(key) return attrs[key] end
function control:GetFrameRef(key) return header.refs[key] end
function control:CallMethod() end
function control:RunAttribute(key, ...)
    if key == "flare-closeclick" then
        if env.MODE == "click" then wasClosed, env.MODE = true, nil end
    elseif key == "flare-openclick" then
        opened, env.MODE, env.ROOT = true, "click", ...
        return true
    elseif attrs[key] then
        return assert(load("return function(self, ...) " .. attrs[key] .. " end", key, "t", env))()(self, ...)
    end
end
local px, py = 225, 170
function header.refs.wheel:GetMousePosition()
    return px / self:GetWidth(), py / self:GetHeight()
end
assert(control:RunAttribute("flare-select") == 1)
local catcher = assert(load("return function(self, control, button) " .. uiCatcher.wrapped.OnClick.snippet .. " end", "catcher", "t", env))()
local target = frame()
catcher(target, control, "LeftButton")
assert(wasClosed and target.attrs.spell == 7620)
env.MODE, wasClosed, px, py = "click", nil, 410, 170
target = frame()
catcher(target, control, "LeftButton")
assert(wasClosed and not target.attrs.spell)
local caster = assert(load("return function(self, control, button, down) " .. uiCaster.wrapped.OnClick.snippet .. " end", "caster", "t", env))()
wasClosed = nil
caster(frame(), control, "test", true)
assert(opened and env.MODE == "click")
caster(frame(), control, "test", false)
assert(not wasClosed)
caster(frame(), control, "test", true)
assert(wasClosed and not env.MODE)
attrs["test-mousekey"], opened = "BUTTON4", nil
caster(frame(), control, "test", true)
assert(not opened)
caster(frame(), control, "test", false)
assert(opened)
IsShiftKeyDown = function() return false end
wasClosed, px, py = nil, 225, 170
catcher(frame(), control, "Button4")
assert(wasClosed)
loot:Reset()
loot.session.started = GetTime()
local sampleLink = "|cffffffff|Hitem:275|h[Plain Name]|h|r"
local genericInfo = C_Item.GetItemInfo
C_Item.GetItemInfo = function(value)
    if value == sampleLink then return "Plain Name", value, 3, nil, nil, nil, nil, nil, nil, 12345, 10203 end
    return genericInfo(value)
end
ITEM_QUALITY_COLORS = { [3] = { hex = "|cff0070dd" } }
send("CHAT_MSG_LOOT", "You receive loot: " .. sampleLink .. "x1.")
local row = loot.feedRows[1]
assert(row.name.text == "|cff0070ddPlain Name|r ×1")
assert(row.icon.texture == 12345 and row.icon.points[1][5] == 0 and row.name.points[1][5] == 0)
assert(row.coins[1].label.text == (builtinCoins and "1" or "1g"))
assert(row.coins[2].label.text == (builtinCoins and "2" or "2s"))
assert(row.coins[3].label.text == (builtinCoins and "3" or "3c"))
assert(row.coins[1].icon.points[1][2] == row.coins[1].label and row.coins[1].icon.points[1][5] == 0)
assert(loot.itemRows[1].name.text == row.name.text and loot.itemRows[1].link == sampleLink)
print("Secure radial opening, selection, dismissal and repeat binding passed. Loot labels and inline alignment passed.")
local targetGUID, targetName, object = "Creature-0-1-2-3-4", "Chest Scavenger", false
UnitGUID = function() return targetGUID end
UnitName = function() return targetName end
UnitIsGameObject = function() return object end
C_NamePlate = { GetNamePlateForUnit = function() return UIParent end }
local gathering = Q.modules.gather
gathering:Refresh()
assert(not gathering.halo.shown)
targetGUID, targetName, object = "GameObject-0-1-2-3-4", "Battered Chest", true
gathering:Refresh()
assert(gathering.halo.shown)
targetName = "Silverleaf"
gathering:Refresh()
assert(not gathering.halo.shown)
targetGUID, targetName = nil, nil
C_TooltipInfo = { GetUnit = function() return { lines = { { leftText = "Battered Chest" } } } end }
gathering:Refresh()
assert(gathering.halo.shown)
object = false
gathering:Refresh()
assert(not gathering.halo.shown)
print("Chest object glows, corpse and herb rejection, and tooltip fallback passed.")
local cursorTexture = "Interface\\Cursor\\GatherHerbs"
gathering.probe.SetTexture = function(self, texture) self.texture = texture end
gathering.probe.GetTexture = function(self) return self.texture end
SetUnitCursorTexture = function(texture)
    texture:SetTexture(cursorTexture)
    return true
end
targetGUID, targetName, object = "GameObject-0-1-2-3-4", "Silverleaf", true
gathering:Refresh()
assert(gathering.halo.shown)
targetName, cursorTexture = "Copper Vein", "Interface\\Cursor\\UnableMine"
gathering:Refresh()
assert(gathering.halo.shown)
Q.Config("gather").ore = false
gathering:Refresh()
assert(not gathering.halo.shown)
Q.Config("gather").ore = true
targetGUID, targetName, object, cursorTexture = "Creature-0-1-2-3-4", "Dead Beast", false, "Interface\\Cursor\\LootAll"
gathering:Refresh()
assert(not gathering.halo.shown)
cursorTexture = "Interface\\Cursor\\Skin"
gathering:Refresh()
assert(not gathering.halo.shown)
print("Selected herbs, ore, category toggles, and lootable/skinnable corpse filtering passed.")
local lootStyle = Q.Config("loot")
assert(loot.divider.points[1][2] == loot.text and loot.divider.points[1][5] == -4)
assert(loot.scroll.points[1][2] == loot.divider and loot.scroll.points[1][5] == -3)
lootStyle.dividerGap, lootStyle.dividerThickness, lootStyle.dividerOpacity, lootStyle.dividerR = 7, 3, .5, .8
local clock = loot.clock
loot:ApplyDivider()
assert(loot.divider.points[1][5] == -7 and loot.divider.height == 3)
assert(loot.divider.color[1] == .8 and loot.divider.color[4] == .5 and loot.clock == clock)
lootStyle.dividerThickness = 0
loot:ApplyDivider()
assert(not loot.divider.shown)
print("Compact loot header anchors and adjustable divider passed.")
click("Help")
local helpBody
for _, f in ipairs(frames) do
    if f.text and f.text:find("The minimum-rarity menu shows items of the selected rarity or higher in the feed.", 1, true) then helpBody = f break end
end
assert(helpBody)
local first = #frames + 1
lootStyle.rarities, lootStyle.minQuality = { [2] = true, [5] = true }, 0
click("Loot scroll and tracker")
assert(not lootStyle.rarities and lootStyle.minQuality == 2)
local rarityControl
for i = first, #frames do
    local widget = frames[i]
    if widget.text == "Uncommon" and widget.scripts.OnClick then rarityControl = widget break end
end
assert(rarityControl)
rarityControl.scripts.OnClick(rarityControl)
local rarityOptions = rarityControl.eqolPicker.rows
assert(#rarityOptions == 6 and rarityOptions[1].text == "Poor" and rarityOptions[6].text == "Legendary")
assert(rarityOptions[3].entry.selected())
local gapBox, opacityBox
for i = first, #frames do
    local f = frames[i]
    if f.scripts.OnEnterPressed and f.text == "7" then gapBox = f end
    if f.scripts.OnEnterPressed and f.text == "50%" then opacityBox = f end
end
assert(gapBox and opacityBox)
gapBox:SetText("999")
gapBox.scripts.OnEnterPressed(gapBox)
assert(lootStyle.dividerGap == 7)
gapBox:SetText("0")
gapBox.scripts.OnEnterPressed(gapBox)
assert(lootStyle.dividerGap == 0 and loot.divider.points[1][5] == 0)
opacityBox:SetText("33%")
opacityBox.scripts.OnEnterPressed(opacityBox)
assert(lootStyle.dividerOpacity == .33 and loot.divider.color[4] == .33)
opacityBox:SetText("not a number")
opacityBox.scripts.OnEscapePressed(opacityBox)
assert(opacityBox.text == "33%")
local beforeFeed = loot.feedEntries[#loot.feedEntries]
local rarityItem = "|cffffffff|Hitem:286|h[Common item]|h|r"
send("CHAT_MSG_LOOT", "You receive loot: " .. rarityItem .. "x1.")
assert(loot.feedEntries[#loot.feedEntries] == beforeFeed and loot.items[rarityItem] == 1)
rarityOptions[2].scripts.OnClick(rarityOptions[2])
assert(rarityOptions[2].entry.selected() and rarityControl.text == "Common")
send("CHAT_MSG_LOOT", "You receive loot: " .. rarityItem .. "x1.")
assert(loot.feedEntries[#loot.feedEntries] ~= beforeFeed and loot.items[rarityItem] == 2)
print("Help, bounded slider input, and minimum rarity dropdown, migration and filtering passed.")
lootStyle.direction = "DOWN"
loot:Apply(true)
local firstDown, secondDown = loot.feedRows[1], loot.feedRows[2]
assert(firstDown.motion.points[1][1] == "TOP" and firstDown.motion.points[1][2] == loot.feedFrame)
assert(secondDown.entry.target < firstDown.entry.target)
now = now + lootStyle.duration + .55
loot:UpdateFeed()
assert(math.abs(loot.feedRows[1].alpha - .5) < .001)
now = now + 1
loot:UpdateFeed()
assert(not loot.feedRows[1] and not loot.feedFrame.scripts.OnUpdate)
print("Loot feed row alignment, direction, fade and expiry passed.")
lootStyle.direction = "UP"
loot:Apply(true)
send("CHAT_MSG_LOOT", "You receive loot: " .. rarityItem .. "x1.")
local animatedLoot = loot.feedRows[1]
assert(animatedLoot.alpha == 0)
now = now + .17
loot:UpdateFeed()
assert(math.abs(animatedLoot.alpha - .5) < .001)
local rise = animatedLoot.motion.points[#animatedLoot.motion.points][5]
now = now + .5
loot:UpdateFeed()
assert(animatedLoot.alpha == 1 and animatedLoot.motion.points[#animatedLoot.motion.points][5] > rise)
lootStyle.animation = false
loot:Apply(true)
assert(animatedLoot.alpha == 1 and animatedLoot.motion.points[#animatedLoot.motion.points][5] == 0)
print("Eased feed entrance, upward drift, and animation toggle passed.")
local firstLootControl = #frames + 1
click("Loot scroll and tracker")
local order = {}
for i = firstLootControl, #frames do
    local f = frames[i]
    if f.text then order[f.text] = i end
end
assert(order["Loot Feed"] < order["Feed Height"])
assert(order["Feed Height"] < order["Session Tracker"])
assert(order["Session Tracker"] < order["Gap above divider"])
assert(order["Gap above divider"] < order["Session Width"])
assert(order["Session Width"] < order["Font size"])
print("Loot feed and session appearance settings are grouped and ordered.")
local feedAppearance = loot:FeedAppearance()
local originalWidth = feedAppearance.width
feedAppearance.width = 255
send("CHAT_MSG_LOOT", "You receive loot: " .. rarityItem .. "x1.")
local compactRow = loot.feedRows[1]
assert(compactRow.priceDivider.shown and compactRow.priceDivider.width == 1)
assert(compactRow.priceDivider.points[1][2] == compactRow.name and compactRow.priceDivider.points[1][4] == 4)
assert(compactRow.money.points[1][2] == compactRow.priceDivider and compactRow.money.points[1][4] == 4)
assert(compactRow.name.width == compactRow.name:GetStringWidth())
local longLink = "|cffffffff|Hitem:999|h[" .. string.rep("Long Item Name ", 20) .. "]|h|r"
local getFeedItem = C_Item.GetItemInfo
C_Item.GetItemInfo = function(value)
    if value == longLink then return longLink:match("|h%[(.-)%]|h"), value, 1, nil, nil, nil, nil, nil, nil, 12345, 10203 end
    return getFeedItem(value)
end
send("CHAT_MSG_LOOT", "You receive loot: " .. longLink .. "x1.")
compactRow = loot.feedRows[1]
local maxNameWidth = feedAppearance.width - 6 - 13 - 6 - 9 - compactRow.money:GetWidth()
assert(compactRow.name.width == maxNameWidth and compactRow.name.width < compactRow.name:GetStringWidth())
feedAppearance.width = originalWidth
print("Loot prices follow short item names and keep room beside long names.")

send("CHAT_MSG_MONEY", "You loot 5 Silver.")
assert(not loot.feedRows[1].priceDivider.shown)
print("Price divider is visible on valued items and hidden on currency-only rows.")
lootStyle.feed = false
loot:Apply(true)
lootStyle.feed, lootStyle.animation, lootStyle.direction = true, true, "UP"
loot:Apply(true)
simulateSpacing = false
send("CHAT_MSG_LOOT", "You receive loot: " .. rarityItem .. "x1.")
send("CHAT_MSG_LOOT", "You receive loot: " .. longLink .. "x1.")
send("CHAT_MSG_MONEY", "You loot 5 Silver.")
assert(#loot.feedEntries == 1 and #loot.feedQueue == 2)
local oldest = loot.feedEntries[1]
local currentRow = loot.feedRows[1]
assert(currentRow.motion.points[#currentRow.motion.points][1] == "BOTTOM")
assert(currentRow.motion.points[#currentRow.motion.points][4] == 0)
assert(currentRow.motion.width == 13 + 6 + currentRow.name.width + 9 + currentRow.money.width)
now = now + .47
loot:UpdateFeed()
assert(#loot.feedEntries == 1 and oldest.offset == 0)
local positionBefore = currentRow.motion.points[#currentRow.motion.points][5]
now = now + .06
loot:UpdateFeed()
assert(loot.feedRows[2] == currentRow)
local positionAfter = currentRow.motion.points[#currentRow.motion.points][5]
assert(positionAfter > positionBefore and positionAfter - positionBefore < 1)
assert(#loot.feedEntries == 2 and #loot.feedQueue == 1)
assert(oldest.offset == 0 and oldest.target > 0)
local incoming = loot.feedEntries[2]
assert(incoming.link == longLink and incoming.offset < 0)
local initialGap = oldest.offset - incoming.offset
assert(initialGap == oldest.target)
now = now + .23
loot:UpdateFeed()
assert(math.abs(oldest.offset - oldest.target * .5) < .001)
assert(math.abs(oldest.offset - incoming.offset - initialGap) < .001)
now = now + .30
loot:UpdateFeed()
assert(#loot.feedEntries == 3 and #loot.feedQueue == 0 and loot.feedEntries[3].copper == 500)
assert(loot.feedRows[3] == currentRow)
assert(loot.feedRows[1].motion.width == loot.feedRows[1].money.width)
print("Loot entries are centered and burst pickups slide in at separate times in acquisition order.")
local experience = Q.modules.xp
local menuOptions = {}
experience.frame.scripts.OnMouseUp(experience.frame, "LeftButton")
assert(not experience.frame.eqolPicker)
experience.frame.scripts.OnMouseUp(experience.frame, "RightButton")
assert(experience.frame.eqolPicker:IsShown())
for _, row in ipairs(experience.frame.eqolPicker.rows) do
    menuOptions[row:GetText()] = function() row.scripts.OnClick(row) end
end
experience.gained, experience.killXP, experience.sampleXP, experience.samples, experience.questXP = 100, 50, 25, { 25 }, 60
local started = experience.session.started
menuOptions["Reset kills"]()
assert(experience.gained == 100 and experience.killXP == 0 and experience.sampleXP == 0 and #experience.samples == 0)
assert(experience.questXP == 60 and experience.session.started == started)
experience.killXP = 5
menuOptions["Reset quests"]()
assert(experience.questXP == 0 and experience.gained == 100 and experience.killXP == 5)
experience.questXP = 60
menuOptions["Reset XP per hour"]()
assert(experience.gained == 0 and experience.session:Time() == 0 and experience.questXP == 60 and experience.killXP == 5)
if experience.session.started then experience.session:Toggle() end
menuOptions["Reset all"]()
assert(experience.session.started and experience.gained == 0 and experience.killXP == 0 and experience.questXP == 0)
local startXP = UnitXP("player")
local liveXP = startXP + 22
UnitXP = function() return liveXP end
send("PLAYER_XP_UPDATE", "player")
send("QUEST_TURNED_IN", 101, 7)
send("CHAT_MSG_COMBAT_XP_GAIN", "Wolf dies, you gain 15 experience.")
assert(experience.gained == 22 and experience.questXP == 7 and experience.killXP == 15)
experience.session:Toggle()
liveXP = liveXP + 10
menuOptions["Reset kills"]()
assert(experience.session.started and experience.gained == 22 and experience.questXP == 7)
liveXP = liveXP + 4
send("PLAYER_XP_UPDATE", "player")
assert(experience.gained == 26 and experience.killXP == 0)
print("XP resets resume tracking, preserve other statistics, and skip gains made while paused.")
local dings = 0
PlaySoundFile = function(path, channel)
    assert(path:find("NodeDing.ogg", 1, true) and channel == "SFX")
    dings = dings + 1
end
gathering:Appearance("herb").sound = true
gathering:Appearance("ore").sound = false
gathering:Appearance("chest").sound = true
targetGUID, targetName, object, cursorTexture = "GameObject-herb1", "Silverleaf", true, "Interface\\Cursor\\GatherHerbs"
gathering:Refresh()
assert(dings == 1)
now = now + 2
gathering:Refresh()
assert(dings == 1)
targetGUID = "Creature-loot"
gathering:Refresh()
targetGUID = "GameObject-herb1"
gathering:Refresh()
assert(dings == 1)
targetGUID = "Creature-loot"
gathering:Refresh()
now = now + 1
targetGUID = "GameObject-herb1"
gathering:Refresh()
assert(dings == 2)
targetGUID, targetName, cursorTexture = "GameObject-ore1", "Copper Vein", "Interface\\Cursor\\Mine"
gathering:Refresh()
assert(dings == 2)
targetGUID, targetName, cursorTexture = "GameObject-chest1", "Battered Chest", "Interface\\Cursor\\LootAll"
gathering:Refresh()
assert(dings == 3)
print("Independent node dings, same-target suppression, and corpse exclusion passed.")
local minimapButton = ForeverQoLMinimapButton
assert(minimapButton.shown and minimapButton.points[1][2] == Minimap)
minimapButton:Hide()
fish.fishButton:Hide()
local originalAfter = C_Timer.After
C_Timer.After = function(delay, callback)
    assert(delay == 0)
    callback()
end
send("PLAYER_ENTERING_WORLD", false, true)
C_Timer.After = originalAfter
assert(minimapButton.shown and fish.fishButton.shown)
GetCursorPosition = function() return 710, 360 end
minimapButton.scripts.OnDragStart(minimapButton)
minimapButton.scripts.OnUpdate(minimapButton)
minimapButton.scripts.OnDragStop(minimapButton)
assert(Q.character.minimapAngle == 0 and minimapButton.points[1][4] == 73)
assert(not minimapButton.scripts.OnUpdate)
Q.character.showMinimapButton = false
Q.RefreshMinimapButton()
assert(not minimapButton.shown)
Q.character.showMinimapButton = true
Q.RefreshMinimapButton()
assert(minimapButton.shown and minimapButton.points[1][4] == 73)
local openedSettings = false
Q.OpenSettings = function() openedSettings = true end
minimapButton.scripts.OnClick(minimapButton)
assert(openedSettings)
print("Minimap button opens settings, moves, saves its angle and honors visibility.")
local tipModule = Q.modules.tooltips
local tooltipCallbacks = {}
TooltipDataProcessor = { AllTypes = 99, AddTooltipPostCall = function(kind, callback) tooltipCallbacks[kind] = callback end }
Enum = { TooltipDataType = { Unit = 1, Item = 2, Spell = 3 } }
local function tooltip()
    local tip = frame()
    tip.scale, tip.anchor = .9, "ANCHOR_NONE"
    tip.GetScale = function(self) return self.scale end
    tip.SetScale = function(self, scale) self.scale = scale end
    tip.GetAnchorType = function(self) return self.anchor end
    tip.SetAnchorType = function(self, anchor) self.anchor = anchor self:ClearAllPoints() end
    tip.GetNumPoints = function(self) return #(self.points or {}) end
    tip.GetPoint = function(self, i) return unpack(self.points[i]) end
    tip.HookScript = function(self, event, callback) self.scripts[event] = callback end
    tip.IsForbidden = function() return false end
    tip.HasScript = function(_, name) return name == "OnTooltipCleared" end
    tip:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", -10, 10)
    return tip
end
GameTooltip, AuraButtonTooltip, ShoppingTooltip1, ItemRefTooltip = tooltip(), tooltip(), tooltip(), tooltip()
local tooltipStyle = Q.Config("tooltips")
tooltipStyle.cursor, tooltipStyle.scale = true, 1.5
tipModule:Apply(true)
for _, kind in ipairs({ 1, 2, 3 }) do
    tooltipCallbacks[99](GameTooltip, { type = kind })
    assert(GameTooltip.anchor == "ANCHOR_CURSOR_RIGHT" and math.abs(GameTooltip.scale - 1.35) < .0001)
end
do
    local priorLevel, priorIsPlayer, priorReaction, priorClass = UnitLevel, UnitIsPlayer, UnitReaction, UnitClass
    local level, reaction, isPlayer = 8, 2, false
    UnitLevel = function() return level end
    UnitReaction = function() return reaction end
    UnitIsPlayer = function() return isPlayer end
    UnitClass = function() return "Mage", "MAGE" end
    RAID_CLASS_COLORS = { MAGE = { r = .2, g = .7, b = 1 } }
    local difficulty = { [8] = { r = .5, g = .5, b = .5 }, [9] = { r = .2, g = 1, b = .2 },
        [13] = { r = 1, g = .5, b = .25 }, [16] = { r = 1, g = .1, b = .1 } }
    GetCreatureDifficultyColor = function(value) return difficulty[value] end
    Enum.TooltipDataLineType = { UnitName = 10, UnitLevel = 47 }
    GameTooltip.GetUnit = function() return "Enemy", "mouseover" end
    GameTooltip.GetName = function() return "GameTooltip" end
    GameTooltip.NumLines = function() return 3 end
    local function colored(text)
        return {
            text = text,
            GetText = function(self) return self.text end,
            SetText = function(self, value) self.text = value end,
            SetTextColor = function(self, ...) self.color = { ... } end,
        }
    end
    GameTooltipTextLeft1 = colored("|cffffffffEnemy|r")
    GameTooltipTextLeft3 = colored("Level 8 Beast")
    local data = { type = 1, lines = { { type = 10, lineIndex = 1 }, { type = 47, lineIndex = 3 } } }
    for _, value in ipairs({ 8, 9, 13, 16 }) do
        level = value
        tooltipCallbacks[99](GameTooltip, data)
        local c, applied = difficulty[value], GameTooltipTextLeft3.color
        assert(applied[1] == c.r and applied[2] == c.g and applied[3] == c.b)
    end
    assert(GameTooltipTextLeft1.text == "Enemy" and GameTooltipTextLeft1.color[2] == .1)
    reaction = 4
    tooltipCallbacks[99](GameTooltip, data)
    assert(GameTooltipTextLeft1.color[1] == 1 and GameTooltipTextLeft1.color[2] == 1)
    reaction = 5
    tooltipCallbacks[99](GameTooltip, data)
    assert(GameTooltipTextLeft1.color[1] == 0 and GameTooltipTextLeft1.color[2] == 1)
    isPlayer, level = true, 8
    GameTooltipTextLeft3.color = nil
    tooltipCallbacks[99](GameTooltip, { type = 1, lines = {} })
    assert(GameTooltipTextLeft1.color[1] == .2 and GameTooltipTextLeft3.color[1] == .5)
    GameTooltipTextLeft1, GameTooltipTextLeft3 = nil, nil
    GameTooltip.GetUnit = function() end
    UnitLevel, UnitIsPlayer, UnitReaction, UnitClass = priorLevel, priorIsPlayer, priorReaction, priorClass
end
AuraButtonTooltip.scripts.OnShow()
assert(AuraButtonTooltip.anchor == "ANCHOR_CURSOR_RIGHT" and math.abs(AuraButtonTooltip.scale - 1.35) < .0001)
ShoppingTooltip1.scripts.OnShow()
assert(ShoppingTooltip1.anchor == "ANCHOR_NONE" and math.abs(ShoppingTooltip1.scale - 1.35) < .0001)
tooltipCallbacks[99](ItemRefTooltip, { type = 2 })
assert(ItemRefTooltip.scale == .9 and ItemRefTooltip.anchor == "ANCHOR_NONE")
tooltipStyle.cursor = false
tipModule:Apply(true)
assert(GameTooltip.anchor == "ANCHOR_NONE" and GameTooltip.points[1][4] == -10)
assert(AuraButtonTooltip.anchor == "ANCHOR_NONE")
tooltipStyle.cursor = true
tooltipCallbacks[99](GameTooltip, { type = 2 })
GameTooltip.scripts.OnTooltipCleared()
assert(not tipModule.states[GameTooltip] and GameTooltip.anchor == "ANCHOR_NONE" and GameTooltip.scale == .9)
GameTooltip.scripts.OnShow()
assert(tipModule.states[GameTooltip] and GameTooltip.anchor == "ANCHOR_CURSOR_RIGHT")
tipModule:Apply(false)
assert(next(tipModule.states) == nil and GameTooltip.scale == .9 and AuraButtonTooltip.scale == .9 and ShoppingTooltip1.scale == .9)
click("Hover tooltips")
print("Hover tooltips cover unit, item, spell, manual, aura and comparison tips, with restoration and click-open isolation.")
assert(Q.AddonTitle == "Estabon's Quality of Life")
assert(SLASH_FOREVERQOL1 == "/eqol" and SLASH_FOREVERQOL2 == "/fqol")
assert(Q.character == ForeverQoLDB.characters["Test-Mock Forever"])
local sawBrand = false
for _, f in ipairs(frames) do if f.text == "Estabon's\nQuality of Life" then sawBrand = true end end
assert(sawBrand)
local presets = {}
GetMacroIndexByName = function(name)
    for i, preset in ipairs(presets) do if preset.name == name then return i end end
    return 0
end
GetMacroInfo = function(index)
    local preset = presets[index]
    if preset then return preset.name, 134400, preset.body end
end
CreateMacro = function(name, _, body)
    presets[#presets + 1] = { name = name, body = body }
    return #presets
end
EditMacro = function(index, _, _, body) presets[index].body = body return index end
Q.modules.macros:Create("Healthstone")
assert(presets[1].name == "EQL Healthstone")
presets[1].name, presets[1].body = "FQ Healthstone", "#showtooltip"
Q.character.macros.Healthstone = presets[1].body
Q.modules.macros:Create("Healthstone")
assert(#presets == 1 and presets[1].name == "FQ Healthstone")
Q.modules.macros:Refresh()
assert(presets[1].body:find("Healthstone", 1, true))
print("New branding, legacy slash alias, settings identity, and legacy macro updates passed.")
local tooltipPreview = EstabonsQoLUnitTooltipPreview
assert(tooltipPreview.shown and tooltipPreview.tooltipLines[1] == "Example unit")
local tipSettingsStart = #frames + 1
click("Hover tooltips")
assert(tooltipPreview == tipModule.preview)
local scaleBox
for i = tipSettingsStart, #frames do
    local widget = frames[i]
    if widget.text == "150%" and widget.scripts.OnEnterPressed then scaleBox = widget break end
end
assert(scaleBox)
scaleBox:SetText("125%")
scaleBox.scripts.OnEnterPressed(scaleBox)
assert(math.abs(tooltipPreview.scale - 1.125) < .0001 and GameTooltip.scale == .9)
assert(Q.media == "Interface\\AddOns\\EstabonsQoL\\Media\\")
print("Tooltip preview scales independently and media resolves under the renamed addon.")


loot:Reset()
local box = "|cffffffff|Hitem:2001:0|h[Supply Box]|h|r"
local contents = "|cffffffff|Hitem:2002|h[Contents]|h|r"
local bags = {}
C_Container.GetContainerNumSlots = function(bag) return bag == 0 and 3 or 0 end
C_Container.GetContainerItemInfo = function(bag, slot) if bag == 0 then return bags[slot] end end
bags[1] = { itemID = 2001, hyperlink = box, hasLoot = true, stackCount = 2 }
send("CHAT_MSG_LOOT", "You receive loot: " .. box .. "x2.")
assert(loot.items[box] == 2)
C_Container.UseContainerItem(0, 1)
bags[2], bags[1] = bags[1], nil
send("BAG_UPDATE_DELAYED")
assert(loot.items[box] == 2)
bags[2].stackCount = 1
send("CHAT_MSG_LOOT", "You receive loot: " .. contents .. "x1.")
send("BAG_UPDATE_DELAYED")
send("BAG_UPDATE_DELAYED")
assert(loot.items[box] == 1 and loot.items[contents] == 1)
assert(loot.text.text:find("2 items", 1, true))
assert(loot.text.text:find(builtinCoins and "30|T103:13:13|t vendor" or "30c vendor", 1, true))
C_Container.UseContainerItem(0, 2)
now = now + 6
send("BAG_UPDATE_DELAYED")
assert(loot.items[box] == 1)
C_Container.UseContainerItem(0, 2)
bags[2] = nil
send("BAG_UPDATE_DELAYED")
assert(not loot.items[box] and loot.items[contents] == 1)
bags[3] = { itemID = 2001, hyperlink = box, hasLoot = true }
C_Container.UseContainerItem(0, 3)
bags[3] = nil
send("BAG_UPDATE_DELAYED")
assert(loot.items[contents] == 1)
print("Consumed inventory containers are deducted once, and contents still count.")

UnitChannelInfo = function() end
local enchantTime = 1000
GetWeaponEnchantInfo = function() return true, enchantTime end
local fishingConfig = Q.Config("fishing")
fishingConfig.lureOrder = "6533"
fish:Toggle()
assert(fish.action.attrs.type == "spell")
enchantTime = 0
fish:Update()
assert(fish.action.attrs.type == "macro" and fish.action.attrs.macrotext:find("item:6533", 1, true))
fish.action.scripts.PostClick(fish.action)
now = now + 4.5
fish:Update()
assert(fish.attempt and not fish.signature:find("^macro"))
now = now + 1
fish:Update()
assert(fish.action.attrs.type == "spell" and fish.failed["6533"])
now = now + 20
fish:Update()
assert(fish.action.attrs.type == "macro")
fish.action.scripts.PostClick(fish.action)
enchantTime = 600000
now = now + 5
fish:Update()
assert(fish.action.attrs.type == "spell" and not fish.attempt)
enchantTime = 0
fish:Update()
assert(fish.action.attrs.type == "macro")
fish:Toggle()
print("Expired lures re-arm, and failed applications retry after cooldown.")

local reloaded
function ReloadUI()
    reloaded = true
    send("PLAYER_LOGOUT")
end
Q.OpenSettings()
local notice
for _, frame in ipairs(frames) do
    if frame.text == "Requires reload" then notice = frame break end
end
assert(notice and not notice:IsShown())
local apply = Q.modules.xp.Apply
Q.modules.xp.Apply = function() return "reload" end
Q.Apply()
Q.modules.xp.Apply = apply
assert(notice:IsShown())
click("Reload UI")
assert(reloaded)
assert(Q.character.sessions == nil)
print("Reload UI button and conditional header passed.")

local originalFeedAppearance = lootStyle.feedAppearance
local savedWidth, savedHeight, savedOpacity = lootStyle.width, lootStyle.height, lootStyle.opacity
lootStyle.feedAppearance = nil
lootStyle.width, lootStyle.height, lootStyle.opacity = 485, 365, .7
local migratedFeed = loot:FeedAppearance()
assert(migratedFeed.width == 485 and migratedFeed.height == lootStyle.feedHeight and migratedFeed.opacity == .7)
migratedFeed.width, migratedFeed.height, migratedFeed.opacity = 270, 95, .4
loot:Apply(true)
assert(loot.frame.width == 485 and loot.frame.height == 365 and loot.frame.alpha == .7)
assert(loot.feedFrame.width == 270 and loot.feedFrame.height == 95 and loot.feedFrame.alpha == .4)
lootStyle.width, lootStyle.height, lootStyle.opacity = savedWidth, savedHeight, savedOpacity
lootStyle.feedAppearance = originalFeedAppearance
loot:Apply(true)
print("Legacy loot styling migrates and both windows keep independent dimensions and opacity.")

local opener = Q.modules.containers
local delayed, opened = {}, {}
C_Timer.After = function(delay, callback) delayed[#delayed + 1] = { at = now + delay, callback = callback } end
C_Container.UseContainerItem = function(bag, slot)
    assert(bag == 0)
    opened[#opened + 1] = slot
end
bags[1] = { itemID = 7973, hasLoot = true, stackCount = 1 }
bags[2] = { itemID = 7973, hasLoot = true, stackCount = 1 }
opener:Apply(true)
opener:Next()
assert(#opened == 1 and opened[1] == 1)
now = now + .65
delayed[2].callback()
assert(#opened == 2 and opened[2] == 2)
bags[2] = nil
send("BAG_UPDATE_DELAYED")
assert(not opener.pending and #opened == 2)
now = now + 1
delayed[#delayed].callback()
assert(#opened == 3 and opened[3] == 1)
bags[1] = nil
send("BAG_UPDATE_DELAYED")
assert(not opener.pending and not next(opener.retries))
print("Container retries are per slot and confirmed opens advance on bag updates.")

local xpConfig = Q.Config("xp")
xpConfig.height = 200
experience:Apply(true)
assert(xpConfig.height == 40 and experience.frame.height == 40)
xpConfig.height = 4
experience:Apply(true)
assert(xpConfig.height == 10 and experience.frame.height == 10)
print("Saved XP bar heights are clamped to the supported range.")

equipped[16], equipped[17] = 6256, 101
C_TooltipInfo.GetInventoryItem = function(_, slot)
    if slot == 16 then return { lines = { { leftText = "Fishing +20" }, { leftText = "Fishing Lure (+75 Fishing Skill) (8 mins)" } } } end
    if slot == 17 then return { lines = { { leftText = "Equip: Increases your Fishing skill by 5." } } } end
end
C_UnitAuras = { GetAuraDataByIndex = function(_, index) if index == 1 then return { name = "Well Fed" } end end }
C_TooltipInfo.GetUnitAura = function() return { lines = { { leftText = "Increases Fishing skill by 10." } } } end
local rod, lure, food, gear = Q.ReadFishingBonusSources(true)
assert(rod == 20 and lure == 75 and food == 10 and gear == 5)
assert(select(2, Q.ReadFishingBonusSources(false)) == 0)
click("Fishing")
local foundBox, foundPreview
for _, widget in ipairs(frames) do
    if widget.text == "Fishing Mode Box Appearance" then foundBox = true end
    if widget.fishingText and widget ~= fish.frame then
        foundPreview = widget.fishingText.text:find("Rod +20", 1, true) and widget.fishingText.text:find("Food +10", 1, true)
    end
end
assert(foundBox and foundPreview)
print("Fishing box preview and rod, lure, food and gear bonuses passed.")

opener:Apply(false)
opener:Apply(true)
delayed, opened = {}, {}
local previousChannel, previousFishing = UnitChannelInfo, fish.active
local previousLootFrame = LootFrame
local lootVisible, channel = true, "Fishing"
fish.active = true
UnitChannelInfo = function() return channel end
LootFrame = { IsShown = function() return lootVisible end }
local bigMouthClam = "|cffffffff|Hitem:7973|h[Big-mouth Clam]|h|r"
send("CHAT_MSG_LOOT", "You receive loot: " .. bigMouthClam .. "x1.")
send("BAG_UPDATE", 0)
send("LOOT_CLOSED")
assert(#delayed == 1 and #opened == 0)
now = delayed[1].at
delayed[1].callback()
assert(#opened == 0 and #delayed == 2)
lootVisible, channel = false, "Other channel"
bags[1] = { itemID = 7973, hyperlink = bigMouthClam, stackCount = 1 }
assert(opener:IsContainer(bags[1]))
now = delayed[2].at
delayed[2].callback()
assert(#opened == 0 and #delayed == 3)
channel = "Fishing"
now = delayed[3].at
delayed[3].callback()
assert(#opened == 1 and opened[1] == 1)
bags[1], LootFrame = nil, previousLootFrame
UnitChannelInfo, fish.active = previousChannel, previousFishing
send("BAG_UPDATE_DELAYED")
assert(not opener.pending)
print("First caught clam opens during Fishing, after the loot window closes, while other channels still block opening.")

opener:Apply(false)
opener:Apply(true)
delayed, opened = {}, {}
LootFrame = { IsShown = function() return true end }
local slots = { 1, 1 }
GetNumLootItems = function() return #slots end
GetLootSlotType = function(slot) return slots[slot] end
send("LOOT_OPENED", true)
bags[1] = { itemID = 7973, hyperlink = bigMouthClam, stackCount = 1 }
slots[1] = 0
send("LOOT_SLOT_CLEARED", 1)
now = delayed[1].at
delayed[1].callback()
assert(#opened == 0)
slots[2] = 0
send("LOOT_SLOT_CLEARED", 2)
now = delayed[2].at
delayed[2].callback()
assert(#opened == 1 and opened[1] == 1)
print("A clam in mixed loot waits for the final slot, then opens with the empty loot window still visible.")

opener:Apply(false)
opener:Apply(true)
delayed, opened = {}, {}
EllesmereUIDB = { quickLoot = true }
IsShiftKeyDown = function() return false end
slots[1], slots[2] = 1, 1
send("LOOT_READY")
assert(#delayed == 1)
slots[1], slots[2] = 0, 0
send("LOOT_CLOSED")
now = delayed[2].at
delayed[2].callback()
assert(#opened == 0)
now = delayed[1].at
delayed[1].callback()
assert(#opened == 1 and opened[1] == 1)
print("Quick Loot finishes queued pickups before the new clam opens.")

local foodAuras = {
    { name = "Well Fed: Redgill", auraInstanceID = 42, spellId = 7 },
    { name = "Unrelated fishing buff", auraInstanceID = 43, spellId = 8 },
}
C_UnitAuras.GetAuraDataByIndex = function(_, index) return foodAuras[index] end
C_TooltipInfo.GetUnitAuraByAuraInstanceID = function(_, id)
    assert(id == 42)
    return { lines = { { rightText = "Fishing skill increased by 10." } } }
end
assert(select(3, Q.ReadFishingBonusSources(false)) == 10)
C_TooltipInfo.GetUnitAura, C_TooltipInfo.GetUnitAuraByAuraInstanceID = nil, nil
C_Spell = C_Spell or {}
C_Spell.GetSpellDescription = function(id)
    assert(id == 7)
    return "Grants 10 Fishing Skill."
end
assert(select(3, Q.ReadFishingBonusSources(false)) == 10)
table.remove(foodAuras, 1)
assert(select(3, Q.ReadFishingBonusSources(false)) == 0)
print("Well Fed fishing bonuses use aura tooltip or spell description and clear when the food buff expires.")

opener:Apply(false)
opener:Apply(true)
delayed, opened = {}, {}
LootFrame = { IsShown = function() return false end }
slots[1] = 1
send("LOOT_OPENED")
opener:Next()
assert(#opened == 0)
now = now + 3.1
C_Container.UseContainerItem = function()
    opened[#opened + 1] = true
    error("mock transient bag error")
end
opener:Next()
assert(opener.pending and #opened == 1)
now = delayed[1].at
delayed[1].callback()
assert(not opener.pending and opener.retries["0:1"])
for i = 2, 7 do
    now = delayed[i].at
    delayed[i].callback()
end
assert(#opened == 4 and not opener.pending and #delayed == 7)
now = now + 31
C_Container.UseContainerItem = function() opened[#opened + 1] = true end
send("BAG_UPDATE_DELAYED")
assert(#opened == 5 and opener.pending)
print("Opener recovers from hidden stale loot, API errors, and exhausted retries.")

local function loginProfile(characterName)
    local originalUnitName = UnitName
    UnitName = function() return characterName end
    local namespace = { RefreshMinimapButton = noop, OpenSettings = noop }
    local firstFrame = #frames + 1
    assert(loadfile(folder .. "Core.lua"))(project, namespace)
    frames[firstFrame].scripts.OnEvent(frames[firstFrame], "PLAYER_LOGIN")
    UnitName = originalUnitName
    return namespace
end

local database = ForeverQoLDB
ForeverQoLDB = {
    account = { loot = { width = 480, feedAppearance = { width = 300 } } },
    characters = {
        ["Main-Mock Forever"] = { enabled = {}, settings = { loot = { width = 400 } }, profile = "account" },
    },
}
local main = loginProfile("Main")
local alt = loginProfile("Alt")
assert(main.ProfileName() == "Account" and main.profile.loot.width == 480)
assert(alt.ProfileName() == "Alt" and next(alt.profile) == nil)
main.UseCharacterProfile()
assert(main.ProfileName() == "Main" and main.profile.loot.width == 400)
assert(main.SaveSharedProfile("Farming"))
alt.LoadSharedProfile("Farming")
assert(alt.ProfileName() == "Farming" and alt.profile.loot.width == 400)
alt.profile.loot.width = 330
assert(main.profile.loot.width == 400 and ForeverQoLDB.sharedProfiles.Farming.loot.width == 400)
assert(loginProfile("Alt").profile.loot.width == 330)
alt.UseCharacterProfile()
assert(alt.ProfileName() == "Alt" and next(alt.profile) == nil)
alt.LoadSharedProfile("Account")
alt.profile.loot.feedAppearance.width = 290
assert(ForeverQoLDB.sharedProfiles.Account.loot.feedAppearance.width == 300)
ForeverQoLDB = database
print("Named character defaults, migration, cross-character presets, and independent copies passed.")

send("UI_ERROR_MESSAGE", 12, "Mock loot error")
send("ADDON_ACTION_FORBIDDEN", "EstabonsQoL", "UseContainerItem()")
local debugLines, originalPrint = {}, print
print = function(line) debugLines[#debugLines + 1] = line end
SlashCmdList.FOREVERQOL("containers debug")
print = originalPrint
local report = table.concat(debugLines, "\n")
assert(report:find("UseContainerItem 0:1", 1, true))
assert(report:find("UI_ERROR_MESSAGE Mock loot error", 1, true))
assert(report:find("ADDON_ACTION_FORBIDDEN UseContainerItem()", 1, true))
assert(report:find("Bag 0 slot 1", 1, true))
assert(#debugLines < 50)
print("Container diagnostic command reports recent attempts, client errors, and bag slots.")

opener:Apply(false)
opener:Apply(true)
delayed, opened = {}, {}
InputUtil = { IsGamepadUIEnabled = function() return true end }
C_Container.UseContainerItem = function(bag, slot)
    assert(bag == 0)
    opened[#opened + 1] = slot
end
C_Container.GetContainerNumSlots = function(bag) return bag == 0 and 4 or 0 end
bags[1] = { itemID = 13918, hasLoot = true, stackCount = 1 }
bags[2] = { itemID = 99999, hasLoot = true, stackCount = 1 }
bags[3] = { itemID = 7973, hasLoot = true, stackCount = 1 }
bags[4] = { itemID = 7973, hasLoot = true, stackCount = 1 }
LOCKED = "Verschlossen"
C_TooltipInfo.GetBagItem = function(_, slot)
    if slot == 2 then return { lines = { { leftText = LOCKED } } } end
end
send("BAG_UPDATE_DELAYED")
assert(#opened == 1 and opened[1] == 3)
bags[3] = nil
send("BAG_UPDATE_DELAYED")
assert(#opened == 2 and opened[2] == 4)
bags[4] = nil
send("BAG_UPDATE_DELAYED")
assert(not opener.pending and #opened == 2)
print("Auto Containers skips locked IDs and localized locked tooltips, then opens consecutive clams in Gamepad UI.")

local summaryStart = #frames + 1
ContainerFrame1 = frame("Frame", "ContainerFrame1")
ContainerFrameCombinedBags = frame("Frame", "ContainerFrameCombinedBags")
loot:ApplyBagSummary()
local bagButton, bagButtons = nil, 0
for i = summaryStart, #frames do
    local widget = frames[i]
    if widget.text == "Summary" and widget.scripts.OnClick then
        bagButton, bagButtons = widget, bagButtons + 1
        assert(widget.points[1][1] == "TOPRIGHT" and widget.points[1][3] == "TOPLEFT")
        assert(widget.points[1][2] == ContainerFrame1 or widget.points[1][2] == ContainerFrameCombinedBags)
    end
end
assert(bagButtons == 2)
local summaryItems = {
    [1] = { "Cloth", 1, 5 },
    [2] = { "Gem", 3, 20 },
    [3] = { "Metal", 2, 25 },
}
C_Item.GetItemInfo = function(id)
    local item = summaryItems[id]
    if item then return item[1], nil, item[2], nil, nil, nil, nil, nil, nil, 12345, item[3] end
end
bags[1], bags[2] = { itemID = 1, stackCount = 2 }, { itemID = 1, stackCount = 3 }
bags[3], bags[4] = { itemID = 2, stackCount = 1 }, { itemID = 3, stackCount = 2 }
local panelStart = #frames + 1
bagButton.scripts.OnClick(bagButton)
local panel, sortButtons = nil, {}
for i = panelStart, #frames do
    local widget = frames[i]
    if widget.scripts.OnShow and widget.scripts.OnEvent then panel = widget end
    if widget.scripts.OnClick then sortButtons[widget.text] = widget end
end
assert(panel and panel:IsShown())
panel.scripts.OnShow(panel)
local function firstItem()
    for i = panelStart, #frames do
        local widget = frames[i]
        if type(widget.text) == "string" and widget.text:find(" ×", 1, true) then return widget.text end
    end
end
assert(firstItem():find("Metal", 1, true))
sortButtons.Rarity.scripts.OnClick(sortButtons.Rarity)
assert(firstItem():find("Gem", 1, true))
sortButtons.Quantity.scripts.OnClick(sortButtons.Quantity)
assert(firstItem():find("Cloth ×5", 1, true))
sortButtons["Vendor value"].scripts.OnClick(sortButtons["Vendor value"])
assert(firstItem():find("Metal", 1, true))
sortButtons.Quantity.scripts.OnClick(sortButtons.Quantity)
bags[2] = nil
panel.scripts.OnEvent(panel, "BAG_UPDATE_DELAYED")
assert(firstItem():find("Cloth ×2", 1, true))
do
    local oldBagIndex, oldSlots, oldInfo = Enum.BagIndex, C_Container.GetContainerNumSlots, C_Container.GetContainerItemInfo
    Enum.BagIndex = { ReagentBag = 5 }
    local extraBags = {
        [2] = { itemID = 1, stackCount = 4 },
        [4] = { itemID = 1, stackCount = 5 },
        [5] = { itemID = 1, stackCount = 6 },
        [6] = { itemID = 1, stackCount = 100 },
    }
    C_Container.GetContainerNumSlots = function(bag) return extraBags[bag] and 1 or oldSlots(bag) end
    C_Container.GetContainerItemInfo = function(bag, slot) return extraBags[bag] or oldInfo(bag, slot) end
    panel.scripts.OnEvent(panel, "BAG_UPDATE_DELAYED")
    assert(firstItem():find("Cloth ×17", 1, true))
    local totalFound = false
    for i = panelStart, #frames do
        if frames[i].text == "Vendor total  " .. Q.FormatMoney(155) then totalFound = true break end
    end
    assert(totalFound)
    Enum.BagIndex, C_Container.GetContainerNumSlots, C_Container.GetContainerItemInfo = oldBagIndex, oldSlots, oldInfo
end
print("Bag Summary groups stacks, sorts by vendor value, rarity or quantity, and refreshes when bags change.")

local macroItems = {
    [501] = "Restores 100 health over 18 sec.",
    [502] = "Restores 250 health over 18 sec.",
    [503] = "Restores 900 health over 18 sec. Grants Well Fed.",
    [504] = "Restores 140 mana over 18 sec.",
    [505] = "Restores 300 mana over 18 sec.",
}
C_Item.GetItemInfo = function(id)
    if macroItems[id] then
        return "Recovery item", nil, 1, 1, 1, nil, nil, nil, nil, id + 1000, 0, 0, 5
    end
end
C_TooltipInfo.GetItemByID = function(id)
    return { lines = { { leftText = macroItems[id] } } }
end
bags[1], bags[2], bags[3], bags[4] = { itemID = 501 }, { itemID = 504 }, nil, nil
local macros = Q.modules.macros
local foodIndex = assert(macros:Create("Best Food"))
local waterIndex = assert(macros:Create("Best Water"))
assert(presets[foodIndex].body:find("item:501", 1, true))
assert(presets[waterIndex].body:find("item:504", 1, true))
bags[1], bags[2], bags[3] = { itemID = 502 }, { itemID = 505 }, { itemID = 503 }
macros:Refresh()
assert(presets[foodIndex].body:find("item:502", 1, true))
assert(presets[waterIndex].body:find("item:505", 1, true))
bags[1], bags[2] = nil, nil
macros:Refresh()
assert(presets[foodIndex].body == "#showtooltip" and presets[waterIndex].body == "#showtooltip")
presets[foodIndex].body = presets[foodIndex].body .. "\r\n"
bags[1] = { itemID = 501 }
macros:Refresh()
assert(presets[foodIndex].body:find("item:501", 1, true))
Q.Config("macros").refresh = false
bags[1] = { itemID = 502 }
macros:Refresh()
assert(presets[foodIndex].body:find("item:501", 1, true))
local macroPageStart = #frames + 1
click("Macro Maker")
local refreshButton, deleteButton
for i = macroPageStart, #frames do
    local widget = frames[i]
    if widget.text == "Refresh" and not refreshButton then refreshButton = widget end
    if widget.text == "Delete" and not deleteButton then deleteButton = widget end
end
assert(refreshButton and deleteButton)
refreshButton.scripts.OnClick(refreshButton)
assert(presets[foodIndex].body:find("item:502", 1, true))
DeleteMacro = function(index) table.remove(presets, index) end
deleteButton.scripts.OnClick(deleteButton)
assert(deleteButton.text == "Confirm delete" and Q.character.macros["Best Food"])
deleteButton.scripts.OnClick(deleteButton)
assert(not Q.character.macros["Best Food"] and GetMacroIndexByName("EQL Best Food") == 0)
Q.Config("macros").refresh = true
print("Food and water presets update in place and skip stat food.")

local mail = Q.modules.mail
assert(ForeverQoLDB.mailCharacters["Test-Mock Forever"])
WOW_PROJECT_ID = 18
UnitFullName = function() return "Banker", "Vault" end
mail:Apply(true)
local altKey = "Banker Vault-Mock Forever"
local recipient = assert(ForeverQoLDB.mailCharacters[altKey])
UnitFullName = function() return "Test", "Sender" end
mail:Apply(true)
assert(recipient.name == "Banker Vault" and recipient.verifiedFullName)
ForeverQoLDB.mailCharacters[altKey] = recipient
mail:ToggleRole(recipient, "blacksmith")
mail:ToggleRole(recipient, "alchemist")
mail:ToggleRole(recipient, "tailor")
assert(not recipient.roles.tailor and #mail:Characters(true) == 1)
local materials = {
    [601] = { 7, 7 }, [602] = { 7, 9 }, [603] = { 4, 1 }, [604] = { 7, 5 },
    [605] = { 2, 1 }, [606] = { 0, 5 }, [607] = { 4, 1 }, [608] = { 7, 3 },
}
C_Container.GetContainerNumSlots = function(bag) return bag == 0 and 8 or 0 end
C_Item.GetItemInfoInstant = function(id)
    local material = materials[id]
    return nil, nil, nil, nil, nil, material[1], material[2]
end
bags[1], bags[2] = { itemID = 601, stackCount = 2 }, { itemID = 602, stackCount = 3 }
bags[3], bags[4] = { itemID = 603, stackCount = 1, quality = 2 }, { itemID = 604, isBound = true }
bags[5], bags[6] = { itemID = 605, quality = 1 }, { itemID = 606, quality = 2 }
bags[7], bags[8] = { itemID = 607, quality = 4, isBound = true }, { itemID = 608 }
assert(#mail:Collect(recipient) == 2)
mail:ToggleRole(recipient, "bank")
assert(recipient.roles.blacksmith and recipient.roles.alchemist and recipient.roles.bank)
assert(#mail:Collect(recipient) == 3)

MailFrame, SendMailFrame = frame(), frame()
MailFrame:Show()
SendMailFrame:Show()
local attachment, cursor, sends = nil, nil, {}
ATTACHMENTS_MAX_SEND = 1
GetCursorInfo = function() if cursor then return "item" end end
C_Container.PickupContainerItem = function(_, slot) cursor = slot end
ClickSendMailItemButton = function()
    attachment, cursor = bags[cursor], nil
    for slot, item in pairs(bags) do
        if item == attachment then bags[slot] = nil break end
    end
end
GetSendMailItem = function()
    if attachment then return "Test item", attachment.itemID, nil, attachment.stackCount end
end
SendMailNameEditBox = frame()
SendMailNameEditBox:SetText("")
SendMail = function(name)
    assert(name == "Banker Vault" and attachment)
    local expectedField = InputUtil and InputUtil.IsGamepadUIEnabled() and "" or name
    assert(SendMailNameEditBox:GetText() == expectedField)
    sends[#sends + 1] = attachment.itemID
end
delayed = {}
GetSendMailPrice = function() return 35 end
GetMoney = function() return 1000 end
mail:Apply(true)
mail.recipientButton.scripts.OnClick(mail.recipientButton)
assert(mail.recipientList:IsShown() and not mail.send:IsShown() and #mail.recipientRows == 1)
local recipientRow = mail.recipientRows[1]
assert(recipientRow:GetText() == "Banker Vault")
recipientRow.scripts.OnClick(recipientRow)
assert(mail.recipient == altKey and not mail.recipientList:IsShown() and mail.send:IsShown() and #sends == 0)
assert(mail.stackRows[1].count.text == "×2" and mail.stackRows[2].count.text == "×3")
local originalBagSix = bags[6]
bags[6] = { itemID = 601, stackCount = 4 }
mail:UpdateMailbox()
assert(mail.stackRows[1].count.text == "×6" and not mail.stackRows[4])
assert(mail.status.text == "10 items · 4 mails")
assert(mail.postage.text == "Estimated postage  " .. Q.FormatMoney(120))
local splitCoins = Q.FormatMoney(10510)
assert(splitCoins:find("1", 1, true) and splitCoins:find("5", 1, true) and splitCoins:find("10", 1, true))
if builtinCoins then
    assert(splitCoins:find("|T101:", 1, true) and splitCoins:find("|T102:", 1, true) and splitCoins:find("|T103:", 1, true))
else
    assert(splitCoins == "1g 5s 10c")
end
bags[6] = originalBagSix
mail:UpdateMailbox()
assert(mail:EstimatePostage(3) == 90 and mail.postage.text:find("Estimated postage", 1, true))
mail:Start()
assert(mail.postage.text:find("Current batch postage", 1, true) and mail:EstimatePostage(3) == 105)
assert(#sends == 1 and mail.job.inFlight == 1)
local mailInputUtil = InputUtil
InputUtil = nil
for batch = 1, 3 do
    attachment = nil
    SendMailNameEditBox:SetText("")
    send("MAIL_SEND_SUCCESS")
    if batch < 3 then
        local nextBatch = delayed[#delayed]
        assert(nextBatch.at - now < 1 and #sends == batch)
        now = nextBatch.at
        nextBatch.callback()
    end
end
InputUtil = mailInputUtil
assert(#sends == 3 and sends[1] == 601 and sends[2] == 602 and sends[3] == 603 and not mail.job)
assert(bags[4].isBound and bags[5] and bags[6] and bags[7].isBound and bags[8])
print("Easy Mail enforces role limits, filters Bank mail, and waits for each batch acknowledgment.")

materials[13888], materials[13911] = { 0, 5 }, { 15, 0 }
materials[699], materials[698], materials[13928] = { 0, 5 }, { 4, 0 }, { 0, 5 }
C_Item.GetItemInfo = function(id)
    local names = { [699] = "Raw Test Snapper", [698] = "23 Pound Test Lobster", [13928] = "Grilled Squid" }
    return names[id], nil, 3
end
bags[1], bags[2] = { itemID = 13888 }, { itemID = 13911, quality = 3 }
bags[3], bags[4] = { itemID = 699 }, { itemID = 698, quality = 3 }
bags[5], bags[6], bags[7], bags[8] = { itemID = 13928 }, nil, nil, nil
local fishMail = mail:Collect(recipient)
assert(#fishMail == 2 and fishMail[1].id == 13888 and fishMail[2].id == 699)
print("Bank mail includes raw fish and excludes both known and newly named trophy catches and cooked fish.")

local oldXPMax = UnitXPMax
UnitXPMax = function() return 0 end
FACTION_STANDING_INCREASED = "Reputation with %s increased by %d."
local watched = {
    name = "Stormwind", reaction = 5, currentReactionThreshold = 3000,
    nextReactionThreshold = 9000, currentStanding = 4200,
}
local gainedRep = {
    name = "Argent Dawn", reaction = 6, currentReactionThreshold = 9000,
    nextReactionThreshold = 21000, currentStanding = 9400,
}
C_Reputation = {
    GetWatchedFactionData = function() return watched end,
    GetNumFactions = function() return 1 end,
    GetFactionDataByIndex = function() return gainedRep end,
}
Q.Config("xp").mode = "reputation"
experience:Apply(true)
assert(experience.frame:IsShown() and not experience.clock and not experience.rest:IsShown())
assert(experience.title.text == "Stormwind • Friendly • 1200 / 6000" and experience.detail.text == "")
send("CHAT_MSG_COMBAT_FACTION_CHANGE", "Reputation with Argent Dawn increased by 50.")
assert(experience.title.text == "Argent Dawn • Honored • 400 / 12000")
gainedRep.currentStanding = 9450
send("UPDATE_FACTION")
assert(experience.bar.value == 450)
gainedRep.reaction = 8
send("UPDATE_FACTION")
assert(experience.title.text == "Argent Dawn • Exalted • Max rank")
UnitXPMax = oldXPMax
Q.Config("xp").mode = "xp"
experience:Apply(true)
assert(experience.clock and experience.rest:IsShown())
do
    local config = Q.Config("xp")
    local oldLevel = UnitLevel
    assert(not experience.currentLevel:IsShown() and not experience.nextLevel:IsShown())
    config.showLevels = true
    experience:Apply(true)
    assert(experience.currentLevel:IsShown() and experience.nextLevel:IsShown())
    assert(experience.currentLevel.text == tostring(UnitLevel("player")))
    assert(experience.nextLevel.text == tostring(UnitLevel("player") + 1))
    assert(experience.currentLevel.points[1][4] > 0 and experience.nextLevel.points[1][4] < 0)
    UnitLevel = function() return oldLevel() + 1 end
    send("PLAYER_LEVEL_UP")
    assert(experience.currentLevel.text == tostring(UnitLevel("player")))
    assert(experience.nextLevel.text == tostring(UnitLevel("player") + 1))
    config.mode = "reputation"
    experience:Apply(true)
    assert(not experience.currentLevel:IsShown() and not experience.nextLevel:IsShown())
    UnitLevel = oldLevel
    config.mode, config.showLevels = "xp", false
    experience:Apply(true)
end
print("Reputation mode follows gains, shows rank-relative progress at max player level, and resumes XP mode.")

do
    local quick = Q.QuickSettings
    local cvars = { autoLootDefault = "0", deselectOnClick = "1", softTargetInteract = "0",
        cameraDistanceMaxZoomFactor = "2.000000", nameplateThreatDisplay = "mock bitset" }
    local writes, saved, risks = 0, 0, { true, false, true }
    C_CVar = {
        GetCVar = function(key) return cvars[key] end,
        SetCVar = function(key, value) writes = writes + 1 cvars[key] = value return true end,
        GetCVarBitfield = function(_, index) return risks[index] end,
        SetCVarBitfield = function(_, index, value) writes = writes + 1 risks[index] = value return true end,
    }
    Enum.SoftTargetEnableFlags = { None = 0, Gamepad = 1, Kbm = 2, Any = 3 }
    Enum.NamePlateThreatDisplay = { Progressive = 2, Flash = 1, HealthBarColor = 3 }
    local keys = { A = "TURNLEFT", D = "TURNRIGHT", B = "OPENALLBAGS", PAD1 = "OTHER" }
    GetBindingAction = function(key) return keys[key] or "" end
    SetBinding = function(key, value) writes = writes + 1 keys[key] = value return true end
    GetCurrentBindingSet = function() return 2 end
    SaveBindings = function(scope) assert(scope == 2) saved = saved + 1 end
    local groups = quick:Groups()
    local selected = { ["Auto Loot"] = true, ["Sticky Targeting"] = true, ["A/D Movement"] = true,
        ["Enable Interact Key"] = true, ["Aggro Display"] = true, ["Max Camera Distance"] = true }
    local changed, conflicts, approval = quick:Apply(groups, selected)
    assert(changed == false and #conflicts == 2 and writes == 0)
    changed = quick:Apply(groups, selected, approval)
    assert(changed == 5 and writes == 5 and saved == 1 and cvars.autoLootDefault == "1")
    assert(cvars.softTargetInteract == "2" and keys.PAD1 == "OTHER" and risks[1] and risks[2] and risks[3])
    assert(cvars.cameraDistanceMaxZoomFactor == "2.000000" and cvars.deselectOnClick == "1")
    assert(keys.A == "STRAFELEFT" and keys.D == "STRAFERIGHT")
    assert(quick:Apply(groups, selected) == 0 and writes == 5 and saved == 1)
    cvars.softTargetInteract = "1"
    assert(quick:Apply(groups, { ["Enable Interact Key"] = true }) == 1 and cvars.softTargetInteract == "3")
    print("Quick Settings applies only selected values, confirms key conflicts, preserves gamepad bindings and is idempotent.")
end

do
    send("ADDON_ACTION_BLOCKED", "EstabonsQoL", "SetBinding()")
    send("ADDON_ACTION_FORBIDDEN", "OtherAddon", "SendMail()")
    local lines, oldPrint = {}, print
    print = function(line) lines[#lines + 1] = line end
    SlashCmdList.FOREVERQOL("debug")
    print = oldPrint
    local report = table.concat(lines, "\n")
    assert(report:find("ADDON_ACTION_BLOCKED | EstabonsQoL | SetBinding()", 1, true))
    assert(report:find("ADDON_ACTION_FORBIDDEN | OtherAddon | SendMail()", 1, true))
    assert(#lines <= 16)
end

do
    ERR_INV_FULL, LE_GAME_ERR_INV_FULL = "Inventory is full.", 1234
    local calls = {}
    PlaySoundFile = function(path, channel)
        assert(path:find("BagsFull.ogg", 1, true))
        calls[#calls + 1] = channel
    end
    local fishing = Q.modules.fishing
    Q.Config("fishing").sound = "SFX"
    fishing.active, fishing.sound = true, "Dialog"
    send("UI_ERROR_MESSAGE", LE_GAME_ERR_INV_FULL, ERR_INV_FULL)
    send("UI_ERROR_MESSAGE", LE_GAME_ERR_INV_FULL, ERR_INV_FULL)
    send("UI_ERROR_MESSAGE", 99, "Another error")
    assert(#calls == 2 and calls[1] == "Dialog" and calls[2] == "Dialog")
    fishing.active = false
    send("UI_ERROR_MESSAGE", 99, ERR_INV_FULL)
    assert(#calls == 3 and calls[3] == "SFX")
    Q.Config("loot").bagsFullSound = false
    send("UI_ERROR_MESSAGE", LE_GAME_ERR_INV_FULL, ERR_INV_FULL)
    assert(#calls == 3)
    click("Loot scroll and tracker")
    click("Test Play", true)
    assert(#calls == 4 and calls[4] == "SFX")
end
