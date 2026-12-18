local Safe = require("Core/Safe")
local Actors = require("Utils/Actors")
local Nearest = require("Utils/Nearest")
local Notify = require("Utils/Notify")
local People = require("Utils/People")
local PickUpRules = require("Utils/PickUpRules")
local Vehicle = require("Utils/Vehicle")
local World = require("Utils/World")
local Field = require("Features/Weapons/Magnet/Field")
local Motion = require("Features/Weapons/Magnet/Motion")

local Pull = {}

local SORTS = Field.Sorts
local KINDS = PickUpRules.Kinds
local TYPES = Actors.Types
local MOST_BODIES = 10
local MOST_CARS = 6
local MOST_ITEMS = 12
local FIND_GAP = 0.3
local WALK_GAP = 0.3
local WALK_RETRY = 1
local LOST_REACH = 10
local BIGGEST_CAR = 2.9
local SIGHT_SLACK = 0.8
local GOLDEN = 2.39996

local s_Near = Nearest.New(0, 0)
local s_Cars = Nearest.New(0, 0)
local s_Items = Nearest.New(0, 0)
local s_Bodies = Nearest.New(0, 0)
local s_Walk = Actors.New()
local s_FindAt = 0
local s_WalkNext = 0
local s_Player = nil
local s_Now = 0

local function Lanes(sort)
    if sort == SORTS.Body then return MOST_BODIES end
    if sort == SORTS.Car then return MOST_CARS end
    return MOST_ITEMS
end

local function SlotUsed(sort, slot)
    for _, thing in ipairs(Field.Things) do
        if thing.Sort == sort and thing.Slot == slot then return true end
    end
    return false
end

local function FreeSlot(sort)
    if sort == SORTS.Dragged then return 0 end
    for slot = 0, Lanes(sort) - 1 do
        if not SlotUsed(sort, slot) then return slot end
    end
    return nil
end

local function Destroyed(car)
    return Safe.Call(function() return car:IsDestroyed() end) ~= false
end

local function Free(player, object, now)
    if not Field.Attached(object) or Safe.Call(function() return object:IsPlayer() end) ~= false then return false end
    local key = Field.Key(object)
    if not key or Field.Tracks(key) or Field.Resting(key, now) or Field.Held(object) then return false end

    local kind = PickUpRules.Kind(object)
    if kind == KINDS.Body then return PickUpRules.Refuse(player, object) == nil end
    if Field.Quest(object) then return false end
    if kind == KINDS.Loot then return true end
    if kind ~= KINDS.Car or Destroyed(object) then return false end
    if not Vehicle.Occupied(object) and PickUpRules.Size(object, KINDS.Car) > BIGGEST_CAR then return false end
    return not PickUpRules.StoryRide(player, object)
end

local function InSight(object, kind)
    local middle = PickUpRules.Middle(object, kind)
    if not middle then return false end
    if kind == KINDS.Loot then middle.z = middle.z + 0.25 end
    local hit = World.Ray(Field.At, middle)
    if not hit then return true end
    return Field.Distance3(hit.position, middle) < SIGHT_SLACK
end

local function Teach()
    if Field.Taught then return end
    Field.Taught = true
    Notify.Success(L("notify.weapons.magnettaught"))
end

local function Take(object, kind)
    local sort = kind
    local most, count = MOST_ITEMS, Field.Count(kind)
    if kind == KINDS.Body then most = MOST_BODIES end
    if kind == KINDS.Car then
        most = MOST_CARS
        count = count + Field.Count(SORTS.Dragged)
        if Vehicle.Occupied(object) then sort = SORTS.Dragged end
    end
    if count >= most then return end
    local slot = FreeSlot(sort)
    if not slot then return end

    local key = Field.Key(object)
    local thing = nil
    local flying = Field.FlyerAt(key)
    if flying then
        thing = table.remove(Field.Flyers, flying)
    else
        local spot = PickUpRules.Middle(object, kind)
        if not spot then return end
        if kind == KINDS.Loot then spot.z = spot.z + 0.15 end
        thing = { Object = object, Key = key, Spot = spot, Move = { x = 0, y = 0, z = 0 }, Yaw = Field.Yaw(object), Pitch = 0, Roll = 0, Spin = 0, FlyEnd = 0 }
    end
    thing.Sort = sort
    thing.Size = PickUpRules.Size(object, kind)
    thing.Slot = slot
    thing.Seed = GOLDEN * slot + 0.7 * sort
    thing.Last = Field.Copy(thing.Spot)
    thing.Shown = Field.Copy(thing.Spot)
    thing.LimpAt = 0
    table.insert(Field.Things, thing)
    Teach()
