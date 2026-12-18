local Math = require("Utils/Math")
local FlyMath = require("Features/Vehicles/Fly/FlyMath")

local FlyPose = {}

local SIGN_TEST = 30
local MIN_TALL = 0.001

function FlyPose.Angles(flight, pitch, roll, yaw)
    return EulerAngles.new(roll * flight.FlipRoll, pitch * flight.FlipPitch, yaw)
end

function FlyPose.Axes(angles)
    local quat = angles:ToQuat()
    local x, y, z, w = quat.i, quat.j, quat.k, quat.r
    local front = { x = 2 * (x * y - w * z), y = 1 - 2 * (x * x + z * z), z = 2 * (y * z + w * x) }
    local right = { x = 1 - 2 * (y * y + z * z), y = 2 * (x * y + w * z), z = 2 * (x * z - w * y) }
    local up = { x = 2 * (x * z + w * y), y = 2 * (y * z - w * x), z = 1 - 2 * (x * x + y * y) }
    return front, right, up
end

function FlyPose.Aim(flight)
    flight.Front, flight.Right, flight.Up = FlyPose.Axes(FlyPose.Angles(flight, flight.Pitch, flight.Roll, flight.Yaw))
end

function FlyPose.ReadSigns(flight)
    flight.FlipPitch, flight.FlipRoll = 1, 1
    local nose = FlyPose.Axes(EulerAngles.new(0, SIGN_TEST, 0))
    if nose.z < 0 then flight.FlipPitch = -1 end
    local _, side = FlyPose.Axes(EulerAngles.new(SIGN_TEST, 0, 0))
    if side.z > 0 then flight.FlipRoll = -1 end
end

function FlyPose.ReadPose(flight, vehicle)
    local front, right, up = vehicle:GetWorldForward(), vehicle:GetWorldRight(), vehicle:GetWorldUp()
    flight.Pitch = math.deg(math.asin(Math.Clamp(front.z, -1, 1)))
    flight.Roll = math.deg(math.atan2(-right.z, up.z))
    flight.Yaw = math.deg(math.atan2(-front.x, front.y))
    FlyPose.Aim(flight)
end

function FlyPose.SlopeAngles(flight, normal)
    local yaw = math.rad(flight.Yaw)
    local ahead = math.cos(yaw) * normal.y - math.sin(yaw) * normal.x
    local side = math.cos(yaw) * normal.x + math.sin(yaw) * normal.y
    local tall = math.max(MIN_TALL, math.sqrt(ahead * ahead + normal.z * normal.z))
    return math.deg(math.asin(Math.Clamp(-ahead / tall, -1, 1))), math.deg(math.atan2(side, tall))
end

function FlyPose.Align(flight, normal, rate, delta)
    local pitch, roll = FlyPose.SlopeAngles(flight, normal)
    local ease = FlyMath.Ease(rate, delta)
    flight.Pitch = flight.Pitch + (pitch - flight.Pitch) * ease
    flight.Roll = flight.Roll + (roll - flight.Roll) * ease
end

function FlyPose.TurnBack(flight, pitch, roll, yaw)
    flight.Pitch, flight.Roll, flight.Yaw = pitch, roll, yaw
    flight.PitchRate, flight.RollRate, flight.YawRate = 0, 0, 0
end

return FlyPose
