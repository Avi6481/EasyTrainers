local Safe = require("Core/Safe")
local Group = require("Core/Group")
local State = require("Core/State")
local Math = require("Utils/Math")
local Aim = require("Utils/Aim")
local Hud = require("Utils/Hud")
local Notify = require("Utils/Notify")
local People = require("Utils/People")
local PickUpRules = require("Utils/PickUpRules")
local Player = require("Utils/Player")
local Weapon = require("Utils/Weapon")
local World = require("Utils/World")
local WorldFx = require("Utils/WorldFx")
local GunBeam = require("Features/Weapons/GunBeam")
local PickUpGun = require("Features/Weapons/PickUpGun")
local MagnetGun = require("Features/Weapons/Magnet/MagnetGun")
local Hole = require("Features/Weapons/BlackHole/Hole")
local Eat = require("Features/Weapons/BlackHole/Eat")
local Dive = require("Features/Weapons/BlackHole/Dive")
local Find = require("Features/Weapons/BlackHole/Find")
local Props = require("Features/Weapons/BlackHole/Props")
local Look = require("Features/Weapons/BlackHole/Look")

local BlackHole = {
    Enabled = false,
    Range = 35,
    Time = 6,
    End = "Blast",
    Look = "Real"
}

BlackHole.Ends = { "Blast", "LetGo" }
BlackHole.Looks = { "Real", "GunBeam" }

local Kinds = PickUpRules.Kinds

local NAME = "Black Hole"
local LET_GO = "LetGo"
local GUN_BEAM = "GunBeam"
local RANGE = { Min = 5, Max = 100, Stock = 35 }
local TIME = { Min = 3, Max = 15, Stock = 6 }
local MAX_DELTA = 0.1
local SCENE_TIER_LOCKED = 2
local AIM_MOST = 80
local AIM_FALLBACK = 25
local AIM_BACK = 0.4
local TOO_CLOSE = 6
local LIFT_OVER_FEET = 1
local GROUND_LIFT = 0.3
local GROUND_DROP = 60
local HOVER = 1.8
local FLOOR_DROP = 30
local LEASH = 120
local LEASH_EXTRA = 40
local BLAST_MOST = 12
local SPIN_UP = 0.8
local CAR_SPIN = 0.75

local s_Clock = Group.Clock(MAX_DELTA, true)
local s_Down = false
local s_Blocked = false
local s_Press = 0
local s_Tried = -1
local s_Opened = -1

local function Menu()
    return State.Menu.Open or State.OverlayOpen or Hud.InMenu()
end

local function Press(frozen)
    local shooting = Weapon.Shooting()
    -- the menu never eats the fire button, so pulling the trigger with the menu open still opened holes, threw stuff and teleported v
    if Menu() then s_Blocked = true end
    if s_Blocked then
        if not shooting then s_Blocked = false end
        s_Down = false
        return false
    end
    if shooting and not s_Down then s_Press = s_Press + 1 end
    s_Down = shooting
    return shooting and not frozen
end

local function Yielded()
    return Safe.Call(PickUpGun.Claimed) == true or Safe.Call(MagnetGun.Claimed) == true
end

local function Forward(player)
    local way = GunBeam.Forward() or Safe.Call(function() return player:GetWorldForward() end)
    if not way then return nil end
    local size = math.sqrt(way.x * way.x + way.y * way.y + way.z * way.z)
    if size < 0.0001 then return nil end
    return { x = way.x / size, y = way.y / size, z = way.z / size }
end

local function Ahead(player, way)
    local ax, ay = way.x, way.y
    if math.sqrt(ax * ax + ay * ay) < 0.2 then
        local forward = Safe.Call(function() return player:GetWorldForward() end)
        if forward then ax, ay = forward.x, forward.y end
    end
    local size = math.sqrt(ax * ax + ay * ay)
    if size < 0.05 then return 0, 1 end
    return ax / size, ay / size
end

local function AimSpot(player, eye, way)
    local point = Aim.Point(player)
    local found = point ~= nil and (point.x ~= 0 or point.y ~= 0 or point.z ~= 0)
    if found then
        point = { x = point.x, y = point.y, z = point.z }
        found = Math.Distance(point, eye) < AIM_MOST
    end
    if not found then point = { x = eye.x + way.x * AIM_FALLBACK, y = eye.y + way.y * AIM_FALLBACK, z = eye.z + way.z * AIM_FALLBACK } end
    return { x = point.x - way.x * AIM_BACK, y = point.y - way.y * AIM_BACK, z = point.z - way.z * AIM_BACK }
