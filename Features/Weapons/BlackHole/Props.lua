local Safe = require("Core/Safe")
local Math = require("Utils/Math")
local World = require("Utils/World")
local Hole = require("Features/Weapons/BlackHole/Hole")

local Props = {}

local PROP_GAP = 0.05
local LANES = 6
local FLAT_LANES = 4
local MOST_KICKS = 2
local GOLDEN = 2.39996
local HEIGHTS = { 0.08, 0.22, 0.45, 0.9 }
-- bottles, cans and most small junk are debris, the old rays only looked for dynamic and destructible so they never saw them
local LOOSE = { "Dynamic", "Destructible", "Debris" }
local NEAR_HOLE = 1.2
local NEAR_V = 2.5
local NEAR_CAR = 4
local NEAR_ALLY = 2
local NEAR_GUARD = 1.5
local WALL_SHORT = 0.15
local KICK_BEHIND = 0.8
local KICK_LOW = 0.3
local KICK_REACH = 1

local s_At = 0
local s_Lane = 0
local s_Turn = 0
local s_Groups = nil

local function Groups()
    if not s_Groups then
        s_Groups = {}
        for _, name in ipairs(LOOSE) do table.insert(s_Groups, CName.new(name)) end
    end
    return s_Groups
end

local function Ray(from, to)
    local system = Game.GetSpatialQueriesSystem()
    if not system then return nil end
    local start = Vector4.new(from.x, from.y, from.z, 1)
    local finish = Vector4.new(to.x, to.y, to.z, 1)
    local best, bestGap = nil, nil
    for _, group in ipairs(Groups()) do
        local ok, found, result = pcall(function() return system:SyncRaycastByCollisionGroup(start, finish, group, false, true) end)
        local at = ok and found and result and Safe.Call(function() return { x = result.position.x, y = result.position.y, z = result.position.z } end)
        if at then
            local gap = Math.Distance(from, at)
            if not bestGap or gap < bestGap then best, bestGap = at, gap end
        end
    end
    return best
end

local function Guarded(spot)
    for _, ally in ipairs(Hole.AllySpots) do
        if Math.Distance(ally, spot) < NEAR_ALLY then return true end
    end
    for _, guarded in ipairs(Hole.GuardSpots) do
        if Math.Distance(guarded, spot) < NEAR_GUARD then return true end
    end
    return false
end

local function Shove(player, mine, from, spot)
    local gap = Hole.Flat(spot, Hole.At)
    if gap < NEAR_HOLE then return false end
    local feet = Hole.Position(player)
    if not feet or Math.Distance(feet, spot) < NEAR_V then return false end
    local car = mine and Hole.Position(mine)
    if car and Math.Distance(car, spot) < NEAR_CAR then return false end
    if Guarded(spot) then return false end

    local size = Math.Distance(from, spot)
    if size > 0.3 then
        -- these rays only see loose things and go straight through walls, so props in the next room or on the floor below got kicked too
        local k = (size - WALL_SHORT) / size
        if World.Ray(from, { x = from.x + (spot.x - from.x) * k, y = from.y + (spot.y - from.y) * k, z = from.z + (spot.z - from.z) * k }) then return false end
    end
    local ox, oy = (spot.x - Hole.At.x) / gap, (spot.y - Hole.At.y) / gap
    World.Kick(player, { x = spot.x + ox * KICK_BEHIND, y = spot.y + oy * KICK_BEHIND, z = spot.z - KICK_LOW }, KICK_REACH)
    return true
end

function Props.Begin(now)
    s_At = now + 0.2
end

function Props.Step(player, mine, now)
    if now < s_At then return end
    s_At = now + PROP_GAP
    -- loose props aren't game objects, scripts can't list or move them, so rays find them and a small kick behind each one shoves it in
    local reach = Hole.PropReach()
    local at = Hole.At
    local kicks = 0
    for _ = 1, LANES do
        if kicks >= MOST_KICKS then return end
        s_Lane = (s_Lane + 1) % LANES
        s_Turn = Hole.Wrap(s_Turn + GOLDEN)
        local wx, wy = math.cos(s_Turn), math.sin(s_Turn)
        local from, to = at, nil
        -- three flat rays every 0.25 s almost never touched a bottle on the floor, so low flat rays sweep the floor and slanted ones catch tables and steps
        if s_Lane < FLAT_LANES then
            from = { x = at.x, y = at.y, z = Hole.Floor + HEIGHTS[s_Lane + 1] }
            to = { x = from.x + wx * reach, y = from.y + wy * reach, z = from.z }
        else
            local far = reach * (0.5 + 0.45 * (s_Lane - FLAT_LANES))
            to = { x = at.x + wx * far, y = at.y + wy * far, z = Hole.Floor - 0.3 }
        end
        local spot = Ray(from, to)
        if spot and Shove(player, mine, from, spot) then kicks = kicks + 1 end
    end
end

return Props
