local Safe = require("Core/Safe")
local People = require("Utils/People")
local Player = require("Utils/Player")
local PickUpRules = require("Utils/PickUpRules")
local Records = require("Utils/Records")
local Vehicle = require("Utils/Vehicle")
local Hole = require("Features/Weapons/BlackHole/Hole")

local Cars = {}

local Kinds = PickUpRules.Kinds

local TRUNK = "trunk_body"
local CLAIMABLE = "Vehicle.v_sport1_rayfield_caliburn_murdered"
local FORCE_KILL = "BaseStatusEffect.ForceKill"
local STAND_LOW = 0.6
local STAND_HIGH = 4
local DOORS = { "seat_front_left", "seat_front_right", "seat_back_left", "seat_back_right", "trunk", "hood" }
local CAR_MARKERS = { "VehicleVariant", "Zzz03_MotorcycleVariant", "Zzz04_PreventionVehicleVariant" }
local PINS_FRESH = 0.25

local s_Names = {}
local s_Claimable = nil
local s_ForceKill = nil
local s_Pins = nil
local s_PinsUntil = 0

local function Name(text)
    local name = s_Names[text]
    if not name then
        name = CName.new(text)
        s_Names[text] = name
    end
    return name
end

local function SlotName(info)
    if not info then return nil end
    local slot = Safe.Call(function() return Game.NameToString(info.slotId.id) end)
    if type(slot) ~= "string" or slot == "" or slot == "None" then return nil end
    return slot
end

local function Slot(rider, car)
    local facility = Safe.Call(Game.GetMountingFacility)
    if not facility then return nil end
    local slot = SlotName(Safe.Call(function() return facility:GetMountingInfoSingleWithIds(rider:GetEntityID()) end))
    if slot then return slot end

    local key, carKey = Hole.Key(rider), Hole.Key(car)
    local id = Safe.Call(function() return car:GetEntityID() end)
    if not key or not carKey or not id then return nil end
    local lists = {
        Safe.Call(function() return facility:GetMountingInfoMultipleWithIds(id) end),
        Safe.Call(function() return facility:GetMountingInfoMultipleWithIds(EntityID.new(), id) end)
    }
    for _, infos in ipairs(lists) do
        for _, info in ipairs(type(infos) == "table" and infos or {}) do
            local parent = Safe.Call(function() return tostring(info.parentId.hash) end)
            local child = Safe.Call(function() return tostring(info.childId.hash) end)
            if parent == carKey and child == key then return SlotName(info) end
        end
    end
    return nil
end

local function InCrew(crew, rider)
    local key = Hole.Key(rider)
    if not crew or not key then return false end
    for _, id in ipairs(crew) do
        if tostring(id.hash) == key then return true end
    end
    return false
end

local function Trunk(car)
    local riders = Vehicle.Riders(car, Hole.Player)
    if not riders then return "someone's inside but the game won't say who" end
    for _, rider in ipairs(riders) do
        local slot = Slot(rider, car)
        if not slot then return "the game won't say where someone inside sits" end
        if slot == TRUNK then return "there's a body in the trunk" end
    end
    return ""
end

local function CarMarker(variant)
    local value = variant ~= nil and Safe.Call(function() return EnumInt(variant) end)
    if not value then return false end
    for _, name in ipairs(CAR_MARKERS) do
        if Safe.Call(function() return EnumInt(gamedataMappinVariant[name]) end) == value then return true end
    end
    return false
end

local function QuestLocked(ps)
    local locked = EnumInt(VehicleDoorInteractionState.QuestLocked)
    for _, door in ipairs(DOORS) do
        local state = Safe.Call(function() return EnumInt(ps:GetDoorInteractionState(EVehicleDoor[door])) end)
        if state == nil or state == locked then return true end
    end
    return false
end

local function Mappins()
    local system = Safe.Call(Game.GetMappinSystem)
    if not system then return nil end
    local world = gamemappinsMappinTargetType.World
    local pins = Safe.Call(function() return system:GetMappins(world) end)
    if type(pins) == "table" and #pins > 0 then return pins end

    local entries = Safe.Call(function() return system:GetMappinEntries(world) end)
    if type(entries) ~= "table" then return type(pins) == "table" and pins or nil end
    local list = {}
    for _, entry in ipairs(entries) do
        local pin = Safe.Call(function() return system:GetMappin(entry.id) end)
        if pin then table.insert(list, pin) end
    end
    return list
end

local function PinnedKeys()
    local pins = Mappins()
    if not pins then return nil end
    local keys = {}
    for _, pin in ipairs(pins) do
        local key = Safe.Call(function() return tostring(pin:GetEntityID().hash) end)
        if key and not keys[key] then
            if Safe.Call(function() return pin:IsQuestMappin() or pin:IsQuestEntityMappin() end) ~= false then
                keys[key] = true
            elseif not CarMarker(Safe.Call(function() return pin:GetVariant() end)) then
                keys[key] = true
            end
        end
    end
    return keys
