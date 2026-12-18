local Draw = require("Core/Draw")
local Safe = require("Core/Safe")
local Style = require("Style/Style")
local Colors = require("Utils/Color")
local Player = require("Utils/Player")
local Weapon = require("Utils/Weapon")
local World = require("Utils/World")
local WorldFx = require("Utils/WorldFx")

local GunBeam = {
    Style = "Theme"
}

GunBeam.Styles = { "Theme", "Blue", "Purple", "Red", "Green", "Gold", "Off" }
GunBeam.Parts = { Inner = 1, Main = 2, Deep = 3, Outer = 4, Light = 5 }

local THEME = "Theme"
local OFF = "Off"
local FALLBACK = "Blue"
local PALETTES = {
    Blue = { { 215, 245, 255 }, { 70, 190, 255 }, { 40, 120, 255 }, { 120, 220, 255 }, { 70, 180, 255 } },
    Purple = { { 240, 225, 255 }, { 190, 110, 255 }, { 125, 55, 255 }, { 215, 165, 255 }, { 165, 90, 255 } },
    Red = { { 255, 228, 220 }, { 255, 85, 70 }, { 205, 25, 45 }, { 255, 145, 125 }, { 255, 70, 55 } },
    Green = { { 225, 255, 232 }, { 70, 255, 140 }, { 20, 185, 85 }, { 150, 255, 185 }, { 60, 230, 120 } },
    Gold = { { 255, 246, 205 }, { 255, 196, 40 }, { 255, 140, 20 }, { 255, 225, 130 }, { 255, 205, 70 } }
}
local THEMED = {
    { Sat = 0.16, Most = 1, Value = 1 },
    { Sat = 1, Most = 1, Value = 1 },
    { Sat = 1.15, Most = 0.92, Value = 0.88 },
    { Sat = 0.7, Most = 1, Value = 1 },
    { Sat = 0.95, Most = 1, Value = 1 }
}
local THEME_SAT_MOST = 0.85
local PARTS = 5

local KINDS = { Release = 1, Ring = 2, Flash = 3, Line = 4 }
local MOST_FX = 8
local MUZZLE_REACH = 4
local MUZZLE_AHEAD = 0.7
local MUZZLE_RIGHT = 0.2
local MUZZLE_DOWN = 0.18
local SCENE_TIER_LOCKED = 2

local INK_HEIGHT = 2160
local FOCAL_PROBE = 4
local FOCAL_MIN = 200
local FOCAL_MAX = 40000
local FOCAL_FALLBACK = 2200
local LONGEST_LINE = 9000
local WIDEST_DOT = 3000
local NEAREST_DEPTH = 0.15
local CLOCK_LOOP = 100.530965
local PI = math.pi
local TAU = math.pi * 2
local HALF_PI = math.pi * 0.5
local BLACK = Draw.RGBA(0, 0, 0, 255)
local REFUSED = Draw.RGBA(255, 80, 70, 255)

local s_Palette = {}
local s_PaletteKey = nil
local s_Fx = {}
local s_Lens = { Project = nil, Ready = false, Eye = nil, Ahead = nil, Focal = FOCAL_FALLBACK, Unit = 1 }
local s_Warmers = {}
local s_Warm = false

local function Copy(v)
    return { x = v.x, y = v.y, z = v.z }
end

local function Along(from, way, length)
    return { x = from.x + way.x * length, y = from.y + way.y * length, z = from.z + way.z * length }
end

local function Distance(a, b)
    return math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2 + (a.z - b.z) ^ 2)
end

local function Clamp(value, low, high)
    return math.max(low, math.min(high, value))
end

local function Unit(way)
    local length = math.sqrt(way.x * way.x + way.y * way.y + way.z * way.z)
    if length < 0.0001 then return { x = 0, y = 0, z = 1 } end
    return { x = way.x / length, y = way.y / length, z = way.z / length }
end

local function Cross(a, b)
    return { x = a.y * b.z - a.z * b.y, y = a.z * b.x - a.x * b.z, z = a.x * b.y - a.y * b.x }
end

local function Side(way)
    local up = { x = 0, y = 0, z = 1 }
    if math.abs(way.z) > 0.95 then up = { x = 1, y = 0, z = 0 } end
    return Unit(Cross(way, up))
