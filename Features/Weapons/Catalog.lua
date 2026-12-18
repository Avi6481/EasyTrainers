local Logger = require("Core/Logger")
local Safe = require("Core/Safe")
local GameText = require("Utils/GameText")
local List = require("Utils/List")
local Records = require("Utils/Records")

local Catalog = {
    Loaded = false,
    Version = 0,
    All = {},
    ByRecord = {},
    Types = {},
    ByType = {},
    Iconic = {},
    Wall = {},
    WallSlots = 0
}

Catalog.CLASSES = { "Power", "Tech", "Smart", "Blade", "Blunt" }

local STANDARD = "Standard"
local UNLISTED = "Unlisted"
local RANGED = "Ranged"
local MISCELLANEOUS = "Miscellaneous"

local TIER_WEIGHTS = {
    iconic = 9,
    ["legendary++"] = 8,
    ["legendary+"] = 7,
    legendary = 6,
    epic = 5,
    rare = 4,
    uncommon = 3,
    common = 2,
    base = 1
}

local TYPES = {
    { "chainsword", "Chainsword" },
    { "rifle assault", "Assault Rifle" },
    { "rifle precision", "Precision Rifle" },
    { "handgun", "Handgun" },
    { "revolver", "Revolver" },
    { "smg", "SMG" },
    { "sniper", "Sniper" },
    { "shotgun", "Shotgun" },
    { "lmg", "LMG" },
    { "hmg", "Heavy Machine Gun" },
    { "katana", "Katana" },
    { "machete", "Machete" },
    { "knife", "Knife" },
    { "blade", "Blade" },
    { "blunt", "Blunt" },
    { "cyberware", "Cyberware Melee" },
    { "meleeweapon", "Melee" }
}

local TIERS = {
    { "legendaryplusplus", "Legendary++" },
    { "legendaryplus", "Legendary+" },
    { "legendary", "Legendary" },
    { "epic", "Epic" },
    { "uncommon", "Uncommon" },
    { "rare", "Rare" },
    { "common", "Common" },
    { "base", "Base" }
}

local EVOLUTIONS = { Power = "Power", Smart = "Smart", Tech = "Tech", Blade = "Blade", Blunt = "Blunt" }

local CLASS_TAGS = {
    { "smartweapon", "Smart" },
    { "techweapon", "Tech" },
    { "powerweapon", "Power" }
}

local WALL_IDS = {
    { "Preset_Carnage_Mox", "Preset_Carnage_Mox_Epic", "Preset_Carnage_Mox_Legendary" },
    { "Preset_Silverhand_3516" },
    { "Preset_Katana_Saburo", "Preset_Katana_Saburo_Epic", "Preset_Katana_Saburo_Legendary" },
    { "Preset_Katana_Takemura", "Preset_Katana_Takemura_Legendary" },
    { "Preset_Grad_Panam", "Preset_Grad_Panam_Epic", "Preset_Grad_Panam_Legendary" },
    { "Preset_Nue_Jackie", "Preset_Nue_Jackie_Epic", "Preset_Nue_Jackie_Legendary" },
    { "mq007_skippy", "mq007_skippy_post_quest" },
    { "Preset_Liberty_Dex", "Preset_Liberty_Dex_Epic", "Preset_Liberty_Dex_Legendary" },
    { "Preset_Overture_Kerry", "Preset_Overture_Kerry_Epic", "Preset_Overture_Kerry_Legendary" },
    { "Preset_Overture_River", "Preset_Overture_River_Legendary", "sq029_rivers_gun" }
}

local WALL_TAGS = {
    "Tactician_Dino", "Katana_Wakako", "Liberty_Padre", "Neurotoxin_Knife_Iconic", "Punk_Knife_Iconic", "Tanto_Saburo",
    "Sasquatch_Hammer", "Katana_E3", "Lexington_Shooting_Competition", "Lexington_Wilson", "Zhuo_Eight_Star", "Ajax_Moron",
    "Burya_Comrade", "Copperhead_Genesis", "Dian_Yinglong", "Igla_Sovereign", "Nekomata_Breakthrough", "Pulsar_Buzzsaw",
    "Tactician_Headsman", "Butchers_Knife_Iconic", "King_Gun_Iconic", "Witcher_Sihil_Iconic", "Witcher_Knife"
}

local WALL_COPIES = {
    "Items.Common_", "Items.Uncommon_", "Items.Rare_", "Items.Epic_", "Items.Legendary_",
    "Items.Weak_", "Items.Avg_", "Items.Normal_", "Items.Hard_", "Items.VHard_"
}

local s_WallById = {}
for slot, group in ipairs(WALL_IDS) do
    for _, id in ipairs(group) do s_WallById["Items." .. id] = slot end
end

local s_WallByTag = {}
for index, tag in ipairs(WALL_TAGS) do s_WallByTag[tag:lower()] = #WALL_IDS + index end

local s_Manufacturers = {}

local function Match(patterns, text)
    for _, pattern in ipairs(patterns) do
        if text:find(pattern[1], 1, true) then return pattern[2] end
    end
    return nil
