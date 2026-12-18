local Draw = require("Core/Draw")
local Group = require("Core/Group")
local Logger = require("Core/Logger")
local Safe = require("Core/Safe")
local Math = require("Utils/Math")
local People = require("Utils/People")
local Player = require("Utils/Player")
local Screen = require("Utils/Screen")
local World = require("Utils/World")
local WorldFx = require("Utils/WorldFx")
local ZeroGun = require("Features/Weapons/ZeroGun")

local BalloonGun = {
    Enabled = false
}

local RISING = 0
local LOWERING = 1
local POPPED = 2

local MOST = 12
local TOP_LOW = 110
local TOP_HIGH = 140
local CLIMB = 7.5
local CLIMB_EASE = 3
local DROP_MOST = 8
local DROP_BASE = 1
local DROP_SHARE = 0.5
local SWAY = 0.8
local SWAY_SPEED = 0.7
local DRIFT = 0.5
local DRIFT_SPEED = 0.45
local DRIFT_TWIST = 1.7
local FASTEST = 12
local STRING = 2.2
local STRING_SWAY = 0.35
local STRING_SPEED = 1.3
local CHEST_RISE = 0.4
local TAKEN = 40
local STUCK = 15
local TOP_GAP = 2
local SET_DOWN = 1.2
local GIVE_UP = 40
local POP_TIME = 0.45
local SHADE = 0.6
local MAX_DELTA = 0.1
local TURN = math.pi * 2

local NEAR = 0.8
local NEAR_FADE = 1.5
local MIN_SEEN = 0.02
local SIZE = 0.42
local MIN_RADIUS = 8
local LOWER_SIZE = 0.55
local KNOT = 1.12
local BEND = 0.5
local BEND_SPEED = 1.7
local POP_RAYS = 8
local POP_FLASH = 0.35

local PARTY = {
    { 1.0, 0.2, 0.25 },
    { 1.0, 0.8, 0.12 },
    { 0.18, 0.55, 1.0 },
    { 0.22, 0.85, 0.38 },
    { 1.0, 0.38, 0.78 },
    { 0.62, 0.33, 1.0 },
    { 1.0, 0.52, 0.12 }
}
local WHITE = { 255, 255, 255 }

local s_Balloons = {}
local s_Owner = nil
local s_Clock = Group.Clock(MAX_DELTA, true)
local s_Chest = nil

local function Bytes(colour, scale)
    return {
        math.floor(colour[1] * scale * 255 + 0.5),
        math.floor(colour[2] * scale * 255 + 0.5),
        math.floor(colour[3] * scale * 255 + 0.5)
    }
end

local function Paint(bytes, alpha)
    return Draw.RGBA(bytes[1], bytes[2], bytes[3], math.floor(Math.Clamp(alpha, 0, 1) * 255))
end

local function Smoothstep(value)
    local t = Math.Clamp(value, 0, 1)
    return t * t * (3 - 2 * t)
end

local function Chest(body, hips)
    s_Chest = s_Chest or CName.new("Chest")
    local spot = Safe.Call(function()
        local found, transform = body:GetSlotComponent():GetSlotTransform(s_Chest)
        if not found or not transform then return nil end
        local at = transform.Position:ToVector4()
        return { x = at.x, y = at.y, z = at.z }
    end)
    return spot or { x = hips.x, y = hips.y, z = hips.z + CHEST_RISE }
end

local function Pop(balloon)
    balloon.State = POPPED
    balloon.ChangedAt = balloon.Age
    return true
end

