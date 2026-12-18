local Group = require("Core/Group")
local Logger = require("Core/Logger")
local Safe = require("Core/Safe")
local Impulse = require("Utils/Impulse")
local Notify = require("Utils/Notify")
local Player = require("Utils/Player")
local Teleport = require("Utils/Teleport")
local Vehicle = require("Utils/Vehicle")
local World = require("Utils/World")
local FlyMath = require("Features/Vehicles/Fly/FlyMath")
local FlyState = require("Features/Vehicles/Fly/FlyState")
local FlyPose = require("Features/Vehicles/Fly/FlyPose")
local FlySteer = require("Features/Vehicles/Fly/FlySteer")
local FlyWalls = require("Features/Vehicles/Fly/FlyWalls")
local FlyLand = require("Features/Vehicles/Fly/FlyLand")
local FlyInput = require("Features/Vehicles/Fly/FlyInput")
local FlyHud = require("Features/Vehicles/Fly/FlyHud")

local Fly = {
    Enabled = false,
    TopSpeed = 250,
    Boost = 2,
    Agility = 1,
    AutoLevel = true,
    Hud = true,
    Guide = true,
    GuideScale = 100,
    GuideSide = "Right",
    Binds = FlyInput.Fill({})
}

Fly.Ranges = {
    TopSpeed = { Stock = 250, Min = 80, Max = 500, Step = 10 },
    Boost = { Stock = 2, Min = 1, Max = 4, Step = 0.25 },
    Agility = { Stock = 1, Min = 0.25, Max = 3, Step = 0.05 },
    GuideScale = { Stock = 100, Min = 50, Max = 150, Step = 5 }
}

Fly.Sides = { "Right", "Left" }
Fly.Actions = FlyInput.Actions

local MAX_DELTA = 0.1
local MAX_STEP = 0.05
local TRY_EVERY = 0.5
local TRY_BACK = 2
local CHECK_EVERY = 0.25
local CHECK_BACK = 1
local START_LIFT = 0.5
local FOLLOW_GAP = 3
local FOLLOW_PER_SPEED = 0.12
local FOLLOW_FAR = 40
local LOST_LIMIT = 0.7
local JUMP_WAIT = 0.35
local WATCH_TIME = 0.25
local PSM_DEFAULT = 0
local PSM_TRANSITION = 4
local SEAT_SCENE = 1
local HOLD_SCENE = 2
local SCENE_TAGS = { "VehicleScene", "VehicleNoInteraction", "VehicleFPP" }

local s_Flight = FlyState.New()
local s_Clock = Group.Clock(MAX_DELTA)
local s_Watch = Group.Watch(WATCH_TIME)
local s_Was = false
local s_Tell = false
local s_Failed = false

local function Hash(object)
    return object and Safe.Call(function() return object:GetEntityID().hash end)
end

local function Asks(vehicle, method)
    return Safe.Call(function() return vehicle[method](vehicle) end)
end

function Fly.Busy()
    return s_Flight.State ~= FlyState.Idle
end

function Fly.Speed()
    return s_Flight.Speed
end

function Fly.Watch()
    s_Watch:Touch()
end

function Fly.Fill()
    Fly.Binds = FlyInput.Fill(Fly.Binds)
end

function Fly.ApplyControls()
    Fly.Fill()
    FlyInput.Apply(Fly.Binds)
end

function Fly.ResetControls()
    Fly.Binds = {}
    Fly.ApplyControls()
end

function Fly.Keeps(definition, codes, keyboard)
    if not Fly.Busy() or not definition or not codes then return false end
    if definition.Target == Fly and definition.Field == "Enabled" then return false end
    return FlyInput.Uses(Fly.Binds, codes, keyboard)
end

local function SceneOn(player, most)
    if Player.SceneTier(player) > most then return true end
    for _, tag in ipairs(SCENE_TAGS) do
        if Player.HasTag(player, tag) then return true end
    end
    return false
end

local function GameDriven(vehicle)
    return Asks(vehicle, "IsInQuestOrScenePhysicsState") ~= false or Asks(vehicle, "IsInTrafficPhysicsState") ~= false
end

local function Refusal(player, vehicle)
    if not vehicle then return "notify.vehicles.fly.seat" end
    if Vehicle.IsAV(vehicle) then return "notify.vehicles.fly.cantfly" end
    if not Player.IsDriver(player) then return "notify.vehicles.fly.seat" end
    if not Vehicle.IsWheeled(vehicle) then return "notify.vehicles.fly.cantfly" end
    if Asks(vehicle, "IsDestroyed") then return "notify.vehicles.fly.wrecked" end
    if Asks(vehicle, "IsAutoDriveModeEnabled") then return "notify.vehicles.fly.autodrive" end
    if Vehicle.DrivingBlocked(player) or Vehicle.SceneHoldsCar(player) or SceneOn(player, SEAT_SCENE) or GameDriven(vehicle) then
        return "notify.vehicles.fly.held"
    end
    return nil
