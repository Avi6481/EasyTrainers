local Ref = require("Core/Ref")
local Submenu = require("Navigation/Submenu")
local Widgets = require("Widgets/Widgets")
local Rows = require("View/Rows")
local Speedometer = require("Features/Vehicles/Speedometer")

local SpeedometerView = {}

local KEY = "vehicles.speedometer."

local COLORS = {
    { "activecolor", "ActiveColor" },
    { "needlecolor", "NeedleColor" },
    { "textcolor", "TextColor" },
    { "mutedcolor", "MutedColor" },
    { "ringcolor", "RingColor" }
}

local s_Enabled = Ref.Field(Speedometer, "Enabled")
local s_ShowRpm = Ref.Field(Speedometer, "ShowRpm")
local s_UseMph = Ref.Field(Speedometer, "UseMph")
local s_HideGame = Ref.Field(Speedometer, "HideGameSpeedometer")
local s_AutoMax = Ref.Field(Speedometer, "AutoMax")
local s_MaxSpeed = Ref.Field(Speedometer, "MaxSpeed")
local s_Scale = Ref.Field(Speedometer, "Scale")
local s_Position = Ref.Choice(Speedometer, "Position", Speedometer.Positions)
local s_OffsetX = Ref.Field(Speedometer, "OffsetX")
local s_OffsetY = Ref.Field(Speedometer, "OffsetY")
local s_Positions = nil

local Row = Rows.Prefix(KEY)

local function Positions()
    if s_Positions then return s_Positions end

    s_Positions = Rows.Choices(Speedometer.Positions, KEY .. "positions.", { Lower = true })
    return s_Positions
end

local function MaxSpeed()
    if not Speedometer.AutoMax then
        Row.SliderInt("maxspeed", s_MaxSpeed, 160, 500, 20, "%d km/h")
        return
    end

    local detected = Speedometer.DetectedMax()
    Row.Value("detected", detected and string.format("%d km/h", detected) or L(KEY .. "detected.none"))
end

local function View()
    Row.Toggle("enabled", s_Enabled)
    Row.Toggle("rpm", s_ShowRpm)
    Row.Toggle("mph", s_UseMph)
    Row.Toggle("hidegame", s_HideGame)
    Row.Toggle("automax", s_AutoMax)
    MaxSpeed()
    Row.SliderFloat("scale", s_Scale, 0.7, 1.4, 0.05, "%.2fx")

    Widgets.Break(L(KEY .. "placement"))
    Row.Empty("howtomove")
    Row.Dropdown("position", s_Position, Positions())
    Row.SliderInt("offsetx", s_OffsetX, -4000, 4000, 5, "%d px")
    Row.SliderInt("offsety", s_OffsetY, -4000, 4000, 5, "%d px")
    Row.Button("resetposition", Speedometer.ResetPosition)

    Widgets.Break(L(KEY .. "colors"))
    for _, entry in ipairs(COLORS) do
        Widgets.ColorPicker(L(KEY .. entry[1] .. ".label"), Speedometer[entry[2]], false)
        Widgets.Tip(L(KEY .. entry[1] .. ".tip"))
    end
end

SpeedometerView.Menu = Submenu.Create("vehicles.speedometer.label", View)

return SpeedometerView
