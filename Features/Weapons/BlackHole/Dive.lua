local Safe = require("Core/Safe")
local Math = require("Utils/Math")
local People = require("Utils/People")
local PickUpRules = require("Utils/PickUpRules")
local World = require("Utils/World")
local Hole = require("Features/Weapons/BlackHole/Hole")
local Cars = require("Features/Weapons/BlackHole/Cars")
local Eat = require("Features/Weapons/BlackHole/Eat")

local Dive = {}

local Kinds = PickUpRules.Kinds

local RAGDOLL_SOURCE = "EasyTrainer"
local CLOSING_PACE = 4
local MIN_DT = 0.005
local CAR_RISE = 0.7
local BODY_RISE = 0.95
local STILL_TIME = 0.8
local LIMP_GAP = 0.4
local STRAGGLER_GAP = 1.8
local STRAGGLER_WAIT = 0.5
local LEAD = 5
local MOST_SPEED = 18
local MOST_PUSH = 14
local LIFT = 35
local IMPULSE_RADIUS = 10000
local RINGS = {
    [Kinds.Body] = { Inner = 1.0, Fast = 6 },
    [Kinds.Car] = { Inner = 1.3, Fast = 4.5 },
    [Kinds.Loot] = { Inner = 0.6, Fast = 9 }
}

local s_Source = nil

local function Source()
    s_Source = s_Source or CName.new(RAGDOLL_SOURCE)
    return s_Source
end

local function Rate(dt)
    if Hole.State == Hole.Closing then return dt * CLOSING_PACE end
    return dt
end

local function Ring(thing)
    local at = Hole.At
    return { x = at.x + math.cos(thing.Turn) * thing.Radius, y = at.y + math.sin(thing.Turn) * thing.Radius, z = at.z + thing.Lift }
end

local function Place(object, at, rise, yaw, pitch, roll)
    return World.Place(object, { x = at.x, y = at.y, z = at.z - rise }, yaw, pitch, roll)
end

local function Cap(way, most)
    local size = math.sqrt(way.x * way.x + way.y * way.y + way.z * way.z)
    if size <= most then return way end
    local k = most / size
    return { x = way.x * k, y = way.y * k, z = way.z * k }
end

function Dive.SwirlFor(radius)
    -- one second from 100 m flung things through walls at 100 m/s, so far things take up to 3 s, anything inside 12 m still takes 1 s
    return 1 + Math.Clamp((radius - 12) / 40, 0, 2)
end

function Dive.Anchor(thing, at)
    local rx, ry = at.x - Hole.At.x, at.y - Hole.At.y
    thing.Radius = math.sqrt(rx * rx + ry * ry)
    thing.Turn = math.atan2(ry, rx)
    thing.Lift = at.z - Hole.At.z
    thing.Start = thing.Radius
    thing.Height = thing.Lift
    thing.Aim = at
    thing.Swirl = Dive.SwirlFor(thing.Radius)
end

local function Path(thing, rate)
    local swirl = thing.Swirl
    local k = Hole.Smoothstep(thing.Prog / swirl)
    local drop = Math.Clamp((thing.Prog - swirl) / Hole.DropTime, 0, 1)
    local ring = RINGS[thing.Sort] or RINGS[Kinds.Loot]
    thing.Radius = Hole.Lerp(k, thing.Start, math.min(ring.Inner, thing.Start)) * (1 - drop)
    thing.Lift = Hole.Lerp(k, thing.Height, 0) * (1 - drop)
    local spin = Math.Clamp(6 / math.max(thing.Radius, 0.35), 0.2, ring.Fast)
    thing.Turn = Hole.Wrap(thing.Turn + spin * rate)
end

local function Floor(thing, middle)
    local hit = World.Ray({ x = middle.x, y = middle.y, z = middle.z + 1.5 }, { x = middle.x, y = middle.y, z = middle.z - 2 })
    if not hit then return middle end
    local floor = hit.position.z + 0.9
    if hit.position.z < middle.z and middle.z < floor then
        thing.Lift = floor - Hole.At.z
        return { x = middle.x, y = middle.y, z = floor }
    end
    return middle
end

