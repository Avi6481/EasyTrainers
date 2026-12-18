local Safe = require("Core/Safe")
local Context = require("Features/Misc/Overlays/Context")
local Format = require("Features/Misc/Overlays/Format")

local ReadPosition = {}

local function Yaw()
    local player = Context.Player()
    return Safe.Call(function() return player:GetWorldYaw() end)
end

local function Axis(name)
    return function()
        local here = Context.Position()
        if not here then return "-" end
        return string.format("%.2f", here[name])
    end
end

local function Camera()
    return Game.GetCameraSystem()
end

ReadPosition.Lines = {
    coords = function()
        local here = Context.Position()
        if not here then return "-" end
        return string.format("%.1f, %.1f, %.1f", here.x, here.y, here.z)
    end,
    posx = Axis("x"),
    posy = Axis("y"),
    posz = Axis("z"),
    heading = function()
        local yaw = Yaw()
        if not yaw then return "-" end
        local bearing = (-yaw) % 360
        local way = Format.Round(bearing / 45) % 8
        return Format.Pick("misc.overlays.text.compass", way) .. " " .. (Format.Round(bearing) % 360)
    end,
    angle = function()
        local yaw = Yaw()
        if not yaw then return "-" end
        return string.format("%.1f", yaw)
    end,
    pitch = function()
        local forward = Safe.Call(function() return Camera():GetActiveCameraForward() end)
        if not forward then return "-" end
        return string.format("%.1f", math.deg(math.asin(math.max(-1, math.min(1, forward.z)))))
    end,
    fov = function()
        local fov = Safe.Call(function() return Camera():GetActiveCameraFOV() end)
        if not fov then return "-" end
        return string.format("%.0f", fov)
    end
}

return ReadPosition
