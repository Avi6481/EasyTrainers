local Safe = require("Core/Safe")
local Group = require("Core/Group")
local State = require("Core/State")
local Aim = require("Utils/Aim")
local Impulse = require("Utils/Impulse")
local Math = require("Utils/Math")
local Notify = require("Utils/Notify")
local People = require("Utils/People")
local PickUpRules = require("Utils/PickUpRules")
local Player = require("Utils/Player")
local Vehicle = require("Utils/Vehicle")
local Weapon = require("Utils/Weapon")
local World = require("Utils/World")
local WorldFx = require("Utils/WorldFx")
local GunBeam = require("Features/Weapons/GunBeam")

local PickUpGun = {
    Enabled = false,
    Distance = 7,
    KeepHolding = false
}

local KINDS = PickUpRules.Kinds
local UPPER_RELOAD = 3
local UPPER_AIM = 6
local UPPER_TWO_GUNS = 7
local DISTANCE_MIN = 3
local DISTANCE_MAX = 20
local MAX_DELTA = 0.1
local HOLD_GRACE = 0.25
local LOOK_GAP = 0.1
local MARK_GAP = 0.1
local GRAB_REACH = 50
local HOLD_REACH = 80
local LOOSE_REACH = 1.5
local SAY_GAP = 6
local READY_AFTER_THROW = 0.5
local READY_AFTER_DROP = 0.3
local CAR_RISE = 0.7
local LIMP_GAP = 0.5
local CARRY_PULL = 6
local CARRY_FASTEST = 16
local CARRY_PUSH = 12
local CARRY_LIFT = 35
local RAGDOLL_RADIUS = 10000
local GLIDE_RATE = 9
local GLIDE_FASTEST = 30
local THROW_BODY = 200
local THROW_BODY_LIFT = 20
local THROW_THING = 24
local THROW_CAR = 32
local THROW_LIFT = 2.5
local FLY_TIME = 6
local FLY_SPIN = 140
local FALL = 11
local SLAM_PACE = 9
local KICK_REACH = 4
local SLAM_PUSH_MOST = 5500
local SLAM_PUSH_MASS = 3
local SET_DOWN_ABOVE = 1
local SET_DOWN_BELOW = 40
local MARK_FILL = 20
local THROWN_NPC = "BaseStatusEffect.ThrownNPC"
local NAME = "Pick Up Gun"

local Try = Safe.Tracker(NAME .. " ")

local s_Clock = Group.Clock(MAX_DELTA, true)
local s_Owner = nil
local s_Held = nil
local s_HeldKey = nil
local s_Kind = KINDS.None
local s_Size = 0
local s_Rise = 0
local s_Turn = 0
local s_Spot = nil
local s_Last = nil
local s_TookAt = 0
local s_LimpAt = 0
local s_AimedAt = 0
local s_Armed = false
local s_Lit = false
local s_LookAt = 0
local s_ReadyAt = 0
local s_SaidAt = 0
local s_SaidFor = nil
local s_Taught = false
local s_Mark = nil
local s_MarkKind = KINDS.None
local s_MarkBad = false
local s_MarkAt = 0
local s_Flyer = nil
local s_Down = false
local s_PressAt = -1
local s_UsedPress = -2
local s_VehicleGroup = nil
local s_View = { Rope = false, From = nil, To = nil, Spot = nil, Mark = false, MarkAt = nil, Tone = 1 }

local function Copy(v)
    return { x = v.x, y = v.y, z = v.z }
end

local function Scale(v, k)
    return { x = v.x * k, y = v.y * k, z = v.z * k }
end

local function Along(from, way, length)
    return { x = from.x + way.x * length, y = from.y + way.y * length, z = from.z + way.z * length }
end

local function Length(v)
    return math.sqrt(v.x * v.x + v.y * v.y + v.z * v.z)
end

local function Distance(a, b)
    return math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2 + (a.z - b.z) ^ 2)
end

local function Key(object)
    return object and Safe.Call(function() return tostring(object:GetEntityID().hash) end)
end

local function Attached(object)
    return object ~= nil and Safe.Call(function() return object:IsAttached() end) == true
end

local function Position(object)
    return object and Safe.Call(function()
        local at = object:GetWorldPosition()
        return { x = at.x, y = at.y, z = at.z }
    end)
end

local function Yaw(object)
    return object and Safe.Call(function() return object:GetWorldYaw() end) or 0
end

local function Ragdolling(body)
    return Safe.Call(function() return body:IsRagdolling() end) == true
end

