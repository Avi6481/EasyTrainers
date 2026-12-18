local Submenu = require("Navigation/Submenu")
local Rows = require("View/Rows")
local SelfView = require("View/Self/SelfView")
local ModifiersView = require("View/Modifiers/ModifiersView")
local DevelopmentView = require("View/Development/DevelopmentView")
local TeleportsView = require("View/Teleports/TeleportsView")
local VehiclesView = require("View/Vehicles/VehiclesView")
local WeaponsView = require("View/Weapons/WeaponsView")
local ItemsView = require("View/Items/ItemsView")
local FactsView = require("View/World/FactsView")
local TimeView = require("View/World/TimeView")
local WeatherView = require("View/World/WeatherView")
local MiscView = require("View/Misc/MiscView")
local WorldEditorView = require("View/WorldEditor/WorldEditorView")
local SettingsView = require("View/Settings/SettingsView")

local MainMenu = {}

local function View()
    Rows.Link("mainmenu.self", SelfView.Menu)
    Rows.Link("mainmenu.modifiers", ModifiersView.Menu)
    Rows.Link("mainmenu.development", DevelopmentView.Menu)
    Rows.Link("mainmenu.teleport", TeleportsView.Menu)
    Rows.Link("mainmenu.vehicle", VehiclesView.Menu)
    Rows.Link("mainmenu.weapon", WeaponsView.Menu)
    Rows.Link("mainmenu.items", ItemsView.Menu)
    Rows.Link("mainmenu.facts", FactsView.Menu)
    Rows.Link("mainmenu.time", TimeView.Menu)
    Rows.Link("mainmenu.weather", WeatherView.Menu)
    Rows.Link("mainmenu.misc", MiscView.Menu)
    Rows.Link("mainmenu.worldeditor", WorldEditorView.Menu)
    Rows.Link("mainmenu.settingsmenu", SettingsView.Menu)
end

local ROOT_MENU = Submenu.Create("mainmenu.title", View)

function MainMenu.Root()
    return ROOT_MENU
end

return MainMenu