end

local function Curve(a, c, b, along)
    local rest = 1 - along
    local first, middle, last = rest * rest, 2 * rest * along, along * along
    return {
        x = a.x * first + c.x * middle + b.x * last,
        y = a.y * first + c.y * middle + b.y * last,
        z = a.z * first + c.z * middle + b.z * last
    }
end

local function StyleName()
    local style = GunBeam.Style
    if style == THEME or style == OFF or PALETTES[style] then return style end
    return THEME
end

local function Themed(accent, part)
    local r, g, b = Draw.Channels(accent)
    local hue, sat = Colors.RgbToHsv(r / 255, g / 255, b / 255)
    local shade = THEMED[part]
    sat = math.min(sat, THEME_SAT_MOST)
    -- menu accents can be dim, a beam has to glow, so the brightness is pinned and only hue and saturation follow
    local red, green, blue = Colors.HsvToRgb(hue, math.min(sat * shade.Sat, shade.Most), shade.Value)
    return Draw.RGBA(Colors.Byte(red), Colors.Byte(green), Colors.Byte(blue), 255)
end

local function Paint()
    local style = StyleName()
    local key = style
    if style == THEME then key = Style.Accent end
    if key == s_PaletteKey then return s_Palette end

    s_PaletteKey = key
    local fixed = PALETTES[style] or PALETTES[FALLBACK]
    for part = 1, PARTS do
        if style == THEME then
            s_Palette[part] = Themed(Style.Accent, part)
        else
            local rgb = fixed[part]
            s_Palette[part] = Draw.RGBA(rgb[1], rgb[2], rgb[3], 255)
        end
    end
    return s_Palette
end

function GunBeam.Shows()
    return StyleName() ~= OFF
end

function GunBeam.Shade(part)
    local palette = Paint()
    return palette[part] or palette[GunBeam.Parts.Main]
end

function GunBeam.Mix(a, b, t)
    t = Clamp(t or 0, 0, 1)
    local ar, ag, ab = Draw.Channels(a)
    local br, bg, bb = Draw.Channels(b)
    return Draw.RGBA(math.floor(ar + (br - ar) * t + 0.5), math.floor(ag + (bg - ag) * t + 0.5), math.floor(ab + (bb - ab) * t + 0.5), 255)
end

function GunBeam.Clock(now)
    return now - math.floor(now / CLOCK_LOOP) * CLOCK_LOOP
end

function GunBeam.Forward()
    local camera = Game.GetCameraSystem()
    local way = camera and Safe.Call(function() return camera:GetActiveCameraForward() end)
    if not way then return nil end
    return { x = way.x, y = way.y, z = way.z }
end

function GunBeam.Gun()
    if Weapon.Right.Ranged and Weapon.Right.Item then return Weapon.Right.Item end
    if Weapon.Left.Ranged and Weapon.Left.Item then return Weapon.Left.Item end
    return nil
end

function GunBeam.Muzzle(player, gun)
    local eye = Player.Eye(player)
    if not eye then return nil end

    local tip = gun and Safe.Call(function() return gun:GetMuzzleSlotWorldTransform().position end)
    if tip and not (tip.x == 0 and tip.y == 0 and tip.z == 0) and Distance(tip, eye) < MUZZLE_REACH then return Copy(tip) end

    local camera = Game.GetCameraSystem()
    local ahead = camera and Safe.Call(function() return camera:GetActiveCameraForward() end)
    local right = camera and Safe.Call(function() return camera:GetActiveCameraRight() end)
    local up = camera and Safe.Call(function() return camera:GetActiveCameraUp() end)
    if not ahead or not right or not up then return eye end
    return {
        x = eye.x + ahead.x * MUZZLE_AHEAD + right.x * MUZZLE_RIGHT - up.x * MUZZLE_DOWN,
        y = eye.y + ahead.y * MUZZLE_AHEAD + right.y * MUZZLE_RIGHT - up.y * MUZZLE_DOWN,
        z = eye.z + ahead.z * MUZZLE_AHEAD + right.z * MUZZLE_RIGHT - up.z * MUZZLE_DOWN
    }
end