local function Move(object, middle, rise, yaw)
    World.Place(object, { x = middle.x, y = middle.y, z = middle.z - rise }, yaw, 0, 0)
end

local function Shove(body, at, push)
    Safe.Call(function()
        body:QueueEvent(CreateRagdollApplyImpulseEvent(Vector4.new(at.x, at.y, at.z, 1), Vector4.new(push.x, push.y, push.z, 0), RAGDOLL_RADIUS))
    end)
end

local function Press(now)
    -- the menu never eats the fire button, so pulling the trigger with the menu open still threw things
    local down = Weapon.Shooting() and not State.Menu.Open and not State.OverlayOpen
    if down and not s_Down then s_PressAt = now end
    s_Down = down
    return down
end

local function Ready(player, now)
    return now >= s_ReadyAt and Player.Free(player)
end

local function CanHold(player)
    if not Player.Same(player, s_Owner) or not Player.Free(player) or not Attached(s_Held) then return false end
    local at, feet = Position(s_Held), Position(player)
    if not at or not feet or Distance(at, feet) > HOLD_REACH then return false end
    if s_Kind == KINDS.Car then return not Vehicle.Occupied(s_Held) end
    return true
end

local function Loose(player)
    local targeting = Game.GetTargetingSystem()
    local found = targeting and Safe.Call(function() return targeting:GetLookAtObject(player, false, false) end)
    if not found or PickUpRules.Kind(found) ~= KINDS.Loot then return nil end

    local point, at = Aim.Point(player), Position(found)
    if not point or not at or Distance(at, point) > LOOSE_REACH then return nil end
    return found
end

local function Aimed(player)
    local target = Aim.Object(player) or Loose(player)
    local kind = PickUpRules.Kind(target)
    if kind == KINDS.None then return nil end

    local at, feet = Position(target), Position(player)
    if not at or not feet or Distance(at, feet) > GRAB_REACH then return nil end
    -- there's only one flying slot, grabbing another car or item mid flight stopped the first one dead in the air
    if s_Flyer and kind > KINDS.Body and s_Flyer.Key ~= Key(target) then return nil end
    return target, kind
end

local function Say(target, why, now)
    local key = Key(target)
    if key == s_SaidFor and now < s_SaidAt + SAY_GAP then return end
    s_SaidFor, s_SaidAt = key, now
    Notify.Info(L(why))
end

local function Take(player, target, kind, now)
    local spot = PickUpRules.Middle(target, kind)
    if not spot then return end

    local key = Key(target)
    if s_Flyer and s_Flyer.Key == key then s_Flyer = nil end
    s_Owner = player
    s_Held, s_HeldKey, s_Kind = target, key, kind
    s_Size = PickUpRules.Size(target, kind)
    s_Rise = kind == KINDS.Car and CAR_RISE or 0
    s_Turn = Yaw(target) - Yaw(player)
    s_Spot, s_Last = spot, Copy(spot)
    s_TookAt, s_AimedAt = now, now
    s_Armed, s_LimpAt, s_Lit = false, 0, false
    if s_Taught then return end
    s_Taught = true
    Notify.Success(L("notify.weapons.pickuptaught"))
end

local function Look(player, now)
    local target, kind = Aimed(player)
    if not target then return end

    local why = PickUpRules.Refuse(player, target)
    if why then return Say(target, why, now) end
    Take(player, target, kind, now)
end

local function Goal(player)
    local eye, way, feet = Player.Eye(player), GunBeam.Forward(), Position(player)
    if not eye or not way or not feet then return nil end

    local reach = math.max(Math.Clamp(PickUpGun.Distance, DISTANCE_MIN, DISTANCE_MAX), s_Size + 2)
    local far = Along(eye, way, reach + s_Size)
    local foot = s_Rise + 0.3
    local floor = nil
    local hit = World.Ray(eye, far)
    if hit and s_Kind == KINDS.Loot and Distance(hit.position, s_Spot) < s_Size + 0.2 then
        hit = World.Ray(Along(s_Spot, way, s_Size + 0.1), far)
    end
    if hit then
        reach = math.max(s_Size + 1.2, Distance(eye, hit.position) - s_Size)
        if hit.normal and hit.normal.z > 0.5 then floor = hit.position.z + foot end
    end

    local goal = Along(eye, way, reach)
    if not floor then
        local top = Copy(goal)
        if s_Kind == KINDS.Loot then top.z = top.z - s_Size end
        local down = World.Ray(top, { x = goal.x, y = goal.y, z = goal.z - foot })
        if down then floor = down.position.z + foot end
    end
    if floor then goal.z = math.max(goal.z, floor) end

    local near = s_Size + 0.7
    local dx, dy = goal.x - feet.x, goal.y - feet.y
    if math.sqrt(dx * dx + dy * dy) < near and goal.z < eye.z + 2.5 then
        local ahead = Safe.Call(function() return player:GetWorldForward() end)
        if ahead then
            goal.x = feet.x + ahead.x * near
            goal.y = feet.y + ahead.y * near
        end
    end
    return goal
