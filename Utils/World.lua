local Safe = require("Core/Safe")

local World = {}

local GROUPS = { "Static", "Terrain" }
local GROUND_ABOVE = 3
local GROUND_BELOW = 10
local SPOT_CHEST = 1.0
local SPOT_WALL_GAP = 0.4
local SPOT_DROP = 1.2
local SPOT_LIFT = 0.3
local SPOT_FALLBACK_LIFT = 0.4
local SPOT_MIN_REACH = 0.05
local FROZEN_PACE = 0.001
local BURST_EFFECT = { "effects_perks", "perfect_charge_impact" }
local KICK_EFFECT = { "physicalImpulseSphere", "None" }
local BURST_RADIUS = 1.0

local s_Groups = nil
local s_Names = {}

local function Name(text)
    local name = s_Names[text]
    if not name then
        name = CName.new(text)
        s_Names[text] = name
    end
    return name
end

local function Groups()
    if not s_Groups then
        s_Groups = {}
        for _, group in ipairs(GROUPS) do table.insert(s_Groups, CName.new(group)) end
    end
    return s_Groups
end

local function Cast(system, from, to, group)
    local ok, success, result = pcall(function() return system:SyncRaycastByCollisionGroup(from, to, group, true, false) end)
    if ok and success and result then return result end
    return nil
end

local function Copy(vector)
    if not vector then return nil end
    return { x = vector.x, y = vector.y, z = vector.z }
end

-- the static group doesn't see terrain, so cast both and keep the nearer hit
function World.Ray(from, to)
    local system = Game.GetSpatialQueriesSystem()
    if not system or not from or not to then return nil end

    local start = Vector4.new(from.x, from.y, from.z, 1.0)
    local finish = Vector4.new(to.x, to.y, to.z, 1.0)
    local best = nil
    for _, group in ipairs(Groups()) do
        local result = Cast(system, start, finish, group)
        local position = result and Copy(result.position)
        if position then
            local distance = math.sqrt((position.x - from.x) ^ 2 + (position.y - from.y) ^ 2 + (position.z - from.z) ^ 2)
            if not best or distance < best.distance then
                best = { position = position, normal = Copy(result.normal), distance = distance }
            end
        end
    end
    return best
end

function World.GroundZ(x, y, z)
    local hit = World.Ray({ x = x, y = y, z = z + GROUND_ABOVE }, { x = x, y = y, z = z - GROUND_BELOW })
    if hit then return hit.position.z end
    return z
end

function World.Spot(player, distance, side)
    local feet = player and Safe.Call(function() return player:GetWorldPosition() end)
    local forward = player and Safe.Call(function() return player:GetWorldForward() end)
    if not feet or not forward then return nil end

    side = side or 0
    local fallback = { x = feet.x, y = feet.y, z = feet.z + SPOT_FALLBACK_LIFT }
    local dx = forward.x * distance + forward.y * side
    local dy = forward.y * distance - forward.x * side
    local reach = math.sqrt(dx * dx + dy * dy)
    if reach < SPOT_MIN_REACH then return fallback end

    dx, dy = dx / reach, dy / reach
    local chest = feet.z + SPOT_CHEST
    local wall = World.Ray({ x = feet.x, y = feet.y, z = chest },
        { x = feet.x + dx * (reach + SPOT_WALL_GAP), y = feet.y + dy * (reach + SPOT_WALL_GAP), z = chest })
    if wall then
        local hx, hy = wall.position.x - feet.x, wall.position.y - feet.y
        reach = math.max(0, math.min(reach, math.sqrt(hx * hx + hy * hy) - SPOT_WALL_GAP))
    end

    local x, y = feet.x + dx * reach, feet.y + dy * reach
    local down = World.Ray({ x = x, y = y, z = chest }, { x = x, y = y, z = feet.z - SPOT_DROP })
    if down then return { x = x, y = y, z = down.position.z + SPOT_LIFT } end
    return fallback
end

function World.Angles(yaw, pitch, roll)
    yaw = (yaw or 0) % 360
    if yaw > 180 then yaw = yaw - 360 end
    return EulerAngles.new(roll or 0, pitch or 0, yaw)
end

function World.Place(object, point, yaw, pitch, roll)
    if not object or not point then return false end
    return Safe.Try("World place", function()
        Game.GetTeleportationFacility():Teleport(object, Vector4.new(point.x, point.y, point.z, 1.0), World.Angles(yaw, pitch, roll))
    end)
end

function World.Frozen()
    local time = Game.GetTimeSystem()
    if not time then return false end
    return Safe.Call(function()
        if time:IsPausedState() then return true end
        return time:IsTimeDilationActive() and time:GetActiveTimeDilation() < FROZEN_PACE
    end) == true
end

function World.Pace()
    local time = Game.GetTimeSystem()
    local pace = time and Safe.Call(function()
        if not time:IsTimeDilationActive() then return 1 end
        return time:GetActiveTimeDilation()
    end)
    if type(pace) ~= "number" or pace <= 0 or pace > 1 then return 1 end
    return pace
end

local function Effect(player, effect, at, radius)
    local defs = GetAllBlackboardDefs().EffectSharedData
    local instance = Game.GetGameEffectSystem():CreateEffectStatic(Name(effect[1]), Name(effect[2]), player)
    if not instance then return false end

    local data = instance:GetSharedData()
    EffectData.SetVector(data, defs.position, Vector4.new(at.x, at.y, at.z, 1.0))
    EffectData.SetFloat(data, defs.radius, radius)
    instance:Run()
    return true
end

function World.Burst(player, at)
    if not player or not at then return false end
    return Safe.Call(Effect, player, BURST_EFFECT, at, BURST_RADIUS) == true
end

function World.Kick(player, at, reach)
    if not player or not at then return false end
    return Safe.Call(Effect, player, KICK_EFFECT, at, reach or BURST_RADIUS) == true
end

function World.Warm(on)
    local system = Game.GetGameEffectSystem()
    if not system then return end
    local name, tag = Name(BURST_EFFECT[1]), Name(BURST_EFFECT[2])
    if on then
        pcall(function() system:PreloadStaticEffectResources(name, tag) end)
    else
        pcall(function() system:ReleaseStaticEffectResources(name, tag) end)
    end
end

return World