end

local function Finish()
    local flight = s_Flight
    local was = flight.State ~= FlyState.Idle
    local hash = flight.VehicleHash
    flight.State = FlyState.Idle
    flight.Speed = 0
    flight.VehicleHash = nil
    flight.PlayerHash = nil
    flight.Pad = FlyState.Pad()
    FlyInput.End(hash)
    if was then Logger.Log("Fly vehicle off") end
end

local function Stop(key)
    Finish()
    Fly.Enabled = false
    s_Was = false
    Notify.Error(L(key))
end

local function Arrive(flight, spot)
    flight.At = FlyMath.Mad(FlyMath.Mad(spot, flight.Front, flight.Shift), flight.Up, flight.Rise)
    flight.Move = FlyMath.New()
    flight.Speed = 0
    flight.Lift = START_LIFT
    flight.Touching = false
    flight.Stuck = 0
    flight.Pressed = 0
    flight.Lost = 0
end

local function Begin(player, vehicle)
    local flight = s_Flight
    flight.VehicleHash = Hash(vehicle)
    flight.PlayerHash = Hash(player)
    flight.Mass = Impulse.Mass(vehicle)
    FlyPose.ReadSigns(flight)
    FlyPose.ReadPose(flight, vehicle)

    local inAir = Asks(vehicle, "IsInAir") == true
    FlyWalls.Measure(flight, vehicle, inAir)

    local position = FlyMath.Copy(vehicle:GetWorldPosition())
    local velocity = vehicle:GetLinearVelocity()
    flight.At = FlyMath.Mad(FlyMath.Mad(position, flight.Front, flight.Shift), flight.Up, flight.Rise)
    flight.Move = { x = velocity.x, y = velocity.y, z = velocity.z }
    flight.Speed = math.max(0, FlyMath.Dot(flight.Move, flight.Front))
    flight.PitchRate, flight.RollRate, flight.YawRate = 0, 0, 0
    flight.Lift = inAir and 0 or START_LIFT
    flight.Put = position
    flight.Jump = 0
    flight.Lost = 0
    flight.Pressed = 0
    flight.Touching = false
    flight.Stuck = 0
    flight.CheckAt = 0
    flight.HeightAt = 0
    flight.Height = 0
    flight.Water = false
    flight.Pad = FlyState.Pad()
    FlyWalls.TestBox(flight, not inAir)

    FlyInput.Begin(player, vehicle, Fly.Binds)
    flight.State = FlyState.Flying
    Logger.Log("Fly vehicle on")
end

local function TryBegin(player, vehicle)
    local seat = Player.PsmInt(player, "Vehicle")
    if seat == PSM_TRANSITION or (seat == PSM_DEFAULT and vehicle) then return end

    local why = Refusal(player, vehicle)
    if why then
        if s_Tell then
            s_Tell = false
            Notify.Warning(L(why))
        end
        return
    end

    s_Tell = false
    Begin(player, vehicle)
end

local function Holds(flight, player, vehicle, now)
    if not vehicle or Hash(vehicle) ~= flight.VehicleHash or Hash(player) ~= flight.PlayerHash then return false end
    if now < flight.CheckAt and now > flight.CheckAt - CHECK_BACK then return true end

    flight.CheckAt = now + CHECK_EVERY
    if Asks(vehicle, "IsDestroyed") ~= false or not Player.IsDriver(player) or SceneOn(player, HOLD_SCENE) then return false end
    FlyInput.Keep()
    return true
end

local function Follow(flight, vehicle, delta)
    if flight.Jump > 0 then
        flight.Jump = flight.Jump - delta
        return
    end

    local position = FlyMath.Copy(vehicle:GetWorldPosition())
    local gap = FlyMath.Distance(position, flight.Put)
    if gap < FOLLOW_GAP + FlyMath.Length(flight.Move) * FOLLOW_PER_SPEED then
        flight.Lost = math.max(0, flight.Lost - delta)
        return
    end

    flight.Lost = flight.Lost + delta
    if gap < FOLLOW_FAR then return end

    local lost = flight.Lost
    FlyPose.ReadPose(flight, vehicle)
    Arrive(flight, position)
    flight.Lost = lost
    FlyWalls.TestBox(flight, false)
end