local function OverV(thing, middle)
    local feet = Hole.Position(Hole.Player)
    if not feet then return middle end
    local gap = Hole.Flat(middle, feet) - thing.Size - 0.6
    if gap >= 2 then return middle end
    local top = feet.z + 3.1
    if middle.z >= top then return middle end
    local beside = Hole.Smoothstep(1 - gap / 2)
    local level = Math.Clamp(middle.z + 1.5 - feet.z, 0, 1)
    return { x = middle.x, y = middle.y, z = Hole.Lerp(beside * level, middle.z, top) }
end

local function Carry(thing, body, at)
    thing.Carried = true
    thing.Spot = at
    Dive.Anchor(thing, at)
    thing.Prog = 0
    Safe.Call(function()
        body:QueueEvent(CreateDisableRagdollEvent(Source()))
        body:SetDisableRagdoll(true, true)
    end)
end

local function Tug(thing, body, at, pace, dt)
    local rate = Rate(dt)
    thing.Prog = thing.Prog + rate
    Path(thing, rate)
    local goal = Ring(thing)
    local span = math.max(dt, MIN_DT)
    local lead = { x = (goal.x - thing.Aim.x) / span, y = (goal.y - thing.Aim.y) / span, z = (goal.z - thing.Aim.z) / span }
    thing.Aim = goal
    local want = Cap({ x = (goal.x - at.x) * LEAD + lead.x, y = (goal.y - at.y) * LEAD + lead.y, z = (goal.z - at.z) * LEAD + lead.z }, MOST_SPEED)
    local push = Cap({ x = want.x - pace.x, y = want.y - pace.y, z = want.z - pace.z }, MOST_PUSH)
    push.z = push.z + LIFT * dt
    Safe.Call(function()
        body:QueueEvent(CreateRagdollApplyImpulseEvent(Vector4.new(at.x, at.y, at.z, 1), Vector4.new(push.x, push.y, push.z, 0), IMPULSE_RADIUS))
    end)
end

local function DiveBody(thing, dt, now)
    local body = thing.Who
    if not thing.Carried then
        local at = PickUpRules.Middle(body, Kinds.Body)
        if not at then return end
        local span = math.max(dt, MIN_DT)
        local pace = { x = (at.x - thing.Last.x) / span, y = (at.y - thing.Last.y) / span, z = (at.z - thing.Last.z) / span }
        thing.Last = at
        thing.Spot = at
        local limp = Hole.Flag(body, "IsRagdolling", false)
        if not limp then thing.Still = thing.Still + dt end
        if Hole.State ~= Hole.Closing then
            if limp then return Tug(thing, body, at, pace, dt) end
            if thing.Still < STILL_TIME then
                if now >= thing.LimpAt then
                    thing.LimpAt = now + LIMP_GAP
                    People.Limp(body)
                end
                if thing.Prog <= 0 then Dive.Anchor(thing, at) end
                return
            end
        end
        -- bodies that never went limp just stood there while everything else spun, and ragdolls fell metres behind once the collapse ran 4x, so both get carried in
        Carry(thing, body, at)
    end
    local rate = Rate(dt)
    thing.Prog = thing.Prog + rate
    Path(thing, rate)
    local goal = Ring(thing)
    thing.Yaw = Math.WrapYaw(thing.Yaw + 200 * rate, true)
    thing.Spot = goal
    Place(body, goal, BODY_RISE, thing.Yaw, 0, 0)
end

function Dive.Move(thing, dt, now)
    if dt <= 0 then return end
    if thing.Sort == Kinds.Body then return DiveBody(thing, dt, now) end

    local rate = Rate(dt)
    thing.Prog = thing.Prog + rate
    Path(thing, rate)
    local middle = Ring(thing)
    local rise = 0
    local k = Hole.Smoothstep(thing.Prog / thing.Swirl)
    if thing.Sort == Kinds.Car then
        Cars.Spill(thing)
        rise = CAR_RISE
        middle = Floor(thing, middle)
        -- if v stood still, cars in the ring went through v's chest or head every lap, so lift them over
        middle = OverV(thing, middle)
        thing.Yaw = Math.WrapYaw(thing.Yaw + (40 + 260 * k) * rate, true)
        thing.Pitch = 14 * k * math.sin(Hole.Clock * 3.1 + thing.Phase)
        thing.Roll = 24 * k * math.sin(Hole.Clock * 2.3 + thing.Phase * 1.7)
    else
        thing.Yaw = Math.WrapYaw(thing.Yaw + 360 * rate, true)
        thing.Pitch = Math.WrapYaw(thing.Pitch + 260 * rate, true)
        thing.Roll = Math.WrapYaw(thing.Roll + 150 * rate, true)
    end
    thing.Spot = middle
    Place(thing.Who, middle, rise, thing.Yaw, thing.Pitch, thing.Roll)
