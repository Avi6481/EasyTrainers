local Logger = require("Core/Logger")
local Safe = require("Core/Safe")
local Math = require("Utils/Math")
local World = require("Utils/World")
local FlyMath = require("Features/Vehicles/Fly/FlyMath")
local FlyPose = require("Features/Vehicles/Fly/FlyPose")
local FlyState = require("Features/Vehicles/Fly/FlyState")

local FlyWalls = {}

local BIKE_CLASS = "vehicleBikeBaseObject"
local GUESSES = {
    { Mass = 6000, Wide = 1.4, Length = 4.5, Top = 2.3 },
    { Mass = 3300, Wide = 1.2, Length = 2.9, Top = 1.6 },
    { Mass = 2300, Wide = 1.15, Length = 2.7, Top = 1.25 }
}
local CAR = { Wide = 1.1, Length = 2.45, Top = 0.95 }
local BIKE = { Wide = 0.45, Length = 1.15, Top = 1.15 }
local REACH_OUT = 1.7
local REACH_LOW = 0.6
local REACH_HIGH = 1.6
local MIDDLE_LIFT = 0.25
local RIDE = 0.35
local RIDE_ABOVE = 0.6
local RIDE_BELOW = 1.4
local SPOKE_GAP = 0.1
local PROBE = { x = 0.2, y = 0.2, z = 0.2 }
local GROUND_PROBE = 0.3
local NEAR_GAP = 0.1
local LANDING_LOW = 0.1
local FREE_SHRINK = 0.96
local STEP_REACH = 0.35
local STEP_MOST = 0.34
local STEP_LEAST = 0.02
local FLOOR_Z = 0.7
local FLOOR_REACH = 0.35
local FLOOR_EASE = 12
local LANDING_FOOT = 0.12
local MIN_NORMAL = 0.5
local WAYOUT_PASSES = 4
local HARD_BUMP = 8
local BUMP_BOUNCE = 1.2
local BUMP_EASE = 4
local SQUEEZE_LEFT = 0.35
local SQUEEZE_NUDGE = { x = 0, y = 0, z = 0.12 }
local PRESSED_LIMIT = 1
local PRESSED_DECAY = 0.5
local STUCK_LIMIT = 0.6
local BACK_OFF = -0.25
local MIN_PACE = 0.0001
local SAME_SPOT = 0.01
local CEILING = 1500
local WATER_GAP = 0.6
local WATER_RISE = 0.1
local WATER_REACH = 1
local HEIGHT_REACH = 1600
local HEIGHT_EVERY = 0.1
local WATER_PLAIN = 1
local WATER_WITH_GAME = 2

local s_WaterForm = WATER_PLAIN
local s_Vehicle = nil
local s_Groups = nil
local s_OverlapFailed = false
local s_ReachFailed = false
local s_WaterFailed = false

local function Groups()
    if not s_Groups then s_Groups = { CName.new("Static"), CName.new("Terrain") } end
    return s_Groups
end

local function VehicleGroup()
    s_Vehicle = s_Vehicle or CName.new("Vehicle")
    return s_Vehicle
end

local function Turn(flight)
    return FlyPose.Angles(flight, flight.Pitch, flight.Roll, flight.Yaw)
end

local function Grown(half)
    return { x = half.x + NEAR_GAP, y = half.y + NEAR_GAP, z = half.z + NEAR_GAP }
end

local function Tip(flight, base, x, y, z)
    local tip = FlyMath.Mad(base, flight.Right, x)
    tip = FlyMath.Mad(tip, flight.Front, y)
    return FlyMath.Mad(tip, flight.Up, z)
end

function FlyWalls.Below(spot, reach)
    return { x = spot.x, y = spot.y, z = spot.z - reach }
end

function FlyWalls.Ray(from, to)
    local hit = World.Ray(from, to)
    if not hit or not hit.normal then return nil end
    return hit
end

