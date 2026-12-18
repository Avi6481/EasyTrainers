local Ref = require("Core/Ref")
local Submenu = require("Navigation/Submenu")
local Widgets = require("Widgets/Widgets")
local Rows = require("View/Rows")
local Vehicles = require("Features/Vehicles/Vehicles")

local SpawnerSettingsView = {}

local s_Distance = Ref.Field(Vehicles, "SpawnDistance")
local s_Mount = Ref.Field(Vehicles, "MountOnSpawn")
local s_Replace = Ref.Field(Vehicles, "ReplacePrevious")
local s_AddToGarage = Ref.Field(Vehicles, "AddToGarage")
local s_Preview = Ref.Field(Vehicles.Preview, "Enabled")
local s_BounceTempo = Ref.Field(Vehicles.Bounce, "Tempo")
local s_EjectHeight = Ref.Field(Vehicles.Ejector, "Height")

local function ResetControls()
    local controls = Vehicles.Controls
    controls.Reset(controls.Actions)
end

local function View()
    Rows.SliderFloat("vehicles.distance", s_Distance, 3, 25, 0.5, "%.1f m")
    Rows.Toggle("vehicles.mountonspawn", s_Mount)
    Rows.Toggle("vehicles.replaceprevious", s_Replace)
    Rows.Toggle("vehicles.addtogarage", s_AddToGarage)
    Rows.Toggle("vehicles.preview", s_Preview)
    Rows.Button("vehicles.reload", Vehicles.ReloadCatalog)

    Widgets.Break(L("vehicles.effects"))
    Rows.SliderInt("vehicles.bouncetempo", s_BounceTempo, 60, 180, 5, "%d / min")

    Widgets.Break(L("vehicles.driving"))
    Rows.SliderInt("vehicles.ejectheight", s_EjectHeight, 5, 50, 5, "%d m")

    Widgets.Break(L("vehicles.controls.title"))
    local controls = Vehicles.Controls
    for _, action in ipairs(controls.Actions) do
        Rows.KeyBind("vehicles.controls." .. action:lower(), controls.Binds[action], controls.Fill)
    end
    Rows.Button("vehicles.controls.reset", ResetControls)
end

SpawnerSettingsView.Menu = Submenu.Create("vehicles.settings.label", View)

return SpawnerSettingsView
