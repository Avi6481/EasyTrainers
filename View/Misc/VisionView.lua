local Ref = require("Core/Ref")
local Submenu = require("Navigation/Submenu")
local Widgets = require("Widgets/Widgets")
local Rows = require("View/Rows")
local Vision = require("Features/Misc/Vision/Vision")

local VisionView = {}

local s_Night = Ref.Field(Vision, "Night")
local s_Bright = Ref.Field(Vision, "Bright")
local s_Look = Ref.Choice(Vision, "Look", Vision.Looks)
local s_Fun = Ref.Choice(Vision, "Fun", Vision.Funs)
local s_Tint = Ref.Choice(Vision, "Tint", Vision.Tints)
local s_TintStrength = Ref.Field(Vision, "TintStrength")
local s_Scanlines = Ref.Field(Vision, "Scanlines")
local s_Vignette = Ref.Field(Vision, "Vignette")
local s_Lens = Ref.Choice(Vision, "Lens", Vision.Lenses)
local s_LensStrength = Ref.Field(Vision, "LensStrength")
local s_Fov = Ref.Field(Vision, "Fov")
local s_FovValue = Ref.Field(Vision, "FovValue")
local s_Items = {}

local function Items(name, list, prefix)
    local items = s_Items[name]
    if items then return items end

    items = Rows.Choices(list, prefix, { Lower = true })
    s_Items[name] = items
    return items
end

local function Picture()
    Widgets.Break(L("misc.vision.picture"))
    Rows.Dropdown("misc.vision.look", s_Look, Items("Look", Vision.Looks, "misc.vision.looks."))
    Rows.Dropdown("misc.vision.fun", s_Fun, Items("Fun", Vision.Funs, "misc.vision.funs."))
end

local function Filters()
    Widgets.Break(L("misc.vision.filters"))
    Rows.Dropdown("misc.vision.tint", s_Tint, Items("Tint", Vision.Tints, "misc.vision.tints."))
    if Vision.Tint == "Custom" then
        Widgets.ColorPicker(L("misc.vision.tintcolor.label"), Vision.TintColor, false)
        Widgets.Tip(L("misc.vision.tintcolor.tip"))
    end
    if Vision.Tint ~= "Off" then Rows.SliderInt("misc.vision.tintstrength", s_TintStrength, 5, 80, 5, "%d%%") end
    Rows.SliderInt("misc.vision.scanlines", s_Scanlines, 0, 100, 5, "%d%%")
    Rows.SliderInt("misc.vision.vignette", s_Vignette, 0, 100, 5, "%d%%")
    Rows.Dropdown("misc.vision.lens", s_Lens, Items("Lens", Vision.Lenses, "misc.vision.lenses."))
    if Vision.Lens ~= "None" then Rows.SliderInt("misc.vision.lensstrength", s_LensStrength, 10, 100, 5, "%d%%") end
end

local function View()
    Rows.Toggle("misc.vision.night", s_Night)
    Rows.Toggle("misc.vision.bright", s_Bright)
    Picture()
    Filters()

    Widgets.Break(L("misc.vision.camera"))
    Rows.SliderInt("misc.vision.fov", s_FovValue, 40, 130, 1, "%d", s_Fov)

    Widgets.Break(L("misc.vision.resets"))
    Rows.Button("misc.vision.reset", Vision.ResetAll, true)
end

VisionView.Menu = Submenu.Create("misc.vision.label", View)

return VisionView