local function Overlaps(spot, size, turn)
    local system = Game.GetSpatialQueriesSystem()
    if not system then return false end

    local position, box = FlyMath.Point(spot), FlyMath.Size(size)
    for _, group in ipairs(Groups()) do
        local ok, found = pcall(system.Overlap, system, box, position, turn, group)
        if not ok and not s_OverlapFailed then
            s_OverlapFailed = true
            Logger.Log("Fly vehicle: overlap failed: " .. tostring(found))
        end
        if ok and found then return true end
    end
    return false
end

local function Reach(middle, way, guess)
    local system = Game.GetSpatialQueriesSystem()
    if not system then return guess end

    local from = FlyMath.Point(FlyMath.Mad(middle, way, guess * REACH_OUT))
    local ok, found, result = pcall(system.SyncRaycastByCollisionGroup, system, from, FlyMath.Point(middle), VehicleGroup(), false, false)
    if not ok and not s_ReachFailed then
        s_ReachFailed = true
        Logger.Log("Fly vehicle: size check failed: " .. tostring(found))
    end
    if not ok or not found or not result then return guess end

    local far = FlyMath.Dot(FlyMath.Sub(result.position, middle), way)
    if far < guess * REACH_LOW or far > guess * REACH_HIGH then return guess end
    return far
end

local function Guess(vehicle, mass)
    if Safe.Call(function() return vehicle:IsA(BIKE_CLASS) end) == true then return BIKE, true end
    for _, guess in ipairs(GUESSES) do
        if mass > guess.Mass then return guess, false end
    end
    return CAR, false
end

local function Spokes(half)
    local reach = Grown(half)
    local spokes = {}
    for _, x in ipairs({ -1, 1 }) do
        for _, y in ipairs({ -1, 1 }) do
            table.insert(spokes, { x = x * reach.x, y = y * reach.y, z = reach.z })
            table.insert(spokes, { x = x * reach.x, y = y * reach.y, z = -reach.z })
        end
    end
    table.insert(spokes, { x = 0, y = reach.y, z = 0 })
    return spokes
end

function FlyWalls.Measure(flight, vehicle, inAir)
    local guess, bike = Guess(vehicle, flight.Mass)
    local origin = FlyMath.Copy(vehicle:GetWorldPosition())
    local middle = FlyMath.Mad(origin, flight.Up, MIDDLE_LIFT)
    local nose = Reach(middle, flight.Front, guess.Length)
    local tail = Reach(middle, FlyMath.Scale(flight.Front, -1), guess.Length)
    local left = Reach(middle, FlyMath.Scale(flight.Right, -1), guess.Wide)
    local right = Reach(middle, flight.Right, guess.Wide)
    local top = guess.Top
    if not bike then top = MIDDLE_LIFT + Reach(middle, flight.Up, top - MIDDLE_LIFT) end

    flight.Ride = RIDE
    if not inAir then
        local hit = FlyWalls.Ray(FlyMath.Mad(origin, flight.Up, RIDE_ABOVE), FlyMath.Mad(origin, flight.Up, -RIDE_BELOW))
        if hit then flight.Ride = Math.Clamp(FlyMath.Dot(FlyMath.Sub(origin, hit.position), flight.Up), 0, 1) end
    end

    flight.Half = { x = math.max(left, right), y = (nose + tail) * 0.5, z = (top + flight.Ride) * 0.5 }
    flight.Shift = (nose - tail) * 0.5
    flight.Rise = (top - flight.Ride) * 0.5
    flight.Spokes = Spokes(flight.Half)
end

function FlyWalls.TestBox(flight, grounded)
    local turn = Turn(flight)
    flight.BoxSure = false
    flight.BoxOff = Overlaps(flight.At, PROBE, turn)
    if grounded and not flight.BoxOff then
        flight.BoxSure = Overlaps(FlyMath.Mad(flight.At, flight.Up, -GROUND_PROBE), flight.Half, turn)
    end
end

