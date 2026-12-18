local Safe = require("Core/Safe")
local Impulse = require("Utils/Impulse")
local Math = require("Utils/Math")
local People = require("Utils/People")
local Player = require("Utils/Player")
local Vehicle = require("Utils/Vehicle")
local World = require("Utils/World")
local GunBeam = require("Features/Weapons/GunBeam")
local Field = require("Features/Weapons/Magnet/Field")

local Motion = {}

local SORTS = Field.Sorts
local SCENE_TIER_LOCKED = 2
local SIXTH = 1.0471976
local GOLDEN = 2.3999632
local ITEM_SLOTS = 12
local BODY_SLOTS = 10
local CAR_RING = 2.4
local LIMP_GAP = 0.5
local TUG_PULL = 6
local TUG_FASTEST = 16
local TUG_PUSH = 12
local TUG_LIFT = 35
local DRAG_NEAR = 5
local DRAG_PULL = 1.2
local DRAG_FASTEST = 12
local DRAG_CHANGE = 8
local KICK_GAP = 0.35
local KICK_REACH = 4
local BLAST_ALLY_REACH = 6
local LAND_ALLY_REACH = 4
local REST_TIME = 1.2
local FLY_TIME = 6
local FALL = 11
local SLAM_PACE = 9
local SLAM_PUSH_MOST = 5500
local SLAM_PUSH_MASS = 3
local LET_GO_FASTEST = 20
local CONE = 0.45
local BURST_FADE = 3.6
local GLOW_FADE = 0.48
local GLOW_BLAST = 0.33

local function Fib(slot, count, squash)
    local total = math.max(count, 1)
    local z = (1 - 2 * (slot + 0.5) / total) * squash
    local r = math.sqrt(math.max(0, 1 - z * z))
    local a = GOLDEN * slot
    return { x = math.cos(a) * r, y = math.sin(a) * r, z = z }
end

local function Slot(thing)
    local at = Field.At
    if thing.Sort == SORTS.Car then
        local angle = Field.Spin * 0.5 + SIXTH * thing.Slot
        local tilt = thing.Slot % 2 == 1 and -0.12 or 0.3
        local ring = { x = math.cos(angle) * math.cos(tilt), y = math.sin(angle) * math.cos(tilt), z = math.sin(tilt) }
        return Field.Along(at, ring, thing.Size + CAR_RING)
    end

    local count, shell, squash, turn = ITEM_SLOTS, 0.8 + 0.12 * math.sin(Field.Clock * 6 + thing.Seed), 1, Field.Spin * 1.6
    if thing.Sort == SORTS.Body then count, shell, squash, turn = BODY_SLOTS, 2, 0.5, Field.Spin end
    local dir = Fib(thing.Slot, count, squash)
    local c, s = math.cos(turn), math.sin(turn)
    return Field.Along(at, { x = dir.x * c - dir.y * s, y = dir.x * s + dir.y * c, z = dir.z }, shell)
end

local function Tug(thing, dt, now)
    local body = thing.Object
    local at = People.Hips(body)
    if not at then return end
    local pace = Field.Scale(Field.Sub(at, thing.Last), 1 / math.max(dt, 0.005))
    thing.Last, thing.Spot, thing.Shown, thing.Move = Field.Copy(at), Field.Copy(at), Field.Copy(at), pace
    if not Field.Ragdolling(body) then
        if now >= thing.LimpAt then
            thing.LimpAt = now + LIMP_GAP
            People.Limp(body)
        end
        return
    end

    local want = Field.Scale(Field.Sub(Slot(thing), at), TUG_PULL)
    local speed = Field.Length(want)
    if speed > TUG_FASTEST then want = Field.Scale(want, TUG_FASTEST / speed) end
    local push = Field.Sub(want, pace)
    local force = Field.Length(push)
    if force > TUG_PUSH then push = Field.Scale(push, TUG_PUSH / force) end
    push.z = push.z + TUG_LIFT * dt
    Field.Shove(body, at, push)
end

local function Wall(from, to)
    local hit = World.Ray(from, to)
    if not hit then return nil end
    -- rays hit back faces too, so a hit right where the ray starts is the floor the thing lay on, not a wall
    if Field.Distance3(from, hit.position) < 0.03 then return nil end
    return hit
end