end

local function Pinned(car)
    local key = Hole.Key(car)
    if not key then return true end
    local now = os.clock()
    if now >= s_PinsUntil then
        s_Pins = PinnedKeys()
        s_PinsUntil = now + PINS_FRESH
    end
    return not s_Pins or s_Pins[key] == true
end

local function Mounted(id)
    return Safe.Call(function() return Game.GetMountingFacility():IsMountedToAnything(id) end)
end

local function Bodies(crew)
    local list = {}
    for _, id in ipairs(crew) do
        local body = Safe.Call(function() return Game.FindEntityByID(id) end)
        if body then table.insert(list, { Id = id, Body = body }) end
    end
    return list
end

function Cars.Seated(car)
    local riders = Vehicle.Riders(car, Hole.Player)
    if not riders then return nil end
    local seated = {}
    for _, rider in ipairs(riders) do
        local slot = Slot(rider, car)
        if not slot then return nil end
        if slot ~= TRUNK then table.insert(seated, rider) end
    end
    return seated
end

function Cars.Aboard(car)
    if Hole.Flag(car, "IsPlayerMounted", true) then return "you're in it" end
    local player = Hole.Player
    if not player then return "" end

    local mine = Player.Vehicle(player)
    if mine and Player.Same(mine, car) then return "you're in it" end
    local feet = Hole.Position(player)
    local at = Hole.Position(car)
    if not feet or not at then return "" end
    local flat = math.sqrt((feet.x - at.x) ^ 2 + (feet.y - at.y) ^ 2)
    if flat < PickUpRules.Size(car, Kinds.Car) and feet.z > at.z + STAND_LOW and feet.z < at.z + STAND_HIGH then
        return "you're standing on it"
    end
    return ""
end

function Cars.Story(car, wanted)
    -- a test left every parked car alone as "not traffic", now a parked car goes in unless the game saves it or a quest touched it
    if Hole.Flag(car, "IsPlayerVehicle", true) then return "it's one of v's cars" end
    local id = Safe.Call(function() return car:GetRecordID() end)
    if not id then return "the game wouldn't say what it is" end
    if Safe.Call(function() return Game.GetVehicleSystem():IsVehiclePlayerUnlocked(id) end) ~= false then return "it's a car from v's garage" end
    s_Claimable = s_Claimable or TweakDBID.new(CLAIMABLE)
    -- the crashed caliburn in the badlands has a plain record with nothing on it, yet v can claim it
    if Records.SameId(id, s_Claimable) then return "v can claim it" end
    if Hole.IsQuest(car) then return "the story needs it" end

    local record = Safe.Call(function() return car:GetRecord() end)
    -- militech border and badlands chase cars have a saved record, the hole called them story cars
    if record and not wanted then
        local priority = Safe.Call(function()
            local found = record:Priority()
            if not found then return -1 end
            return EnumInt(found:Type())
        end)
        if priority == nil or priority == EnumInt(gamedataSpawnableObjectPriority.Quest) then return "it's a story car" end
        if Safe.Call(function() return record:Savable() end) ~= false then return "the game keeps it in the save, a gig or quest may need it" end
    end
    if record and Safe.Call(function() return record:TagsContains(Name("Immortal")) or record:TagsContains(Name("Invulnerable")) end) ~= false then
        return "the story keeps it in one piece"
    end

    local ps = Safe.Call(function() return car:GetVehiclePS() end)
    if not ps then return "the game wouldn't say what it is" end
    if Safe.Call(function() return ps:GetIsPlayerVehicle() end) ~= false then return "it's one of v's cars" end
    if Safe.Call(function() return ps:GetHasStateBeenModifiedByQuest() or ps:GetIsUiQuestModified() or ps:GetIsCrystalDomeQuestModified() end) ~= false then
        return "a quest has changed it"
    end
    if Safe.Call(function() return ps:HasCustomMappin() end) ~= false and not CarMarker(Safe.Call(function() return ps:GetCustomMappin() end)) then
        return "it has its own map marker"
    end
    if QuestLocked(ps) then return "a quest locked its doors" end
    if Vehicle.SceneCar(car) then return "a scene is moving it" end
    local trunk = Trunk(car)
    if trunk ~= "" then return trunk end
    if Pinned(car) then return "a quest marker is on it" end
    return ""
end

function Cars.Riders(car)
    local riders = Vehicle.Riders(car, Hole.Player)
    if not riders then return "someone's inside but the game won't say who" end
    local player = Hole.Player
    for _, rider in ipairs(riders) do
        if Hole.Flag(rider, "IsPlayer", true) then return "you're in it" end
        if not People.IsBody(rider) then return "something inside isn't a person" end
        if People.OffLimits(rider) or People.Tough(rider) then return "someone inside is off limits" end
        if not People.IsDead(rider) and People.Spared(player, rider) then return "someone on your side is inside" end
        if People.Downed(rider) then return "someone inside is knocked out" end
        if PickUpRules.Loot(rider) ~= 0 then return "someone inside carries a quest item, iconic or keycard" end
    end
    return ""
