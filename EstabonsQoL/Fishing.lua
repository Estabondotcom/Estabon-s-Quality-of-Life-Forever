local _, Q = ...
local F = {}
Q.Register("fishing", "Fishing", { width = 300, height = 96, showButton = true, buttonSize = 34, toggleKey = "", actionKey = "", controllerActionKey = "", lureOrder = "6533,6532,7307,6811,6530,6529",
    excluded = "", sound = "SFX" }, F)

local soundKeys = { "SFX", "Ambience", "Music", "Dialog", "ErrorSpeech" }
local function restoreAudio()
    local saved = Q.character.fishingAudio
    if not saved then return end
    for cvar, value in pairs(saved) do pcall(SetCVar, cvar, value) end
    Q.character.fishingAudio = nil
end

local function isolateAudio(channel)
    local saved = {}
    Q.character.fishingAudio = saved
    for _, key in ipairs(soundKeys) do
        local cvar = "Sound_Enable" .. key
        local value = GetCVar(cvar)
        if value ~= nil then
            saved[cvar] = value
            pcall(SetCVar, cvar, key == channel and "1" or "0")
        end
    end
    local master = GetCVar("Sound_EnableAllSound")
    if master ~= nil then
        saved.Sound_EnableAllSound = master
        pcall(SetCVar, "Sound_EnableAllSound", "1")
    end
end

local function fishingSpell()
    return (C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(7620))
        or (GetSpellInfo and GetSpellInfo(7620))
end

function F:IsFishingChannel(channelName)
    return channelName ~= nil and channelName == fishingSpell()
end

