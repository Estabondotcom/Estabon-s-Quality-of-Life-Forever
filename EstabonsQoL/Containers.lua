local _, Q = ...
local A = { retries = {} }
Q.Register("containers", "Automatic containers", { clam = true, crate = true, lockbox = true, pouch = true, fish = true, other = true }, A)
local clams = { [7973] = true, [5524] = true, [5523] = true, [15874] = true, [24476] = true }

function A:IsContainer(info)
    return info and info.itemID and (info.hasLoot == true or clams[info.itemID] == true)
end

local trace = {}
local function record(message)
    trace[#trace + 1] = ("%.2f %s"):format(GetTime(), message)
    if #trace > 40 then table.remove(trace, 1) end
end

function A:ShowDebug()
    Q.Notify("Auto Containers diagnostic log")
    for _, line in ipairs(trace) do print(line) end
    Q.Notify(("Enabled: %s | Pending: %s"):format(tostring(Q.Enabled("containers")),
        self.pending and self.pending.key or "none"))
    Q.BagItems(function(info, bag, slot)
        if self:IsContainer(info) then
            print(("Bag %d slot %d | item %s x%s | hasLoot=%s locked=%s"):format(bag, slot, tostring(info.itemID),
                tostring(info.stackCount or 1), tostring(info.hasLoot), tostring(info.isLocked)))
        end
    end)
end

local function category(id)
    if clams[id] then return "clam" end
    local name = Q.ItemInfo(id)
    if not name then return end
    name = name:lower()
    if name:find("lockbox") then return "lockbox" end
    if name:find("bloated") then return "fish" end
    if name:find("crate") or name:find("trunk") then return "crate" end
    if name:find("sack") or name:find("pouch") or name:find("bag") then return "pouch" end
    return "other"
end

local function lootStillAvailable()
    if A.quickLootUntil and GetTime() < A.quickLootUntil then return true end
    local visible = LootFrame and LootFrame:IsShown()
    -- A hidden window can miss LOOT_CLOSED. Keep a short grace period for its loot events.
    if not visible and (not A.lootOpenedAt or GetTime() - A.lootOpenedAt >= 3) then return false end
    if not GetNumLootItems then return true end
    local count = GetNumLootItems()
    if count == 0 then return false end
    if not GetLootSlotType then return true end
    for slot = 1, count do
        if GetLootSlotType(slot) ~= (LOOT_SLOT_NONE or 0) then return true end
    end
    return false
end

local function gamepadUI()
    return InputUtil and InputUtil.IsGamepadUIEnabled and InputUtil.IsGamepadUIEnabled()
end

function A:ArmGamepadTest()
    if not Q.Enabled("containers") then
        Q.Notify("enable Automatic containers to run the test.")
        return
    end
    self.gamepadTest = true
    record("Gamepad UI test armed")
    Q.Notify("Gamepad UI test armed for one eligible container.")
    if gamepadUI() then self:ScanAfterLoot() end
end

-- Adapted from FlareUI Bags.AutoOpen, MIT, copyright 2026 Malkkav.
local function blocked(inGamepadUI)
    if InCombatLockdown() then return "combat" end
    if UnitIsDeadOrGhost("player") then return "player dead" end
    if inGamepadUI and not A.gamepadTest then return "Gamepad UI" end
    if UnitCastingInfo("player") then return "player casting" end
    local channel = UnitChannelInfo("player")
    if channel and not Q.modules.fishing:IsFishingChannel(channel) then return "player channeling" end
    if SpellIsTargeting and SpellIsTargeting() then return "spell targeting" end
    if GetCursorInfo() then return "cursor occupied" end
    if lootStillAvailable() then
        return A.quickLootUntil and GetTime() < A.quickLootUntil and "Quick Loot waiting" or "loot window has items"
    end
    for _, name in ipairs({ "MerchantFrame", "BankFrame", "MailFrame", "TradeFrame", "AuctionHouseFrame", "AuctionFrame", "GuildBankFrame" }) do
        local frame = _G[name]
        if frame and frame:IsShown() then return name end
    end
    local free = 0
    for bag = 0, NUM_BAG_SLOTS or 4 do
        local slots, family = C_Container.GetContainerNumFreeSlots(bag)
        if (family or 0) == 0 then free = free + (slots or 0) end
    end
    return free == 0 and "no free general bag slots"
end

local retryDelays = { 1, 3, 8 }
local retryCooldown = 30

local function unchanged(info, item, count)
    return info and info.itemID == item and (info.stackCount or 1) == count
end

function A:Next()
    if not Q.Enabled("containers") or not C_Container then return end
    local pending = self.pending
    if pending then
        local info = C_Container.GetContainerItemInfo(pending.bag, pending.slot)
        if unchanged(info, pending.item, pending.count) then
            record("waiting for bag update at " .. pending.key)
            return
        end
        record("bag changed after open at " .. pending.key)
        self.retries[pending.key], self.pending = nil, nil
    end
    local inGamepadUI = gamepadUI()
    local reason = blocked(inGamepadUI)
    if reason then record("blocked: " .. reason) return end
    record("scanning bags")

    for key, retry in pairs(self.retries) do
        if not unchanged(C_Container.GetContainerItemInfo(retry.bag, retry.slot), retry.item, retry.count) then
            self.retries[key] = nil
        end
    end
    local cfg, now = Q.Config("containers"), GetTime()
    local nextRetry
    Q.BagItems(function(info, bag, slot)
        local key = bag .. ":" .. slot
        local id, count = info.itemID, info.stackCount or 1
        local retry = self.retries[key]
        local container = self:IsContainer(info)
        local kind = container and not info.isLocked and category(id)
        if container then
            record(("%s item %s x%d hasLoot=%s locked=%s category=%s enabled=%s"):format(key, id, count,
                tostring(info.hasLoot), tostring(info.isLocked), tostring(kind), tostring(kind and cfg[kind])))
        end
        if not kind or not cfg[kind] then return end
        if retry and retry.at > now then
            record(("%s retry in %.2fs"):format(key, retry.at - now))
            if retry.failures <= #retryDelays then nextRetry = math.min(nextRetry or retry.at, retry.at) end
            return
        end

        local attempt = { item = id, count = count, bag = bag, slot = slot, key = key, failures = retry and retry.failures or 0 }
        self.pending = attempt
        C_Timer.After(.65, function()
            if self.pending ~= attempt then return end
            self.pending = nil
            local after = C_Container.GetContainerItemInfo(bag, slot)
            if unchanged(after, id, count) then
                attempt.failures = attempt.failures + 1
                attempt.at = GetTime() + (retryDelays[attempt.failures] or retryCooldown)
                self.retries[key] = attempt
                record(("%s unchanged after attempt %d"):format(key, attempt.failures))
            else
                self.retries[key] = nil
                record("bag changed after open at " .. key)
            end
            self:Next()
        end)
        if inGamepadUI then
            self.gamepadTest = nil
            record("Gamepad UI single attempt " .. key)
        end
        record("UseContainerItem " .. key)
        self.lastOpenAt = GetTime()
        local ok, err = pcall(C_Container.UseContainerItem, bag, slot)
        if not ok then record("open error: " .. tostring(err)) end
        return true
    end)
    if nextRetry and (not self.retryAt or nextRetry < self.retryAt) then
        self.retryAt = nextRetry
        C_Timer.After(nextRetry - now, function()
            if self.retryAt ~= nextRetry then return end
            self.retryAt = nil
            self:Next()
        end)
    end
end

local lootScanDelays = { .05, .15, .35, .75, 2 }

function A:ScanAfterLoot()
    if self.lootScan then record("scan already queued") return end
    record("scan queued")
    local scan = 1
    local function check()
        if self.lootScan ~= check then return end
        self:Next()
        if not self.pending and scan < #lootScanDelays then
            scan = scan + 1
            C_Timer.After(lootScanDelays[scan], check)
        else
            self.lootScan = nil
        end
    end
    self.lootScan = check
    C_Timer.After(lootScanDelays[scan], check)
end

function A:WaitForQuickLoot()
    local settings = EllesmereUIDB
    if not settings or not settings.quickLoot or not GetNumLootItems
        or (IsShiftKeyDown and IsShiftKeyDown()) then return end
    local count = GetNumLootItems()
    if count <= 0 then return end
    -- EllesmereUI queues LootSlot at 50 ms intervals from LOOT_READY.
    local delay = .05 * (count + 1)
    local deadline = GetTime() + delay
    self.quickLootUntil = deadline
    C_Timer.After(delay, function()
        if self.quickLootUntil ~= deadline then return end
        self.quickLootUntil = nil
        self:Next()
    end)
end

function A:Apply(enabled)
    if not self.events then
        self.events = CreateFrame("Frame")
        self.events:SetScript("OnEvent", function(_, event, unit, ...)
            if event == "UI_ERROR_MESSAGE" or event == "ADDON_ACTION_BLOCKED" or event == "ADDON_ACTION_FORBIDDEN" then
                if self.lastOpenAt and GetTime() - self.lastOpenAt <= 1 then
                    local detail = ...
                    if not issecretvalue or not issecretvalue(detail) then record(event .. " " .. tostring(detail or "")) end
                end
                return
            end
            record(event)
            if event == "LOOT_READY" then
                self:WaitForQuickLoot()
                return
            elseif event == "LOOT_OPENED" then
                self.lootOpenedAt = GetTime()
                return
            elseif event == "LOOT_CLOSED" then
                self.lootOpenedAt = nil
            end
            if event == "LOOT_CLOSED" or event == "LOOT_SLOT_CLEARED" or event == "CHAT_MSG_LOOT" or event == "BAG_UPDATE"
                or (event == "UNIT_SPELLCAST_CHANNEL_STOP" and unit == "player") then
                -- Bag slots and the loot window can settle after these events fire.
                self:ScanAfterLoot()
            else
                self:Next()
            end
        end)
    end
    self.events:UnregisterAllEvents()
    if enabled then
        Q.Listen(self.events, "UI_ERROR_MESSAGE", "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN", "CHAT_MSG_LOOT", "BAG_UPDATE", "BAG_UPDATE_DELAYED", "ITEM_LOCK_CHANGED", "LOOT_READY", "LOOT_OPENED", "LOOT_SLOT_CLEARED", "LOOT_CLOSED", "PLAYER_REGEN_ENABLED", "MERCHANT_CLOSED",
            "BANKFRAME_CLOSED", "MAIL_CLOSED", "TRADE_CLOSED", "AUCTION_HOUSE_CLOSED", "PLAYER_ALIVE", "UNIT_SPELLCAST_STOP",
            "UNIT_SPELLCAST_CHANNEL_STOP", "GET_ITEM_INFO_RECEIVED", "ITEM_DATA_LOAD_RESULT", "GUILDBANKFRAME_CLOSED")
        C_Timer.After(.3, function() self:Next() end)
    else
        self.pending, self.retryAt, self.lootScan, self.lootOpenedAt, self.quickLootUntil = nil, nil, nil, nil, nil
        self.retries = {}
        self.gamepadTest = nil
    end
end