end

function Cars.Stall(car)
    -- the game stops a traffic car this way once a crash knocks everyone inside out
    Safe.Call(function()
        local crowd = car:GetCrowdMemberComponent()
        if crowd then crowd:ChangeMoveType(Name("stop")) end
    end)
    Safe.Call(function() car:ApplyPermanentStun() end)
    Safe.Call(function()
        local alone = AIEvent.new()
        alone.name = Name("NoDriver")
        car:QueueEvent(alone)
    end)
end

local function ForceKill(player, id)
    s_ForceKill = s_ForceKill or TweakDBID.new(FORCE_KILL)
    return Safe.Call(function()
        return Game.GetStatusEffectSystem():ApplyStatusEffect(id, s_ForceKill, player:GetRecordID(), player:GetEntityID())
    end) == true
end

function Cars.Board(thing)
    local car = thing.Who
    local player = Hole.Player
    if not car or not player then return end
    local riders = Cars.Seated(car)
    if not riders or #riders == 0 then return end

    -- nobody ever got pulled out of a car, so riders now die in their seats like a car blast kills them and ride it in
    local crew, killed = {}, 0
    for _, body in ipairs(riders) do
        local id = People.IsBody(body) and Safe.Call(function() return body:GetEntityID() end)
        if id then
            table.insert(crew, id)
            if not People.IsDead(body) then
                if not ForceKill(player, id) then Safe.Call(function() body:Kill(player, false, false) end) end
                killed = killed + 1
            end
        end
    end
    thing.Crew = crew
    Cars.Stall(car)
    Hole.Note("grabbed " .. Hole.Called(car, Kinds.Car) .. " with " .. #crew .. " inside, killed " .. killed)
end

function Cars.Looted(body)
    local made = Safe.Call(function() return body:WasLootGenerated() end)
    if made == true then return true end
    if made == nil then return false end
    return Safe.Try("Black hole loot", function() body:ProcessLoot() end)
end

local function Dump(body, thing)
    local car = Hole.Called(thing.Who, Kinds.Car)
    if not People.IsDead(body) then
        Hole.Note("someone got out of " .. car .. " alive, left them alone")
        return
    end
    if not Cars.Looted(body) or PickUpRules.Loot(body) ~= 0 then
        Hole.Note("someone fell out of " .. car .. ", left them, they carry a quest item, iconic or keycard")
        return
    end
    Hole.Hide(body)
    Hole.Bury(body, thing.Spot)
    local key = Hole.Key(body)
    if key then Hole.Eaten[key] = true end
    Hole.Grave(body, Kinds.Body, thing.Spot)
    Hole.AteBodies = Hole.AteBodies + 1
    Hole.Note("someone fell out of " .. car .. ", ate them")
end

function Cars.Spill(thing)
    if #thing.Crew == 0 then return end
    -- the game's own death in a car throws bikers and fighting passengers out of the seat, so one that falls out goes in right away
    local seated = {}
    for _, one in ipairs(Bodies(thing.Crew)) do
        if Mounted(one.Id) ~= false then
            table.insert(seated, one.Id)
        else
            Dump(one.Body, thing)
        end
    end
    thing.Crew = seated
end

function Cars.Stowaway(thing)
    local riders = Cars.Seated(thing.Who)
    if not riders then return "someone got in" end
    for _, rider in ipairs(riders) do
        if Hole.Flag(rider, "IsPlayer", true) then return "you're in it" end
        if not InCrew(thing.Crew, rider) then return "someone got in" end
    end
    return ""
end

function Cars.CrewCarries(thing)
    for _, one in ipairs(Bodies(thing.Crew)) do
        if not People.IsDead(one.Body) then return "someone inside is still alive" end
        if not Cars.Looted(one.Body) or PickUpRules.Loot(one.Body) ~= 0 then return "someone inside carries a quest item, iconic or keycard" end
    end
    return ""
end

function Cars.Sink(thing)
    local count = 0
    for _, one in ipairs(Bodies(thing.Crew)) do
        Hole.Eaten[tostring(one.Id.hash)] = true
        count = count + 1
    end
    Hole.AteBodies = Hole.AteBodies + count
    return count
end

function Cars.Tuck(grave)
    local crew = grave.Crew
    if not crew or #crew == 0 then return end
    -- hiding is for good, so the crew waits until the car is really under, a car that didn't sink would keep invisible dead in its seats
    grave.Crew = {}
    for _, one in ipairs(Bodies(crew)) do
        Hole.Hide(one.Body)
        Hole.Grave(one.Body, Kinds.Body, grave.Spot)
    end
end

return Cars