local function interactKeys()
    local keys = { GetBindingKey("INTERACTTARGET") }
    if InputUtil and InputUtil.IsGamepadUIEnabled and InputUtil.IsGamepadUIEnabled() then
        local gamepad = { pcall(GetBindingKey, "INTERACTTARGET", 1) }
        if gamepad[1] then
            for i = 2, #gamepad do
                local key, present = gamepad[i], false
                for _, existing in ipairs(keys) do if existing == key then present = true break end end
                if not present then keys[#keys + 1] = key end
            end
        end
    end
    return keys
end

local function controllerKey(key)
    return key:match("^PAD") or key:match("%-PAD")
end

local function actionKeys(config)
    local keys, custom = {}, {}
    if config.actionKey ~= "" then
        keys[#keys + 1], custom[config.actionKey] = config.actionKey, true
    end
    if config.controllerActionKey ~= "" then
        keys[#keys + 1], custom[config.controllerActionKey] = config.controllerActionKey, true
    end
    for _, key in ipairs(interactKeys()) do
        if not custom[key] and ((controllerKey(key) and config.controllerActionKey == "")
            or (not controllerKey(key) and config.actionKey == "")) then
            keys[#keys + 1] = key
        end
    end
    return keys, custom
end

local function makeOwner()
    local owner = CreateFrame("Frame", nil, UIParent, "SecureHandlerStateTemplate")
    owner:SetAttribute("_onstate-combat", [[ if newstate == "combat" then self:ClearBindings() end ]])
    RegisterStateDriver(owner, "combat", "[combat] combat; safe")
    return owner
end

local function equippedItem(slot)
    local link = GetInventoryItemLink and GetInventoryItemLink("player", slot)
    return link or GetInventoryItemID("player", slot) or false
end

local function equip(item, slot)
    local action = C_Item and C_Item.EquipItemByName or EquipItemByName
    if not action or GetCursorInfo() then return false end
    local ok, result = pcall(action, item, slot)
    return ok and result ~= false
end

local function itemID(item)
    if type(item) == "number" then return item end
    if type(item) == "string" then return tonumber(item:match("item:(%d+)")) end
end

local function available(id)
    return C_Item and C_Item.GetItemCount and C_Item.GetItemCount(id) > 0
end

local function applyGear(character)
    local targets, saved = {}, {}
    local configured = character.fishingSlots or {}
    for slot, id in (character.fishingLoadout or ""):gmatch("(%d+)%s*=%s*(%d+)") do
        slot, id = tonumber(slot), tonumber(id)
        if slot >= 1 and slot <= 19 then targets[slot] = id end
    end
    if configured.pole then targets[16] = configured.pole end
    local pole = targets[16]
    if pole and GetInventoryItemID("player", 16) ~= itemID(pole) and not available(itemID(pole)) then
        return nil, "Your saved fishing pole is not in your bags."
    end

    -- Take the snapshot before equipping a two-handed pole can displace the off-hand.
    for slot, item in pairs(targets) do
        local id = itemID(item)
        if id and available(id) and GetInventoryItemID("player", slot) ~= id then
            saved[slot] = equippedItem(slot)
            if slot == 16 then saved[17] = equippedItem(17) end
        else
            targets[slot] = nil
        end
    end
    for slot, key in pairs({ [16] = "main", [17] = "off" }) do
        local item = configured[key]
        if item and (available(itemID(item)) or GetInventoryItemID("player", slot) == itemID(item)) then
            saved[slot] = item
        elseif item then
            Q.Notify("your saved " .. (slot == 16 and "main-hand" or "off-hand") .. " is not available. Restoring your previous gear instead.")
        end
    end
    character.fishingGear = saved

    for slot = 1, 19 do
        local item = targets[slot]
        if item and not equip(type(item) == "number" and ("item:" .. item) or item, slot) then
            return nil, "Could not equip your fishing gear. Check your cursor and bag space."
        end
    end
    return true
end

local function restoreGear(saved)
    if not saved then return true end
    local complete = true
    for slot = 1, 19 do
        local item = saved[slot]
        if item and equippedItem(slot) ~= item and GetInventoryItemID("player", slot) ~= itemID(item) then
            equip(item, slot)
            -- A delayed main-hand swap can change the off-hand. Wait before restoring it.
            if GetInventoryItemID("player", slot) ~= itemID(item) then return false end
        elseif item == false and GetInventoryItemID("player", slot) then
            complete = false
            if not GetCursorInfo() then
                for bag = 0, NUM_BAG_SLOTS or 4 do
                    local free, family = C_Container.GetContainerNumFreeSlots(bag)
                    if free and free > 0 and (family or 0) == 0 then
                        PickupInventoryItem(slot)
                        if bag == 0 then PutItemInBackpack()
                        else PutItemInBag(C_Container.ContainerIDToInventoryID(bag)) end
                        if GetCursorInfo() then ClearCursor() end
                        break
                    end
                end
            end
        end
    end
    return complete
end

local function hasActiveLure()
    if not GetWeaponEnchantInfo then return true end
    local active, remaining = GetWeaponEnchantInfo()
    if issecretvalue and issecretvalue(active) then return true end
    if not active then return false end
    if issecretvalue and issecretvalue(remaining) then return true end
    return type(remaining) ~= "number" or remaining > 0
end

local function bonusText(base, bonus, rod, lure, food, gear)
    local text = ("Skill %s  •  Rod +%d  •  Lure +%d\nFood +%d  •  Gear +%d"):format(base or "—", rod, lure, food, gear)
    local remaining = bonus and (bonus - rod - lure - food - gear)
    if remaining and remaining ~= 0 then text = text .. ("  •  Unattributed %+d"):format(remaining) end
    return text
end

local lureBonus = { [6529] = 25, [6530] = 50, [6532] = 75, [6533] = 100, [6811] = 50, [7307] = 75 }

function F:Update()
    if not self.active or InCombatLockdown() then return end
    if self.poleDeadline then
        if GetInventoryItemID("player", 16) == self.expectedPole then
            self.poleDeadline = nil
        elseif GetTime() >= self.poleDeadline then
            Q.Notify("your saved fishing pole did not equip. Check that you can equip it and have room for your weapons.")
            self:Stop()
            return
        end
    end
    local keys, custom = actionKeys(Q.Config("fishing"))
    local labels = {}
    for i, key in ipairs(keys) do labels[i] = GetBindingText(key, "KEY_") or key end
    local base, bonus = Q.ReadFishingSkill()
    local minimum, reliable = Q.ReadFishingArea()
    local effective = base and bonus and ("%d effective (%d + %d)"):format(base + bonus, base, bonus)
        or base and ("%d base  •  bonus unavailable"):format(base) or "Fishing skill unavailable"
    local area = minimum and ("%d minimum  •  %d no-escape (guide)"):format(minimum, reliable)
        or "Area skill requirement unavailable"
    local now, lureActive = GetTime(), hasActiveLure()
    if not lureActive then self.appliedLure = nil end
    if self.attempt and lureActive then
        self.appliedLure = self.attempt.id
        self.bonusReadAt = nil
    end
    if self.lastLureActive ~= lureActive or not self.bonusReadAt or now >= self.bonusReadAt + 2 then
        self.bonusReadAt, self.lastLureActive = now, lureActive
        self.bonusSources = { Q.ReadFishingBonusSources(lureActive, lureBonus[tonumber(self.appliedLure)]) }
    end
    local text = effective .. "\n" .. bonusText(base, bonus, unpack(self.bonusSources)) .. "\n" .. area
    if self.lastHUD ~= text then
        self.lastHUD = text
        self.text:SetText(text)
        self:SizeBox(self.frame, Q.Config("fishing"))
    end
    local binding = #labels > 0 and table.concat(labels, " / ") or "Bind Interact"
    if self.lastBinding ~= binding then
        self.lastBinding = binding
        self.bindingText:SetText("|cff5cdec7" .. binding .. "|r   Apply Lure / Cast / Catch")
    end
    local action, payload
    if self.attempt then
        if lureActive then
            self.failed[self.attempt.id] = nil
            self.attempt = nil
        elseif now >= self.attempt.time + 5 then
            self.failed[self.attempt.id] = now + 20
            self.attempt = nil
        end
    end
    local target = UnitExists("softinteract") or (UnitIsGameObject and UnitIsGameObject("softinteract"))
    local targetInRange = target and UnitIsInInteractRange and UnitIsInInteractRange("softinteract") == true
    if not self.poleDeadline and not self.attempt and not UnitChannelInfo("player") and not UnitCastingInfo("player") and now > (self.hold or 0)
        and not targetInRange and not (LootFrame and LootFrame:IsShown()) then
        local cfg = Q.Config("fishing")
        local equipped = GetInventoryItemID("player", 16)
        local _, _, _, _, _, _, _, _, _, _, _, itemClass, itemSubclass = Q.ItemInfo(equipped)
        local isPole = itemClass == 2 and itemSubclass == 20
        if isPole and not lureActive then
            local excluded = {}
            for id in cfg.excluded:gmatch("%d+") do excluded[id] = true end
            for id in cfg.lureOrder:gmatch("%d+") do
                if not excluded[id] and now >= (self.failed[id] or 0) and C_Item.GetItemCount(tonumber(id)) > 0 then
                    action, payload = "macro", "/use item:" .. id .. "\n/use 16"
                    self.lure = id
                    break
                end
            end
        end
        if not action then action, payload = "spell", fishingSpell() end
    end
    local actionKeys = {}
    for _, key in ipairs(keys) do actionKeys[#actionKeys + 1] = (custom[key] and "*" or "") .. key end
    local signature = (action or "") .. "|" .. (payload or "") .. "|" .. table.concat(actionKeys, ",")
    if self.signature == signature then return end
    self.signature = signature
    ClearOverrideBindings(self.owner)
    if action and payload then
        self.action:SetAttribute("type", action)
        self.action:SetAttribute(action == "spell" and "spell" or "macrotext", payload)
        self.action:RegisterForClicks(GetCVarBool("ActionButtonUseKeyDown") and "AnyDown" or "AnyUp")
        for _, key in ipairs(keys) do
            SetOverrideBindingClick(self.owner, true, key, self.action:GetName())
        end
    else
        for _, key in ipairs(keys) do
            if custom[key] then SetOverrideBinding(self.owner, true, key, "INTERACTTARGET") end
        end
    end
end

function F:RestoreGear()
    if self.active or not Q.character.fishingGear or InCombatLockdown() then return end
    if restoreGear(Q.character.fishingGear) then Q.character.fishingGear = nil end
end

function F:RefreshButtonVisibility(enabled)
    if self.fishButton then
        self.fishButton:SetShown(enabled and Q.Config("fishing").showButton)
    end
end

function F:UpdateButton()
    local button = self.fishButton
    if not button then return end
    local positive = self.active == true
    button.icon:SetAlpha(positive and 1 or .7)
end

local function createFishButton(module)
    local button = CreateFrame("Button", nil, UIParent)
    button:SetClampedToScreen(true)
    button:SetMovable(true)
    button:RegisterForClicks("LeftButtonUp")
    button:RegisterForDrag("RightButton")
    button:SetScript("OnDragStart", function(self) self:StartMoving() end)
    button:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local x, y = self:GetCenter()
        local centerX, centerY = UIParent:GetCenter()
        local c = Q.Config("fishing")
        c.buttonX, c.buttonY = x - centerX, y - centerY
        self:ClearAllPoints()
        self:SetPoint("CENTER", UIParent, "CENTER", c.buttonX, c.buttonY)
    end)
    button.icon = button:CreateTexture(nil, "ARTWORK")
    button.icon:SetAllPoints(button)
    button.icon:SetTexture(Q.media .. "FishingToggle.tga")
    button:SetScript("OnClick", function() module:Toggle() end)
    button:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(module.active and "Fishing mode is on" or "Fishing mode is off")
        GameTooltip:AddLine("Left-click to toggle. Right-drag to move.", 1, 1, 1)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return button
end

function F:Stop()
    if not self.active then return end
    self.active, self.poleDeadline = nil, nil
    self:UpdateButton()
    restoreAudio()
    self.frame:Hide()
    if self.timer then self.timer:Cancel() self.timer = nil end
    if InCombatLockdown() then return end
    ClearOverrideBindings(self.owner)
    self.signature = nil
    self:RestoreGear()
    if Q.Enabled("containers") then Q.modules.containers:Next() end
end

function F:Toggle()
    if not Q.Enabled("fishing") or InCombatLockdown() or not self.frame then return end
    if self.active then self:Stop() return end
    self:RestoreGear()
    if Q.character.fishingGear then
        Q.Notify("finish restoring your previous gear before entering fishing mode.")
        return
    end
    local cfg = Q.Config("fishing")
    self.active, self.failed, self.attempt, self.hold = true, {}, nil, 0
    self.bonusReadAt, self.appliedLure = nil, nil
    local ready, reason = applyGear(Q.character)
    if not ready then
        self.active = nil
        self:RestoreGear()
        Q.Notify(reason)
        return
    end
    local savedPole = Q.character.fishingSlots and Q.character.fishingSlots.pole
    self.expectedPole = itemID(savedPole)
    self.poleDeadline = self.expectedPole and GetTime() + 3 or nil
    isolateAudio(cfg.sound)
    self.sound = cfg.sound
    self.frame:Show()
    self:UpdateButton()
    self:Update()
    self.timer = C_Timer.NewTicker(.2, function() self:Update() end)
end

function F:BuildBox(frame)
    Q.Surface(frame)
    local header = frame:CreateTexture(nil, "BACKGROUND", nil, 2)
    header:SetPoint("TOPLEFT", 1, -1)
    header:SetPoint("TOPRIGHT", -1, -1)
    header:SetHeight(29)
    header:SetColorTexture(.06, .16, .18, .84)
    local icon = frame:CreateTexture(nil, "ARTWORK")
    icon:SetTexture(Q.media .. "FishingToggle.tga")
    icon:SetSize(17, 17)
    icon:SetPoint("TOPLEFT", 11, -7)
    local heading = Q.Text(frame)
    heading:SetPoint("LEFT", icon, "RIGHT", 7, 0)
    heading:SetText("Fishing mode")
    heading:SetTextColor(unpack(Q.Theme.accent))
    frame.fishingText = Q.Text(frame)
    frame.fishingText:SetPoint("TOPLEFT", 12, -36)
    frame.fishingText:SetPoint("TOPRIGHT", -12, -36)
    frame.fishingText:SetJustifyH("LEFT")
    frame.fishingBinding = Q.Text(frame)
    frame.fishingBinding:SetPoint("BOTTOMLEFT", 12, 8)
    frame.fishingBinding:SetPoint("BOTTOMRIGHT", -12, 8)
    frame.fishingBinding:SetJustifyH("LEFT")
    local rule = frame:CreateTexture(nil, "ARTWORK")
    rule:SetPoint("BOTTOMLEFT", frame.fishingBinding, "TOPLEFT", 0, 4)
    rule:SetPoint("BOTTOMRIGHT", frame.fishingBinding, "TOPRIGHT", 0, 4)
    rule:SetHeight(1)
    rule:SetColorTexture(unpack(Q.Theme.border))
end

function F:SizeBox(frame, cfg)
    frame:SetWidth(math.max(210, cfg.width))
    local bodyHeight = frame.fishingText:GetStringHeight()
    frame:SetHeight(math.max(cfg.height, 58 + math.max(bodyHeight, ((cfg.fontSize or 13) + 2) * 4)))
end

function F:StyleBox(frame, cfg)
    Q.Font(frame.fishingText, cfg)
    local path = GameFontHighlight:GetFont()
    frame.fishingBinding:SetFont(cfg.font or path, math.min(cfg.fontSize or 13, 15), "")
    frame.fishingBinding:SetTextColor(unpack(Q.Theme.muted))
    self:SizeBox(frame, cfg)
end

function F:PreviewBox(frame, cfg)
    frame:SetAlpha(cfg.opacity or 1)
    Q.Background(frame, cfg)
    frame.fishingText:SetText("425 effective (300 + 125)\n" .. bonusText(300, 125, 20, 75, 10, 20)
        .. "\n330 minimum  •  425 no-escape (guide)")
    frame.fishingBinding:SetText("|cff5cdec7F|r   Apply Lure / Cast / Catch")
    self:StyleBox(frame, cfg)
end

function F:Apply(enabled)
    if not self.initialized then
        restoreAudio()
        self.initialized = true
        local driver = CreateFrame("Frame")
        Q.Listen(driver, "PLAYER_REGEN_ENABLED", "PLAYER_LOGOUT", "BAG_UPDATE_DELAYED", "PLAYER_EQUIPMENT_CHANGED")
        driver:SetScript("OnEvent", function(_, event)
            if event == "PLAYER_LOGOUT" then restoreAudio() return end
            if not self.active and Q.character.fishingGear and not self.restorePending then
                self.restorePending = true
                C_Timer.After(.2, function() self.restorePending = nil self:RestoreGear() end)
            end
            if event == "PLAYER_REGEN_ENABLED" then
                self.signature = nil
                self:Apply(Q.Enabled("fishing"))
            end
        end)
        self:RestoreGear()
    end
    local cfg = Q.Config("fishing")
    if controllerKey(cfg.actionKey) then
        if cfg.controllerActionKey == "" then cfg.controllerActionKey = cfg.actionKey end
        cfg.actionKey = ""
    end
    if not self.frame and not enabled then return end
    if InCombatLockdown() then
        if not enabled then
            self:Stop()
            if self.fishButton then self.fishButton:Hide() end
        end
        return
    end
    if not self.frame then
        self.frame = Q.Panel("fishing", 300, 96, 210)
        self.fishButton = createFishButton(self)
        self:BuildBox(self.frame)
        self.text, self.bindingText = self.frame.fishingText, self.frame.fishingBinding
        self.owner, self.toggleOwner = makeOwner(), makeOwner()
        self.action = CreateFrame("Button", "ForeverQoLFishingAction", UIParent, "SecureActionButtonTemplate")
        self.action:SetScript("PostClick", function(button)
            local now = GetTime()
            if button:GetAttribute("type") == "macro" then self.attempt = { id = self.lure, time = now } end
            self.hold = now + (self.attempt and 4 or .7)
            self:Update()
        end)
        self.toggle = CreateFrame("Button", "ForeverQoLFishingToggle", UIParent)
        self.toggle:SetScript("OnClick", function() self:Toggle() end)
    end
    Q.Style(self.frame, "fishing", 300, 96, 210)
    self:StyleBox(self.frame, cfg)
    self.fishButton:SetSize(cfg.buttonSize, cfg.buttonSize)
    self.fishButton:ClearAllPoints()
    self.fishButton:SetPoint("CENTER", UIParent, "CENTER", cfg.buttonX or 190, cfg.buttonY or 120)
    self:RefreshButtonVisibility(enabled)
    self:UpdateButton()
    ClearOverrideBindings(self.toggleOwner)
    if enabled and cfg.toggleKey ~= "" then
        SetOverrideBindingClick(self.toggleOwner, false, cfg.toggleKey, self.toggle:GetName())
    elseif not enabled then self:Stop() end
    if self.active and enabled then
        if self.sound ~= cfg.sound then restoreAudio() isolateAudio(cfg.sound) end
        self.sound = cfg.sound
        self:Update()
    end
end
