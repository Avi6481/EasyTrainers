local Submenu = require("Navigation/Submenu")
local Rows = require("View/Rows")
local HudView = require("View/Misc/HudView")
local OverlaysView = require("View/Misc/OverlaysView")
local EspView = require("View/Misc/EspView")
local VisionView = require("View/Misc/VisionView")
local FlashlightView = require("View/Misc/FlashlightView")
local FirstEquipView = require("View/Misc/FirstEquipView")

local MiscView = {}

local function View()
    Rows.Link("misc.hud", HudView.Menu)
    Rows.Link("misc.overlays", OverlaysView.Menu)
    Rows.Link("misc.esp", EspView.Menu)
    Rows.Link("misc.vision", VisionView.Menu)
    Rows.Link("misc.flashlight", FlashlightView.Menu)
    Rows.Link("misc.firstequip", FirstEquipView.Menu)
end

MiscView.Menu = Submenu.Create("misc.title", View)

return MiscView