end

local function Carry(body, goal, dt, now)
    if not Ragdolling(body) and now >= s_LimpAt then
        s_LimpAt = now + LIMP_GAP
        People.Limp(body)
    end
    local at = People.Hips(body)
    if not at then return end
    local pace = Scale({ x = at.x - s_Last.x, y = at.y - s_Last.y, z = at.z - s_Last.z }, 1 / math.max(dt, 0.005))
    s_Last, s_Spot = Copy(at), Copy(at)
    if not Ragdolling(body) then return end

    local want = Scale({ x = goal.x - at.x, y = goal.y - at.y, z = goal.z - at.z }, CARRY_PULL)
    local speed = Length(want)
    if speed > CARRY_FASTEST then want = Scale(want, CARRY_FASTEST / speed) end
    local push = { x = want.x - pace.x, y = want.y - pace.y, z = want.z - pace.z }
    local force = Length(push)
    if force > CARRY_PUSH then push = Scale(push, CARRY_PUSH / force) end
    push.z = push.z + CARRY_LIFT * dt
    Shove(body, at, push)
end

local function VehicleRay(from, to)
    local system = Game.GetSpatialQueriesSystem()
    if not system then return nil end
    s_VehicleGroup = s_VehicleGroup or CName.new("Vehicle")
    local ok, found, result = pcall(function()
        return system:SyncRaycastByCollisionGroup(Vector4.new(from.x, from.y, from.z, 1), Vector4.new(to.x, to.y, to.z, 1), s_VehicleGroup, false, false)
    end)
    if not ok or not found or not result or not result.position then return nil end
    return Copy(result.position)
end

local function Skin(muzzle)
    local middle = s_Spot
    local way = { x = muzzle.x - middle.x, y = muzzle.y - middle.y, z = muzzle.z - middle.z }
    local length = Length(way)
    if length < 0.6 then return Copy(middle) end

    way = Scale(way, 1 / length)
    local gap = 0.45
    if s_Kind == KINDS.Car then
        gap = math.min(s_Size, length * 0.6)
        local hit = VehicleRay(muzzle, middle)
        if hit then gap = math.min(gap + 1, Distance(hit, middle) + 0.15) end
    end
    return Along(middle, way, math.min(gap, length * 0.8))
end

local function Show(player, gun)
    if not GunBeam.Shows() then return end
    local muzzle = GunBeam.Muzzle(player, gun)
    if not muzzle then return end

    local target = Skin(muzzle)
    if not s_Lit then
        s_Lit = true
        GunBeam.Grab(target)
    end
    s_View.Rope, s_View.From, s_View.To, s_View.Spot = true, muzzle, target, Copy(s_Spot)
end

local function Hold(player, gun, dt, now)
    if dt <= 0 then return end
    local goal = Goal(player)
    if not goal then return end

    if s_Kind == KINDS.Body then
        Carry(s_Held, goal, dt, now)
    else
        local step = Scale({ x = goal.x - s_Spot.x, y = goal.y - s_Spot.y, z = goal.z - s_Spot.z }, math.min(1, dt * GLIDE_RATE))
        local size, most = Length(step), GLIDE_FASTEST * dt
        if size > most then step = Scale(step, most / size) end
        s_Spot = Along(s_Spot, step, 1)
        Move(s_Held, s_Spot, s_Rise, Yaw(player) + s_Turn)
    end
    Show(player, gun)
end

local function Launch(thing, move, now)
    s_Flyer = {
        Object = thing,
        Key = Key(thing),
        Kind = s_Kind,
        Size = s_Size,
        Rise = s_Rise,
        At = Copy(s_Spot),
        Move = Copy(move),
        Yaw = Yaw(thing),
        Spin = Length(move) > 1 and FLY_SPIN or 0,
        End = now + FLY_TIME
    }
end

local function Fling(body, impulse)
    if Ragdolling(body) then
        local at = People.Hips(body)
        if at then Shove(body, at, impulse) end
        return
    end
    People.Fling(body, impulse)
end

