local Safe = require("Core/Safe")
local State = require("Core/State")
local Hud = require("Utils/Hud")
local Math = require("Utils/Math")
local Player = require("Utils/Player")
local Markers = require("Features/Teleports/Markers")
local FastTravelTour = require("Features/Teleports/FastTravelTour")

local Auto = {}

local INTERVAL = 0.25
local SAME_SPOT = 2
local WAYPOINT_NEAR = 5
local OBJECTIVE_NEAR = 30
local OBJECTIVE_WAIT = 5

local s_Next = 0
local s_Waypoint = { Was = false, Last = nil }
local s_Objective = { Was = false, Hash = nil, Pending = false, Wait = 0 }

local function Moved(first, second)
    if not first or not second then return true end
    local dx, dy = first.X - second.X, first.Y - second.Y
    return (dx * dx) + (dy * dy) > SAME_SPOT * SAME_SPOT
end

local function Away(player, place)
    local position = Safe.Call(function() return player:GetWorldPosition() end)
    if not position then return 0 end
    return Math.Length(place.X - position.x, place.Y - position.y, place.Z - position.z)
end

local function Waypoint(enabled, player, go, held)
    if not enabled then
        s_Waypoint.Was = false
        return
    end

    local place = Markers.Waypoint()
    -- auto teleport used to loop. the waypoint that's already there when it turns on is only remembered,
    -- it fires once the waypoint moves
    if not s_Waypoint.Was then
        s_Waypoint.Was = true
        s_Waypoint.Last = place
        return
    end

    local moved = place and Moved(place, s_Waypoint.Last)
    s_Waypoint.Last = place
    if not moved or held or Away(player, place) < WAYPOINT_NEAR then return end
    go(player, place, "Waypoint")
end

local function Objective(enabled, player, go, held, now)
    if not enabled then
        s_Objective.Was = false
        return
    end
    if held or now < s_Objective.Wait then return end

    local place, hash = Markers.Objective(player)
    if not s_Objective.Was then
        s_Objective.Was = true
        s_Objective.Hash = hash
        s_Objective.Pending = false
        return
    end
    -- same for the objective, it fires once per newly tracked objective instead of every check
    if hash ~= s_Objective.Hash then
        s_Objective.Hash = hash
        s_Objective.Pending = hash ~= nil
    end
    if not s_Objective.Pending or not place then return end

    s_Objective.Pending = false
    if Away(player, place) < OBJECTIVE_NEAR then return end
    if go(player, place, "Objective") then s_Objective.Wait = now + OBJECTIVE_WAIT end
end

function Auto.Update(player, now, waypoint, objective, go)
    if not waypoint and not objective then
        s_Waypoint.Was = false
        s_Objective.Was = false
        return
    end
    if now < s_Next then return end
    s_Next = now + INTERVAL
    if State.Menu.Open or Hud.InMenu() then return end

    local held = FastTravelTour.Running() or Player.StoryHolds(player)
    Waypoint(waypoint, player, go, held)
    Objective(objective, player, go, held, now)
end

function Auto.Reset()
    s_Next = 0
    s_Waypoint.Was = false
    s_Waypoint.Last = nil
    s_Objective.Was = false
    s_Objective.Hash = nil
    s_Objective.Pending = false
    s_Objective.Wait = 0
end

return Auto
