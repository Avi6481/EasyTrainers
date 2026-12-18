local Ref = require("Core/Ref")
local Submenu = require("Navigation/Submenu")
local Widgets = require("Widgets/Widgets")
local Rows = require("View/Rows")
local Vehicles = require("Features/Vehicles/Vehicles")

local LightsView = {}

local BLACK = { R = 0, G = 0, B = 0, A = 1 }

local s_State = Vehicles.Lights

local s_Strength = Ref.Field(s_State, "Strength")
local s_SingleStrength = Ref.Field(s_State, "SingleStrength")
local s_Kind = Ref.Field(s_State, "Kind")
local s_Fade = Ref.Field(Vehicles.Lights, "Fade")
local s_FadeSpeed = Ref.Field(Vehicles.Lights, "FadeSpeed")
local s_Items = nil

local function Items()
    if s_Items then return s_Items end

    s_Items = Rows.Choices(Vehicles.Lights.Types, "vehicles.lights.types.", { Lower = true })
    return s_Items
end

local function Kind()
    return Vehicles.Lights.Types[s_State.Kind] or Vehicles.Lights.Types[1]
end

local function AllChanged(color)
    Vehicles.LightColor(nil, color)
end

local function SingleChanged(color)
    Vehicles.LightColor(Kind(), color)
end

local function View()
    Widgets.ColorPicker(L("vehicles.lights.all.label"), s_State.AllColor, false, AllChanged)
    Widgets.Tip(L("vehicles.lights.all.tip"))
    if Widgets.SliderFloat(L("vehicles.lights.strength.label"), s_Strength, 0, 5, 0.1, "%.1fx") then
        Vehicles.LightStrength(s_State.Strength)
    end
    Widgets.Tip(L("vehicles.lights.strength.tip"))
    Rows.SliderFloat("vehicles.lights.fade", s_FadeSpeed, 0.05, 1, 0.05, "%.2f", s_Fade)
    Rows.Button("vehicles.lights.off", function() Vehicles.LightColor(nil, BLACK) end)
    Rows.Button("vehicles.lights.reset", Vehicles.LightReset)

    Widgets.Break(L("vehicles.lights.single"))
    Rows.Dropdown("vehicles.lights.kind", s_Kind, Items())
    Widgets.ColorPicker(L("vehicles.lights.color.label"), s_State.SingleColor, false, SingleChanged)
    Widgets.Tip(L("vehicles.lights.color.tip"))
    if Widgets.SliderFloat(L("vehicles.lights.singlestrength.label"), s_SingleStrength, 0, 5, 0.1, "%.1fx") then
        Vehicles.LightStrength(s_State.SingleStrength, Kind())
    end
    Widgets.Tip(L("vehicles.lights.singlestrength.tip"))
    Rows.Button("vehicles.lights.on", function() Vehicles.LightSwitch(Kind(), true) end)
    Rows.Button("vehicles.lights.switchoff", function() Vehicles.LightSwitch(Kind(), false) end)
    Rows.Button("vehicles.lights.resetone", function() Vehicles.LightResetOne(Kind()) end)
end

LightsView.Menu = Submenu.Create("vehicles.lights.label", View)

return LightsView
