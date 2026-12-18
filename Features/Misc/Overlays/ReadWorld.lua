local Safe = require("Core/Safe")
local GameText = require("Utils/GameText")
local Context = require("Features/Misc/Overlays/Context")
local Format = require("Features/Misc/Overlays/Format")

local ReadWorld = {}

local PARENT_DEPTH = 3
local PEOPLE_REACH = 30
local ZONE_RESTRICTED = 3
local ZONE_DANGEROUS = 4

local function District()
    local prevention = Context.System("PreventionSystem")
    return prevention and Safe.Call(function() return prevention:GetCurrentDistrict():GetDistrictRecord() end)
end

local function DistrictName(record)
    local key = Safe.Call(function() return record:LocalizedName() end)
    return GameText.Get(key, "") or ""
end

local function Faction(record)
    local key = Safe.Call(function() return record:LocalizedName() end)
    local text = key and GameText.FromName(key, "") or ""
    if text == GameText.MISSING then return "" end
    return text
end

ReadWorld.Faction = Faction

local function Area()
    local record = District()
    if not record then return Format.Word("unknown") end

    local text = DistrictName(record)
    local parent = Safe.Call(function() return record:ParentDistrict() end)
    local depth = 0
    while parent and depth < PARENT_DEPTH do
        local up = DistrictName(parent)
        if up ~= "" then text = up .. " / " .. text end
        parent = Safe.Call(function() return parent:ParentDistrict() end)
        depth = depth + 1
    end
    if text == "" then return Format.Word("unknown") end
    return text
end

local function Gangs()
    local record = District()
    if not record then return "-" end

    local depth = 0
    while record and (Safe.Call(function() return record:GetGangsCount() end) or 0) == 0 and depth < PARENT_DEPTH do
        record = Safe.Call(function() return record:ParentDistrict() end)
        depth = depth + 1
    end
    if not record then return Format.Word("none") end

    local names = {}
    for index = 0, (Safe.Call(function() return record:GetGangsCount() end) or 0) - 1 do
        local gang = Safe.Call(function() return record:GetGangsItem(index) end)
        local title = gang and Faction(gang) or ""
        if title ~= "" then table.insert(names, title) end
    end
    if #names == 0 then return Format.Word("none") end
    return table.concat(names, ", ")
end

local function Local(name)
    if not name then return "" end
    local text = Safe.Call(function() return Game.GetLocalizedTextByKey(name) end)
    if type(text) == "string" and text ~= "" then return text end
    local plain = Safe.Call(function() return Game.NameToString(name) end)
    if not plain or plain == "" or plain == "None" then return "" end
    return GameText.Get(plain, "") or ""
end

local function Music()
    local station, track
    local vehicle = Context.Vehicle()
    if vehicle then
        if not Safe.Call(function() return vehicle:IsRadioReceiverActive() end) then return Format.Word("off") end
        station = Safe.Call(function() return vehicle:GetRadioReceiverStationName() end)
        track = Safe.Call(function() return vehicle:GetRadioReceiverTrackName() end)
    else
        local player = Context.Player()
        local radio = Safe.Call(function() return player:GetPocketRadio() end)
        if not radio then return Format.Word("off") end
        if not Safe.Call(function() return radio:IsActive() end) or (Safe.Call(function() return radio:GetStation() end) or -1) < 0 then
            return Format.Word("off")
        end
        station = Safe.Call(function() return radio:GetStationName() end)
        track = Safe.Call(function() return radio:GetTrackName() end)
    end

    local text, from = Local(track), Local(station)
    if text == "" then return from end
    if from == "" then return text end
    return text .. ", " .. from
end

ReadWorld.Lines = {
    area = Area,
    gangs = Gangs,
    zone = function()
        local zone = Context.Psm("Zones")
        local tone = nil
        if zone == ZONE_RESTRICTED then tone = Format.Tones.Warn end
        if zone == ZONE_DANGEROUS then tone = Format.Tones.Bad end
        return Format.Pick("misc.overlays.text.zones", zone), tone
    end,
    clock = function()
        local time = Safe.Call(function() return Game.GetTimeSystem():GetGameTime() end)
        if not time then return "-" end
        return Format.Fill("misc.overlays.text.clock", {
            day = time:Days(),
            time = Format.Two(time:Hours()) .. ":" .. Format.Two(time:Minutes())
        })
    end,
    rain = function()
        local kind = Safe.Call(function() return EnumInt(Game.GetWeatherSystem():GetRainIntensityType()) end)
        if not kind then return "-" end
        if kind == EnumInt(worldRainIntensity.LightRain) then return Format.Word("light") end
        if kind == EnumInt(worldRainIntensity.HeavyRain) then return Format.Word("heavy") end
        return Format.Word("none")
    end,
    music = Music,
    timespeed = function()
        local speed = Safe.Call(function() return Game.GetTimeSystem():GetActiveTimeDilation() end)
        if not speed then return "-" end
        return string.format("%.2fx", speed)
    end,
    people = function()
        local player = Context.Player()
        local crowd = Safe.Call(function() return player:GetNPCsAroundObject(PEOPLE_REACH) end)
        if type(crowd) ~= "table" then return "-" end
        return tostring(#crowd)
    end
}

return ReadWorld
