local _, Q = ...
local L = {}
local bagSummary = { buttons = {} }
Q.Register("loot", "Loot scroll and tracker", { width = 375, height = 315, feedHeight = 130, duration = 4, direction = "UP", feed = true, tracker = true, spacing = 24, animation = true, dividerGap = 4, dividerThickness = 1, dividerOpacity = .65, bagSummaryButton = true, bagsFullSound = true,
    bagSummaryAppearance = { width = 420, height = 360, bgAlpha = .96, sort = "value" } }, L)
function L:PlayBagsFullSound()
    if not PlaySoundFile then return end
    local fishing = Q.modules.fishing
    local channel = fishing.active and fishing.sound or Q.Config("fishing").sound
    PlaySoundFile(Q.media .. "BagsFull.ogg", channel)
end

local bagWarnings = CreateFrame("Frame")
Q.Listen(bagWarnings, "UI_ERROR_MESSAGE")
bagWarnings:SetScript("OnEvent", function(_, _, errorType, message)
    if not Q.character or not Q.Config("loot").bagsFullSound then return end
    local fullType = LE_GAME_ERR_INV_FULL or (Enum and Enum.GameError and Enum.GameError.InvFull)
    local matchesType = fullType and (not issecretvalue or not issecretvalue(errorType)) and errorType == fullType
    local matchesMessage = ERR_INV_FULL and (not issecretvalue or not issecretvalue(message)) and message == ERR_INV_FULL
    if matchesType or matchesMessage then L:PlayBagsFullSound() end
end)

local sharedAppearance = { "width", "opacity", "font", "fontSize", "red", "green", "blue",
    "bgAlpha", "bgR", "bgG", "bgB", "bgGradient", "bgDirection", "bgEndR", "bgEndG", "bgEndB" }

function L:FeedAppearance()
    local cfg = Q.Config("loot")
    if not cfg.feedAppearance then
        local appearance = { height = cfg.feedHeight }
        for _, field in ipairs(sharedAppearance) do appearance[field] = cfg[field] end
        cfg.feedAppearance = appearance
    end
    return cfg.feedAppearance
end

