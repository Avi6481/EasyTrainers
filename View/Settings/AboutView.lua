local Dependencies = require("Core/Dependencies")
local Input = require("Core/Input")
local Submenu = require("Navigation/Submenu")
local Widgets = require("Widgets/Widgets")
local FooterStyle = require("Panels/Footer/FooterStyle")
local Rows = require("View/Rows")

local AboutView = {}

local AUTHOR = "Avi"
local LOCATIONS = "LocationKingGRP"
local SOURCE = "Avi6481 / EasyTrainers"

local function LoadedText(loaded)
    return loaded and L("status.loaded") or L("status.missing")
end

local function BlockingText()
    local status = Input.GetBlockStatus()
    if status == Input.BlockStatus.Both then return L("status.both") end
    if status == Input.BlockStatus.Keyboard then return L("status.keyboard") end
    if status == Input.BlockStatus.Controller then return L("status.controller") end
    return L("status.off")
end

local function View()
    Rows.Value("about.trainer", FooterStyle.Version)
    Rows.Value("about.author", AUTHOR)
    Rows.Value("about.source", SOURCE)

    Widgets.Break(L("about.credits"))
    Rows.Value("about.locations", LOCATIONS)

    Widgets.Break(L("status.title"))
    Rows.Value("status.redscript", LoadedText(Dependencies.Redscript()))
    Rows.Value("status.inputhandler", LoadedText(Dependencies.InputHandler()))
    Rows.Value("status.utility", LoadedText(EasyEntityTools ~= nil))
    Rows.Value("status.inputblocking", BlockingText())
end

AboutView.Menu = Submenu.Create("about.title", View)

return AboutView
