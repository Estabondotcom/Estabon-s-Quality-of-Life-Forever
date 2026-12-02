local _, Q = ...
local A = { retries = {} }
Q.Register("containers", "Automatic containers", { clam = true, crate = true, lockbox = true, pouch = true, fish = true, other = true }, A)
local clams = { [7973] = true, [5524] = true, [5523] = true, [15874] = true, [24476] = true }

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

-- Adapted from FlareUI Bags.AutoOpen, MIT, copyright 2026 Malkkav.
local function blocked()
    if InCombatLockdown() or UnitIsDeadOrGhost("player")
        or (InputUtil and InputUtil.IsGamepadUIEnabled and InputUtil.IsGamepadUIEnabled())
        or Q.modules.fishing.active or UnitCastingInfo("player") or UnitChannelInfo("player")
        or (SpellIsTargeting and SpellIsTargeting()) or GetCursorInfo() then return true end
    for _, name in ipairs({ "MerchantFrame", "BankFrame", "MailFrame", "TradeFrame", "AuctionHouseFrame", "AuctionFrame", "GuildBankFrame", "LootFrame" }) do
        local frame = _G[name]
        if frame and frame:IsShown() then return true end
    end
    local free = 0
    for bag = 0, NUM_BAG_SLOTS or 4 do
        local slots, family = C_Container.GetContainerNumFreeSlots(bag)
        if (family or 0) == 0 then free = free + (slots or 0) end
    end
    return free == 0
end

local retryDelays = { 1, 3, 8 }

local function unchanged(info, item, count)
    return info and info.itemID == item and (info.stackCount or 1) == count
end

function A:Next()
    if not Q.Enabled("containers") or not C_Container then return end
    local pending = self.pending
    if pending then
        local info = C_Container.GetContainerItemInfo(pending.bag, pending.slot)
        if unchanged(info, pending.item, pending.count) then return end
        self.retries[pending.key], self.pending = nil, nil
    end
    if blocked() then return end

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
        local kind = id and info.hasLoot == true and not info.isLocked and category(id)
        if not kind or not cfg[kind] then return end
        if retry and not retry.at then return end
        if retry and retry.at > now then
            nextRetry = math.min(nextRetry or retry.at, retry.at)
            return
        end

        local attempt = { item = id, count = count, bag = bag, slot = slot, key = key, failures = retry and retry.failures or 0 }
        self.pending = attempt
        C_Container.UseContainerItem(bag, slot)
        C_Timer.After(.65, function()
            if self.pending ~= attempt then return end
            self.pending = nil
            local after = C_Container.GetContainerItemInfo(bag, slot)
            if unchanged(after, id, count) then
                attempt.failures = attempt.failures + 1
                local delay = retryDelays[attempt.failures]
                attempt.at = delay and GetTime() + delay or nil
                self.retries[key] = attempt
            else
                self.retries[key] = nil
            end
            self:Next()
        end)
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

function A:Apply(enabled)
    if not self.events then
        self.events = CreateFrame("Frame")
        self.events:SetScript("OnEvent", function() self:Next() end)
    end
    self.events:UnregisterAllEvents()
    if enabled then
        Q.Listen(self.events, "BAG_UPDATE_DELAYED", "ITEM_LOCK_CHANGED", "LOOT_CLOSED", "PLAYER_REGEN_ENABLED", "MERCHANT_CLOSED",
            "BANKFRAME_CLOSED", "MAIL_CLOSED", "TRADE_CLOSED", "AUCTION_HOUSE_CLOSED", "PLAYER_ALIVE", "UNIT_SPELLCAST_STOP",
            "UNIT_SPELLCAST_CHANNEL_STOP", "GET_ITEM_INFO_RECEIVED")
        C_Timer.After(.3, function() self:Next() end)
    else
        self.pending, self.retryAt, self.retries = nil, nil, {}
    end
end