local function Oldest()
    local pick = s_Fx[1]
    for index = 2, #s_Fx do
        local fx = s_Fx[index]
        if fx.Born + fx.Travel + fx.Life < pick.Born + pick.Travel + pick.Life then pick = fx end
    end
    return pick
end

local function Add(kind, from, to, axis, travel, life, size)
    if not from or not to or not GunBeam.Shows() then return end
    local fx = nil
    if #s_Fx < MOST_FX then
        fx = {}
        table.insert(s_Fx, fx)
    else
        fx = Oldest()
    end
    fx.Kind, fx.From, fx.To, fx.Axis = kind, Copy(from), Copy(to), axis and Copy(axis) or nil
    fx.Born, fx.Travel, fx.Life, fx.Size = os.clock(), travel, life, size
end

function GunBeam.Line(from, to)
    Add(KINDS.Line, from, to, nil, 0.1, 0.16, 1.0)
end

function GunBeam.Grab(at)
    Add(KINDS.Ring, at, at, nil, 0, 0.3, 0.45)
    Add(KINDS.Flash, at, at, nil, 0, 0.25, 0.8)
end

function GunBeam.Release(from, to)
    Add(KINDS.Release, from, to, nil, 0.06, 0.14, 1.0)
    Add(KINDS.Flash, to, to, nil, 0, 0.28, 1.3)
end

function GunBeam.Slam(at, normal)
    Add(KINDS.Ring, at, at, normal, 0, 0.45, 1.6)
    Add(KINDS.Flash, at, at, nil, 0, 0.3, 1.2)
end

function GunBeam.Clear()
    s_Fx = {}
end

function GunBeam.Warm(name, on)
    s_Warmers[name] = on and true or nil
    local want = next(s_Warmers) ~= nil
    if want == s_Warm then return end
    s_Warm = want
    World.Warm(want)
end

function GunBeam.Begin(project, height)
    if project == s_Lens.Project then return s_Lens.Ready end
    s_Lens.Project, s_Lens.Ready = project, false
    Paint()

    local camera = Game.GetCameraSystem()
    local ahead = camera and Safe.Call(function() return camera:GetActiveCameraForward() end)
    local right = camera and Safe.Call(function() return camera:GetActiveCameraRight() end)
    local eye = Player.Eye(Game.GetPlayer())
    if not ahead or not right or not eye or not height or height <= 0 then return false end

    s_Lens.Unit = height / INK_HEIGHT
    s_Lens.Eye = eye
    s_Lens.Ahead = Unit(ahead)
    local probe = Along(eye, s_Lens.Ahead, FOCAL_PROBE)
    local x1, y1 = project(probe)
    local x2, y2 = project(Along(probe, right, 1))
    local focal = 0
    if x1 and x2 then focal = math.sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2) * FOCAL_PROBE / s_Lens.Unit end
    if focal < FOCAL_MIN or focal > FOCAL_MAX then focal = FOCAL_FALLBACK end
    s_Lens.Focal = focal
    s_Lens.Ready = true
    return true
end

function GunBeam.Eye()
    return s_Lens.Eye
end

function GunBeam.Ahead()
    return s_Lens.Ahead
end

function GunBeam.Point(at)
    if not at or not s_Lens.Ready then return nil end
    return s_Lens.Project(at)
end

function GunBeam.Scale(at)
    local eye, ahead = s_Lens.Eye, s_Lens.Ahead
    local depth = (at.x - eye.x) * ahead.x + (at.y - eye.y) * ahead.y + (at.z - eye.z) * ahead.z
    return s_Lens.Focal / math.max(depth, NEAREST_DEPTH)
end

function GunBeam.Pixels(length)
    return length * s_Lens.Unit
end

function GunBeam.Flat(x1, y1, x2, y2, width, color, alpha)
    if alpha <= 0.01 or width <= 0.1 then return end
    local length = math.sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2)
    if length > LONGEST_LINE * s_Lens.Unit then return end
    Draw.Line(x1, y1, x2, y2, Draw.WithAlpha(color, math.min(1, alpha)), width * s_Lens.Unit)
end

function GunBeam.Dot(x, y, radius, color, alpha)
    if alpha <= 0.01 or radius <= 0.5 or radius > WIDEST_DOT then return end
    Draw.CircleFilled(x, y, radius * s_Lens.Unit, Draw.WithAlpha(color, math.min(1, alpha)))
