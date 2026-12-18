local Logger = require("Core/Logger")
local Safe = require("Core/Safe")
local GameText = require("Utils/GameText")
local Records = require("Utils/Records")

local Catalog = {
    Loaded = false,
    Injected = false,
    Version = 0,
    All = {},
    Browsable = {},
    ById = {},
    ByKey = {},
    Original = {}
}

Catalog.CLASSES = {
    "Hypercars", "Sports", "Motorcycles", "Executive", "Economy",
    "SUV & Off-Road", "Utility & Pickups", "Police & Emergency", "Heavy & Special", "Other"
}

local GARAGE_LIST = "Vehicle.vehicle_list.list"
local NO_AFFILIATION = "No Affiliation"
local UNLISTED = "Unlisted"

local FACTIONS = {
    { "maxtac", "Maxtac" },
    { "tyger", "Tyger Claws" },
    { "maelstrom", "Maelstrom" },
    { "voodoo", "Voodoo Boys" },
    { "netwatch", "NetWatch" },
    { "militech", "Militech" },
    { "barghest", "Barghest" },
    { "valentino", "Valentinos" },
    { "scavenger", "Scavs" },
    { "sixth", "Sixth Street" },
    { "arasaka", "Arasaka" },
    { "animal", "Animals" },
    { "nomad", "Nomads" },
    { "ncpd", "Police" },
    { "mox", "Moxes" },
    { "player", "Player" }
}

local function TypeName(record)
    local kind = Safe.Call(function() return record:Type() end)
    return kind and Safe.Call(function() return kind:EnumName() end) or nil
end

local function Has(text, ...)
    for _, word in ipairs({ ... }) do
        if text:find(word, 1, true) then return true end
    end
    return false
end

local function Class(record, id, name, tags)
    local lower = id:lower()
    local all = table.concat(tags, " "):lower() .. " " .. lower .. " " .. name:lower()
    local kind = TypeName(record)

    if Has(lower, "police", "border", "maxtac") then return "Police & Emergency" end
    if kind == "Bike" or Has(all, "motorcycle", "sportbike", "motorbike") or Has(lower, "_bike") then return "Motorcycles" end
    if kind == "Panzer" or Has(lower, "basilisk", "coach", "missile", "bmf", "panzer") then return "Heavy & Special" end
    if Has(lower, "caliburn", "aerondight", "outlaw") then return "Hypercars" end
    if Has(lower, "standard25", "pickup", "columbus", "utility", "truck", "van") then return "Utility & Pickups" end
    if Has(lower, "alvarado", "cortes", "deleon", "delamain", "thrax") then return "Executive" end
    if Has(lower, "standard3", "mackinaw", "merrimac", "emperor") or Has(all, "offroad", "nomad") then return "SUV & Off-Road" end
    if Has(lower, "sport1", "sport2") or all:match("%f[%a]sport%f[%A]") then return "Sports" end
    if Has(lower, "standard1", "standard2", "maimai", "galena", "hella", "supron") then return "Economy" end
    if all:match("%f[%a]utility%d*%f[%A]") then return "Utility & Pickups" end
    return "Other"
end

local function Faction(record, id)
    local affiliation = Safe.Call(function() return record:Affiliation() end)
    local key = affiliation and Safe.Call(function() return affiliation:LocalizedName() end)
    local name = key and GameText.FromName(key, nil)
    if name and name ~= "" and name ~= NO_AFFILIATION and name ~= GameText.MISSING then return name end

    local lower = id:lower()
    for _, pattern in ipairs(FACTIONS) do
        if lower:find(pattern[1], 1, true) then return pattern[2] end
    end
    return NO_AFFILIATION
end

local function Manufacturer(record)
    local manufacturer = Safe.Call(function() return record:Manufacturer() end)
    local name = manufacturer and Safe.Call(function() return manufacturer:EnumName() end)
    if not name or name == "" then return UNLISTED end
    return name
end

local s_Listed = nil

local function Lore(record)
    local ui = Safe.Call(function() return record:VehicleUIData() end)
    if not ui then return {} end

    local year = Safe.Call(function() return ui:ProductionYear() end)
    return {
        Description = GameText.Get(Safe.Call(function() return ui:Info() end), nil),
        Drive = GameText.Get(Safe.Call(function() return ui:DriveLayout() end), nil),
        Horsepower = tonumber(Safe.Call(function() return ui:Horsepower() end)),
        Mass = tonumber(Safe.Call(function() return ui:Mass() end)),
        Year = year and tostring(year) or nil
    }
end

local function Vanilla(id)
    return id:match("^Vehicle%.v_") ~= nil or id:match("^Vehicle%.vcd") ~= nil
end

local function Aerial(lower)
    return lower:find("_av_", 1, true) ~= nil or lower:match("^vehicle%.av_") ~= nil or lower:match("_av$") ~= nil
end