end

function Dive.Gulp(thing)
    if not thing.Edible then return false end
    if not Eat.Eat(thing) then
        thing.Edible = false
        Hole.Refuse(thing.Who, thing.Sort)
        return false
    end
    if thing.Key then Hole.Eaten[thing.Key] = true end
    Hole.GulpAt = Hole.Clock
    if thing.Sort == Kinds.Body then Hole.AteBodies = Hole.AteBodies + 1 end
    if thing.Sort == Kinds.Car then Hole.AteCars = Hole.AteCars + 1 end
    if thing.Sort == Kinds.Loot then Hole.AteItems = Hole.AteItems + 1 end
    Hole.Lay(thing)
    return true
end

function Dive.Swallow(thing)
    if not thing.Edible then return false end
    local finish = thing.Swirl + Hole.DropTime
    if thing.Prog < finish then return false end
    -- ragdolls trail behind the path and got eaten wherever they were after half a second, now a straggler is carried the rest of the way
    if thing.Sort == Kinds.Body and not thing.Carried and Math.Distance(thing.Spot, Hole.At) > STRAGGLER_GAP then
        if thing.Prog >= finish + STRAGGLER_WAIT then Carry(thing, thing.Who, thing.Spot) end
        return false
    end
    return Dive.Gulp(thing)
end

local function SetDown(thing)
    if thing.Sort ~= Kinds.Car and thing.Sort ~= Kinds.Loot then return end
    local object = thing.Who
    if not object or not Hole.Attached(object) then return end
    if thing.Sort == Kinds.Car then
        if #thing.Crew > 0 then Hole.Note("let go of " .. Hole.Called(object, Kinds.Car) .. " with " .. #thing.Crew .. " dead inside") end
        if Cars.Stowaway(thing) ~= "" then return end
    end

    local at = Hole.At
    local spot = { x = thing.Spot.x, y = thing.Spot.y, z = thing.Spot.z }
    local hit = World.Ray(at, spot)
    if hit then
        local full = Math.Distance(at, spot)
        if full > 0.1 then
            local keep = math.max(0, hit.distance - (thing.Size * 0.6 + 0.4)) / full
            spot = { x = at.x + (spot.x - at.x) * keep, y = at.y + (spot.y - at.y) * keep, z = at.z + (spot.z - at.z) * keep }
        end
    end
    local feet = thing.Sort == Kinds.Car and Hole.Position(Hole.Player)
    if feet then
        local gap = Hole.Flat(spot, feet)
        local need = thing.Size + 0.9
        if gap < need then
            local ax, ay = math.cos(thing.Phase), math.sin(thing.Phase)
            if gap > 0.1 then ax, ay = (spot.x - feet.x) / gap, (spot.y - feet.y) / gap end
            spot.x, spot.y = feet.x + ax * need, feet.y + ay * need
        end
    end
    local ground = World.Ray({ x = spot.x, y = spot.y, z = spot.z + 1 }, { x = spot.x, y = spot.y, z = spot.z - 40 })
    if ground then Place(object, { x = spot.x, y = spot.y, z = ground.position.z + 0.1 }, 0, thing.Yaw, 0, 0) end
end

function Dive.LetGo(thing)
    if thing.Sort ~= Kinds.Body then return SetDown(thing) end
    local body = thing.Who
    if not thing.Carried or not body or not Hole.Attached(body) then return end
    -- forcing a switched off ragdoll back on makes the game switch it off again once the body gets up, the last true stops that
    Safe.Call(function()
        body:SetDisableRagdoll(false, true, true)
        body:QueueEvent(CreateForceRagdollNoPowerPoseEvent(Source()))
    end)
end

return Dive
