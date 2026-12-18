local Teleport = require("Utils/Teleport")

local Upright = {}

local LIFT = 1

function Upright.Flip(vehicle, player)
    local position = vehicle:GetWorldPosition()
    local spot = Vector4.new(position.x, position.y, position.z + LIFT, 1)
    Game.GetTeleportationFacility():Teleport(vehicle, spot, EulerAngles.new(0, 0, vehicle:GetWorldYaw()))
    if player then Teleport.Moved(player, spot) end
end

return Upright