local function Dealer(id)
    local price = TweakDB:GetFlat(id .. ".dealerPrice")
    local variants = TweakDB:GetFlat(id .. ".dealerVariants")
    local part = TweakDB:GetFlat(id .. ".dealerPartName")
    return (type(price) == "number" and price > 0)
        or (type(variants) == "table" and #variants > 0)
        or (type(part) == "string" and part ~= "")
end

local function DealerVariants(id)
    local variants = {}
    local data = TweakDB:GetFlat(id .. ".dealerVariants")
    for _, value in ipairs(type(data) == "table" and data or {}) do
        local variant = type(value) == "string" and value or Safe.Call(function() return value.value end)
        if variant then table.insert(variants, variant) end
    end
    return variants
end

local function ReadGarageList()
    local list = TweakDB:GetFlat(TweakDBID.new(GARAGE_LIST))
    local listed = {}
    local original = {}
    for _, id in ipairs(type(list) == "table" and list or {}) do
        local value = Safe.Call(function() return id.value end)
        if value then listed[value] = true end
        original[Records.Key(id)] = true
    end
    return type(list) == "table" and list or nil, listed, original
end

local function Build(id, record, name, addOn)
    local tags = Records.Tags(record)
    local lore = Lore(record)
    local manufacturer = Manufacturer(record)
    local faction = Faction(record, id)

    local vehicle = {
        Id = id,
        Key = Records.Key(TweakDBID.new(id)),
        Name = name,
        Manufacturer = manufacturer,
        Class = Class(record, id, name, tags),
        Faction = faction,
        Year = lore.Year,
        Horsepower = lore.Horsepower,
        Mass = lore.Mass,
        Drive = lore.Drive,
        Description = lore.Description,
        AddOn = addOn,
        Paintable = Safe.Call(function() return record:HasVisualCustomization() end) == true,
        Player = faction == "Player" or id:lower():find("_player", 1, true) ~= nil,
        Variants = {}
    }
    vehicle.Search = table.concat({ name, manufacturer, id }, " "):lower()
    return vehicle
end

local function Wanted(id, record, listed)
    if Catalog.ById[id] or Aerial(id:lower()) then return false end

    if Vanilla(id) then
        if Manufacturer(record) == UNLISTED then return false end
        local year = Lore(record).Year
        return not (year and year:lower():find("lockey", 1, true))
    end
    return Dealer(id) or listed[id] == true
end

local function Add(vehicle)
    table.insert(Catalog.All, vehicle)
    Catalog.ById[vehicle.Id] = vehicle
    Catalog.ByKey[vehicle.Key] = vehicle
end

local function AddVariants(vehicle)
    for _, variantId in ipairs(DealerVariants(vehicle.Id)) do
        local record = not Catalog.ById[variantId] and TweakDB:GetRecord(variantId)
        local name = record and GameText.RecordName(record)
        if name then
            local variant = Build(variantId, record, name, true)
            variant.Parent = vehicle
            table.insert(vehicle.Variants, variant)
            Add(variant)
        end
    end
end

local function Inject(list)
    if not list then return 0 end

    local present = {}
    for _, id in ipairs(list) do
        local value = Safe.Call(function() return id.value end)
        if value then present[value] = true end
    end

    local added = 0
    for _, vehicle in ipairs(Catalog.All) do
        if not present[vehicle.Id] then
            table.insert(list, TweakDBID.new(vehicle.Id))
            present[vehicle.Id] = true
            added = added + 1
        end
    end
    if added > 0 then TweakDB:SetFlat(TweakDBID.new(GARAGE_LIST), list) end
    return added
end

local function ByName(first, second)
    return first.Name:lower() < second.Name:lower()
end

function Catalog.Load()
    Catalog.Loaded = true
    Catalog.All = {}
    Catalog.Browsable = {}
    Catalog.ById = {}
    Catalog.ByKey = {}

    local list, listed, original = ReadGarageList()
    if not s_Listed then
        s_Listed = listed
        Catalog.Original = original
    end
    listed = s_Listed
    for _, record in ipairs(TweakDB:GetRecords("gamedataVehicle_Record") or {}) do
        local id = Records.Id(record)
        local name = id and Wanted(id, record, listed) and GameText.RecordName(record)
        if name then
            local vehicle = Build(id, record, name, not Vanilla(id))
            Add(vehicle)
            table.insert(Catalog.Browsable, vehicle)
            if vehicle.AddOn then AddVariants(vehicle) end
        end
    end

    table.sort(Catalog.Browsable, ByName)
    local injected = Inject(list)
    Catalog.Injected = Catalog.Injected or injected > 0
    Catalog.Version = Catalog.Version + 1

    local addOns = 0
    for _, vehicle in ipairs(Catalog.Browsable) do
        if vehicle.AddOn then addOns = addOns + 1 end
    end
    Logger.Log(string.format("Vehicles: %d vehicles (%d add-on), %d in total with variants, %d added to the garage list",
        #Catalog.Browsable, addOns, #Catalog.All, injected))
end

function Catalog.IsOriginal(record)
    return Catalog.Original[Records.Key(record)] == true
end

return Catalog
