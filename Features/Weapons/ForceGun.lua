local Safe = require("Core/Safe")
local Aim = require("Utils/Aim")
local Impulse = require("Utils/Impulse")
local Math = require("Utils/Math")
local People = require("Utils/People")
local PickUpRules = require("Utils/PickUpRules")
local Weapon = require("Utils/Weapon")
local World = require("Utils/World")
local GunBeam = require("Features/Weapons/GunBeam")

local ForceGun = {
    Enabled = false,
    Power = 30
}

local POWER_MIN = 5
local POWER_MAX = 100
local COOLDOWN = 0.15
local DUAL_WIELD = 2
local BODY_MASS = 90
local FLING_MOST = 500
local FLING_PER_POWER = 6
local FLING_LIFT = 0.8
local KICK_REACH = 2.5
local AIM_REACH = 150
local MISS_REACH = 40
local MISS_RISE = 1.5
local LINE_GAP = 0.22

local s_Shot = false
local s_LastPush = -1
local s_LineAt = 0

local function Copy(v)
    return { x = v.x, y = v.y, z = v.z }
end

local function IsA(object, class)
    return object ~= nil and Safe.Call(function() return object:IsA(class) end) == true
end

local function Story(player, target)
    local quest = Safe.Call(function() return target:IsQuest() end)
    return quest ~= false or PickUpRules.StoryRide(player, target)
end

local function Spot(player, way)
    local feet = Safe.Call(function() return player:GetWorldPosition() end)
    if not feet then return nil, false end

    local point = Aim.Point(player)
    if point and not (point.x == 0 and point.y == 0 and point.z == 0) then
        local spot = Copy(point)
        if Math.Distance(spot, feet) < AIM_REACH then return spot, true end
    end
    return { x = feet.x + way.x * MISS_REACH, y = feet.y + way.y * MISS_REACH, z = feet.z + MISS_RISE + way.z * MISS_REACH }, false
end

local function Show(player, point, both, now)
    if not GunBeam.Shows() or now < s_LineAt then return end
    s_LineAt = now + LINE_GAP
    -- the hit ring, flash and burst were the same as the pick up gun's, so the force gun only keeps its line now
    GunBeam.Line(GunBeam.Muzzle(player, GunBeam.Gun()), point)
    if both and Weapon.Left.Item then GunBeam.Line(GunBeam.Muzzle(player, Weapon.Left.Item), point) end
end

local function Push(target, way, force)
    if IsA(target, "vehicleBaseObject") then
        Impulse.PushCentre(target, way.x * force, way.y * force, way.z * force)
        return
    end
    Impulse.Along(target, way, force)
end

local function Fire(player, now)
    local way = GunBeam.Forward()
    if not way then return end

    local both = Weapon.DualWielding()
    local scale = both and DUAL_WIELD or 1
    local power = Math.Clamp(ForceGun.Power, POWER_MIN, POWER_MAX)
    local target = Aim.Object(player)
    local point, found = Spot(player, way)
    if not point then return end
    Show(player, point, both, now)

    local body = People.IsBody(target)
    local story = target ~= nil and not body and Story(player, target)
    if found and not story then World.Kick(player, point, KICK_REACH) end
    if not target or story then return end

    if body then
        if PickUpRules.Refuse(player, target) then return end
        local fling = math.min(FLING_MOST, power * FLING_PER_POWER * scale)
        People.Fling(target, { x = way.x * fling, y = way.y * fling, z = way.z * fling + power * FLING_LIFT })
        return
    end
    local mass = IsA(target, "vehicleBaseObject") and Impulse.Mass(target) or BODY_MASS
    Safe.Call(Push, target, way, mass * power * scale)
end

function ForceGun.OnShot()
    if ForceGun.Enabled then s_Shot = true end
end

function ForceGun.Update(player, now)
    if not s_Shot then return end
    s_Shot = false
    if not ForceGun.Enabled or not player or World.Frozen() or now - s_LastPush < COOLDOWN then return end

    s_LastPush = now
    Fire(player, now)
end

function ForceGun.Reset()
    s_Shot, s_LastPush, s_LineAt = false, -1, 0
end

return ForceGun