-- Localized chat formatter from PlunderScroll, MIT, copyright 2026 Bashkar.
local function Compile(fmt, anchored)
    local parts, i, first = {}, 1, nil
    while true do
        local s, e, pos, kind = fmt:find("%%(%d?)%$?([sd])", i)
        parts[#parts + 1] = (fmt:sub(i, s and s - 1):gsub("[%^%$%(%)%.%[%]%*%+%-%?%%]", "%%%0"))
        if not s then break end
        first = first or tonumber(pos)
        parts[#parts + 1] = kind == "d" and "(%d+)" or "(.-)"
        i = e + 1
    end
    local p = table.concat(parts)
    return { pat = anchored and ("^" .. p .. "$") or p, swap = first == 2 }
end

local compiled = {}
local function Match(key, text, loose)
    local id = loose and (key .. "~") or key
    local c = compiled[id]
    if c == nil then
        local fmt = _G[key]
        c = type(fmt) == "string" and fmt ~= "" and Compile(fmt, not loose) or false
        compiled[id] = c
    end
    if not c then return end
    local a, b = text:match(c.pat)
    if c.swap then return b, a end
    return a, b
end
Q.Match = Match
local keys = { "LOOT_ITEM_SELF_MULTIPLE", "LOOT_ITEM_SELF", "LOOT_ITEM_BONUS_ROLL_SELF_MULTIPLE", "LOOT_ITEM_BONUS_ROLL_SELF" }
local moneyKeys = { "YOU_LOOT_MONEY", "LOOT_MONEY_SPLIT", "YOU_LOOT_MONEY_GUILD", "LOOT_MONEY_SPLIT_GUILD" }
local coins = { GOLD_AMOUNT = 10000, SILVER_AMOUNT = 100, COPPER_AMOUNT = 1 }

local coinPaths = {
    { 10000, "g", "Interface\\MoneyFrame\\UI-GoldIcon" },
    { 100, "s", "Interface\\MoneyFrame\\UI-SilverIcon" },
    { 1, "c", "Interface\\MoneyFrame\\UI-CopperIcon" },
}
local coinTextures = {}

local function coinTexture(path)
    local texture = coinTextures[path]
    if texture == nil then
        if GetFileIDFromPath then
            local ok, id = pcall(GetFileIDFromPath, path .. ".blp")
            texture = ok and type(id) == "number" and id > 0 and id or false
        else
            texture = path
        end
        coinTextures[path] = texture
    end
    return texture
end

function Q.FormatMoney(copper, size)
    -- The rate is fractional in copper. Display whole copper without rounding it up.
    copper = math.max(0, math.floor(copper))
    size = size or 13
    if GetCoinTextureString then
        local ok, formatted = pcall(GetCoinTextureString, copper, size)
        if ok and type(formatted) == "string" and formatted:find("|T", 1, true) then return formatted end
    end
    local denominations = {}
    local remaining = copper
    for _, coin in ipairs(coinPaths) do
        local divisor, letter, path = coin[1], coin[2], coin[3]
        local quantity = math.floor(remaining / divisor)
        remaining = remaining % divisor
        if quantity > 0 or (divisor == 1 and copper == 0) then
            local texture = coinTexture(path)
            denominations[#denominations + 1] = texture
                and ("%d|T%s:%d:%d|t"):format(quantity, texture, size, size)
                or (quantity .. letter)
        end
    end
    return table.concat(denominations, " ")
end

local function money(copper, size)
    return Q.FormatMoney(copper, size or Q.Config("loot").fontSize)
end

local function vendor(item)
    return select(11, Q.ItemInfo(item))
end

local function draw(self)
    local total, count, missing = 0, 0, 0
    for link, quantity in pairs(self.items) do
        local value = vendor(link)
        count = count + quantity
        if value then total = total + quantity * value else missing = missing + quantity end
    end
    local elapsed = self.session:Time()
    self.text:SetText(string.format("%d items   •   %s looted\n%s vendor   •   %s combined%s\n%s/hr   •   %s",
        count, money(self.money), money(total), money(total + self.money), missing > 0 and " (pricing pending)" or "",
        money((total + self.money) * 3600 / math.max(1, elapsed)), SecondsToTime(elapsed)))
end

local function labelItem(text, link, name, quality, count, cfg)
    local label = name or link:match("|h(.-)|h") or link
    if not name then label = label:gsub("^%[(.*)%]$", "%1") end
    local color = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality]
    local hex = color and color.hex
    if not hex and quality and GetItemQualityColor then
        local r, g, b = GetItemQualityColor(quality)
        if r and g and b then hex = ("|cff%02x%02x%02x"):format(math.floor(r * 255 + .5), math.floor(g * 255 + .5), math.floor(b * 255 + .5)) end
    end
    hex = hex or link:match("^|c%x%x%x%x%x%x%x%x")
    if hex then label = hex .. label .. "|r" end
    Q.Font(text, cfg)
    text:SetText(label .. " ×" .. count)
end

L.MAX_MIN_QUALITY = 5

function L:MinimumQuality()
    local cfg = Q.Config("loot")
    if type(cfg.rarities) == "table" then
        -- The old checkboxes can have gaps. Keep their lowest selected tier.
        local minimum = self.MAX_MIN_QUALITY
        for quality = 0, self.MAX_MIN_QUALITY do
            if cfg.rarities[quality] then minimum = quality break end
        end
        cfg.minQuality, cfg.rarities = minimum, nil
    end
    return math.max(0, math.min(self.MAX_MIN_QUALITY, math.floor(tonumber(cfg.minQuality) or 0)))
end

local MAX_FEED_ROWS = 12
local FADE_IN, FADE_SECONDS, DRIFT = .34, 1.10, 28.5
local FEED_INTERVAL, FEED_SLIDE = .52, .46
local FEED_INSET, FEED_GAP = 3, 6
local PRICE_DIVIDER_GAP, PRICE_DIVIDER_WIDTH = 4, 1

local function smooth(progress)
    progress = math.min(1, math.max(0, progress))
    return progress * progress * (3 - 2 * progress)
end

local function feedRow(parent)
    local row = CreateFrame("Frame", nil, parent)
    row:SetAllPoints(parent)
    row.motion = CreateFrame("Frame", nil, row)
    row.icon = row.motion:CreateTexture(nil, "ARTWORK")
    row.icon:SetPoint("LEFT", row.motion, "LEFT", 0, 0)
    row.name = Q.Text(row.motion)
    row.name:SetPoint("LEFT", row.icon, "RIGHT", FEED_GAP, 0)
    row.name:SetJustifyH("LEFT")
    row.name:SetWordWrap(false)
    row.priceDivider = row.motion:CreateTexture(nil, "ARTWORK")
    row.priceDivider:SetColorTexture(.68, .76, .80, .78)
    row.priceDivider:SetPoint("LEFT", row.name, "RIGHT", PRICE_DIVIDER_GAP, 0)
    row.money = CreateFrame("Frame", nil, row.motion)
    row.coins = {}
    for i = 1, #coinPaths do
        row.coins[i] = { label = Q.Text(row.money), icon = row.money:CreateTexture(nil, "ARTWORK") }
    end
    return row
end

local function paintCoins(row, copper, cfg, size)
    local used, width = 0, 0
    if copper then
        local remaining = copper
        for _, coin in ipairs(coinPaths) do
            local divisor, letter, path = unpack(coin)
            local quantity = math.floor(remaining / divisor)
            remaining = remaining % divisor
            if quantity > 0 or (divisor == 1 and copper == 0) then
                used = used + 1
                local part = row.coins[used]
                local texture = coinTexture(path)
                if not texture and GetCoinTextureString then
                    local ok, formatted = pcall(GetCoinTextureString, divisor, size)
                    if ok and type(formatted) == "string" then
                        local native = formatted:match("|T([^:|]+)")
                        texture = tonumber(native) or native
                    end
                end
                Q.Font(part.label, cfg)
                part.label:SetText(texture and tostring(quantity) or quantity .. letter)
                part.label:ClearAllPoints()
                part.label:SetPoint("LEFT", row.money, "LEFT", width, 0)
                part.label:Show()
                part.icon:SetTexture(texture or nil)
                part.icon:ClearAllPoints()
                part.icon:SetPoint("LEFT", part.label, "RIGHT", 2, 0)
                part.icon:SetSize(size, size)
                part.icon:SetShown(texture ~= nil and texture ~= false)
                width = width + part.label:GetStringWidth() + (texture and size + 2 or 0) + 5
            end
        end
    end
    for i = used + 1, #row.coins do
        row.coins[i].label:Hide()
        row.coins[i].icon:Hide()
    end
    row.money:SetWidth(math.max(1, width - 5))
    row.money:SetShown(used > 0)
end

local function feedOffset(entry, now)
    local progress = smooth((now - entry.slideStarted) / FEED_SLIDE)
    return entry.from + (entry.target - entry.from) * progress
end

function L:DrawFeed(now)
    local cfg = Q.Config("loot")
    local appearance = self:FeedAppearance()
    local size = appearance.fontSize or 13
    local rowHeight = size + 4
    local stride = rowHeight + cfg.spacing
    local driftRoom = cfg.animation and DRIFT or 0
    local shown = math.min(#self.feedEntries, math.max(1, math.floor((appearance.height + cfg.spacing - driftRoom) / stride)))
    if cfg.animation then shown = math.min(#self.feedEntries, shown + 1) end
    local down = cfg.direction == "DOWN"
    local direction = down and -1 or 1
    now = now or GetTime()
    local previousRows, visibleRows = self.feedRows, {}
    local retained = {}
    for i = 1, shown do
        local entry = self.feedEntries[#self.feedEntries - i + 1]
        local row = entry.row
        if not row then
            row = table.remove(self.feedPool) or feedRow(self.feedFrame)
            entry.row, row.entry = row, entry
        end
        retained[row] = true
        visibleRows[i] = row
        local offset = direction * (i - 1) * stride - (down and driftRoom or 0)
        if entry.target ~= offset then
            entry.from = entry.target and feedOffset(entry, now) or (offset - direction * stride)
            entry.target, entry.slideStarted = offset, now
        end
        row.motion:SetHeight(rowHeight)
        row.money:SetHeight(rowHeight)
        row.money:ClearAllPoints()
        local amount = entry.copper
        if entry.link then
            local name, _, quality, _, _, _, _, _, _, icon, vendor = Q.ItemInfo(entry.link)
            row.icon:SetSize(size, size)
            row.icon:SetTexture(icon or 134400)
            labelItem(row.name, entry.link, name, quality, entry.count, appearance)
            if vendor then amount = vendor * entry.count end
        end
        row.icon:SetShown(entry.link ~= nil)
        row.name:SetShown(entry.link ~= nil)
        paintCoins(row, amount, appearance, size)
        local showPriceDivider = entry.link ~= nil and amount ~= nil
        row.priceDivider:SetShown(showPriceDivider)
        local usedWidth = row.money:GetWidth()
        if entry.link then
            local available = appearance.width - FEED_INSET * 2 - size - FEED_GAP
            if showPriceDivider then
                available = available - PRICE_DIVIDER_GAP * 2 - PRICE_DIVIDER_WIDTH - row.money:GetWidth()
                row.priceDivider:SetSize(PRICE_DIVIDER_WIDTH, size)
            end
            row.name:SetWidth(0)
            local width = math.ceil(row.name:GetStringWidth())
            local nameWidth = math.max(1, math.min(width, available))
            row.name:SetWidth(nameWidth)
            usedWidth = size + FEED_GAP + nameWidth
                + (showPriceDivider and PRICE_DIVIDER_GAP * 2 + PRICE_DIVIDER_WIDTH + row.money:GetWidth() or 0)
            row.money:SetPoint("LEFT", row.priceDivider, "RIGHT", PRICE_DIVIDER_GAP, 0)
        else
            row.money:SetPoint("LEFT", row.motion, "LEFT", 0, 0)
        end
        row.motion:SetWidth(usedWidth)
        row:Show()
    end
    for _, row in ipairs(previousRows) do
        if not retained[row] then
            row:Hide()
            row.entry.row, row.entry = nil, nil
            self.feedPool[#self.feedPool + 1] = row
        end
    end
    self.feedRows = visibleRows
end

function L:UpdateFeed()
    local cfg = Q.Config("loot")
    local now = GetTime()
    local lifetime = cfg.duration + (cfg.animation and FADE_SECONDS or 0)
    local changed = false
    while self.feedEntries[1] and now - self.feedEntries[1].received >= lifetime do
        table.remove(self.feedEntries, 1)
        changed = true
    end
    local interval = cfg.animation and FEED_INTERVAL or 0
    while self.feedQueue[1] and (not self.nextFeedAt or now >= self.nextFeedAt or interval == 0) do
        local entry = table.remove(self.feedQueue, 1)
        entry.received = now
        self.feedEntries[#self.feedEntries + 1] = entry
        if #self.feedEntries > MAX_FEED_ROWS then table.remove(self.feedEntries, 1) end
        self.nextFeedAt = now + interval
        changed = true
    end
    if changed then self:DrawFeed(now) end
    if not self.feedEntries[1] and not self.feedQueue[1] then
        self.feedFrame:SetScript("OnUpdate", nil)
        return
    end
    local edge = cfg.direction == "DOWN" and "TOP" or "BOTTOM"
    for _, row in ipairs(self.feedRows) do
        local entry = row.entry
        local age = math.max(0, now - entry.received)
        local alpha, rise = 1, 0
        if cfg.animation then
            alpha = smooth(age / FADE_IN) * smooth((lifetime - age) / FADE_SECONDS)
            rise = DRIFT * math.min(1, age / lifetime)
        end
        entry.offset = cfg.animation and feedOffset(entry, now) or entry.target
        row:SetAlpha(alpha)
        if row.motionEdge ~= edge then
            row.motion:ClearAllPoints()
            row.motionEdge = edge
        end
        row.motion:SetPoint(edge, self.feedFrame, edge, 0, entry.offset + rise)
    end
end

local function announce(self, link, quantity, copper)
    local cfg = Q.Config("loot")
    if not cfg.feed or (link and (select(3, Q.ItemInfo(link)) or 0) < self:MinimumQuality()) then return end
    self.feedQueue[#self.feedQueue + 1] = { link = link, count = quantity, copper = copper }
    self:UpdateFeed()
    self.feedFrame:SetScript("OnUpdate", function() self:UpdateFeed() end)
end

function L:Summary()
    local entries = {}
    for link, count in pairs(self.items or {}) do
        local value = vendor(link)
        entries[#entries + 1] = { link = link, count = count, value = value and value * count }
    end
    table.sort(entries, function(a, b)
        if a.value ~= b.value then return (a.value or -1) > (b.value or -1) end
        return a.link < b.link
    end)
    return entries
end

local function drawItems(self, cfg)
    local scroll, child = self.scroll, self.itemContent
    local rowHeight = math.max(22, (cfg.fontSize or 13) + 9)
    local entries = self.entries
    local height = scroll:GetHeight()
    local width = math.max(1, scroll:GetWidth())
    local contentHeight = math.max(1, #entries * rowHeight)
    if child:GetWidth() ~= width or child:GetHeight() ~= contentHeight then child:SetSize(width, contentHeight) end
    local offset = math.min(scroll:GetVerticalScroll() or 0, math.max(0, #entries * rowHeight - height))
    if offset ~= scroll:GetVerticalScroll() then scroll:SetVerticalScroll(offset) end
    local first = math.floor(offset / rowHeight) + 1
    local visible = math.min(math.ceil(height / rowHeight) + 1, #entries - first + 1)
    for index = 1, visible do
        local row = self.itemRows[index]
        if not row then
            row = CreateFrame("Button", nil, child)
            row.icon = row:CreateTexture(nil, "ARTWORK")
            row.icon:SetSize(17, 17)
            row.icon:SetPoint("LEFT", 3, 0)
            row.name = Q.Text(row)
            row.name:SetPoint("LEFT", row.icon, "RIGHT", 6, 0)
            row.name:SetJustifyH("LEFT")
            row.value = Q.Text(row)
            row.value:SetPoint("RIGHT", -4, 0)
            row.name:SetPoint("RIGHT", row.value, "LEFT", -8, 0)
            row.name:SetWordWrap(false)
            row:SetScript("OnEnter", function(item)
                if not item.link then return end
                GameTooltip:SetOwner(item, "ANCHOR_RIGHT")
                GameTooltip:SetHyperlink(item.link)
                GameTooltip:Show()
            end)
            row:SetScript("OnLeave", function() GameTooltip:Hide() end)
            self.itemRows[index] = row
        end
        local item = entries[first + index - 1]
        row.link = item.link ~= "" and item.link or nil
        row:ClearAllPoints()
        local y = -(first + index - 2) * rowHeight
        row:SetPoint("TOPLEFT", child, "TOPLEFT", 0, y)
        row:SetPoint("TOPRIGHT", child, "TOPRIGHT", 0, y)
        row:SetHeight(rowHeight)
        local name, _, quality, _, _, _, _, _, _, icon = Q.ItemInfo(item.id or item.link)
        row.icon:SetTexture(icon or item.icon or 134400)
        labelItem(row.name, item.link, name or item.name, quality or item.quality, item.count, cfg)
        Q.Font(row.value, cfg)
        row.value:SetText(item.value and money(item.value) or "Pending")
        row:Show()
    end
    for index = visible + 1, #self.itemRows do
        if self.itemRows[index] then self.itemRows[index]:Hide() end
    end
    self.empty:SetShown(#entries == 0)
end

function L:DrawItems()
    drawItems(self, Q.Config("loot"))
end

local bagSorts = { { "rarity", "Rarity" }, { "quantity", "Quantity" }, { "value", "Vendor value" } }

function bagSummary:Refresh()
    local cfg = Q.Config("loot").bagSummaryAppearance
    local grouped, entries, total, pending = {}, {}, 0, false
    Q.BagItems(function(info)
        local id = info.itemID
        if not id then return end
        local item = grouped[id]
        if not item then
            local name, _, quality = Q.ItemInfo(info.hyperlink or id)
            item = { id = id, link = info.hyperlink or "", name = name or ("Item #%d"):format(id),
                quality = quality or info.quality, icon = info.iconFileID, count = 0, value = 0 }
            grouped[id] = item
            entries[#entries + 1] = item
        end
        local count = info.stackCount or 1
        local price = vendor(info.hyperlink or id)
        item.count = item.count + count
        if price then
            total = total + price * count
            if item.value then item.value = item.value + price * count end
        else
            item.value, pending = nil, true
        end
    end, true)
    for key, button in pairs(self.sortButtons) do button:SetActive(cfg.sort == key) end
    local field = cfg.sort == "rarity" and "quality" or cfg.sort == "quantity" and "count" or "value"
    table.sort(entries, function(a, b)
        local first, second = a[field] or -1, b[field] or -1
        if first ~= second then return first > second end
        if a.name ~= b.name then return a.name < b.name end
        return a.id < b.id
    end)
    self.entries = entries
    self.total:SetText("Vendor total  " .. money(total, cfg.fontSize or 13) .. (pending and "  (partial)" or ""))
    drawItems(self, cfg)
end

function bagSummary:Build()
    local frame = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
    self.frame = frame
    frame:SetPoint("CENTER")
    frame:SetFrameStrata("DIALOG")
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
    Q.Surface(frame)
    local title = Q.Text(frame, "GameFontHighlightLarge")
    title:SetPoint("TOPLEFT", 12, -13)
    title:SetText("Bag Summary")
    local close = Q.Button(frame, "Close", 60, function() frame:Hide() end)
    close:SetPoint("TOPRIGHT", -10, -8)
    self.total = Q.Text(frame)
    self.total:SetPoint("TOPLEFT", 12, -47)
    self.total:SetPoint("TOPRIGHT", -12, -47)
    self.total:SetJustifyH("LEFT")
    self.sortButtons = {}
    local previous
    for _, option in ipairs(bagSorts) do
        local key, caption = option[1], option[2]
        local button = Q.Button(frame, caption, key == "value" and 86 or 70, function()
            Q.Config("loot").bagSummaryAppearance.sort = key
            self.scroll:SetVerticalScroll(0)
            self:Refresh()
        end)
        if previous then button:SetPoint("LEFT", previous, "RIGHT", 4, 0)
        else button:SetPoint("TOPLEFT", 10, -77) end
        self.sortButtons[key], previous = button, button
    end
    local scroll = CreateFrame("ScrollFrame", nil, frame, "UIPanelScrollFrameTemplate")
    self.scroll = scroll
    scroll:SetPoint("TOPLEFT", 9, -108)
    scroll:SetPoint("BOTTOMRIGHT", -31, 12)
    self.itemContent = CreateFrame("Frame", nil, scroll)
    self.itemContent:SetSize(1, 1)
    scroll:SetScrollChild(self.itemContent)
    self.entries, self.itemRows = {}, {}
    self.empty = Q.Text(frame)
    self.empty:SetPoint("TOPLEFT", scroll, "TOPLEFT", 5, -6)
    self.empty:SetText("Bags are empty.")
    scroll:HookScript("OnVerticalScroll", function() drawItems(self, Q.Config("loot").bagSummaryAppearance) end)
    scroll:HookScript("OnSizeChanged", function() drawItems(self, Q.Config("loot").bagSummaryAppearance) end)
    frame:SetScript("OnEvent", function() self:Refresh() end)
    frame:SetScript("OnShow", function()
        Q.Listen(frame, "BAG_UPDATE_DELAYED", "GET_ITEM_INFO_RECEIVED", "ITEM_DATA_LOAD_RESULT")
        self:Refresh()
    end)
    frame:SetScript("OnHide", frame.UnregisterAllEvents)
    frame:Hide()
end

function L:ApplyBagSummary()
    local loot = Q.Config("loot")
    if not bagSummary.events then
        local events = CreateFrame("Frame")
        bagSummary.events = events
        events:SetScript("OnEvent", function() self:ApplyBagSummary() end)
        Q.Listen(events, "ADDON_LOADED", "PLAYER_REGEN_ENABLED")
    end
    if not InCombatLockdown() then
        for _, name in ipairs({ "ContainerFrame1", "ContainerFrameCombinedBags" }) do
            local bag = _G[name]
            if bag and loot.bagSummaryButton and not bagSummary.buttons[name] then
                local button = Q.Button(bag, "Summary", 78, function()
                    if not bagSummary.frame then bagSummary:Build() end
                    if bagSummary.frame:IsShown() then
                        bagSummary.frame:Hide()
                    else
                        self:ApplyBagSummary()
                        bagSummary.frame:Show()
                    end
                end)
                button:SetPoint("TOPRIGHT", bag, "TOPLEFT", -3, -5)
                bagSummary.buttons[name] = button
            end
        end
        for _, button in pairs(bagSummary.buttons) do button:SetShown(loot.bagSummaryButton) end
    end
    local frame = bagSummary.frame
    if not frame then return end
    if not loot.bagSummaryButton then frame:Hide() return end
    local cfg = loot.bagSummaryAppearance
    frame:SetSize(cfg.width or 420, cfg.height or 360)
    frame:SetAlpha(cfg.opacity or 1)
    Q.Background(frame, cfg)
    Q.Font(bagSummary.total, cfg)
    Q.Font(bagSummary.empty, cfg)
    if frame:IsShown() then bagSummary:Refresh() end
end

function L:RefreshItems()
    self.entries = self:Summary()
    self:DrawItems()
end

local function bagCount(itemID)
    local count = 0
    Q.BagItems(function(info)
        if info.itemID == itemID then count = count + (info.stackCount or 1) end
    end)
    return count
end

function L:TrackContainerUse(bag, slot)
    if not Q.Enabled("loot") or not self.session
        or (MerchantFrame and MerchantFrame:IsShown())
        or (BankFrame and BankFrame:IsShown())
        or (GuildBankFrame and GuildBankFrame:IsShown())
        or (MailFrame and MailFrame:IsShown())
        or (TradeFrame and TradeFrame:IsShown())
        or (AuctionHouseFrame and AuctionHouseFrame:IsShown())
        or (AuctionFrame and AuctionFrame:IsShown()) then return end
    local info = C_Container.GetContainerItemInfo(bag, slot)
    local id = info and info.itemID
    if not Q.modules.containers:IsContainer(info) then return end
    local pattern = "|Hitem:" .. id .. "[:|]"
    local tracked
    for link in pairs(self.items) do
        if link:find(pattern) then tracked = true break end
    end
    if not tracked then return end
    local pending = self.containerUses[id]
    if not pending or GetTime() > pending.expires then
        pending = { count = bagCount(id), uses = 0 }
        self.containerUses[id] = pending
    end
    pending.uses = pending.uses + 1
    pending.link = info.hyperlink
    pending.expires = GetTime() + 5
end

function L:ReconcileContainerUses()
    local changed
    for id, pending in pairs(self.containerUses) do
        if GetTime() > pending.expires then
            self.containerUses[id] = nil
        else
            local count = bagCount(id)
            local used = math.min(pending.uses, pending.count - count)
            pending.count = count
            if used > 0 then
                pending.uses = pending.uses - used
                if pending.uses == 0 then self.containerUses[id] = nil end
                local function deduct(link)
                    local quantity = self.items[link] or 0
                    local take = math.min(quantity, used)
                    if take == 0 then return end
                    self.items[link] = quantity > take and quantity - take or nil
                    used = used - take
                    changed = true
                end
                if pending.link then deduct(pending.link) end
                for link in pairs(self.items) do
                    if used == 0 then break end
                    if link:find("|Hitem:" .. id .. "[:|]") then deduct(link) end
                end
            end
        end
    end
    if changed then self:RefreshItems() end
end

function L:Reset()
    if not self.session then return end
    self.session:Reset()
    self.items, self.money, self.containerUses = {}, 0, {}
    self:RefreshItems()
    draw(self)
end

function L:ApplyDivider()
    if not self.divider then return end
    local c = Q.Config("loot")
    local divider = self.divider
    divider:ClearAllPoints()
    divider:SetPoint("TOPLEFT", self.text, "BOTTOMLEFT", 0, -c.dividerGap)
    divider:SetPoint("TOPRIGHT", self.text, "BOTTOMRIGHT", 0, -c.dividerGap)
    divider:SetHeight(math.max(1, c.dividerThickness))
    divider:SetColorTexture(c.dividerR or .40, c.dividerG or .50, c.dividerB or .62, c.dividerOpacity)
    divider:SetShown(c.dividerThickness > 0)
end

function L:Apply(enabled)
    self:ApplyBagSummary()
    if not self.frame and not enabled then return end
    if not self.frame then
        self.frame = Q.Panel("loot", 375, 315, -155)
        self.text = Q.Text(self.frame)
        self.text:SetPoint("TOPLEFT", self.frame, "TOPLEFT", 10, -11)
        self.text:SetPoint("TOPRIGHT", self.frame, "TOPRIGHT", -10, -11)
        self.text:SetJustifyH("CENTER")
        self.divider = self.frame:CreateTexture(nil, "ARTWORK")
        self.toggle = Q.Button(self.frame, "Pause", 85, function(button)
            self.session:Toggle()
            button:SetText(self.session.started and "Pause" or "Resume")
        end)
        self.toggle:SetPoint("BOTTOMLEFT", 12, 10)
        self.reset = Q.Button(self.frame, "Reset", 85, function() self:Reset() end)
        self.reset:SetPoint("BOTTOMRIGHT", -12, 10)
        self.scroll = CreateFrame("ScrollFrame", nil, self.frame, "UIPanelScrollFrameTemplate")
        self.scroll:SetPoint("TOPLEFT", self.divider, "BOTTOMLEFT", 0, -3)
        self.scroll:SetPoint("BOTTOMRIGHT", -32, 42)
        self.itemContent = CreateFrame("Frame", nil, self.scroll)
        self.itemContent:SetSize(1, 1)
        self.scroll:SetScrollChild(self.itemContent)
        self.entries, self.itemRows = {}, {}
        self.empty = Q.Text(self.frame)
        self.empty:SetPoint("TOPLEFT", self.scroll, "TOPLEFT", 5, -6)
        self.empty:SetText("No items in this session.")
        self.scroll:HookScript("OnVerticalScroll", function() self:DrawItems() end)
        self.scroll:HookScript("OnSizeChanged", function() self:DrawItems() end)
        self.feedFrame = Q.Panel("loot", 375, 130, 145)
        self.feedFrame:SetScript("OnDragStop", function(frame)
            frame:StopMovingOrSizing()
            local x, y = frame:GetCenter()
            local ux, uy = UIParent:GetCenter()
            local cfg = Q.Config("loot")
            cfg.feedX, cfg.feedY = x - ux, y - uy
        end)
        if self.feedFrame.SetClipsChildren then self.feedFrame:SetClipsChildren(true) end
        self.feedRows, self.feedEntries, self.feedQueue, self.feedPool = {}, {}, {}, {}
        self.session, self.items, self.money, self.containerUses = Q.Session(), {}, 0, {}
        if hooksecurefunc and C_Container and C_Container.UseContainerItem and C_Container.GetContainerItemInfo then
            hooksecurefunc(C_Container, "UseContainerItem", function(bag, slot) self:TrackContainerUse(bag, slot) end)
        end
        self.frame:SetScript("OnEvent", function(_, event, message)
            if event == "CHAT_MSG_LOOT" then
                for _, key in ipairs(keys) do
                    local link, count = Match(key, message)
                    if link and link:find("|Hitem:", 1, true) then
                        count = tonumber(count) or 1
                        if self.session.started then
                            self.items[link] = (self.items[link] or 0) + count
                            self:RefreshItems()
                        end
                        announce(self, link, count)
                        break
                    end
                end
            elseif event == "CHAT_MSG_MONEY" then
                for _, key in ipairs(moneyKeys) do
                    local amount = Match(key, message)
                    if amount then
                        local copper = 0
                        for coin, multiplier in pairs(coins) do
                            copper = copper + (tonumber(Match(coin, amount, true)) or 0) * multiplier
                        end
                        if copper > 0 then
                            if self.session.started then self.money = self.money + copper end
                            announce(self, nil, nil, copper)
                        end
                        break
                    end
                end
            elseif event == "BAG_UPDATE_DELAYED" then
                self:ReconcileContainerUses()
            else
                self:RefreshItems()
                if self.feedEntries[1] then self:DrawFeed() end
            end
            draw(self)
        end)
    end
    self.frame:UnregisterAllEvents()
    if self.clock then self.clock:Cancel() self.clock = nil end
    local c = Q.Config("loot")
    Q.Style(self.frame, "loot", 375, 315, -155)
    -- Existing profiles can still have the old summary-only height.
    self.frame:SetHeight(math.max(205, c.height))
    Q.Font(self.empty, c)
    self:ApplyDivider()
    self:RefreshItems()
    Q.Font(self.text, c)
    self.feedFrame:ClearAllPoints()
    self.feedFrame:SetPoint("CENTER", UIParent, "CENTER", c.feedX or 0, c.feedY or 145)
    local appearance = self:FeedAppearance()
    self.feedFrame:SetSize(appearance.width, appearance.height)
    self.feedFrame:SetAlpha(appearance.opacity or 1)
    self.feedFrame:EnableMouse(Q.unlocked == true)
    Q.Background(self.feedFrame, appearance, Q.unlocked and .8 or c.feedBackground and (appearance.bgAlpha or .85) or 0)
    if not enabled or not c.feed then
        self.feedEntries, self.feedQueue, self.nextFeedAt = {}, {}, nil
    end
    self:DrawFeed()
    self:UpdateFeed()
    self.frame:SetShown(enabled and c.tracker)
    self.feedFrame:SetShown(enabled and c.feed)
    if enabled then
        if self.disabledRunning then self.session:Toggle() self.disabledRunning = nil end
        Q.Listen(self.frame, "CHAT_MSG_LOOT", "CHAT_MSG_MONEY", "BAG_UPDATE_DELAYED", "GET_ITEM_INFO_RECEIVED", "ITEM_DATA_LOAD_RESULT")
        self.clock = C_Timer.NewTicker(1, function() if self.frame:IsShown() then draw(self) end end)
    else
        self.containerUses = {}
        if self.session.started then
            self.session:Toggle()
            self.disabledRunning = true
        end
    end
    draw(self)
end
