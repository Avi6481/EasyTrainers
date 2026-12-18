local Math = require("Utils/Math")
local Impulse = require("Utils/Impulse")
local FlyMath = require("Features/Vehicles/Fly/FlyMath")
local FlyPose = require("Features/Vehicles/Fly/FlyPose")
local FlyState = require("Features/Vehicles/Fly/FlyState")
local FlyWalls = require("Features/Vehicles/Fly/FlyWalls")

local FlyLand = {}

local WATER_REACH = 1600
local FALL_LIMIT = 40
local REST_GAP = 0.2
local REST_LIMIT = 0.6
local REST_START = -9999
local SIDE_MOST = 30
local SIDE_SLOW = 15
local DRAG = 0.12
local DROP_REACH = 300
local FLAT = 0.6
local LOW = 4
local HIGH_ALIGN = 3
local LOW_ALIGN = 8
local GRAVITY = 13.7
local FALL_MOST = 45
local GLIDE = 50
local GLIDE_SCALE = 0.9
local GLIDE_FLOOR = 1
local TOUCH_GAP = 0.04
local TOUCH_PER_STEP = 1.5
local GOAL_MOST = 60
local SETTLE_TIME = 1.5
local PUSH_GAP = 0.15
local PUSH_TRIES = 4
local SETTLE_SLOW = 0.8
local SETTLE_NEAR = 0.6
local MIN_WANT = 1

function FlyLand.StayUp(flight)
    flight.State = FlyState.Flying
    flight.Water = true
end

function FlyLand.Begin(flight)
    flight.State = FlyState.Landing
    flight.FallFor = 0
    flight.RestFor = 0
    flight.RestZ = REST_START

    local level = FlyWalls.WaterAt(flight.At)
    if not level or flight.At.z < level then return end
    local hit = FlyWalls.Ray(flight.At, FlyWalls.Below(flight.At, WATER_REACH))
    if not hit or hit.position.z < level then FlyLand.StayUp(flight) end
end

local function Touch(flight, ground, normal)
    flight.Pitch, flight.Roll = FlyPose.SlopeAngles(flight, normal)
    FlyPose.Aim(flight)
    flight.Final = FlyMath.Mad(FlyMath.Mad(ground, normal, flight.Ride), flight.Front, -flight.Shift)
    flight.Goal = FlyMath.Scale(flight.Front, Math.Clamp(FlyMath.Dot(flight.Move, flight.Front), 0, GOAL_MOST))
    flight.State = FlyState.Settling
    flight.Wait = 0
    flight.Tries = 0
    flight.PushedAt = -PUSH_GAP
end

function FlyLand.Sink(flight, delta)
    flight.FallFor = flight.FallFor + delta
    if flight.FallFor > FALL_LIMIT then
        flight.State = FlyState.Idle
        return
    end

    if math.abs(flight.At.z - flight.RestZ) < REST_GAP then
        flight.RestFor = flight.RestFor + delta
    else
        flight.RestFor = 0
        flight.RestZ = flight.At.z
    end
    if flight.RestFor > REST_LIMIT then
        flight.State = FlyState.Idle
        return
    end

    local side = { x = flight.Move.x, y = flight.Move.y, z = 0 }
    local pace = FlyMath.Length(side)
    if pace > SIDE_MOST then side = FlyMath.Scale(side, math.max(SIDE_MOST, pace - SIDE_SLOW * delta) / pace) end
    side = FlyMath.Scale(side, 1 - FlyMath.Ease(DRAG, delta))
    flight.Speed = FlyMath.Length(side)

    local normal = { x = 0, y = 0, z = 1 }
    local height = DROP_REACH
    local hit = FlyWalls.Ray(flight.At, FlyWalls.Below(flight.At, DROP_REACH))
    local flat = false
    if hit then
        height = FlyMath.Dot(FlyMath.Sub(flight.At, hit.position), hit.normal) - flight.Half.z
        if hit.normal.z > FLAT then
            flat = true
            normal = hit.normal
        end
    end

    FlyPose.Align(flight, normal, height > LOW and HIGH_ALIGN or LOW_ALIGN, delta)
    local slope = 0
    if height < LOW then slope = -(side.x * normal.x + side.y * normal.y) / normal.z end
    local fall = math.max(flight.Move.z - GRAVITY * delta, -FALL_MOST)
    local gentle = slope - (math.sqrt(GLIDE * math.max(height, 0)) * GLIDE_SCALE + GLIDE_FLOOR)
    flight.Move = { x = side.x, y = side.y, z = math.max(fall, gentle) }

    if flat and height <= math.max(TOUCH_GAP, delta * TOUCH_PER_STEP) then Touch(flight, hit.position, normal) end
end

function FlyLand.Settle(flight, vehicle, delta)
    flight.Wait = flight.Wait + delta
    local want = FlyMath.Length(flight.Goal)
    local pace = FlyMath.Length(vehicle:GetLinearVelocity())
    if want < MIN_WANT or flight.Wait > SETTLE_TIME or pace > want * SETTLE_SLOW or flight.Tries >= PUSH_TRIES then return true end

    if vehicle:IsInAir() or flight.Wait - flight.PushedAt < PUSH_GAP then return false end
    if FlyMath.Distance(vehicle:GetWorldPosition(), flight.Final) > SETTLE_NEAR then return false end

    flight.PushedAt = flight.Wait
    flight.Tries = flight.Tries + 1
    local push = flight.Mass * (want - pace) / want
    Impulse.PushAt(vehicle, Impulse.MassCentre(vehicle), flight.Goal.x * push, flight.Goal.y * push, flight.Goal.z * push)
    return false
end

return FlyLand