local function Place(flight, vehicle)
    local spot = flight.Final
    if flight.State ~= FlyState.Settling then
        FlyPose.Aim(flight)
        spot = FlyMath.Mad(FlyMath.Mad(flight.At, flight.Front, -flight.Shift), flight.Up, -flight.Rise)
    end
    flight.Put = spot
    -- a car in the air only takes about 6500 of push a second, so flying moves it with a teleport every frame instead of forces
    Game.GetTeleportationFacility():Teleport(vehicle, FlyMath.Point(spot), FlyPose.Angles(flight, flight.Pitch, flight.Roll, flight.Yaw))
end

local function Advance(flight, vehicle, delta, step, now)
    Follow(flight, vehicle, delta)
    if flight.Lost > LOST_LIMIT then
        Stop("notify.vehicles.fly.gaveup")
        return
    end

    local pitch, roll, yaw = flight.Pitch, flight.Roll, flight.Yaw
    if flight.State == FlyState.Flying then
        FlyInput.Read(flight.Pad, Fly.Binds)
        FlySteer.Steer(flight, flight.Pad, step, Fly)
    else
        FlyLand.Sink(flight, step)
    end

    if flight.State == FlyState.Idle then
        Finish()
        return
    end

    if flight.State ~= FlyState.Settling then FlyWalls.Travel(flight, step, pitch, roll, yaw) end
    Place(flight, vehicle)
    if Fly.Hud or Fly.Guide then FlyWalls.ReadHeight(flight, now) end
end

local function Step(player, delta, now)
    local flight = s_Flight
    if flight.State == FlyState.Idle and not Fly.Enabled then return end

    local vehicle = Player.Vehicle(player)
    if flight.State ~= FlyState.Idle and not Holds(flight, player, vehicle, now) then Finish() end

    if flight.State == FlyState.Idle then
        if Fly.Enabled and (now >= flight.TryAt or now < flight.TryAt - TRY_BACK) then
            flight.TryAt = now + TRY_EVERY
            TryBegin(player, vehicle)
        end
        return
    end

    if World.Frozen() then return end
    if flight.State == FlyState.Flying and not Fly.Enabled then FlyLand.Begin(flight) end
    if flight.State == FlyState.Landing and Fly.Enabled then flight.State = FlyState.Flying end

    local step = math.min(delta * World.Pace(), MAX_STEP)
    if step <= 0 then return end

    if flight.State == FlyState.Settling then
        if FlyLand.Settle(flight, vehicle, step) then Finish() end
        return
    end

    Advance(flight, vehicle, delta, step, now)
end

local function Notice()
    if Fly.Enabled == s_Was then return end
    s_Was = Fly.Enabled
    s_Tell = Fly.Enabled
    s_Flight.TryAt = 0
end

local function Surface()
    if not s_Flight.Water then return end
    s_Flight.Water = false
    Fly.Enabled = true
    s_Was = true
    Notify.Warning(L("notify.vehicles.fly.water"))
end

function Fly.Update(player)
    local now = os.clock()
    local delta = s_Clock:Tick(now)
    Notice()

    local ok, err = pcall(Step, player, delta, now)
    if not ok then
        if not s_Failed then
            s_Failed = true
            Logger.Log("Fly vehicle failed: " .. tostring(err))
        end
        Stop("notify.vehicles.fly.gaveup")
    end

    Surface()
    FlyHud.Step(s_Flight, Fly, delta, now, s_Watch:Active(now))
end

function Fly.MoveTo(spot, yaw)
    local flight = s_Flight
    if flight.State ~= FlyState.Flying and flight.State ~= FlyState.Landing then return false end

    flight.Pitch, flight.Roll, flight.Yaw = 0, 0, yaw
    FlyPose.Aim(flight)
    Arrive(flight, spot)
    flight.FallFor = 0
    flight.Jump = JUMP_WAIT
    FlyWalls.TestBox(flight, false)
    return true
end

local function Diverted(_, vehicle, spot, yaw)
    if Hash(vehicle) ~= s_Flight.VehicleHash then return false end
    return Fly.MoveTo(spot, yaw)
end

function Fly.Draw()
    FlyHud.Draw(Fly)
end

function Fly.Initialize()
    Fly.Fill()
    Teleport.Divert(Diverted)
end

function Fly.Reset()
    Finish()
    Fly.Enabled = false
    s_Was = false
    s_Tell = false
    s_Flight = FlyState.New()
    s_Clock:Reset()
    FlyHud.Reset()
end

function Fly.Shutdown()
    Finish()
    Teleport.Divert(nil)
    FlyHud.Reset()
end

return Fly
