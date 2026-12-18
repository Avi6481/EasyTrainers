local Safe = require("Core/Safe")
local Aim = require("Utils/Aim")
local Notify = require("Utils/Notify")
local Player = require("Utils/Player")
local Light = require("Features/Misc/Flashlight/Light")
local Looks = require("Features/Misc/Flashlight/Looks")

local Flashlight = {
    Enabled = false,
    Look = "Standard",
    Brightness = 100,
    Range = 20,
    Width = 50,
    Flicker = 0,
    Color = "White",
    CustomColor = { R = 0.2, G = 0.733, B = 1, A = 1 },
    CycleTime = 8,
    WhileAiming = "StaysOn",
    OnlyAtNight = false,
    OffWhileScanning = false,
    ClickSound = true
}

Flashlight.Looks = Looks.Names
Flashlight.Colors = Looks.Colors
Flashlight.Aims = { "StaysOn", "OnlyThen", "TurnsOff" }

local DEFAULTS = {
    Look = "Standard",
    Brightness = 100,
    Range = 20,
    Width = 50,
    Flicker = 0,
    Color = "White",
    CycleTime = 8,
    WhileAiming = "StaysOn",
    OnlyAtNight = false,
    OffWhileScanning = false,
    ClickSound = true
}

local CUSTOM = { R = 0.2, G = 0.733, B = 1, A = 1 }

local TICK = 0.25
local NIGHT_FROM = 19
local NIGHT_UNTIL = 6
local SOUND_ON = "ui_menu_map_pin_on"
local SOUND_OFF = "ui_menu_map_pin_off"

local s_Body = nil
local s_Light = nil
local s_Lit = false
local s_Aiming = false
local s_Was = nil
local s_Shaped = nil
local s_Shown = nil
local s_NextStep = 0
local s_Sounds = {}

local function Attached(body)
    return body ~= nil and Safe.Call(function() return body:IsAttached() end) == true
end

local function AimRuleOn()
    return Flashlight.Enabled and Flashlight.WhileAiming ~= "StaysOn"
end

local function IsNight()
    local hour = Safe.Call(function() return Game.GetTimeSystem():GetGameTime():Hours() end)
    if type(hour) ~= "number" then return true end
    hour = hour % 24
    return hour >= NIGHT_FROM or hour < NIGHT_UNTIL
end

local function Wanted(player)
    if Flashlight.WhileAiming == "OnlyThen" and not s_Aiming then return false end
    if Flashlight.WhileAiming == "TurnsOff" and s_Aiming then return false end
    if Flashlight.OnlyAtNight and not IsNight() then return false end
    return not (Flashlight.OffWhileScanning and Aim.Scanning(player))
end

local function ShapeKey(rgb)
    local color = Looks.Animated(Flashlight) and Flashlight.Color or tostring(rgb)
    return table.concat({
        tostring(Flashlight.Brightness), tostring(Flashlight.Range), tostring(Flashlight.Width), tostring(Flashlight.Flicker), color
    }, "|")
end

local function Darken()
    if s_Lit and s_Light then Light.SwitchOff(s_Light) end
    s_Lit = false
end

local function Step(player, now)
    if not Player.Same(player, s_Body) then
        Darken()
        s_Body = player
    end

    s_Aiming = AimRuleOn() and Aim.Aiming(player)
    s_Light = Light.Find(player)
    local light = s_Light
    if not light then
        s_Lit = false
        return
    end
    if not Flashlight.Enabled or not Wanted(player) then
        Darken()
        return
    end

    local rgb = Looks.Rgb(Flashlight, now)
    local key = ShapeKey(rgb)
    if not s_Lit or not Light.IsOn(light) then
        local ok = pcall(Light.SwitchOn, light, Flashlight, rgb)
        s_Lit = true
        s_Shaped = ok and key or nil
        s_Shown = rgb
        return
    end
    if s_Shaped ~= key then
        local ok = pcall(Light.Shape, light, Flashlight, rgb)
        s_Shaped = ok and key or nil
        s_Shown = rgb
        return
    end
    if Looks.Animated(Flashlight) and rgb ~= s_Shown then
        s_Shown = rgb
        Light.Recolor(light, rgb, Flashlight.Color == "Fade")
    end
end

local function Switched()
    local on = Flashlight.Enabled == true
    if s_Was == nil or s_Was == on then
        s_Was = on
        return nil
    end
    s_Was = on
    return on
end

local function Click(player, on)
    if not Flashlight.ClickSound then return end
    local name = on and SOUND_ON or SOUND_OFF
    local sound = s_Sounds[name]
    if not sound then
        sound = CName.new(name)
        s_Sounds[name] = sound
    end
    Safe.Call(function() GameObject.PlaySoundEvent(player, sound) end)
end

local function SayWhyDark()
    if not s_Light then return Notify.Warning(L("notify.misc.flashlight.nolight")) end
    if Flashlight.OnlyAtNight and not IsNight() then return Notify.Info(L("notify.misc.flashlight.night")) end
    if Flashlight.WhileAiming == "OnlyThen" and not s_Aiming then Notify.Info(L("notify.misc.flashlight.aim")) end
end

function Flashlight.TakeLook(name)
    Looks.Take(Flashlight, name)
end

function Flashlight.Match()
    Looks.Match(Flashlight)
end

function Flashlight.CustomChanged()
    Flashlight.Color = "Custom"
end

function Flashlight.ResetSettings()
    for key, value in pairs(DEFAULTS) do Flashlight[key] = value end
    local color = Flashlight.CustomColor
    if type(color) ~= "table" then
        color = {}
        Flashlight.CustomColor = color
    end
    for key, value in pairs(CUSTOM) do color[key] = value end
    Notify.Success(L("notify.misc.flashlight.reset"))
end

function Flashlight.Update(player)
    local switched = Switched()
    if switched ~= nil then
        Click(player, switched)
        s_NextStep = 0
    end
    if not Flashlight.Enabled and not s_Lit then return end
    if AimRuleOn() and Aim.Aiming(player) ~= s_Aiming then s_NextStep = 0 end

    local now = os.clock()
    if now < s_NextStep then return end
    s_NextStep = now + TICK
    Step(player, now)
    if switched then SayWhyDark() end
end

function Flashlight.Reset()
    if s_Lit and Attached(s_Body) then Darken() end
    s_Body, s_Light = nil, nil
    s_Lit, s_Aiming = false, false
    s_Was, s_Shaped, s_Shown = nil, nil, nil
    s_NextStep = 0
end

function Flashlight.Shutdown()
    Flashlight.Reset()
end

return Flashlight
