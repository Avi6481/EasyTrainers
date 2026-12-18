local Logger = require("Core/Logger")
local Player = require("Utils/Player")
local Vehicle = require("Utils/Vehicle")

local Teleport = {}

local LIFT = 0.5
local STANDOFF = 0.7
local MIN_FLAT = 0.01

local s_Listeners = {}
local s_Divert = nil

function Teleport.Listen(callback)
    table.insert(s_Listeners, callback)
end

function Teleport.Divert(handler)
    s_Divert = handler
end

function Teleport.Moved(player, position)
    local spot = { x = position.x, y = position.y, z = position.z }
    for _, callback in ipairs(s_Listeners) do
        local ok, err = pcall(callback, player, spot)
        if not ok then Logger.Log("Teleport listener failed: " .. tostring(err)) end
    end
end

function Teleport.Blocked(player)
    if not player then return "notify.player.missing" end
    if Player.IsPassenger(player) then return "notify.teleport.passenger" end
    -- one press used to pull V out of a locked scene or braindance, tier 2 walking scenes stay allowed
    if Player.SceneLocks(player) then return "notify.teleport.scene" end
    return nil
end

function Teleport.To(player, x, y, z)
    local why = Teleport.Blocked(player)
    if why then return false, why end

    local vehicle = Vehicle.SafeMounted(player)
    local target = vehicle or player
    local spot = { x = x, y = y, z = z + LIFT }
    local ok, err = pcall(function()
        local yaw = target:GetWorldYaw()
        if vehicle and s_Divert and s_Divert(player, vehicle, spot, yaw) then return end
        Game.GetTeleportationFacility():Teleport(target, Vector4.new(spot.x, spot.y, spot.z, 1), EulerAngles.new(0, 0, yaw))
    end)
    if not ok then
        Logger.Log("Teleport failed: " .. tostring(err))
        return false, "notify.teleport.failed"
    end

    -- noclip teleports V to its own spot every frame, it has to hear about this teleport or it drags V right back
    Teleport.Moved(player, spot)
    return true
end

-- landing right on the hit point put v inside walls, pillars and npcs
function Teleport.Standoff(player, point)
    if not point then return nil end
    local from = player and player:GetWorldPosition()
    if not from then return { x = point.x, y = point.y, z = point.z } end

    local wx, wy = from.x - point.x, from.y - point.y
    local flat = math.sqrt(wx * wx + wy * wy)
    if flat <= MIN_FLAT then return { x = point.x, y = point.y, z = point.z } end

    local pull = math.min(STANDOFF, flat) / flat
    return { x = point.x + wx * pull, y = point.y + wy * pull, z = point.z }
end

return Teleport
