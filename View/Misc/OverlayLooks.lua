local Language = require("Core/Language")
local Ref = require("Core/Ref")
local Rows = require("View/Rows")
local Overlays = require("Features/Misc/Overlays/Overlays")

local OverlayLooks = {}

local KEY = "misc.overlays."

local Row = Rows.Prefix(KEY .. "rows.")

local s_Lists = { Code = nil }

function OverlayLooks.Lists()
    local code = Language.GetCurrentCode()
    if s_Lists.Code == code then return s_Lists end

    s_Lists = {
        Code = code,
        Places = Rows.Choices(Overlays.Places, KEY .. "places.", { Lower = true }),
        Flows = Rows.Choices(Overlays.Flows, KEY .. "flows.", { Lower = true }),
        Colours = Rows.Choices(Overlays.Colours, KEY .. "colours."),
        ActiveColours = Rows.Choices(Overlays.ActiveColours, KEY .. "colours."),
        Whens = Rows.Choices(Overlays.Whens, KEY .. "whens.", { Lower = true }),
        Styles = Rows.Choices(Overlays.Styles, KEY .. "styles.", { Lower = true }),
        Orders = Rows.Choices(Overlays.Orders, KEY .. "orders.", { Lower = true })
    }
    return s_Lists
end

local function PlaceRef(target)
    local function Index()
        for index, place in ipairs(Overlays.Places) do
            if place == target.Place then return index end
        end
        return 1
    end

    return Ref.New(Index, function(index)
        local place = Overlays.Places[index]
        if place then Overlays.SetPlace(target, place) end
    end)
end

function OverlayLooks.Refs(target, colours)
    return {
        Show = Ref.Field(target, "Show"),
        Place = PlaceRef(target),
        X = Ref.Field(target, "X"),
        Y = Ref.Field(target, "Y"),
        Size = Ref.Field(target, "Size"),
        Colour = Ref.Choice(target, "Colour", colours),
        Back = Ref.Field(target, "Back"),
        Bar = Ref.Field(target, "Bar"),
        When = Ref.Choice(target, "When", Overlays.Whens),
        HideInMenu = Ref.Field(target, "HideInMenu")
    }
end

function OverlayLooks.Place(target, refs, lists)
    Row.Dropdown("place", refs.Place, lists.Places)
    if Overlays.IsCustom(target.Place) then
        Row.SliderInt("x", refs.X, 0, 100, 1, "%d%%")
        Row.SliderInt("y", refs.Y, 0, 100, 1, "%d%%")
    else
        Row.Value("x", L(KEY .. "rows.customonly"))
        Row.Value("y", L(KEY .. "rows.customonly"))
    end
end

function OverlayLooks.When(refs, lists)
    Row.Dropdown("when", refs.When, lists.Whens)
    Row.Toggle("hideinmenu", refs.HideInMenu)
end

return OverlayLooks
