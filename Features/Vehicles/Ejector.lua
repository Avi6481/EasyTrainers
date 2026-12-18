local Safe = require("Core/Safe")
local Landing = require("Utils/Landing")
local Notify = require("Utils/Notify")
local Player = require("Utils/Player")
local Records = require("Utils/Records")
local Restrictions = require("Utils/Restrictions")
local Teleport = require("Utils/Teleport")
local Vehicle = require("Utils/Vehicle")
local World = require("Utils/World")
local NoClip = require("Features/Self/NoClip")

local Ejector = {
    Height = 20
}

local OWNER = "Ejector"
local PROTECTION = "BaseStatusEffect.VehicleExitKnockdownProtection"
local STORY = "notify.vehicles.story.holding"
local COMBAT_TAGS = { "VehicleScene", "VehicleCombat", "VehicleCombatBlockExit" }
local MIN_HEIGHT = 5
local MAX_HEIGHT = 50
local SOFT_LANDING = 15
local LIFT = 2.5
local TANK_LIFT = 3.5
local RAY_START = 0.5
local HEADROOM = 2
local MIN_ROOM = 3
local OUT_WAIT = 1
local BRAKE_TIME = 4
local DRIFT = 1.5
local LAUNCH_WAIT = 0.5
local CHECK_AT = 0.25
local IGNORED = 0.3
local GIVE_UP = 6
local JUMP = 32

local OUT = 1
local LAUNCH = 2
local RISING = 3
local FALLING = 4

local s_Step = 0
local s_Body = nil
local s_Car = nil
local s_Spot = nil
local s_Rise = 0
local s_Speed = 0
local s_Clock = 0
local s_At = 0
local s_Soft = 0

local function Hash(entity)
    return entity and Safe.Call(function() return entity:GetEntityID().hash end)
end

local function Important(vehicle)
    local _, tags = Records.LowerTags(Safe.Call(function() return vehicle:GetRecord() end))
    return tags["important"] == true
end

local function Racing()
    return Safe.Call(function() return Game.GetRacingSystem():IsRaceInProgress() end) == true
end

local function Submerged(vehicle)
    return Safe.Call(function() return vehicle:GetVehiclePS():GetIsSubmerged() end) == true
end

function Ejector.Busy()
    return s_Step > 0
end

function Ejector.Refusal(player, vehicle)
    if Vehicle.StoryRide(player) or Player.SceneLocks(player) or Vehicle.SceneCar(vehicle) then return STORY end
    for _, tag in ipairs(COMBAT_TAGS) do
        if Player.HasTag(player, tag) then return STORY end
    end
    if vehicle:IsFlippedOver() and Important(vehicle) then return STORY end
    if Racing() then return "notify.vehicles.eject.race" end
    if not Player.IsDriver(player) then return "notify.vehicles.eject.driver" end
    if not Player.AtTheWheel(player) then return "notify.vehicles.eject.seat" end
    if vehicle:IsAutoDriveModeEnabled() then return "notify.vehicles.eject.autodrive" end
    if World.Frozen() then return "notify.vehicles.eject.paused" end
    if Submerged(vehicle) then return "notify.vehicles.eject.water" end
    return nil
end

local function Room(seat, lift, rise)
    local hit = World.Ray({ x = seat.x, y = seat.y, z = seat.z + RAY_START }, { x = seat.x, y = seat.y, z = seat.z + lift + rise + HEADROOM })
    if not hit then return rise end

    local room = hit.position.z - seat.z
    if room < lift + MIN_ROOM then return nil end
    return math.min(rise, room - lift - HEADROOM)
end

local function Unmount(player)
    local facility = Game.GetMountingFacility()
    local data = MountEventData.new()
    data.isInstant = true
    data.removePitchRollRotationOnDismount = true
    local request = UnmountingRequest.new()
    request.lowLevelMountingInfo = facility:GetMountingInfoSingleWithObjects(player)
    request.mountData = data
    facility:Unmount(request)
end

local function Done()
    s_Step = 0
    s_Body = nil
    s_Car = nil
end