local function Throw(player, gun, now)
    local held, kind = s_Held, s_Kind
    local way = GunBeam.Forward() or { x = 0, y = 0, z = 0 }
    if GunBeam.Shows() then
        local muzzle = GunBeam.Muzzle(player, gun)
        if muzzle then
            local skin = Skin(muzzle)
            GunBeam.Release(muzzle, skin)
            World.Burst(player, skin)
        end
    end
    s_Held, s_HeldKey = nil, nil
    s_Armed = false
    s_ReadyAt = now + READY_AFTER_THROW

    if kind == KINDS.Body then
        if People.IsDead(held) then
            Safe.Call(function() Game.GetStatusEffectSystem():ApplyStatusEffect(held:GetEntityID(), TweakDBID.new(THROWN_NPC)) end)
        end
        local push = Scale(way, THROW_BODY)
        push.z = push.z + THROW_BODY_LIFT
        Fling(held, push)
        return
    end
    local move = Scale(way, kind == KINDS.Car and THROW_CAR or THROW_THING)
    move.z = move.z + THROW_LIFT
    Launch(held, move, now)
end

local function Drop(now)
    local held = s_Held
    s_Held, s_HeldKey = nil, nil
    s_ReadyAt = now + READY_AFTER_DROP
    if held and s_Kind > KINDS.Body then Launch(held, { x = 0, y = 0, z = 0 }, now) end
end

local function Land(player, flyer, at, normal, pace)
    s_Flyer = nil
    if flyer.Kind == KINDS.Loot or normal.z > 0.7 then Move(flyer.Object, Along(at, normal, 0.1), 0, flyer.Yaw) end
    if pace < SLAM_PACE then return end

    if GunBeam.Shows() then
        World.Burst(player, Along(at, normal, 0.2))
        GunBeam.Slam(Along(at, normal, 0.1), normal)
    end
    World.Kick(player, at, KICK_REACH)
    if flyer.Kind ~= KINDS.Car then return end
    local push = math.min(SLAM_PUSH_MOST, Impulse.Mass(flyer.Object) * SLAM_PUSH_MASS)
    Safe.Call(Impulse.PushCentre, flyer.Object, normal.x * push, normal.y * push, normal.z * push)
end

local function StepFlyer(player, dt, now)
    local flyer = s_Flyer
    if not flyer then return end
    if now > flyer.End or not Attached(flyer.Object) or (flyer.Kind == KINDS.Car and Vehicle.Occupied(flyer.Object)) then
        s_Flyer = nil
        return
    end

    local move = flyer.Move
    move.z = move.z - FALL * dt
    local pace = Length(move)
    local way = Scale(move, 1 / math.max(pace, 0.1))
    local step = Scale(move, dt)
    local start = flyer.At
    local nose = flyer.Size + 0.1
    if flyer.Kind == KINDS.Car then
        local low = flyer.Size * 0.7
        nose = low + (flyer.Rise + 0.15 - low) * math.abs(way.z)
    else
        start = Along(start, way, flyer.Size)
    end

    local hit = World.Ray(start, Along(Along(flyer.At, step, 1), way, nose))
    if hit then return Land(player, flyer, hit.position, hit.normal or { x = 0, y = 0, z = 1 }, pace) end
    flyer.At = Along(flyer.At, step, 1)
    flyer.Yaw = flyer.Yaw + flyer.Spin * dt
    Move(flyer.Object, flyer.At, flyer.Rise, flyer.Yaw)
end

local function SetDown(object, kind, spot, rise, yaw)
    if not object or not spot or kind <= KINDS.Body or not Attached(object) then return end
    if kind == KINDS.Car and Vehicle.Occupied(object) then return end
    local ground = World.Ray({ x = spot.x, y = spot.y, z = spot.z + SET_DOWN_ABOVE }, { x = spot.x, y = spot.y, z = spot.z - SET_DOWN_BELOW })
    if ground then
        Move(object, { x = spot.x, y = spot.y, z = ground.position.z + 0.1 }, 0, yaw)
        return
    end
    Move(object, spot, rise, yaw)
end

local function AimMark(player, aiming, now)
    if not aiming or s_Held or not GunBeam.Shows() then
        s_Mark = nil
        return
    end
    if now >= s_MarkAt or now < s_MarkAt - 1 then
        s_MarkAt = now + MARK_GAP
        s_Mark = nil
        if Player.Free(player) then
            local target, kind = Aimed(player)
            if target then s_Mark, s_MarkKind, s_MarkBad = target, kind, PickUpRules.Refuse(player, target) ~= nil end
        end
    end
    if not s_Mark then return end
    if not Attached(s_Mark) then
        s_Mark = nil
        return
    end

    local at = PickUpRules.Middle(s_Mark, s_MarkKind)
    if not at then return end
    s_View.Mark, s_View.MarkAt, s_View.Tone = true, at, s_MarkBad and 0 or 1