local function Free(flight, spot, pitch, roll, yaw)
    local turn = FlyPose.Angles(flight, pitch, roll, yaw)
    local low = flight.State == FlyState.Landing and LANDING_LOW or 0
    local size = FlyMath.Scale(flight.Half, FREE_SHRINK)
    if low > 0 then
        local _, _, up = FlyPose.Axes(turn)
        spot = FlyMath.Mad(spot, up, low)
        size.z = size.z - low
    end
    return not Overlaps(spot, size, turn)
end

local function StepUp(flight, goal)
    local rise = 0
    for _, spoke in ipairs(flight.Spokes) do
        if spoke.y > 0 and spoke.z < 0 then
            local tip = Tip(flight, goal, spoke.x, spoke.y, spoke.z)
            local hit = FlyWalls.Ray(FlyMath.Mad(tip, flight.Up, STEP_REACH), tip)
            if hit then
                local high = FlyMath.Dot(FlyMath.Sub(hit.position, tip), flight.Up)
                if hit.normal.z > FLOOR_Z and high < STEP_MOST then rise = math.max(rise, high) end
            end
        end
    end
    if rise < STEP_LEAST then return goal end
    return FlyMath.Mad(goal, flight.Up, rise)
end

local function Crosses(start, goal)
    local hit = FlyWalls.Ray(start, goal)
    if not hit then return false end
    if FlyMath.Distance(hit.position, start) < SAME_SPOT then return false end
    -- rays hit back faces too with the normal still pointing out, so a hit facing along the move is a wall we're leaving, not one ahead
    return FlyMath.Dot(hit.normal, FlyMath.Sub(goal, start)) < 0
end

local function KeepFloor(flight, before, delta)
    if not flight.Touching then
        local floor = flight.Floor
        local reach = math.abs(FlyMath.Dot(flight.Right, floor)) * flight.Half.x + math.abs(FlyMath.Dot(flight.Front, floor)) * flight.Half.y
            + math.abs(FlyMath.Dot(flight.Up, floor)) * flight.Half.z
        local hit = FlyWalls.Ray(flight.At, FlyMath.Mad(flight.At, floor, -(reach + FLOOR_REACH)))
        if not hit or hit.normal.z <= FLOOR_Z then return end
        flight.Touching = true
        flight.Floor = FlyMath.Copy(hit.normal)
    end
    flight.Floor = FlyMath.Normalize(FlyMath.Mad(before, FlyMath.Sub(flight.Floor, before), FlyMath.Ease(FLOOR_EASE, delta)))
end

local function Near(flight, start, goal, delta)
    if Overlaps(goal, Grown(flight.Half), Turn(flight)) then return true end
    local pace = FlyMath.Length(flight.Move)
    if pace * delta <= 1 then return false end
    return FlyWalls.Ray(start, FlyMath.Mad(goal, flight.Move, flight.Half.y / pace)) ~= nil
end

local function Feel(flight, start, goal, landing)
    local normals, depths = {}, {}
    for _, spoke in ipairs(flight.Spokes) do
        local z = spoke.z
        if landing and z < 0 then z = LANDING_FOOT - flight.Half.z end
        local tip = Tip(flight, goal, spoke.x, spoke.y, z)
        local hit = FlyWalls.Ray(start, tip)
        if hit and FlyMath.Length(hit.normal) > MIN_NORMAL then
            table.insert(normals, FlyMath.Copy(hit.normal))
            table.insert(depths, FlyMath.Dot(FlyMath.Sub(hit.position, tip), hit.normal))
        end
    end
    flight.HitNormals, flight.HitDepths = normals, depths
end

local function WayOut(flight)
    local shift = FlyMath.New()
    for _ = 1, WAYOUT_PASSES do
        for index, depth in ipairs(flight.HitDepths) do
            local normal = flight.HitNormals[index]
            local gap = depth - FlyMath.Dot(shift, normal)
            if gap > 0 then shift = FlyMath.Mad(shift, normal, gap) end
        end
    end
    return shift
