local Safe = require("Core/Safe")
local GameText = require("Utils/GameText")
local Vehicle = require("Utils/Vehicle")
local Context = require("Features/Misc/Overlays/Context")
local Format = require("Features/Misc/Overlays/Format")
local ReadMoving = require("Features/Misc/Overlays/ReadMoving")

local ReadVehicle = {}

local LAUNCH_GAP = 0.5
local LAUNCH_LIMIT = 60
local LAUNCH_START = 1
local GOAL_MPH = 60
-- speed here is always the dashboard mph number and the game makes km/h from that, so 100 km/h is 62.137
local GOAL_KMH = 62.137
local AIR_GAP = 0.5
local AIR_JUMP = 60
local AIR_MIN = 0.45

local Launch = { Idle = 0, Armed = 1, Running = 2, Done = 3 }

local s_Launch = {}
local s_Air = {}

local function Hash(object)
    return object and Safe.Call(function() return object:GetEntityID().hash end)
end

local function ClearLaunch()
    s_Launch = { State = Launch.Idle, Tick = 0, Speed = 0, At = 0, Time = 0, Best = 0, Car = s_Launch.Car }
end

local function ClearStunts()
    s_Air = { Airborne = false, Tick = 0, Jumped = false, LastAir = 0, LastJump = 0, Flips = 0, Rolls = 0, BestAir = 0, BestJump = 0 }
end

ClearLaunch()
ClearStunts()

function ReadVehicle.Clear()
    s_Launch.Car = nil
    ClearLaunch()
    ClearStunts()
end

local function Clamp(value)
    return math.max(0, math.min(1, value))
end

function ReadVehicle.StepLaunch(now)
    local vehicle = Context.Vehicle()
    if not vehicle then
        s_Launch.State = Launch.Idle
        return
    end

    local car = Hash(vehicle)
    if car ~= s_Launch.Car then
        s_Launch.Car = car
        ClearLaunch()
    end

    local state = s_Launch
    local speed = ReadMoving.SpeedNow()
    local last, from = state.Speed, state.Tick
    local gap = now - from
    state.Speed = speed
    state.Tick = now
    if gap <= 0 or gap > LAUNCH_GAP then state.State = Launch.Idle end
    if speed < LAUNCH_START then
        state.State = Launch.Armed
        return
    end

    if state.State == Launch.Armed and speed > last then
        state.State = Launch.Running
        state.At = from + (gap * Clamp((LAUNCH_START - last) / (speed - last)))
    end
    if state.State ~= Launch.Running then return end

    local goal = Vehicle.GameUsesMph() and GOAL_MPH or GOAL_KMH
    if speed >= goal and speed > last then
        local crossed = from + (gap * Clamp((goal - last) / (speed - last)))
        state.Time = crossed - state.At
        state.State = Launch.Done
        if state.Best <= 0 or state.Time < state.Best then state.Best = state.Time end
        return
    end
    if now - state.At > LAUNCH_LIMIT then state.State = Launch.Done end
end

local function Normalize(angle)
    return ((angle + 180) % 360) - 180
end

local function Copy(vector)
    return Vector4.new(vector.x, vector.y, vector.z, vector.w or 0)
end

local function Turns(degrees)
    return math.floor((math.abs(degrees) + 45) / 360)
end

local function Score(now, here, flying)
    local air = s_Air
    local time = now - air.At
    if time < AIR_MIN then return end
    air.Jumped = true
    air.LastAir = time
    air.LastJump = math.sqrt(((here.x - air.From.x) ^ 2) + ((here.y - air.From.y) ^ 2))
    air.Flips = Turns(air.Flip)
    air.Rolls = Turns(air.Roll)
    if not flying then
        air.BestAir = math.max(air.BestAir, air.LastAir)
        air.BestJump = math.max(air.BestJump, air.LastJump)
    end
end

function ReadVehicle.StepStunts(now)
    local vehicle = Context.Vehicle()
    local air = s_Air
    if not vehicle then
        air.Airborne = false
        return
    end

    local here = vehicle:GetWorldPosition()
    local front = vehicle:GetWorldForward()
    local right = vehicle:GetWorldRight()
    local up = vehicle:GetWorldUp()
    local gap = now - air.Tick
    local flying = vehicle:IsInAir()
    if air.Airborne and (gap < 0 or gap > AIR_GAP or Vector4.Distance(here, air.Spot) > AIR_JUMP) then air.Airborne = false end

    if air.Airborne then
        air.Flip = air.Flip + Normalize(Vector4.GetAngleDegAroundAxis(air.Front, front, air.Right))
        air.Roll = air.Roll + Normalize(Vector4.GetAngleDegAroundAxis(air.Up, up, air.Front))
        Score(now, here, flying)
        air.Airborne = flying
    elseif flying then
        air.Airborne = true
        air.At = now
        air.From = Copy(here)
        air.Flip = 0
        air.Roll = 0
    end

    air.Tick = now
    air.Spot = Copy(here)
    air.Front = Copy(front)
    air.Right = Copy(right)
    air.Up = Copy(up)
end

local function Stunt(read)
    return function()
        if not s_Air.Jumped then return "-" end
        return read(s_Air)
    end
end

