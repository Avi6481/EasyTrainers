local Ref = require("Core/Ref")
local Submenu = require("Navigation/Submenu")
local Widgets = require("Widgets/Widgets")
local Rows = require("View/Rows")
local Esp = require("Features/Misc/Esp/Esp")

local EspPeopleView = {}

local s_Who = Ref.Choice(Esp, "Who", Esp.Whos)
local s_Most = Ref.Field(Esp, "PeopleMost")
local s_Outline = Ref.Field(Esp, "PeopleOutline")
local s_Frame = Ref.Choice(Esp, "Frame", Esp.Frames)
local s_Line = Ref.Field(Esp, "Line")
local s_Edge = Ref.Field(Esp, "Edge")
local s_Labels = Ref.Field(Esp, "PeopleLabels")
local s_Name = Ref.Field(Esp, "Name")
local s_Level = Ref.Field(Esp, "Level")
local s_Health = Ref.Field(Esp, "Health")
local s_Weapon = Ref.Field(Esp, "Weapon")
local s_State = Ref.Field(Esp, "State")
local s_Whos = nil
local s_Frames = nil

local function Whos()
    s_Whos = s_Whos or Rows.Choices(Esp.Whos, "misc.esp.people.whos.", { Lower = true })
    return s_Whos
end

local function Frames()
    s_Frames = s_Frames or Rows.Choices(Esp.Frames, "misc.esp.people.frames.", { Lower = true })
    return s_Frames
end

local function View()
    Rows.Dropdown("misc.esp.people.who", s_Who, Whos())
    Rows.SliderInt("misc.esp.people.most", s_Most, 1, 24, 1, "%d")
    Rows.Toggle("misc.esp.people.outline", s_Outline)
    Rows.Dropdown("misc.esp.people.frame", s_Frame, Frames())
    Rows.Toggle("misc.esp.people.line", s_Line)
    Rows.Toggle("misc.esp.people.edge", s_Edge)

    Widgets.Break(L("misc.esp.people.section"))
    Rows.Toggle("misc.esp.people.labels", s_Labels)
    Rows.Toggle("misc.esp.people.name", s_Name)
    Rows.Toggle("misc.esp.people.level", s_Level)
    Rows.Toggle("misc.esp.people.health", s_Health)
    Rows.Toggle("misc.esp.people.weapon", s_Weapon)
    Rows.Toggle("misc.esp.people.state", s_State)
end

EspPeopleView.Menu = Submenu.Create("misc.esp.people.title", View)

return EspPeopleView