end

local function Bump(flight)
    local worst = 0
    for _, normal in ipairs(flight.HitNormals) do
        local into = -FlyMath.Dot(flight.Move, normal)
        if into > 0 then
            worst = math.max(worst, into)
            flight.Move = FlyMath.Mad(flight.Move, normal, into > HARD_BUMP and into * BUMP_BOUNCE or into)
        end
        if normal.z > FLOOR_Z then
            flight.Touching = true
            flight.Floor = normal
        end
    end
    return worst
end

local function Inside(flight, start)
    local pace = FlyMath.Length(flight.Move)
    if pace < MIN_PACE then return false end
    local hit = FlyWalls.Ray(start, FlyMath.Mad(start, flight.Move, (FlyMath.Length(flight.Half) * 2 + 1) / pace))
    if not hit then return false end
    return FlyMath.Dot(hit.normal, flight.Move) > 0
end

local function Halt(flight)
    flight.Move = { x = 0, y = 0, z = flight.Move.z }
    flight.Speed = 0
    flight.Stuck = 0
end

local function Squeeze(flight, start, goal, pitch, roll, yaw, delta)
    local way = FlyMath.Sub(goal, start)
    flight.Pressed = flight.Pressed + delta
    if flight.Pressed > PRESSED_LIMIT and Inside(flight, start) then
        flight.Pressed = 0
        flight.BoxOff = true
        return goal
    end

    local flat = { x = start.x + way.x, y = start.y + way.y, z = start.z }
    if Free(flight, flat, flight.Pitch, flight.Roll, flight.Yaw) then
        flight.Move = { x = flight.Move.x, y = flight.Move.y, z = 0 }
        flight.Stuck = 0
        return flat
    end

    local nudged = FlyMath.Add(goal, SQUEEZE_NUDGE)
    if Free(flight, nudged, flight.Pitch, flight.Roll, flight.Yaw) then
        flight.Stuck = 0
        return nudged
    end

    local tall = { x = start.x, y = start.y, z = start.z + way.z }
    if Free(flight, goal, pitch, roll, yaw) then
        FlyPose.TurnBack(flight, pitch, roll, yaw)
        flight.Stuck = 0
        return goal
    end
    if Free(flight, flat, pitch, roll, yaw) then
        FlyPose.TurnBack(flight, pitch, roll, yaw)
        flight.Move = { x = flight.Move.x, y = flight.Move.y, z = 0 }
        flight.Stuck = 0
        return flat
    end
    if Free(flight, tall, pitch, roll, yaw) then
        FlyPose.TurnBack(flight, pitch, roll, yaw)
        Halt(flight)
        return tall
    end

    local lifted = FlyMath.Add(start, SQUEEZE_NUDGE)
    if Free(flight, lifted, flight.Pitch, flight.Roll, flight.Yaw) then
        Halt(flight)
        return lifted
    end

    flight.Stuck = flight.Stuck + delta
    if flight.Stuck > STUCK_LIMIT then
        flight.BoxOff = true
        return goal
    end
    FlyPose.TurnBack(flight, pitch, roll, yaw)
    flight.Move = FlyMath.Scale(flight.Move, BACK_OFF)
    flight.Speed = 0
    return FlyMath.Copy(start)
end

local function WaterLevel(form, point)
    if form == WATER_WITH_GAME then
        local player = Game.GetPlayer()
        return AIScriptUtils.GetWaterLevel(player:GetGame(), point)
    end
    return AIScriptUtils.GetWaterLevel(point)
end

function FlyWalls.WaterAt(spot)
    if s_WaterFailed then return nil end

    local point = Vector3.new(spot.x, spot.y, spot.z)
    local ok, found, level = pcall(WaterLevel, s_WaterForm, point)
    if not ok and s_WaterForm == WATER_PLAIN then
        s_WaterForm = WATER_WITH_GAME
        ok, found, level = pcall(WaterLevel, s_WaterForm, point)
    end
    if not ok then
        s_WaterFailed = true
        Logger.Log("Fly vehicle: water check failed: " .. tostring(found))
        return nil
    end
    if found and type(level) == "number" then return level end
    return nil