local function LetGo(why)
    Logger.Log("Balloon gun: let go of " .. #s_Balloons .. ", " .. why)
    s_Balloons = {}
    s_Owner = nil
end

function BalloonGun.Holds(body)
    local hash = ZeroGun.Hash(body)
    for _, balloon in ipairs(s_Balloons) do
        if balloon.Hash == hash and balloon.State < POPPED then return true end
    end
    return false
end

function BalloonGun.Pop(body)
    local hash = ZeroGun.Hash(body)
    for _, balloon in ipairs(s_Balloons) do
        if balloon.Hash == hash and balloon.State < POPPED then Pop(balloon) end
    end
end

function BalloonGun.OnHit(player, target, attack)
    if not BalloonGun.Enabled or not People.RealHit(attack) or not People.IsBody(target) then return false end
    if BalloonGun.Holds(target) or ZeroGun.LeaveAlone(player, target) or #s_Balloons >= MOST then return false end

    local balloon = ZeroGun.Track(target)
    local start = People.Hips(target)
    local owner = ZeroGun.Hash(player)
    if not balloon or not start or not owner then return false end
    if s_Owner ~= owner then s_Balloons = {} end
    s_Owner = owner

    local colour = PARTY[math.random(#PARTY)]
    balloon.Start, balloon.Last = start, start
    balloon.Phase = math.random() * TURN
    balloon.Top = TOP_LOW + math.random() * (TOP_HIGH - TOP_LOW)
    balloon.Colour, balloon.Shade = Bytes(colour, 1), Bytes(colour, SHADE)
    balloon.Age, balloon.Height, balloon.LowerFrom = 0, 0, 1
    balloon.State, balloon.ChangedAt = RISING, 0
    balloon.Tie = Chest(target, start)
    balloon.Spot = { x = balloon.Tie.x, y = balloon.Tie.y, z = balloon.Tie.z + STRING }
    table.insert(s_Balloons, balloon)
    return true
end

local function Lower()
    for _, balloon in ipairs(s_Balloons) do
        if balloon.State == RISING then
            balloon.State = LOWERING
            balloon.ChangedAt = balloon.Age
            balloon.LowerFrom = math.max(1, balloon.Height)
        end
    end
end

local function Float(balloon, dt, now)
    balloon.Age = balloon.Age + dt
    if balloon.State == POPPED then return balloon.Age - balloon.ChangedAt < POP_TIME end

    local body = ZeroGun.Body(balloon)
    if not body then return false end

    local rising = balloon.State == RISING
    if rising then
        balloon.Height = math.min(balloon.Top, balloon.Height + CLIMB * Smoothstep(balloon.Age / CLIMB_EASE) * dt)
    else
        balloon.Height = math.max(0, balloon.Height - math.min(DROP_MOST, DROP_BASE + balloon.Height * DROP_SHARE) * dt)
    end

    local sway = math.sin(balloon.Age * SWAY_SPEED + balloon.Phase)
    local drift = math.sin(balloon.Age * DRIFT_SPEED + balloon.Phase * DRIFT_TWIST)
    local sideX, sideY = math.cos(balloon.Phase), math.sin(balloon.Phase)
    local start = balloon.Start
    local goal = {
        x = start.x + sideX * SWAY * sway - sideY * DRIFT * drift,
        y = start.y + sideY * SWAY * sway + sideX * DRIFT * drift,
        z = start.z + balloon.Height
    }
    ZeroGun.Steer(balloon, body, goal, FASTEST, dt, now)

    local hips = balloon.Last
    local wobble = STRING_SWAY * math.sin(balloon.Age * STRING_SPEED + balloon.Phase)
    balloon.Tie = Chest(body, hips)
    balloon.Spot = { x = balloon.Tie.x + sideX * wobble, y = balloon.Tie.y + sideY * wobble, z = balloon.Tie.z + STRING }

    local up = hips.z - start.z
    -- the black hole or the pick up gun can take a body mid air, then the balloon just pops
    if Math.Distance(hips, goal) > TAKEN then return Pop(balloon) end
    if rising and balloon.Height - up > STUCK then return Pop(balloon) end
    if rising and up >= balloon.Top - TOP_GAP then return Pop(balloon) end
    if not rising and balloon.Height <= 0 and up < SET_DOWN then return false end
    return rising or balloon.Age - balloon.ChangedAt < GIVE_UP
end

local function DrawPop(balloon, x, y, radius, seen)
    local part = Math.Clamp((balloon.Age - balloon.ChangedAt) / POP_TIME, 0, 1)
    local fade = (1 - part) * seen
    local inner = radius * (0.5 + 1.2 * part)
    local reach = radius * (1.1 + 1.8 * part)
    local width = math.max(2, radius * 0.22 * (1 - part))
    local colour = Paint(balloon.Colour, fade)
    for ray = 0, POP_RAYS - 1 do
        local angle = ray * (TURN / POP_RAYS) + balloon.Phase
        local c, s = math.cos(angle), math.sin(angle)
        Draw.Line(x + c * inner, y + s * inner, x + c * reach, y + s * reach, colour, width)
    end
    if part < POP_FLASH then
        Draw.CircleFilled(x, y, radius * (0.7 + part), Paint(WHITE, 0.55 * (1 - part / POP_FLASH) * seen))
    end
end

local function DrawBalloon(project, eye, balloon)
    -- a balloon right by the camera would fill half the screen, so it fades out up close
    local seen = Math.Clamp((Math.Distance(eye, balloon.Spot) - NEAR) / NEAR_FADE, 0, 1)
    if seen < MIN_SEEN then return end

    local x, y = project(balloon.Spot)
    if not x then return end

    local size = 1
    if balloon.State == LOWERING then size = LOWER_SIZE + (1 - LOWER_SIZE) * Math.Clamp(balloon.Height / balloon.LowerFrom, 0, 1) end
    local radius = math.max(MIN_RADIUS, Screen.Pixels(balloon.Spot, SIZE * size) or 0)
    if balloon.State == POPPED then return DrawPop(balloon, x, y, radius, seen) end

    local knot = y + radius * KNOT
    local tieX, tieY = project(balloon.Tie)
    if tieX then
        local bend = radius * BEND * math.sin(balloon.Age * BEND_SPEED + balloon.Phase)
        local midX, midY = (x + tieX) * 0.5 + bend, (knot + tieY) * 0.5
        local thin = math.max(1.5, radius * 0.05)
        local line = Paint(WHITE, 0.8 * seen)
        Draw.Line(x, knot, midX, midY, line, thin)
        Draw.Line(midX, midY, tieX, tieY, line, thin)
    end

    local shade = Paint(balloon.Shade, 0.95 * seen)
    Draw.CircleFilled(x, y + radius * 0.3, radius * 0.86, shade)
    Draw.CircleFilled(x, y, radius, Paint(balloon.Colour, 0.95 * seen))
    Draw.CircleFilled(x - radius * 0.36, y - radius * 0.38, radius * 0.24, Paint(WHITE, 0.7 * seen))
    Draw.Line(x, knot - radius * 0.06, x - radius * 0.13, knot + radius * 0.14, shade, radius * 0.12)
    Draw.Line(x, knot - radius * 0.06, x + radius * 0.13, knot + radius * 0.14, shade, radius * 0.12)
end

local function Live()
    return #s_Balloons > 0
end

local function DrawAll(project)
    local eye = Player.Eye(Player.Controlled())
    if not eye then return end
    for _, balloon in ipairs(s_Balloons) do DrawBalloon(project, eye, balloon) end
end

function BalloonGun.Initialize()
    WorldFx.Add("Balloon Gun", Live, DrawAll)
end

function BalloonGun.Update(player, now)
    local dt = s_Clock:Tick(now)
    if #s_Balloons == 0 then return end

    -- a load, a johnny or braindance swap or a scene starting lets everyone go right away
    if ZeroGun.Hash(player) ~= s_Owner then return LetGo("body swap") end
    if Player.SceneLocks(player) then return LetGo("scene") end
    if not BalloonGun.Enabled then Lower() end
    if World.Frozen() then return end

    for index = #s_Balloons, 1, -1 do
        if not Float(s_Balloons[index], dt, now) then table.remove(s_Balloons, index) end
    end
end

function BalloonGun.Reset()
    s_Balloons, s_Owner = {}, nil
    s_Clock:Reset()
end

function BalloonGun.Shutdown()
    s_Balloons, s_Owner = {}, nil
end

return BalloonGun
