local Safe = require("Core/Safe")
local Police = require("Utils/Police")
local Context = require("Features/Misc/Overlays/Context")
local Format = require("Features/Misc/Overlays/Format")

local ReadFighting = {}

local STAR_ACTIVE = 1
local STAR_SEARCHING = 2
local STAR_BLINKING = 3

local s_Start = { Downs = nil }

local function Tracking()
    return Context.System("DataTrackingSystem")
end

local function Downs()
    local tracking = Tracking()
    if not tracking then return nil end
    return Safe.Call(function()
        return tracking.m_killedEnemies + tracking.m_finishedEnemies + tracking.m_defeatedEnemies + tracking.m_incapacitatedEnemies
    end)
end

function ReadFighting.Start()
    if s_Start.Downs == nil then s_Start.Downs = Downs() end
    return s_Start.Downs ~= nil
end

function ReadFighting.Forget()
    s_Start.Downs = nil
end

local function Threats()
    local player = Context.Player()
    local list = Safe.Call(function() return player:GetTargetTrackerComponent():GetHostileThreats(false) end)
    return type(list) == "table" and list or {}
end

local function Nearest()
    local here = Context.Position()
    if not here then return nil end
    local best = nil
    for _, threat in ipairs(Threats()) do
        local spot = Safe.Call(function() return threat.entity:GetWorldPosition() end)
        if spot then
            local away = math.sqrt((spot.x - here.x) ^ 2 + (spot.y - here.y) ^ 2 + (spot.z - here.z) ^ 2)
            if not best or away < best then best = away end
        end
    end
    return best
end

local function Prevention()
    return Context.System("PreventionSystem")
end

local function StarState()
    local prevention = Prevention()
    return prevention and Safe.Call(function() return EnumInt(prevention:GetStarState()) end)
end

local function Remaining(prevention, field)
    return math.max(0, Safe.Call(function() return Game.GetDelaySystem():GetRemainingDelayTime(prevention[field]) end) or 0)
end

local function BlinkTime(prevention)
    local soft = Safe.Call(function() return Game.GetPreventionSpawnSystem():IsPlayerInSoftDeescalationTrigger() end)
    if soft then return Safe.Call(function() return prevention:GetSoftDeescalationBlinkingStarsDuration() end) or 0 end
    return Safe.Call(function() return prevention.m_preventionDataTable:StateBlinkingStarTime() end) or 0
end

local function StarsLeft()
    local prevention = Prevention()
    if not prevention then return nil end
    local state = StarState()
    if state == STAR_BLINKING then return Remaining(prevention, "m_blinkingStatusDelayID") end
    if state == STAR_SEARCHING then return Remaining(prevention, "m_searchingStatusDelayID") + BlinkTime(prevention) end
    return -1
end

local function Uses(field)
    return function()
        local tracking = Tracking()
        local count = tracking and Safe.Call(function() return tracking[field] end)
        if not count then return "-" end
        return Format.Comma(count)
    end
end

local function Heat()
    return Safe.Call(Police.GetLevel) or 0
end

ReadFighting.Lines = {
    combat = function() return Format.Pick("misc.overlays.text.combatstates", Context.Psm("Combat")) end,
    enemies = function() return tostring(#Threats()) end,
    nearest = function()
        local away = Nearest()
        if not away then return Format.Word("none") end
        return string.format("%.0f m", away)
    end,
    downs = function()
        local downs = Downs()
        if not downs or not s_Start.Downs then return "-" end
        return Format.Comma(math.max(0, downs - s_Start.Downs))
    end,
    downsall = function()
        local downs = Downs()
        if not downs then return "-" end
        return Format.Comma(downs)
    end,
    shots = Uses("m_rangedAttacksMade"),
    -- m_quickhacksMade only counts enemies who went to check a distraction, not hacks, so the row says Distracted
    quickhacks = Uses("m_quickhacksMade"),
    wanted = function()
        local stars = Heat()
        if stars <= 0 then return Format.Word("none") end
        local text = Format.Fill(stars == 1 and "misc.overlays.text.star" or "misc.overlays.text.stars", { count = stars })
        local state = StarState()
        if state and state ~= STAR_ACTIVE then
            return Format.Fill("misc.overlays.text.searching", { value = text }), Format.Tones.Warn
        end
        return text, Format.Tones.Bad
    end,
    stars = function()
        if Heat() <= 0 then return "-" end
        local left = StarsLeft()
        if not left then return "-" end
        if left < 0 then return Format.Word("notyet"), Format.Tones.Bad end
        return math.ceil(left) .. " s", Format.Tones.Warn
    end,
    police = function()
        if Heat() <= 0 then return "-" end
        local count = Safe.Call(function() return Game.GetPreventionSpawnSystem():GetNumberOfSpawnedPreventionUnits() end)
        if not count then return "-" end
        return tostring(count)
    end
}

return ReadFighting
