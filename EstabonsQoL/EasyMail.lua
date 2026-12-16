local _, Q = ...
local M = { postageByStackCount = {} }
Q.Register("mail", "Easy Mail", {}, M)

-- Trade Goods subclasses used for the core materials of each profession.
M.roles = {
    { "blacksmith", "Blacksmith", { [4] = true, [7] = true, [10] = true } },
    { "engineer", "Engineer", { [1] = true, [4] = true, [5] = true, [7] = true, [10] = true } },
    { "alchemist", "Alchemist", { [9] = true, [10] = true } },
    { "tailor", "Tailor", { [5] = true, [10] = true } },
    { "enchanter", "Enchanter", { [10] = true, [12] = true } },
    { "leatherworker", "Leatherworker", { [6] = true, [10] = true } },
    { "bank", "Bank" },
}

-- Common reagents whose item category does not identify their crafting use.
local extraMaterials = {
    alchemist = { [6358] = true, [6359] = true, [13422] = true, [3371] = true, [3372] = true, [8925] = true, [18256] = true },
    tailor = { [2320] = true, [2321] = true, [4291] = true, [8343] = true, [14341] = true },
    leatherworker = { [2320] = true, [2321] = true, [4291] = true, [8343] = true, [14341] = true, [4289] = true },
}

-- Raw catches that can be classified as food, reagents, or miscellaneous items.
local rawFish = {
    [4603] = true, [4655] = true, [5503] = true, [5504] = true,
    [6289] = true, [6291] = true, [6303] = true, [6308] = true, [6317] = true,
    [6358] = true, [6359] = true, [6361] = true, [6362] = true, [6522] = true,
    [6643] = true, [6644] = true, [6645] = true, [6646] = true, [6647] = true,
    [7974] = true, [8365] = true, [8366] = true, [8959] = true,
    [13422] = true, [13754] = true, [13755] = true, [13756] = true, [13757] = true,
    [13758] = true, [13759] = true, [13760] = true, [13881] = true, [13888] = true,
    [13889] = true, [13890] = true, [13891] = true, [13893] = true,
    [21071] = true, [21153] = true, [21162] = true, [21243] = true,
}

local function trophyCatch(id)
    return id == 6292 or id == 6294 or id == 6295 or (id >= 6309 and id <= 6311)
        or id == 6363 or id == 6364 or (id >= 13876 and id <= 13880)
        or (id >= 13882 and id <= 13887) or (id >= 13901 and id <= 13917)
end

local fishWords = { "fish", "lobster", "salmon", "trout", "snapper", "mackerel", "albacore", "halibut",
    "yellowtail", "redgill", "squid", "clam", "crab", "eel", "bass", "cod", "loch frenzy" }

local function namedFish(name)
    for _, word in ipairs(fishWords) do
        if name:find(word, 1, true) then return true end
    end
    return false
end

local function roster()
    ForeverQoLDB.mailCharacters = ForeverQoLDB.mailCharacters or {}
    return ForeverQoLDB.mailCharacters
end

local function isForever()
    return WOW_PROJECT_ID == (WOW_PROJECT_CLASSIC_FOREVER or 18)
end

local function playerMailName()
    if not isForever() then return Q.characterName end
    if not UnitFullName then return end
    local name, surname = UnitFullName("player")
    if name and surname and surname ~= "" then return name .. " " .. surname end
    return name
end

local function characterKey()
    local name = playerMailName()
    if name then return name .. "-" .. GetRealmName() end
end

local function verified(character)
    return character and (not isForever() or character.verifiedFullName)
end

local function assigned(character)
    return character and next(character.roles) ~= nil
end

