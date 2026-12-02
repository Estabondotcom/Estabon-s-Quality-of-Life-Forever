local _, Q = ...
local T = { states = {}, hookedTips = {} }
Q.Register("tooltips", "Hover tooltips", { cursor = false, scale = 1 }, T)

local function public(value)
    return not issecretvalue or not issecretvalue(value)
end

local tooltipNames = { "GameTooltip", "AuraButtonTooltip", "ShoppingTooltip1", "ShoppingTooltip2", "ShoppingTooltip3" }

local function isPrimary(tip)
    return tip and (tip == GameTooltip or tip == AuraButtonTooltip)
end

local function isComparison(tip)
    return tip and (tip == ShoppingTooltip1 or tip == ShoppingTooltip2 or tip == ShoppingTooltip3)
end

local function restoreAnchor(tip, state)
    if not state.anchor then return end
    local anchor, points = state.anchor, state.points
    state.anchor, state.points = nil, nil
    tip:SetAnchorType(anchor)
    if anchor == "ANCHOR_NONE" and points and #points > 0 then
        tip:ClearAllPoints()
        for _, point in ipairs(points) do tip:SetPoint(unpack(point)) end
    end
end

function T:Restore(tip, ownerChanged)
    local state = self.states[tip]
    if not state then return end
    self.states[tip] = nil
    if tip.IsForbidden and tip:IsForbidden() then return end
    if not ownerChanged then restoreAnchor(tip, state) end
    if state.appliedScale and tip:GetScale() == state.appliedScale then tip:SetScale(state.scale) end
end

function T:ApplyToHover(tip)
    local primary = isPrimary(tip)
    if not primary and not isComparison(tip) then return end
    if not Q.character or not Q.Enabled("tooltips") then return end
    if tip.IsForbidden and tip:IsForbidden() then return end
    local cfg = Q.Config("tooltips")
    local scale = math.max(.5, math.min(2, tonumber(cfg.scale) or 1))
    -- A comparison tooltip hosted by the main tooltip inherits its scale.
    if not primary and isPrimary(tip:GetParent()) then scale = 1 end
    local state = self.states[tip]
    if not state then
        local originalScale = tip:GetScale()
        if not public(originalScale) or type(originalScale) ~= "number" then return end
        state = { scale = originalScale }
        self.states[tip] = state
    end
    local adjusted = state.scale * scale
    if tip:GetScale() ~= adjusted then tip:SetScale(adjusted) end
    state.appliedScale = adjusted

    if not primary or not cfg.cursor then
        restoreAnchor(tip, state)
        return
    end
    local current = tip:GetAnchorType()
    if not public(current) or type(current) ~= "string" or current == "ANCHOR_CURSOR_RIGHT" then return end
    if not state.anchor then
        state.anchor = current
        if current == "ANCHOR_NONE" then
            state.points = {}
            for i = 1, tip:GetNumPoints() do
                state.points[i] = { tip:GetPoint(i) }
            end
        end
    end
    tip:SetAnchorType("ANCHOR_CURSOR_RIGHT")
end

function T:Preview(holder)
    if not self.preview then
        self.preview = CreateFrame("GameTooltip", "EstabonsQoLUnitTooltipPreview", holder, "GameTooltipTemplate")
        self.preview:EnableMouse(false)
    end
    local sample = self.preview
    if sample:GetParent() ~= holder then
        sample:SetParent(holder)
    end
    local live = self.states[GameTooltip]
    local scale = live and live.scale or (GameTooltip and GameTooltip:GetScale()) or 1
    sample:SetScale(scale * Q.Config("tooltips").scale)
    sample:SetOwner(holder, "ANCHOR_NONE")
    sample:ClearAllPoints()
    sample:SetPoint("CENTER", holder, "CENTER", 0, 0)
    sample:ClearLines()
    sample:AddLine("Example unit", 1, 1, 1)
    sample:AddLine("Level 60 Humanoid")
    sample:AddLine("Friendly")
    sample:Show()
end

function T:HookTooltip(tip)
    if not tip or self.hookedTips[tip] or (tip.IsForbidden and tip:IsForbidden()) then return end
    self.hookedTips[tip] = true
    tip:HookScript("OnShow", function() self:ApplyToHover(tip) end)
    tip:HookScript("OnHide", function() self:Restore(tip) end)
    if tip.HasScript and tip:HasScript("OnTooltipCleared") then
        tip:HookScript("OnTooltipCleared", function() self:Restore(tip) end)
    end
    if hooksecurefunc then
        hooksecurefunc(tip, "SetOwner", function() self:Restore(tip, true) end)
    end
end

function T:Apply(enabled)
    if not enabled then
        for tip in pairs(self.states) do self:Restore(tip) end
        return
    end
    local processor = TooltipDataProcessor
    if not self.hookedData and processor and processor.AddTooltipPostCall and processor.AllTypes ~= nil then
        self.hookedData = true
        processor.AddTooltipPostCall(processor.AllTypes, function(tip)
            if not Q.Enabled("tooltips") or (not isPrimary(tip) and not isComparison(tip)) then return end
            self:HookTooltip(tip)
            self:ApplyToHover(tip)
        end)
    end
    for _, name in ipairs(tooltipNames) do
        local tip = _G[name]
        if tip then
            self:HookTooltip(tip)
            if self.states[tip] or tip:IsShown() then self:ApplyToHover(tip) end
        end
    end
end
