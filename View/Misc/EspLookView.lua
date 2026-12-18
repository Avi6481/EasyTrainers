local Ref = require("Core/Ref")
local Submenu = require("Navigation/Submenu")
local Rows = require("View/Rows")
local Esp = require("Features/Misc/Esp/Esp")

local EspLookView = {}

local s_Size = Ref.Field(Esp, "TextSize")
local s_Background = Ref.Field(Esp, "Background")
local s_Theme = Ref.Field(Esp, "ThemeColours")
local s_Distance = Ref.Field(Esp, "Distance")
local s_Fade = Ref.Field(Esp, "Fade")
local s_Hide = Ref.Choice(Esp, "HideWhen", Esp.Hides)
local s_Hides = nil

local function Hides()
    s_Hides = s_Hides or Rows.Choices(Esp.Hides, "misc.esp.look.hides.", { Lower = true })
    return s_Hides
end

local function View()
    Rows.SliderInt("misc.esp.look.size", s_Size, 60, 180, 5, "%d%%")
    Rows.Toggle("misc.esp.look.background", s_Background)
    Rows.Toggle("misc.esp.look.theme", s_Theme)
    Rows.Toggle("misc.esp.look.distance", s_Distance)
    Rows.Toggle("misc.esp.look.fade", s_Fade)
    Rows.Dropdown("misc.esp.look.hide", s_Hide, Hides())
end

EspLookView.Menu = Submenu.Create("misc.esp.look.title", View)

return EspLookView
