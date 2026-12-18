local Math = require("Utils/Math")
local Hud = require("Utils/Hud")
local HudColours = require("Data/HudColours")
local HudThemes = require("Data/HudThemes")
local Slots = require("Features/Misc/Hud/Slots")

local Effects = {
    RgbMode = 0,
    RgbCycle = 12,
    Effect = 0
}

Effects.Modes = { "off", "together", "wave", "menus" }
Effects.Kinds = { "none", "pulse", "flicker", "glitch" }

local RGB_TOGETHER = 1
local RGB_WAVE = 2
local RGB_MENUS = 3
local FX_PULSE = 1
local FX_FLICKER = 2
local FX_GLITCH = 3
local CYCLE_MIN = 2
local CYCLE_MAX = 60
local CYCLE_STOCK = 12
local PULSE_PERIOD = 2.2
local FLICKER_LEVEL = 0.2
local FLICKER_SPEED = 70
local FLICKER_EDGE = -0.2
local GLITCH_SHARE = 0.6
local JUMP_SHARE = 0.7
local JUMP_X = 18
local JUMP_Y = 5
local WAVE_SPREAD = 0.06
local SATURATION = 85
local VALUE = 100

local s_Level = 1
local s_Tint = false
local s_Glitch = false
local s_Hue = 0
local s_Next = 0
local s_Until = 0

local function Whole(value, minimum, maximum, stock)
    value = tonumber(value)
    if not value then return stock end
    return Math.Clamp(math.floor(value + 0.5), minimum, maximum)
end

function Effects.Clean()
    Effects.RgbMode = Whole(Effects.RgbMode, 0, #Effects.Modes - 1, 0)
    Effects.Effect = Whole(Effects.Effect, 0, #Effects.Kinds - 1, 0)
    Effects.RgbCycle = Whole(Effects.RgbCycle, CYCLE_MIN, CYCLE_MAX, CYCLE_STOCK)
end

function Effects.Initialize()
    Effects.Clean()
end

function Effects.Mode()
    local mode = Effects.RgbMode
    if mode == 0 or not Hud.ArchiveExists(HudThemes.Archive) then return 0 end
    return mode
end

local function Cycle()
    return math.max(tonumber(Effects.RgbCycle) or CYCLE_STOCK, 1)
end

local function Turn(now)
    local turns = now / Cycle()
    return turns - math.floor(turns)
end

function Effects.FadeTheme(now)
    local all = HudColours.FadeSteps
    local steps = Math.Clamp(math.floor(Cycle()), 2, all)
    local step = Math.Clamp(math.floor(Turn(now) * steps), 0, steps - 1)
    return "EasyHudR" .. math.floor(step * all / steps)
end

function Effects.WantedTheme(now)
    local mode = Effects.Mode()
    if mode == RGB_MENUS then return Effects.FadeTheme(now) end
    if mode > 0 then return "EasyHudWhite" end
    return nil
end

function Effects.Stepping()
    return Effects.Mode() == RGB_MENUS
end

function Effects.Tints(possessed)
    local mode = Effects.Mode()
    return (mode == RGB_TOGETHER or mode == RGB_WAVE) and not possessed
end

function Effects.On(possessed)
    return (tonumber(Effects.Effect) or 0) > 0 or Effects.Tints(possessed)
end

function Effects.Level()
    return s_Level
end

function Effects.Tinting()
    return s_Tint
end

function Effects.Read(now, possessed)
    local effect = tonumber(Effects.Effect) or 0
    s_Level = 1
    s_Glitch = false
    s_Tint = Effects.Tints(possessed)
    s_Hue = Turn(now) * 360

    if effect == FX_PULSE then
        s_Level = 0.5 + (0.25 * (math.sin(now * math.pi * 2 / PULSE_PERIOD) + 1))
        return
    end
    if effect ~= FX_FLICKER and effect ~= FX_GLITCH then return end

    if now >= s_Next then
        if effect == FX_FLICKER then
            s_Until = now + 0.25 + (math.random() * 0.35)
            s_Next = now + 2.5 + (math.random() * 4.5)
        else
            s_Until = now + 0.12 + (math.random() * 0.18)
            s_Next = now + 1 + (math.random() * 2.5)
        end
    end
    if now >= s_Until then return end

    if effect == FX_FLICKER then
        if math.sin(now * FLICKER_SPEED) > FLICKER_EDGE then s_Level = FLICKER_LEVEL end
        return
    end
    s_Glitch = true
    s_Tint = true
end

function Effects.Colour(box, base, mix, possessed)
    local r, g, b, a = base[1], base[2], base[3], base[4]
    if Effects.Tints(possessed) then
        local hue = s_Hue
        if Effects.Mode() == RGB_WAVE then hue = hue + 360 - ((box[1] + (box[2] * 0.5)) * WAVE_SPREAD) end
        local shadeR, shadeG, shadeB = Slots.Shade(hue, SATURATION, VALUE)
        r, g, b = shadeR * r, shadeG * g, shadeB * b
    elseif mix then
        r, g, b = mix[1] * r, mix[2] * g, mix[3] * b
    end

    if s_Glitch and math.random() < GLITCH_SHARE then
        local flash = HudColours.Glitch[math.random(1, #HudColours.Glitch)]
        r, g, b = flash[1], flash[2], flash[3]
    end
    return r, g, b, a
end

function Effects.Jitter()
    if not s_Glitch or math.random() > JUMP_SHARE then return 0, 0 end
    return (math.random() * 2 - 1) * JUMP_X, (math.random() * 2 - 1) * JUMP_Y
end

function Effects.Clear()
    s_Level = 1
    s_Glitch = false
    s_Tint = false
end

function Effects.Wake()
    s_Next = 0
    s_Until = 0
end

function Effects.ResetAll()
    Effects.RgbMode = 0
    Effects.Effect = 0
    Effects.RgbCycle = CYCLE_STOCK
end

function Effects.Reset()
    Effects.Clear()
    Effects.Wake()
end

function Effects.Shutdown()
    Effects.Clear()
end

return Effects
