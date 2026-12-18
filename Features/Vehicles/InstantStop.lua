local Controls = require("Features/Vehicles/Controls")
local BunnyHop = require("Features/Vehicles/BunnyHop")

local InstantStop = {
    Enabled = false
}

local MIN_SPEED = 0.5

local s_Held = true

function InstantStop.Reset()
    s_Held = true
end

function InstantStop.Held()
    return InstantStop.Enabled and s_Held
end

function InstantStop.Wait()
    s_Held = BunnyHop.Held() or (InstantStop.Enabled and Controls.Held("Stop"))
end

function InstantStop.Update(vehicle)
    if not vehicle then return end
    -- hop and stop can share keys, without this every hop stopped the car dead too
    if BunnyHop.Held() then
        s_Held = true
        return
    end

    local down = InstantStop.Enabled and Controls.Held("Stop")
    local velocity = vehicle:GetLinearVelocity()
    local speed = math.sqrt(velocity.x * velocity.x + velocity.y * velocity.y + velocity.z * velocity.z)
    if down and not s_Held and speed > MIN_SPEED then
        -- a push against the speed used to throw V forward, teleporting onto the same spot just zeroes the speed
        Game.GetTeleportationFacility():Teleport(vehicle, vehicle:GetWorldPosition(), vehicle:GetWorldOrientation():ToEulerAngles())
    end
    s_Held = down
end

return InstantStop
