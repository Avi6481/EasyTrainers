local Safe = require("Core/Safe")
local Actors = require("Utils/Actors")
local Nearest = require("Utils/Nearest")
local Math = require("Utils/Math")
local People = require("Utils/People")
local PickUpRules = require("Utils/PickUpRules")
local World = require("Utils/World")
local Hole = require("Features/Weapons/BlackHole/Hole")
local Cars = require("Features/Weapons/BlackHole/Cars")
local Eat = require("Features/Weapons/BlackHole/Eat")
local Dive = require("Features/Weapons/BlackHole/Dive")

local Find = {}

local Kinds = PickUpRules.Kinds
local Types = Actors.Types

local FIND_GAP = 0.3
local WALK_GAP = 0.3
local WALK_RETRY = 1
local GUARD_EXTRA = 4
local GUARD_LOOT = 2
local SEARCH_MOST = 200
local SIGHT_GAP = 0.8
local LOOT_SIGHT_LIFT = 0.25
local TAU = math.pi * 2
local GOLDEN = 2.39996
local LANE_STAGGER = 5
local STAGGER_STEP = 0.08
local GUARD_MOST = 24
local GUARD_SAME = 0.5

local s_Near = Nearest.New(0, 0)
local s_Seen = {
    [Kinds.Car] = Nearest.New(0, 0),
    [Kinds.Loot] = Nearest.New(0, 0),
    [Kinds.Body] = Nearest.New(0, 0)
}
local s_Walk = Actors.New()
local s_FindAt = 0
local s_WalkNext = 0
local s_Tracked = {}
local s_Player = nil

local function Wanted(kind)
    return kind == Types.GameObject or kind == Types.Vehicle or kind == Types.Puppet or kind == Types.Item
end

local function Index()
    s_Tracked = {}
    for _, thing in ipairs(Hole.Things) do
        if thing.Key then s_Tracked[thing.Key] = true end
    end
end

function Find.Count(kind)
    local count = 0
    for _, thing in ipairs(Hole.Things) do
        if thing.Sort == kind then count = count + 1 end
    end
    return count
end

function Find.Most(kind)
    -- a 12 m hole held 10 people, 6 cars and 12 items at once, a 100 m one gets up to 24, 10 and 24 so the far side isn't still waiting when it closes
    local extra = Math.Clamp((Hole.Range - 12) / 88, 0, 1)
    if kind == Kinds.Body then return 10 + math.floor(14 * extra + 0.5) end
    if kind == Kinds.Car then return 6 + math.floor(4 * extra + 0.5) end
    if kind == Kinds.Loot then return 12 + math.floor(12 * extra + 0.5) end
    return 0
end

local function LaneUsed(kind, lane)
    for _, thing in ipairs(Hole.Things) do
        if thing.Sort == kind and thing.Lane == lane then return true end
    end
    return false
end

local function FreeLane(kind, toward)
    local lanes = math.max(Find.Most(kind), 1)
    local step = TAU / lanes
    local best, bestGap = -1, 100
    for lane = 0, lanes - 1 do
        if not LaneUsed(kind, lane) then
            if kind ~= Kinds.Car then return lane end
            local gap = math.abs(Hole.Wrap(Hole.CarSpin + step * lane - toward))
            if gap < bestGap then best, bestGap = lane, gap end
        end
    end
    return best
end

local function Track(object, kind)
    local spot = PickUpRules.Middle(object, kind)
    local key = Hole.Key(object)
    if not spot or not key then return nil end

    local thing = {
        Who = object,
        Key = key,
        Sort = kind,
        Size = PickUpRules.Size(object, kind),
        Spot = spot,
        Last = spot,
        Yaw = Safe.Call(function() return object:GetWorldYaw() end) or 0,
        Pitch = 0,
        Roll = 0,
        Prog = 0,
        Still = 0,
        LimpAt = 0,
        Carried = false,
        Edible = true,
        Wanted = false,
        Crew = {}
    }
    Dive.Anchor(thing, spot)
    local lane = FreeLane(kind, thing.Turn)
    if lane < 0 then return nil end
    thing.Lane = lane
    thing.Phase = GOLDEN * lane + 0.7 * kind
    thing.Prog = -STAGGER_STEP * (lane % LANE_STAGGER)
    table.insert(Hole.Things, thing)
    s_Tracked[key] = true
    return thing
end

local function Take(object, kind)
    if kind == Kinds.Car and Find.Count(Kinds.Car) >= Find.Most(Kinds.Car) then return end
    -- knocked out people and quest loot got grabbed and spun for the whole hole even though it would never eat them, now it leaves them alone
    if not Eat.Takes(object, kind) then
        local key = Hole.Key(object)
        if key and not Hole.Refused[key] then
            Hole.Refused[key] = true
            Hole.RefusedCount = Hole.RefusedCount + 1
        end
        Hole.Refuse(object, kind)
        return
    end
    local thing = Track(object, kind)
    if thing and kind == Kinds.Car then
        thing.Wanted = PickUpRules.WantedCar(object)
        Cars.Board(thing)
    end
end

local function InSight(object, kind)
    local middle = PickUpRules.Middle(object, kind)
    if not middle then return false end
    if kind == Kinds.Loot then middle.z = middle.z + LOOT_SIGHT_LIFT end
    local hit = World.Ray(Hole.At, middle)
    if not hit then return true end
    return Math.Distance(hit.position, middle) < SIGHT_GAP
end

local function TakeAll(list, kind)
    for _, object in ipairs(list.Objects) do
        local key = Hole.Key(object)
        if key and not s_Tracked[key] and InSight(object, kind) then Take(object, kind) end
    end
    list:Start(0, 0)
