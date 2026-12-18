local Safe = require("Core/Safe")

local WeaponKinds = {}

local TYPES = {
    Wea_Handgun = "Handguns",
    Wea_Revolver = "Handguns",
    Wea_SubmachineGun = "Smgs",
    Wea_AssaultRifle = "Rifles",
    Wea_Rifle = "Rifles",
    Wea_LightMachineGun = "Rifles",
    Wea_HeavyMachineGun = "Rifles",
    Wea_Shotgun = "Shotguns",
    Wea_ShotgunDual = "Shotguns",
    Wea_PrecisionRifle = "Snipers",
    Wea_SniperRifle = "Snipers",
    Wea_Katana = "Blades",
    Wea_Sword = "Blades",
    Wea_LongBlade = "Blades",
    Wea_ShortBlade = "Blades",
    Wea_Knife = "Blades",
    Wea_Machete = "Blades",
    Wea_Chainsword = "Blades",
    Wea_Axe = "Blades",
    Wea_Hammer = "Blunt",
    Wea_OneHandedClub = "Blunt",
    Wea_TwoHandedClub = "Blunt"
}

local OTHER = "Other"

local s_ByNumber = nil
local s_Known = {}

local function ByNumber()
    if s_ByNumber then return s_ByNumber end

    local map = {}
    for name, kind in pairs(TYPES) do
        local number = Safe.Call(function() return EnumInt(gamedataItemType[name]) end)
        if number then map[number] = kind end
    end
    s_ByNumber = map
    return map
end

function WeaponKinds.Of(key, weaponID)
    local known = s_Known[key]
    if known then return known end

    local number = Safe.Call(function()
        return EnumInt(TweakDBInterface.GetItemRecord(weaponID):ItemType():Type())
    end)
    if not number then return OTHER end

    local kind = ByNumber()[number] or OTHER
    s_Known[key] = kind
    return kind
end

return WeaponKinds
