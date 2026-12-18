local Ref = require("Core/Ref")
local Submenu = require("Navigation/Submenu")
local Widgets = require("Widgets/Widgets")
local Rows = require("View/Rows")
local Flashlight = require("Features/Misc/Flashlight/Flashlight")

local FlashlightView = {}

local s_Enabled = Ref.Field(Flashlight, "Enabled")
local s_Look = Ref.Choice(Flashlight, "Look", Flashlight.Looks)
local s_Brightness = Ref.Field(Flashlight, "Brightness")
local s_Range = Ref.Field(Flashlight, "Range")
local s_Width = Ref.Field(Flashlight, "Width")
local s_Flicker = Ref.Field(Flashlight, "Flicker")
local s_Color = Ref.Choice(Flashlight, "Color", Flashlight.Colors)
local s_CycleTime = Ref.Field(Flashlight, "CycleTime")
local s_WhileAiming = Ref.Choice(Flashlight, "WhileAiming", Flashlight.Aims)
local s_OnlyAtNight = Ref.Field(Flashlight, "OnlyAtNight")
local s_OffWhileScanning = Ref.Field(Flashlight, "OffWhileScanning")
local s_ClickSound = Ref.Field(Flashlight, "ClickSound")
local s_Items = {}

local function Items(name, list, prefix)
    local items = s_Items[name]
    if items then return items end

    items = Rows.Choices(list, prefix, { Lower = true })
    s_Items[name] = items
    return items
end

local function Shape()
    Widgets.Break(L("misc.flashlight.light"))
    Rows.SliderInt("misc.flashlight.brightness", s_Brightness, 25, 300, 5, "%d%%")
    Rows.SliderInt("misc.flashlight.range", s_Range, 3, 60, 1, "%d m")
    Rows.SliderInt("misc.flashlight.width", s_Width, 20, 170, 5, "%d")
    Rows.SliderInt("misc.flashlight.flicker", s_Flicker, 0, 100, 5, "%d%%")
end

local function Colour()
    Widgets.Break(L("misc.flashlight.colours"))
    Rows.Dropdown("misc.flashlight.color", s_Color, Items("Color", Flashlight.Colors, "misc.flashlight.colors."))
    Widgets.ColorPicker(L("misc.flashlight.custom.label"), Flashlight.CustomColor, false, Flashlight.CustomChanged)
    Widgets.Tip(L("misc.flashlight.custom.tip"))
    if Flashlight.Color == "Fade" then Rows.SliderInt("misc.flashlight.cycle", s_CycleTime, 2, 30, 1, "%d s") end
end

local function Rules()
    Widgets.Break(L("misc.flashlight.shines"))
    Rows.Dropdown("misc.flashlight.aim", s_WhileAiming, Items("Aim", Flashlight.Aims, "misc.flashlight.aims."))
    Rows.Toggle("misc.flashlight.night", s_OnlyAtNight)
    Rows.Toggle("misc.flashlight.scan", s_OffWhileScanning)
end

local function View()
    Flashlight.Match()
    Rows.Toggle("misc.flashlight.enabled", s_Enabled)
    if Rows.Dropdown("misc.flashlight.look", s_Look, Items("Look", Flashlight.Looks, "misc.flashlight.looks.")) then
        Flashlight.TakeLook(Flashlight.Look)
    end
    Shape()
    Colour()
    Rules()

    Widgets.Break(L("misc.flashlight.more"))
    Rows.Toggle("misc.flashlight.sound", s_ClickSound)
    Rows.Button("misc.flashlight.reset", Flashlight.ResetSettings, true)
end

FlashlightView.Menu = Submenu.Create("misc.flashlight.label", View)

return FlashlightView
