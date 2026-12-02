local _, Q = ...
local A = { skipped = {} }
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

function A:Next()
    if not Q.Enabled("containers") or self.busy or not C_Container or blocked() then return end
    local cfg = Q.Config("containers")
    Q.BagItems(function(info, bag, slot)
        local id = info.itemID
        local kind = id and info.hasLoot == true and not info.isLocked and not self.skipped[id] and category(id)
        if not kind or not cfg[kind] then return end
        self.busy = true
        local count = info.stackCount or 1
        C_Container.UseContainerItem(bag, slot)
        C_Timer.After(.65, function()
            self.busy = nil
            local after = C_Container.GetContainerItemInfo(bag, slot)
            if after and after.itemID == id and (after.stackCount or 1) >= count then self.skipped[id] = true end
            self:Next()
        end)
        return true
    end)
end

function A:Apply(enabled)
    if not self.events then
        self.events = CreateFrame("Frame")
        self.events:SetScript("OnEvent", function() self:Next() end)
    end
    self.events:UnregisterAllEvents()
    if enabled then
        Q.Listen(self.events, "BAG_UPDATE_DELAYED", "LOOT_CLOSED", "PLAYER_REGEN_ENABLED", "MERCHANT_CLOSED",
            "BANKFRAME_CLOSED", "MAIL_CLOSED", "TRADE_CLOSED", "AUCTION_HOUSE_CLOSED", "UNIT_SPELLCAST_STOP",
            "UNIT_SPELLCAST_CHANNEL_STOP", "GET_ITEM_INFO_RECEIVED")
        C_Timer.After(.3, function() self:Next() end)
    end
end
