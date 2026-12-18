local Draw = require("Core/Draw")
local Safe = require("Core/Safe")
local Style = require("Style/Style")
local Colors = require("Utils/Color")
local Math = require("Utils/Math")
local GunBeam = require("Features/Weapons/GunBeam")
local Hole = require("Features/Weapons/BlackHole/Hole")

local Look = {}

local OPEN_GROW = 0.3
local GULP_GLOW = 0.4
local LANES = 7
local PHOTON_STEPS = 24
local LOWER_ARCS = 3
local LOWER_STEPS = 10
local LOWER_START = 3.36
local LOWER_STEP = 0.27
local THEME_SAT_MOST = 0.85
local THEMED = {
    { Sat = 0.16, Most = 1, Value = 1 },
    { Sat = 1, Most = 1, Value = 1 },
    { Sat = 1.15, Most = 0.92, Value = 0.88 },
    { Sat = 0.7, Most = 1, Value = 1 }
}
local REAL_KEY = "Real"

local function Rgb(r, g, b)
    return Draw.RGBA(Colors.Byte(r), Colors.Byte(g), Colors.Byte(b), 255)
end

local REAL = {
    Hot = Rgb(1, 0.36, 0.04),
    Ember = Rgb(0.62, 0.08, 0.01),
    Gold = Rgb(1, 0.68, 0.22),
    White = Rgb(1, 0.93, 0.74),
    Halo = Rgb(1, 0.86, 0.6)
}
local BLACK = Draw.RGBA(0, 0, 0, 255)

local s_View = {}
local s_Paint = { Key = nil }

local function Dim(color, k)
    local r, g, b = Draw.Channels(color)
    return Draw.RGBA(math.floor(r * k + 0.5), math.floor(g * k + 0.5), math.floor(b * k + 0.5), 255)
end

local function Unit(way)
    local size = math.sqrt(way.x * way.x + way.y * way.y + way.z * way.z)
    if size < 0.0001 then return nil end
    return { x = way.x / size, y = way.y / size, z = way.z / size }
end

local function Cross(a, b)
    return { x = a.y * b.z - a.z * b.y, y = a.z * b.x - a.x * b.z, z = a.x * b.y - a.y * b.x }
end

local function Along(at, way, size, other, otherSize)
    return {
        x = at.x + way.x * size + other.x * otherSize,
        y = at.y + way.y * size + other.y * otherSize,
        z = at.z + way.z * size + other.z * otherSize
    }
end

local function EaseOutBack(t)
    local c = t - 1
    return 1 + 2.70158 * c * c * c + 1.70158 * c * c
end

local function Themed(part)
    local r, g, b = Draw.Channels(Style.Accent)
    local hue, sat = Colors.RgbToHsv(r / 255, g / 255, b / 255)
    local shade = THEMED[part]
    sat = math.min(sat, THEME_SAT_MOST)
    return Rgb(Colors.HsvToRgb(hue, math.min(sat * shade.Sat, shade.Most), shade.Value))
end

local function Shades()
    if not GunBeam.Shows() then return Themed(1), Themed(2), Themed(3), Themed(4) end
    local parts = GunBeam.Parts
    return GunBeam.Shade(parts.Inner), GunBeam.Shade(parts.Main), GunBeam.Shade(parts.Deep), GunBeam.Shade(parts.Outer)
end

local function Paint()
    if not Hole.Beam then
        if s_Paint.Key ~= REAL_KEY then
            s_Paint.Key = REAL_KEY
            s_Paint.Hot, s_Paint.Ember, s_Paint.Gold, s_Paint.White, s_Paint.Halo = REAL.Hot, REAL.Ember, REAL.Gold, REAL.White, REAL.Halo
        end
        return
    end
    -- gun fx were wanted on the menu theme but the hole from the picture is orange, so real stays the default and gun beam is a pick
    if s_Paint.Key == GunBeam.Style and s_Paint.Accent == Style.Accent then return end
    local white, hot, deep, gold = Shades()
    s_Paint.Key = GunBeam.Style
    s_Paint.Accent = Style.Accent
    s_Paint.Hot = hot
    s_Paint.Ember = Dim(deep, 0.7)
    s_Paint.Gold = gold
    s_Paint.White = white
    s_Paint.Halo = GunBeam.Mix(white, gold, 0.35)
end

local function Heat(k)
    if k < 0.4 then return GunBeam.Mix(s_Paint.Ember, s_Paint.Hot, k / 0.4) end
    if k < 0.75 then return GunBeam.Mix(s_Paint.Hot, s_Paint.Gold, (k - 0.4) / 0.35) end
    return GunBeam.Mix(s_Paint.Gold, s_Paint.White, (k - 0.75) / 0.25)
