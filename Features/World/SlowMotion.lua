local Logger = require("Core/Logger")
local Math = require("Utils/Math")

local SlowMotion = {
    Enabled = false,
    Scale = 0.5
}

local REASON = "EasyTrainerSlowMotion"
local MIN_SCALE = 0.1
local MAX_SCALE = 0.9
local DEFAULT_SCALE = 0.5

local s_Applied = false
local s_Reason = nil

local function Reason()
    s_Reason = s_Reason or CName.new(REASON)
    return s_Reason
end

local function Apply(scale)
    local system = Game.GetTimeSystem()
    if not system then return false end

    if scale then
        system:SetTimeDilation(Reason(), scale)
    else
        system:UnsetTimeDilation(Reason())
    end
    return true
end

function SlowMotion.Update()
    local target = SlowMotion.Enabled and Math.Clamp(tonumber(SlowMotion.Scale) or DEFAULT_SCALE, MIN_SCALE, MAX_SCALE) or false
    if target == s_Applied then return end
    if not Apply(target) then return end
    s_Applied = target
    Logger.Log("Slow Motion " .. (target and string.format("%.1fx", target) or "off"))
end

local function Release()
    if s_Applied then pcall(Apply, false) end
    s_Applied = false
end

function SlowMotion.Reset()
    Release()
end

function SlowMotion.Shutdown()
    Release()
end

return SlowMotion
