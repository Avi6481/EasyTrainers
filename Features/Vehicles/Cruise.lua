local Safe = require("Core/Safe")
local Impulse = require("Utils/Impulse")
local Notify = require("Utils/Notify")
local Vehicle = require("Utils/Vehicle")
local Controls = require("Features/Vehicles/Controls")
local Nitro = require("Features/Vehicles/Nitro")
local BunnyHop = require("Features/Vehicles/BunnyHop")
local InstantStop = require("Features/Vehicles/InstantStop")

local Cruise = {
    Enabled = false
}

local MIN_SPEED = 5
local TOP_SPEED = 85
local START_SUM = 1
local SUM_MIN = -0.75
local SUM_MAX = 4
local LEARN_GAS = 0.1
local LEARN_MISS = 2
local MISS_GAIN = 4
local MISS_LIMIT = 3
local SUM_GAIN = 2
local WANT_MIN = -1.5
local WANT_MAX = 8
local MIN_WANT = 0.01
local CRASH_DROP = 3
local SLOWED_MIN = 10
local SLOWED_SHARE = 0.4
local AIR_LIMIT = 4
local BRAKE_LIMIT = 0.1
local MAX_GAP = 0.3
local UPRIGHT = 0.5

local s_Cruising = false
local s_Car = nil
local s_Target = 0
local s_Sum = 0
local s_Seen = false
local s_Last = 0
local s_Air = 0
local s_Tick = nil

local function Hash(vehicle)
    return Safe.Call(function() return vehicle:GetEntityID().hash end)
end

local function Clamp(value, low, high)
    return math.max(low, math.min(high, value))
end

function Cruise.Active()
    return s_Cruising
end

function Cruise.Stop(tell)
    if not s_Cruising then return end
    s_Cruising = false
    s_Car = nil
    if tell then Notify.Info(L("notify.vehicles.cruise.off")) end
end

function Cruise.Pause()
    s_Tick = nil
    s_Seen = false
end

function Cruise.Reset()
    Cruise.Stop(false)
    Cruise.Pause()
end

local function Start(vehicle, along, ready)
    if not ready or along < MIN_SPEED then
        Notify.Warning(L("notify.vehicles.cruise.first"))
        return
    end

    s_Cruising = true
    s_Car = Hash(vehicle)
    s_Target = math.min(along, TOP_SPEED)
    s_Sum = START_SUM
    s_Seen = false
    s_Air = 0
    Notify.Info(tip("notify.vehicles.cruise.on", { speed = Vehicle.SpeedText(Vehicle.SpeedMph(vehicle)) }))
end

local function Stops(vehicle, step, ground, blocked)
    if Hash(vehicle) ~= s_Car or blocked or vehicle:IsFlippedOver() then return true end
    if Controls.Blocked() then return true end
    if not BunnyHop.Held() and (Controls.Handbrake() or InstantStop.Held()) then return true end
    if Controls.Brake() > BRAKE_LIMIT then return true end
    if ground then
        s_Air = 0
        return false
    end

    s_Air = s_Air + step
    return s_Air > AIR_LIMIT
end

local function Hold(vehicle, mass, step, forward, velocity, along)
    local miss = s_Target - along
    if miss > math.max(SLOWED_MIN, s_Target * SLOWED_SHARE) then
        Cruise.Stop(true)
        return
    end

    local gas = Controls.Gas()
    -- scripts can't read how hard each car slows itself, so the sum learns the push that holds the speed
    if gas < LEARN_GAS and math.abs(miss) < LEARN_MISS then s_Sum = Clamp(s_Sum + miss * step, SUM_MIN, SUM_MAX) end
    -- the speed term was floored at -1.5 before the hold push went on, so going faster than the set speed still pushed forward downhill
    local want = Clamp(math.min(MISS_GAIN * miss, MISS_LIMIT) + SUM_GAIN * s_Sum, WANT_MIN, WANT_MAX)
    if gas >= LEARN_GAS then want = math.max(want, 0) end
    local speed = math.sqrt(velocity.x * velocity.x + velocity.y * velocity.y + velocity.z * velocity.z)
    if speed > TOP_SPEED then want = math.min(want, 0) end
    if math.abs(want) < MIN_WANT then return end

    local push = mass * want * step
    Impulse.PushCentre(vehicle, forward.x * push, forward.y * push, forward.z * push)
end

local function Step(vehicle, mass, step, ground, blocked)
    local forward = vehicle:GetWorldForward()
    local velocity = vehicle:GetLinearVelocity()
    local along = velocity.x * forward.x + velocity.y * forward.y + velocity.z * forward.z

    if Controls.Pressed("Cruise") then
        if s_Cruising then
            Cruise.Stop(true)
        else
            Start(vehicle, along, ground and not blocked)
        end
        return
    end
    if not s_Cruising then return end

    if Stops(vehicle, step, ground, blocked) then
        Cruise.Stop(true)
        return
    end
    if not ground then
        s_Seen = false
        return
    end

    -- nothing slows a car this hard in one frame except a wall or another car, so let go instead of pushing into it
    if s_Seen and s_Last - along > CRASH_DROP then
        Cruise.Stop(true)
        return
    end
    s_Last = along
    s_Seen = true
    if Nitro.Boosting() then return end

    Hold(vehicle, mass, step, forward, velocity, along)
end

function Cruise.Update(player, vehicle, mass, now, step)
    if not Cruise.Enabled then return Cruise.Stop(false) end
    if not vehicle then return end

    local last = s_Tick
    s_Tick = now
    if not last or now - last > MAX_GAP or now < last then
        s_Seen = false
        return
    end

    if not Vehicle.IsWheeled(vehicle) or vehicle:IsDestroyed() or Vehicle.SceneCar(vehicle) then
        Cruise.Stop(false)
        return
    end
    if step <= 0 then return end

    local blocked = Vehicle.DrivingBlocked(player) or vehicle:IsAutoDriveModeEnabled()
    local up = vehicle:GetWorldUp()
    local ground = not vehicle:IsInAir() and not InstantStop.Held() and up.z > UPRIGHT and not vehicle:IsFlippedOver()
    Step(vehicle, mass, step, ground, blocked)
end

return Cruise