local function Slide(thing, step, dt)
    local skin = thing.Sort == SORTS.Car and thing.Size * 0.5 or 0.15
    local way = Field.Scale(step, 1 / Field.Length(step))
    local hit = Wall(thing.Spot, Field.Along(Field.Add(thing.Spot, step), way, skin))
    if not hit then return step end

    local normal = hit.normal or { x = 0, y = 0, z = 1 }
    local into = Field.Dot(thing.Move, normal)
    if into < 0 then thing.Move = Field.Along(thing.Move, normal, -into) end
    local along = Field.Scale(thing.Move, dt)
    local length = Field.Length(along)
    if length < 0.005 then return { x = 0, y = 0, z = 0 } end
    if Wall(thing.Spot, Field.Along(Field.Add(thing.Spot, along), along, skin / length)) then return { x = 0, y = 0, z = 0 } end
    return along
end

local function Turn(thing, dt)
    if thing.Sort ~= SORTS.Car then
        thing.Yaw = Field.Wrap180(thing.Yaw + 40 * dt)
        thing.Pitch = 14 * math.sin(Field.Clock * 1.3 + thing.Seed)
        thing.Roll = 14 * math.sin(Field.Clock * 1.1 + thing.Seed * 1.7)
        return
    end
    local face = Field.Sub(Field.At, thing.Spot)
    if Field.Length(face) > 0.5 then
        local wantYaw = math.deg(math.atan2(-face.x, face.y))
        local wantPitch = math.deg(math.atan2(face.z, Field.Flat(face)))
        local most = 150 * dt
        thing.Yaw = Field.Wrap180(thing.Yaw + Math.Clamp(Field.Wrap180(wantYaw - thing.Yaw), -most, most))
        thing.Pitch = thing.Pitch + Math.Clamp(Math.Clamp(wantPitch, -35, 35) - thing.Pitch, -most, most)
    end
    thing.Roll = 8 * math.sin(Field.Clock * 0.9 + thing.Seed)
end

local function OverV(player, thing)
    local spot = Field.Copy(thing.Spot)
    local feet = Field.Position(player)
    if not feet then return spot end

    local gap = Field.Flat(Field.Sub(spot, feet)) - thing.Size - 0.6
    local top = feet.z + 3.1
    if gap >= 2 or spot.z >= top then return spot end
    local beside = Field.Smoothstep(1 - gap / 2)
    local level = Math.Clamp(spot.z + 1.5 - feet.z, 0, 1)
    spot.z = spot.z + (top - spot.z) * beside * level
    return spot
end

local function Glide(thing, player, dt)
    local gap = Field.Sub(Slot(thing), thing.Spot)
    local near = Field.Length(gap)
    local stiff, most = 16, math.min(26, 3 + 3.5 * near)
    if thing.Sort == SORTS.Car then stiff, most = 9, math.min(20, 2 + 2.5 * near) end

    local pull = Field.Sub(Field.Scale(gap, stiff), Field.Scale(thing.Move, math.sqrt(stiff)))
    thing.Move = Field.Along(thing.Move, pull, dt)
    local speed = Field.Length(thing.Move)
    if speed > most then thing.Move = Field.Scale(thing.Move, most / speed) end
    local step = Field.Scale(thing.Move, dt)
    if Field.Length(step) > 0.02 then step = Slide(thing, step, dt) end
    thing.Spot = Field.Add(thing.Spot, step)
    Turn(thing, dt)

    local rise = 0
    thing.Shown = thing.Spot
    if thing.Sort == SORTS.Car then
        rise = Field.CarRise
        thing.Shown = OverV(player, thing)
    end
    Field.Place(thing.Object, thing.Shown, rise, thing.Yaw, thing.Pitch, thing.Roll)
end

local function Velocity(car)
    return Safe.Call(function()
        local pace = car:GetLinearVelocity()
        return { x = pace.x, y = pace.y, z = pace.z }
    end)
end

local function Busy(car)
    return Safe.Call(function() return car:IsInAir() or car:IsDestroyed() end) ~= false
end

local function Drag(thing, dt)
    local car = thing.Object
    local at = Field.Position(car)
    if not at then return end
    thing.Spot = { x = at.x, y = at.y, z = at.z + Field.CarRise }
    thing.Shown = thing.Spot
    if Busy(car) then return end

    local rel = { x = Field.At.x - at.x, y = Field.At.y - at.y, z = 0 }
    local gap = Field.Length(rel)
    local toward = gap > 0.2 and Field.Scale(rel, 1 / gap) or { x = 0, y = 0, z = 0 }
    local want = Field.Scale(toward, Math.Clamp((gap - DRAG_NEAR) * DRAG_PULL, 0, DRAG_FASTEST))
    local pace = Velocity(car)
    if not pace then return end
    local change = { x = want.x - pace.x, y = want.y - pace.y, z = 0 }
    local size, most = Field.Length(change), DRAG_CHANGE * dt
    if size > most then change = Field.Scale(change, most / size) end

    local push = Field.Scale(change, Impulse.Mass(car))
    local force = Field.Length(push)
    local limit = Impulse.AirLimit(car, dt)
    if force > limit then push = Field.Scale(push, limit / force) end
    if force < 1 then return end
    Impulse.PushCentre(car, push.x, push.y, push.z)