end

local function TakeAll(list, kind)
    for _, object in ipairs(list.Objects) do
        local key = Field.Key(object)
        if key and not Field.Tracks(key) and InSight(object, kind) then Take(object, kind) end
    end
    list:Start(0, 0)
end

local function Lost(player, thing, feet)
    local object = thing.Object
    if not Field.Attached(object) then return true end
    if thing.Sort ~= SORTS.Body and Field.Quest(object) then return true end
    if Field.Distance3(feet, thing.Spot) > math.max(Field.Range(), Field.Distance()) + LOST_REACH then return true end
    if thing.Sort == SORTS.Car and Vehicle.Occupied(object) then return true end
    if thing.Sort == SORTS.Car or thing.Sort == SORTS.Dragged then return PickUpRules.StoryRide(player, object) end
    return false
end

local function Recheck(player)
    local feet = Field.Position(player)
    if not feet then return end
    for index = #Field.Things, 1, -1 do
        local thing = Field.Things[index]
        if Lost(player, thing, feet) then
            Safe.Call(Motion.SetDown, thing)
            table.remove(Field.Things, index)
        end
    end
end

function Pull.Find(player, now)
    if now < s_FindAt then return end
    s_FindAt = now + FIND_GAP
    Recheck(player)
    local room = MOST_BODIES - Field.Count(SORTS.Body)
    if room <= 0 then return end

    local feet = Field.Position(player)
    if not feet then return end
    local range = Field.Range()
    s_Near:Start(room, range)
    for _, body in ipairs(People.Near(player, range)) do
        local at = Field.Position(body)
        local far = at and Field.Distance3(feet, at)
        if far and s_Near:Wants(far) and Free(player, body, now) then s_Near:Add(body, far) end
    end
    TakeAll(s_Near, KINDS.Body)
end

local function Wants(kind)
    return kind == TYPES.Vehicle or kind == TYPES.Item or kind == TYPES.Puppet
end

local function Meet(object, far, group)
    if far > Field.Range() then return end
    local list, kind = s_Items, KINDS.Loot
    if group == TYPES.Vehicle then list, kind = s_Cars, KINDS.Car end
    if group == TYPES.Puppet then
        if not People.IsBody(object) or not People.IsDead(object) then return end
        list, kind = s_Bodies, KINDS.Body
    end
    if PickUpRules.Kind(object) ~= kind or not list:Wants(far) then return end
    if Free(s_Player, object, s_Now) then list:Add(object, far) end
end

function Pull.StopWalk()
    s_Walk:Stop()
end

function Pull.Walk(player, now)
    if not s_Walk:Busy() then
        if now < s_WalkNext then return end
        s_WalkNext = now + WALK_GAP
        local cars = MOST_CARS - Field.Count(SORTS.Car) - Field.Count(SORTS.Dragged)
        local items = MOST_ITEMS - Field.Count(SORTS.Item)
        local bodies = MOST_BODIES - Field.Count(SORTS.Body)
        if cars <= 0 and items <= 0 and bodies <= 0 then return end
        if not s_Walk:Start(player) then
            s_WalkNext = now + WALK_RETRY
            return
        end
        local range = Field.Range()
        s_Cars:Start(math.max(cars, 0), range)
        s_Items:Start(math.max(items, 0), range)
        s_Bodies:Start(math.max(bodies, 0), range)
    end
    s_Player, s_Now = player, now
    local done = s_Walk:Step(Meet, Wants)
    s_Player = nil
    if not done then return end

    s_WalkNext = now + WALK_GAP
    TakeAll(s_Cars, KINDS.Car)
    TakeAll(s_Items, KINDS.Loot)
    TakeAll(s_Bodies, KINDS.Body)
end

function Pull.Start(now)
    s_FindAt, s_WalkNext = now, now
end

function Pull.Forget()
    s_Walk:Stop()
    s_Near:Start(0, 0)
    s_Cars:Start(0, 0)
    s_Items:Start(0, 0)
    s_Bodies:Start(0, 0)
    s_FindAt, s_WalkNext = 0, 0
    s_Player = nil
end

return Pull
