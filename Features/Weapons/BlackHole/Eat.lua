local Safe = require("Core/Safe")
local People = require("Utils/People")
local PickUpRules = require("Utils/PickUpRules")
local Spawner = require("Features/Vehicles/Spawner")
local Hole = require("Features/Weapons/BlackHole/Hole")
local Cars = require("Features/Weapons/BlackHole/Cars")

local Eat = {}

local Kinds = PickUpRules.Kinds

local BIG_CAR = 2.9
local SUNK = 500
local GRAVE_TRIES = 3
local GRAVE_WAIT = 0.3

local function IsA(object, class)
    return object ~= nil and Safe.Call(function() return object:IsA(class) end) == true
end

local function Id(object)
    return object and Safe.Call(function() return object:GetEntityID() end)
end

local function Mounted(object)
    return Safe.Call(function() return Game.GetMountingFacility():IsMountedToAnything(object:GetEntityID()) end)
end

local function Empty(object)
    return Safe.Call(function() return Game.GetTransactionSystem():RemoveAllItems(object) end)
end

function Eat.Sort(object)
    local kind = PickUpRules.Kind(object)
    if kind ~= Kinds.None then return kind end
    -- items lying on shelves and tables are one-item containers, not loot objects, so the hole never took them
    if IsA(object, "ContainerObjectSingleItem") then return Kinds.Loot end
    return Kinds.None
end

function Eat.Pickable(object)
    if IsA(object, "gameLootObject") then return true end
    return Hole.Flag(object, "IsContainer", false)
end

function Eat.Owned(object)
    local id = Id(object)
    return id ~= nil and Safe.Call(Spawner.Owns, id) == true
end

function Eat.Edible(object, sort)
    Hole.Why = ""
    if sort == Kinds.Body then
        if not People.IsBody(object) then return false end
        if People.Tough(object) then
            Hole.Why = "they can't die"
            return false
        end
        -- the hole's own pull knocks people down and that counted as knocked out, so nobody it grabbed was ever eaten, now only someone already down when grabbed stays whole
        if People.Downed(object) then
            Hole.Why = "they were already knocked out"
            return false
        end
        return true
    end
    if sort == Kinds.Car then
        Hole.Why = Cars.Aboard(object)
        if Hole.Why ~= "" then return false end
        if Eat.Owned(object) then return true end
        Hole.Why = Cars.Story(object, PickUpRules.WantedCar(object))
        return Hole.Why == ""
    end
    if sort == Kinds.Loot then
        if PickUpRules.Loot(object) == 0 then return true end
        Hole.Why = "it holds a quest item, iconic or keycard"
        return false
    end
    return false
end

function Eat.Takes(object, sort)
    if not Eat.Edible(object, sort) then return false end
    if sort == Kinds.Car then
        -- an empty car over 2.9 is kept out, but a truck with its driver inside got in and swung round the ring once he bailed
        if PickUpRules.Size(object, Kinds.Car) > BIG_CAR then
            Hole.Why = "it's too big"
            return false
        end
        Hole.Why = Cars.Riders(object)
        if Hole.Why == "" and not Cars.Seated(object) then Hole.Why = "the game won't say where someone inside sits" end
        return Hole.Why == ""
    end
    if sort == Kinds.Body and PickUpRules.Loot(object) ~= 0 then
        Hole.Why = "they carry a quest item, iconic or keycard"
        return false
    end
    return true
end

local function EatBody(player, body, thing)
    if not People.IsBody(body) then return false end
    -- a rider who never left the seat could be killed and buried right there in the car when the hole closed
    if Mounted(body) ~= false then
        Hole.Why = "they're still in the car"
        return false
    end
    if Hole.Flag(body, "IsPlayerCompanion", true) or People.Tough(body) then
        Hole.Why = "they're off limits"
        return false
    end
    if not People.IsDead(body) and People.Spared(player, body) then
        Hole.Why = "they're on your side"
        return false
    end
    -- bodies took gig keycards and iconics under the map, now the loot is made first like the game's disposal and a body holding one stays out
    if not Cars.Looted(body) or PickUpRules.Loot(body) ~= 0 then
        Hole.Why = "they carry a quest item, iconic or keycard"
        return false
    end
    if not People.IsDead(body) then Safe.Call(function() body:Kill(player, true, true) end) end
    Hole.Hide(body)
    Hole.Bury(body, thing.Spot)
    return true
end

local function EatCar(player, car, thing)
    Hole.Why = Cars.Aboard(car)
    if Hole.Why == "" then Hole.Why = Cars.Stowaway(thing) end
    if Hole.Why == "" then Hole.Why = Cars.CrewCarries(thing) end
    if Hole.Why ~= "" then return false end

    local owned = Eat.Owned(car)
    if not owned then
        -- the crew dying can drop a chase car off the police lists, so the answer from the grab is kept
        Hole.Why = Cars.Story(car, thing.Wanted or PickUpRules.WantedCar(car))
        if Hole.Why ~= "" then return false end
    end
    local inside = Cars.Sink(thing)
    Hole.Note("took " .. Hole.Called(car, Kinds.Car) .. " with " .. inside .. " inside")
    if owned then
        local id = Id(car)
        if id then Safe.Try("Black hole despawn", Spawner.Despawn, player, id) end
    end
    return true
end

function Eat.Eat(thing)
    Hole.Why = ""
    local object, player = thing.Who, Hole.Player
    if not object or not player or not Hole.Attached(object) then return false end
    if thing.Sort == Kinds.Body then return EatBody(player, object, thing) end
    if Hole.IsQuest(object) then
        Hole.Why = "the story needs it"
        return false
    end
    if thing.Sort == Kinds.Car then
        if not EatCar(player, object, thing) then return false end
        Hole.Bury(object, thing.Spot)
        return true
    end
    if thing.Sort ~= Kinds.Loot then return false end
    if PickUpRules.Loot(object) ~= 0 then
        Hole.Why = "it holds a quest item, iconic or keycard"
        return false
    end
    Hole.Bury(object, thing.Spot)
    -- emptying it is how the game hides a looted item, so it's gone even when the teleport doesn't take
    Empty(object)
    return true
end

local function Sank(grave)
    local object = grave.Who
    if not object or not Hole.Attached(object) then
        Cars.Tuck(grave)
        return true
    end
    local at = Hole.Position(object)
    if at and at.z < grave.Spot.z - SUNK then
        Cars.Tuck(grave)
        return true
    end
    if grave.Tries >= GRAVE_TRIES then
        local left = ""
        if #grave.Crew > 0 then left = ", left the " .. #grave.Crew .. " dead inside as they are" end
        Hole.Note(Hole.Called(object, grave.Sort) .. " didn't go under the map after " .. GRAVE_TRIES .. " tries" .. left)
        return true
    end
    grave.Tries = grave.Tries + 1
    grave.Next = Hole.Clock + GRAVE_WAIT
    if grave.Sort == Kinds.Body then Safe.Call(function() object:SetDisableRagdoll(true, true) end) end
    if grave.Sort == Kinds.Loot then Empty(object) end
    Hole.Bury(object, grave.Spot)
    return false
end

function Eat.Graves()
    local graves = Hole.Graves
    for index = #graves, 1, -1 do
        local grave = graves[index]
        if Hole.Clock >= grave.Next and Sank(grave) then table.remove(graves, index) end
    end
end

return Eat
