local Safe = require("Core/Safe")
local People = require("Utils/People")
local Vehicle = require("Utils/Vehicle")
local Impulse = require("Utils/Impulse")

local PickUpRules = {}

PickUpRules.Kinds = { None = 0, Body = 1, Car = 2, Loot = 3 }

local LOOT_SCAN = 64
local CAR_RISE = 0.7
local SIZE_BODY = 0.7
local SIZE_THING = 0.25
local SIZE_BIKE = 1.2
local SIZE_HUGE = 4.5
local SIZE_BIG = 2.9
local SIZE_CAR = 2.5
local MASS_HUGE = 6000
local MASS_BIG = 3300

local s_Names = {}

local function Name(text)
    local name = s_Names[text]
    if not name then
        name = CName.new(text)
        s_Names[text] = name
    end
    return name
end

local function IsA(object, class)
    return object ~= nil and Safe.Call(function() return object:IsA(class) end) == true
end

local function Flag(object, method, fallback)
    local ok, value = pcall(function() return object[method](object) end)
    if not ok or value == nil then return fallback end
    return value == true
end

function PickUpRules.Kind(target)
    if IsA(target, "NPCPuppet") then return PickUpRules.Kinds.Body end
    if IsA(target, "vehicleWheeledBaseObject") then return PickUpRules.Kinds.Car end
    if IsA(target, "gameLootObject") then return PickUpRules.Kinds.Loot end
    return PickUpRules.Kinds.None
end

local function RefuseBody(player, body)
    if Flag(body, "IsPlayerCompanion", true) then return "notify.pickup.companion" end
    if Flag(body, "IsCharacterChildren", true) then return "notify.pickup.kid" end
    if Flag(body, "IsVendor", true) then return "notify.pickup.vendor" end
    -- allies next to v got pulled in and flung, the game's friendly fire doesn't cover it
    -- since the ragdoll hit counts as the npc hitting itself
    local dead = People.IsDead(body)
    if not dead and People.Spared(player, body) then return "notify.pickup.ally" end

    local held = Safe.Call(function() return Game.GetMountingFacility():IsMountedToAnything(body:GetEntityID()) end)
    if held ~= false then return "notify.pickup.held" end
    if not dead and not Flag(body, "CanEnableRagdollComponent", false) then return "notify.pickup.strong" end
    return nil
end

-- cars the story is driving or animating were still getting grabbed by the black hole and pushed by the force gun
function PickUpRules.StoryRide(player, target)
    if not IsA(target, "vehicleBaseObject") then return false end
    if Vehicle.SceneCar(target) then return true end

    local riders = Vehicle.Riders(target, player)
    if not riders then return true end
    for _, rider in ipairs(riders) do
        if People.IsBody(rider) then
            if Flag(rider, "IsPlayerCompanion", true) or Flag(rider, "IsCharacterChildren", true) then return true end
            if not People.IsDead(rider) and People.Spared(player, rider) then return true end
        end
    end
    return false
end

-- story people are fair game now, the game flagged every cop as story so the guns skipped them
function PickUpRules.Refuse(player, target)
    if not player or not target then return "notify.pickup.story" end

    local kind = PickUpRules.Kind(target)
    if kind == PickUpRules.Kinds.Body then return RefuseBody(player, target) end
    if Flag(target, "IsQuest", true) then return "notify.pickup.story" end
    if kind == PickUpRules.Kinds.Car then
        if Vehicle.Occupied(target) then return "notify.pickup.occupied" end
        if PickUpRules.StoryRide(player, target) then return "notify.pickup.story" end
    end
    return nil
end

function PickUpRules.WantedCar(car)
    local id = car and Safe.Call(function() return car:GetEntityID() end)
    if not id then return false end
    if Safe.Call(function() return Game.GetPreventionSpawnSystem():IsEntityRegistered(id) end) == true then return true end
    return Safe.Call(function()
        return Game.GetScriptableSystemsContainer():Get(Name("PreventionSystem")):IsRegistered(id)
    end) == true
end

function PickUpRules.Size(target, kind)
    kind = kind or PickUpRules.Kind(target)
    if kind == PickUpRules.Kinds.Body then return SIZE_BODY end
    if kind ~= PickUpRules.Kinds.Car then return SIZE_THING end
    if IsA(target, "vehicleBikeBaseObject") then return SIZE_BIKE end

    local mass = Impulse.Mass(target)
    if mass > MASS_HUGE then return SIZE_HUGE end
    if mass > MASS_BIG then return SIZE_BIG end
    return SIZE_CAR
end

function PickUpRules.Middle(target, kind)
    kind = kind or PickUpRules.Kind(target)
    if kind == PickUpRules.Kinds.Body then return People.Hips(target) end

    local at = target and Safe.Call(function() return target:GetWorldPosition() end)
    if not at then return nil end
    if kind == PickUpRules.Kinds.Car then return { x = at.x, y = at.y, z = at.z + CAR_RISE } end
    return { x = at.x, y = at.y, z = at.z }
end

function PickUpRules.Loot(object)
    local system = Game.GetTransactionSystem()
    if not object or not system then return 0 end

    local ok, found, list = pcall(function() return system:GetItemList(object) end)
    if not ok or not found or type(list) ~= "table" then return 0 end

    local worth = 0
    for index = 1, math.min(#list, LOOT_SCAN) do
        local data = list[index]
        if data then
            if Safe.Call(function() return data:HasTag(Name("Quest")) end) ~= false then return 2 end
            -- most gig keycards have no quest tag, so they got eaten like junk
            local special = Safe.Call(function()
                return data:HasTag(Name("IconicWeapon"))
                    or data:GetStatValueByType(gamedataStatType.IsItemIconic) > 0
                    or EnumInt(data:GetItemType()) == EnumInt(gamedataItemType.Gen_Keycard)
            end)
            if special ~= false then worth = 1 end
        end
    end
    return worth
end

return PickUpRules