end

function GunBeam.Arc(x, y, radius, start, span, count, width, color, alpha)
    if count < 1 or radius < 1 then return end
    local r = radius * s_Lens.Unit
    local lastX, lastY = x + math.cos(start) * r, y + math.sin(start) * r
    for index = 1, count do
        local angle = start + span * index / count
        local nextX, nextY = x + math.cos(angle) * r, y + math.sin(angle) * r
        GunBeam.Flat(lastX, lastY, nextX, nextY, width, color, alpha)
        lastX, lastY = nextX, nextY
    end
end

function GunBeam.Stroke(from, to, width, color, alpha)
    local x1, y1 = GunBeam.Point(from)
    if not x1 then return end
    local x2, y2 = GunBeam.Point(to)
    if not x2 then return end
    GunBeam.Flat(x1, y1, x2, y2, width, color, alpha)
end

local function Strand(a, c, b, side, lift, reach, phase, turns, count, color, alpha, metres, low, high)
    if alpha <= 0.01 or count < 1 then return end
    local lastX, lastY = GunBeam.Point(a)
    for index = 1, count do
        local along = index / count
        local point = Curve(a, c, b, along)
        if reach > 0 then
            local swell = reach * math.sin(along * PI)
            local angle = along * turns + phase
            local across, rise = math.cos(angle) * swell, math.sin(angle) * swell
            point.x = point.x + side.x * across + lift.x * rise
            point.y = point.y + side.y * across + lift.y * rise
            point.z = point.z + side.z * across + lift.z * rise
        end
        local x, y = GunBeam.Point(point)
        if lastX and x then GunBeam.Flat(lastX, lastY, x, y, Clamp(GunBeam.Scale(point) * metres, low, high), color, alpha) end
        lastX, lastY = x, y
    end
end

local function Loop(centre, side, lift, radius, count, color, alpha, width)
    if alpha <= 0.01 or count < 3 then return end
    local lastX, lastY = GunBeam.Point(Along(centre, side, radius))
    for index = 1, count do
        local angle = TAU * index / count
        local across, rise = math.cos(angle) * radius, math.sin(angle) * radius
        local point = {
            x = centre.x + side.x * across + lift.x * rise,
            y = centre.y + side.y * across + lift.y * rise,
            z = centre.z + side.z * across + lift.z * rise
        }
        local x, y = GunBeam.Point(point)
        if lastX and x then GunBeam.Flat(lastX, lastY, x, y, width, color, alpha) end
        lastX, lastY = x, y
    end
end

local function Ends(from, to, pulse)
    local palette = s_Palette
    local nearX, nearY = GunBeam.Point(from)
    if nearX then
        local scale = GunBeam.Scale(from)
        GunBeam.Dot(nearX, nearY, Clamp(scale * 0.1, 10, 70), palette[5], 0.1 + 0.06 * pulse)
        GunBeam.Dot(nearX, nearY, Clamp(scale * 0.05, 6, 40), palette[2], 0.2 + 0.1 * pulse)
        GunBeam.Dot(nearX, nearY, Clamp(scale * 0.022, 3, 16), palette[1], 0.75)
    end
    local farX, farY = GunBeam.Point(to)
    if farX then
        local size = GunBeam.Scale(to) * (1 + 0.25 * pulse)
        GunBeam.Dot(farX, farY, Clamp(size * 0.5, 12, 260), palette[5], 0.06 + 0.04 * pulse)
        GunBeam.Dot(farX, farY, Clamp(size * 0.34, 9, 180), palette[5], 0.1 + 0.05 * pulse)
        GunBeam.Dot(farX, farY, Clamp(size * 0.2, 6, 110), palette[2], 0.16 + 0.08 * pulse)
        GunBeam.Dot(farX, farY, Clamp(size * 0.09, 4, 50), palette[1], 0.55)
    end
end

