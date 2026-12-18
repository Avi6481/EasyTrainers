local Safe = require("Core/Safe")
local Math = require("Utils/Math")
local World = require("Utils/World")

local Field = {
    Sorts = { Body = 1, Car = 2, Item = 3, Dragged = 4 },
    Settings = nil,
    Player = nil,
    Live = false,
    Shown = false,
    At = nil,
    Muzzle = nil,
    AimedAt = 0,
    Repel = false,
    KickAt = 0,
    Burst = 0,
    Glow = 0.15,
    Clock = 0,
    Spin = 0,
    Taught = false,
    Things = {},
    Flyers = {},
    Rests = {}
}

local DISTANCE = { Min = 5, Max = 40, Stock = 12 }
local RANGE = { Min = 10, Max = 60, Stock = 25 }
local POWER = { Min = 10, Max = 60, Stock = 30 }
local CAR_RISE = 0.7

Field.CarRise = CAR_RISE
Field.GlowLow = 0.15

function Field.Distance()
    return Math.InRange(DISTANCE, Field.Settings and Field.Settings.Distance)
end

function Field.Range()
    return Math.InRange(RANGE, Field.Settings and Field.Settings.Range)
end

function Field.Power()
    return Math.InRange(POWER, Field.Settings and Field.Settings.Power)
end

function Field.Held(_)
    return false
end

function Field.Copy(v)
    return { x = v.x, y = v.y, z = v.z }
end

function Field.Add(a, b)
    return { x = a.x + b.x, y = a.y + b.y, z = a.z + b.z }
end

function Field.Sub(a, b)
    return { x = a.x - b.x, y = a.y - b.y, z = a.z - b.z }
end

function Field.Scale(v, k)
    return { x = v.x * k, y = v.y * k, z = v.z * k }
end

function Field.Along(from, way, length)
    return { x = from.x + way.x * length, y = from.y + way.y * length, z = from.z + way.z * length }
end

function Field.Length(v)
    return math.sqrt(v.x * v.x + v.y * v.y + v.z * v.z)
end

function Field.Flat(v)
    return math.sqrt(v.x * v.x + v.y * v.y)
end

function Field.Distance3(a, b)
    return math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2 + (a.z - b.z) ^ 2)
end

function Field.Dot(a, b)
    return a.x * b.x + a.y * b.y + a.z * b.z
end

function Field.Wrap180(angle)
    return Math.WrapYaw(angle)
end

function Field.WrapAngle(angle)
    return math.rad(Math.WrapYaw(math.deg(angle)))
end

function Field.Fract(x)
    return x - math.floor(x)
end

function Field.Smoothstep(p)
    local t = Math.Clamp(p, 0, 1)
    return t * t * (3 - 2 * t)
end

function Field.Key(object)
    return object and Safe.Call(function() return tostring(object:GetEntityID().hash) end)
end

function Field.Attached(object)
    return object ~= nil and Safe.Call(function() return object:IsAttached() end) == true
end

function Field.Quest(object)
    return Safe.Call(function() return object:IsQuest() end) ~= false
end

function Field.Position(object)
    return object and Safe.Call(function()
        local at = object:GetWorldPosition()
        return { x = at.x, y = at.y, z = at.z }
    end)
end

function Field.Yaw(object)
    return object and Safe.Call(function() return object:GetWorldYaw() end) or 0
end

function Field.Ragdolling(body)
    return Safe.Call(function() return body:IsRagdolling() end) == true
end

function Field.Place(object, middle, rise, yaw, pitch, roll)
    World.Place(object, { x = middle.x, y = middle.y, z = middle.z - rise }, yaw, pitch, roll)
end

function Field.Shove(body, at, push)
    Safe.Call(function()
        body:QueueEvent(CreateRagdollApplyImpulseEvent(Vector4.new(at.x, at.y, at.z, 1), Vector4.new(push.x, push.y, push.z, 0), 10000))
    end)
end

function Field.Count(sort)
    local count = 0
    for _, thing in ipairs(Field.Things) do
        if thing.Sort == sort then count = count + 1 end
    end
    return count
end

function Field.Tracks(key)
    for _, thing in ipairs(Field.Things) do
        if thing.Key == key then return true end
    end
    return false
end

function Field.FlyerAt(key)
    for index, flyer in ipairs(Field.Flyers) do
        if flyer.Key == key then return index end
    end
    return nil
end

function Field.Rest(key, untilAt)
    Field.Rests[key] = untilAt
end

function Field.Resting(key, now)
    local found = false
    for rested, untilAt in pairs(Field.Rests) do
        if untilAt < now then
            Field.Rests[rested] = nil
        elseif rested == key then
            found = true
        end
    end
    return found
end

function Field.Forget()
    Field.Player = nil
    Field.Live, Field.Shown, Field.Repel = false, false, false
    Field.At, Field.Muzzle = nil, nil
    Field.AimedAt, Field.KickAt, Field.Burst = 0, 0, 0
    Field.Glow = Field.GlowLow
    Field.Things, Field.Flyers, Field.Rests = {}, {}, {}
end

return Field
