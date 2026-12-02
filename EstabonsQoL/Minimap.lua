local _, Q = ...
local button

local function place()
    local radians = math.rad(tonumber(Q.character.minimapAngle) or 225)
    local x, y = math.cos(radians), math.sin(radians)
    if GetMinimapShape and GetMinimapShape() == "SQUARE" then
        local edge = math.max(math.abs(x), math.abs(y))
        x, y = x / edge, y / edge
    end
    button:ClearAllPoints()
    button:SetPoint("CENTER", Minimap, "CENTER", x * (Minimap:GetWidth() / 2 + 3), y * (Minimap:GetHeight() / 2 + 3))
end

local function followCursor()
    local x, y = GetCursorPosition()
    local scale = Minimap:GetEffectiveScale()
    local cx, cy = Minimap:GetCenter()
    if not cx or not cy or scale <= 0 then return end
    x, y = x / scale - cx, y / scale - cy
    if math.abs(x) + math.abs(y) < 1 then return end
    Q.character.minimapAngle = math.deg(math.atan2(y, x)) % 360
    place()
end

function Q.RefreshMinimapButton()
    if not Minimap then return end
    if not button then
        button = CreateFrame("Button", "ForeverQoLMinimapButton", Minimap)
        button:SetSize(30, 30)
        button:SetFrameLevel(Minimap:GetFrameLevel() + 5)
        button:RegisterForClicks("LeftButtonUp")
        button:RegisterForDrag("LeftButton")

        local background = button:CreateTexture(nil, "BACKGROUND")
        background:SetTexture(136467)
        background:SetSize(23, 23)
        background:SetPoint("CENTER")
        local icon = button:CreateTexture(nil, "ARTWORK")
        icon:SetTexture("Interface\\Icons\\INV_Misc_Gear_01")
        icon:SetSize(18, 18)
        icon:SetPoint("CENTER")
        icon:SetTexCoord(.08, .92, .08, .92)
        local ring = button:CreateTexture(nil, "OVERLAY")
        ring:SetTexture(136430)
        ring:SetSize(50, 50)
        ring:SetPoint("TOPLEFT")
        button:SetHighlightTexture(136477)

        button:SetScript("OnClick", function() Q.OpenSettings() end)
        button:SetScript("OnDragStart", function(self) self:SetScript("OnUpdate", followCursor) end)
        button:SetScript("OnDragStop", function(self) followCursor() self:SetScript("OnUpdate", nil) end)
        button:SetScript("OnHide", function(self) self:SetScript("OnUpdate", nil) end)
        button:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_LEFT")
            GameTooltip:SetText(Q.AddonTitle)
            GameTooltip:AddLine("Click to open settings. Drag to move.", 1, 1, 1)
            GameTooltip:Show()
        end)
        button:SetScript("OnLeave", function() GameTooltip:Hide() end)
        Minimap:HookScript("OnSizeChanged", place)
    end
    place()
    button:SetShown(Q.character.showMinimapButton ~= false)
end