end

local function Open(player, now)
    -- johnny's replacer body could open holes during his story bits and pull world stuff around
    if Player.IsDead(player) or Player.IsReplacer(player) or Player.SceneTier(player) > SCENE_TIER_LOCKED then return false end
    local feet = Hole.Position(player)
    local eye = Player.Eye(player)
    local way = Forward(player)
    if not feet or not eye or not way then return false end

    local spot = AimSpot(player, eye, way)
    local pushed = false
    if Hole.Flat(spot, feet) < TOO_CLOSE then
        local ax, ay = Ahead(player, way)
        spot = { x = feet.x + ax * TOO_CLOSE, y = feet.y + ay * TOO_CLOSE, z = math.max(spot.z, feet.z + LIFT_OVER_FEET) }
        pushed = true
    end
    local hole = { x = spot.x, y = spot.y, z = spot.z }
    local ground = World.Ray({ x = spot.x, y = spot.y, z = spot.z + GROUND_LIFT }, { x = spot.x, y = spot.y, z = spot.z - GROUND_DROP })
    if ground then hole.z = ground.position.z + HOVER end
    if World.Ray(eye, hole) then
        if pushed then
            Notify.Info(L("notify.weapons.blackholeroom"))
            return false
        end
        hole = { x = spot.x, y = spot.y, z = spot.z }
    end
    local floor = hole.z - HOVER
    local below = World.Ray(hole, { x = hole.x, y = hole.y, z = hole.z - FLOOR_DROP })
    if below then floor = below.position.z end

    Hole.Begin(player, hole, floor)
    Find.Begin(now)
    Props.Begin(now)
    World.Burst(player, hole)
    return true
end

local function Shot(player, now)
    if s_Opened == s_Press then return end
    if Hole.State == Hole.Open or s_Tried == s_Press then return end
    if Hole.State == Hole.Closing and Hole.CloseAge < Hole.CloseTime then return end
    if Yielded() then return end
    s_Tried = s_Press
    if Open(player, now) then s_Opened = s_Press end
end

local function Blast(player)
    local reach = math.min(Hole.Range, BLAST_MOST)
    if not People.AllyNear(player, Hole.At, reach) then World.Kick(player, Hole.At, reach) end
end

local function Report()
    Hole.Note("ate " .. Hole.AteBodies .. " people, " .. Hole.AteCars .. " cars, " .. Hole.AteItems .. " items, let go of " .. Hole.Kept .. ", left " .. Hole.RefusedCount .. " alone")
end

local function Keep(thing, mine)
    local object = thing.Who
    if not object or not Hole.Attached(object) or Hole.Held(object) then return false end
    if thing.Sort == Kinds.Body and not thing.Edible then return false end
    return not (mine and thing.Sort == Kinds.Car and Player.Same(mine, object))
end

local function Done(player)
    if Player.IsDead(player) or Player.SceneTier(player) > SCENE_TIER_LOCKED then return true end
    local feet = Hole.Position(player)
    if not feet then return true end
    return Math.Distance(feet, Hole.At) > math.max(LEASH, Hole.Range + LEASH_EXTRA)
end

local function LetGo(thing)
    Safe.Try("Black hole let go", Dive.LetGo, thing)
    Hole.Kept = Hole.Kept + 1
end

local function LetGoAll()
    for _, thing in ipairs(Hole.Things) do LetGo(thing) end
    Hole.Things = {}
end

local function Close(blast, finish)
    if Hole.State ~= Hole.Open then return end
    Hole.State = Hole.Closing
    Hole.CloseAge = 0
    Hole.Blast = blast
    Hole.KickLater = false
    local player = Hole.Player
    local things = Hole.Things
    for index = #things, 1, -1 do
        local thing = things[index]
        if not finish or not thing.Edible or not player then
            LetGo(thing)
            table.remove(things, index)
        end
    end
    Find.StopWalk()
    if not player then return end
    World.Burst(player, Hole.At)
    if not blast then return end
    -- the closing kick threw everything still on its way in back out, so it waits until the collapse has eaten them
    if finish then
        Hole.KickLater = true
    else
        Blast(player)
    end
end

local function Release()
    LetGoAll()
    Hole.KickLater = false
end

