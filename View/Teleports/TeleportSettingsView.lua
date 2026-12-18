local Ref = require("Core/Ref")
local Submenu = require("Navigation/Submenu")
local Widgets = require("Widgets/Widgets")
local Teleports = require("Features/Teleports/Teleports")
local Rows = require("View/Rows")

local TeleportSettingsView = {}

local MAX_NAME = 40

local s_SafeLanding = Ref.Field(Teleports, "SafeLanding")
local s_ShowUndiscovered = Ref.Field(Teleports, "ShowUndiscovered")
local s_AutoWaypoint = Ref.Field(Teleports, "AutoWaypoint")
local s_AutoObjective = Ref.New(function() return Teleports.AutoObjective end, Teleports.SetAutoObjective)
local s_ForwardDistance = Ref.Field(Teleports, "ForwardDistance")
local s_FastTravelWait = Ref.Field(Teleports, "FastTravelWait")
local s_SortBy = Ref.Choice(Teleports, "SortBy", Teleports.Sorts)
local s_ShowDistance = Ref.Field(Teleports, "ShowDistance")
local s_ShowPanel = Ref.Field(Teleports, "ShowPanel")
local s_Spots = setmetatable({}, { __mode = "k" })
local s_SortItems = nil
local s_DistrictSource = nil
local s_DistrictItems = nil
local s_District = nil
local s_AreaSource = nil
local s_AreaItems = nil
local s_Area = nil

local function SortItems()
    if s_SortItems then return s_SortItems end

    s_SortItems = Rows.Choices(Teleports.Sorts, "teleports.sorts.", { Lower = true, Tips = true })
    return s_SortItems
end

local function DistrictItems()
    if s_DistrictSource == Teleports.Districts then return s_DistrictItems end

    s_DistrictSource = Teleports.Districts
    local values = { "" }
    s_DistrictItems = { { Label = L("teleports.district.all"), Tip = "" } }
    for _, district in ipairs(Teleports.Districts) do
        table.insert(values, district)
        table.insert(s_DistrictItems, { Label = district, Tip = "" })
    end
    s_District = Ref.Choice(Teleports, "District", values)
    return s_DistrictItems
end

local function AreaItems()
    local areas = Teleports.AreaList()
    if s_AreaSource == areas then return s_AreaItems end

    s_AreaSource = areas
    local values = { "" }
    s_AreaItems = { { Label = L("teleports.area.all"), Tip = "" } }
    for _, area in ipairs(areas) do
        table.insert(values, area)
        table.insert(s_AreaItems, { Label = area, Tip = "" })
    end
    s_Area = Ref.Choice(Teleports, "Area", values)
    return s_AreaItems
end

local function CategoryItems(entry, spot)
    local values = Teleports.CategoryChoices(spot.Category)
    if entry.CategorySource == values then return entry.CategoryItems end

    entry.CategorySource = values
    entry.CategoryItems = { { Label = L("teleports.spot.category.none"), Tip = "" } }
    for index = 2, #values do entry.CategoryItems[index] = { Label = values[index], Tip = "" } end
    entry.Category = Ref.Choice(spot, "Category", values)
    return entry.CategoryItems
end

local function SpotView(spot)
    Teleports.Watch()

    local entry = s_Spots[spot]

    Widgets.InputText(L("teleports.spot.name.label"), entry.Name, MAX_NAME, L("teleports.spot.name.placeholder"))
    Widgets.Tip(L("teleports.spot.name.tip"))

    local categories = CategoryItems(entry, spot)
    Rows.Dropdown("teleports.spot.category", entry.Category, categories)

    if Widgets.Button(L("teleports.spot.teleport.label")) then Teleports.To(spot) end
    Widgets.Tip(L("teleports.spot.teleport.tip"))

    if Widgets.HoldButton(L("teleports.spot.movehere.label")) then Teleports.MoveHere(spot) end
    Widgets.Tip(L("teleports.spot.movehere.tip"))

    if Widgets.HoldButton(L("teleports.spot.delete.label")) then
        Teleports.Delete(spot)
        Submenu.Close()
    end
    Widgets.Tip(L("teleports.spot.delete.tip"))
end

local function SpotMenu(spot)
    local entry = s_Spots[spot]
    if entry then return entry.Menu end

    entry = { Name = Ref.Field(spot, "Name") }
    entry.Menu = Submenu.Create("teleports.spot.title", function() SpotView(spot) end)
    s_Spots[spot] = entry
    return entry.Menu
end

local function List()
    Widgets.Break(L("teleports.list"))
    Rows.Dropdown("teleports.sortby", s_SortBy, SortItems())
    local districts = DistrictItems()
    Rows.Dropdown("teleports.district", s_District, districts)
    local areas = AreaItems()
    Rows.Dropdown("teleports.area", s_Area, areas)
    Rows.Toggle("teleports.showdistance", s_ShowDistance)
    Rows.Toggle("teleports.showundiscovered", s_ShowUndiscovered)

    Widgets.Break(L("teleports.panel"))
    Rows.Toggle("teleports.showpanel", s_ShowPanel)
end

local function Saved()
    Widgets.Break(L("teleports.custom.title"))
    if #Teleports.Custom == 0 then
        Widgets.ValueRow(L("teleports.custom.none"), "")
        return
    end
    Rows.Button("teleports.custom.deleteall", Teleports.DeleteAll, true)
    for _, spot in ipairs(Teleports.Custom) do
        Widgets.SubmenuButton(spot.Name, SpotMenu(spot))
        Widgets.Tip(L("teleports.custom.edittip"))
    end
end

local function View()
    Teleports.Watch()

    if Widgets.NumberActionFloat(L("teleports.forward.label"), s_ForwardDistance, 1, 100, 1, "%.0f m") then Teleports.Forward() end
    Widgets.Tip(L("teleports.forward.tip"))
    Rows.Button("teleports.up", Teleports.Up)
    Rows.Toggle("teleports.autowaypoint", s_AutoWaypoint)
    Rows.Toggle("teleports.autoobjective", s_AutoObjective)
    Rows.Toggle("teleports.safelanding", s_SafeLanding)
    Rows.SliderInt("teleports.ftwait", s_FastTravelWait, 0, 20, 1, "%d s")
    List()
    Saved()

    Widgets.Break(L("teleports.debug"))
    Rows.Button("teleports.capture", Teleports.Capture)
end

TeleportSettingsView.Menu = Submenu.Create("teleports.settings.label", View)

return TeleportSettingsView
