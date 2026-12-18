local Math = require("Utils/Math")

local EspOptions = {
    People = false,
    PeopleRange = 60,
    Devices = false,
    DeviceRange = 40,
    Items = false,
    ItemRange = 25,
    Props = false,
    PropRange = 30,
    Cars = false,
    CarRange = 50,
    Quests = false,
    QuestRange = 100,

    Who = "Enemies",
    PeopleMost = 12,
    PeopleOutline = true,
    Frame = "Off",
    Line = false,
    Edge = false,
    PeopleLabels = true,
    Name = true,
    Level = true,
    Health = true,
    Weapon = true,
    State = true,

    Rarity = "Any",
    IconicOnly = false,
    HideScanned = true,
    LootMost = 12,
    LootOutline = true,
    LootLabels = true,
    LootType = true,
    LootWeapons = true,
    LootWear = true,
    LootUse = true,
    LootJunk = true,
    LootCraft = true,
    LootShards = true,

    PropMost = 16,
    PropOutline = true,
    PropLabels = true,
    PropState = true,
    PropDoors = true,
    PropScreens = true,
    PropAccess = true,
    PropBoom = true,
    PropNoise = true,
    PropVending = true,
    PropTravel = true,
    PropStash = true,
    PropBoxes = true,
    PropClues = true,
    PropRest = false,

    TextSize = 100,
    Background = true,
    ThemeColours = false,
    Distance = true,
    Fade = true,
    HideWhen = "Never"
}

EspOptions.Whos = { "Fighting", "Enemies", "Everyone" }
EspOptions.Frames = { "Off", "Corners", "Box" }
EspOptions.Rarities = { "Any", "Uncommon", "Rare", "Epic", "Legendary" }
EspOptions.Hides = { "Never", "Scanning", "Aiming", "Both" }
EspOptions.LootKinds = { "LootWeapons", "LootWear", "LootUse", "LootJunk", "LootCraft", "LootShards" }
EspOptions.PropKinds = {
    "PropDoors", "PropScreens", "PropAccess", "PropBoom", "PropNoise", "PropVending",
    "PropTravel", "PropStash", "PropBoxes", "PropClues", "PropRest"
}

EspOptions.Keys = {
    "People", "PeopleRange", "Devices", "DeviceRange", "Items", "ItemRange", "Props", "PropRange",
    "Cars", "CarRange", "Quests", "QuestRange",
    "Who", "PeopleMost", "PeopleOutline", "Frame", "Line", "Edge",
    "PeopleLabels", "Name", "Level", "Health", "Weapon", "State",
    "Rarity", "IconicOnly", "HideScanned", "LootMost", "LootOutline", "LootLabels", "LootType",
    "LootWeapons", "LootWear", "LootUse", "LootJunk", "LootCraft", "LootShards",
    "PropMost", "PropOutline", "PropLabels", "PropState",
    "PropDoors", "PropScreens", "PropAccess", "PropBoom", "PropNoise", "PropVending",
    "PropTravel", "PropStash", "PropBoxes", "PropClues", "PropRest",
    "TextSize", "Background", "ThemeColours", "Distance", "Fade", "HideWhen"
}

EspOptions.Ranges = {
    PeopleRange = { 10, 150 },
    DeviceRange = { 10, 100 },
    ItemRange = { 5, 100 },
    PropRange = { 5, 100 },
    CarRange = { 10, 150 },
    QuestRange = { 10, 200 },
    PeopleMost = { 1, 24 },
    LootMost = { 1, 24 },
    PropMost = { 1, 32 },
    TextSize = { 60, 180 }
}

EspOptions.Now = { LootKinds = {}, PropKinds = {} }

local DEFAULTS = {}
for _, key in ipairs(EspOptions.Keys) do DEFAULTS[key] = EspOptions[key] end

local s_Last = {}

local function Number(key)
    local range = EspOptions.Ranges[key]
    return Math.Clamp(tonumber(EspOptions[key]) or DEFAULTS[key], range[1], range[2])
end

local function Pick(list, key)
    local value = EspOptions[key]
    for index, entry in ipairs(list) do
        if entry == value then return index - 1 end
    end
    for index, entry in ipairs(list) do
        if entry == DEFAULTS[key] then return index - 1 end
    end
    return 0
end

local function On(key)
    return EspOptions[key] == true
end

function EspOptions.Refresh()
    local now = EspOptions.Now
    now.People, now.Devices, now.Items = On("People"), On("Devices"), On("Items")
    now.Props, now.Cars, now.Quests = On("Props"), On("Cars"), On("Quests")
    now.PeopleRange, now.DeviceRange, now.ItemRange = Number("PeopleRange"), Number("DeviceRange"), Number("ItemRange")
    now.PropRange, now.CarRange, now.QuestRange = Number("PropRange"), Number("CarRange"), Number("QuestRange")

    now.Who = Pick(EspOptions.Whos, "Who")
    now.PeopleMost = math.floor(Number("PeopleMost") + 0.5)
    now.PeopleOutline, now.Frame = On("PeopleOutline"), Pick(EspOptions.Frames, "Frame")
    now.Line, now.Edge = On("Line"), On("Edge")
    now.PeopleLabels, now.Name, now.Level = On("PeopleLabels"), On("Name"), On("Level")
    now.Health, now.Weapon, now.State = On("Health"), On("Weapon"), On("State")

    now.Rarity = Pick(EspOptions.Rarities, "Rarity")
    now.IconicOnly, now.HideScanned = On("IconicOnly"), On("HideScanned")
    now.LootMost = math.floor(Number("LootMost") + 0.5)
    now.LootOutline, now.LootLabels, now.LootType = On("LootOutline"), On("LootLabels"), On("LootType")
    for index, key in ipairs(EspOptions.LootKinds) do now.LootKinds[index - 1] = On(key) end

    now.PropMost = math.floor(Number("PropMost") + 0.5)
    now.PropOutline, now.PropLabels, now.PropState = On("PropOutline"), On("PropLabels"), On("PropState")
    for index, key in ipairs(EspOptions.PropKinds) do now.PropKinds[index - 1] = On(key) end

    now.Size = Number("TextSize") / 100
    now.Background, now.ThemeColours = On("Background"), On("ThemeColours")
    now.Distance, now.Fade = On("Distance"), On("Fade")
    now.HideWhen = Pick(EspOptions.Hides, "HideWhen")
    return now
end

function EspOptions.Changed()
    local changed = false
    for _, key in ipairs(EspOptions.Keys) do
        if s_Last[key] ~= EspOptions[key] then
            s_Last[key] = EspOptions[key]
            changed = true
        end
    end
    return changed
end

function EspOptions.Forget()
    s_Last = {}
end

function EspOptions.Restore()
    for key, value in pairs(DEFAULTS) do EspOptions[key] = value end
end

return EspOptions
