local Safe = require("Core/Safe")

local Player = {}

local EYE_HEIGHT = 1.6
local WALK_SCENE_TIER = 1
local LOCKED_SCENE_TIER = 2
local DRIVER_SEAT = "seat_front_left"
local VEHICLE_DRIVING = 1
local VEHICLE_DRIVER_COMBAT = 6
local HIGH_LEVEL_SWIMMING = 6
local STORY_SCENE_FIRST = 3
local STORY_SCENE_LAST = 5
local UPPER_BODY_TWO_GUNS = 7

local s_Names = {}
local s_CameraWorks = true

local function Name(text)
    local name = s_Names[text]
    if not name then
        name = CName.new(text)
        s_Names[text] = name
    end
    return name
end

local function Hash(object)
    if not object then return nil end
    return Safe.Call(function() return object:GetEntityID().hash end)
end

local function IsA(object, class)
    return object ~= nil and Safe.Call(function() return object:IsA(class) end) == true
end

function Player.Same(first, second)
    local hash = Hash(first)
    return hash ~= nil and hash == Hash(second)
end

function Player.Main()
    return Safe.Call(function() return Game.GetPlayerSystem():GetLocalPlayerMainGameObject() end)
end

function Player.Controlled()
    return Safe.Call(function() return Game.GetPlayerSystem():GetLocalPlayerControlledGameObject() end)
end

function Player.IsReplacer(player)
    return player ~= nil and Safe.Call(function() return player:IsReplacer() end) == true
end

function Player.IsV(player)
    if not player or Player.IsReplacer(player) then return false end
    return Player.Same(player, Player.Main())
end

function Player.NotV(player)
    if not player then return "notify.player.missing" end
    if not Player.IsV(player) then return "notify.player.notv" end
    return nil
end

function Player.IsDead(player)
    return player ~= nil and Safe.Call(function() return player:IsDead() end) == true
end

function Player.PsmInt(player, field)
    if not player then return -1 end
    return Safe.Call(function()
        return player:GetPlayerStateMachineBlackboard():GetInt(GetAllBlackboardDefs().PlayerStateMachine[field])
    end) or -1
end

function Player.SceneTier(player)
    return Player.PsmInt(player, "SceneTier")
end

function Player.HighLevel(player)
    return Player.PsmInt(player, "HighLevel")
end

function Player.Swimming(player)
    return Player.HighLevel(player) == HIGH_LEVEL_SWIMMING
end

function Player.HasTag(player, tag)
    if not player then return false end
    return Safe.Call(function()
        return Game.GetStatusEffectSystem():HasStatusEffectWithTag(player:GetEntityID(), Name(tag))
    end) == true
end

function Player.InWorkspot(player)
    if not player then return false end
    return Safe.Call(function() return Game.GetWorkspotSystem():IsActorInWorkspot(player) end) == true
end

function Player.Rewindable()
    return Safe.Call(function() return Game.GetSceneSystem():GetScriptInterface():IsRewindableSectionActive() end) == true
end

function Player.Vehicle(player)
    if not player then return nil end
    return Safe.Call(Game.GetMountedVehicle, player)
end

function Player.InVehicle(player)
    return Player.Vehicle(player) ~= nil
end

function Player.Seat(player)
    if not player then return nil end
    return Safe.Call(function()
        local info = Game.GetMountingFacility():GetMountingInfoSingleWithIds(player:GetEntityID())
        return Game.NameToString(info.slotId.id)
    end)
end

function Player.IsDriver(player)
    local vehicle = Player.Vehicle(player)
    if not vehicle or IsA(vehicle, "vehicleAVBaseObject") then return false end

    local seat = Player.Seat(player)
    if not seat then return Player.AtTheWheel(player) end
    return seat:find(DRIVER_SEAT, 1, true) ~= nil
end

function Player.IsPassenger(player)
    return Player.InVehicle(player) and not Player.IsDriver(player)
end

-- in story scenes the game swaps V to passenger controls but the gas and steer we read keep their last value
-- the old engine power and air control kept pushing on that, and IsDriver stays true in scenes and while V climbs in
function Player.AtTheWheel(player)
    local state = Player.PsmInt(player, "Vehicle")
    return state == VEHICLE_DRIVING or state == VEHICLE_DRIVER_COMBAT
end

function Player.SceneHolds(player)
    if not player then return true end
    if Player.IsReplacer(player) or Player.IsDead(player) or Player.SceneTier(player) > WALK_SCENE_TIER then return true end
    if Player.HasTag(player, "VehicleScene") or Player.Rewindable() then return true end
    return not Player.InVehicle(player) and Player.InWorkspot(player)
end

function Player.SceneLocks(player)
    if not player then return true end
    if Player.IsReplacer(player) or Player.SceneTier(player) > LOCKED_SCENE_TIER then return true end
    return Player.Rewindable()
end

function Player.StoryHolds(player)
    if Player.SceneHolds(player) or Player.HasTag(player, "BlockFastTravel") then return true end
    return Player.IsPassenger(player)
end

function Player.StoryHoldsClock(player)
    if not player then return true end
    if Player.HasTag(player, "NoTimeSkip") then return true end
    local level = Player.HighLevel(player)
    if level >= STORY_SCENE_FIRST and level <= STORY_SCENE_LAST then return true end
    return Player.SceneTier(player) > LOCKED_SCENE_TIER or Player.InWorkspot(player)
end

local function CameraSpot()
    if not s_CameraWorks then return nil end
    local ok, found, transform = pcall(function() return Game.GetCameraSystem():GetActiveCameraWorldTransform() end)
    if not ok then
        s_CameraWorks = false
        return nil
    end
    if not found or transform == nil then return nil end
    local position = Safe.Call(function() return transform.position end)
    if not position or (position.x == 0 and position.y == 0 and position.z == 0) then return nil end
    return position
end

function Player.Eye(player)
    local camera = CameraSpot()
    if camera then return { x = camera.x, y = camera.y, z = camera.z } end
    if not player then return nil end

    local position = Safe.Call(function() return player:GetWorldPosition() end)
    if not position then return nil end
    return { x = position.x, y = position.y, z = position.z + EYE_HEIGHT }
end

function Player.OnFoot(player)
    return Player.PsmInt(player, "Vehicle") == 0
end

function Player.Free(player)
    if not player or Player.IsDead(player) or Player.IsReplacer(player) then return false end
    if Player.SceneTier(player) > LOCKED_SCENE_TIER then return false end
    return Player.OnFoot(player)
end

function Player.TwoGuns(player)
    return Player.PsmInt(player, "UpperBody") == UPPER_BODY_TWO_GUNS
end

return Player
