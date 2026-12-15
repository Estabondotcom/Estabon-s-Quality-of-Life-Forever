local name, Q = ...
Q.media = "Interface\\AddOns\\" .. name .. "\\Media\\"
Q.modules, Q.order = {}, {}
local events = CreateFrame("Frame")
local initialized

Q.AddonTitle = "Estabon's Quality of Life"

function Q.Notify(message)
    print(Q.AddonTitle .. ": " .. message)
end

function Q.Register(key, label, defaults, module)
    module.key, module.label, module.defaults = key, label, defaults
    Q.modules[key] = module
    table.insert(Q.order, module)
end

local function copy(value)
    if type(value) ~= "table" then return value end
    local result = {}
    for k, v in pairs(value) do result[k] = copy(v) end
    return result
end

function Q.Config(key)
    local profile = Q.profile
    if not profile[key] then profile[key] = {} end
    local settings = profile[key]
    for k, v in pairs(Q.modules[key].defaults) do
        if settings[k] == nil then settings[k] = copy(v) end
    end
    return settings
end

function Q.Enabled(key)
    return Q.character.enabled[key] == true
end

function Q.Apply()
    for _, module in ipairs(Q.order) do
        if module.Apply and module:Apply(Q.Enabled(module.key)) == "reload" then
            Q.reloadRequired = true
        end
    end
    if Q.RefreshReloadNotice then Q.RefreshReloadNotice() end
end

local function applyProfile()
    local loaded = Q.character.loadedProfile
    Q.profile = loaded and loaded.settings or Q.character.settings
    Q.Apply()
end

function Q.ProfileName()
    local loaded = Q.character.loadedProfile
    return loaded and loaded.name or Q.characterName
end

function Q.UseCharacterProfile()
    Q.character.loadedProfile = nil
    applyProfile()
end

function Q.SaveSharedProfile(name)
    name = name:match("^%s*(.-)%s*$")
    if name == "" or #name > 48 or name:find("[%c|]") then
        Q.Notify("enter a valid shared profile name up to 48 bytes.")
        return false
    end
    local profiles = ForeverQoLDB.sharedProfiles
    for existing in pairs(profiles) do
        if existing:lower() == name:lower() then
            Q.Notify("a shared profile with that name already exists.")
            return false
        end
    end
    profiles[name] = copy(Q.profile)
    return true
end

function Q.LoadSharedProfile(name)
    local settings = ForeverQoLDB.sharedProfiles[name]
    if not settings then return end
    Q.character.loadedProfile = { name = name, settings = copy(settings) }
    applyProfile()
end

function Q.ResetProfile()
    if Q.character.loadedProfile then
        Q.character.loadedProfile.settings = {}
    else
        Q.character.settings = {}
    end
    applyProfile()
end

function Q.Listen(frame, ...)
    for i = 1, select("#", ...) do
        local event = select(i, ...)
        pcall(frame.RegisterEvent, frame, event)
    end
end

local blockedActions = {}
local function printableEventValue(value)
    if issecretvalue and issecretvalue(value) then return "(hidden by WoW)" end
    return type(value) == "string" and value ~= "" and value or "(unknown)"
end

local blockedEvents = CreateFrame("Frame")
Q.Listen(blockedEvents, "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN")
blockedEvents:SetScript("OnEvent", function(_, event, addon, action)
    if #blockedActions == 15 then table.remove(blockedActions, 1) end
    blockedActions[#blockedActions + 1] = {
        at = GetTime(), event = event,
        addon = printableEventValue(addon), action = printableEventValue(action),
    }
end)

function Q.ShowBlockedActions()
    Q.Notify("Blocked action log")
    if #blockedActions == 0 then
        print("No addon blocks recorded since login or reload.")
        return
    end
    local now = GetTime()
    for _, entry in ipairs(blockedActions) do
        print(("%.1fs ago | %s | %s | %s"):format(now - entry.at, entry.event, entry.addon, entry.action))
    end
end

function Q.Text(parent, template)
    return parent:CreateFontString(nil, "ARTWORK", template or "GameFontHighlight")
end

Q.Theme = {
    white = "Interface\\Buttons\\WHITE8X8",
    panel = { .047, .071, .09, .98 },
    inset = { .031, .050, .070, 1 },
    border = { .16, .26, .32, 1 },
    text = { .86, .92, .94, 1 },
    muted = { .57, .69, .74, 1 },
    accent = { .36, .87, .78, 1 },
}

function Q.Surface(frame, color)
    local theme = Q.Theme
    frame:SetBackdrop({ bgFile = theme.white, edgeFile = theme.white, edgeSize = 1 })
    frame:SetBackdropColor(unpack(color or theme.panel))
    frame:SetBackdropBorderColor(unpack(theme.border))
end

