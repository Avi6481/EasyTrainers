local Safe = require("Core/Safe")
local Player = require("Utils/Player")
local StatModifiers = require("Utils/StatModifiers")

local GodMode = {
    Enabled = false
}

local OWNER = "GodMode"
local SOURCE = "EasyTrainer"
local IMMUNITIES = {
    "BleedingImmunity", "BlindImmunity", "BurningImmunity", "ElectrocuteImmunity",
    "EMPImmunity", "PoisonImmunity", "StunImmunity"
}

local Try = Safe.Tracker()

local s_Source = nil

-- only stats here, the game never saves these. the old god mode entry got written into saves and stayed on after the trainer was gone
local function Build()
    local entries = { { gamedataStatType.IsInvulnerable, gameStatModifierType.Additive, 1 } }
    for _, stat in ipairs(IMMUNITIES) do
        table.insert(entries, { gamedataStatType[stat], gameStatModifierType.Additive, 1 })
    end
    return entries
end

local function Source()
    s_Source = s_Source or CName.new(SOURCE)
    return s_Source
end

local function AddEntry(target)
    Game.GetGodModeSystem():AddGodMode(target:GetEntityID(), gameGodModeType.Invulnerable, Source())
end

local function ClearEntry(target)
    Game.GetGodModeSystem():ClearGodMode(target:GetEntityID(), Source())
end

-- a car blowing up kills whoever is inside without checking the stat, so the real entry goes in just for this call and comes out right after
local function KillPassengers(_, instigator, wrapped)
    local player = GodMode.Enabled and Game.GetPlayer() or nil
    local added = player ~= nil and Try("God mode car entry", AddEntry, player)
    Try("Car passengers", wrapped, instigator)
    if added then Try("God mode car entry", ClearEntry, player) end
end

-- older versions wrote god mode into the save, this takes it back out on load
function GodMode.Repair(player)
    local main = Player.Main()
    if player then Try("God mode repair", ClearEntry, player) end
    if main and not Player.Same(main, player) then Try("God mode repair", ClearEntry, main) end
end

function GodMode.Initialize()
    Override("VehicleComponent", "KillPassengers", KillPassengers)
end

function GodMode.Update(player)
    StatModifiers.SyncPlayer(OWNER, GodMode.Enabled, true, player, Build)
end

return GodMode
