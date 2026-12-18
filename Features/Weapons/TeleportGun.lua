local Aim = require("Utils/Aim")
local Landing = require("Utils/Landing")
local Notify = require("Utils/Notify")
local Teleport = require("Utils/Teleport")
local Vehicle = require("Utils/Vehicle")
local Weapon = require("Utils/Weapon")
local Teleports = require("Features/Teleports/Teleports")
local PickUpGun = require("Features/Weapons/PickUpGun")
local MagnetGun = require("Features/Weapons/Magnet/MagnetGun")
local BlackHole = require("Features/Weapons/BlackHole/BlackHole")

local TeleportGun = {
    Enabled = false,
    Range = 250
}

local OWNER = "Weapons.Teleport"
local COOLDOWN = 0.5
local MIN_DISTANCE = 1
local SOFT_LANDING = 10

local s_LastTeleport = -1
local s_LandingUntil = 0

function TeleportGun.Go(player, point, now)
    local spot = Teleport.Standoff(player, point)
    if not spot then return false end

    local moved, why = Teleport.To(player, spot.x, spot.y, spot.z)
    if not moved then
        Notify.Warning(L(why or "notify.teleport.failed"), 2)
        return false
    end
    if Teleports.SafeLanding then
        Landing.Hold(OWNER, true)
        s_LandingUntil = now + SOFT_LANDING
    end
    return true
end

local function Land(now)
    if s_LandingUntil == 0 or now < s_LandingUntil then return end
    s_LandingUntil = 0
    Landing.Hold(OWNER, false)
end

function TeleportGun.Initialize()
    Landing.Initialize()
end

function TeleportGun.Update(player, now)
    Land(now)
    if not TeleportGun.Enabled or not Weapon.Shooting() then return end
    -- with the pick up gun on too, one press threw the thing and teleported v right into it
    if PickUpGun.Claimed() or MagnetGun.Claimed() or BlackHole.Claimed() then return end
    if now - s_LastTeleport < COOLDOWN then return end

    if Vehicle.SafeMounted(player) then return end

    local point = Aim.Point(player)
    if not point then return end

    local distance = Aim.Distance(player, point)
    if distance < MIN_DISTANCE or distance > TeleportGun.Range then return end

    s_LastTeleport = now
    TeleportGun.Go(player, point, now)
end

function TeleportGun.Reset()
    s_LandingUntil = 0
    Landing.Hold(OWNER, false)
end

function TeleportGun.Shutdown()
    TeleportGun.Reset()
end

return TeleportGun
