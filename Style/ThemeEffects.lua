local Draw = require("Core/Draw")
local Scale = require("Style/Scale")
local Colors = require("Utils/Color")

local ThemeEffects = {}

ThemeEffects.Effects = { "None", "Pulse", "Flicker", "Glitch" }

local STEP = 0.04
local PULSE_TIME = 2.2
local MIN_CYCLE = 0.5
local TWO_PI = math.pi * 2

local GLITCH_COLORS = {
    Draw.RGBA(255, 0, 171), Draw.RGBA(0, 255, 255), Draw.RGBA(255, 41, 61), Draw.RGBA(255, 230, 0),
    Draw.RGBA(115, 255, 51), Draw.RGBA(153, 64, 255), Draw.RGBA(255, 255, 255)
}

local s_Wait = 0
local s_Next = 0
local s_Until = 0
local s_JitterX = 0
local s_JitterY = 0

local function Random(low, high)
    return low + (math.random() * (high - low))
end

local function Hsv(color)
    local r, g, b = Draw.Channels(color)
    local h, s, v = Colors.RgbToHsv(r / 255, g / 255, b / 255)
    return h * 360, s * 100, v * 100
end

local function FromHsv(hue, saturation, value, alpha)
    local r, g, b = Colors.HsvToRgb((hue % 360) / 360, math.max(0, math.min(1, saturation / 100)), math.max(0, math.min(1, value / 100)))
    return Draw.RGBA(math.floor((r * 255) + 0.5), math.floor((g * 255) + 0.5), math.floor((b * 255) + 0.5), alpha)
end

local function Scaled(color, amount)
    local r, g, b, a = Draw.Channels(color)
    return Draw.RGBA(math.floor(r * amount), math.floor(g * amount), math.floor(b * amount), a)
end

local function Channel(from, to, t)
    return math.max(0, math.min(255, math.floor(from + ((to - from) * t) + 0.5)))
end

local function Mix(first, second, t)
    local r1, g1, b1, a1 = Draw.Channels(first)
    local r2, g2, b2, a2 = Draw.Channels(second)
    return Draw.RGBA(Channel(r1, r2, t), Channel(g1, g2, t), Channel(b1, b2, t), Channel(a1, a2, t))
end

local function Copy(palette)
    local copy = {}
    for key, color in pairs(palette) do copy[key] = color end
    return copy
end

local function Rgb(palette, base, settings, now)
    local cycle = math.max(tonumber(settings.RgbCycle) or 6, MIN_CYCLE)
    local turns = now / cycle
    local hue = (turns - math.floor(turns)) * 360

    if settings.RgbAccent then palette.Accent = FromHsv(hue, 85, 100, Draw.Alpha(base.Accent)) end
    if settings.RgbBackground then
        local _, _, dark = Hsv(base.Background)
        local _, _, light = Hsv(base.BackgroundLight)
        palette.Background = FromHsv(hue, 60, dark, Draw.Alpha(base.Background))
        palette.BackgroundLight = FromHsv(hue, 57, light, Draw.Alpha(base.BackgroundLight))
    end
    if settings.RgbText then
        palette.Text = FromHsv(hue, 22, 100, Draw.Alpha(base.Text))
        palette.TextSoft = FromHsv(hue, 22, 100, Draw.Alpha(base.TextSoft))
        palette.Overlay = FromHsv(hue, 35, 100, Draw.Alpha(base.Overlay))
    end
    if settings.RgbBorder then
        local _, _, edge = Hsv(base.Border)
        palette.Border = FromHsv(hue, 70, math.max(edge, 45), Draw.Alpha(base.Border))
    end
end

local function Pulse(palette, base, now)
    local wave = (math.sin(now * TWO_PI / PULSE_TIME) + 1) * 0.5
    palette.Accent = Scaled(base.Accent, 0.55 + (0.45 * wave))
    palette.Border = Mix(base.Border, base.Accent, 0.45 * wave)
end

local function Window(now, length, gap)
    if now >= s_Next then
        s_Until = now + Random(length[1], length[2])
        s_Next = now + Random(gap[1], gap[2])
    end
    return now < s_Until
end

local function Flicker(palette, base, now)
    if not Window(now, { 0.25, 0.6 }, { 2.5, 7 }) then return end
    if math.sin(now * 70) <= -0.2 then return end

    palette.Accent = Scaled(base.Accent, 0.15)
    palette.Border = Scaled(base.Border, 0.5)
end

local function GlitchColor()
    return GLITCH_COLORS[math.random(#GLITCH_COLORS)]
end

local function Glitch(palette, base, now)
    if not Window(now, { 0.12, 0.3 }, { 1, 3.5 }) then return end

    local first = GlitchColor()
    local second = GlitchColor()
    if math.random() < 0.3 then
        local hue, saturation, value = Hsv(base.Accent)
        palette.Accent = FromHsv(hue + 180, math.max(saturation, 60), math.max(value, 80), Draw.Alpha(base.Accent))
    else
        palette.Accent = first
    end
    palette.Text = Mix(base.Text, second, Random(0.35, 0.7))
    palette.TextSoft = Mix(base.TextSoft, Draw.WithAlpha(first, Draw.Alpha(base.TextSoft) / 255), 0.5)
    palette.Border = second
    palette.Overlay = first
    if math.random() < 0.3 then
        palette.Background = Mix(base.Background, first, 0.14)
        palette.BackgroundLight = Mix(base.BackgroundLight, second, 0.18)
    end
    if math.random() < 0.7 then
        s_JitterX = Random(4, 14) * (math.random() < 0.5 and -1 or 1)
        s_JitterY = Random(-2.5, 2.5)
    end
end

local EFFECTS = {
    Pulse = Pulse,
    Flicker = Flicker,
    Glitch = Glitch
}

function ThemeEffects.Live(settings)
    if EFFECTS[settings.Effect] then return true end
    return settings.RgbAccent == true or settings.RgbBackground == true or settings.RgbText == true or settings.RgbBorder == true
end

function ThemeEffects.Due(delta)
    s_Wait = s_Wait - (delta or 0)
    if s_Wait > 0 then return false end

    s_Wait = STEP
    return true
end

function ThemeEffects.Apply(base, settings, now)
    local palette = Copy(base)
    s_JitterX, s_JitterY = 0, 0
    Rgb(palette, base, settings, now)

    local effect = EFFECTS[settings.Effect]
    if effect then effect(palette, Copy(palette), now) end
    return palette
end

function ThemeEffects.Jitter()
    if s_JitterX == 0 and s_JitterY == 0 then return 0, 0 end
    return Scale.S(s_JitterX), Scale.S(s_JitterY)
end

function ThemeEffects.Clear()
    s_Wait = 0
    s_Next = 0
    s_Until = 0
    s_JitterX, s_JitterY = 0, 0
end

return ThemeEffects
