local Ref = require("Core/Ref")
local Submenu = require("Navigation/Submenu")
local Widgets = require("Widgets/Widgets")
local Rows = require("View/Rows")
local Overlays = require("Features/Misc/Overlays/Overlays")
local OverlayLooks = require("View/Misc/OverlayLooks")
local OverlayLinesView = require("View/Misc/OverlayLinesView")

local OverlayBoxView = {}

local KEY = "misc.overlays."

local Row = Rows.Prefix(KEY .. "rows.")

local s_Boxes = {}

local function Box(index)
    local box = s_Boxes[index]
    if box then return box end

    local target = Overlays.Boxes[index]
    local refs = OverlayLooks.Refs(target, Overlays.Colours)
    refs.Flow = Ref.Choice(target, "Flow", Overlays.Flows)
    refs.Names = Ref.Field(target, "Names")

    local fills = {}
    for at, preset in ipairs(Overlays.ReadyMade) do
        fills[at] = { Key = KEY .. "ready." .. preset.Id, Run = function() Overlays.Fill(index, preset) end }
    end

    box = {
        Target = target,
        Refs = refs,
        Fills = fills,
        Show = KEY .. "box" .. index .. ".show",
        Reset = KEY .. "box" .. index .. ".reset",
        Clear = function() Overlays.ResetBox(index) end,
        Groups = {}
    }
    for _, group in ipairs(Overlays.Groups) do
        table.insert(box.Groups, { Key = KEY .. "groups." .. group, Group = group, Menu = OverlayLinesView.Menu(index, group) })
    end
    s_Boxes[index] = box
    return box
end

local function ReadyView(index)
    return function()
        Overlays.Edit(index)
        for _, fill in ipairs(Box(index).Fills) do Rows.Button(fill.Key, fill.Run) end
    end
end

local function Shows(index, box)
    Widgets.Break(L(KEY .. "breaks.shows"))
    for _, group in ipairs(box.Groups) do
        Rows.Link(group.Key, group.Menu, Overlays.GroupBadge(index, group.Group))
    end
end

local function Look(box, lists)
    Widgets.Break(L(KEY .. "breaks.look"))
    Row.SliderInt("size", box.Refs.Size, 60, 200, 5, "%d%%")
    Row.Dropdown("colour", box.Refs.Colour, lists.Colours)
    Row.SliderInt("back", box.Refs.Back, 0, 100, 5, "%d%%")
    Row.Toggle("names", box.Refs.Names)
    Row.Toggle("bar", box.Refs.Bar)
end

local function BoxView(index, ready)
    return function()
        Overlays.Edit(index)
        local box = Box(index)
        local lists = OverlayLooks.Lists()

        Rows.Toggle(box.Show, box.Refs.Show)
        Row.Link("ready", ready)
        Shows(index, box)

        Widgets.Break(L(KEY .. "breaks.where"))
        OverlayLooks.Place(box.Target, box.Refs, lists)
        Row.Dropdown("flow", box.Refs.Flow, lists.Flows)

        Look(box, lists)

        Widgets.Break(L(KEY .. "breaks.when"))
        OverlayLooks.When(box.Refs, lists)

        Widgets.Break(L(KEY .. "breaks.reset"))
        Rows.Button(box.Reset, box.Clear, true)
    end
end

OverlayBoxView.Menus = {}

for index = 1, Overlays.COUNT do
    local ready = Submenu.Create(KEY .. "rows.ready.label", ReadyView(index))
    OverlayBoxView.Menus[index] = Submenu.Create(KEY .. "box" .. index .. ".label", BoxView(index, ready))
end

return OverlayBoxView
