local Impulse = require("Utils/Impulse")
local Vehicle = require("Utils/Vehicle")

local Steady = {}

local HISTORY = 6
local MIN_FRAME = 0.001
local LEVEL = 0.5
local LEAD_FRAMES = 1.5
local FRAME = 0.016667
local SPIN_GAIN = 5
local SPIN_LIMIT = 1.6
local EASE = 9
local MIN_TURN = 0.0001
local HOP_TAKEOFF = 0.5
local HOP_LIMIT = 6
local BIKE_HOP = 0.6
local AIR_HOP = 1

local ZERO = { x = 0, y = 0, z = 0 }
local SKY = { x = 0, y = 0, z = 1 }

local s_Seen = false
local s_Right = nil
local s_Front = nil
local s_Up = nil
local s_Sent = {}
local s_Stage = 0
local s_HopAt = 0
local s_AirHop = false

local function Copy(vector)
    return { x = vector.x, y = vector.y, z = vector.z }
end

local function Dot(a, b)
    return a.x * b.x + a.y * b.y + a.z * b.z
end

local function Cross(a, b)
    return { x = a.y * b.z - a.z * b.y, y = a.z * b.x - a.x * b.z, z = a.x * b.y - a.y * b.x }
end

local function Add(a, b)
    return { x = a.x + b.x, y = a.y + b.y, z = a.z + b.z }
end

local function Scale(a, scale)
    return { x = a.x * scale, y = a.y * scale, z = a.z * scale }
end

local function Length(a)
    return math.sqrt(Dot(a, a))
end

local function OnTheWay(frames)
    local total = ZERO
    local count = #s_Sent
    for index = 0, count - 1 do
        local weight = math.max(0, math.min(1, frames - index))
        total = Add(total, Scale(s_Sent[count - index], weight))
    end
    return total
end

function Steady.Clear()
    s_Seen = false
    s_Sent = {}
end

function Steady.Reset()
    Steady.Clear()
    s_Stage = 0
    s_AirHop = false
end

function Steady.Hopped(now, flying)
    Steady.Clear()
    s_Stage = 1
    s_HopAt = now
    s_AirHop = flying == true
end

function Steady.AirHop(now)
    return s_AirHop and now - s_HopAt < AIR_HOP
end

local function Step(vehicle, mass, upright, push, delta)
    local right, front, up = Copy(vehicle:GetWorldRight()), Copy(vehicle:GetWorldForward()), Copy(vehicle:GetWorldUp())
    local turn = ZERO
    if s_Seen and push and delta > MIN_FRAME and Dot(s_Up, up) > LEVEL then
        local moved = Add(Add(Cross(s_Right, right), Cross(s_Front, front)), Cross(s_Up, up))
        local spin = Add(Scale(moved, 0.5 / delta), OnTheWay(LEAD_FRAMES + FRAME / delta))
        spin = Add(spin, Scale(up, -Dot(spin, up)))
        local want = Scale(Cross(up, upright), SPIN_GAIN)
        local size = Length(want)
        if size > SPIN_LIMIT then want = Scale(want, SPIN_LIMIT / size) end
        turn = Scale(Add(want, Scale(spin, -1)), 1 - math.exp(-EASE * delta))
    end

    s_Right, s_Front, s_Up = right, front, up
    s_Seen = true
    table.insert(s_Sent, turn)
    if #s_Sent > HISTORY then table.remove(s_Sent, 1) end
    if Length(turn) > MIN_TURN then Impulse.Twist(vehicle, mass, turn) end
end

local function Stage(flying, bike, now)
    local since = now - s_HopAt
    if s_Stage == 1 and flying then s_Stage = 2 end
    if (s_Stage == 2 and not flying) or (s_Stage == 1 and since > HOP_TAKEOFF) then s_Stage = 0 end
    if s_Stage > 0 and (since > HOP_LIMIT or since < 0 or (bike and since > BIKE_HOP)) then s_Stage = 0 end
end

function Steady.Update(vehicle, mass, delta, now, boosting, bouncing)
    local flying = vehicle:IsInAir()
    local bike = Vehicle.Kind(vehicle) == "bike"
    Stage(flying, bike, now)

    if s_Stage > 0 or (boosting and not bike) then
        Step(vehicle, mass, flying and SKY or Copy(vehicle:GetWorldUp()), s_Stage > 0 or flying, delta)
        return
    end
    if bouncing and not (bike and flying) then
        Step(vehicle, mass, Copy(vehicle:GetWorldUp()), true, delta)
        return
    end
    Steady.Clear()
end

return Steady
