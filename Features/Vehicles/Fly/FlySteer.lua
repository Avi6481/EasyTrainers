local Math = require("Utils/Math")
local FlyMath = require("Features/Vehicles/Fly/FlyMath")
local FlyPose = require("Features/Vehicles/Fly/FlyPose")

local FlySteer = {}

local KMH_PER_MS = 3.6
local SPEED_CAP = 160
local PRESSED = 0.05
local PULL = 38
local BOOST_PULL = 2
local BRAKE = 70
local DRAG = 0.12
local SCRAPE = 10
local CLIMB = 18
local LIFT = 1.6
local FOLLOW = 5
local RATE_EASE = 6
local PITCH_RATE = 75
local ROLL_RATE = 110
local YAW_RATE = 55
local BANK_TURN = 50
local BANK_SPEED = 25
local LEVEL_ROLL = 1.8
local LEVEL_PITCH = 0.7
local PITCH_MOST = 85
local ROLL_MOST = 75
local LIMIT_RETURN = 180
local FLOOR_ALIGN = 6

local function Limit(value, most, inside, delta)
    if inside then return Math.Clamp(value, -most, most) end
    if value > most then return math.max(most, value - LIMIT_RETURN * delta) end
    if value < -most then return math.min(-most, value + LIMIT_RETURN * delta) end
    return value
end

function FlySteer.TopNow(options, boosting)
    local top = Math.InRange(options.Ranges.TopSpeed, options.TopSpeed) / KMH_PER_MS
    if boosting then top = top * Math.InRange(options.Ranges.Boost, options.Boost) end
    return math.min(top, SPEED_CAP)
end

function FlySteer.Throttle(flight, pad, delta, options)
    local top = FlySteer.TopNow(options, pad.Boosting)
    if pad.Brake > PRESSED then
        flight.Speed = flight.Speed - BRAKE * pad.Brake * delta
    elseif pad.Gas > PRESSED then
        local pull = PULL * pad.Gas
        if pad.Boosting then pull = pull * BOOST_PULL end
        if flight.Speed < top then flight.Speed = math.min(top, flight.Speed + pull * delta) end
    else
        flight.Speed = flight.Speed - flight.Speed * FlyMath.Ease(DRAG, delta)
        if flight.Touching then flight.Speed = flight.Speed - SCRAPE * delta end
    end

    if flight.Speed > top then flight.Speed = math.max(top, flight.Speed - BRAKE * delta) end
    flight.Speed = math.max(flight.Speed, 0)
end

function FlySteer.Turn(flight, pad, delta, options)
    local quick = Math.InRange(options.Ranges.Agility, options.Agility)
    local ease = FlyMath.Ease(RATE_EASE, delta)
    flight.PitchRate = flight.PitchRate + (pad.Pitch * PITCH_RATE * quick - flight.PitchRate) * ease
    flight.RollRate = flight.RollRate + (pad.Roll * ROLL_RATE * quick - flight.RollRate) * ease
    flight.YawRate = flight.YawRate + (pad.Yaw * YAW_RATE * quick - flight.YawRate) * ease

    local pitchIn = math.abs(flight.Pitch) <= PITCH_MOST
    local rollIn = math.abs(flight.Roll) <= ROLL_MOST
    flight.Pitch = flight.Pitch + flight.PitchRate * delta
    flight.Roll = flight.Roll + flight.RollRate * delta

    local bank = math.sin(math.rad(flight.Roll)) * Math.Clamp(flight.Speed / BANK_SPEED, 0, 1)
    flight.Yaw = flight.Yaw + (flight.YawRate - bank * BANK_TURN * quick) * delta

    if options.AutoLevel and not flight.Touching then
        if pad.Roll == 0 then flight.Roll = flight.Roll - flight.Roll * FlyMath.Ease(LEVEL_ROLL, delta) end
        if pad.Pitch == 0 then flight.Pitch = flight.Pitch - flight.Pitch * FlyMath.Ease(LEVEL_PITCH, delta) end
    end

    flight.Pitch = Limit(flight.Pitch, PITCH_MOST, pitchIn, delta)
    flight.Roll = Limit(flight.Roll, ROLL_MOST, rollIn, delta)
    flight.Yaw = Math.WrapYaw(flight.Yaw)
end

function FlySteer.Steer(flight, pad, delta, options)
    FlySteer.Throttle(flight, pad, delta, options)
    FlySteer.Turn(flight, pad, delta, options)

    if flight.Touching and pad.Climb <= 0 and pad.Pitch <= 0 then
        local roll = flight.Roll
        FlyPose.Align(flight, flight.Floor, FLOOR_ALIGN, delta)
        if pad.Roll ~= 0 then flight.Roll = roll end
    end

    FlyPose.Aim(flight)
    local want = FlyMath.Scale(flight.Front, flight.Speed)
    want.z = want.z + pad.Climb * CLIMB
    if flight.Lift > 0 then
        flight.Lift = flight.Lift - delta
        want.z = want.z + LIFT
    end
    flight.Move = FlyMath.Mad(flight.Move, FlyMath.Sub(want, flight.Move), FlyMath.Ease(FOLLOW, delta))
end

return FlySteer
