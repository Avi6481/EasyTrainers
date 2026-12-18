local Safe = require("Core/Safe")
local Math = require("Utils/Math")
local Vehicle = require("Utils/Vehicle")

local Aim = {}

local EYE_HEIGHT = 1.6

local function SameEntity(first, second)
    return first ~= nil and second ~= nil and first:GetEntityID().hash == second:GetEntityID().hash
end

function Aim.IsOwn(player, entity)
    if not entity then return true end
    if SameEntity(entity, player) then return true end
    return SameEntity(entity, Vehicle.SafeMounted(player))
end

function Aim.Object(player)
    local targeting = Game.GetTargetingSystem()
    if not targeting then return nil end

    local target = Safe.Call(function() return targeting:GetLookAtObject(player, true, false) end)
    if Aim.IsOwn(player, target) then return nil end
    return target
end

function Aim.Point(player)
    local targeting = Game.GetTargetingSystem()
    if not targeting then return nil end

    return Safe.Call(function() return targeting:GetLookAtPosition(player, true, false) end)
end

function Aim.Ray(player)
    local camera = Game.GetCameraSystem()
    local forward = camera and camera:GetActiveCameraForward()
    if not forward then return nil, nil end

    local position = player:GetWorldPosition()
    local origin = { x = position.x, y = position.y, z = position.z + EYE_HEIGHT }
    return origin, { x = forward.x, y = forward.y, z = forward.z }
end

function Aim.Distance(player, point)
    local position = player:GetWorldPosition()
    return Math.Length(point.x - position.x, point.y - position.y, point.z - position.z)
end

function Aim.Aiming(player)
    return Safe.Call(function()
        local blackboard = player:GetPlayerStateMachineBlackboard()
        return blackboard:GetInt(GetAllBlackboardDefs().PlayerStateMachine.UpperBody) == EnumInt(gamePSMUpperBodyStates.Aim)
    end) == true
end

function Aim.Scanning(player)
    return Safe.Call(function()
        local blackboard = player:GetPlayerStateMachineBlackboard()
        return blackboard:GetInt(GetAllBlackboardDefs().PlayerStateMachine.Vision) == EnumInt(gamePSMVision.Focus)
    end) == true
end

function Aim.IsPuppet(entity)
    return Safe.Call(function() return entity:IsPuppet() end) == true
end

function Aim.IsVehicle(entity)
    return Safe.Call(function() return entity:IsVehicle() end) == true
end

return Aim