function M:Characters(recipientsOnly)
    local list = {}
    for key, character in pairs(roster()) do
        if verified(character) and (not recipientsOnly
            or (key ~= characterKey() and character.realm == GetRealmName() and assigned(character))) then
            list[#list + 1] = character
        end
    end
    table.sort(list, function(a, b) return a.key < b.key end)
    return list
end

function M:RoleLabel(character)
    local names = {}
    for _, role in ipairs(self.roles) do
        if character.roles[role[1]] then names[#names + 1] = role[2] end
    end
    return #names > 0 and table.concat(names, ", ") or "No assignments"
end

function M:ToggleRole(character, key)
    if character.roles[key] then
        character.roles[key] = nil
    else
        local count = 0
        for _, role in ipairs(self.roles) do
            if role[3] and character.roles[role[1]] then count = count + 1 end
        end
        if key ~= "bank" and count >= 2 then
            Q.Notify("Choose up to two professions per character.")
            return
        end
        character.roles[key] = true
    end
    self:UpdateMailbox()
end

local function mailLimit()
    return ATTACHMENTS_MAX_SEND or 12
end

local function eligible(info, character, bag, slot)
    if not info or not info.itemID or info.isLocked or info.isBound then return false end
    local lookup = C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant
    local class, subclass, equipSlot
    if lookup then
        local _, _, _, slotType, _, itemClass, itemSubclass = lookup(info.itemID)
        class, subclass, equipSlot = itemClass, itemSubclass, slotType
    end
    if not class then class, subclass = select(12, Q.ItemInfo(info.itemID)) end
    if not class or class == 12 then return false end
    local quest = C_Container.GetContainerItemQuestInfo and C_Container.GetContainerItemQuestInfo(bag, slot)
    if quest and (quest.isQuestItem or (quest.questID or 0) > 0) then return false end
    if character.roles.bank then
        if trophyCatch(info.itemID) then return false end
        local name, _, itemQuality, _, _, _, _, _, itemEquipSlot, _, _, _, _, _, _, _, craftingReagent = Q.ItemInfo(info.itemID)
        name = (name or info.itemName or ""):lower()
        equipSlot = equipSlot or itemEquipSlot
        local fish = rawFish[info.itemID] or namedFish(name)
        if fish and (equipSlot == "INVTYPE_HOLDABLE" or name:match("^%d+%s+pound%s")) then return false end
        if class == 2 or class == 4 then
            local quality = info.quality or itemQuality
            return (quality or 0) >= 2
        end
        if rawFish[info.itemID] or (fish and (name:match("^raw%s") or name:match("^large raw%s"))) then return true end
        if class == 3 or (class == 7 and subclass ~= 2 and subclass ~= 3) then return true end
        if craftingReagent == true then return true end
        for _, materials in pairs(extraMaterials) do
            if materials[info.itemID] then return true end
        end
        return false
    end
    for _, role in ipairs(M.roles) do
        local key, subclasses = role[1], role[3]
        local extras = extraMaterials[key]
        if subclasses and character.roles[key] and (class == 7 and subclasses[subclass]
            or class == 3 and (key == "blacksmith" or key == "engineer") or extras and extras[info.itemID]) then
            return true
        end
    end
    return false
end

function M:Collect(character)
    local stacks = {}
    if not character then return stacks end
    local function add(info, bag, slot)
        if eligible(info, character, bag, slot) then
            stacks[#stacks + 1] = { bag = bag, slot = slot, id = info.itemID,
                link = info.hyperlink, count = info.stackCount or 1,
                name = info.itemName, icon = info.iconFileID, quality = info.quality }
        end
    end
    Q.BagItems(add)
    local reagentBag = Enum and Enum.BagIndex and Enum.BagIndex.ReagentBag
    if reagentBag and reagentBag > (NUM_BAG_SLOTS or 4) then
        for slot = 1, (C_Container.GetContainerNumSlots(reagentBag) or 0) do
            add(C_Container.GetContainerItemInfo(reagentBag, slot), reagentBag, slot)
        end
    end
    return stacks
end

function M:EstimatePostage(count)
    local total = 0
    while count > 0 do
        local batch = math.min(count, mailLimit())
        total = total + (self.postageByStackCount[batch] or 30 * batch)
        count = count - batch
    end
    return total
end

local function composerOpen()
    return MailFrame and MailFrame:IsShown() and SendMailFrame and SendMailFrame:IsShown()
end

local function blankComposer()
    for i = 1, mailLimit() do
        if GetSendMailItem(i) then return false end
    end
    return (not SendMailNameEditBox or SendMailNameEditBox:GetText() == "")
        and (not SendMailSubjectEditBox or SendMailSubjectEditBox:GetText() == "")
        and (not SendMailBodyEditBox or SendMailBodyEditBox:GetText() == "")
        and (not GetSendMailMoney or GetSendMailMoney() == 0)
        and (not GetSendMailCOD or GetSendMailCOD() == 0)
end

function M:Finish(message)
    self.job = nil
    self:UpdateMailbox()
    if message then Q.Notify(message) end
end

function M:SendBatch(job)
    if self.job ~= job then return end
    local recipient = roster()[job.key]
    if not composerOpen() or InCombatLockdown() or not assigned(recipient)
        or not verified(recipient) or recipient.realm ~= GetRealmName() or job.key == characterKey()
        or not blankComposer() or GetCursorInfo() then
        self:Finish("Easy Mail stopped. Open Send Mail and clear the draft and cursor before retrying.")
        return
    end
    local attached, slots = 0, mailLimit()
    while job.next <= #job.stacks and attached < slots do
        local item = job.stacks[job.next]
        job.next = job.next + 1
        local info = C_Container.GetContainerItemInfo(item.bag, item.slot)
        if eligible(info, recipient, item.bag, item.slot) and info.itemID == item.id
            and info.hyperlink == item.link and (info.stackCount or 1) == item.count then
            C_Container.PickupContainerItem(item.bag, item.slot)
            if GetCursorInfo() == "item" then
                ClickSendMailItemButton(attached + 1)
                if GetCursorInfo() then ClearCursor() end
                local name, id, _, count = GetSendMailItem(attached + 1)
                if name and (id ~= item.id or count ~= item.count) then
                    ClickSendMailItemButton(attached + 1, true)
                    self:Finish("Easy Mail stopped because an attachment could not be verified.")
                    return
                end
                if name then attached = attached + 1 end
            end
        end
    end
    if attached == 0 then
        self:Finish(("Easy Mail sent %d stacks to %s. No remaining stacks could be attached."):format(job.sent, recipient.name))
        return
    end
    -- SendMail already takes the recipient. In Gamepad UI, avoid firing the native
    -- recipient box's autocomplete handlers from addon code.
    local gamepadUI = InputUtil and InputUtil.IsGamepadUIEnabled and InputUtil.IsGamepadUIEnabled()
    if not gamepadUI and SendMailNameEditBox then SendMailNameEditBox:SetText(recipient.name) end
    local price = GetSendMailPrice and GetSendMailPrice()
    if price then self.postageByStackCount[attached] = price end
    if price and GetMoney() < price then
        self:Finish("Easy Mail stopped. You need more postage. The attachments are in the draft.")
        return
    end
    job.inFlight, job.batchPostage = attached, price
    self:UpdateMailbox()
    local ok = pcall(SendMail, recipient.name, "EQoL materials", "")
    if not ok then
        self:Finish("Easy Mail could not send this batch. Check the draft and use Blizzard’s Send button.")
        return
    end
    local batch = job.next
    C_Timer.After(8, function()
        if self.job == job and job.inFlight and job.next == batch then
            self:Finish("Easy Mail did not get a send confirmation. Check the mailbox before retrying.")
        end
    end)
end

function M:Start()
    if self.job then return end
    local recipient = roster()[self.recipient]
    if not verified(recipient) or not assigned(recipient) then return end
    local stacks = self:Collect(recipient)
    if #stacks == 0 then self:UpdateMailbox() return end
    local job = { key = recipient.key, stacks = stacks, next = 1, sent = 0, paid = 0 }
    self.job = job
    self:SendBatch(job)
end

function M:PreviewItems(stacks)
    local groups, byID, total = {}, {}, 0
    for _, item in ipairs(stacks) do
        local group = byID[item.id]
        if not group then
            group = { item = item, count = 0 }
            byID[item.id] = group
            groups[#groups + 1] = group
        end
        group.count = group.count + item.count
        total = total + item.count
    end
    for i, group in ipairs(groups) do
        local item = group.item
        local row = self.stackRows[i]
        if not row then
            row = CreateFrame("Frame", nil, self.stackContent)
            row:SetPoint("TOPLEFT", 0, -(i - 1) * 22)
            row:SetPoint("TOPRIGHT", 0, -(i - 1) * 22)
            row:SetHeight(22)
            row.icon = row:CreateTexture(nil, "ARTWORK")
            row.icon:SetSize(17, 17)
            row.icon:SetPoint("LEFT", 2, 0)
            row.count = Q.Text(row)
            row.count:SetPoint("RIGHT", -3, 0)
            row.name = Q.Text(row)
            row.name:SetPoint("LEFT", row.icon, "RIGHT", 5, 0)
            row.name:SetPoint("RIGHT", row.count, "LEFT", -6, 0)
            row.name:SetJustifyH("LEFT")
            row.name:SetWordWrap(false)
            self.stackRows[i] = row
        end
        local name, _, quality, _, _, _, _, _, _, icon = Q.ItemInfo(item.id)
        local color = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[item.quality or quality]
        name = item.name or name or (item.link and item.link:match("|h%[(.-)%]|h")) or ("Item #" .. item.id)
        row.name:SetText(color and color.hex and (color.hex .. name .. "|r") or name)
        row.count:SetText("×" .. group.count)
        row.icon:SetTexture(item.icon or icon or 134400)
        row:Show()
    end
    for i = #groups + 1, #self.stackRows do self.stackRows[i]:Hide() end
    self.stackContent:SetHeight(math.max(1, #groups * 22))
    return total
end

function M:ShowRecipientPicker(open)
    self.recipientList:SetShown(open)
    self.status:SetShown(not open)
    self.postage:SetShown(not open)
    self.stackScroll:SetShown(not open)
    self.send:SetShown(not open)
    if not open then return end

    local characters = self:Characters(true)
    self.noRecipients:SetShown(#characters == 0)
    for i, character in ipairs(characters) do
        local button = self.recipientRows[i]
        if not button then
            button = Q.Button(self.recipientContent, "", 251, function(row)
                self.recipient = row.recipientKey
                self.stackScroll:SetVerticalScroll(0)
                self:ShowRecipientPicker(false)
                self:UpdateMailbox()
            end)
            button:SetPoint("TOPLEFT", 0, -(i - 1) * 28)
            self.recipientRows[i] = button
        end
        button.recipientKey = character.key
        button:SetText(character.name)
        button:SetActive(character.key == self.recipient)
        button:Show()
    end
    for i = #characters + 1, #self.recipientRows do self.recipientRows[i]:Hide() end
    self.recipientContent:SetHeight(math.max(24, #characters * 28))
    self.recipientList:SetVerticalScroll(0)
end

function M:UpdateMailbox()
    if not self.panel or not self.panel:IsShown() then return end
    local recipient = roster()[self.recipient]
    if self.job then
        self.status:SetText(("Sending to %s · %d of %d stacks sent"):format(recipient.name, self.job.sent, #self.job.stacks))
        if self.job.batchPostage then
            self.postage:SetText("Current batch postage  " .. Q.FormatMoney(self.job.batchPostage))
        end
        self.send:SetEnabled(false)
        self.recipientButton:SetEnabled(false)
        return
    end
    if not verified(recipient) or not assigned(recipient) then recipient = nil end
    local stacks = self:Collect(recipient)
    local count, batches = #stacks, math.ceil(#stacks / mailLimit())
    local total = self:PreviewItems(stacks)
    self.postage:SetText(recipient and ("Estimated postage  " .. Q.FormatMoney(self:EstimatePostage(count))) or "")
    self.status:SetText(recipient and ("%d %s · %d %s"):format(total, total == 1 and "item" or "items", batches, batches == 1 and "mail" or "mails")
        or "Assign an alt in EQoL’s Easy Mail tab.")
    self.send:SetText(recipient and ("Send to " .. recipient.name) or "Send")
    self.send:SetEnabled(count > 0)
    self.recipientButton:SetEnabled(true)
    self.recipientButton:SetText(self.recipientList:IsShown() and "Close recipient list"
        or recipient and recipient.name or "Select a character")
end

function M:BuildMailbox()
    if self.panel or not SendMailFrame then return end
    local panel = CreateFrame("Frame", nil, SendMailFrame, "BackdropTemplate")
    self.panel = panel
    panel:SetSize(292, 356)
    panel:SetPoint("TOPLEFT", MailFrame, "TOPRIGHT", 5, -26)
    Q.Surface(panel)
    local title = Q.Text(panel, "GameFontHighlightLarge")
    title:SetPoint("TOPLEFT", 12, -10)
    title:SetText("Easy Mail")
    self.recipientButton = Q.Button(panel, "Select a character", 272, function()
        self:ShowRecipientPicker(not self.recipientList:IsShown())
        self:UpdateMailbox()
    end)
    self.recipientButton:SetPoint("TOPLEFT", 10, -34)
    self.status = Q.Text(panel)
    self.status:SetPoint("TOPLEFT", 12, -63)
    self.status:SetPoint("TOPRIGHT", -12, -63)
    self.status:SetJustifyH("LEFT")
    self.postage = Q.Text(panel)
    self.postage:SetPoint("TOPLEFT", 12, -83)
    local scroll = CreateFrame("ScrollFrame", nil, panel, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 10, -105)
    scroll:SetPoint("BOTTOMRIGHT", -31, 43)
    self.stackScroll = scroll
    self.stackContent = CreateFrame("Frame", nil, scroll)
    self.stackContent:SetSize(251, 1)
    scroll:SetScrollChild(self.stackContent)
    self.stackRows = {}
    self.send = Q.Button(panel, "Send", 272, function() self:Start() end)
    self.send:SetPoint("BOTTOMLEFT", 10, 9)
    self.recipientList = CreateFrame("ScrollFrame", nil, panel, "UIPanelScrollFrameTemplate")
    self.recipientList:SetPoint("TOPLEFT", 10, -63)
    self.recipientList:SetPoint("BOTTOMRIGHT", -31, 12)
    self.recipientContent = CreateFrame("Frame", nil, self.recipientList)
    self.recipientContent:SetSize(251, 24)
    self.recipientList:SetScrollChild(self.recipientContent)
    self.recipientRows = {}
    self.noRecipients = Q.Text(self.recipientContent)
    self.noRecipients:SetPoint("TOPLEFT", 2, -4)
    self.noRecipients:SetText("Assign an alt in EQoL’s Easy Mail tab.")
    self.recipientList:Hide()
    panel:SetScript("OnHide", function()
        -- MailFrame is releasing its gamepad focus during this hide.
        C_Timer.After(0, function()
            if not panel:IsVisible() and self.recipientList:IsShown() then
                self:ShowRecipientPicker(false)
            end
        end)
    end)
    panel:SetScript("OnShow", function()
        if self.recipientList:IsShown() then self:ShowRecipientPicker(false) end
        self:UpdateMailbox()
    end)
end

function M:Apply(enabled)
    local key = characterKey()
    local characters = roster()
    if key then
        local character = characters[key]
        if not character then
            character = { key = key, name = playerMailName(), realm = GetRealmName(), roles = {} }
            characters[key] = character
        end
        character.verifiedFullName = isForever() or nil
    end
    if not self.events then
        self.events = CreateFrame("Frame")
        self.events:SetScript("OnEvent", function(_, event, addon, action)
            local job = self.job
            if event == "MAIL_SHOW" then
                self:BuildMailbox()
                if self.panel then self.panel:Show() self:UpdateMailbox() end
            elseif event == "MAIL_CLOSED" then
                self.job = nil
            elseif event == "MAIL_SEND_SUCCESS" and job and job.inFlight then
                job.sent, job.inFlight = job.sent + job.inFlight, nil
                job.paid = job.paid + (job.batchPostage or 0)
                if job.next > #job.stacks then
                    local result = ("Easy Mail sent %d of %d stacks to %s."):format(job.sent, #job.stacks, roster()[job.key].name)
                    if job.batchPostage then result = result .. " Postage " .. Q.FormatMoney(job.paid) .. "." end
                    self:Finish(result)
                else
                    C_Timer.After(.35, function() self:SendBatch(job) end)
                end
            elseif event == "MAIL_FAILED" and job and job.inFlight then
                self:Finish("Easy Mail could not send this batch. Check the recipient and postage.")
            elseif (event == "ADDON_ACTION_BLOCKED" or event == "ADDON_ACTION_FORBIDDEN") and job
                and addon == "EstabonsQoL" and type(action) == "string" and action:find("SendMail", 1, true) then
                self:Finish("WoW blocked automatic sending. Check the draft and use Blizzard’s Send button.")
            elseif event == "BAG_UPDATE_DELAYED" or event == "ITEM_DATA_LOAD_RESULT" then
                self:UpdateMailbox()
            end
        end)
    end
    self.events:UnregisterAllEvents()
    if enabled then
        Q.Listen(self.events, "MAIL_SHOW", "MAIL_CLOSED", "MAIL_SEND_SUCCESS", "MAIL_FAILED", "BAG_UPDATE_DELAYED", "ITEM_DATA_LOAD_RESULT",
            "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN")
        if MailFrame and MailFrame:IsShown() then
            self:BuildMailbox()
            if self.panel then self.panel:Show() self:UpdateMailbox() end
        end
    else
        self.job = nil
        if self.panel then self.panel:Hide() end
    end
end
