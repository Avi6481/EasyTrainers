local Safe = require("Core/Safe")
local Looks = require("Features/Misc/Flashlight/Looks")

local Light = {}

local COMPONENT = "Flashlight"
local LIGHT_CLASS = "gameLightComponent"
local BASE_INTENSITY = 400
local FLICKER_PERIOD = 0.08
local CALM_PERIOD = 0.2
local FADE_BLEND = 0.25

local s_Name = nil

function Light.Find(player)
    if not player then return nil end
    s_Name = s_Name or CName.new(COMPONENT)
    return Safe.Call(function()
        local part = player:FindComponentByName(s_Name)
        if part and part:IsA(LIGHT_CLASS) then return part end
        return nil
    end)
end

function Light.IsOn(light)
    return Safe.Call(function() return light:IsOn() end) == true
end

function Light.Shape(light, settings, rgb)
    local width = tonumber(settings.Width) or 50
    local brightness = tonumber(settings.Brightness) or 100
    local flicker = tonumber(settings.Flicker) or 0
    local range = tonumber(settings.Range) or 20

    light:SetColor(Looks.GameColor(rgb), 0)
    light:SetIntensity(BASE_INTENSITY * brightness / 100, 0)
    light:SetRadius(range, 0)
    light:SetAngles(width * 0.5, width, 0)
    light:SetStrength(1, 0)
    light:SetFlickerParams(flicker / 100, FLICKER_PERIOD, 0)
end

function Light.SwitchOn(light, settings, rgb)
    light:Toggle(true)
    Light.Shape(light, settings, rgb)
    light:ToggleLight(true)
end

function Light.Recolor(light, rgb, fading)
    Safe.Call(function() light:SetColor(Looks.GameColor(rgb), fading and FADE_BLEND or 0) end)
end

local function Restore(light)
    local stock = light:GetDefaultSettings()
    light:SetColor(stock.color, 0)
    light:SetIntensity(stock.intensity, 0)
    light:SetRadius(stock.radius, 0)
    light:SetAngles(stock.innerAngle, stock.outerAngle, 0)
end

function Light.SwitchOff(light)
    Safe.Call(function()
        light:ToggleLight(false)
        light:SetFlickerParams(0, CALM_PERIOD, 0)
    end)
    Safe.Call(Restore, light)
end

return Light
