local StatModifiers = require("Utils/StatModifiers")
local Weapon = require("Utils/Weapon")
local HeldStats = require("Features/Weapons/HeldStats")

local ElementalRounds = {
    Type = 1
}

ElementalRounds.Types = { "none", "burn", "shock", "poison", "bleed", "all" }

local OWNERS = HeldStats.Owners("ElementalRounds")
local NONE = 1
local BURN = 2
local SHOCK = 3
local POISON = 4
local BLEED = 5
local ALL = 6
local RATE = 100

local s_Type = NONE

local function Picked()
    local kind = math.floor(tonumber(ElementalRounds.Type) or NONE)
    if kind < NONE or kind > ALL then return NONE end
    return kind
end

local function WeaponStats()
    local stat = gamedataStatType
    local add = gameStatModifierType.Additive
    local all = s_Type == ALL
    local list = {}
    if all or s_Type == BURN then table.insert(list, { stat.BurningApplicationRate, add, RATE }) end
    if all or s_Type == SHOCK then table.insert(list, { stat.ElectrocutedApplicationRate, add, RATE }) end
    if all or s_Type == POISON then table.insert(list, { stat.PoisonedApplicationRate, add, RATE }) end
    if all or s_Type == BLEED then table.insert(list, { stat.BleedingApplicationRate, add, RATE }) end
    return list
end

local function Hand(owner, hand)
    local on = s_Type ~= NONE and hand.StatsID ~= nil
    StatModifiers.Sync(owner, on, on and (hand.Key .. "#" .. s_Type) or nil, hand.StatsID, WeaponStats)
end

function ElementalRounds.Update()
    s_Type = Picked()
    Hand(OWNERS.Right, Weapon.Right)
    Hand(OWNERS.Left, Weapon.Left)
end

return ElementalRounds
