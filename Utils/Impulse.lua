local Safe = require("Core/Safe")

local Impulse = {}

local DEFAULT_MASS = 1500
local RAGDOLL_SOURCE = "EasyTrainer"
local PHYSICS_LEAD = 0.00833
local AIR_PUSH = 5500
local NO_LIMIT = 100000000
local GRAVITY = 9.81
local TWIST_ARM = 1000
local MIN_TORQUE = 0.01
local MIN_SIDE = 0.1
local BIKE_INERTIA = { x = 0.57, y = 0.11, z = 0.46 }
local CAR_INERTIA = { x = 2.0, y = 0.5, z = 2.2 }

local function IsA(object, class)
    return Safe.Call(function() return object:IsA(class) end) == true
end

local function Length(x, y, z)
    return math.sqrt(x * x + y * y + z * z)
end

local function Dot(a, b)
    return a.x * b.x + a.y * b.y + a.z * b.z
end

local function Cross(a, b)
    return { x = a.y * b.z - a.z * b.y, y = a.z * b.x - a.x * b.z, z = a.x * b.y - a.y * b.x }
end

local function DriveModel(vehicle)
    return Safe.Call(function()
        local record = vehicle:GetRecord()
        if IsA(vehicle, "vehicleBikeBaseObject") then return record:BikeDriveModelData() end
        if IsA(vehicle, "vehicleTankBaseObject") then return record:TankDriveModelData() end
        return record:VehDriveModelData()
    end)
end

function Impulse.Mass(vehicle)
    local mass = Safe.Call(function() return vehicle:GetTotalMass() end)
    if type(mass) == "number" and mass > 0 then return mass end
    return DEFAULT_MASS
end

function Impulse.PushAt(entity, position, x, y, z)
    local event = PhysicalImpulseEvent.new()
    event.worldImpulse = Vector3.new(x, y, z)
    event.worldPosition = Vector3.new(position.x, position.y, position.z)
    event.radius = 1
    entity:QueueEvent(event)
end

function Impulse.Push(entity, x, y, z)
    Impulse.PushAt(entity, entity:GetWorldPosition(), x, y, z)
end

function Impulse.Along(entity, direction, force)
    Impulse.Push(entity, direction.x * force, direction.y * force, direction.z * force)
end

local function QueueRagdoll(entity)
    entity:QueueEvent(CreateForceRagdollEvent(CName.new(RAGDOLL_SOURCE)))
end

function Impulse.Ragdoll(entity)
    return (pcall(QueueRagdoll, entity))
end

-- the game spins the car around the record's centre of mass, not its position, pushing at the position tipped the nose on nitro and hop
function Impulse.MassCentre(vehicle)
    local position = vehicle:GetWorldPosition()
    local model = DriveModel(vehicle)
    local offset = model and Safe.Call(function() return model:Center_of_mass_offset() end)
    if not offset then return { x = position.x, y = position.y, z = position.z } end

    local right, forward, up = vehicle:GetWorldRight(), vehicle:GetWorldForward(), vehicle:GetWorldUp()
    return {
        x = position.x + right.x * offset.x + forward.x * offset.y + up.x * offset.z,
        y = position.y + right.y * offset.x + forward.y * offset.y + up.y * offset.z,
        z = position.z + right.z * offset.x + forward.z * offset.y + up.z * offset.z
    }
end

function Impulse.Inertia(vehicle, mass)
    local model = DriveModel(vehicle)
    local inertia = model and Safe.Call(function() return model:MomentOfInertia() end)
    if inertia and inertia.x > 1 and inertia.y > 1 and inertia.z > 1 then
        return { x = inertia.x, y = inertia.y, z = inertia.z }
    end

    local scale = IsA(vehicle, "vehicleBikeBaseObject") and BIKE_INERTIA or CAR_INERTIA
    mass = mass or Impulse.Mass(vehicle)
    return { x = mass * scale.x, y = mass * scale.y, z = mass * scale.z }
end

-- the spot scripts read is up to 1/60 s behind the physics, so the push leads by 1/120 s of speed
function Impulse.PushCentre(vehicle, x, y, z)
    local centre = Impulse.MassCentre(vehicle)
    local velocity = Safe.Call(function() return vehicle:GetLinearVelocity() end)
    if velocity then
        centre.x = centre.x + velocity.x * PHYSICS_LEAD
        centre.y = centre.y + velocity.y * PHYSICS_LEAD
        centre.z = centre.z + velocity.z * PHYSICS_LEAD
    end
    Impulse.PushAt(vehicle, centre, x, y, z)
end

function Impulse.AirLimit(vehicle, delta)
    local flying = IsA(vehicle, "vehicleWheeledBaseObject") and Safe.Call(function() return vehicle:IsInAir() end) == true
    if flying then return AIR_PUSH * (delta or 1) end
    return NO_LIMIT
end

function Impulse.PushCar(vehicle, x, y, z, delta)
    local force = Length(x, y, z)
    if force <= 0 then return 0 end

    local limit = Impulse.AirLimit(vehicle, delta)
    if force > limit then
        local scale = limit / force
        x, y, z, force = x * scale, y * scale, z * scale, limit
    end
    Impulse.PushCentre(vehicle, x, y, z)
    return force
end

function Impulse.Gravity(vehicle)
    if IsA(vehicle, "vehicleBikeBaseObject") then return GRAVITY end
    local velocity = Safe.Call(function() return vehicle:GetLinearVelocity() end)
    local speed = velocity and Length(velocity.x, velocity.y, velocity.z) or 0
    return GRAVITY * (1.4 + 0.2 * math.max(0, math.min(1, (speed - 3) / 17)))
end

function Impulse.Twist(vehicle, mass, spin)
    local right, front, up = vehicle:GetWorldRight(), vehicle:GetWorldForward(), vehicle:GetWorldUp()
    local inertia = Impulse.Inertia(vehicle, mass)
    local r, f, u = Dot(spin, right) * inertia.x, Dot(spin, front) * inertia.y, Dot(spin, up) * inertia.z
    local torque = {
        x = right.x * r + front.x * f + up.x * u,
        y = right.y * r + front.y * f + up.y * u,
        z = right.z * r + front.z * f + up.z * u
    }
    local size = Length(torque.x, torque.y, torque.z)
    if size < MIN_TORQUE then return end

    local axis = { x = torque.x / size, y = torque.y / size, z = torque.z / size }
    local side = Cross(axis, front)
    if Length(side.x, side.y, side.z) < MIN_SIDE then side = Cross(axis, up) end
    local sideLength = Length(side.x, side.y, side.z)
    if sideLength <= 0 then return end
    side = { x = side.x / sideLength, y = side.y / sideLength, z = side.z / sideLength }

    -- a 1000 m lever turns the car with a tiny push, so turning eats almost none of the 6500 air push limit
    local centre = Impulse.MassCentre(vehicle)
    local push = Cross(axis, side)
    local amount = size / TWIST_ARM
    local at = { x = centre.x + side.x * TWIST_ARM, y = centre.y + side.y * TWIST_ARM, z = centre.z + side.z * TWIST_ARM }
    Impulse.PushAt(vehicle, at, push.x * amount, push.y * amount, push.z * amount)
end

return Impulse