end

local function Free(player, object)
    if Hole.Flag(object, "IsPlayer", true) or not Hole.Attached(object) then return false end
    local key = Hole.Key(object)
    if not key or s_Tracked[key] or Hole.Held(object) then return false end
    if Hole.Eaten[key] or Hole.Refused[key] then return false end

    local kind = Eat.Sort(object)
    -- cars dropped out here without a word, so the log never said why one stayed, now Takes writes the reason
    if kind == Kinds.Car then return true end
    if kind == Kinds.Body then return PickUpRules.Refuse(player, object) == nil end
    if Hole.IsQuest(object) then return false end
    if kind == Kinds.Loot then return Eat.Pickable(object) and PickUpRules.Loot(object) < 2 end
    return false
end

local function Guard(spot)
    if #Hole.GuardSpots >= GUARD_MOST then return end
    for _, guarded in ipairs(Hole.GuardSpots) do
        if Math.Distance(guarded, spot) < GUARD_SAME then return end
    end
    table.insert(Hole.GuardSpots, spot)
end

local function Recheck(player)
    local things = Hole.Things
    for index = #things, 1, -1 do
        local thing = things[index]
        local object = thing.Who
        local why = ""
        if not object or not Hole.Attached(object) then
            why = "it's gone"
        else
            if Math.Distance(Hole.At, thing.Spot) > Hole.Range * 1.2 + 8 then why = "it got too far away" end
            if thing.Sort ~= Kinds.Body and Hole.IsQuest(object) then why = "the story needs it" end
            if thing.Sort == Kinds.Car then
                local inside = Cars.Stowaway(thing)
                if inside ~= "" then why = inside end
                if PickUpRules.StoryRide(player, object) then why = "the story needs it" end
            end
        end
        if why ~= "" then
            if object and thing.Sort == Kinds.Car then Hole.Note("let go of " .. Hole.Called(object, Kinds.Car) .. ", " .. why) end
            Dive.LetGo(thing)
            table.remove(things, index)
        end
    end
end

function Find.Find(player, now)
    if now < s_FindAt then return end
    s_FindAt = now + FIND_GAP
    Recheck(player)
    Index()

    s_Near:Start(Find.Most(Kinds.Body) - Find.Count(Kinds.Body), Hole.Range)
    Hole.AllySpots = {}
    local guard = Hole.PropReach() + GUARD_EXTRA
    local feet = Hole.Position(player)
    if not feet then return end
    local reach = Math.Clamp(Math.Distance(feet, Hole.At) + Hole.Range, 1, SEARCH_MOST)
    for _, body in ipairs(People.Near(player, reach)) do
        local spot = Hole.Position(body)
        if spot then
            local far = Math.Distance(Hole.At, spot)
            -- one ally anywhere near switched the prop pull off for the whole hole, now only props right next to them are left alone
            if far <= guard and People.Ally(player, body) then
                table.insert(Hole.AllySpots, spot)
            elseif s_Near:Wants(far) and Free(player, body) then
                s_Near:Add(body, far)
            end
        end
    end
    TakeAll(s_Near, Kinds.Body)
end

local function Meet(object, _, group)
    local at = Hole.Position(object)
    if not at then return end
    local far = Math.Distance(Hole.At, at)
    if far > Hole.Range then return end

    local kind = Kinds.Loot
    if group == Types.Vehicle then kind = Kinds.Car end
    if group == Types.Puppet then
        if not People.IsBody(object) or not People.IsDead(object) then return end
        kind = Kinds.Body
    end
    if Eat.Sort(object) ~= kind then return end
    if kind == Kinds.Loot and far <= Hole.PropReach() + GUARD_LOOT and (Hole.IsQuest(object) or PickUpRules.Loot(object) ~= 0) then Guard(at) end

    local list = s_Seen[kind]
    if list:Wants(far) and Free(s_Player, object) then list:Add(object, far) end
end

function Find.StopWalk()
    s_Walk:Stop()
end

function Find.Walk(player, now)
    if not s_Walk:Busy() then
        if now < s_WalkNext then return end
        s_WalkNext = now + WALK_GAP
        local cars = Find.Most(Kinds.Car) - Find.Count(Kinds.Car)
        local items = Find.Most(Kinds.Loot) - Find.Count(Kinds.Loot)
        local bodies = Find.Most(Kinds.Body) - Find.Count(Kinds.Body)
        if cars <= 0 and items <= 0 and bodies <= 0 then return end
        if not s_Walk:Start(player) then
            s_WalkNext = now + WALK_RETRY
            return
        end
        s_Seen[Kinds.Car]:Start(math.max(cars, 0), Hole.Range)
        s_Seen[Kinds.Loot]:Start(math.max(items, 0), Hole.Range)
        s_Seen[Kinds.Body]:Start(math.max(bodies, 0), Hole.Range)
    end

    Index()
    s_Player = player
    local done = s_Walk:Step(Meet, Wanted)
    s_Player = nil
    if not done then return end
    s_WalkNext = now + WALK_GAP
    TakeAll(s_Seen[Kinds.Car], Kinds.Car)
    TakeAll(s_Seen[Kinds.Loot], Kinds.Loot)
    TakeAll(s_Seen[Kinds.Body], Kinds.Body)
end

function Find.Begin(now)
    s_FindAt = now + 0.1
    s_WalkNext = now + 0.15
    s_Walk:Stop()
    s_Tracked = {}
end

function Find.Forget()
    s_Walk:Stop()
    s_Near:Start(0, 0)
    for _, list in pairs(s_Seen) do list:Start(0, 0) end
    s_Tracked = {}
    s_FindAt, s_WalkNext = 0, 0
end

return Find
