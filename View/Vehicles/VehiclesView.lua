local Ref = require("Core/Ref")
local Submenu = require("Navigation/Submenu")
local Widgets = require("Widgets/Widgets")
local Rows = require("View/Rows")
local Vehicles = require("Features/Vehicles/Vehicles")
local BrowserView = require("View/Vehicles/BrowserView")
local SpawnerSettingsView = require("View/Vehicles/SpawnerSettingsView")
local LightsView = require("View/Vehicles/LightsView")
local PaintView = require("View/Vehicles/PaintView")
local PerformanceView = require("View/Vehicles/PerformanceView")
local SpeedometerView = require("View/Vehicles/SpeedometerView")
local CarControlsView = require("View/Vehicles/CarControlsView")
local FlyView = require("View/Vehicles/FlyView")

local VehiclesView = {}

local s_GodMode = Ref.Field(Vehicles.GodMode, "Enabled")
local s_Tyres = Ref.Field(Vehicles.Tyres, "Enabled")
local s_AutoRepair = Ref.Field(Vehicles.Repair, "Auto")
local s_StayOnBike = Ref.Field(Vehicles.StayOnBike, "Enabled")
local s_Nitro = Ref.Field(Vehicles.Nitro, "Enabled")
local s_NitroStrength = Ref.Field(Vehicles.Nitro, "Strength")
local s_BunnyHop = Ref.Field(Vehicles.BunnyHop, "Enabled")
local s_BunnyHeight = Ref.Field(Vehicles.BunnyHop, "Height")
local s_InstantStop = Ref.Field(Vehicles.InstantStop, "Enabled")
local s_Cruise = Ref.Field(Vehicles.Cruise, "Enabled")
local s_AutoFlip = Ref.Field(Vehicles.AutoFlip, "Enabled")
local s_Bounce = Ref.Field(Vehicles.Bounce, "Enabled")
local s_BounceStrength = Ref.Field(Vehicles.Bounce, "Strength")

local function Links()
    Rows.Link("vehicles.settings", SpawnerSettingsView.Menu)
    Rows.Link("vehicles.spawner", BrowserView.Spawner)
    Rows.Link("vehicles.garage", BrowserView.Garage)
    Rows.Link("vehicles.paint", PaintView.Menu)
    Rows.Link("vehicles.performance", PerformanceView.Menu)
    Rows.Link("vehicles.speedometer", SpeedometerView.Menu)
    Rows.Link("vehicles.lights", LightsView.Menu)
    Rows.Link("vehicles.car", CarControlsView.Menu)
end

local function Spawned()
    Rows.Button("vehicles.bringlast", Vehicles.BringLast)
    Rows.Button("vehicles.despawnlast", Vehicles.DespawnLast)
    Rows.Button("vehicles.despawnall", Vehicles.DespawnAll, true)
end

local function Protection()
    Widgets.Break(L("vehicles.protection"))
    Rows.Toggle("vehicles.godmode", s_GodMode)
    Rows.Toggle("vehicles.tyres", s_Tyres)
    Rows.Toggle("vehicles.autorepair", s_AutoRepair)
    Rows.Button("vehicles.repairnow", Vehicles.RepairNow)
    Rows.Button("vehicles.restoreparts", Vehicles.RestoreParts, true)
    Rows.Toggle("vehicles.stayonbike", s_StayOnBike)
end

local function Driving()
    Widgets.Break(L("vehicles.driving"))
    Rows.Link("vehicles.fly", FlyView.Menu)
    Rows.SliderFloat("vehicles.nitro", s_NitroStrength, 2, 40, 1, "%.0f", s_Nitro)
    Rows.SliderFloat("vehicles.bunnyhop", s_BunnyHeight, 0.5, 10, 0.5, "%.1f m", s_BunnyHop)
    Rows.Toggle("vehicles.instantstop", s_InstantStop)
    Rows.Toggle("vehicles.cruise", s_Cruise)
    Rows.Button("vehicles.eject", Vehicles.Eject)
end

local function Recovery()
    Widgets.Break(L("vehicles.recovery"))
    Rows.Button("vehicles.flip", Vehicles.Flip)
    Rows.Toggle("vehicles.autoflip", s_AutoFlip)
    Rows.Button("vehicles.roof", Vehicles.Roof)
end

local function Effects()
    Widgets.Break(L("vehicles.effects"))
    Rows.SliderFloat("vehicles.bounce", s_BounceStrength, 0.5, 3, 0.25, "%.2fx", s_Bounce)
    Rows.Button("vehicles.strip", Vehicles.Strip)
end

local function View()
    Vehicles.Watch()

    Links()
    Widgets.Break("")
    Spawned()
    Protection()
    Driving()
    Recovery()
    Effects()
end

VehiclesView.Menu = Submenu.Create("vehicles.title", View)

return VehiclesView
