local Group = require("Core/Group")
local Safe = require("Core/Safe")
local Impulse = require("Utils/Impulse")
local Landing = require("Utils/Landing")
local Notify = require("Utils/Notify")
local Player = require("Utils/Player")
local Teleport = require("Utils/Teleport")
local Vehicle = require("Utils/Vehicle")
local World = require("Utils/World")
local Catalog = require("Features/Vehicles/Catalog")
local Garage = require("Features/Vehicles/Garage")
local Spawner = require("Features/Vehicles/Spawner")
local Controls = require("Features/Vehicles/Controls")
local GodMode = require("Features/Vehicles/GodMode")
local Repair = require("Features/Vehicles/Repair")
local LostParts = require("Features/Vehicles/LostParts")
local Nitro = require("Features/Vehicles/Nitro")
local BunnyHop = require("Features/Vehicles/BunnyHop")
local Upright = require("Features/Vehicles/Upright")
local Lights = require("Features/Vehicles/Lights")
local TwinTone = require("Features/Vehicles/TwinTone")
local Preview = require("Features/Vehicles/Preview")
local InstantStop = require("Features/Vehicles/InstantStop")
local Paint = require("Features/Vehicles/Paint")
local Performance = require("Features/Vehicles/Performance")
local Speedometer = require("Features/Vehicles/Speedometer")
local Bounce = require("Features/Vehicles/Bounce")
local AutoFlip = require("Features/Vehicles/AutoFlip")
local StayOnBike = require("Features/Vehicles/StayOnBike")
local Steady = require("Features/Vehicles/Steady")
local Cruise = require("Features/Vehicles/Cruise")
local BulletproofTyres = require("Features/Vehicles/BulletproofTyres")
local Ejector = require("Features/Vehicles/Ejector")
local StripCar = require("Features/Vehicles/StripCar")
local CarControls = require("Features/Vehicles/CarControls")
local Fly = require("Features/Vehicles/Fly/Fly")

local Vehicles = {
    SpawnDistance = 7,
    MountOnSpawn = true,
    ReplacePrevious = true,
    AddToGarage = false,
    GarageFilter = "All"
}

Vehicles.Controls = Controls
Vehicles.GodMode = GodMode
Vehicles.Repair = Repair
Vehicles.Nitro = Nitro
Vehicles.BunnyHop = BunnyHop
Vehicles.Lights = Lights
Vehicles.Preview = Preview
Vehicles.InstantStop = InstantStop
Vehicles.Paint = Paint
Vehicles.Performance = Performance
Vehicles.Speedometer = Speedometer
Vehicles.Bounce = Bounce
Vehicles.AutoFlip = AutoFlip
Vehicles.StayOnBike = StayOnBike
Vehicles.Cruise = Cruise
Vehicles.Tyres = BulletproofTyres
Vehicles.Ejector = Ejector
Vehicles.CarControls = CarControls
Vehicles.Fly = Fly

local WATCH_TIME = 1
local GARAGE_INTERVAL = 1
local MAX_DELTA = 0.1

local Try = Safe.Tracker()

local s_Queue = Group.Queue("Vehicle action", Try)
local s_Watch = Group.Watch(WATCH_TIME)
local s_Clock = Group.Clock(MAX_DELTA)
local s_NextGarage = 0
local s_Flight = nil

function Vehicles.Watch()
    s_Watch:Touch()
end

function Vehicles.Flight(busy)
    s_Flight = busy
end

local function Flying()
    if not s_Flight then return false end
    local ok, busy = pcall(s_Flight)
    return ok and busy == true
end

local function Grounded()
    if not Flying() then return true end
    Notify.Warning(L("notify.vehicles.fly.off"))
    return false
end

local function Mounted(action)
    s_Queue:Add(function(player)
        local vehicle = Vehicle.Mounted(player)
        if not vehicle then return Notify.Warning(L("vehicles.mounted.none")) end
        action(player, vehicle)
    end)
end

Vehicles.Mounted = Mounted

