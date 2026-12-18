local Safe = require("Core/Safe")
local Group = require("Core/Group")
local State = require("Core/State")
local Player = require("Utils/Player")
local Weapon = require("Utils/Weapon")
local World = require("Utils/World")
local WorldFx = require("Utils/WorldFx")
local GunBeam = require("Features/Weapons/GunBeam")
local PickUpGun = require("Features/Weapons/PickUpGun")
local Field = require("Features/Weapons/Magnet/Field")
local Motion = require("Features/Weapons/Magnet/Motion")
local Pull = require("Features/Weapons/Magnet/Pull")
local Look = require("Features/Weapons/Magnet/Look")

local MagnetGun = {
    Enabled = false,
    Distance = 12,
    Range = 25,
    Power = 30
}

local NAME = "Magnet Gun"
local UPPER_RELOAD = 3
local UPPER_AIM = 6
local MAX_DELTA = 0.1
local HOLD_GRACE = 0.25
local FOLLOW_RATE = 12
local SPIN_RATE = 0.6
local CLOCK_LOOP = 1000
local NEAREST_FLAT = 3
local POINT_GAP = 1.5
local FLOAT_HEIGHT = 2.2

local s_Clock = Group.Clock(MAX_DELTA, true)
local s_Down = false
local s_PressAt = -1
local s_Press = -2
local s_HoleBusy = nil

Field.Settings = MagnetGun

local function Press(now)
    local down = Weapon.Shooting() and not State.Menu.Open and not State.OverlayOpen
    if down and not s_Down then s_PressAt = now end
    s_Down = down
    return down
end

local function HoleBusy()
    if not s_HoleBusy then return false end
    local ok, busy = pcall(s_HoleBusy)
    return ok and busy == true
end

local function Aiming(player, now)
    if not Player.Free(player) then return false end
    local upper = Player.PsmInt(player, "UpperBody")
    -- a reload drops v out of the aim state, so the grip holds through it and for a blink after
    if upper == UPPER_AIM or (upper == UPPER_RELOAD and Field.Live) then Field.AimedAt = now end
    return now - Field.AimedAt <= HOLD_GRACE
end

local function Ahead(player, way)
    local ahead = { x = way.x, y = way.y, z = 0 }
    if Field.Length(ahead) < 0.1 then
        local facing = Safe.Call(function() return player:GetWorldForward() end)
        if not facing then return nil end
        ahead = { x = facing.x, y = facing.y, z = 0 }
    end
    local length = Field.Length(ahead)
    if length < 0.0001 then return nil end
    return Field.Scale(ahead, 1 / length)
end

local function Point(player)
    local feet, eye, way = Field.Position(player), Player.Eye(player), GunBeam.Forward()
    if not feet or not eye or not way then return nil end

    local reach = Field.Distance()
    local hit = World.Ray(eye, Field.Along(eye, way, reach))
    if hit then reach = math.max(1, Field.Distance3(eye, hit.position) - POINT_GAP) end
    local goal = Field.Along(eye, way, reach)
    if Field.Flat(Field.Sub(goal, feet)) < NEAREST_FLAT then
        local ahead = Ahead(player, way)
        if ahead then
            goal.x = feet.x + ahead.x * NEAREST_FLAT
            goal.y = feet.y + ahead.y * NEAREST_FLAT
        end
    end
    local down = World.Ray({ x = goal.x, y = goal.y, z = goal.z + 0.5 }, { x = goal.x, y = goal.y, z = goal.z - FLOAT_HEIGHT })
    if down then goal.z = math.max(goal.z, down.position.z + FLOAT_HEIGHT) end
    return goal
end

local function Follow(player, dt)
    local goal = Point(player)
    if goal then Field.At = Field.Along(Field.At, Field.Sub(goal, Field.At), math.min(1, dt * FOLLOW_RATE)) end
    Field.Spin = Field.WrapAngle(Field.Spin + SPIN_RATE * dt)
end

local function Show(player, gun)
    Field.Shown = GunBeam.Shows()
    if Field.Shown then Field.Muzzle = GunBeam.Muzzle(player, gun) end
end

local function Step(player, gun, firing, dt, now)
    if not Player.Same(player, Field.Player) then
        -- a load or a johnny swap hands us a new body, the old one can't hold anything anymore
        Motion.LetGo()
        Pull.StopWalk()
        Field.Live = false
        Field.Player = player
    end
    if HoleBusy() then
        -- the black hole teleports what it grabs every frame too, so the magnet puts its stuff down and waits
        Motion.SetDownAll()
        Pull.StopWalk()
        Field.Live = false
        return
    end
    Field.Clock = Field.Clock + dt
    if Field.Clock > CLOCK_LOOP then Field.Clock = Field.Clock - CLOCK_LOOP end

    local live = MagnetGun.Enabled and gun ~= nil and Aiming(player, now)
    if not live then
        if Field.Live then
            Motion.LetGo()
            Pull.StopWalk()
        end
        Field.Live, Field.Repel = false, false
        return Motion.StepFlyers(player, dt)
    end
    if not Field.Live then
        local at = Point(player)
        if not at then return end
        Field.Live, Field.At = true, at
        Pull.Start(now)
    end

    Field.Repel = firing
    Follow(player, dt)
    Pull.Find(player, now)
    Pull.Walk(player, now)
    Motion.Hold(player, dt, now)
    if Field.Repel then Motion.Blast(player, now) end
    Motion.StepFlyers(player, dt)
    Motion.Fade(dt)
    Show(player, gun)
end

local function Live()
    return MagnetGun.Enabled and Field.Live and Field.Shown and GunBeam.Shows()
end

local function Forget()
    Field.Forget()
    Pull.Forget()
    s_Clock:Reset()
    s_Down, s_PressAt, s_Press = false, -1, -2
end

function MagnetGun.WaitFor(busy)
    s_HoleBusy = busy
end

function MagnetGun.Claimed()
    return s_Down and s_Press == s_PressAt
end

function MagnetGun.Busy()
    return #Field.Things > 0 or #Field.Flyers > 0
end

function MagnetGun.Touches(object)
    local key = Field.Key(object)
    if not key then return false end
    return Field.Tracks(key) or Field.FlyerAt(key) ~= nil
end

function MagnetGun.Initialize()
    Field.Held = PickUpGun.Touches
    WorldFx.Add(NAME, Live, Look.Paint)
end

function MagnetGun.Update(player, now)
    local dt = s_Clock:Tick(now) * World.Pace()
    local down = Press(now)
    Field.Shown = false
    if not MagnetGun.Enabled and not Field.Live and not MagnetGun.Busy() then return end
    if not player or World.Frozen() then return end

    local gun = GunBeam.Gun()
    if MagnetGun.Enabled and down and gun and Field.Live and not PickUpGun.Claimed() then s_Press = s_PressAt end
    Step(player, gun, down and s_Press == s_PressAt, dt, now)
end

function MagnetGun.Reset()
    Forget()
end

function MagnetGun.Shutdown()
    Safe.Call(Motion.SetDownAll)
    Forget()
end

return MagnetGun
