local Safe = require("Core/Safe")
local Notify = require("Utils/Notify")
local Player = require("Utils/Player")
local Records = require("Utils/Records")
local Vehicle = require("Utils/Vehicle")
local Catalog = require("Features/Vehicles/Catalog")
local Garage = require("Features/Vehicles/Garage")
local Spawner = require("Features/Vehicles/Spawner")

local LostParts = {}

local OUT_OF_THE_WAY = 500
local SETTLE = 1
local OUT_WAIT = 8

local LEAVING = 1
local SPAWNING = 2

local s_Step = 0
local s_At = 0
local s_Old = nil
local s_Record = nil
local s_Transform = nil
local s_Label = nil

local function Garaged(record)
    local vehicle = Catalog.ByKey[Records.Key(record)]
    if vehicle and Garage.IsUnlocked(vehicle) then return vehicle end
    return nil
end

local function Remove(player, old, record)
    local id = old:GetEntityID()
    if Spawner.Owns(id) then
        Spawner.Despawn(player, id)
        return
    end

    local garaged = Garaged(record)
    if garaged then
        Game.GetVehicleSystem():DespawnPlayerVehicle(GarageVehicleID.Resolve(garaged.Id))
        return
    end

    local position = old:GetWorldPosition()
    Game.GetTeleportationFacility():Teleport(old, Vector4.new(position.x, position.y, position.z - OUT_OF_THE_WAY, 1), EulerAngles.new(0, 0, 0))
end

local function Others(player, vehicle)
    local riders = Vehicle.Riders(vehicle, player)
    if not riders then return true end
    for _, rider in ipairs(riders) do
        if not Player.Same(rider, player) and not Player.Same(rider, Player.Main()) then return true end
    end
    return false
end

function LostParts.Busy()
    return s_Step > 0
end

function LostParts.Refusal(player, vehicle)
    if not Player.IsDriver(player) then return "notify.vehicles.restore.driver" end
    local quest = Safe.Call(function() return vehicle:IsQuest() or vehicle:IsInQuestOrScenePhysicsState() end) ~= false
    if quest or Vehicle.DrivingBlocked(player) or Vehicle.SceneHoldsCar(player) then return "notify.vehicles.restore.story" end
    if Others(player, vehicle) then return "notify.vehicles.restore.others" end
    return nil
end

function LostParts.Restore(player, old)
    if s_Step > 0 then return Notify.Warning(L("notify.vehicles.restore.busy")) end
    local why = LostParts.Refusal(player, old)
    if why then return Notify.Warning(L(why)) end

    s_Record = old:GetRecordID()
    s_Transform = old:GetWorldTransform()
    s_Old = old:GetEntityID()
    local known = Catalog.ByKey[Records.Key(s_Record)]
    s_Label = known and known.Id or "mounted vehicle"

    Vehicle.Unmount(player, true)
    s_Step = LEAVING
    s_At = os.clock() + SETTLE
    Notify.Info(L("notify.vehicles.restoring"))
end

local function Inside(player)
    local mounted = Vehicle.Mounted(player)
    local hash = mounted and Safe.Call(function() return mounted:GetEntityID().hash end)
    return hash ~= nil and hash == s_Old.hash
end

local function Leave(player, now)
    if Inside(player) then
        if now - s_At < OUT_WAIT then return end
        s_Step = 0
        return Notify.Warning(L("notify.vehicles.restore.stuck"))
    end

    local old = Safe.Call(Game.FindEntityByID, s_Old)
    if old then Remove(player, old, s_Record) end
    s_Step = SPAWNING
    s_At = now + SETTLE
end

function LostParts.Update(player, now)
    if s_Step == 0 or now < s_At then return end
    if s_Step == LEAVING then return Leave(player, now) end

    s_Step = 0
    Spawner.SpawnAt(s_Record, s_Label, s_Transform)
end

function LostParts.Reset()
    s_Step = 0
    s_Old = nil
    s_Record = nil
    s_Transform = nil
end

return LostParts