end

local function Shot(player, gun, now)
    if s_Held then
        s_UsedPress = s_PressAt
        if s_PressAt > s_TookAt then Throw(player, gun, now) end
        return
    end
    if Player.TwoGuns(player) and now >= s_LookAt and Ready(player, now) then
        s_LookAt = now + LOOK_GAP
        Look(player, now)
        if s_Held then s_UsedPress = s_PressAt end
    end
end

local function Frame(player, gun, dt, now)
    StepFlyer(player, dt, now)
    local upper = Player.PsmInt(player, "UpperBody")
    local aiming = upper == UPPER_AIM
    if not aiming then s_Armed = true end

    local on = PickUpGun.Enabled
    if s_Held then
        if aiming or upper == UPPER_RELOAD or upper == UPPER_TWO_GUNS or PickUpGun.KeepHolding then s_AimedAt = now end
        if not on or not gun or now - s_AimedAt > HOLD_GRACE or not CanHold(player) then return Drop(now) end
        return Hold(player, gun, dt, now)
    end
    if on and gun and aiming and s_Armed and now >= s_LookAt and Ready(player, now) then
        s_LookAt = now + LOOK_GAP
        Look(player, now)
    end
    AimMark(player, on and gun ~= nil and aiming, now)
end

local function Live()
    return PickUpGun.Enabled and (s_View.Rope or s_View.Mark) and GunBeam.Shows()
end

local function Paint(project, _, height)
    if not GunBeam.Begin(project, height) then return end
    local now = os.clock()
    if s_View.Rope then
        GunBeam.Rope(s_View.From, s_View.To, now)
        GunBeam.Mark(s_View.Spot, 2, Math.Clamp(PickUpGun.Distance, DISTANCE_MIN, DISTANCE_MAX) / MARK_FILL, now)
    end
    if s_View.Mark then GunBeam.Mark(s_View.MarkAt, s_View.Tone, -1, now) end
end

local function Forget()
    s_Owner, s_Held, s_HeldKey, s_Flyer, s_Mark = nil, nil, nil, nil, nil
    s_Armed, s_Lit = false, false
    s_LookAt, s_ReadyAt, s_SaidAt, s_AimedAt, s_MarkAt = 0, 0, 0, 0, 0
    s_SaidFor = nil
    s_Down, s_PressAt, s_UsedPress = false, -1, -2
    s_View.Rope, s_View.Mark = false, false
    s_Clock:Reset()
end

function PickUpGun.Touches(object)
    local key = Key(object)
    if not key then return false end
    return key == s_HeldKey or (s_Flyer ~= nil and s_Flyer.Key == key)
end

function PickUpGun.Claimed()
    return s_Down and s_UsedPress == s_PressAt
end

function PickUpGun.Busy()
    return s_Held ~= nil or s_Flyer ~= nil
end

function PickUpGun.Initialize()
    WorldFx.Add(NAME, Live, Paint)
end

function PickUpGun.Update(player, now)
    local dt = s_Clock:Tick(now) * World.Pace()
    local down = Press(now)
    GunBeam.Warm(NAME, PickUpGun.Enabled)
    s_View.Rope, s_View.Mark = false, false
    if not PickUpGun.Enabled and not s_Held and not s_Flyer then
        s_Mark = nil
        return
    end
    -- with time stopped by the world map or a tutorial, pulled bodies stacked a push every frame
    if World.Frozen() then return end

    local gun = GunBeam.Gun()
    if PickUpGun.Enabled and down and gun then Shot(player, gun, now) end
    Frame(player, gun, dt, now)
end

function PickUpGun.Reset()
    -- the warm flag stays as it is here, resetting it loaded the beam effect twice or never let go
    Forget()
end

function PickUpGun.Shutdown()
    if s_Held and s_Spot then Try("set down", SetDown, s_Held, s_Kind, s_Spot, s_Rise, Yaw(s_Held)) end
    local flyer = s_Flyer
    if flyer then Try("set down", SetDown, flyer.Object, flyer.Kind, flyer.At, flyer.Rise, flyer.Yaw) end
    Forget()
    GunBeam.Warm(NAME, false)
end

return PickUpGun
