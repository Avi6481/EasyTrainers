local Upright = require("Features/Vehicles/Upright")

local AutoFlip = {
    Enabled = false
}

local DELAY = 1.5

local s_Flipped = 0

function AutoFlip.Reset()
    s_Flipped = 0
end

function AutoFlip.Update(vehicle, delta, player)
    if not AutoFlip.Enabled or not vehicle or not vehicle:IsFlippedOver() then
        s_Flipped = 0
        return
    end

    s_Flipped = s_Flipped + delta
    if s_Flipped < DELAY then return end

    s_Flipped = 0
    Upright.Flip(vehicle, player)
end

return AutoFlip
