local _, Q = ...
local X = { minHeight = 10, maxHeight = 40 }
Q.Register("xp", "Experience bar", { width = 440, height = 31, rate = true, eta = true, kills = true, sources = true, rested = true,
    barR = .26, barG = .56, barB = .88, texture = "Interface\\TARGETINGFRAME\\UI-StatusBar" }, X)

local function refresh(self)
    local max = UnitXPMax("player")
    local enabled = Q.Enabled("xp") and max > 0
        and not (IsXPUserDisabled and IsXPUserDisabled())
        and not (IsPlayerAtEffectiveMaxLevel and IsPlayerAtEffectiveMaxLevel())
    self.frame:SetShown(enabled)
    if not enabled then return end
    local xp, cfg = UnitXP("player"), Q.Config("xp")
    local rest = cfg.rested and (GetXPExhaustion() or 0) or 0
    self.bar:SetMinMaxValues(0, max)
    self.bar:SetValue(xp)
    self.rest:SetMinMaxValues(0, max)
    self.rest:SetValue(math.min(xp + rest, max))
    local remaining = max - xp
    local rate = self.gained * 3600 / math.max(1, self.session:Time())
    local fields = {}
    if cfg.rested and rest > 0 then fields[#fields + 1] = ("Rested %d"):format(rest) end
    if cfg.rate then fields[#fields + 1] = ("%.0f XP/hr"):format(rate) end
    if cfg.eta and rate > 0 then fields[#fields + 1] = SecondsToTime(remaining * 3600 / rate) .. " to level" end
    if cfg.kills and self.sampleXP > 0 then
        fields[#fields + 1] = ("~%d kills"):format(math.ceil(remaining * #self.samples / self.sampleXP))
    end
    if cfg.sources then fields[#fields + 1] = ("%d quest / %d kill XP"):format(self.questXP, self.killXP) end
    self.title:SetText(("%d / %d XP   (%.1f%%)"):format(xp, max, xp / max * 100))
    self.detail:SetText(table.concat(fields, "  •  "))
end

function X:Reset(stat)
    if not self.session then return end
    local resetRate = not stat or stat == "rate"
    local resume = Q.Enabled("xp") and not self.session.started
    if resetRate then
        self.session:Reset()
        self.gained = 0
    end
    if resetRate or resume then
        self.level, self.xp, self.max = UnitLevel("player"), UnitXP("player"), UnitXPMax("player")
    end
    if resume then self.session:Toggle() end
    if not stat or stat == "kills" then
        self.killXP, self.sampleXP, self.samples = 0, 0, {}
    end
    if not stat or stat == "quests" then
        self.questXP = 0
    end
    refresh(self)
end

local function resetMenu(self)
    if not MenuUtil or not MenuUtil.CreateContextMenu then return end
    MenuUtil.CreateContextMenu(self.frame, function(_, menu)
        menu:CreateTitle("Reset XP statistics")
        menu:CreateButton("Reset XP per hour", function() self:Reset("rate") end)
        menu:CreateButton("Reset kills", function() self:Reset("kills") end)
        menu:CreateButton("Reset quests", function() self:Reset("quests") end)
        menu:CreateDivider()
        menu:CreateButton("Reset all", function() self:Reset() end)
    end)
end

function X:Apply(enabled)
    if not self.frame and not enabled then return end
    if not self.frame then
        self.frame = Q.Panel("xp", 440, 31, -65)
        self.frame:SetScript("OnMouseUp", function(_, button)
            if button == "RightButton" then resetMenu(self) end
        end)
        self.rest = CreateFrame("StatusBar", nil, self.frame)
        self.rest:SetAllPoints()
        self.bar = CreateFrame("StatusBar", nil, self.frame)
        self.bar:SetAllPoints()
        self.bar:SetFrameLevel(self.rest:GetFrameLevel() + 1)
        self.title, self.detail = Q.Text(self.bar), Q.Text(self.bar)
        self.title:SetPoint("CENTER")
        self.detail:SetPoint("TOP", self.bar, "BOTTOM", 0, -5)
        self.session = Q.Session()
        self:Reset()
        self.frame:SetScript("OnEvent", function(_, event, message, reward)
            if self.session.started then
                if event == "PLAYER_XP_UPDATE" and (not message or message == "player") then
                    local level, xp = UnitLevel("player"), UnitXP("player")
                    local delta = level > self.level and (self.max - self.xp + xp) or xp - self.xp
                    self.gained = self.gained + math.max(0, delta)
                    self.level, self.xp, self.max = level, xp, UnitXPMax("player")
                elseif event == "QUEST_TURNED_IN" then
                    self.questXP = self.questXP + (tonumber(reward) or 0)
                elseif event == "CHAT_MSG_COMBAT_XP_GAIN" then
                    local gain = tonumber((Q.Match("COMBATLOG_XPGAIN_FIRSTPERSON", message, true)))
                        or tonumber((select(2, Q.Match("COMBATLOG_XPGAIN_FIRSTPERSON", message, true))))
                    if gain and gain > 0 then
                        table.insert(self.samples, gain)
                        self.killXP, self.sampleXP = self.killXP + gain, self.sampleXP + gain
                        if #self.samples > 20 then self.sampleXP = self.sampleXP - table.remove(self.samples, 1) end
                    end
                end
            elseif event == "PLAYER_XP_UPDATE" and (not message or message == "player") then
                self.level, self.xp, self.max = UnitLevel("player"), UnitXP("player"), UnitXPMax("player")
            end
            refresh(self)
        end)
    end
    self.frame:UnregisterAllEvents()
    if self.clock then self.clock:Cancel() self.clock = nil end
    if enabled then
        if self.disabledRunning then self.session:Toggle() self.disabledRunning = nil end
        self.level, self.xp, self.max = UnitLevel("player"), UnitXP("player"), UnitXPMax("player")
        Q.Listen(self.frame, "PLAYER_XP_UPDATE", "CHAT_MSG_COMBAT_XP_GAIN", "QUEST_TURNED_IN", "UPDATE_EXHAUSTION", "PLAYER_LEVEL_UP", "DISABLE_XP_GAIN", "ENABLE_XP_GAIN")
        self.clock = C_Timer.NewTicker(1, function() if self.frame:IsShown() then refresh(self) end end)
    elseif self.session.started then
        self.session:Toggle()
        self.disabledRunning = true
    end
    local cfg = Q.Config("xp")
    cfg.height = math.max(self.minHeight, math.min(self.maxHeight, tonumber(cfg.height) or self.defaults.height))
    Q.Style(self.frame, "xp", 440, 31, -65)
    self.frame:EnableMouse(true)
    if self.frame.SetPassThroughButtons then
        if Q.unlocked then self.frame:SetPassThroughButtons()
        else self.frame:SetPassThroughButtons("LeftButton") end
    end
    -- Reset the status texture before switching between a solid tint and a gradient.
    local fill = self.bar:GetStatusBarTexture()
    if fill and fill.SetGradient and CreateColor then
        Q.Gradient(fill, "HORIZONTAL", { 1, 1, 1, 1 }, { 1, 1, 1, 1 })
    end
    self.bar:SetStatusBarTexture(cfg.texture)
    self.rest:SetStatusBarTexture(cfg.texture)
    if cfg.barGradient then
        self.bar:SetStatusBarColor(1, 1, 1)
        local texture = self.bar:GetStatusBarTexture()
        if texture then
            Q.Gradient(texture, cfg.barDirection or "HORIZONTAL", { cfg.barR, cfg.barG, cfg.barB, 1 },
                { cfg.barEndR or .55, cfg.barEndG or .32, cfg.barEndB or .9, 1 })
        end
    else
        self.bar:SetStatusBarColor(cfg.barR, cfg.barG, cfg.barB)
    end
    self.rest:SetStatusBarColor(cfg.restR or .46, cfg.restG or .63, cfg.restB or .85, cfg.restAlpha or .48)
    Q.Font(self.title, cfg)
    Q.Font(self.detail, cfg)
    refresh(self)
end