end

local function CameraRight()
    local camera = Game.GetCameraSystem()
    local right = camera and Safe.Call(function() return camera:GetActiveCameraRight() end)
    if not right then return { x = 1, y = 0, z = 0 } end
    return { x = right.x, y = right.y, z = right.z }
end

local function Frame(eye, at)
    local look = Unit({ x = at.x - eye.x, y = at.y - eye.y, z = at.z - eye.z }) or GunBeam.Ahead()
    local up = Unit({ x = -look.x * look.z, y = -look.y * look.z, z = 1 - look.z * look.z })
    if not up or math.sqrt(math.max(0, 1 - look.z * look.z)) < 0.15 then up = Unit(Cross(CameraRight(), look)) or { x = 0, y = 0, z = 1 } end
    local right = Unit(Cross(look, up)) or CameraRight()
    -- flat on the ground the disk is a thin line at eye height and a plain ring from above, so it leans 6 to 29 degrees toward the camera
    local tilt = Math.Clamp(math.asin(Math.Clamp(-look.z, -1, 1)), 0.1, 0.5)
    local lean, rise = math.cos(tilt), math.sin(tilt)
    s_View.Right = right
    s_View.Up = up
    s_View.Deep = { x = look.x * lean + up.x * rise, y = look.y * lean + up.y * rise, z = look.z * lean + up.z * rise }
end

local function Core()
    local rim = s_View.Rim
    if rim < 0.8 then return end
    local x, y = s_View.X, s_View.Y
    local wide = s_View.Scale * s_View.Unit
    GunBeam.Dot(x, y, wide * 3.4, s_Paint.Ember, 0.05 * s_View.Fade)
    GunBeam.Dot(x, y, wide * 2.2, s_Paint.Hot, 0.07 * s_View.Fade)
    if s_View.Gulp > 0.01 then GunBeam.Dot(x, y, rim * 1.35, s_Paint.White, 0.75 * s_View.Gulp * s_View.Fade) end
    GunBeam.Dot(x, y, rim * 1.06, Dim(s_Paint.Ember, 0.1), s_View.Seen)
    GunBeam.Dot(x, y, rim, BLACK, s_View.Seen)
end

local function Lane(j, back)
    local u = j / LANES
    local scale = s_View.Scale
    local reach = Hole.Lerp(u, 1.2, 4.8)
    local r = scale * reach
    local top = scale * Hole.Lerp(u, 1.12, 2.15)
    local bend = Hole.Lerp(u, 1, 3.2)
    local alpha = s_View.Fade * Hole.Lerp(u, 0.95, 0.45)
    if not back then alpha = alpha * s_View.Wide end
    if alpha <= 0.02 then return end

    local width = Math.Clamp(scale * s_View.Unit * Hole.Lerp(u, 0.24, 0.34), 1.2, 90)
    local heat = Hole.Lerp(u, 0.86, 0.14)
    local k = 3 + (j * 2) % 5
    local seed = 1.9 * j
    local flow = Hole.Clock * 2.6 * (1.2 / reach) ^ 1.2
    local count, first = 10, math.pi
    if back then count, first = 12, 0 end
    local step = math.pi / count
    local at, right, up, deep = Hole.At, s_View.Right, s_View.Up, s_View.Deep
    local px, py = nil, nil
    for i = 0, count do
        local t = first + step * i
        local spot
        if back then
            spot = Along(at, right, r * math.cos(t), up, top * math.max(math.sin(t), 0) ^ bend)
        else
            spot = Along(at, right, r * math.cos(t), deep, r * math.sin(t))
        end
        local qx, qy = GunBeam.Point(spot)
        if i > 0 and qx and px then
            local mid = t - step * 0.5
            local streak = 0.5 + 0.5 * math.sin(k * mid + seed - flow)
            local fine = 0.5 + 0.5 * math.sin(2.3 * k * mid + 1.7 * seed - 1.3 * flow)
            local shine = (0.5 + 0.32 * streak + 0.18 * fine) * (1 - 0.2 * math.cos(mid))
            GunBeam.Flat(px, py, qx, qy, width, Heat(heat * (0.82 + 0.3 * streak)), alpha * shine)
        end
        px, py = qx, qy
    end
end

