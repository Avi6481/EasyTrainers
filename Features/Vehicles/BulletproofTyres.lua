local Logger = require("Core/Logger")
local Safe = require("Core/Safe")
local Player = require("Utils/Player")
local Vehicle = require("Utils/Vehicle")

local BulletproofTyres = {
    Enabled = false
}

local POLL = 0.25
local GIVE_UP = 20
local MAX_TRIES = 8
local MIN_SPEED = 5
local MATCH = 0.01

local s_Car = nil
local s_Fights = 0
local s_Quit = false
local s_Soon = false
local s_Next = 0

local function Hash(entity)
    return entity and Safe.Call(function() return entity:GetEntityID().hash end)
end

local function Flat(vehicle)
    return Safe.Call(function() return vehicle:GetFlatTireIndex() end) or -1
end

local function Keeps(player, vehicle)
    if not player or not vehicle or Player.IsReplacer(player) or vehicle:IsDestroyed() then return false end
    return not vehicle:IsInQuestOrScenePhysicsState() and not Vehicle.StoryRide(player)
end

local function Fix(vehicle)
    if not Vehicle.IsWheeled(vehicle) then return 0 end
    local flat = Flat(vehicle)
    local fixed, tries = 0, 0
    while flat >= 0 and tries < MAX_TRIES do
        vehicle:ToggleBrokenTire(flat, false)
        tries = tries + 1
        local next = Flat(vehicle)
        if next == flat then
            flat = -1
        else
            fixed = fixed + 1
            flat = next
        end
    end
    return fixed
end

local function TirePop(bike, impact, normal)
    local data = Vehicle.Data(bike)
    local force = data and Safe.Call(function() return data:KnockOffForce() end)
    if type(force) ~= "number" then return false end

    local velocity = bike:GetLinearVelocity()
    local speed = math.sqrt(velocity.x * velocity.x + velocity.y * velocity.y + velocity.z * velocity.z)
    if speed <= MIN_SPEED then return false end

    -- crashing into a car comes through here too, only the tyre pop sends exactly these numbers
    local dx, dy, dz = normal.x - velocity.x / speed, normal.y - velocity.y / speed, normal.z - velocity.z / speed
    return math.abs(impact - (math.min(speed, force) + 1)) < MATCH and math.sqrt(dx * dx + dy * dy + dz * dz) < MATCH
end

local function KeepsRider(component, impact, normal)
    if not BulletproofTyres.Enabled then return false end
    local bike = component:GetVehicle()
    if not bike or Vehicle.Kind(bike) ~= "bike" then return false end

    local player = Game.GetPlayer()
    local hash = Hash(bike)
    if not hash or Hash(Vehicle.Mounted(player)) ~= hash or (s_Quit and hash == s_Car) then return false end
    if not Keeps(player, bike) or not TirePop(bike, impact, normal) then return false end

    Fix(bike)
    return Flat(bike) < 0
end

local function KnockOff(component, impact, normal, wrapped)
    local ok, keep = pcall(KeepsRider, component, impact, normal)
    if ok and keep then return end
    wrapped(impact, normal)
end

local function Popped(component, evt)
    if not BulletproofTyres.Enabled or not s_Car or not evt or not evt.toggle then return end
    if Hash(component:GetVehicle()) == s_Car then s_Soon = true end
end

function BulletproofTyres.Initialize()
    ObserveAfter("VehicleComponent", "OnToggleBrokenTireEvent", function(component, evt) pcall(Popped, component, evt) end)
    -- a popped front tyre throws V off the bike right away, the 0.25 s check is too late for that
    Override("VehicleComponent", "HandleBikeCollisionReaction", KnockOff)
end

function BulletproofTyres.Reset()
    s_Car = nil
    s_Fights = 0
    s_Quit = false
    s_Soon = false
    s_Next = 0
end

function BulletproofTyres.Update(player, vehicle, now)
    if not BulletproofTyres.Enabled or not vehicle then
        s_Soon = false
        return
    end

    local hash = Hash(vehicle)
    if hash ~= s_Car then
        s_Car = hash
        s_Fights = 0
        s_Quit = false
    end
    if not s_Soon and now < s_Next then return end
    if s_Quit or not Keeps(player, vehicle) then
        s_Soon = false
        s_Next = now + POLL
        return
    end
    if s_Soon then
        s_Soon = false
        Fix(vehicle)
        if now < s_Next then return end
    end

    s_Next = now + POLL
    if Flat(vehicle) < 0 then
        s_Fights = 0
        return
    end
    s_Fights = s_Fights + 1
    -- if the game pops the tyre again on every tick (or the fix does nothing) we'd fight it forever, so give up on this car after 5 s
    if s_Fights > GIVE_UP then
        s_Quit = true
        Logger.Log("Bulletproof tyres: still flat after 5 s of fixing, stopped for this vehicle")
        return
    end
    Fix(vehicle)
end

return BulletproofTyres
