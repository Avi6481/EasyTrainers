local Safe = require("Core/Safe")

local People = {}

local ATTITUDE_FRIENDLY = 0
local ATTITUDE_HOSTILE = 2
local RAGDOLL_SOURCE = "EasyTrainer"
local FLING_DELAY = 0.1
local FLING_RADIUS = 10000
local HIPS_RISE = 0.9

local s_Names = {}

local function Name(text)
    local name = s_Names[text]
    if not name then
        name = CName.new(text)
        s_Names[text] = name
    end
    return name
end

local function Flag(object, method, fallback)
    local ok, value = pcall(function() return object[method](object) end)
    if not ok or value == nil then return fallback end
    return value == true
end

local function Distance(a, b)
    return math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2 + (a.z - b.z) ^ 2)
end

function People.IsBody(object)
    return object ~= nil and Safe.Call(function() return object:IsA("NPCPuppet") end) == true
end

function People.Attitude(target, player)
    if not target or not player then return nil end
    return Safe.Call(function() return EnumInt(target:GetAttitudeTowards(player)) end)
end

function People.Hostile(target, player)
    return People.Attitude(target, player) == ATTITUDE_HOSTILE
end

function People.Aggressive(body)
    return body ~= nil and Flag(body, "IsAggressive", false)
end

function People.IsDead(body)
    return body ~= nil and Flag(body, "IsDead", false)
end

function People.Spared(player, target)
    if not player or not target then return true end

    local attitude = People.Attitude(target, player)
    if attitude == ATTITUDE_HOSTILE then return false end
    if attitude == ATTITUDE_FRIENDLY then return true end
    if People.IsBody(target) then return Flag(target, "IsPlayerCompanion", true) end
    return Flag(target, "IsQuest", true)
end

function People.Ally(player, body)
    if Flag(body, "IsPlayerCompanion", true) then return true end
    return not People.IsDead(body) and People.Spared(player, body)
end

function People.Near(player, radius)
    if not player then return {} end
    local filter = Safe.Call(function() return TSF_NPC() end) or Safe.Call(function() return TargetSearchQuery.new().searchFilter end)
    local found = filter and Safe.Call(function() return player:GetEntitiesAroundObject(radius, filter) end)
    local bodies = {}
    for _, entity in ipairs(found or {}) do
        if People.IsBody(entity) then table.insert(bodies, entity) end
    end
    return bodies
end

function People.AllyNear(player, at, reach)
    local from = player and Safe.Call(function() return player:GetWorldPosition() end)
    if not from or not at then return false end

    for _, body in ipairs(People.Near(player, Distance(from, at) + reach)) do
        local position = Safe.Call(function() return body:GetWorldPosition() end)
        if position and Distance(position, at) <= reach and People.Ally(player, body) then return true end
    end
    return false
end

local function GodMode(body)
    local system = Game.GetGodModeSystem()
    if not system then return false end
    local result = Safe.Call(function()
        local id = body:GetEntityID()
        return system:HasGodMode(id, gameGodModeType.Immortal) or system:HasGodMode(id, gameGodModeType.Invulnerable)
    end)
    return result ~= false
end

function People.OffLimits(body)
    if not body then return true end
    if Flag(body, "IsPlayerCompanion", true) or Flag(body, "IsCharacterChildren", true) or Flag(body, "IsVendor", true) then return true end
    return GodMode(body)
end

function People.Tough(body)
    if not body or People.IsDead(body) then return false end
    if GodMode(body) then return true end
    local invulnerable = Safe.Call(function()
        return Game.GetStatsSystem():GetStatValue(body:GetEntityID(), gamedataStatType.IsInvulnerable)
    end)
    return type(invulnerable) == "number" and invulnerable > 0
end

function People.Downed(body)
    if not body or People.IsDead(body) then return false end
    return Safe.Call(function() return ScriptedPuppet.IsDefeated(body) or ScriptedPuppet.IsUnconscious(body) end) == true
end

-- burn and poison ticks come in as hits too, they'd keep re-slowing and refloating a burning body
function People.RealHit(attack)
    if not attack then return false end
    return Safe.Call(function()
        if attack:HasFlag(hitFlag.DamageOverTime) then return false end
        return EnumInt(attack:GetAttackType()) ~= EnumInt(gamedataAttackType.Effect)
    end) == true
end

function People.CanRagdoll(body)
    if not body then return false end
    return People.IsDead(body) or Flag(body, "CanEnableRagdollComponent", false)
end

function People.Limp(body)
    if not body then return false end
    return Safe.Try("People limp", function()
        body:SetDisableRagdoll(false, true)
        body:QueueEvent(CreateForceRagdollNoPowerPoseEvent(Name(RAGDOLL_SOURCE)))
    end)
end

function People.Fling(body, impulse)
    if not People.CanRagdoll(body) or not impulse then return false end
    if not People.Limp(body) then return false end
    return Safe.Try("People fling", function()
        local at = body:GetWorldPosition()
        local event = CreateRagdollApplyImpulseEvent(at, Vector4.new(impulse.x, impulse.y, impulse.z, 0), FLING_RADIUS)
        Game.GetDelaySystem():DelayEvent(body, event, FLING_DELAY, false)
    end)
end

function People.Hips(body)
    if not body then return nil end
    local spot = Safe.Call(function()
        local found, transform = body:GetSlotComponent():GetSlotTransform(Name("Hips"))
        if not found or not transform then return nil end
        local at = transform.Position:ToVector4()
        return { x = at.x, y = at.y, z = at.z }
    end)
    if spot then return spot end

    local at = Safe.Call(function() return body:GetWorldPosition() end)
    if not at then return nil end
    return { x = at.x, y = at.y, z = at.z + HIPS_RISE }
end

return People