local function Photon()
    local around = s_View.Core * 0.82
    if around * s_View.Unit < 2 then return end
    local glow = math.min(1, s_View.Fade * (0.8 + 0.6 * s_View.Gulp))
    local width = Math.Clamp(around * s_View.Unit * 0.04, 1, 10) * (1 + s_View.Gulp)
    local step = math.pi * 2 / PHOTON_STEPS
    local px, py = nil, nil
    for i = 0, PHOTON_STEPS do
        local t = step * i
        local qx, qy = GunBeam.Point(Along(Hole.At, s_View.Right, around * math.cos(t), s_View.Up, around * math.sin(t)))
        if i > 0 and qx and px then
            local shimmer = 0.8 + 0.2 * math.sin(3 * t + Hole.Clock * 4)
            GunBeam.Flat(px, py, qx, qy, width, s_Paint.Halo, glow * shimmer)
        end
        px, py = qx, qy
    end
end

local function Lower()
    local width = Math.Clamp(s_View.Scale * s_View.Unit * 0.2, 1.2, 60)
    for j = 0, LOWER_ARCS - 1 do
        local u = j / (LOWER_ARCS - 1)
        local around = s_View.Scale * Hole.Lerp(u, 1.06, 1.4)
        local alpha = s_View.Fade * Hole.Lerp(u, 0.9, 0.6)
        local heat = Hole.Lerp(u, 0.8, 0.45)
        local flow = Hole.Clock * Hole.Lerp(u, 2.2, 1.4)
        local seed = 2.7 * j
        local px, py = nil, nil
        for i = 0, LOWER_STEPS do
            local t = LOWER_START + LOWER_STEP * i
            local qx, qy = GunBeam.Point(Along(Hole.At, s_View.Right, around * math.cos(t), s_View.Up, 1.05 * around * math.sin(t)))
            if i > 0 and qx and px then
                local streak = 0.5 + 0.5 * math.sin(5 * t + seed - flow)
                GunBeam.Flat(px, py, qx, qy, width, Heat(heat * (0.85 + 0.3 * streak)), alpha * (0.6 + 0.4 * streak))
            end
            px, py = qx, qy
        end
    end
end

local function Disk()
    -- lines always draw over the round core, so call order is the depth here: under arc, far side, thin ring, near side
    Lower()
    for j = LANES, 0, -1 do Lane(j, true) end
    Photon()
    for j = 0, LANES do Lane(j, false) end
end

local function Shape()
    if Hole.State == Hole.Open then
        local heart = EaseOutBack(Math.Clamp(Hole.Age / OPEN_GROW, 0, 1))
        local ring = heart
        local left = Hole.Time - Hole.Age
        if left < 1 then heart = heart * (1 + 0.1 * (1 - left) * math.sin(Hole.Clock * 24)) end
        return heart, ring, 1, 0
    end
    local k = Math.Clamp(Hole.CloseAge / Hole.CloseTime, 0, 1)
    if Hole.Blast then return 1 - Hole.Smoothstep(k * 2.2), 1 + 2.6 * k, 1 - k, 1 - k end
    local heart = 1 - Hole.Smoothstep(k)
    return heart, heart, 1 - 0.4 * k, 0
end

function Look.Live()
    return Hole.State ~= Hole.Idle and Hole.At ~= nil
end

function Look.Draw(project, _, height)
    if not Look.Live() or not project or not GunBeam.Begin(project, height) then return end
    local at = Hole.At
    local cx, cy = GunBeam.Point(at)
    if not cx then return end
    local unit = GunBeam.Scale(at)
    if unit < 0.5 then return end

    local heart, ring, fade, flash = Shape()
    local eye = GunBeam.Eye()
    -- walking into the hole put the black core over the whole screen for up to 15 s, so fade it near the camera
    local gap = Math.Distance(eye, at)
    local seen = Hole.Smoothstep((gap - 0.8) / 1.7)
    if seen < 0.02 then return end

    Paint()
    s_View.X, s_View.Y = cx, cy
    s_View.Unit = unit
    s_View.Seen = seen
    s_View.Fade = fade * seen
    s_View.Scale = 0.6 * ring
    s_View.Core = 0.6 * heart * (1 + 0.04 * math.sin(Hole.Clock * 5))
    s_View.Rim = s_View.Core * unit
    s_View.Gulp = Math.Clamp(1 - (Hole.Clock - Hole.GulpAt) / GULP_GLOW, 0, 1)
    -- the near side of the disk reaches past the camera when v stands in it, so it fades sooner than the core
    s_View.Wide = Hole.Smoothstep((gap - 4.9 * s_View.Scale) / (1.5 * s_View.Scale + 0.5))
    Frame(eye, at)
    Core()
    if ring > 0.02 and s_View.Fade > 0.02 then Disk() end
    if flash > 0.01 then GunBeam.Dot(cx, cy, unit * (0.5 + 3.5 * (1 - flash)), s_Paint.White, 0.85 * flash * seen) end
end

function Look.Forget()
    s_Paint.Key = nil
end

return Look
