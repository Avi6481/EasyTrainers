local Safe = require("Core/Safe")

local Screen = {}

local PROJECT_LIMIT = 4
local EDGE_WIDE = 0.88
local EDGE_HIGH = 0.82
local MIN_FLAT = 0.1
local MIN_SIZE = 0.01

function Screen.Projector(width, height)
    local system = Game.GetCameraSystem()
    return function(point)
        local projected = Safe.Call(function() return system:ProjectPoint(Vector4.new(point.x, point.y, point.z, 1.0)) end)
        if not projected then return nil end

        local x, y, w = projected.x, projected.y, projected.w
        if w and w ~= 0 then
            if w < 0 then return nil end
            x, y = x / w, y / w
        end
        if math.abs(x) > PROJECT_LIMIT or math.abs(y) > PROJECT_LIMIT then return nil end
        return width * 0.5 * (1 + x), height * 0.5 * (1 - y)
    end
end

function Screen.Size()
    return GetDisplayResolution()
end

function Screen.Project(point)
    if not point then return nil end
    local width, height = GetDisplayResolution()
    return Screen.Projector(width, height)(point)
end

function Screen.OnScreen(x, y, margin)
    if not x then return false end
    local width, height = GetDisplayResolution()
    margin = margin or 0
    return x >= -margin and y >= -margin and x <= width + margin and y <= height + margin
end

function Screen.Pixels(at, metres)
    local system = Game.GetCameraSystem()
    local up = system and Safe.Call(function() return system:GetActiveCameraUp() end)
    if not at or not up then return nil end

    local project = Screen.Projector(GetDisplayResolution())
    local x1, y1 = project(at)
    local x2, y2 = project({ x = at.x + up.x * metres, y = at.y + up.y * metres, z = at.z + up.z * metres })
    if not x1 or not x2 then return nil end
    return math.sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2)
end

function Screen.Edge(point, origin)
    local system = Game.GetCameraSystem()
    if not point or not origin or not system then return nil end

    local forward = Safe.Call(function() return system:GetActiveCameraForward() end)
    local right = Safe.Call(function() return system:GetActiveCameraRight() end)
    if not forward or not right then return nil end

    local width, height = GetDisplayResolution()
    local halfX, halfY = width * 0.5, height * 0.5
    local ax, ay, az = point.x - origin.x, point.y - origin.y, point.z - origin.z
    local flat = math.sqrt(forward.x * forward.x + forward.y * forward.y)
    local side = ax * right.x + ay * right.y + az * right.z
    local ahead = (ax * forward.x + ay * forward.y) / math.max(flat, MIN_FLAT)
    local size = math.sqrt(side * side + ahead * ahead)
    if size < MIN_SIZE then return nil end

    local x, y = side / size, -ahead / size
    local wide, high = halfX * EDGE_WIDE, halfY * EDGE_HIGH
    local angle = math.deg(math.atan2(high * x, -wide * y))
    return halfX + x * wide, halfY + y * high, angle
end

return Screen
