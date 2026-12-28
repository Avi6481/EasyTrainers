local Language = require("Core/Language")
local Doc = require("View/Doc")
local Garage = require("Features/Vehicles/Garage")

local VehicleInfo = {}

local Row = Doc.Rows("vehicles.info.")

local s_Docs = setmetatable({}, { __mode = "k" })

local function Build(vehicle, unlocked)
    local doc = Doc.New(vehicle.Manufacturer, vehicle.Name)

    Row(doc, "class", Language.TranslateCategory(vehicle.Class))
    Row(doc, "affiliation", Language.TranslateCategory(vehicle.Faction))
    Row(doc, "year", vehicle.Year)
    Row(doc, "horsepower", vehicle.Horsepower and string.format("%d", vehicle.Horsepower))
    Row(doc, "mass", vehicle.Mass and string.format("%d kg", vehicle.Mass))
    Row(doc, "drive", vehicle.Drive)
    Row(doc, "source", L(vehicle.AddOn and "vehicles.info.addon" or "vehicles.info.basegame"))
    table.insert(doc, {
        Kind = "Row",
        Label = L("vehicles.info.paint"),
        Value = L(vehicle.Paintable and "vehicles.info.paintable" or "vehicles.info.notpaintable"),
        Tone = vehicle.Paintable and "Text" or "Soft"
    })
    table.insert(doc, {
        Kind = "Row",
        Label = L("vehicles.info.garage"),
        Value = L(unlocked and "vehicles.info.ingarage" or "vehicles.info.notingarage"),
        Tone = unlocked and "Strong" or "Soft"
    })

    if vehicle.Description then Doc.Text(doc, vehicle.Description, "Soft") end
    Doc.Text(doc, vehicle.Id, "Dim")
    return doc
end

function VehicleInfo.Get(vehicle)
    local unlocked = Garage.IsUnlocked(vehicle)
    local cached = s_Docs[vehicle]
    if cached and cached.Unlocked == unlocked then return cached.Doc end

    cached = { Unlocked = unlocked, Doc = Build(vehicle, unlocked) }
    s_Docs[vehicle] = cached
    return cached.Doc
end

return VehicleInfo
