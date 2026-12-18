local Ref = require("Core/Ref")
local Submenu = require("Navigation/Submenu")
local Widgets = require("Widgets/Widgets")
local Rows = require("View/Rows")
local Esp = require("Features/Misc/Esp/Esp")

local EspPropsView = {}

local s_Most = Ref.Field(Esp, "PropMost")
local s_Outline = Ref.Field(Esp, "PropOutline")
local s_Labels = Ref.Field(Esp, "PropLabels")
local s_State = Ref.Field(Esp, "PropState")
local s_Doors = Ref.Field(Esp, "PropDoors")
local s_Screens = Ref.Field(Esp, "PropScreens")
local s_Access = Ref.Field(Esp, "PropAccess")
local s_Boom = Ref.Field(Esp, "PropBoom")
local s_Noise = Ref.Field(Esp, "PropNoise")
local s_Vending = Ref.Field(Esp, "PropVending")
local s_Travel = Ref.Field(Esp, "PropTravel")
local s_Stash = Ref.Field(Esp, "PropStash")
local s_Boxes = Ref.Field(Esp, "PropBoxes")
local s_Clues = Ref.Field(Esp, "PropClues")
local s_Rest = Ref.Field(Esp, "PropRest")

local function View()
    Rows.SliderInt("misc.esp.props.most", s_Most, 1, 32, 1, "%d")
    Rows.Toggle("misc.esp.props.outline", s_Outline)
    Rows.Toggle("misc.esp.props.labels", s_Labels)
    Rows.Toggle("misc.esp.props.state", s_State)

    Widgets.Break(L("misc.esp.props.kinds"))
    Rows.Toggle("misc.esp.props.doors", s_Doors)
    Rows.Toggle("misc.esp.props.screens", s_Screens)
    Rows.Toggle("misc.esp.props.access", s_Access)
    Rows.Toggle("misc.esp.props.boom", s_Boom)
    Rows.Toggle("misc.esp.props.noise", s_Noise)
    Rows.Toggle("misc.esp.props.vending", s_Vending)
    Rows.Toggle("misc.esp.props.travel", s_Travel)
    Rows.Toggle("misc.esp.props.stash", s_Stash)
    Rows.Toggle("misc.esp.props.boxes", s_Boxes)
    Rows.Toggle("misc.esp.props.clues", s_Clues)
    Rows.Toggle("misc.esp.props.rest", s_Rest)
end

EspPropsView.Menu = Submenu.Create("misc.esp.props.title", View)

return EspPropsView
