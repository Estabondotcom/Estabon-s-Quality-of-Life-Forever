local _, Q = ...
local X = { minHeight = 10, maxHeight = 40 }
Q.Register("xp", "Experience bar", { width = 440, height = 31, mode = "xp", showLevels = false, rate = true, eta = true, kills = true, sources = true, rested = true,
    barR = .26, barG = .56, barB = .88, texture = "Interface\\TARGETINGFRAME\\UI-StatusBar" }, X)

local standings = { "Hated", "Hostile", "Unfriendly", "Neutral", "Friendly", "Honored", "Revered", "Exalted" }

local function factionData(name, reaction, low, high, current)
    if name and reaction then
        return { name = name, reaction = reaction, currentReactionThreshold = low,
            nextReactionThreshold = high, currentStanding = current }
    end
end

local function reputation()
    local api = C_Reputation
    local recent = Q.character.lastReputationFaction
    if recent then
        local count = api and api.GetNumFactions or GetNumFactions
        for index = 1, count and count() or 0 do
            local faction
            if api and api.GetFactionDataByIndex then
                faction = api.GetFactionDataByIndex(index)
            elseif GetFactionInfo then
                local name, _, reaction, low, high, current, _, _, header, hasRep = GetFactionInfo(index)
                if not header or hasRep then faction = factionData(name, reaction, low, high, current) end
            end
            if faction and faction.name == recent and (not faction.isHeader or faction.isHeaderWithRep) then
                return faction
            end
        end
    end
    if api and api.GetWatchedFactionData then return api.GetWatchedFactionData() end
    if GetWatchedFactionInfo then return factionData(GetWatchedFactionInfo()) end
end

local function refreshReputation(self)
    self.frame:SetShown(Q.Enabled("xp"))
    self.detail:SetText("")
    if not Q.Enabled("xp") then return end
    local faction = reputation()
    if not faction then
        self.bar:SetMinMaxValues(0, 1)
        self.bar:SetValue(0)
        self.title:SetText("Gain reputation or watch a faction")
        return
    end
    local rank = faction.reaction or 0
    local standing = _G["FACTION_STANDING_LABEL" .. rank] or standings[rank] or ""
    if faction.reaction then
        local pronoun = UnitSex and UnitSex("player")
        local localized = GetText and pronoun and GetText("FACTION_STANDING_LABEL" .. rank, pronoun)
        if localized and localized ~= "" then standing = localized end
    end
    local low = faction.currentReactionThreshold or 0
    local required = (faction.nextReactionThreshold or low) - low
    local progress = math.max(0, math.min(required, (faction.currentStanding or low) - low))
    local capped = rank >= 8 or required <= 0
    self.bar:SetMinMaxValues(0, capped and 1 or required)
    self.bar:SetValue(capped and 1 or progress)
    local value = capped and "Max rank" or ("%d / %d"):format(progress, required)
    self.title:SetText(("%s • %s • %s"):format(faction.name, standing, value))
end

local function refresh(self)
    local cfg = Q.Config("xp")
    local isRep = cfg.mode == "reputation"
    local showLevels = not isRep and cfg.showLevels
    self.currentLevel:SetShown(showLevels)
    self.nextLevel:SetShown(showLevels)
    self.rest:SetShown(not isRep)
    if isRep then refreshReputation(self) return end
    local max = UnitXPMax("player")
    local enabled = Q.Enabled("xp") and max > 0
        and not (IsXPUserDisabled and IsXPUserDisabled())
        and not (IsPlayerAtEffectiveMaxLevel and IsPlayerAtEffectiveMaxLevel())
    self.frame:SetShown(enabled)
    if not enabled then return end
    local xp = UnitXP("player")
    if showLevels then
        local level = UnitLevel("player")
        self.currentLevel:SetText(tostring(level))
        self.nextLevel:SetText(tostring(level + 1))
    end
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
    local resume = Q.Enabled("xp") and Q.Config("xp").mode ~= "reputation" and not self.session.started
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
    Q.TogglePicker(self.frame, 190, {
        { label = "Reset XP per hour", action = function() self:Reset("rate") end },
        { label = "Reset kills", action = function() self:Reset("kills") end },
        { label = "Reset quests", action = function() self:Reset("quests") end },
        { label = "Reset all", action = function() self:Reset() end },
    })
end

function X:Apply(enabled)
    if not self.frame and not enabled then return end
    if not self.frame then
        self.frame = Q.Panel("xp", 440, 31, -65)
        self.frame:SetScript("OnMouseUp", function(_, button)
            if button == "RightButton" and Q.Config("xp").mode ~= "reputation" then resetMenu(self) end
        end)
        self.rest = CreateFrame("StatusBar", nil, self.frame)
        self.rest:SetAllPoints()
        self.bar = CreateFrame("StatusBar", nil, self.frame)
        self.bar:SetAllPoints()
        self.bar:SetFrameLevel(self.rest:GetFrameLevel() + 1)
        self.title, self.detail = Q.Text(self.bar), Q.Text(self.bar)
        self.title:SetPoint("CENTER")
        self.currentLevel, self.nextLevel = Q.Text(self.bar), Q.Text(self.bar)
        self.currentLevel:SetPoint("LEFT", self.bar, "LEFT", 5, 0)
        self.nextLevel:SetPoint("RIGHT", self.bar, "RIGHT", -5, 0)
        self.detail:SetPoint("TOP", self.bar, "BOTTOM", 0, -5)
        self.session = Q.Session()
        self:Reset()
        self.frame:SetScript("OnEvent", function(_, event, message, reward)
            if Q.Config("xp").mode == "reputation" then
                if event == "CHAT_MSG_COMBAT_FACTION_CHANGE" and type(message) == "string" then
                    local faction = Q.Match("FACTION_STANDING_INCREASED", message)
                    if faction then Q.character.lastReputationFaction = faction end
                end
                refresh(self)
                return
            end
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
    local cfg = Q.Config("xp")
    local isRep = cfg.mode == "reputation"
    if enabled and not isRep then
        if self.disabledRunning then self.session:Toggle() self.disabledRunning = nil end
        self.level, self.xp, self.max = UnitLevel("player"), UnitXP("player"), UnitXPMax("player")
        Q.Listen(self.frame, "PLAYER_XP_UPDATE", "CHAT_MSG_COMBAT_XP_GAIN", "QUEST_TURNED_IN", "UPDATE_EXHAUSTION", "PLAYER_LEVEL_UP", "DISABLE_XP_GAIN", "ENABLE_XP_GAIN")
        self.clock = C_Timer.NewTicker(1, function() if self.frame:IsShown() then refresh(self) end end)
    elseif self.session.started then
        self.session:Toggle()
        self.disabledRunning = true
    end
    if enabled and isRep then
        Q.Listen(self.frame, "UPDATE_FACTION", "CHAT_MSG_COMBAT_FACTION_CHANGE", "PLAYER_ENTERING_WORLD")
    end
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
    local levelStyle = {
        font = cfg.font, fontSize = math.min(cfg.fontSize or 13, cfg.height, 16),
        red = cfg.red, green = cfg.green, blue = cfg.blue,
    }
    Q.Font(self.currentLevel, levelStyle)
    Q.Font(self.nextLevel, levelStyle)
    local showLevels = not isRep and cfg.showLevels
    self.title:ClearAllPoints()
    self.title:SetWordWrap(not showLevels)
    if showLevels then
        self.title:SetPoint("LEFT", self.bar, "LEFT", 32, 0)
        self.title:SetPoint("RIGHT", self.bar, "RIGHT", -32, 0)
    else
        self.title:SetPoint("CENTER")
    end
    refresh(self)
end