end

local function TypeOf(list, set)
    for _, pattern in ipairs(TYPES) do
        for _, tag in ipairs(list) do
            if tag:find(pattern[1], 1, true) then return pattern[2] end
        end
    end
    return set.rangedweapon and RANGED or MISCELLANEOUS
end

local function TierOf(id, record)
    local quality = Safe.Call(function() return record:Quality():Type().value end)
    quality = type(quality) == "string" and quality:lower() or ""

    local tier = Match(TIERS, quality) or Match(TIERS, id:lower())
    if tier then return tier end
    if quality == "" then return STANDARD end
    return quality:sub(1, 1):upper() .. quality:sub(2)
end

local function ClassOf(record, set)
    local evolution = Safe.Call(function() return record:Evolution():Type().value end)
    if evolution and EVOLUTIONS[evolution] then return EVOLUTIONS[evolution] end

    for _, pattern in ipairs(CLASS_TAGS) do
        if set[pattern[1]] then return pattern[2] end
    end
    return nil
end

local function ManufacturerOf(record)
    local name = Safe.Call(function() return record:Manufacturer():Name() end)
    if type(name) ~= "string" or name == "" then return UNLISTED end

    local shown = s_Manufacturers[name]
    if shown then return shown end

    shown = GameText.Get(name, name)
    if shown == "" or shown == GameText.MISSING then shown = UNLISTED end
    s_Manufacturers[name] = shown
    return shown
end

function Catalog.Weight(tier)
    return TIER_WEIGHTS[tostring(tier or ""):lower()] or 0
end

local function WallSlot(id, list)
    for _, prefix in ipairs(WALL_COPIES) do
        if id:sub(1, #prefix) == prefix then return nil end
    end
    if s_WallById[id] then return s_WallById[id] end
    for _, tag in ipairs(list) do
        if s_WallByTag[tag] then return s_WallByTag[tag] end
    end
    return nil
end

local function Build(id, record, name, list, set)
    local tier = TierOf(id, record)
    local iconic = set.iconicweapon == true
    local slot = WallSlot(id, list)

    return {
        Id = id,
        Name = name,
        Order = name:lower(),
        Search = (name .. " " .. id):lower(),
        Type = TypeOf(list, set),
        Tier = tier,
        Class = ClassOf(record, set),
        Manufacturer = ManufacturerOf(record),
        Iconic = iconic,
        Wall = slot ~= nil,
        Slot = slot,
        Weight = iconic and TIER_WEIGHTS.iconic or Catalog.Weight(tier),
        Description = nil,
        Resolved = false
    }
end

local function Group(weapon)
    local list = Catalog.ByType[weapon.Type]
    if not list then
        list = {}
        Catalog.ByType[weapon.Type] = list
        table.insert(Catalog.Types, weapon.Type)
    end
    table.insert(list, weapon)
    if weapon.Iconic then table.insert(Catalog.Iconic, weapon) end
    if weapon.Wall then table.insert(Catalog.Wall, weapon) end
end

local function Listed(record)
    local id = Records.Id(record)
    if not id or not id:find("^Items%.") or Catalog.ByRecord[id] then return nil end

    local list, set = Records.LowerTags(record)
    -- quest copies like the q115 guns and king's gun could be added but never removed again
    if set.quest then return nil end

    local name = GameText.RecordName(record)
    if not name then return nil end
    return Build(id, record, name, list, set)
end

local function CountSlots()
    local seen, count = {}, 0
    for _, weapon in ipairs(Catalog.Wall) do
        if not seen[weapon.Slot] then
            seen[weapon.Slot] = true
            count = count + 1
        end
    end
    return count
end

function Catalog.Load()
    Catalog.Loaded = true
    Catalog.All = {}
    Catalog.ByRecord = {}
    Catalog.Types = {}
    Catalog.ByType = {}
    Catalog.Iconic = {}
    Catalog.Wall = {}
    s_Manufacturers = {}

    for _, record in ipairs(TweakDB:GetRecords("gamedataWeaponItem_Record") or {}) do
        local weapon = Listed(record)
        if weapon then
            table.insert(Catalog.All, weapon)
            Catalog.ByRecord[weapon.Id] = weapon
        end
    end

    table.sort(Catalog.All, List.ByOrderId)
    for _, weapon in ipairs(Catalog.All) do Group(weapon) end
    table.sort(Catalog.Types)
    Catalog.WallSlots = CountSlots()
    Catalog.Version = Catalog.Version + 1

    Logger.Log(string.format("Weapons: %d weapons, %d types, %d iconic, %d stash wall in %d slots",
        #Catalog.All, #Catalog.Types, #Catalog.Iconic, #Catalog.Wall, Catalog.WallSlots))
end

function Catalog.Resolve(weapon)
    if not weapon or weapon.Resolved then return end
    weapon.Resolved = true

    local record = TweakDB:GetRecord(weapon.Id)
    if not record then
        weapon.Description = ""
        return
    end

    weapon.Description = GameText.RecordDescription(record)
end

return Catalog
