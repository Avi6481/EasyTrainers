local Safe = require("Core/Safe")
local Aim = require("Utils/Aim")
local Notify = require("Utils/Notify")
local PickUpRules = require("Utils/PickUpRules")
local Player = require("Utils/Player")
local Vehicle = require("Utils/Vehicle")
local Spawner = require("Features/Vehicles/Spawner")

local StripCar = {}

local REACH = 100

local function Ask(ask)
    return Safe.Call(ask) == true
end

local function Far(player, car)
    local from, to = player:GetWorldPosition(), car:GetWorldPosition()
    return math.sqrt((to.x - from.x) ^ 2 + (to.y - from.y) ^ 2 + (to.z - from.z) ^ 2) > REACH
end

local function Exploded(car)
    return Safe.Call(function() return car:GetVehiclePS():GetHasExploded() end) == true
end

function StripCar.Refusal(player, car, mine)
    if Player.SceneLocks(player) or Vehicle.StoryRide(player) then return "notify.vehicles.story.scene" end
    if not car then return "notify.vehicles.strip.none" end
    if Far(player, car) then return "notify.vehicles.strip.far" end
    if mine and not Player.IsDriver(player) then return "notify.vehicles.driveronly" end
    if Vehicle.Kind(car) == "tank" then return "notify.vehicles.notthis" end
    if Exploded(car) then return "notify.vehicles.strip.wrecked" end
    if Ask(function() return car:IsQuest() end) or PickUpRules.StoryRide(player, car) then return "notify.vehicles.strip.story" end
    if Spawner.Owns(car:GetEntityID()) then return nil end
    -- a click instead of a hold, so V's own cars stay off limits, the parts only come back with Restore Lost Parts
    if Ask(function() return car:IsPlayerVehicle() end) then return "notify.vehicles.strip.own" end
    -- a parked car a gig put down is saved with the world and the gig may still need it, traffic and police come back fresh
    if not Ask(function() return car:IsCrowdVehicle() or car:IsPrevention() end) then return "notify.vehicles.strip.traffic" end
    return nil
end

function StripCar.Strip(player)
    local mine = Vehicle.Mounted(player)
    local car = mine
    if not car then
        local target = Aim.Object(player)
        if target and Aim.IsVehicle(target) and Vehicle.IsVehicle(target) then car = target end
    end

    local why = StripCar.Refusal(player, car, mine)
    if why then return Notify.Warning(L(why)) end

    -- the game only calls this when a car blows up or loads as a wreck, only the bumpers came off in testing, doors, hood and trunk stayed on
    car:DetachAllParts()
    Notify.Success(L(mine and "notify.vehicles.strip.mine" or "notify.vehicles.strip.done"))
end

return StripCar
