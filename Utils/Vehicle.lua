local Safe = require("Core/Safe")
local Player = require("Utils/Player")
local Restrictions = require("Utils/Restrictions")
local World = require("Utils/World")

local Vehicle = {}

local DRIVER_SEAT = "seat_front_left"
local SPAWN_LIFT = 0.5
local GROUND_LIFT = 0.3
local GROUND_ABOVE = 3
local GROUND_BELOW = 10
local GROUND_REACH = 1.5
local TYPE_BIKE = 0
local TYPE_TANK = 2
local SCENE_TAGS = { "VehicleBlockExit", "VehicleNoInteraction", "VehicleScene", "VehicleFPP", "NoMovement" }
local RESTRICTION_PREFIX = "GameplayRestriction."
local RIDER_REACH = 6
local KPH_PER_MPH = 1.60934
local MPH_PER_MS = 2.23694

local s_CurveSet = nil
local s_CurveName = nil
local s_Settings = nil

local function IsA(object, class)
    return object ~= nil and Safe.Call(function() return object:IsA(class) end) == true
end

local function Hash(object)
    return object and Safe.Call(function() return object:GetEntityID().hash end)
end

function Vehicle.IsVehicle(entity)
    return entity ~= nil and entity:GetVehicleComponent() ~= nil
end

function Vehicle.Mounted(player)
    player = player or Game.GetPlayer()
    if not player then return nil end

    local vehicle = player:GetMountedVehicle()
    if not Vehicle.IsVehicle(vehicle) then return nil end
    return vehicle
end

function Vehicle.SafeMounted(player)
    return Safe.Call(Game.GetMountedVehicle, player)
end

function Vehicle.Mount(player, vehicle, seat)
    local component = Vehicle.IsVehicle(vehicle) and vehicle:GetVehicleComponent()
    if not component then return false end

    component:MountEntityToSlot(vehicle:GetEntityID(), player:GetEntityID(), CName.new(seat or DRIVER_SEAT))
    return true
end

function Vehicle.Unmount(player, force)
    local vehicle = Vehicle.Mounted(player)
    if not vehicle then return false end

    Game.GetWorkspotSystem():UnmountFromVehicle(vehicle, player, force == true)
    return true
end

local function SpawnZ(x, y, z)
    local hit = World.Ray({ x = x, y = y, z = z + GROUND_ABOVE }, { x = x, y = y, z = z - GROUND_BELOW })
    if hit and hit.position.z <= z + GROUND_REACH then return hit.position.z + GROUND_LIFT end
    return z + SPAWN_LIFT
end

function Vehicle.SpawnTransform(player, distance)
    local forward = player:GetWorldForward()
    local transform = player:GetWorldTransform()
    local position = transform.Position:ToVector4()
    local x, y = position.x + (forward.x * distance), position.y + (forward.y * distance)

    transform:SetPosition(transform, Vector4.new(x, y, SpawnZ(x, y, position.z), 1))
    return transform
end

function Vehicle.Kind(vehicle)
    if not vehicle then return nil end
    local kind = Safe.Call(function() return EnumInt(vehicle:GetRecord():Type():Type()) end)
    if kind == TYPE_BIKE then return "bike" end
    if kind == TYPE_TANK then return "tank" end
    return "car"
end

function Vehicle.IsWheeled(vehicle)
    return IsA(vehicle, "vehicleWheeledBaseObject")
end

function Vehicle.IsAV(vehicle)
    return IsA(vehicle, "vehicleAVBaseObject")
end

function Vehicle.Data(vehicle)
    if not vehicle then return nil end
    return Safe.Call(function() return vehicle:GetRecord():VehDataPackage() end)
end

function Vehicle.Seats(vehicle)
    local seats = {}
    local set = Safe.Call(function() return Vehicle.Data(vehicle):VehSeatSet() end)
    local count = set and Safe.Call(function() return set:GetVehSeatsCount() end) or 0
    for index = 0, count - 1 do
        local name = Safe.Call(function() return set:GetVehSeatsItem(index):SeatName() end)
        if name then table.insert(seats, name) end
    end
    return seats
end

function Vehicle.HasSeat(vehicle, seat)
    if not vehicle or not seat then return false end
    for _, name in ipairs(Vehicle.Seats(vehicle)) do
        if Game.NameToString(name) == seat then return true end
    end
    return false
end

local function ForeignTag(player, tag)
    if not Player.HasTag(player, tag) then return false end
    return not Restrictions.Owns(player, RESTRICTION_PREFIX .. tag)
end

function Vehicle.DrivingBlocked(player)
    if not player then return false end
    return ForeignTag(player, "NoDriving")
end

function Vehicle.SceneHoldsCar(player)
    if not player then return false end
    for _, tag in ipairs(SCENE_TAGS) do
        if ForeignTag(player, tag) then return true end
    end
    return false
end

function Vehicle.StoryRide(player)
    return Player.InVehicle(player) and Vehicle.SceneHoldsCar(player)
end

