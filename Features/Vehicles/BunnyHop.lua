local Impulse = require("Utils/Impulse")
local Controls = require("Features/Vehicles/Controls")
local Steady = require("Features/Vehicles/Steady")

local BunnyHop = {
    Enabled = false,
    Height = 2
}

local COOLDOWN = 0.6

local s_Next = 0

function BunnyHop.Held()
    return BunnyHop.Enabled and Controls.Held("BunnyHop")
end

function BunnyHop.Reset()
    s_Next = 0
end

function BunnyHop.Update(vehicle, mass, now)
    if not vehicle or not BunnyHop.Enabled or not Controls.Pressed("BunnyHop") or now < s_Next then return end
    s_Next = now + COOLDOWN

    Steady.Hopped(now, vehicle:IsInAir())
    local push = math.min(mass * math.sqrt(2 * Impulse.Gravity(vehicle) * BunnyHop.Height), Impulse.AirLimit(vehicle, 1))
    Impulse.PushCentre(vehicle, 0, 0, push)
end

return BunnyHop