function Ejector.Eject(player, vehicle)
    local why = Ejector.Refusal(player, vehicle)
    if why then return Notify.Warning(L(why)) end

    local seat = player:GetWorldPosition()
    local lift = Vehicle.Kind(vehicle) == "tank" and TANK_LIFT or LIFT
    local height = math.max(MIN_HEIGHT, math.min(MAX_HEIGHT, tonumber(Ejector.Height) or MIN_HEIGHT))
    local rise = Room(seat, lift, height)
    if not rise then return Notify.Warning(L("notify.vehicles.eject.room")) end

    Landing.Hold(OWNER, true)
    s_Soft = SOFT_LANDING
    Unmount(player)
    s_Spot = { x = seat.x, y = seat.y, z = seat.z + lift }
    s_Rise = rise
    s_Speed = math.sqrt(JUMP * rise)
    s_Car = vehicle:GetEntityID()
    s_Body = Hash(player)
    s_At = s_Clock
    s_Step = OUT
end

local function MoveTo(player, spot, yaw)
    -- noclip puts V back on its own spot every frame, it has to hear about this move or it drags V back into the seat
    Teleport.Moved(player, spot)
    Game.GetTeleportationFacility():Teleport(player, Vector4.new(spot.x, spot.y, spot.z, 1), EulerAngles.new(0, 0, yaw))
end

local function StepOut(player)
    local gone = not Player.InVehicle(player) and Player.PsmInt(player, "Vehicle") == 0
    if not gone then
        if s_Clock - s_At > OUT_WAIT then
            Notify.Warning(L("notify.vehicles.eject.kept"))
            Done()
        end
        return
    end

    local yaw = player:GetWorldYaw()
    local car = s_Car and Safe.Call(Game.FindEntityByID, s_Car)
    if car then
        yaw = car:GetWorldYaw()
        if not car:IsInAir() then car:ForceBrakesUntilStoppedOrFor(BRAKE_TIME) end
    end
    Restrictions.Add(OWNER, player, PROTECTION)

    -- V used to get teleported up in the same frame as the unmount, still in the seat, and the car went up with V and hung in the air
    -- so nothing moves V until the game has V out of the seat, and nothing here moves the car
    if NoClip.Enabled then
        MoveTo(player, { x = s_Spot.x, y = s_Spot.y, z = s_Spot.z + s_Rise }, yaw)
        Done()
        return
    end
    MoveTo(player, s_Spot, yaw)
    s_Step = LAUNCH
    s_At = s_Clock
end

local function StepLaunch(player)
    local at = player:GetWorldPosition()
    local away = math.sqrt((at.x - s_Spot.x) ^ 2 + (at.y - s_Spot.y) ^ 2 + (at.z - s_Spot.z) ^ 2)
    -- the game's own exit can still drop V at the door after our move, so check and put V back over the seat
    if away > DRIFT then
        if s_Clock - s_At > LAUNCH_WAIT then
            Notify.Warning(L("notify.vehicles.eject.failed"))
            Done()
            return
        end
        MoveTo(player, s_Spot, player:GetWorldYaw())
        return
    end

    local drift = player:GetVelocity()
    -- the game's own jump pads use this event, the value is a change in speed so v = sqrt(2 * 16 * height) with the player's gravity of 16
    local push = PSMImpulse.new()
    push.id = CName.new("impulse")
    push.impulse = Vector4.new(-drift.x, -drift.y, s_Speed - drift.z, 0)
    player:QueueEvent(push)
    s_Step = RISING
    s_At = s_Clock
end

local function StepUp(player)
    local speed = player:GetVelocity()
    local since = s_Clock - s_At
    if s_Step == RISING and since >= CHECK_AT then
        s_Step = FALLING
        if speed.z < s_Speed * IGNORED then
            local at = player:GetWorldPosition()
            MoveTo(player, { x = at.x, y = at.y, z = s_Spot.z + s_Rise }, player:GetWorldYaw())
            Done()
            return
        end
    end
    if (s_Step == FALLING and speed.z < 0) or since > GIVE_UP then Done() end
end

local function Soften(delta)
    if s_Soft <= 0 then return end
    s_Soft = s_Soft - delta
    if s_Soft > 0 then return end

    Landing.Hold(OWNER, false)
    Restrictions.Clear(OWNER)
end

function Ejector.Update(player, delta)
    if s_Step == 0 and s_Soft <= 0 then return end
    if World.Frozen() then return end

    s_Clock = s_Clock + delta
    Soften(delta)
    if s_Step == 0 then return end
    if not player or Hash(player) ~= s_Body then return Done() end

    if s_Step == OUT then
        StepOut(player)
    elseif s_Step == LAUNCH then
        StepLaunch(player)
    else
        StepUp(player)
    end
end

function Ejector.Reset()
    Done()
    s_Soft = 0
    Landing.Hold(OWNER, false)
    Restrictions.Clear(OWNER)
end

Ejector.Shutdown = Ejector.Reset

return Ejector