end

local function KeepDry(flight, start, goal)
    local spot = FlyMath.Copy(goal)
    if spot.z > CEILING then
        spot.z = math.max(CEILING, math.min(start.z, spot.z))
        flight.Move = { x = flight.Move.x, y = flight.Move.y, z = math.min(flight.Move.z, 0) }
    end

    local level = FlyWalls.WaterAt(spot)
    if not level then return spot end
    local floor = level + WATER_GAP + flight.Half.z
    if spot.z >= floor or start.z < floor - WATER_REACH then return spot end
    if FlyWalls.Ray(spot, { x = spot.x, y = spot.y, z = level - WATER_RISE }) then return spot end

    spot.z = math.min(floor, math.max(spot.z, start.z) + WATER_RISE)
    flight.Move = { x = flight.Move.x, y = flight.Move.y, z = math.max(flight.Move.z, 0) }
    if flight.State == FlyState.Landing then
        flight.State = FlyState.Flying
        flight.Water = true
    end
    return spot
end

function FlyWalls.Travel(flight, delta, pitch, roll, yaw)
    local start = flight.At
    local goal = FlyMath.Mad(start, flight.Move, delta)
    local landing = flight.State == FlyState.Landing
    local rounds = 2
    local left = 0
    local bump = 0
    local grounded = flight.Touching and not landing
    local before = flight.Floor
    FlyPose.Aim(flight)
    flight.Touching = false

    if not landing and flight.BoxSure and not flight.BoxOff and not Near(flight, start, goal, delta) then rounds = 0 end
    if grounded then goal = StepUp(flight, goal) end

    for _ = 1, rounds do
        Feel(flight, start, goal, landing)
        left = 0
        if #flight.HitDepths == 0 then break end

        local shove = WayOut(flight)
        left = FlyMath.Length(shove)
        goal = FlyMath.Add(goal, shove)
        bump = math.max(bump, Bump(flight))
        if not flight.BoxSure and not flight.BoxOff then
            flight.BoxSure = Overlaps(FlyMath.Sub(goal, shove), Grown(flight.Half), Turn(flight))
        end
    end

    if bump > 0 and not landing then
        local along = math.max(FlyMath.Dot(flight.Move, flight.Front), 0)
        if along < flight.Speed then
            if bump > HARD_BUMP then
                flight.Speed = along
            else
                flight.Speed = flight.Speed + (along - flight.Speed) * FlyMath.Ease(BUMP_EASE, delta)
            end
        end
    end

    if flight.BoxOff and Crosses(start, goal) then
        goal = FlyMath.Copy(start)
        flight.Speed = 0
    end
    if flight.BoxOff and Free(flight, goal, flight.Pitch, flight.Roll, flight.Yaw) then flight.BoxOff = false end

    if rounds > 0 and not flight.BoxOff and (left > SQUEEZE_LEFT or not Free(flight, goal, flight.Pitch, flight.Roll, flight.Yaw)) then
        goal = Squeeze(flight, start, goal, pitch, roll, yaw, delta)
    else
        flight.Stuck = 0
        flight.Pressed = math.max(0, flight.Pressed - delta * PRESSED_DECAY)
    end

    flight.At = KeepDry(flight, start, goal)
    if grounded then KeepFloor(flight, before, delta) end
end

function FlyWalls.ReadHeight(flight, now)
    if now < flight.HeightAt and now > flight.HeightAt - 1 then return end
    flight.HeightAt = now + HEIGHT_EVERY

    local hit = FlyWalls.Ray(flight.At, FlyWalls.Below(flight.At, HEIGHT_REACH))
    if hit then flight.Height = math.max(0, flight.At.z - hit.position.z - flight.Half.z) end
end

return FlyWalls