function Vehicle.SceneCar(vehicle)
    if not vehicle then return false end
    return Safe.Call(function() return vehicle:IsInQuestOrScenePhysicsState() or vehicle:IsPerformingSceneAnimation() end) ~= false
end

function Vehicle.Driving(player, vehicle)
    vehicle = vehicle or Player.Vehicle(player)
    if not vehicle or not Player.IsDriver(player) or not Player.AtTheWheel(player) then return false end
    if Safe.Call(function() return vehicle:IsInQuestOrScenePhysicsState() end) ~= false then return false end
    return not Player.HasTag(player, "VehicleScene")
end

local function Keep(rider, found, riders)
    local riderHash = Hash(rider)
    if riderHash and not found[tostring(riderHash)] then
        found[tostring(riderHash)] = true
        table.insert(riders, rider)
    end
end

local function MountedRiders(vehicle, hash, found, riders)
    local facility = Safe.Call(Game.GetMountingFacility)
    local id = Safe.Call(function() return vehicle:GetEntityID() end)
    if not facility or not id then return end

    -- the game's own scripts pass the car as the first id, the dump calls that one the child, so ask both ways and keep what sits in this car
    local lists = {
        Safe.Call(function() return facility:GetMountingInfoMultipleWithIds(id) end),
        Safe.Call(function() return facility:GetMountingInfoMultipleWithIds(EntityID.new(), id) end)
    }
    for _, infos in ipairs(lists) do
        for _, info in ipairs(type(infos) == "table" and infos or {}) do
            if Safe.Call(function() return info.parentId.hash end) == hash then
                Keep(Safe.Call(Game.FindEntityByID, info.childId), found, riders)
            end
        end
    end
end

local function PlayerRiders(hash, player, found, riders)
    for _, one in ipairs({ player, Player.Main() }) do
        if Hash(Player.Vehicle(one)) == hash then Keep(one, found, riders) end
    end
end

local function NearbyRiders(vehicle, hash, player, found, riders)
    local at = Safe.Call(function() return vehicle:GetWorldPosition() end)
    local from = player and Safe.Call(function() return player:GetWorldPosition() end)
    if not at or not from then return end

    local away = math.sqrt((at.x - from.x) ^ 2 + (at.y - from.y) ^ 2 + (at.z - from.z) ^ 2)
    local nearby = Safe.Call(function() return player:GetEntitiesAroundObject(away + RIDER_REACH, TSF_NPC()) end) or {}
    for _, body in ipairs(nearby) do
        local bodyHash = Hash(body)
        if bodyHash and not found[tostring(bodyHash)] and Hash(Safe.Call(Game.GetMountedVehicle, body)) == hash then
            Keep(body, found, riders)
        end
    end
end

function Vehicle.Riders(vehicle, player)
    local hash = Hash(vehicle)
    if not hash then return nil end

    local found, riders = {}, {}
    player = player or Player.Main()
    MountedRiders(vehicle, hash, found, riders)
    PlayerRiders(hash, player, found, riders)
    NearbyRiders(vehicle, hash, player, found, riders)
    if #riders == 0 and Vehicle.Occupied(vehicle) then return nil end
    return riders
end

function Vehicle.Occupied(vehicle)
    if not vehicle then return false end
    return Safe.Call(function() return vehicle:IsPlayerMounted() or vehicle:HasPassengers() end) ~= false
end

local function Curves()
    if not s_CurveSet then
        s_CurveSet = CName.new("vehicle_ui")
        s_CurveName = CName.new("speed_to_multiplier")
    end
    return s_CurveSet, s_CurveName
end

function Vehicle.RawToMph(raw)
    raw = math.abs(raw or 0)
    local stats = Game.GetStatsDataSystem()
    if not stats then return raw end

    local curveSet, curveName = Curves()
    -- the blackboard speed isn't what the dashboard shows, the game runs it through this curve first
    return raw * (stats:GetValueFromCurve(curveSet, raw, curveName) or 1)
end

function Vehicle.SpeedMph(vehicle)
    if not vehicle then return 0 end
    local raw = Safe.Call(function()
        return vehicle:GetBlackboard():GetFloat(GetAllBlackboardDefs().Vehicle.SpeedValue)
    end)
    return Safe.Call(Vehicle.RawToMph, raw) or 0
end

function Vehicle.MetresToMph(metres)
    return (metres or 0) * MPH_PER_MS
end

function Vehicle.GameUsesMph()
    if not s_Settings then s_Settings = { CName.new("/interface"), CName.new("SpeedometerUnits") } end
    return Safe.Call(function() return Game.GetSettingsSystem():GetVar(s_Settings[1], s_Settings[2]):GetIndex() == 1 end) == true
end

function Vehicle.SpeedText(mph, useMph)
    if useMph == nil then useMph = Vehicle.GameUsesMph() end
    if useMph then return string.format("%d mph", math.floor((mph or 0) + 0.5)) end
    return string.format("%d km/h", math.floor((mph or 0) * KPH_PER_MPH + 0.5))
end

return Vehicle