function Q.Button(parent, title, width, callback)
    local button = CreateFrame("Button", nil, parent, "BackdropTemplate")
    button:SetSize(width, 24)
    local text = Q.Text(button)
    text:SetPoint("LEFT", 6, 0)
    text:SetPoint("RIGHT", -6, 0)
    text:SetWordWrap(false)
    button:SetFontString(text)
    button:SetText(title)
    Q.Surface(button, Q.Theme.inset)
    function button:SetActive(active)
        self:SetBackdropColor(active and .09 or .04, active and .25 or .075, active and .26 or .105, 1)
        self:SetBackdropBorderColor(active and .29 or .16, active and .68 or .26, active and .61 or .32, 1)
        text:SetTextColor(unpack(active and Q.Theme.accent or Q.Theme.text))
    end
    button:SetActive(false)
    local highlight = button:CreateTexture(nil, "HIGHLIGHT")
    highlight:SetPoint("TOPLEFT", 1, -1)
    highlight:SetPoint("BOTTOMRIGHT", -1, 1)
    highlight:SetColorTexture(.47, .91, .84, .12)
    button:SetScript("OnDisable", function() text:SetAlpha(.45) end)
    button:SetScript("OnEnable", function() text:SetAlpha(1) end)
    button:SetScript("OnClick", callback)
    return button
end

local openPicker
function Q.TogglePicker(anchor, width, entries)
    local picker = anchor.eqolPicker
    if openPicker then
        local alreadyOpen = openPicker == picker and picker:IsShown()
        openPicker:Hide()
        openPicker = nil
        if alreadyOpen then return end
    end
    if not picker then
        picker = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
        anchor.eqolPicker = picker
        anchor:HookScript("OnHide", function() picker:Hide() end)
        picker:SetFrameStrata("TOOLTIP")
        picker:SetClampedToScreen(true)
        picker:EnableMouse(true)
        Q.Surface(picker)
        local scroll = CreateFrame("ScrollFrame", nil, picker, "UIPanelScrollFrameTemplate")
        scroll:SetPoint("TOPLEFT", 4, -4)
        scroll:SetPoint("BOTTOMRIGHT", -25, 4)
        picker.scroll = scroll
        picker.content = CreateFrame("Frame", nil, scroll)
        scroll:SetScrollChild(picker.content)
        picker.rows = {}
        picker:SetScript("OnEvent", function()
            if not picker:IsMouseOver() and not anchor:IsMouseOver() then picker:Hide() end
        end)
        picker:SetScript("OnHide", function()
            picker:UnregisterAllEvents()
            if openPicker == picker then openPicker = nil end
        end)
    end
    local height = math.min(#entries, 7) * 27 + 8
    picker:SetSize(width, height)
    picker:ClearAllPoints()
    local bottom = anchor:GetBottom()
    if bottom and bottom < height then
        picker:SetPoint("BOTTOMLEFT", anchor, "TOPLEFT", 0, 3)
    else
        picker:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -3)
    end
    picker.content:SetSize(width - 29, math.max(1, #entries * 27))
    for index, entry in ipairs(entries) do
        local row = picker.rows[index]
        if not row then
            row = Q.Button(picker.content, "", width - 29, function(button)
                local choice = button.entry
                if not choice.keepOpen then picker:Hide() end
                choice.action()
                if choice.keepOpen then
                    for _, item in ipairs(picker.rows) do
                        if item:IsShown() and item.entry.selected then item:SetActive(item.entry.selected()) end
                    end
                end
            end)
            row:SetPoint("TOPLEFT", 0, -(index - 1) * 27)
            picker.rows[index] = row
        end
        row.entry = entry
        row:SetText(entry.label)
        row:SetActive(entry.selected and entry.selected())
        row:Show()
    end
    for index = #entries + 1, #picker.rows do picker.rows[index]:Hide() end
    picker.scroll:SetVerticalScroll(0)
    openPicker = picker
    Q.Listen(picker, "GLOBAL_MOUSE_DOWN")
    picker:Show()
end

function Q.Panel(key, width, height, y)
    local frame = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
    frame:SetSize(width, height)
    frame:SetPoint("CENTER", UIParent, "CENTER", 0, y)
    frame:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8" })
    frame:SetBackdropColor(0.06, 0.08, 0.11, 0.85)
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", function(self)
        if Q.unlocked or key == "settings" then self:StartMoving() end
    end)
    frame:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        if key == "settings" then return end
        local _, _, _, x, offsetY = self:GetPoint()
        local scale = self:GetEffectiveScale() / UIParent:GetEffectiveScale()
        local cx, cy = self:GetCenter()
        local ux, uy = UIParent:GetCenter()
        if cx and ux then x, offsetY = cx * scale - ux, cy * scale - uy end
        local cfg = Q.Config(key)
        cfg.x, cfg.y = x, offsetY
        self:ClearAllPoints()
        self:SetPoint("CENTER", UIParent, "CENTER", x, offsetY)
    end)
    frame:EnableMouse(true)
    frame:Hide()
    return frame
