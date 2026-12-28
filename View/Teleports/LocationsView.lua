local Language = require("Core/Language")
local Submenu = require("Navigation/Submenu")
local Widgets = require("Widgets/Widgets")
local Text = require("Utils/Text")
local Teleports = require("Features/Teleports/Teleports")
local Locations = require("Features/Teleports/Locations")
local Doc = require("View/Doc")
local MapPinsView = require("View/Teleports/MapPinsView")

local LocationsView = {}

local s_Menus = {}
local s_Badges = setmetatable({}, { __mode = "k" })

local function Info(location)
    if location.Doc then return location.Doc end

    location.Doc = Doc.New(Language.TranslateTeleportTerm(location.Category), Language.TranslateTeleportTerm(location.Name))
    table.insert(location.Doc, { Kind = "Row", Label = L("teleports.info.district"), Value = Language.TranslateTeleportTerm(location.District) })
    table.insert(location.Doc, { Kind = "Row", Label = L("teleports.info.area"), Value = Language.TranslateTeleportTerm(location.Area) })
    if location.Place then
        table.insert(location.Doc, { Kind = "Row", Label = L("teleports.info.place"), Value = Language.TranslateTeleportTerm(location.Place) })
    end
    Doc.Text(location.Doc, tip("teleports.info.by", { creator = location.Creator }), "Soft")
    return location.Doc
end

function LocationsView.Row(location, fallback)
    if Widgets.ValueRow(Language.TranslateTeleportTerm(location.Name), MapPinsView.Value(location, Language.TranslateTeleportTerm(fallback)), true) then Teleports.To(location) end
    Widgets.Tip(L("teleports.pin.tip"))
    MapPinsView.Info(Info, location)
end

local function CategoryView(category)
    Teleports.Watch()

    local locations = Teleports.List(category.Locations)
    local spots = Teleports.SavedIn(category.Name)
    if #locations + #spots == 0 then
        Widgets.ValueRow(L("teleports.none"), "")
        return
    end
    for _, spot in ipairs(spots) do MapPinsView.SpotRow(spot) end
    for _, location in ipairs(locations) do LocationsView.Row(location, location.Area) end
end

local function CategoryMenu(category)
    local key = category.Creator .. "/" .. category.Name
    local menu = s_Menus[key]
    if menu then return menu end

    menu = Submenu.Create(Language.TranslateTeleportTerm(category.Name), function() CategoryView(category) end)
    s_Menus[key] = menu
    return menu
end

local function Count(category)
    return #Teleports.Filtered(category.Locations) + #Teleports.SavedIn(category.Name)
end

local function Shown(creator)
    for _, category in ipairs(creator.Categories) do
        if Count(category) > 0 then return true end
    end
    return false
end

function LocationsView.Creators()
    if not Locations.Loaded then return end

    for _, creator in ipairs(Locations.Creators) do
        if Shown(creator) then
            Widgets.Break(creator.Name)
            for _, category in ipairs(creator.Categories) do
                local count = Count(category)
                if count > 0 then
                    Widgets.SubmenuButton(Language.TranslateTeleportTerm(category.Name), CategoryMenu(category), Text.Badge(s_Badges, category, count))
                end
            end
        end
    end
end

return LocationsView
