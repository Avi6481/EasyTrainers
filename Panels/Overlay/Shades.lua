local Draw = require("Core/Draw")
local Style = require("Style/Style")
local Colors = require("Utils/Color")

local Shades = {}

Shades.Names = { "red", "orange", "amber", "gold", "yellow", "lime", "green", "emerald", "teal", "cyan", "sky", "blue", "indigo", "purple", "violet", "magenta", "pink", "rose", "white", "grey" }

local HSV = {
    red = { 2, 70, 118 },
    orange = { 20, 84, 125 },
    amber = { 33, 82, 120 },
    gold = { 44, 78, 114 },
    yellow = { 56, 78, 122 },
    lime = { 82, 72, 118 },
    green = { 125, 66, 112 },
    emerald = { 150, 68, 108 },
    teal = { 170, 66, 102 },
    cyan = { 184, 63, 104 },
    sky = { 200, 66, 112 },
    blue = { 215, 74, 124 },
    indigo = { 238, 66, 126 },
    purple = { 264, 58, 124 },
    violet = { 284, 60, 122 },
    magenta = { 306, 66, 120 },
    pink = { 326, 60, 124 },
    rose = { 345, 66, 120 },
    white = { 0, 0, 108 },
    grey = { 0, 0, 62 }
}

local WARN = Draw.RGBA(240, 171, 64, 255)
local BAD = Draw.RGBA(230, 77, 77, 255)
local TONE_WARN = 1
local TONE_BAD = 2
local TONE_ACCENT = 3

local s_Cache = {}

local function Byte(value)
    return math.floor(math.max(0, math.min(1, value)) * 255 + 0.5)
end

function Shades.Hsv(hue, saturation, value)
    local r, g, b = Colors.HsvToRgb((hue % 360) / 360, saturation / 100, math.min(100, value) / 100)
    return Draw.RGBA(Byte(r), Byte(g), Byte(b), 255)
end

function Shades.Hud(name)
    local color = s_Cache[name]
    if color then return color end

    local hsv = HSV[name]
    if not hsv then return nil end
    color = Shades.Hsv(hsv[1], hsv[2], hsv[3])
    s_Cache[name] = color
    return color
end

function Shades.Tone(tone, text, accent)
    if tone == TONE_WARN then return WARN end
    if tone == TONE_BAD then return BAD end
    if tone == TONE_ACCENT then return accent end
    return text
end

function Shades.Mix(first, second, amount)
    local r1, g1, b1, a1 = Draw.Channels(first)
    local r2, g2, b2, a2 = Draw.Channels(second)
    local function Lerp(a, b) return math.floor(a + ((b - a) * amount) + 0.5) end
    return Draw.RGBA(Lerp(r1, r2), Lerp(g1, g2), Lerp(b1, b2), Lerp(a1, a2))
end

function Shades.Theme()
    return Style.Accent, Style.Text, Style.Background, Style.Shadow
end

return Shades