end

local function Keep(thing)
    return Field.Attached(thing.Object) and not Field.Held(thing.Object)
end

function Motion.Hold(player, dt, now)
    if dt <= 0 then return end
    for index = #Field.Things, 1, -1 do
        local thing = Field.Things[index]
        if not Keep(thing) then
            table.remove(Field.Things, index)
        elseif thing.Sort == SORTS.Body then
            Tug(thing, dt, now)
        elseif thing.Sort == SORTS.Dragged then
            Safe.Call(Drag, thing, dt)
        else
            Glide(thing, player, dt)
        end
    end
end

function Motion.Beside(thing, spot)
    local player = Field.Player
    if not player or thing.Sort ~= SORTS.Car then return spot end
    local feet = Field.Position(player)
    if not feet then return spot end

    local flat = { x = spot.x - feet.x, y = spot.y - feet.y, z = 0 }
    local gap = Field.Length(flat)
    local need = thing.Size + 0.9
    if gap >= need then return spot end
    local away = { x = math.cos(thing.Seed), y = math.sin(thing.Seed), z = 0 }
    if gap > 0.1 then away = Field.Scale(flat, 1 / gap) end
    return { x = feet.x + away.x * need, y = feet.y + away.y * need, z = spot.z }
end

local function Aside(thing)
    local shift = Field.Sub(Motion.Beside(thing, thing.Shown), thing.Shown)
    shift.z = 0
    local length = Field.Length(shift)
    if length < 0.05 then return end
    local away = Field.Scale(shift, 1 / length)
    local outward = Field.Dot(thing.Move, away)
    local want = 2 + 2.5 * length
    if outward < want then thing.Move = Field.Along(thing.Move, away, want - outward) end
end

function Motion.SetDown(thing)
    if thing.Sort ~= SORTS.Car and thing.Sort ~= SORTS.Item then return end
    local object = thing.Object
    if not Field.Attached(object) then return end
    if thing.Sort == SORTS.Car and Vehicle.Occupied(object) then return end

    -- a car held over v's head was set down right on v, the black hole keeps it a car length away
    local spot = Motion.Beside(thing, thing.Shown)
    local hit = World.Ray({ x = spot.x, y = spot.y, z = spot.z + 1 }, { x = spot.x, y = spot.y, z = spot.z - 40 })
    if hit then Field.Place(object, { x = spot.x, y = spot.y, z = hit.position.z + 0.1 }, 0, thing.Yaw, 0, 0) end
end

function Motion.SetDownAll()
    for _, thing in ipairs(Field.Things) do Safe.Call(Motion.SetDown, thing) end
    for _, thing in ipairs(Field.Flyers) do Safe.Call(Motion.SetDown, thing) end
    Field.Things, Field.Flyers = {}, {}
end

function Motion.LetGo()
    for _, thing in ipairs(Field.Things) do
        if thing.Sort == SORTS.Car or thing.Sort == SORTS.Item then
            local speed = Field.Length(thing.Move)
            if speed > LET_GO_FASTEST then thing.Move = Field.Scale(thing.Move, LET_GO_FASTEST / speed) end
            thing.Spot = thing.Shown
            thing.Spin = 0
            thing.FlyEnd = FLY_TIME
            if thing.Sort == SORTS.Car then Aside(thing) end
            table.insert(Field.Flyers, thing)
        end
    end
    Field.Things = {}
end

local function Cone(ahead)
    local way = {
        x = ahead.x + (math.random() * 2 - 1) * CONE,
        y = ahead.y + (math.random() * 2 - 1) * CONE,
        z = ahead.z + (math.random() * 2 - 1) * CONE
    }
    local length = Field.Length(way)
    if length < 0.05 then return ahead end
    return Field.Scale(way, 1 / length)
end

