local Impulse = require("Utils/Impulse")
local Controls = require("Features/Vehicles/Controls")
local Steady = require("Features/Vehicles/Steady")

local Nitro = {
    Enabled = false,
    Strength = 10
}

local TOP_SPEED = 90
local BELOW = 0.3
local BELOW_SCALE = 3

function Nitro.Boosting()
    return Nitro.Enabled and Controls.Held("Nitro")
end

function Nitro.Update(vehicle, mass, step, now)
    if not vehicle or not Nitro.Boosting() then return end

    local flying = vehicle:IsInAir()
    if flying and Steady.AirHop(now) then return end

    local forward = vehicle:GetWorldForward()
    local velocity = vehicle:GetLinearVelocity()
    local along = velocity.x * forward.x + velocity.y * forward.y + velocity.z * forward.z
    -- the engine zeroes any speed over 100 m/s, so nitro stops adding at 90
    local gain = math.min(Nitro.Strength * step, TOP_SPEED - along)
    if gain <= 0 then return end

    if flying then
        local push = math.min(mass * gain, Impulse.AirLimit(vehicle, step))
        Impulse.PushCentre(vehicle, forward.x * push, forward.y * push, forward.z * push)
        return
    end

    local push = mass * gain
    local below = math.min(BELOW, BELOW_SCALE / math.max(Nitro.Strength, 1))
    local centre = Impulse.MassCentre(vehicle)
    local up = vehicle:GetWorldUp()
    local at = { x = centre.x - up.x * below, y = centre.y - up.y * below, z = centre.z - up.z * below }
    Impulse.PushAt(vehicle, at, forward.x * push, forward.y * push, forward.z * push)
end

return Nitro
