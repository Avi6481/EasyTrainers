local Submenu = require("Navigation/Submenu")
local Rows = require("View/Rows")
local Overlays = require("Features/Misc/Overlays/Overlays")
local OverlayBoxView = require("View/Misc/OverlayBoxView")
local OverlayActiveView = require("View/Misc/OverlayActiveView")

local OverlaysView = {}

local KEY = "misc.overlays."

local Row = Rows.Prefix(KEY)

local BOXES = {}

for index = 1, Overlays.COUNT do BOXES[index] = "box" .. index end

local function View()
    for index, key in ipairs(BOXES) do
        Row.Link(key, OverlayBoxView.Menus[index], Overlays.BoxBadge(index))
    end
    Row.Link("active", OverlayActiveView.Menu, Overlays.ActiveBadge())
end

OverlaysView.Menu = Submenu.Create(KEY .. "label", View)

return OverlaysView