local function Step(thing, index, dt, now, mine, done)
    local things = Hole.Things
    if not Keep(thing, mine) then
        if thing.Sort == Kinds.Body then Dive.LetGo(thing) end
        table.remove(things, index)
        return
    end
    if done then
        -- things still on their way in got thrown back out when the hole closed, now the collapse swallows them
        if not Dive.Gulp(thing) then LetGo(thing) end
        table.remove(things, index)
        return
    end
    Dive.Move(thing, dt, now)
    if Dive.Swallow(thing) then
        table.remove(things, index)
    elseif not thing.Edible then
        -- something turned down at the last second went back to orbiting until the hole closed, now it's let go right there
        LetGo(thing)
        table.remove(things, index)
    end
end

local function Each(dt, now, done)
    local mine = Player.Vehicle(Hole.Player)
    local things = Hole.Things
    for index = #things, 1, -1 do
        local thing = things[index]
        if thing then Safe.Try("Black hole pull", Step, thing, index, dt, now, mine, done) end
    end
    return mine
end

local function Pull(player, dt, now)
    if dt <= 0 then return end
    Safe.Try("Black hole find", Find.Find, player, now)
    Safe.Try("Black hole walk", Find.Walk, player, now)
    Hole.CarSpin = Hole.Wrap(Hole.CarSpin + CAR_SPIN * dt * Hole.Smoothstep(Hole.Age / SPIN_UP))
    local mine = Each(dt, now, false)
    Safe.Try("Black hole props", Props.Step, player, mine, now)
end

local function Finish(dt, now)
    Hole.CloseAge = Hole.CloseAge + dt
    local done = Hole.CloseAge >= Hole.CloseTime
    local player = Hole.Player
    if player then Each(dt, now, done) end
    if not done then return end
    Hole.Things = {}
    Hole.State = Hole.Idle
    if Hole.KickLater and player then Blast(player) end
    Hole.KickLater = false
    Report()
end

local function Advance(player, dt, now)
    if Hole.State == Hole.Idle and #Hole.Graves == 0 then return end
    Hole.Clock = Hole.Clock + dt
    local same = player ~= nil and Player.Same(player, Hole.Player)
    if Hole.State == Hole.Open then
        if not BlackHole.Enabled or not same or Done(player) then
            Close(false, false)
        else
            Hole.Age = Hole.Age + dt
            if Hole.Age >= Hole.Time then Close(BlackHole.End ~= LET_GO, true) end
        end
    end
    if Hole.State == Hole.Open then
        Pull(player, dt, now)
    elseif Hole.State == Hole.Closing then
        if not BlackHole.Enabled or not same or Done(player) then Release() end
        Finish(dt, now)
    end
    Safe.Try("Black hole graves", Eat.Graves)
end

local function Forget()
    Hole.Forget()
    Find.Forget()
    Look.Forget()
    Hole.Clock = 0
    s_Clock:Reset()
    s_Down, s_Blocked = false, false
    s_Press, s_Tried, s_Opened = 0, -1, -1
end

function BlackHole.Busy()
    return Hole.State ~= Hole.Idle
end

function BlackHole.Claimed()
    return BlackHole.Enabled and s_Down and s_Opened == s_Press
end

function BlackHole.Initialize()
    WorldFx.Add(NAME, Look.Live, Look.Draw)
    MagnetGun.WaitFor(BlackHole.Busy)
end

function BlackHole.Update(player, now)
    GunBeam.Warm(NAME, BlackHole.Enabled)
    if not BlackHole.Enabled then
        s_Down, s_Blocked = Weapon.Shooting(), false
        if Hole.State == Hole.Idle and #Hole.Graves == 0 then
            s_Clock:Reset()
            return
        end
    end
    BlackHole.Range = Math.InRange(RANGE, BlackHole.Range)
    BlackHole.Time = Math.InRange(TIME, BlackHole.Time)
    Hole.Range, Hole.Time = BlackHole.Range, BlackHole.Time
    Hole.Beam = BlackHole.Look == GUN_BEAM

    local dt = s_Clock:Tick(now) * World.Pace()
    -- with time stopped by the world map or a tutorial the black hole kept counting down and pulled bodies stacked a push every frame
    local frozen = World.Frozen()
    local down = BlackHole.Enabled and Press(frozen)
    if frozen then return end

    if down and player then Shot(player, now) end
    Advance(player, dt, now)
end

function BlackHole.Reset()
    Forget()
end

function BlackHole.Shutdown()
    if Hole.State ~= Hole.Idle then LetGoAll() end
    Forget()
    GunBeam.Warm(NAME, false)
end

return BlackHole
