local _, Q = ...
local question = 134400
local slots = {
    { "spell", "Spells" }, { "item", "Items" }, { "macro", "Macros" }, { "mount", "Mounts" },
    { "equipment", "Equipment sets" }, { "subradial", "Nested wheels" }, { "utility", "Utilities" },
    { "micro", "Mini menu" },
}

local function actions(kind, engine, wheelID)
    local results, seen = {}, {}
    local function push(name, icon, entry, key)
        if not name or (key and seen[key]) then return end
        if key then seen[key] = true end
        results[#results + 1] = { name = name, icon = icon or question, entry = entry }
    end
    if kind == "spell" and C_SpellBook and C_Spell and Enum and Enum.SpellBookSpellBank then
        for i = 1, C_SpellBook.GetNumSpellBookSkillLines() do
            local line = C_SpellBook.GetSpellBookSkillLineInfo(i)
            if line and not line.offSpecID then
                for offset = 1, line.numSpellBookItems do
                    local item = C_SpellBook.GetSpellBookItemInfo(line.itemIndexOffset + offset, Enum.SpellBookSpellBank.Player)
                    if item and item.spellID and not item.isPassive then
                        local info = C_Spell.GetSpellInfo(item.spellID)
                        if info then push(info.name, info.iconID, { kind = kind, id = item.spellID }, info.name) end
                    end
                end
            end
        end
    elseif kind == "item" then
        Q.BagItems(function(item)
            local id = item.itemID
            if id then
                local name, _, _, _, _, _, _, _, _, icon = Q.ItemInfo(id)
                push(name, icon, { kind = kind, id = id }, id)
            end
        end)
        for slot = 1, 19 do
            local id = GetInventoryItemID("player", slot)
            if id then
                local name, _, _, _, _, _, _, _, _, icon = Q.ItemInfo(id)
                push(name, icon, { kind = kind, id = id }, id)
            end
        end
    elseif kind == "macro" and GetNumMacros then
        local account, character = GetNumMacros()
        local function read(index)
            local name, icon, body = GetMacroInfo(index)
            push(name, icon, { kind = kind, name = name, text = body })
        end
        for i = 1, account or 0 do read(i) end
        for i = 1, character or 0 do read((MAX_ACCOUNT_MACROS or 120) + i) end
    elseif kind == "mount" and C_MountJournal and C_MountJournal.GetMountIDs then
        for _, id in ipairs(C_MountJournal.GetMountIDs()) do
            local name, _, icon, _, _, _, _, _, _, _, collected = C_MountJournal.GetMountInfoByID(id)
            if collected then push(name, icon, { kind = kind, id = id }) end
        end
    elseif kind == "equipment" and C_EquipmentSet and C_EquipmentSet.GetEquipmentSetIDs then
        for _, id in ipairs(C_EquipmentSet.GetEquipmentSetIDs()) do
            local name, icon = C_EquipmentSet.GetEquipmentSetInfo(id)
            push(name, icon, { kind = kind, id = id })
        end
    elseif kind == "subradial" then
        for _, id in ipairs(engine:GetRadialsByName()) do
            if id ~= wheelID then push(engine:GetRadial(id).name, 134419, { kind = kind, radial = id }) end
        end
    elseif kind == "utility" then
        push("Fishing mode", 136245, { kind = "fishing" })
        push("Professions", 4202228, { kind = "micromenu", panel = "professions" })
    elseif kind == "micro" then
        for key, panel in pairs(engine:MiniMenuPanels()) do
            if not panel.button or _G[panel.button] or (panel.alternate and _G[panel.alternate]) or panel.macrotext
                or panel.order and panel.order <= 11 then
                push(panel.label, panel.icon, { kind = "micromenu", panel = key })
            end
        end
    end
    table.sort(results, function(a, b) return a.name:lower() < b.name:lower() end)
    return results
end

local function iconLibrary()
    local icons, seen = {}, {}
    local function insert(icon)
        if (type(icon) == "number" or type(icon) == "string") and not seen[tostring(icon)] then
            seen[tostring(icon)] = true
            icons[#icons + 1] = icon
        end
    end
    for _, icon in ipairs({ 134400, 134414, 134419, 134918, 135966, 136245, 136243, 136241, 132272, 133784,
        134711, 134712, 134829, 135932, 136085, 136116, 136170, 4202228 }) do insert(icon) end
    local function collect(reader)
        if not reader then return end
        local list = {}
        local ok, returned = pcall(reader, list)
        if not ok then return end
        for _, icon in ipairs(type(returned) == "table" and returned or list) do insert(icon) end
    end
    collect(GetMacroIcons)
    collect(GetMacroItemIcons)
    collect(GetLooseMacroIcons)
    return icons
end

local function iconButton(parent, size)
    local button = CreateFrame("Button", nil, parent, "BackdropTemplate")
    button:SetSize(size, size)
    button:SetBackdrop({ edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
    button:SetBackdropBorderColor(.32, .39, .46, 1)
    local icon = button:CreateTexture(nil, "ARTWORK")
    icon:SetPoint("TOPLEFT", 2, -2)
    icon:SetPoint("BOTTOMRIGHT", -2, 2)
    icon:SetTexCoord(.07, .93, .07, .93)
    button.icon = icon
    button:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    return button
end

function Q.CreateRadialEditor(parent, engine, id, cfg, onDraftChange)
    local original = engine:GetRadial(id)
    local data = original
    if onDraftChange then
        data = { name = original.name, buttons = {} }
        for i, entry in ipairs(original.buttons) do
            local button = {}
            for key, value in pairs(entry) do button[key] = value end
            data.buttons[i] = button
        end
    end
    local frame = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    frame:SetSize(432, 498)
    Q.Surface(frame, Q.Theme.inset)
    local wheel = CreateFrame("Frame", nil, frame)
    wheel:SetSize(208, 208)
    wheel:SetPoint("TOPLEFT", 7, -6)
    local ring = wheel:CreateTexture(nil, "BACKGROUND")
    ring:SetPoint("CENTER")
    ring:SetTexture(Q.media .. "Radial\\Ring.tga")
    local center = Q.Text(wheel)
    center:SetPoint("CENTER")
    center:SetWidth(76)
    center:SetWordWrap(true)

    local selected = 1
    local mode, category, page = "actions", 1, 1
    local source, filtered, icons = {}, {}, nil
    local buttons, cells = {}, {}
    local redrawWheel, redrawGrid, loadSource

    local function editable()
        return not InCombatLockdown() and engine:GetRadial(id) == original
    end

    local function describe(entry)
        if not entry then return "Empty slot", question end
        local ok, resolved = pcall(engine.ResolveEntry, engine, entry)
        local art = ok and resolved and resolved.icon
        return (ok and resolved and resolved.name) or entry.name or entry.kind,
            entry.customIcon or (art and art.texture) or question, not entry.customIcon and art and art.atlas
    end

    local function pick(slot)
        selected = slot
        redrawWheel()
    end

    for i = 1, engine.MAX_BUTTONS do
        local slot = i
        local button = iconButton(wheel, 30)
        buttons[i] = button
        button:SetScript("OnClick", function() pick(slot) end)
        button:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            local name = describe(data.buttons[slot])
            GameTooltip:SetText(name)
            GameTooltip:Show()
        end)
        button:SetScript("OnLeave", function() GameTooltip:Hide() end)
    end

    local caption = Q.Text(frame, "GameFontNormal")
    caption:SetPoint("TOPLEFT", 222, -22)
    local currentIcon = iconButton(frame, 42)
    currentIcon:SetPoint("TOPLEFT", 224, -44)
    currentIcon:SetScript("OnClick", function()
        mode, page = "icons", 1
        loadSource()
    end)
    local current = Q.Text(frame)
    current:SetPoint("TOPLEFT", 274, -50)
    current:SetWidth(146)
    current:SetJustifyH("LEFT")
    local function changed()
        if onDraftChange then onDraftChange(data.buttons)
        else engine:RadialChanged(id) end
        redrawWheel()
    end

    local clearIcon = Q.Button(frame, "Use action icon", 185, function()
        if editable() and data.buttons[selected] then
            data.buttons[selected].customIcon = nil
            changed()
        end
    end)
    clearIcon:SetPoint("TOPLEFT", 224, -95)
    local remove = Q.Button(frame, "Remove slot", 185, function()
        if editable() and data.buttons[selected] then
            table.remove(data.buttons, selected)
            changed()
        end
    end)
    remove:SetPoint("TOPLEFT", 224, -124)
    local function move(delta)
        local list, destination = data.buttons, selected + delta
        if not editable() or not list[selected] or not list[destination] then return end
        list[selected], list[destination] = list[destination], list[selected]
        selected = destination
        changed()
    end
    local earlier = Q.Button(frame, "Move earlier", 91, function() move(-1) end)
    earlier:SetPoint("TOPLEFT", 224, -153)
    local later = Q.Button(frame, "Move later", 91, function() move(1) end)
    later:SetPoint("TOPLEFT", 318, -153)
    local addSlot = Q.Button(frame, "+ Add slot", 185, function()
        pick(math.min(#data.buttons + 1, engine.MAX_BUTTONS))
    end)
    addSlot:SetPoint("TOPLEFT", 224, -182)

    redrawWheel = function()
        local assigned = #data.buttons
        local capacity = math.min(assigned + 1, engine.MAX_BUTTONS)
        selected = math.min(selected, capacity)
        local count = math.max(1, assigned, selected)
        local radius = 71 * math.min(1.15, (cfg.scale or 1) ^ .5)
        ring:SetSize(radius * 2 + 27, radius * 2 + 27)
        ring:SetVertexColor(cfg.ringR, cfg.ringG, cfg.ringB, cfg.opacity)
        for i, button in ipairs(buttons) do
            button:SetShown(i <= count)
            if i <= count then
                local angle = math.pi / 2 - (i - 1) * 2 * math.pi / count
                local _, texture, atlas = describe(data.buttons[i])
                if atlas then button.icon:SetAtlas(atlas) else button.icon:SetTexture(texture) end
                button.icon:SetAlpha(data.buttons[i] and cfg.opacity or .35)
                button:ClearAllPoints()
                button:SetPoint("CENTER", wheel, "CENTER", math.cos(angle) * radius, math.sin(angle) * radius)
                if i == selected then button:SetBackdropBorderColor(unpack(Q.Theme.accent))
                else button:SetBackdropBorderColor(.32, .39, .46, 1) end
            end
        end
        local entry = data.buttons[selected]
        local name, texture, atlas = describe(entry)
        if atlas then currentIcon.icon:SetAtlas(atlas) else currentIcon.icon:SetTexture(texture) end
        caption:SetText(entry and ("Slot " .. selected) or "Add a slot")
        current:SetText(name)
        center:SetText(data.name)
        clearIcon:SetEnabled(entry and entry.customIcon ~= nil or false)
        remove:SetEnabled(entry ~= nil)
        earlier:SetEnabled(entry ~= nil and selected > 1)
        later:SetEnabled(entry ~= nil and selected < #data.buttons)
        addSlot:SetEnabled(#data.buttons < engine.MAX_BUTTONS)
    end

    local categoryButton = Q.Button(frame, "", 146, function(self)
        mode = "actions"
        category, page = category % #slots + 1, 1
        loadSource()
    end)
    categoryButton:SetPoint("TOPLEFT", 7, -220)
    local modeButton = Q.Button(frame, "Choose icon", 111, function()
        mode, page = mode == "actions" and "icons" or "actions", 1
        loadSource()
    end)
    modeButton:SetPoint("LEFT", categoryButton, "RIGHT", 5, 0)
    local search = CreateFrame("EditBox", nil, frame, "InputBoxTemplate")
    search:SetAutoFocus(false)
    search:SetSize(146, 24)
    search:SetPoint("LEFT", modeButton, "RIGHT", 13, 0)
    search:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    local showMini = Q.Button(frame, "Mini menu", 90, function()
        mode, category, page = "actions", #slots, 1
        loadSource()
    end)
    showMini:SetPoint("TOPRIGHT", -8, -247)
    local hint = Q.Text(frame)
    hint:SetPoint("TOPLEFT", 9, -251)
    local prev = Q.Button(frame, "Previous", 90, function() page = page - 1 redrawGrid() end)
    prev:SetPoint("BOTTOMLEFT", 8, 10)
    local nextPage = Q.Button(frame, "Next", 90, function() page = page + 1 redrawGrid() end)
    nextPage:SetPoint("BOTTOMRIGHT", -8, 10)
    local pageText = Q.Text(frame)
    pageText:SetPoint("BOTTOM", 0, 16)
    local empty = Q.Text(frame)
    empty:SetPoint("TOP", 0, -321)
    local pageSize = 40

    for i = 1, pageSize do
        local button = iconButton(frame, 36)
        cells[i] = button
        button:SetPoint("TOPLEFT", 9 + ((i - 1) % 10) * 42, -271 - math.floor((i - 1) / 10) * 43)
        button:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(self.result.name)
            GameTooltip:Show()
        end)
        button:SetScript("OnLeave", function() GameTooltip:Hide() end)
        button:SetScript("OnClick", function(self)
            if not editable() then return end
            local result, currentEntry = self.result, data.buttons[selected]
            if mode == "icons" then
                if currentEntry then currentEntry.customIcon = result.icon end
            else
                local entry = {}
                for key, value in pairs(result.entry) do entry[key] = value end
                entry.customIcon = currentEntry and currentEntry.customIcon
                data.buttons[selected] = entry
            end
            changed()
        end)
    end

    redrawGrid = function()
        local pages = math.max(1, math.ceil(#filtered / pageSize))
        page = math.max(1, math.min(page, pages))
        prev:SetEnabled(page > 1)
        nextPage:SetEnabled(page < pages)
        pageText:SetText(("%d / %d"):format(page, pages))
        for i, cell in ipairs(cells) do
            cell.result = filtered[(page - 1) * pageSize + i]
            if cell.result then cell.icon:SetTexture(cell.result.icon) end
            cell:SetShown(cell.result ~= nil)
        end
        empty:SetShown(#filtered == 0)
        empty:SetText("No matches")
    end

    local function filter()
        local query = (search:GetText() or ""):lower()
        filtered = {}
        for _, result in ipairs(source) do
            if result.name:lower():find(query, 1, true) then filtered[#filtered + 1] = result end
        end
        local icon = tonumber(query)
        if mode == "icons" and icon and #filtered == 0 and icon > 0 then
            filtered[1] = { icon = icon, name = "Icon " .. query }
        end
        redrawGrid()
    end

    loadSource = function()
        if mode == "icons" then
            if not icons then
                icons = {}
                for _, texture in ipairs(iconLibrary()) do
                    icons[#icons + 1] = { icon = texture, name = tostring(texture):match("[^\\]+$") or tostring(texture) }
                end
            end
            source = icons
        else
            source = actions(slots[category][1], engine, id)
        end
        categoryButton:SetText(slots[category][2] .. "  ›")
        modeButton:SetText(mode == "icons" and "Choose action" or "Choose icon")
        hint:SetText(mode == "icons" and "Choose an icon. Filter by name or ID."
            or "Choose an action for the selected slot.")
        search:SetText("")
        filter()
    end

    search:SetScript("OnTextChanged", function() page = 1 filter() end)
    frame.RefreshWheel = redrawWheel
    redrawWheel()
    loadSource()
    return frame
end
