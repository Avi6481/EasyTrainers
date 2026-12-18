local Ref = require("Core/Ref")
local Submenu = require("Navigation/Submenu")
local Widgets = require("Widgets/Widgets")
local Rows = require("View/Rows")
local Esp = require("Features/Misc/Esp/Esp")
local EspPeopleView = require("View/Misc/EspPeopleView")
local EspItemsView = require("View/Misc/EspItemsView")
local EspPropsView = require("View/Misc/EspPropsView")
local EspLookView = require("View/Misc/EspLookView")

local EspView = {}

local s_People = Ref.Field(Esp, "People")
local s_PeopleRange = Ref.Field(Esp, "PeopleRange")
local s_Devices = Ref.Field(Esp, "Devices")
local s_DeviceRange = Ref.Field(Esp, "DeviceRange")
local s_Items = Ref.Field(Esp, "Items")
local s_ItemRange = Ref.Field(Esp, "ItemRange")
local s_Props = Ref.Field(Esp, "Props")
local s_PropRange = Ref.Field(Esp, "PropRange")
local s_Cars = Ref.Field(Esp, "Cars")
local s_CarRange = Ref.Field(Esp, "CarRange")
local s_Quests = Ref.Field(Esp, "Quests")
local s_QuestRange = Ref.Field(Esp, "QuestRange")

local METRES = "%d m"

local function View()
    Rows.SliderInt("misc.esp.people", s_PeopleRange, 10, 150, 5, METRES, s_People)
    Rows.Link("misc.esp.peopleoptions", EspPeopleView.Menu)
    Rows.SliderInt("misc.esp.devices", s_DeviceRange, 10, 100, 5, METRES, s_Devices)
    Rows.SliderInt("misc.esp.items", s_ItemRange, 5, 100, 5, METRES, s_Items)
    Rows.Link("misc.esp.itemoptions", EspItemsView.Menu)
    Rows.SliderInt("misc.esp.props", s_PropRange, 5, 100, 5, METRES, s_Props)
    Rows.Link("misc.esp.propoptions", EspPropsView.Menu)
    Rows.SliderInt("misc.esp.cars", s_CarRange, 10, 150, 5, METRES, s_Cars)
    Rows.SliderInt("misc.esp.quests", s_QuestRange, 10, 200, 10, METRES, s_Quests)
    Rows.Link("misc.esp.look", EspLookView.Menu)
    Rows.Value("misc.esp.showing", Esp.CountText())

    Widgets.Break(L("misc.esp.reset.title"))
    Rows.Button("misc.esp.reset", Esp.ResetAll, true)
end

EspView.Menu = Submenu.Create("misc.esp.title", View)

return EspView
