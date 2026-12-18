local Notify = require("Utils/Notify")
local Player = require("Utils/Player")
local Vehicle = require("Utils/Vehicle")
local Fly = require("Features/Vehicles/Fly/Fly")

local UnblockDriving = {
    Auto = false
}

local TAG = "NoDriving"

local s_Tag = nil

function UnblockDriving.Remove(player)
    s_Tag = s_Tag or CName.new(TAG)
    return pcall(function() StatusEffectHelper.RemoveStatusEffectsWithTag(player, s_Tag, 0) end)
end

function UnblockDriving.Now()
    local player = Game.GetPlayer()
    if not player then return Notify.Warning(L("notify.player.missing")) end
    if Fly.Busy() then return Notify.Warning(L("notify.debug.unblock.fly")) end
    if not Vehicle.DrivingBlocked(player) then return Notify.Info(L("notify.debug.unblock.nothing")) end

    if not UnblockDriving.Remove(player) then return Notify.Error(L("notify.debug.unblock.failed")) end
    Notify.Success(L("notify.debug.unblock.done"))
end

function UnblockDriving.Allowed(player)
    if not UnblockDriving.Auto or Fly.Busy() then return false end
    if not Player.IsV(player) or not Player.IsDriver(player) then return false end
    if not Vehicle.DrivingBlocked(player) or Vehicle.SceneHoldsCar(player) then return false end

    local tier = Player.SceneTier(player)
    return tier >= 0 and tier <= 1
end

return UnblockDriving