local function Best(last, best, format)
    local text = string.format(format, last)
    if best <= 0 then return text end
    return Format.Fill("misc.overlays.text.best", { value = text, best = string.format(format, best) })
end

local function Count(number, one, many)
    return Format.Fill(number == 1 and one or many, { count = number })
end

local function Mounted(read)
    return function()
        local vehicle = Context.Vehicle()
        if not vehicle then return "-" end
        return read(vehicle)
    end
end

local function CarInfo(vehicle)
    local record = vehicle:GetRecord()
    if not record then return "-" end

    local parts = {}
    local maker = Safe.Call(function() return record:Manufacturer():EnumName() end)
    if maker and maker ~= "" then table.insert(parts, maker) end

    local facts = Safe.Call(function() return record:VehicleUIData() end)
    if facts then
        local year = Safe.Call(function() return facts:ProductionYear() end) or ""
        if year ~= "" and not year:lower():find("lockey", 1, true) then table.insert(parts, year) end
        local power = Safe.Call(function() return facts:Horsepower() end) or 0
        if power >= 1 then table.insert(parts, Format.Comma(power) .. " hp") end
    end
    return table.concat(parts, ", ")
end

local function Board(vehicle, field)
    return Safe.Call(function()
        local board = vehicle:GetBlackboard()
        local id = GetAllBlackboardDefs().Vehicle[field]
        if field == "GearValue" then return board:GetInt(id) end
        return board:GetFloat(id)
    end)
end

local function Passengers(vehicle)
    local player = Context.Player()
    local aboard = Safe.Call(function()
        local _, count = VehicleComponent.GetNumberOfActivePassengers(player:GetGame(), vehicle:GetEntityID())
        return count
    end)
    if type(aboard) == "number" then return aboard end
    local riders = Vehicle.Riders(vehicle, player)
    return riders and #riders
end

ReadVehicle.Lines = {
    vehicle = function()
        local vehicle = Context.Vehicle()
        if not vehicle then return Format.Word("onfoot") end
        local record = Safe.Call(function() return vehicle:GetRecord() end)
        return GameText.RecordName(record, Format.Word("unknown"))
    end,
    carinfo = Mounted(CarInfo),
    carhealth = Mounted(function(vehicle)
        local left = Context.Pool("Health", true, vehicle)
        return Format.Round(left) .. "%", Format.Low(left)
    end),
    gear = Mounted(function(vehicle)
        local gear = Board(vehicle, "GearValue")
        if not gear then return "-" end
        if gear == 0 then return "R" end
        if gear < 0 then return "N" end
        return tostring(gear)
    end),
    rpm = Mounted(function(vehicle)
        local rpm = Board(vehicle, "RPMValue")
        if not rpm then return "-" end
        return Format.Comma(rpm)
    end),
    tires = Mounted(function(vehicle)
        local flat = Safe.Call(function() return vehicle:GetFlatTireIndex() end)
        if flat and flat ~= -1 then return Format.Word("flat"), Format.Tones.Warn end
        return Format.Word("fine")
    end),
    riders = Mounted(function(vehicle)
        local count = Passengers(vehicle)
        if not count then return "-" end
        return tostring(math.max(0, count - 1))
    end),
    launch = function()
        local label = Vehicle.GameUsesMph() and L("misc.overlays.text.launchmph") or L("misc.overlays.text.launchkmh")
        local state = s_Launch
        if state.State == Launch.Running then return string.format("%.1f s", Context.Now() - state.At), nil, label end
        if state.Best <= 0 then return "-", nil, label end
        return Format.Fill("misc.overlays.text.best", {
            value = string.format("%.2f s", state.Time),
            best = string.format("%.2f s", state.Best)
        }), nil, label
    end,
    airtime = Stunt(function(air) return Best(air.LastAir, air.BestAir, "%.1f s") end),
    jump = Stunt(function(air) return Best(air.LastJump, air.BestJump, "%.1f m") end),
    flips = Stunt(function(air)
        return Count(air.Flips, "misc.overlays.text.flip", "misc.overlays.text.flips") .. ", "
            .. Count(air.Rolls, "misc.overlays.text.roll", "misc.overlays.text.rolls")
    end),
    race = function()
        local racing = Safe.Call(function() return Game.GetRacingSystem():IsRaceInProgress() end)
        if not racing then return "-" end
        local board = Context.Board("UI_ActiveVehicleData")
        local field = Context.Def("UI_ActiveVehicleData", "PositionInRace")
        local place = board and field and Safe.Call(function() return board:GetInt(field) end) or 0
        if place <= 0 then return "-" end
        return tostring(place)
    end,
    autodrive = function()
        local board = Context.Board("UI_AutodriveData")
        if not board then return "-" end
        local on = Safe.Call(function() return board:GetBool(GetAllBlackboardDefs().UI_AutodriveData.AutoDriveEnabled) end)
        if not on then return "-" end
        local left = Safe.Call(function() return board:GetFloat(GetAllBlackboardDefs().UI_AutodriveData.DestinationRemainingLength) end) or 0
        if left <= 0 then return "-" end
        local time = Safe.Call(function() return board:GetFloat(GetAllBlackboardDefs().UI_AutodriveData.DestinationRemainingTime) end) or 0
        return Format.Metres(left) .. ", " .. Format.Short(time)
    end
}

return ReadVehicle
