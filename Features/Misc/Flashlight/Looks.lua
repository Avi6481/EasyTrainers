local Colors = require("Utils/Color")

local Looks = {}

Looks.Names = { "MyOwn", "Standard", "PocketTorch", "Spotlight", "Floodlight", "Candle", "BrokenTorch", "NightVision", "Police", "Party", "Glow" }
Looks.Colors = { "White", "WarmWhite", "CoolWhite", "Red", "Orange", "Amber", "Yellow", "Green", "Cyan", "Blue", "Purple", "Pink", "Fade", "Police", "Custom" }

local FIELDS = { "Brightness", "Range", "Width", "Flicker" }

local PRESETS = {
    Standard = { 100, 20, 50, 0, "White" },
    PocketTorch = { 60, 12, 35, 0, "WarmWhite" },
    Spotlight = { 200, 60, 20, 0, "CoolWhite" },
    Floodlight = { 250, 35, 110, 0, "CoolWhite" },
    Candle = { 50, 6, 150, 35, "Amber" },
    BrokenTorch = { 80, 15, 45, 60, "WarmWhite" },
    NightVision = { 200, 40, 120, 0, "Green" },
    Police = { 200, 30, 90, 0, "Police" },
    Party = { 150, 15, 140, 0, "Fade" },
    Glow = { 150, 10, 170, 0, "White" }
}

local FIXED = {
    White = { 255, 244, 229 },
    WarmWhite = { 255, 214, 170 },
    CoolWhite = { 205, 230, 255 },
    Red = { 255, 60, 50 },
    Orange = { 255, 140, 40 },
    Amber = { 255, 180, 95 },
    Yellow = { 255, 230, 80 },
    Green = { 90, 255, 110 },
    Cyan = { 80, 240, 255 },
    Blue = { 70, 120, 255 },
    Purple = { 170, 90, 255 },
    Pink = { 255, 90, 200 }
}

local POLICE_RED = { 255, 20, 20 }
local POLICE_BLUE = { 20, 60, 255 }

local MATCH = 0.01

local function Pack(r, g, b)
    return (r * 65536) + (g * 256) + b
end

local function Round(value)
    return math.floor((math.max(0, math.min(1, value)) * 255) + 0.5)
end

local function Hsv(hue)
    local r, g, b = Colors.HsvToRgb(hue, 1, 1)
    return Pack(Round(r), Round(g), Round(b))
end

local function Same(settings, preset)
    for index, field in ipairs(FIELDS) do
        if math.abs((tonumber(settings[field]) or 0) - preset[index]) > MATCH then return false end
    end
    return settings.Color == preset[5]
end

function Looks.Take(settings, name)
    local preset = PRESETS[name]
    if not preset then return end
    for index, field in ipairs(FIELDS) do settings[field] = preset[index] end
    settings.Color = preset[5]
end

function Looks.Match(settings)
    local found = Looks.Names[1]
    for _, name in ipairs(Looks.Names) do
        local preset = PRESETS[name]
        if preset and Same(settings, preset) then
            found = name
            break
        end
    end
    if settings.Look ~= found then settings.Look = found end
end

function Looks.Animated(settings)
    return settings.Color == "Fade" or settings.Color == "Police"
end

function Looks.Rgb(settings, now)
    local mode = settings.Color
    if mode == "Fade" then
        local turns = now / math.max(tonumber(settings.CycleTime) or 8, 1)
        return Hsv(turns - math.floor(turns))
    end
    if mode == "Police" then
        local rgb = (math.floor(now * 2) % 2 == 0) and POLICE_RED or POLICE_BLUE
        return Pack(rgb[1], rgb[2], rgb[3])
    end
    if mode == "Custom" then
        local color = settings.CustomColor or {}
        return Pack(Colors.Byte(color.R, 1), Colors.Byte(color.G, 1), Colors.Byte(color.B, 1))
    end

    local rgb = FIXED[mode] or FIXED.White
    return Pack(rgb[1], rgb[2], rgb[3])
end

function Looks.GameColor(rgb)
    return Color.new({
        Red = math.floor(rgb / 65536) % 256,
        Green = math.floor(rgb / 256) % 256,
        Blue = rgb % 256,
        Alpha = 255
    })
end

return Looks