local function Launch(thing, way, now)
    Field.Rest(thing.Key, now + REST_TIME)
    local object = thing.Object
    if not Field.Attached(object) then return end
    local power = Field.Power()

    if thing.Sort == SORTS.Body then
        local fling = math.min(500, power * 6)
        local impulse = { x = way.x * fling, y = way.y * fling, z = way.z * fling + power }
        if Field.Ragdolling(object) then
            local at = People.Hips(object)
            if at then Field.Shove(object, at, impulse) end
        else
            People.Fling(object, impulse)
        end
        return
    end
    if thing.Sort == SORTS.Dragged then
        local mass = Impulse.Mass(object)
        local push = { x = way.x * 7 * mass, y = way.y * 7 * mass, z = (way.z * 7 + 1.5) * mass }
        local force = Field.Length(push)
        local limit = Impulse.AirLimit(object, 1)
        if force > limit then push = Field.Scale(push, limit / force) end
        Safe.Call(Impulse.PushCentre, object, push.x, push.y, push.z)
        return
    end

    local speed = power
    thing.Spin = 300
    if thing.Sort == SORTS.Car then
        speed = power * 0.75
        thing.Spin = 120
    end
    thing.Move = Field.Scale(way, speed)
    thing.Move.z = thing.Move.z + 2.5
    thing.Spot = thing.Shown
    thing.FlyEnd = FLY_TIME
    table.insert(Field.Flyers, thing)
end

function Motion.Blast(player, now)
    Field.Burst = 1
    Field.Glow = GLOW_BLAST
    local ahead = GunBeam.Forward()
    if ahead then
        for _, thing in ipairs(Field.Things) do Launch(thing, Cone(ahead), now) end
        Field.Things = {}
    end
    if now < Field.KickAt then return end
    Field.KickAt = now + KICK_GAP
    if not People.AllyNear(player, Field.At, BLAST_ALLY_REACH) then World.Kick(player, Field.At, KICK_REACH) end
end

function Motion.Fade(dt)
    if Field.Burst > 0 then
        Field.Burst = math.max(0, Field.Burst - BURST_FADE * dt)
        return
    end
    Field.Glow = math.max(Field.GlowLow, Field.Glow - GLOW_FADE * dt)
end

local function Land(thing, player, at, normal, pace)
    local object = thing.Object
    if thing.Sort == SORTS.Item or normal.z > 0.7 then
        local spot = Field.Along(at, normal, 0.1)
        local clear = Motion.Beside(thing, spot)
        if Field.Distance3(clear, spot) > 0.05 then
            thing.Shown = clear
            Motion.SetDown(thing)
            at = clear
        else
            Field.Place(object, spot, 0, thing.Yaw, 0, 0)
        end
    end
    if pace < SLAM_PACE or thing.Sort ~= SORTS.Car or not player then return end
    if not People.AllyNear(player, at, LAND_ALLY_REACH) then World.Kick(player, at, KICK_REACH) end
    local push = math.min(SLAM_PUSH_MOST, Impulse.Mass(object) * SLAM_PUSH_MASS)
    Safe.Call(Impulse.PushCentre, object, normal.x * push, normal.y * push, normal.z * push)
end

local function Fly(thing, player, dt)
    local object = thing.Object
    if thing.FlyEnd <= 0 or not Field.Attached(object) or Field.Held(object) then return true end
    if thing.Sort == SORTS.Car and Vehicle.Occupied(object) then return true end
    if dt <= 0 then return false end

    thing.FlyEnd = thing.FlyEnd - dt
    thing.Move.z = thing.Move.z - FALL * dt
    local pace = Field.Length(thing.Move)
    local step = Field.Scale(thing.Move, dt)
    local way = Field.Scale(thing.Move, 1 / math.max(pace, 0.1))
    local start = thing.Spot
    local nose, rise = thing.Size + 0.1, 0
    if thing.Sort == SORTS.Car then
        rise = Field.CarRise
        local low = thing.Size * 0.7
        nose = low + (rise + 0.15 - low) * math.abs(way.z)
    else
        start = Field.Along(start, way, thing.Size)
    end

    local hit = World.Ray(start, Field.Along(Field.Add(thing.Spot, step), way, nose))
    if hit then
        Land(thing, player, hit.position, hit.normal or { x = 0, y = 0, z = 1 }, pace)
        return true
    end
    local calm = math.max(0, 1 - 4 * dt)
    thing.Spot = Field.Add(thing.Spot, step)
    thing.Shown = thing.Spot
    thing.Yaw = Field.Wrap180(thing.Yaw + thing.Spin * dt)
    thing.Pitch, thing.Roll = thing.Pitch * calm, thing.Roll * calm
    Field.Place(object, thing.Spot, rise, thing.Yaw, thing.Pitch, thing.Roll)
    return false
end

function Motion.StepFlyers(player, dt)
    if #Field.Flyers == 0 then return end
    if Player.SceneTier(player) > SCENE_TIER_LOCKED then return Motion.SetDownAll() end
    for index = #Field.Flyers, 1, -1 do
        local ok, done = pcall(Fly, Field.Flyers[index], player, dt)
        if not ok or done then table.remove(Field.Flyers, index) end
    end
end

return Motion
