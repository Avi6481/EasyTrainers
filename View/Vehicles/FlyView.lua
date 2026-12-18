local Ref = require("Core/Ref")
local Submenu = require("Navigation/Submenu")
local Widgets = require("Widgets/Widgets")
local Rows = require("View/Rows")
local Fly = require("Features/Vehicles/Fly/Fly")

local FlyView = {}

local KEY = "vehicles.fly."

local s_Enabled = Ref.Field(Fly, "Enabled")
local s_TopSpeed = Ref.Field(Fly, "TopSpeed")
local s_Boost = Ref.Field(Fly, "Boost")
local s_Agility = Ref.Field(Fly, "Agility")
local s_AutoLevel = Ref.Field(Fly, "AutoLevel")
local s_Hud = Ref.Field(Fly, "Hud")
local s_Guide = Ref.Field(Fly, "Guide")
local s_GuideScale = Ref.Field(Fly, "GuideScale")
local s_GuideSide = Ref.Choice(Fly, "GuideSide", Fly.Sides)
local s_Sides = nil
local s_Controls = {}

local Row = Rows.Prefix(KEY)

local function Sides()
    if s_Sides then return s_Sides end

    s_Sides = Rows.Choices(Fly.Sides, KEY .. "sides.", { Lower = true })
    return s_Sides
end

local function Control(action)
    local key = s_Controls[action]
    if not key then
        key = "controls." .. action:lower()
        s_Controls[action] = key
    end
    return key
end

local function Handling()
    Widgets.Break(L(KEY .. "handling"))
    Row.SliderInt("topspeed", s_TopSpeed, 80, 500, 10, "%d km/h")
    Row.SliderFloat("boost", s_Boost, 1, 4, 0.25, "%.2fx")
    Row.SliderFloat("agility", s_Agility, 0.25, 3, 0.05, "%.2fx")
    Row.Toggle("autolevel", s_AutoLevel)
end

local function Huds()
    Widgets.Break(L(KEY .. "hud"))
    Row.Toggle("gauge", s_Hud)
    Row.SliderInt("guide", s_GuideScale, 50, 150, 5, "%d%%", s_Guide)
    Row.Dropdown("guideside", s_GuideSide, Sides())
end

local function Buttons()
    Widgets.Break(L(KEY .. "buttons"))
    for _, action in ipairs(Fly.Actions) do
        local binding = Fly.Binds[action]
        if binding then Row.KeyBind(Control(action), binding, Fly.ApplyControls) end
    end
    Row.Empty("stick")
    Row.Button("resetcontrols", Fly.ResetControls)
end

local function View()
    Fly.Watch()

    Row.Toggle("enabled", s_Enabled)
    Handling()
    Huds()
    Buttons()
end

FlyView.Menu = Submenu.Create("vehicles.fly.label", View)

return FlyView
