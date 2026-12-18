local Safe = require("Core/Safe")
local Aim = require("Utils/Aim")
local Player = require("Utils/Player")

local Camera = {}

local GAME_DEFAULT = 80
local MIN_WIDE = 40
local MAX_WIDE = 130
local WIDE = 90
local STEP = 0.4
local CLOSE = 0.1
local NUDGE = 0.005236
local SQUARE = 0.5625

local s_Body = nil
local s_SetAt = nil
local s_Touched = false
local s_Setting = nil

local function Upright(wide)
    local half = (math.rad(wide) / 2) + NUDGE
    return math.deg(math.atan(math.tan(half) * SQUARE)) * 2
end

local function GameWide()
    s_Setting = s_Setting or { CName.new("/graphics/basic"), CName.new("FieldOfView") }
    local value = Safe.Call(function()
        local settings = Game.GetSettingsSystem()
        if not settings:HasVar(s_Setting[1], s_Setting[2]) then return nil end
        return settings:GetVar(s_Setting[1], s_Setting[2]):GetValue()
    end)
    if type(value) ~= "number" or value <= 0 then return GAME_DEFAULT end
    return value
end

local function FppCamera(body)
    if not body then return nil end
    return Safe.Call(function() return body:GetFPPCameraComponent() end)
end

local function Attached(body)
    return body ~= nil and Safe.Call(function() return body:IsAttached() end) == true
end

local function Restore()
    if s_Touched and Attached(s_Body) then
        local camera = FppCamera(s_Body)
        if camera then
            local wide = Upright(GameWide())
            Safe.Call(function() camera:SetFOV(wide) end)
        end
    end
    s_Touched = false
    s_SetAt = nil
end

function Camera.Applied()
    return s_Touched
end

function Camera.Step(player, on, wide, now)
    if not on then
        if s_Touched then Restore() end
        s_Body = nil
        return
    end

    if not Player.Same(player, s_Body) then
        Restore()
        s_Body = player
    end
    if s_SetAt and now >= s_SetAt and now - s_SetAt < STEP then return end
    if Aim.Aiming(player) then return end

    local camera = FppCamera(player)
    if not camera then return end

    local wanted = Upright(math.max(MIN_WIDE, math.min(MAX_WIDE, tonumber(wide) or WIDE)))
    local current = Safe.Call(function() return camera:GetFOV() end)
    if type(current) ~= "number" or math.abs(current - wanted) < CLOSE then return end

    Safe.Call(function() camera:SetFOV(wanted) end)
    s_SetAt = now
    s_Touched = true
end

function Camera.Drop()
    Restore()
    s_Body = nil
end

return Camera
