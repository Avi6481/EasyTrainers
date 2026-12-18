local Safe = require("Core/Safe")
local GameText = require("Utils/GameText")
local Markers = require("Features/Teleports/Markers")
local Context = require("Features/Misc/Overlays/Context")
local Format = require("Features/Misc/Overlays/Format")

local ReadMission = {}

local OBJECTIVE_ROOM = 48
local TIMER_LOW = 10
local PIN_DROP = 1

local function Distance(a, b)
    return math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2 + (a.z - b.z) ^ 2)
end

local function Fit(text, room)
    if #text <= room then return text end
    return text:sub(1, room - 3):gsub("%s+$", "") .. "..."
end

local function Tracked()
    local journal = Game.GetJournalManager()
    local objective = journal and Safe.Call(function() return journal:GetTrackedEntry() end)
    if not objective then return nil, journal end
    return objective, journal
end

local function Quest()
    local objective, journal = Tracked()
    if not objective then return nil, journal end
    local phase = Safe.Call(function() return journal:GetParentEntry(objective) end)
    local quest = phase and Safe.Call(function() return journal:GetParentEntry(phase) end)
    return quest, journal
end

ReadMission.Lines = {
    quest = function()
        local quest, journal = Quest()
        if not quest then return Format.Word("none") end
        local title = Safe.Call(function() return quest:GetTitle(journal) end)
        return GameText.Get(title, title) or "-"
    end,
    questtype = function()
        local quest, journal = Quest()
        if not quest then return Format.Word("none") end
        local kind = Safe.Call(function() return EnumInt(journal:GetQuestType(quest)) end)
        return Format.Pick("misc.overlays.text.questtypes", kind)
    end,
    objective = function()
        local objective, journal = Tracked()
        if not objective then return Format.Word("none") end
        local key = Safe.Call(function() return objective:GetDescription() end)
        local text = GameText.Get(key, key) or "-"
        local total = Safe.Call(function() return journal:GetObjectiveTotalCounter(objective) end) or 0
        if total > 0 then
            local current = Safe.Call(function() return journal:GetObjectiveCurrentCounter(objective) end) or 0
            text = Fit(text, OBJECTIVE_ROOM) .. " (" .. current .. " / " .. total .. ")"
        end
        return text
    end,
    objdist = function()
        local player = Context.Player()
        local here = Context.Position()
        local spot = here and Safe.Call(Markers.Objective, player)
        if not spot then return "-" end
        return Format.Metres(Distance(here, { x = spot.X, y = spot.Y, z = spot.Z }))
    end,
    waypoint = function()
        local here = Context.Position()
        local pin = Safe.Call(Markers.Waypoint)
        if not here or not pin then return Format.Word("none") end
        return Format.Metres(Distance(here, { x = pin.X, y = pin.Y, z = pin.Z - PIN_DROP }))
    end,
    timer = function()
        local board = Context.Board("UIGameData")
        if not board then return "-" end
        local left = Safe.Call(function() return board:GetFloat(GetAllBlackboardDefs().UIGameData.QuestTimerCurrentDuration) end) or 0
        local first = Safe.Call(function() return board:GetFloat(GetAllBlackboardDefs().UIGameData.QuestTimerInitialDuration) end) or 0
        if left <= 0 or first <= 0 then return Format.Word("none") end
        return Format.Short(left), left <= TIMER_LOW and Format.Tones.Bad or nil
    end
}

return ReadMission
