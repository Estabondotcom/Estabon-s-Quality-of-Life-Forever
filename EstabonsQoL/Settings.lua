local _, Q = ...
local window, content, title, reloadNotice
local navigation = {}
local rows, y = {}, 0
local selected = "general"
local setup, choices
local render

local function add(widget, x, offset)
    rows[#rows + 1] = widget
    widget:SetPoint("TOPLEFT", content, "TOPLEFT", x, -y + (offset or 0))
    return widget
end

local function label(text)
    add(Q.Text(content), 5):SetText(text)
    y = y + 24
end

local function button(text, action, width)
    add(Q.Button(content, text, width or 245, action), 5)
    y = y + 30
end

local function inputBox()
    local box = CreateFrame("EditBox", nil, content, "BackdropTemplate")
    Q.Surface(box, Q.Theme.inset)
    box:SetFontObject(GameFontHighlight)
    box:SetTextInsets(8, 8, 0, 0)
    box:SetAutoFocus(false)
    box:EnableMouse(true)
    return box
end

local function check(text, value, action)
    local field = add(CreateFrame("CheckButton", nil, content, "BackdropTemplate"), 5, -5)
    field:SetSize(18, 18)
    Q.Surface(field, Q.Theme.inset)
    local tick = field:CreateTexture(nil, "ARTWORK")
    tick:SetAllPoints()
    tick:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
    tick:SetVertexColor(unpack(Q.Theme.accent))
    field:SetCheckedTexture(tick)
    field:SetChecked(value)
    local caption = Q.Text(field)
    caption:SetPoint("LEFT", field, "RIGHT", 9, 0)
    caption:SetText(text)
    field:SetScript("OnClick", function(self) action(self:GetChecked() and true or false) end)
    y = y + 31
    return field
end

local function edit(text, value, action, min, max)
    add(Q.Text(content), 5, -6):SetText(text)
    local box = add(inputBox(), 230)
    box:SetSize(218, 24)
    box:SetAutoFocus(false)
    box:SetText(tostring(value or ""))
    box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    box:SetScript("OnEnterPressed", function(self)
        local input = self:GetText():match("^%s*(.-)%s*$")
        if min then
            input = tonumber(input)
            if not input or input < min or input > max then
                Q.Notify(("%s must be between %s and %s."):format(text, min, max))
                return
            end
        end
        action(input)
        self:ClearFocus()
    end)
    y = y + 30
end

local recorder
local modifierKeys = { LALT = true, RALT = true, LCTRL = true, RCTRL = true, LSHIFT = true, RSHIFT = true }
local mouseKeys = { LeftButton = "BUTTON1", RightButton = "BUTTON2", MiddleButton = "BUTTON3" }

local function modified(key)
    return (IsAltKeyDown() and "ALT-" or "") .. (IsControlKeyDown() and "CTRL-" or "")
        .. (IsShiftKeyDown() and "SHIFT-" or "") .. key
end

local function createRecorder()
    local frame = CreateFrame("Frame", nil, window, "BackdropTemplate")
    frame:SetAllPoints(UIParent)
    frame:SetFrameStrata("FULLSCREEN_DIALOG")
    frame:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8" })
    frame:SetBackdropColor(.02, .04, .06, .75)
    local prompt = Q.Text(frame, "GameFontNormalLarge")
    prompt:SetPoint("CENTER", 0, 22)
    local cancel = Q.Text(frame)
    cancel:SetPoint("TOP", prompt, "BOTTOM", 0, -12)
    cancel:SetText("Esc to cancel")
    frame.prompt = prompt
    frame:EnableMouse(true)
    frame:EnableMouseWheel(true)
    frame:Hide()
    local function finish(key)
        if not frame.record then return end
        local record = frame.record
        frame:Hide()
        if key and not InCombatLockdown() then record(key) end
    end
    frame:SetScript("OnShow", function(self)
        self:EnableKeyboard(true)
        if self.SetPropagateKeyboardInput then self:SetPropagateKeyboardInput(false) end
        if self.EnableGamePadButton then self:EnableGamePadButton(true) end
    end)
    frame:SetScript("OnHide", function(self)
        self:EnableKeyboard(false)
        if self.EnableGamePadButton then self:EnableGamePadButton(false) end
        self.record, self.pendingKey, self.pendingChord = nil, nil, nil
    end)
    frame:SetScript("OnKeyDown", function(self, key)
        if key == "ESCAPE" then finish() return end
        if not self.controller and not modifierKeys[key] and not key:match("^PAD") then
            self.pendingKey, self.pendingChord = key, modified(key)
        end
    end)
    frame:SetScript("OnKeyUp", function(self, key)
        if key == self.pendingKey then finish(self.pendingChord) end
    end)
    frame:SetScript("OnMouseUp", function(self, mouse)
        if self.controller then return end
        local key = mouseKeys[mouse] or mouse:upper():match("^BUTTON%d+$")
        if key then finish(modified(key)) end
    end)
    frame:SetScript("OnMouseWheel", function(self, delta)
        if not self.controller and delta ~= 0 then finish(modified(delta > 0 and "MOUSEWHEELUP" or "MOUSEWHEELDOWN")) end
    end)
    frame:SetScript("OnGamePadButtonUp", function(self, key)
        if self.controller and key:match("^PAD%w+$") then finish(key) end
    end)
    Q.Listen(frame, "PLAYER_REGEN_DISABLED")
    frame:SetScript("OnEvent", function() finish() end)
    return frame
end

local function recordBinding(text, value, controller, save)
    add(Q.Text(content), 5, -6):SetText(text)
    local current = value or ""
    local function display()
        return current ~= "" and (GetBindingText(current, "KEY_") or current) or "Click to record"
    end
    local function commit(control, key)
        if not InCombatLockdown() and save(key) ~= false then
            current = key
            control:SetText(display())
        end
    end
    local control = add(Q.Button(content, display(), 157, function(self)
        if InCombatLockdown() then return end
        recorder = recorder or createRecorder()
        recorder.controller = controller
        recorder.prompt:SetText(controller and "Press a controller button" or "Press a key or mouse button")
        recorder.record = function(key) commit(self, key) end
        recorder:Show()
    end), 230)
    add(Q.Button(content, "Clear", 55, function() commit(control, "") end), 392)
    y = y + 31
end

local function options(key, flags, fields)
    local c = Q.Config(key)
    for _, field in ipairs(flags or {}) do
        local id, name = field[1], field[2]
        check(name, c[id], function(value) c[id] = value Q.Apply() end)
    end
    for _, field in ipairs(fields or {}) do
        local id, name, min, max = field[1], field[2], field[3], field[4]
        edit(name, c[id], function(value) c[id] = value ~= "" and value or nil Q.Apply() end, min, max)
    end
end

local function slider(text, value, low, high, step, change)
    add(Q.Text(content), 5, -5):SetText(text)
    local range = add(CreateFrame("Slider", nil, content), 190)
    range:SetSize(171, 18)
    range:SetOrientation("HORIZONTAL")
    local track = range:CreateTexture(nil, "BACKGROUND")
    track:SetPoint("LEFT", 2, 0)
    track:SetPoint("RIGHT", -2, 0)
    track:SetHeight(3)
    track:SetColorTexture(.18, .31, .35, 1)
    local thumb = range:CreateTexture(nil, "OVERLAY")
    thumb:SetSize(12, 12)
    thumb:SetColorTexture(unpack(Q.Theme.accent))
    range:SetThumbTexture(thumb)
    range:EnableMouse(true)
    range:SetMinMaxValues(low, high)
    range:SetValueStep(step)
    range:SetObeyStepOnDrag(true)
    local input = add(inputBox(), 377, 3)
    input:SetSize(62, 24)
    input:SetAutoFocus(false)
    input:SetJustifyH("RIGHT")

    local percent = step < 1
    local factor = percent and 100 or 1
    local unit = percent and "%" or ""
    local current = math.max(low, math.min(high, value))
    local synchronizing = false
    local function show()
        input:SetText(("%.0f%s"):format(current * factor, unit))
    end
    local function commit(value)
        if value == current then show() return end
        current = value
        show()
        change(value)
    end
    range:SetValue(current)
    show()
    range:SetScript("OnValueChanged", function(_, v)
        if not synchronizing then commit(v) end
    end)
    input:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
    input:SetScript("OnEditFocusLost", show)
    input:SetScript("OnEscapePressed", function(self) show() self:ClearFocus() end)
    input:SetScript("OnEnterPressed", function(self)
        local entered = self:GetText():match("^%s*(.-)%s*$")
        if percent then entered = entered:gsub("%s*%%$", "") end
        local amount = entered:match("^[+-]?%d+$") and tonumber(entered)
        local value = amount and amount / factor
        if not value or value < low or value > high then
            Q.Notify(("%s accepts whole numbers from %.0f%s to %.0f%s."):format(text, low * factor, unit, high * factor, unit))
            self:HighlightText()
            return
        end
        synchronizing = true
        range:SetValue(value)
        synchronizing = false
        commit(value)
        self:ClearFocus()
    end)
    y = y + 31
end

local function choice(text, value, choices, change)
    add(Q.Text(content), 5, -5):SetText(text)
    local current = 1
    for i, entry in ipairs(choices) do if entry[1] == value then current = i break end end
    local control = add(Q.Button(content, choices[current][2], 195, function(self)
        current = current % #choices + 1
        self:SetText(choices[current][2])
        change(choices[current][1])
    end), 190)
    control:SetText(choices[current][2])
    y = y + 30
end

local function swatch(text, cfg, keys, fallback, change)
    add(Q.Text(content), 5, -5):SetText(text)
    local function rgb()
        return cfg[keys[1]] or fallback[1], cfg[keys[2]] or fallback[2], cfg[keys[3]] or fallback[3]
    end
    local control = add(CreateFrame("Button", nil, content, "BackdropTemplate"), 190)
    control:SetSize(62, 21)
    control:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
    control:SetBackdropBorderColor(.68, .72, .77, 1)
    control:SetBackdropColor(rgb())
    control:SetScript("OnClick", function()
        if not ColorPickerFrame or not ColorPickerFrame.SetupColorPickerAndShow then return end
        local r, g, b = rgb()
        local function set(red, green, blue)
            cfg[keys[1]], cfg[keys[2]], cfg[keys[3]] = red, green, blue
            control:SetBackdropColor(red, green, blue)
            change()
        end
        ColorPickerFrame:SetupColorPickerAndShow({
            r = r, g = g, b = b, hasOpacity = false,
            swatchFunc = function() set(ColorPickerFrame:GetColorRGB()) end,
            cancelFunc = function() set(r, g, b) end,
        })
    end)
    y = y + 29
end

local function gradient(title, c, prefix, keys, first, last, apply)
    local enabled, direction = prefix .. "Gradient", prefix .. "Direction"
    local preview = add(CreateFrame("Frame", nil, content), 5)
    preview:SetSize(432, 16)
    local ink = preview:CreateTexture(nil, "ARTWORK")
    ink:SetAllPoints()
    ink:SetTexture("Interface\\Buttons\\WHITE8X8")
    y = y + 22
    local function draw()
        local start, finish = {}, {}
        for i = 1, 3 do
            start[i] = c[keys[i]] or first[i]
            finish[i] = c[keys[i + 3]] or last[i]
        end
        start[4], finish[4] = 1, 1
        Q.Gradient(ink, c[direction] or "HORIZONTAL", start, c[enabled] and finish or start)
    end
    local function change() draw() apply() end
    check("Use " .. title:lower() .. " gradient", c[enabled], function(value) c[enabled] = value change() end)
    swatch(title .. " start color", c, { keys[1], keys[2], keys[3] }, first, change)
    swatch(title .. " end color", c, { keys[4], keys[5], keys[6] }, last, change)
    choice("Gradient direction", c[direction], { { "HORIZONTAL", "Horizontal" }, { "VERTICAL", "Vertical" } },
        function(value) c[direction] = value change() end)
    draw()
end

local function style(key, appearance, minHeight, prefix, onChange)
    local c, m = appearance or Q.Config(key), Q.modules[key]
    minHeight = minHeight or m.minHeight or (key == "fishing" and 96 or 20)
    local maxHeight = m.maxHeight or 620
    prefix = prefix or ""
    local preview
    if key == "fishing" then
        label("Fishing mode box preview")
        local holder = add(CreateFrame("Frame", nil, content), 5)
        holder:SetSize(432, 175)
        local sample = CreateFrame("Frame", nil, holder, "BackdropTemplate")
        sample:SetPoint("CENTER")
        m:BuildBox(sample)
        y = y + 183
        preview = function()
            m:PreviewBox(sample, c)
            sample:SetScale(math.min(1, 432 / sample:GetWidth(), 175 / sample:GetHeight()))
        end
    else
        local sample = add(CreateFrame("Frame", nil, content, "BackdropTemplate"), 5)
        sample:SetSize(432, 68)
        sample:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8" })
        local sampleText = Q.Text(sample)
        sampleText:SetPoint("CENTER")
        y = y + 76
        preview = function()
            sample:SetAlpha(c.opacity or 1)
            Q.Background(sample, c)
            Q.Font(sampleText, c)
            sampleText:SetText(("Aa Bb Cc 123   •   %d pt"):format(c.fontSize or 13))
        end
    end
    local function apply()
        preview()
        if onChange then onChange() else m:Apply(Q.Enabled(key)) end
    end
    local function adjust(field)
        return function(value) c[field] = value apply() end
    end
    slider(prefix .. "Width", c.width, key == "loot" and 255 or key == "fishing" and 210 or 120, 1000, 5, adjust("width"))
    slider(prefix .. "Height", math.max(minHeight, math.min(maxHeight, c.height)), minHeight, maxHeight, 1, adjust("height"))
    slider("Window opacity", c.opacity or 1, .05, 1, .05, adjust("opacity"))
    slider("Background opacity", c.bgAlpha or .85, 0, 1, .05, adjust("bgAlpha"))
    swatch("Text color", c, { "red", "green", "blue" }, { 1, 1, 1 }, apply)
    slider("Font size", c.fontSize or 13, 8, 32, 1, adjust("fontSize"))
    label("Choose a font")
    local default = GameFontHighlight:GetFont()
    local fonts = { { default, "Default" }, { "Fonts\\ARIALN.TTF", "Arial Narrow" },
        { "Fonts\\MORPHEUS.TTF", "Morpheus" }, { "Fonts\\SKURRI.TTF", "Skurri" } }
    local fontButtons = {}
    local function selectFont(path)
        c.font = path
        for i, pair in ipairs(fonts) do
            fontButtons[i]:SetText(((c.font or default) == pair[1] and "✓ " or "") .. pair[2] .. " · Aa 123")
        end
        apply()
    end
    for i, pair in ipairs(fonts) do
        local font, name = pair[1], pair[2]
        local control = add(Q.Button(content, name, 212, function() selectFont(font) end), i % 2 == 1 and 5 or 224)
        fontButtons[i] = control
        control:GetFontString():SetFont(font, 14, "")
        control:SetText(((c.font or default) == font and "✓ " or "") .. name .. " · Aa 123")
        if i % 2 == 0 then y = y + 29 end
    end
    gradient("Background", c, "bg", { "bgR", "bgG", "bgB", "bgEndR", "bgEndG", "bgEndB" }, { .06, .08, .11 }, { .16, .29, .38 }, apply)
    preview()
end

local function section(text)
    if y > 0 then y = y + 11 end
    local heading = add(Q.Text(content, "GameFontHighlightLarge"), 5)
    heading:SetText(text)
    heading:SetTextColor(unpack(Q.Theme.accent))
    y = y + 25
    local rule = add(content:CreateTexture(nil, "ARTWORK"), 5)
    rule:SetSize(432, 1)
    rule:SetColorTexture(unpack(Q.Theme.border))
    y = y + 10
end

local views = {}
function views.general()
    for _, m in ipairs(Q.order) do
        local key = m.key
        check(m.label, Q.Enabled(key), function(value) Q.character.enabled[key] = value Q.Apply() end)
    end
    check("Show minimap button", Q.character.showMinimapButton ~= false, function(value)
        Q.character.showMinimapButton = value
        Q.RefreshMinimapButton()
    end)
    check("Unlock movable frames", Q.unlocked, function(value) Q.unlocked = value Q.Apply() end)
    section("Profiles")
    local name = Q.ProfileName()
    label("Active profile · " .. name .. (Q.character.loadedProfile and " (local copy)" or ""))
    if Q.character.loadedProfile then
        button("Use " .. Q.characterName .. "’s profile", function() Q.UseCharacterProfile() render() end)
    end
    local names = {}
    for sharedName in pairs(ForeverQoLDB.sharedProfiles) do names[#names + 1] = sharedName end
    table.sort(names)
    if #names > 0 then
        local dropdown = add(CreateFrame("DropdownButton", nil, content, "WowStyle1DropdownTemplate"), 5)
        dropdown:SetWidth(245)
        dropdown:SetDefaultText("Load shared profile")
        dropdown:SetupMenu(function(_, menu)
            for _, sharedName in ipairs(names) do
                menu:CreateButton(sharedName, function() Q.LoadSharedProfile(sharedName) render() end)
            end
        end)
        y = y + 32
    end
    label("Save the current settings for any character to load.")
    local profileName = add(inputBox(), 5)
    profileName:SetSize(245, 24)
    local function saveProfile()
        if Q.SaveSharedProfile(profileName:GetText()) then
            profileName:ClearFocus()
            render()
        end
    end
    profileName:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    profileName:SetScript("OnEnterPressed", saveProfile)
    add(Q.Button(content, "Save shared profile", 165, saveProfile), 255)
    y = y + 32
    button("Restore active profile defaults", function()
        if not window.confirmReset then window.confirmReset = true Q.Notify("click again to restore profile defaults.") return end
        window.confirmReset = nil
        Q.ResetProfile()
        render()
    end)
    button("Reset both sessions", function() Q.modules.loot:Reset() Q.modules.xp:Reset() end)
end

local quickSelection, quickReview, quickConflicts = {}, nil, nil
function views.quicksettings()
    local preset = Q.QuickSettings
    local groups = preset:Groups()
    section("WoW Forever New Character Settings")
    label("Check the values you want to apply.")
    label(preset:BindingScope() .. " - Some game settings apply account-wide.")
    local function selectAll(value)
        for _, group in ipairs(groups) do
            for index = 2, #group do
                local item = group[index]
                quickSelection[item.label] = value and preset:Status(item) ~= "Unavailable"
            end
        end
        quickReview, quickConflicts = nil, nil
        render()
    end
    add(Q.Button(content, "Select All", 118, function() selectAll(true) end), 5)
    add(Q.Button(content, "Clear All", 118, function() selectAll(false) end), 130)
    y = y + 32
    if quickConflicts then
        label("These keyboard bindings will be replaced:")
        for _, conflict in ipairs(quickConflicts) do label(conflict) end
    end
    button(quickReview and "Confirm & Reload" or "Save & Reload", function()
        local changed, details, review = preset:Apply(groups, quickSelection, quickReview)
        if changed == false then
            quickReview, quickConflicts = review, details
            render()
            return
        end
        quickReview, quickConflicts = nil, nil
        if not changed then Q.Notify(details) return end
        if #details > 0 then
            Q.Notify("Could not apply: " .. table.concat(details, ", ") .. ". Review the tab before reloading.")
            render()
        elseif changed > 0 then
            ReloadUI()
        else
            Q.Notify("No selected settings need changing.")
            render()
        end
    end)
    for _, group in ipairs(groups) do
        section(group[1])
        for index = 2, #group do
            local item = group[index]
            local status = preset:Status(item)
            local height = y
            local control = check(item.label .. " - " .. item.value, quickSelection[item.label] and status ~= "Unavailable", function(value)
                quickSelection[item.label] = value
                if quickReview then
                    quickReview, quickConflicts = nil, nil
                    render()
                end
            end)
            if status ~= "Ready" then
                local caption = add(Q.Text(content), 348, y - height - 5)
                caption:SetText(status)
                caption:SetTextColor(unpack(Q.Theme.muted))
            end
            control:SetEnabled(status ~= "Unavailable")
        end
    end
end

function views.loot()
    section("Loot Feed")
    options("loot", { { "feed", "Show loot feed" },
        { "animation", "Fade and drift loot entries" }, { "feedBackground", "Show loot feed background" } })
    local c = Q.Config("loot")
    local function set(key)
        return function(v) c[key] = v Q.modules.loot:Apply(Q.Enabled("loot")) end
    end
    add(Q.Text(content), 5, -6):SetText("Minimum loot rarity")
    local dropdown = add(CreateFrame("DropdownButton", nil, content, "WowStyle1DropdownTemplate"), 190, 2)
    dropdown:SetWidth(195)
    local tracker = Q.modules.loot
    tracker:MinimumQuality()
    local names = { "Poor", "Common", "Uncommon", "Rare", "Epic", "Legendary" }
    dropdown:SetupMenu(function(_, root)
        for index, fallback in ipairs(names) do
            local id = index - 1
            local name = _G["ITEM_QUALITY" .. id .. "_DESC"] or fallback
            local color = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[id]
            if color and color.hex then name = color.hex .. name .. "|r" end
            root:CreateRadio(name, function() return tracker:MinimumQuality() == id end,
                function() c.minQuality = id end)
        end
    end)
    y = y + 32
    slider("Display seconds", c.duration, 1, 60, 1, set("duration"))
    slider("Line spacing", c.spacing, 0, 40, 1, set("spacing"))
    choice("Scroll direction", c.direction, { { "UP", "Up" }, { "DOWN", "Down" } }, set("direction"))
    style("loot", tracker:FeedAppearance(), 40, "Feed ")
    section("Session Tracker")
    options("loot", { { "tracker", "Show session window" } })
    local function divider(key)
        return function(value) c[key] = value tracker:ApplyDivider() end
    end
    slider("Gap above divider", c.dividerGap, 0, 20, 1, divider("dividerGap"))
    slider("Divider thickness (0 hides)", c.dividerThickness, 0, 8, 1, divider("dividerThickness"))
    slider("Divider opacity", c.dividerOpacity, 0, 1, .05, divider("dividerOpacity"))
    swatch("Divider color", c, { "dividerR", "dividerG", "dividerB" }, { .40, .50, .62 }, function() tracker:ApplyDivider() end)
    style("loot", c, 205, "Session ")
    section("Bag Alerts")
    check("Play a sound when WoW reports full bags", c.bagsFullSound, function(value)
        c.bagsFullSound = value
    end)
    add(Q.Button(content, "Test Play", 87, function() tracker:PlayBagsFullSound() end), 345, 29)
    section("Bag Summary")
    check("Show Summary button on bags", c.bagSummaryButton, function(value)
        c.bagSummaryButton = value
        tracker:ApplyBagSummary()
    end)
    style("loot", c.bagSummaryAppearance, 170, "Bag Summary ", function() tracker:ApplyBagSummary() end)
end

function views.xp()
    local m = Q.modules.xp
    local c = Q.Config("xp")
    choice("Bar mode", c.mode, { { "xp", "Experience" }, { "reputation", "Reputation" } }, function(value)
        c.mode = value
        m:Apply(Q.Enabled("xp"))
        render()
    end)
    if c.mode == "reputation" then
        label("Shows your most recent reputation gain or your watched faction.")
    else
        button("Pause / resume XP session", function()
            if m.session and Q.Enabled("xp") then m.session:Toggle() end
        end)
        button("Reset XP session", function() m:Reset() end)
        options("xp", { { "rate", "XP per hour" }, { "eta", "Time to next level" }, { "kills", "Kills to next level" },
            { "sources", "Quest / kill XP totals" }, { "rested", "Rested XP indicator" } })
    end
    local sample = add(CreateFrame("Frame", nil, content), 5)
    sample:SetSize(432, 25)
    local ink = sample:CreateTexture(nil, "ARTWORK")
    ink:SetAllPoints()
    y = y + 32
    local textures = { { "Interface\\TARGETINGFRAME\\UI-StatusBar", "Classic" },
        { "Interface\\Buttons\\WHITE8X8", "Flat" }, { "Interface\\RaidFrame\\Raid-Bar-Hp-Fill", "Raid" } }
    local function preview()
        local start = { c.barR, c.barG, c.barB, 1 }
        ink:SetTexture(c.texture)
        Q.Gradient(ink, c.barDirection or "HORIZONTAL", start, c.barGradient and
            { c.barEndR or .55, c.barEndG or .32, c.barEndB or .9, 1 } or start)
    end
    local function apply() preview() m:Apply(Q.Enabled("xp")) end
    choice("Bar texture", c.texture, textures, function(value) c.texture = value apply() end)
    if c.mode ~= "reputation" then
        swatch("Rested XP color", c, { "restR", "restG", "restB" }, { .46, .63, .85 }, apply)
        slider("Rested XP opacity", c.restAlpha or .48, 0, 1, .01, function(value) c.restAlpha = value apply() end)
    end
    gradient("Bar fill", c, "bar", { "barR", "barG", "barB", "barEndR", "barEndG", "barEndB" },
        { .26, .56, .88 }, { .55, .32, .9 }, apply)
    preview()
    style("xp")
end

local function fishingSlot(key, title)
    local character = Q.character
    character.fishingSlots = character.fishingSlots or {}
    local saved = character.fishingSlots
    local slot = add(CreateFrame("Button", nil, content, "BackdropTemplate"), 5)
    slot:SetSize(36, 36)
    slot:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
    slot:SetBackdropColor(.1, .14, .19, 1)
    slot:SetBackdropBorderColor(.48, .6, .68, 1)
    slot:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    local icon = slot:CreateTexture(nil, "ARTWORK")
    icon:SetPoint("TOPLEFT", 2, -2)
    icon:SetPoint("BOTTOMRIGHT", -2, 2)
    local caption = Q.Text(slot, "GameFontNormal")
    caption:SetPoint("TOPLEFT", slot, "TOPRIGHT", 10, -2)
    caption:SetText(title)
    local detail = Q.Text(slot)
    detail:SetPoint("BOTTOMLEFT", slot, "BOTTOMRIGHT", 10, 3)
    local function refresh()
        local item = saved[key]
        local name, _, _, _, _, _, _, _, _, texture = Q.ItemInfo(item)
        icon:SetTexture(texture or (key == "pole" and 133887 or 134400))
        icon:SetAlpha(item and 1 or .4)
        detail:SetText(name or (item and tostring(item) or "Drop item here"))
    end
    local function receive()
        local kind, id, link = GetCursorInfo()
        if kind ~= "item" or not id then return end
        local _, _, _, _, _, _, _, _, equipLocation, _, _, class, subclass = Q.ItemInfo(link or id)
        if not class and C_Item and C_Item.GetItemInfoInstant then
            local _, _, _, location, _, itemClass, itemSubclass = C_Item.GetItemInfoInstant(id)
            equipLocation, class, subclass = location, itemClass, itemSubclass
        end
        local allowed = key == "pole" and class == 2 and subclass == 20
            or key == "main" and class == 2 and subclass ~= 20
                and (equipLocation == "INVTYPE_WEAPON" or equipLocation == "INVTYPE_WEAPONMAINHAND" or equipLocation == "INVTYPE_2HWEAPON")
            or key == "off" and (equipLocation == "INVTYPE_WEAPON" or equipLocation == "INVTYPE_WEAPONOFFHAND"
                or equipLocation == "INVTYPE_SHIELD" or equipLocation == "INVTYPE_HOLDABLE")
        if not allowed then
            Q.Notify("that item does not fit the " .. title:lower() .. " slot.")
            return
        end
        saved[key] = link or ("item:" .. id)
        ClearCursor()
        refresh()
    end
    slot:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    slot:SetScript("OnReceiveDrag", receive)
    slot:SetScript("OnClick", function(_, mouse)
        if mouse == "RightButton" and not GetCursorInfo() then
            saved[key] = nil
            refresh()
        else
            receive()
        end
    end)
    slot:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        if saved[key] then GameTooltip:SetHyperlink(saved[key]) else GameTooltip:SetText(title) end
        GameTooltip:AddLine("Drop an item to assign it. Right-click to clear.", 1, 1, 1)
        GameTooltip:Show()
    end)
    slot:SetScript("OnLeave", function() GameTooltip:Hide() end)
    refresh()
    y = y + 42
end

function views.fishing()
    button("Toggle fishing mode", function() Q.modules.fishing:Toggle() end)
    local cfg = Q.Config("fishing")
    local module = Q.modules.fishing
    local function setButton(key)
        return function(value) cfg[key] = value module:Apply(Q.Enabled("fishing")) end
    end
    check("Show movable fish button", cfg.showButton, setButton("showButton"))
    slider("Fish button size", cfg.buttonSize, 22, 64, 1, setButton("buttonSize"))
    local function save(field, value)
        if value ~= "" and ((field == "toggleKey" and (value == cfg.actionKey or value == cfg.controllerActionKey))
            or (field ~= "toggleKey" and value == cfg.toggleKey)) then
            Q.Notify("choose different bindings for toggling fishing mode and fishing.")
            return false
        end
        cfg[field] = value
        module:Apply(Q.Enabled("fishing"))
        return true
    end
    edit("Mode key (e.g. SHIFT-F)", cfg.toggleKey, function(value)
        value = value:upper()
        local key = value:gsub("^ALT%-", ""):gsub("^CTRL%-", ""):gsub("^SHIFT%-", "")
        if value == "" or key:match("^[A-Z0-9]$") or key:match("^F%d%d?$") or key:match("^BUTTON%d+$")
            or key:match("^PAD%w+$") or key:match("^NUMPAD%w+$") or _G["KEY_" .. key] then
            save("toggleKey", value)
        else
            Q.Notify("enter a WoW binding such as F, SHIFT-F, BUTTON4, or PAD1.")
        end
    end)
    recordBinding("Apply Lure / Cast / Catch", cfg.actionKey, false, function(value) return save("actionKey", value) end)
    recordBinding("Fishing controller button", cfg.controllerActionKey, true, function(value)
        return save("controllerActionKey", value)
    end)
    label("Empty bindings use WoW’s Interact keys for that input type.")
    options("fishing", nil, { { "lureOrder", "Lure IDs in priority order" }, { "excluded", "Excluded lure IDs" } })
    edit("Sound channel to keep", cfg.sound, function(value)
        local channels = { sfx = "SFX", ambience = "Ambience", music = "Music", dialog = "Dialog", errorspeech = "ErrorSpeech" }
        if not channels[value:lower()] then Q.Notify("use SFX, Ambience, Music, Dialog, or ErrorSpeech.") return end
        cfg.sound = channels[value:lower()]
        Q.Apply()
    end)
    label("Drag items from your bags or character panel.")
    fishingSlot("pole", "Fishing pole")
    fishingSlot("main", "Return main hand")
    fishingSlot("off", "Return off hand")
    label("Empty return slots restore what you had equipped.")
    local character = Q.character
    edit("Additional gear (slot=ID)", character.fishingLoadout, function(value) character.fishingLoadout = value end)
    section("Fishing Mode Box Appearance")
    style("fishing", cfg, nil, "Box ")
end

local gatherCategory = "herb"
function views.gather()
    local categories = { { "herb", "Herbs" }, { "ore", "Ore" }, { "chest", "Treasure chests" } }
    options("gather", categories)
    section("Node Sounds")
    for _, field in ipairs(categories) do
        local cfg = Q.modules.gather:Appearance(field[1])
        check("Ding for " .. field[2]:lower(), cfg.sound, function(value) cfg.sound = value end)
    end
    section("Glow Appearance")
    label("Choose a category to style")
    for _, field in ipairs(categories) do
        local key, name = field[1], field[2]
        button((key == gatherCategory and "• " or "") .. name, function() gatherCategory = key render() end)
    end
    local cfg = Q.modules.gather:Appearance(gatherCategory)
    local preview = add(CreateFrame("Frame", nil, content, "BackdropTemplate"), 5)
    preview:SetSize(432, 152)
    preview:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8" })
    preview:SetBackdropColor(.02, .035, .028, 1)
    if preview.SetClipsChildren then preview:SetClipsChildren(true) end
    local glow = Q.modules.gather:NewGlow(preview)
    glow:SetPoint("BOTTOM", preview, "BOTTOM", 0, 39)
    glow:Show()
    y = y + 160
    local function draw()
        local base = 39 + (cfg.height + 45) * .3
        glow:ClearAllPoints()
        glow:SetPoint("BOTTOM", preview, "BOTTOM", 0, base)
        glow:Configure(cfg, .72, 148 - base)
    end
    local function apply() draw() Q.modules.gather:Apply(Q.Enabled("gather")) end
    local function change(key) return function(value) cfg[key] = value apply() end end
    choice("Glow style", cfg.style, { { "GLOW", "Flare and ring" }, { "RING", "Soft ring" } }, change("style"))
    check("Show light beam", cfg.beam, change("beam"))
    slider("Glow vertical offset", cfg.height, -100, 20, 1, change("height"))
    slider("Glow size", cfg.size, 15, 250, 1, change("size"))
    slider("Glow intensity", cfg.intensity, 0, 1, .05, change("intensity"))
    slider("Pulse speed", cfg.speed, 0, 12, 1, change("speed"))
    swatch("Glow color", cfg, { "red", "green", "blue" }, { .25, .95, .55 }, apply)
    draw()
end

function views.containers()
    options("containers", { { "clam", "Clams" }, { "crate", "Crates and trunks" }, { "lockbox", "Unlocked lockboxes" },
        { "pouch", "Sacks and pouches" }, { "fish", "Bloated fish" }, { "other", "Other eligible containers" } })
end

function views.macros()
    options("macros", { { "refresh", "Refresh unedited presets as bags change" } })
    label("Drag a macro icon onto your action bar.")
    local macros = Q.modules.macros
    for _, kind in ipairs({ "Best Food", "Best Water", "Eat & Drink", "Bandage", "Healthstone", "Healing Potion", "Mana Potion" }) do
        local index = macros:PresetIndex(kind)
        if index then
            local drag = add(CreateFrame("Button", nil, content, "BackdropTemplate"), 5)
            drag:SetSize(34, 34)
            Q.Surface(drag, Q.Theme.inset)
            local image = drag:CreateTexture(nil, "ARTWORK")
            image:SetPoint("TOPLEFT", 2, -2)
            image:SetPoint("BOTTOMRIGHT", -2, 2)
            local function refreshIcon()
                local current = macros:PresetIndex(kind)
                local _, icon, body
                if current then _, icon, body = GetMacroInfo(current) end
                if not icon or icon == 134400 then
                    local itemID = tonumber(body and body:match("item:(%d+)"))
                    icon = itemID and select(10, Q.ItemInfo(itemID)) or (kind == "Healthstone" and 135230 or 134400)
                end
                image:SetTexture(icon)
            end
            local function watchIcon()
                Q.Listen(drag, "UPDATE_MACROS", "ITEM_DATA_LOAD_RESULT")
                refreshIcon()
            end
            drag:SetScript("OnEvent", refreshIcon)
            drag:SetScript("OnShow", watchIcon)
            drag:SetScript("OnHide", drag.UnregisterAllEvents)
            watchIcon()
            drag:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square")
            drag:RegisterForDrag("LeftButton")
            drag:SetScript("OnDragStart", function()
                if InCombatLockdown() or not PickupMacro then return end
                local current = macros:PresetIndex(kind)
                if current then PickupMacro(current) end
            end)
            add(Q.Text(content), 49, -9):SetText(kind)
            add(Q.Button(content, "Refresh", 78, function()
                if macros:RefreshPreset(kind, true) then refreshIcon() end
            end), 250, -5)
            local confirmIndex
            add(Q.Button(content, "Delete", 96, function(self)
                local current = macros:PresetIndex(kind)
                if not current then render() return end
                if confirmIndex ~= current then
                    confirmIndex = current
                    self:SetText("Confirm delete")
                elseif macros:DeletePreset(kind, current) then
                    render()
                end
            end), 334, -5)
            y = y + 39
        else
            button("Create " .. kind, function()
                if macros:Create(kind) then render() end
            end)
        end
    end
end

function views.mail()
    label("Assign up to two professions and Bank to each character.")
    label("Characters appear after logging in with EQoL installed.")
    local mail = Q.modules.mail
    for _, character in ipairs(mail:Characters()) do
        local name = add(Q.Text(content), 5, -6)
        name:SetWidth(194)
        name:SetJustifyH("LEFT")
        name:SetWordWrap(false)
        name:SetText(character.name)
        local control = add(CreateFrame("DropdownButton", nil, content, "WowStyle1DropdownTemplate"), 207)
        control:SetWidth(225)
        control:SetDefaultText("No assignments")
        control:SetupMenu(function(_, root)
            for _, role in ipairs(mail.roles) do
                local key, caption = role[1], role[2]
                root:CreateCheckbox(caption, function() return character.roles[key] == true end, function()
                    mail:ToggleRole(character, key)
                end)
            end
        end)
        y = y + 32
    end
    label("Bank sends raw fish, materials, and unbound green-or-better gear.")
    label("Choose a recipient on the mailbox’s Send Mail tab.")
end

local function validWheelName(value)
    if value == "" then Q.Notify("enter a name for the wheel.") return false end
    if value:lower() == "default" then Q.Notify("choose a name other than Default.") return false end
    return true
end

local function wheelNameForm(caption, placeholder, save)
    local field = add(inputBox(), 5)
    field:SetSize(255, 24)
    field:Hide()
    local function submit()
        if InCombatLockdown() then return end
        local value = strtrim(field:GetText())
        if validWheelName(value) then
            field:ClearFocus()
            save(value)
        end
    end
    local confirm = add(Q.Button(content, "Save wheel", 145, submit), 265)
    confirm:Hide()
    local open = add(Q.Button(content, caption, 245, function(self)
        if InCombatLockdown() then return end
        self:Hide()
        field:SetText(placeholder)
        field:Show()
        confirm:Show()
        field:SetFocus()
        field:HighlightText()
    end), 5)
    field:SetScript("OnEscapePressed", function(self)
        self:ClearFocus()
        self:Hide()
        confirm:Hide()
        open:Show()
    end)
    field:SetScript("OnEnterPressed", submit)
    y = y + 32
    return open
end

local activeRadial
function views.radial()
    label("|cffff7777Changing these settings in Gamepad Mode may cause EQoL to break.|r")
    local engine = Q.modules.radial.engine
    if not Q.Enabled("radial") or not engine.initialized then label("Enable radial menus on the General page.") return end
    local id = activeRadial
    if not id or not engine:GetRadial(id) then id = engine:GetDefaultRadialID() end
    local wheels = engine:GetRadialsByName()
    if #wheels > 0 then
        add(Q.Text(content), 5, -6):SetText("Wheel to edit")
        local dropdown = add(CreateFrame("DropdownButton", nil, content, "WowStyle1DropdownTemplate"), 180)
        dropdown:SetWidth(245)
        dropdown:SetupMenu(function(_, menu)
            for _, wheel in ipairs(wheels) do
                menu:CreateRadio(engine:GetRadial(wheel).name, function() return id == wheel end, function()
                    activeRadial = wheel
                    C_Timer.After(0, render)
                end)
            end
        end)
        y = y + 32
    end
    wheelNameForm("New Wheel", "New wheel", function(value)
        activeRadial = engine:CreateRadial(value)
        render()
    end)
    if not id then return end
    local c = Q.Config("radial")
    local starter = engine:IsStarterRadial(id)
    local editor, draft, applyDraft
    local function onDraftChange(buttons)
        draft = buttons
        applyDraft:SetEnabled(true)
    end
    if starter then label("Edit Default, then click Apply to save a named copy.") end
    editor = add(Q.CreateRadialEditor(content, engine, id, c, starter and onDraftChange or nil), 5)
    y = y + editor:GetHeight() + 10
    if starter then
        applyDraft = wheelNameForm("Apply", "Custom wheel", function(value)
            if not draft then return end
            activeRadial = engine:CreateRadial(value)
            engine:GetRadial(activeRadial).buttons = draft
            engine:RadialChanged(activeRadial)
            render()
        end)
        applyDraft:SetEnabled(false)
    end
    recordBinding("Keyboard / mouse binding", engine:GetRadialKey(id), false, function(value)
        engine:SetRadialKey(id, value)
    end)
    if not starter then
        local radial = engine:GetRadial(id)
        edit("Wheel name", radial.name, function(value)
            if not InCombatLockdown() and validWheelName(value) then
                engine:RenameRadial(id, value)
                C_Timer.After(0, render)
            end
        end)
        button("Delete wheel", function()
            if InCombatLockdown() then return end
            if window.deleteWheel ~= id then window.deleteWheel = id Q.Notify("click again to delete this wheel.") return end
            window.deleteWheel, activeRadial = nil, nil
            engine:DeleteRadial(id)
            render()
        end)
    end
    local function apply()
        editor:RefreshWheel()
        Q.modules.radial:Apply(Q.Enabled("radial"))
    end
    local function set(key)
        return function(value) c[key] = value apply() end
    end
    slider("Wheel scale", c.scale, .5, 2, .05, set("scale"))
    slider("Wheel opacity", c.opacity, .05, 1, .05, set("opacity"))
    swatch("Wheel ring color", c, { "ringR", "ringG", "ringB" }, { 1, 1, 1 }, apply)
    choice("Position", c.position, { { "center", "Centered" }, { "cursor", "At cursor" } }, set("position"))
    slider("Horizontal offset", c.offsetX, -800, 800, 5, set("offsetX"))
    slider("Vertical offset", c.offsetY, -500, 500, 5, set("offsetY"))
end

function views.tooltips()
    local module, c = Q.modules.tooltips, Q.Config("tooltips")
    check("Enable hover tooltip adjustments", Q.Enabled("tooltips"), function(value)
        Q.character.enabled.tooltips = value
        module:Apply(value)
    end)
    section("Adjustments")
    check("Follow the mouse cursor", c.cursor, function(value)
        c.cursor = value
        module:Apply(Q.Enabled("tooltips"))
    end)
    local preview
    slider("Tooltip scale", c.scale, .5, 2, .05, function(value)
        c.scale = value
        module:Apply(Q.Enabled("tooltips"))
        module:Preview(preview)
    end)
    preview = add(CreateFrame("Frame", nil, content, "BackdropTemplate"), 5)
    preview:SetSize(432, 166)
    Q.Surface(preview, Q.Theme.inset)
    module:Preview(preview)
    y = y + 174
end

local helpTopics = {
    { "Getting started", "Click the Estabon\'s Quality of Life minimap button or open /eqol to change settings. Drag the button around the minimap or hide it from General. On General, enable the modules you want for this character. Character profiles keep settings separate. The account profile shares settings across characters that select it. Copying to the other profile replaces that profile’s settings." },
    { "Moving and styling frames", "Turn on Unlock movable frames in General, drag a window, then lock the frames again. Drag a slider or click its number box and press Enter to save. Percentage boxes accept numbers like 50 for 50%. Esc restores the last saved value. Use color swatches, font samples, and gradient endpoints to change the appearance." },
    { "Fishing", "Left-click the fish icon to toggle fishing mode. Right-drag to move it. On the Fishing page, drag a pole and optional return weapons into the gear slots. Right-click a slot to clear it. Empty return slots restore the weapons you had equipped." },
    { "Fishing bindings and skill", "Record keyboard, mouse, or controller bindings for Apply Lure / Cast / Catch on the Fishing page. Press the same binding for each step. Clear a binding to use WoW’s Interact key for that input type. The HUD shows your base skill plus the client’s reported bonus, and guide thresholds for covered waters. Fishing mode keeps the selected sound channel audible and restores your audio settings on exit." },
    { "Loot scroll and tracker", "The feed shows new item pickups and coins. The minimum-rarity menu shows items of the selected rarity or higher in the feed. The session window keeps counts and NPC vendor values, including items hidden in the feed. Scroll the item list or hover an item for its tooltip. Pause freezes session tracking, and Reset starts the count over. Adjust the divider under the totals on the Loot page." },
    { "Gathering highlights", "Select an herb, ore node, or treasure chest in the world to see its glow when the client exposes a nameplate. The Gathering page has separate glow toggles and appearance settings for each category. In Node Sounds, enable a soft ding for any category you want to hear." },
    { "Experience bar", "The bar shows your current and rested XP. You can show or hide XP per hour, time to level, estimated kills, and XP sources. The combat and quest totals count the current session. Pause it from the Experience page. Right-click the XP bar to reset the hourly rate, kills, quests, or all XP statistics. Resetting resumes tracking if the session was paused. General can reset Experience and Loot together." },
    { "Radial menus", "Create or select a wheel, choose a slot, and assign an action from the browser below it. Use Mini menu for panels such as Character or Guild. Choose icon to customize a slot. Click Keyboard / mouse binding to record the opener. Press it to open the wheel, click a slot to use it, or press it again or click elsewhere to dismiss." },
    { "Automatic containers", "Choose the types of containers the addon may open. It opens eligible items one at a time and waits while activities such as combat, an active cast or channel, or another loot window block it." },
    { "Hover tooltips", "Adjust standard Blizzard hover tooltips for units, items, spells, buffs, and UI controls. Use Follow the mouse cursor to move the main tooltip to your pointer and Tooltip scale to change its size. Item comparisons stay beside the main tooltip. The preview updates as you adjust the scale." },
    { "Macro Maker", "Create a preset on the Macro Maker page, then drag its icon onto your action bar. Food and drink presets look for usable recovery items, excluding recognized stat food. Leave automatic refresh enabled to update untouched presets when your bags change." },
}

function views.help()
    label("Run /eqol debug after a blocked action to see WoW’s report.")
    for _, topic in ipairs(helpTopics) do
        local heading = add(Q.Text(content, "GameFontNormalLarge"), 5)
        heading:SetText(topic[1])
        heading:SetTextColor(unpack(Q.Theme.accent))
        y = y + 23
        local body = add(Q.Text(content), 5)
        body:SetWidth(432)
        body:SetJustifyH("LEFT")
        body:SetWordWrap(true)
        body:SetText(topic[2])
        y = y + body:GetStringHeight() + 15
    end
end

render = function()
    if not window then return end
    for _, widget in ipairs(rows) do
        widget:Hide()
        widget:ClearAllPoints()
        widget:SetParent(nil)
    end
    rows, y = {}, 0
    for key, nav in pairs(navigation) do nav:SetActive(not setup and key == selected) end
    if setup then
        title:SetText("Set up " .. Q.AddonTitle)
        label("Choose the features to enable for this character.")
        for _, m in ipairs(Q.order) do
            local key = m.key
            check(m.label, choices[key], function(value) choices[key] = value end)
        end
        button("Save my choices", function()
            Q.character.enabled, Q.character.setup = choices, true
            setup = false
            Q.Apply()
            render()
        end)
    else
        title:SetText(navigation[selected]:GetText())
        views[selected]()
    end
    content:SetHeight(math.max(1, y + 10))
    window.scroll:SetVerticalScroll(0)
end

function Q.RefreshReloadNotice()
    if reloadNotice then reloadNotice:SetShown(Q.reloadRequired == true) end
end

function Q.OpenSettings(first)
    if not Q.character then return end
    if not window then
        window = Q.Panel("settings", 665, 660, 0)
        window:SetFrameStrata("DIALOG")
        Q.Surface(window)
        local sidebar = window:CreateTexture(nil, "BACKGROUND", nil, 1)
        sidebar:SetPoint("TOPLEFT", 1, -1)
        sidebar:SetPoint("BOTTOMLEFT", 1, 1)
        sidebar:SetWidth(165)
        sidebar:SetColorTexture(unpack(Q.Theme.inset))
        local brand = Q.Text(window, "GameFontHighlightLarge")
        brand:SetPoint("TOPLEFT", 17, -12)
        brand:SetJustifyH("LEFT")
        brand:SetText("Estabon's\nQuality of Life")
        brand:SetTextColor(unpack(Q.Theme.accent))
        title = Q.Text(window, "GameFontHighlightLarge")
        title:SetPoint("TOPLEFT", 180, -20)
        title:SetTextColor(unpack(Q.Theme.text))
        reloadNotice = Q.Text(window)
        reloadNotice:SetPoint("RIGHT", window, "TOPRIGHT", -53, -26)
        reloadNotice:SetText("Requires reload")
        reloadNotice:SetTextColor(1, .25, .25)
        Q.RefreshReloadNotice()
        local rule = window:CreateTexture(nil, "ARTWORK")
        rule:SetPoint("TOPLEFT", 180, -49)
        rule:SetPoint("TOPRIGHT", -16, -49)
        rule:SetHeight(1)
        rule:SetColorTexture(unpack(Q.Theme.border))
        local close = Q.Button(window, "×", 27, function() window:Hide() end)
        close:SetPoint("TOPRIGHT", -13, -13)
        local scroll = CreateFrame("ScrollFrame", nil, window, "UIPanelScrollFrameTemplate")
        scroll:SetPoint("TOPLEFT", 175, -61)
        scroll:SetPoint("BOTTOMRIGHT", -29, 14)
        window.scroll = scroll
        content = CreateFrame("Frame", nil, scroll)
        content:SetSize(455, 1)
        scroll:SetScrollChild(content)
        local tabs = { { key = "general", label = "General" }, { key = "quicksettings", label = "Quick Settings" } }
        for _, module in ipairs(Q.order) do tabs[#tabs + 1] = module end
        tabs[#tabs + 1] = { key = "help", label = "Help" }
        for index, item in ipairs(tabs) do
            local key = item.key
            local nav = Q.Button(window, item.label, 150, function()
                if setup then return end
                selected = key
                render()
            end)
            nav:SetPoint("TOPLEFT", 9, -57 - (index - 1) * 31)
            navigation[key] = nav
        end
        local reload = Q.Button(window, "Reload UI", 150, function() ReloadUI() end)
        reload:SetPoint("TOPLEFT", 9, -57 - #tabs * 31)

    end
    if first or not Q.character.setup then
        setup = true
        choices = choices or {}
    end
    render()
    window:Show()
end

SLASH_FOREVERQOL1 = "/eqol"
SLASH_FOREVERQOL2 = "/fqol"
SlashCmdList.FOREVERQOL = function(message)
    local command = strtrim(message or ""):lower()
    if command == "debug" then Q.ShowBlockedActions()
    elseif command == "containers debug" then Q.modules.containers:ShowDebug()
    else Q.OpenSettings() end
end