function Vehicles.Spawn(vehicle)
    s_Queue:Add(function(player)
        Preview.Clear(player)
        Spawner.Spawn(player, vehicle, Vehicles.SpawnDistance, Vehicles.MountOnSpawn, Vehicles.ReplacePrevious)
        if Vehicles.AddToGarage and not Garage.IsUnlocked(vehicle) then Garage.Set(vehicle, true) end
    end)
end

function Vehicles.WantPreview(vehicle)
    if Preview.Enabled then Preview.Want(vehicle) end
end

function Vehicles.BringLast()
    s_Queue:Add(function(player)
        local vehicle = Spawner.Last()
        if not vehicle then return Notify.Warning(L("vehicles.despawnlast.none")) end
        local transform = Vehicle.SpawnTransform(player, Vehicles.SpawnDistance)
        local position = transform.Position:ToVector4()
        Game.GetTeleportationFacility():Teleport(vehicle, position, EulerAngles.new(0, 0, player:GetWorldYaw()))
        if Player.Same(Player.Vehicle(player), vehicle) then Teleport.Moved(player, position) end
    end)
end

function Vehicles.DespawnLast()
    s_Queue:Add(function(player)
        if not Spawner.DespawnLast(player) then Notify.Warning(L("vehicles.despawnlast.none")) end
    end)
end

function Vehicles.DespawnAll()
    s_Queue:Add(function(player)
        local count = Spawner.DespawnAll(player)
        if count > 0 then
            Notify.Success(tip("notify.vehicles.despawned", { count = count }))
        else
            Notify.Info(L("vehicles.despawnlast.none"))
        end
    end)
end

function Vehicles.SetGarage(vehicle, enable)
    s_Queue:Add(function() Garage.Set(vehicle, enable) end)
end

function Vehicles.SetGarageMany(predicate, enable)
    s_Queue:Add(function()
        Garage.SetMany(predicate, enable)
        s_NextGarage = 0
    end)
end

function Vehicles.RepairNow()
    Mounted(function(_, vehicle)
        Repair.Fix(vehicle)
        Notify.Success(L("notify.vehicles.repaired"))
    end)
end

function Vehicles.RestoreParts()
    Mounted(function(player, vehicle)
        if Grounded() and not Ejector.Busy() then LostParts.Restore(player, vehicle) end
    end)
end

function Vehicles.Flip()
    Mounted(function(player, vehicle)
        if Grounded() then Upright.Flip(vehicle, player) end
    end)
end

function Vehicles.Roof()
    Mounted(function(player)
        if not Grounded() then return end
        if Vehicle.StoryRide(player) then return Notify.Warning(L("notify.vehicles.story.holding")) end
        Vehicle.Unmount(player, true)
    end)
end

function Vehicles.Eject()
    Mounted(function(player, vehicle)
        if not Grounded() or Ejector.Busy() or Spawner.Mounting() or LostParts.Busy() then return end
        Ejector.Eject(player, vehicle)
    end)
end

function Vehicles.Strip()
    s_Queue:Add(StripCar.Strip)
end

function Vehicles.Car(id, value)
    s_Queue:Add(function(player) CarControls.Run(player, id, value) end)
end

function Vehicles.OpenDoors()
    Vehicles.Car("open")
end

function Vehicles.CloseDoors()
    Vehicles.Car("close")
end

function Vehicles.Engine()
    Vehicles.Car("engine")
end

function Vehicles.Honk()
    Vehicles.Car("horn")
end

function Vehicles.LightColor(kind, color)
    Mounted(function(_, vehicle)
        if kind then
            Lights.SetColor(vehicle, kind, color)
        else
            Lights.SetAll(vehicle, color)
        end
    end)
end

function Vehicles.LightStrength(strength, kind)
    Mounted(function(_, vehicle) Lights.SetStrength(vehicle, strength, kind) end)
end

function Vehicles.LightResetOne(kind)
    Mounted(function(_, vehicle) Lights.ResetOne(vehicle, kind) end)
end

