local Ref = require("Core/Ref")
local Submenu = require("Navigation/Submenu")
local Widgets = require("Widgets/Widgets")
local Rows = require("View/Rows")
local Overlays = require("Features/Misc/Overlays/Overlays")
local OverlayLooks = require("View/Misc/OverlayLooks")

local OverlayActiveView = {}

local KEY = "misc.overlays."
local ACTIVE = KEY .. "active."

local Row = Rows.Prefix(KEY .. "rows.")
local Active = Rows.Prefix(ACTIVE)

local s_Target = Overlays.Active
local s_Refs = OverlayLooks.Refs(s_Target, Overlays.ActiveColours)
local s_Filters = {}

s_Refs.Order = Ref.Choice(s_Target, "Order", Overlays.Orders)
s_Refs.Style = Ref.Choice(s_Target, "Style", Overlays.Styles)
s_Refs.Most = Ref.Field(s_Target, "Most")
s_Refs.Values = Ref.Field(s_Target, "Values")
s_Refs.Title = Ref.Field(s_Target, "Title")

for index, filter in ipairs(Overlays.Filters) do
    s_Filters[index] = { Key = ACTIVE .. "from." .. filter.Id, Ref = Ref.Field(s_Target, filter.Field) }
end

local function WhichView()
    Overlays.Edit(Overlays.ACTIVE_ID)
    for _, filter in ipairs(s_Filters) do Rows.Toggle(filter.Key, filter.Ref) end
end

local s_Which = Submenu.Create(ACTIVE .. "which.label", WhichView)

local function Shows(lists)
    Widgets.Break(L(KEY .. "breaks.shows"))
    Active.Link("which", s_Which)
    Active.Dropdown("order", s_Refs.Order, lists.Orders)
    Active.SliderInt("most", s_Refs.Most, 3, 22, 1, "%d")
    Active.Toggle("values", s_Refs.Values)
    Active.Toggle("title", s_Refs.Title)
end

local function Look(lists)
    Widgets.Break(L(KEY .. "breaks.look"))
    Active.Dropdown("style", s_Refs.Style, lists.Styles)
    Row.SliderInt("size", s_Refs.Size, 60, 200, 5, "%d%%")
    Active.Dropdown("colour", s_Refs.Colour, lists.ActiveColours)
    if s_Target.Style == "JustText" then
        Row.Value("back", L(ACTIVE .. "notjusttext"))
    else
        Row.SliderInt("back", s_Refs.Back, 0, 100, 5, "%d%%")
    end
    Row.Toggle("bar", s_Refs.Bar)
end

local function View()
    Overlays.Edit(Overlays.ACTIVE_ID)
    local lists = OverlayLooks.Lists()

    Active.Toggle("show", s_Refs.Show)
    Shows(lists)

    Widgets.Break(L(KEY .. "breaks.where"))
    OverlayLooks.Place(s_Target, s_Refs, lists)

    Look(lists)

    Widgets.Break(L(KEY .. "breaks.when"))
    OverlayLooks.When(s_Refs, lists)

    Widgets.Break(L(KEY .. "breaks.reset"))
    Active.Button("reset", Overlays.ResetActive, true)
end

OverlayActiveView.Menu = Submenu.Create(ACTIVE .. "label", View)

return OverlayActiveView
