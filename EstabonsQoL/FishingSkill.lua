local _, Q = ...
local skillID = 356

local function number(value)
    return type(value) == "number" and not (issecretvalue and issecretvalue(value))
end

local function displayName(value)
    if type(value) == "string" and not (issecretvalue and issecretvalue(value)) then return value end
end

local function read(reader, ...)
    if not reader then return end
    local ok, value = pcall(reader, ...)
    if ok and not (issecretvalue and issecretvalue(value)) then return value end
end

function Q.ReadFishingSkill()
    local base
    local function snapshot(rank, modifier)
        if not number(rank) or rank <= 0 then return end
        base = base or rank
        if number(modifier) then return rank, modifier end
    end

    -- Each API reports a total modifier. Use one complete snapshot to avoid counting a bonus twice.
    local info = read(C_TradeSkillUI and C_TradeSkillUI.GetProfessionInfoBySkillLineID, skillID)
    local rank, bonus
    if type(info) == "table" then
        rank, bonus = snapshot(info.skillLevel, info.skillModifier)
        if rank then return rank, bonus end
    end
    local api = C_SkillInfo
    info = read(api and api.GetSkillLineInfoByID, skillID)
    local name = type(info) == "table" and displayName(info.name)
    if type(info) == "table" then
        rank, bonus = snapshot(info.rank, info.modifier)
        if rank then return rank, bonus end
    end

    name = name or read(C_Spell and C_Spell.GetSpellName, 7620) or read(GetSpellInfo, 7620) or "Fishing"
    local count = read(api and api.GetNumSkillLines) or read(GetNumSkillLines) or 0
    for i = 1, count do
        local line = read(api and api.GetSkillLineInfo, i)
        if type(line) == "table" and not line.isHeader and ((number(line.skillID) and line.skillID == skillID) or displayName(line.name) == name) then
            rank, bonus = snapshot(line.rank, line.modifier)
            if rank then return rank, bonus end
        end
        if GetSkillLineInfo then
            local ok, label, header, _, legacyRank, _, modifier = pcall(GetSkillLineInfo, i)
            if ok and not header and displayName(label) == name then
                rank, bonus = snapshot(legacyRank, modifier)
                if rank then return rank, bonus end
            end
        end
    end

    if GetProfessions and GetProfessionInfo then
        local professions = { pcall(GetProfessions) }
        for i = 2, 7 do
            if professions[1] and number(professions[i]) then
                local ok, label, _, professionRank, _, _, _, id, modifier = pcall(GetProfessionInfo, professions[i])
                if ok and ((number(id) and id == skillID) or displayName(label) == name) then
                    rank, bonus = snapshot(professionRank, modifier)
                    if rank then return rank, bonus end
                end
            end
        end
    end
    return base
end

-- Zone thresholds documented by the supplied Forever Fishing field guide.
-- Map IDs keep ordinary zone lookup independent of the client's language.
local mapZones = {
    { 1, 25, { 1411, 1412, 1420, 1426, 1429, 1438 } },
    { 1, 75, { 1413, 1421, 1432, 1436, 1439, 1453, 1454, 1455, 1456, 1457, 1458 } },
    { 55, 150, { 1424, 1431, 1433, 1437, 1440, 1442 } },
    { 130, 225, { 1416, 1417, 1434, 1435, 1441, 1443, 1445 } },
    { 205, 300, { 1422, 1425, 1444, 1446, 1447, 1448, 1449, 1450 } },
    { 330, 425, { 1423, 1452 } },
}
local maps = {}
for _, tier in ipairs(mapZones) do
    for _, id in ipairs(tier[3]) do maps[id] = tier end
end

local zoneNames = {
    [1] = { "Durotar", "Mulgore", "Tirisfal Glades", "Dun Morogh", "Elwynn Forest", "Teldrassil" },
    [2] = { "The Barrens", "Silverpine Forest", "Loch Modan", "Westfall", "Darkshore", "Stormwind City",
        "Orgrimmar", "Ironforge", "Thunder Bluff", "Darnassus", "Undercity" },
    [3] = { "Hillsbrad Foothills", "Duskwood", "Redridge Mountains", "Wetlands", "Ashenvale", "Stonetalon Mountains" },
    [4] = { "Alterac Mountains", "Arathi Highlands", "Stranglethorn Vale", "Swamp of Sorrows",
        "Thousand Needles", "Desolace", "Dustwallow Marsh" },
    [5] = { "Western Plaguelands", "The Hinterlands", "Feralas", "Tanaris", "Azshara", "Felwood", "Un'Goro Crater", "Moonglade" },
    [6] = { "Eastern Plaguelands", "Winterspring" },
}
local names = {}
for i, list in ipairs(zoneNames) do
    for _, name in ipairs(list) do names[name] = mapZones[i] end
end

local places = {
    ["Zephras Isle"] = { 1, 25 },
    ["Blackfathom Deeps"] = { 1, 75 },
    ["Wailing Caverns"] = { 1, 75 },
    ["Zul'Gurub"] = { 330, 425 },
    ["Bay of Storms"] = { 330, 425 },
    ["Hetaera's Clutch"] = { 330, 425 },
    ["Scalebeard's Cave"] = { 330, 425 },
    ["Jademir Lake"] = { 330, 425 },
    ["Jaguero Isle"] = { 205, 300 },
}

function Q.ReadFishingArea()
    local zone = read(GetRealZoneText) or read(GetZoneText)
    local subzone = read(GetSubZoneText)
    local specific = places[subzone] or places[zone]
    if specific then return specific[1], specific[2] end
    local map = C_Map
    local id = read(map and map.GetBestMapForUnit, "player")
    for _ = 1, 8 do
        if not id or id == 0 then break end
        local tier = maps[id]
        if tier then return tier[1], tier[2] end
        local info = read(map and map.GetMapInfo, id)
        if type(info) ~= "table" then break end
        local place = places[info.name]
        if place then return place[1], place[2] end
        if info.parentMapID == id then break end
        id = info.parentMapID
    end
    local tier = names[zone]
    if tier then return tier[1], tier[2] end
end