function GunBeam.Rope(from, to, now)
    if not s_Lens.Ready or not from or not to then return end
    local distance = Distance(from, to)
    if distance < 0.5 then return end

    local palette = Paint()
    local way = s_Lens.Ahead
    local bend = Along(from, way, distance * 0.55)
    local side = Side(way)
    local lift = Cross(way, side)
    local clock = GunBeam.Clock(now)
    local pulse = 0.5 + 0.5 * math.sin(clock * 9)
    local swirl = 0.05 + 0.02 * pulse
    Strand(from, bend, to, side, lift, 0, 0, 0, 12, palette[5], 0.08 + 0.07 * pulse, 0.09, 10, 40)
    Strand(from, bend, to, side, lift, 0, 0, 0, 12, palette[2], 0.14 + 0.1 * pulse, 0.035, 5, 18)
    Strand(from, bend, to, side, lift, 0.11, -clock * 6, 14, 24, palette[4], 0.43, 0.007, 1.5, 4.5)
    Strand(from, bend, to, side, lift, swirl, clock * 11 + PI, 14, 24, palette[3], 0.84, 0.009, 2, 6)
    Strand(from, bend, to, side, lift, swirl, clock * 11, 14, 24, palette[2], 0.84, 0.009, 2, 6)
    Strand(from, bend, to, side, lift, 0, 0, 0, 24, palette[1], 0.92, 0.014, 2.5, 9)
    Ends(from, to, pulse)
end

function GunBeam.Mark(at, tone, fill, now)
    local x, y = GunBeam.Point(at)
    if not x then return end

    local palette = Paint()
    local clock = GunBeam.Clock(now)
    local radius, spin, color = 36, clock, palette[2]
    if tone == 2 then radius, spin, color = 42, clock * 5, palette[1] end
    if tone == 0 then radius, spin, color = 32, 0, REFUSED end
    GunBeam.Arc(x, y, radius, 0, TAU, 16, 10, BLACK, 0.45)
    for quarter = 0, 3 do
        GunBeam.Arc(x, y, radius, spin + quarter * HALF_PI + 0.3, 0.9707963, 4, 5, color, 0.95)
    end
    if tone == 0 then
        local reach = GunBeam.Pixels(radius * 0.6)
        GunBeam.Flat(x - reach, y - reach, x + reach, y + reach, 5, color, 0.9)
        return
    end
    GunBeam.Dot(x, y, 5, color, 0.95)
    if fill and fill > 0 then
        local part = Clamp(fill, 0, 1)
        GunBeam.Arc(x, y, radius + 14, -HALF_PI, part * TAU, 2 + math.floor(part * 12 + 0.5), 3.5, palette[4], 0.8)
    end
end

local function ShowBolt(fx, age, now)
    local span = { x = fx.To.x - fx.From.x, y = fx.To.y - fx.From.y, z = fx.To.z - fx.From.z }
    local length = math.sqrt(span.x * span.x + span.y * span.y + span.z * span.z)
    if length < 0.3 then return end

    local palette = s_Palette
    local reach = math.min(1, age / math.max(fx.Travel, 0.01))
    local fade = 1 - Clamp((age - fx.Travel) / math.max(fx.Life, 0.01), 0, 1)
    local way = { x = span.x / length, y = span.y / length, z = span.z / length }
    local tail = Along(fx.From, way, length * (1 - fade) * 0.6)
    local head = Along(fx.From, way, length * reach)
    local middle = { x = (tail.x + head.x) * 0.5, y = (tail.y + head.y) * 0.5, z = (tail.z + head.z) * 0.5 }
    local side = Side(way)
    local lift = Cross(way, side)
    local swirl = math.min(0.3, 0.04 + 0.006 * length * reach)
    Strand(tail, middle, head, side, lift, 0, 0, 0, 6, palette[5], 0.3 * fade, 0.1, 6, 30)
    Strand(tail, middle, head, side, lift, swirl, GunBeam.Clock(now) * 30, 16, 16, palette[2], 0.8 * fade, 0.008, 1.5, 5)
    Strand(tail, middle, head, side, lift, 0, 0, 0, 8, palette[1], fade, 0.02, 2, 8)
    if fx.Kind == KINDS.Line then return end

    local tipX, tipY = GunBeam.Point(head)
    if tipX then
        local scale = GunBeam.Scale(head)
        GunBeam.Dot(tipX, tipY, Clamp(scale * 0.22, 8, 90), palette[5], 0.35 * fade)
        GunBeam.Dot(tipX, tipY, Clamp(scale * 0.08, 4, 36), palette[1], 0.9 * fade)
    end
    if age >= 0.12 then return end
    local mouthX, mouthY = GunBeam.Point(fx.From)
    if not mouthX then return end
    local near = GunBeam.Scale(fx.From)
    local flare = 1 - age / 0.12
    GunBeam.Dot(mouthX, mouthY, Clamp(near * 0.12, 8, 60), palette[2], 0.5 * flare)
    GunBeam.Dot(mouthX, mouthY, Clamp(near * 0.05, 4, 26), palette[1], 0.85 * flare)