function Vehicles.ReloadCatalog()
    s_Queue:Add(function()
        Catalog.Load()
        s_NextGarage = 0
        Notify.Success(tip("notify.vehicles.reloaded", { count = #Catalog.Browsable }))
    end)
end

function Vehicles.LightSwitch(kind, on)
    Mounted(function(_, vehicle) Lights.Switch(vehicle, kind, on) end)
end

function Vehicles.LightReset()
    Mounted(function(_, vehicle) Lights.Reset(vehicle) end)
end

function Vehicles.Bind(store)
    store:Bind("Vehicles", Vehicles, { "SpawnDistance", "MountOnSpawn", "ReplacePrevious", "AddToGarage", "GarageFilter" })
    store:Bind("Vehicles.Preview", Preview, { "Enabled" })
    store:Bind("Vehicles.InstantStop", InstantStop, { "Enabled" })
    store:Bind("Vehicles.GodMode", GodMode, { "Enabled" })
    store:Bind("Vehicles.Repair", Repair, { "Auto" })
    store:Bind("Vehicles.Nitro", Nitro, { "Enabled", "Strength" })
    store:Bind("Vehicles.BunnyHop", BunnyHop, { "Enabled", "Height" })
    store:Bind("Vehicles.Bounce", Bounce, { "Enabled", "Strength", "Tempo" })
    store:Bind("Vehicles.AutoFlip", AutoFlip, { "Enabled" })
    store:Bind("Vehicles.StayOnBike", StayOnBike, { "Enabled" })
    store:Bind("Vehicles.Tyres", BulletproofTyres, { "Enabled" })
    store:Bind("Vehicles.Cruise", Cruise, { "Enabled" })
    store:Bind("Vehicles.Ejector", Ejector, { "Height" })
    store:Bind("Vehicles.Lights", Lights, { "Fade", "FadeSpeed", "AllColor", "SingleColor", "Strength", "SingleStrength", "Kind" })
    store:Bind("Vehicles.Controls", Controls, { "Binds" })
    store:Bind("Vehicles.Fly", Fly, { "TopSpeed", "Boost", "Agility", "AutoLevel", "Hud", "Guide", "GuideScale", "GuideSide", "Binds" })
    store:Bind("Vehicles.Paint", Paint, { "AnyVehicle", "Primary", "Secondary", "Saved" })
    store:Bind("Vehicles.Performance", Performance, {
        "Enabled", "EnginePower", "TopSpeedBonus", "Acceleration", "ShiftSpeed", "FrontGrip", "RearGrip",
        "SteeringLock", "Downforce", "AirControl", "Braking", "Handbrake", "Presets"
    })
    store:Bind("Vehicles.Speedometer", Speedometer, {
        "Enabled", "ShowRpm", "UseMph", "HideGameSpeedometer", "AutoMax", "MaxSpeed", "Scale", "Position",
        "OffsetX", "OffsetY", "ActiveColor", "NeedleColor", "TextColor", "MutedColor", "RingColor"
    })
    Controls.Fill()
    Fly.Fill()
end

function Vehicles.Initialize()
    Try("Twin tone", TwinTone.Initialize)
    Try("Vehicle paint", Paint.Initialize)
    Try("Stay on bike", StayOnBike.Initialize)
    Try("Speedometer", Speedometer.Initialize)
    Try("Bulletproof tyres", BulletproofTyres.Initialize)
    Try("Soft landing", Landing.Initialize)
    Try("Fly vehicle", Fly.Initialize)
    Vehicles.Flight(Fly.Busy)
end

local function KeyFeatures()
    return Nitro.Enabled or BunnyHop.Enabled or InstantStop.Enabled or Cruise.Enabled
end

local function PushFeatures()
    return KeyFeatures() or Bounce.Enabled or AutoFlip.Enabled
end

local function Driving()
    return GodMode.Enabled or Repair.Auto or Lights.Fade or Speedometer.Enabled or Performance.Active()
        or BulletproofTyres.Enabled or PushFeatures()
end

local function Idle()
    Steady.Reset()
    Cruise.Stop(false)
    AutoFlip.Reset()
    InstantStop.Reset()
end

local function Push(player, vehicle, driving, frozen, now, delta)
    if not driving or not PushFeatures() or Ejector.Busy() or Flying() then return Idle() end
    -- the world map and tutorials stop time but this loop keeps going, pushes from then would all land at once when time comes back
    if frozen then
        InstantStop.Wait()
        return Cruise.Pause()
    end

    local mass = Impulse.Mass(vehicle)
    local step = delta * World.Pace()
    Try("Vehicle steady", Steady.Update, vehicle, mass, delta, now, Nitro.Boosting(), Bounce.Enabled)
    Try("Vehicle nitro", Nitro.Update, vehicle, mass, step, now)
    Try("Vehicle bunny hop", BunnyHop.Update, vehicle, mass, now)
    Try("Vehicle instant stop", InstantStop.Update, vehicle)
    Try("Vehicle cruise", Cruise.Update, player, vehicle, mass, now, step)
    Try("Vehicle auto flip", AutoFlip.Update, vehicle, delta, player)
    Try("Vehicle bounce", Bounce.Update, vehicle, mass, delta)
end

local function Drive(player, now, delta)
    if KeyFeatures() then Controls.Update() end
    if not Driving() then
        Idle()
        Lights.Update(nil, delta, now)
        Try("Vehicle speedometer", Speedometer.Update, nil, delta, now)
        return
    end

    local vehicle = Vehicle.Mounted(player)
    local driving = vehicle ~= nil and (PushFeatures() or Performance.Active()) and Vehicle.Driving(player, vehicle)
    local frozen = driving and World.Frozen()
    Try("Vehicle god mode", GodMode.Update, vehicle)
    Try("Vehicle auto repair", Repair.Update, vehicle, now)
    Try("Vehicle tyres", BulletproofTyres.Update, player, vehicle, now)
    Try("Vehicle driving", Push, player, vehicle, driving, frozen, now, delta)
    Try("Vehicle light fade", Lights.Update, vehicle, delta, now)
    Try("Vehicle performance", Performance.Update, vehicle, delta, now, driving and not frozen and not Flying())
    Try("Vehicle speedometer", Speedometer.Update, vehicle, delta, now)
end

function Vehicles.Update(player)
    local now = os.clock()
    local delta = s_Clock:Tick(now)
    Try("Vehicle spawner", Spawner.Update, player)
    s_Queue:Flush(player)
    Try("Vehicle restore", LostParts.Update, player, now)
    Try("Vehicle ejector", Ejector.Update, player, delta)
    Try("Fly vehicle", Fly.Update, player)
    Try("Car controls", CarControls.Update, player, now)
    Drive(player, now, delta)
    Try("Vehicle preview", Preview.Update, player, now, Vehicles.SpawnDistance)
    Try("Vehicle paint", Paint.Update, player, now)

    if not s_Watch:Active(now) then return end
    if not Catalog.Loaded then Try("Vehicle catalog", Catalog.Load) end
    if now >= s_NextGarage then
        s_NextGarage = now + GARAGE_INTERVAL
        Try("Vehicle garage", Garage.Refresh)
    end
end

function Vehicles.Reset()
    s_Queue:Clear()
    s_Clock:Reset()
    Controls.Clear()
    Steady.Reset()
    Cruise.Reset()
    BunnyHop.Reset()
    InstantStop.Reset()
    Bounce.Reset()
    AutoFlip.Reset()
    BulletproofTyres.Reset()
    Ejector.Reset()
    Try("Fly vehicle reset", Fly.Reset)
    LostParts.Reset()
    CarControls.Reset()
    Spawner.Reset()
    Garage.Clear()
    GodMode.Reset()
    Lights.Forget()
    Preview.Reset()
    Paint.Forget()
    Performance.Reset()
    Speedometer.Reset()
end

function Vehicles.Draw()
    Try("Speedometer draw", Speedometer.Draw)
    Try("Fly vehicle HUD", Fly.Draw)
end

function Vehicles.Shutdown()
    s_Queue:Clear()
    Cruise.Reset()
    Try("Vehicle ejector", Ejector.Shutdown)
    Try("Fly vehicle shutdown", Fly.Shutdown)
    Try("Vehicle light fade", Lights.Shutdown)
    Try("Vehicle god mode", GodMode.Shutdown)
    Try("Vehicle performance", Performance.Shutdown)
    Try("Vehicle speedometer", Speedometer.Shutdown)
end

return Vehicles
