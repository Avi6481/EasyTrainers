local Safe = require("Core/Safe")
local Vehicle = require("Utils/Vehicle")
local World = require("Utils/World")
local Context = require("Features/Misc/Overlays/Context")
local Format = require("Features/Misc/Overlays/Format")

local ReadMoving = {}

local MPH_PER_MS = 2.23694
local TRAVEL_STEP = 30
local TRAVEL_GAP = 1
local MOTION_GAP = 0.5
local MOTION_STEP = 60
local MOTION_SMOOTH = 0.25
local HEIGHT_LIFT = 0.5
local HEIGHT_REACH = 500
local WALKING = 1
local WALK_SPEED = 0.5

local s_State = {}

local function Clear()
    s_State = { Travelled = 0, TravelAt = nil, TravelSpot = nil, Top = 0, MotionAt = nil, MotionSpot = nil, Motion = 0 }
end

Clear()

function ReadMoving.Clear()
    Clear()
end

local function Copy(vector)
    return { x = vector.x, y = vector.y, z = vector.z }
end

local function Distance(a, b)
    return math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2 + (a.z - b.z) ^ 2)
end

local function Velocity()
    local vehicle = Context.Vehicle()
    if vehicle then return Safe.Call(function() return vehicle:GetLinearVelocity() end) end
    local player = Context.Player()
    return Safe.Call(function() return player:GetVelocity() end)
end

function ReadMoving.StepTravel(now)
    local here = Context.Position()
    if not here then return end
    local state = s_State
    if state.TravelAt and now - state.TravelAt > 0 and now - state.TravelAt < TRAVEL_GAP then
        local moved = Distance(here, state.TravelSpot)
        if moved < TRAVEL_STEP then state.Travelled = state.Travelled + moved end
    end
    state.TravelAt = now
    state.TravelSpot = Copy(here)
end

function ReadMoving.StepMotion(now)
    local vehicle = Context.Vehicle()
    local here = vehicle and Safe.Call(function() return vehicle:GetWorldPosition() end) or Context.Position()
    if not here then return end
    local state = s_State
    local gap = state.MotionAt and (now - state.MotionAt) or 0
    if gap > 0 and gap < MOTION_GAP then
        local moved = Distance(here, state.MotionSpot)
        local speed = moved < MOTION_STEP and (moved / gap) or 0
        state.Motion = state.Motion + ((speed - state.Motion) * MOTION_SMOOTH)
    elseif gap >= MOTION_GAP then
        state.Motion = 0
    end
    state.MotionAt = now
    state.MotionSpot = Copy(here)
end

function ReadMoving.SpeedNow()
    local vehicle = Context.Vehicle()
    if vehicle then
        local mph = Vehicle.SpeedMph(vehicle)
        -- fly teleports the car every frame and a teleport zeroes its speed, so the car's own speed reads about 0 while flying
        if mph < 1 and s_State.Motion > 0.5 then return s_State.Motion * MPH_PER_MS end
        return mph
    end
    local velocity = Velocity()
    if not velocity then return 0 end
    return math.sqrt((velocity.x ^ 2) + (velocity.y ^ 2) + (velocity.z ^ 2)) * MPH_PER_MS
end

local function Height()
    local here = Context.Position()
    if not here then return nil end
    local hit = World.Ray({ x = here.x, y = here.y, z = here.z + HEIGHT_LIFT }, { x = here.x, y = here.y, z = here.z - HEIGHT_REACH })
    if not hit then return nil end
    return math.max(0, here.z - hit.position.z)
end

local function Move()
    if Context.Vehicle() then return Format.Word("invehicle") end
    -- swimming never shows up in LocomotionDetailed, it only lives in the Swimming value
    local swim = Context.Psm("Swimming")
    if swim == 1 then return Format.Word("swimming") end
    if swim == 2 then return Format.Word("diving") end

    local state = Context.Psm("LocomotionDetailed")
    if state == WALKING then
        local velocity = Velocity()
        if velocity and math.sqrt((velocity.x ^ 2) + (velocity.y ^ 2) + (velocity.z ^ 2)) > WALK_SPEED then
            return Format.Word("walking")
        end
    end
    return Format.Pick("misc.overlays.text.movestates", state)
end

ReadMoving.Lines = {
    speed = function() return Vehicle.SpeedText(ReadMoving.SpeedNow()) end,
    topspeed = function()
        s_State.Top = math.max(s_State.Top, ReadMoving.SpeedNow())
        return Vehicle.SpeedText(s_State.Top)
    end,
    travelled = function() return Format.Metres(s_State.Travelled) end,
    move = Move,
    height = function()
        local height = Height()
        if not height then return "-" end
        return string.format("%.1f m", height)
    end,
    climb = function()
        local velocity = Velocity()
        if not velocity then return "-" end
        local speed = velocity.z
        if math.abs(speed) < 0.05 then return "0.0 m/s" end
        if speed > 0 then return string.format("+%.1f m/s", speed) end
        return string.format("%.1f m/s", speed)
    end
}

return ReadMoving