end

local function ShowRing(fx, part)
    local palette = s_Palette
    local rest = 1 - part
    local grow = 1 - rest * rest * rest
    local fade = rest * rest
    local radius = (0.15 + 1.75 * grow) * fx.Size
    local axis = fx.Axis
    if not axis or math.sqrt(axis.x * axis.x + axis.y * axis.y + axis.z * axis.z) < 0.1 then
        axis = { x = s_Lens.Eye.x - fx.From.x, y = s_Lens.Eye.y - fx.From.y, z = s_Lens.Eye.z - fx.From.z }
    end
    axis = Unit(axis)
    local side = Side(axis)
    local lift = Cross(axis, side)
    local scale = GunBeam.Scale(fx.From) * fx.Size * (1 - 0.5 * part)
    Loop(fx.From, side, lift, radius, 18, palette[5], 0.32 * fade, Clamp(scale * 0.14, 6, 36))
    Loop(fx.From, side, lift, radius, 18, palette[1], 0.95 * fade, Clamp(scale * 0.035, 2, 9))
end

local function ShowFlash(fx, part)
    local x, y = GunBeam.Point(fx.From)
    if not x then return end

    local palette = s_Palette
    local rest = 1 - part
    local fade = rest * rest
    local bloom = 0.55 + 0.45 * math.min(1, part * 5)
    local scale = GunBeam.Scale(fx.From) * fx.Size
    GunBeam.Dot(x, y, Clamp(scale * 0.55 * bloom, 10, 320), palette[5], 0.22 * fade)
    GunBeam.Dot(x, y, Clamp(scale * 0.26 * bloom, 6, 180), palette[2], 0.38 * fade)
    GunBeam.Dot(x, y, Clamp(scale * 0.1 * bloom, 4, 70), palette[1], 0.9 * fade)
    local spark = Clamp(scale * 0.3, 20, 260) * math.sin(part * PI)
    local width = Clamp(spark * 0.05, 2, 8)
    local reach = GunBeam.Pixels(spark)
    GunBeam.Flat(x - reach, y, x + reach, y, width, palette[1], rest)
    GunBeam.Flat(x, y - reach * 0.75, x, y + reach * 0.75, width * 0.85, palette[1], rest)
end

local function Show(fx, age, now)
    if fx.Kind == KINDS.Release or fx.Kind == KINDS.Line then return ShowBolt(fx, age, now) end
    local part = Clamp(age / math.max(fx.Life, 0.01), 0, 1)
    if fx.Kind == KINDS.Ring then return ShowRing(fx, part) end
    ShowFlash(fx, part)
end

local function Live()
    return #s_Fx > 0
end

local function PaintFx(project, _, height)
    if not GunBeam.Begin(project, height) then return end
    local now = os.clock()
    for index = #s_Fx, 1, -1 do
        local fx = s_Fx[index]
        local age = now - fx.Born
        if age < 0 or age > fx.Travel + fx.Life then
            table.remove(s_Fx, index)
        else
            Show(fx, age, now)
        end
    end
end

function GunBeam.Initialize()
    WorldFx.Add("Gun Beam", Live, PaintFx)
end

function GunBeam.Update(player)
    if #s_Fx == 0 then return end
    if not GunBeam.Shows() or not GunBeam.Gun() or Player.IsDead(player) or Player.SceneTier(player) > SCENE_TIER_LOCKED then s_Fx = {} end
end

function GunBeam.Reset()
    s_Fx = {}
    s_Lens.Project, s_Lens.Ready = nil, false
end

function GunBeam.Shutdown()
    s_Fx = {}
    s_Lens.Project, s_Lens.Ready = nil, false
    if s_Warm then World.Warm(false) end
    s_Warmers, s_Warm = {}, false
end

return GunBeam