end

function Q.Gradient(texture, direction, first, last)
    texture:SetVertexColor(1, 1, 1, 1)
    if texture.SetGradient and CreateColor then
        texture:SetGradient(direction, CreateColor(unpack(first)), CreateColor(unpack(last)))
    else
        texture:SetVertexColor(unpack(first))
    end
end

function Q.Background(frame, c, alpha)
    local r, g, b, a = c.bgR or .06, c.bgG or .08, c.bgB or .11, alpha or c.bgAlpha or .85
    if c.bgGradient and a > 0 then
        if not frame.fqolGradient then
            frame.fqolGradient = frame:CreateTexture(nil, "BACKGROUND", nil, 1)
            frame.fqolGradient:SetAllPoints()
            frame.fqolGradient:SetTexture("Interface\\Buttons\\WHITE8X8")
        end
        frame:SetBackdropColor(0, 0, 0, 0)
        Q.Gradient(frame.fqolGradient, c.bgDirection or "HORIZONTAL",
            { r, g, b, a }, { c.bgEndR or .16, c.bgEndG or .29, c.bgEndB or .38, a })
        frame.fqolGradient:Show()
    else
        frame:SetBackdropColor(r, g, b, a)
        if frame.fqolGradient then frame.fqolGradient:Hide() end
    end
end

function Q.Style(frame, key, width, height, y)
    local c = Q.Config(key)
    frame:ClearAllPoints()
    frame:SetPoint("CENTER", UIParent, "CENTER", c.x or 0, c.y or y)
    frame:SetSize(c.width or width, c.height or height)
    frame:SetAlpha(c.opacity or 1)
    frame:EnableMouse(Q.unlocked == true)
    if frame.SetBackdropColor then Q.Background(frame, c) end
end

function Q.Font(text, c)
    local path = GameFontHighlight:GetFont()
    text:SetFont(c.font or path, c.fontSize or 13, "OUTLINE")
    text:SetTextColor(c.red or 1, c.green or 1, c.blue or 1)
end

function Q.Session()
    local session = { elapsed = 0, started = GetTime() }
    function session:Time()
        return self.elapsed + (self.started and GetTime() - self.started or 0)
    end
    function session:Toggle()
        if self.started then self.elapsed, self.started = self:Time(), nil
        else self.started = GetTime() end
    end
    function session:Reset()
        self.elapsed = 0
        if self.started then self.started = GetTime() end
    end
    return session
end

function Q.ItemInfo(item)
    if item == nil then return end
    local reader = C_Item and C_Item.GetItemInfo or GetItemInfo
    if reader then return reader(item) end
end

function Q.BagItems(visitor, allEquipped)
    if not C_Container then return end
    local lastBag = NUM_BAG_SLOTS or 4
    if allEquipped then
        local reagentBag = Enum and Enum.BagIndex and Enum.BagIndex.ReagentBag
        lastBag = math.max(lastBag, NUM_TOTAL_EQUIPPED_BAG_SLOTS or 0, reagentBag or 0)
    end
    for bag = 0, lastBag do
        for slot = 1, C_Container.GetContainerNumSlots(bag) or 0 do
            local info = C_Container.GetContainerItemInfo(bag, slot)
            if info and visitor(info, bag, slot) then return true end
        end
    end
end

events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_ENTERING_WORLD" then
        events:UnregisterEvent(event)
        C_Timer.After(0, function()
            Q.RefreshMinimapButton()
            if Q.modules.fishing then Q.modules.fishing:RefreshButtonVisibility(Q.Enabled("fishing")) end
        end)
        return
    end
    if initialized then return end
    initialized = true
    ForeverQoLDB = ForeverQoLDB or {}
    local root = ForeverQoLDB
    root.characters = root.characters or {}
    if not root.sharedProfiles then
        root.sharedProfiles = {}
        if root.account and next(root.account) then root.sharedProfiles.Account = copy(root.account) end
    end
    Q.characterName = UnitName("player")
    local key = Q.characterName .. "-" .. GetRealmName()
    root.characters[key] = root.characters[key] or { enabled = {}, settings = {} }
    Q.character = root.characters[key]
    if Q.character.profile == "account" and root.account then
        if next(Q.character.settings) then
            Q.character.loadedProfile = { name = "Account", settings = copy(root.account) }
        else
            Q.character.settings = copy(root.account)
        end
    end
    Q.character.profile = nil
    events:RegisterEvent("PLAYER_ENTERING_WORLD")
    applyProfile()
    Q.RefreshMinimapButton()
    if not Q.character.setup then Q.OpenSettings(true) end
end)
