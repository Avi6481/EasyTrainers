local StatModifiers = require("Utils/StatModifiers")

local DodgeChance = {
    Enabled = false,
    Percent = 50
}

local OWNER = "DodgeChance"

local function Build()
    return { { gamedataStatType.Evasion, gameStatModifierType.Additive, DodgeChance.Percent } }
end

function DodgeChance.Update(player)
    StatModifiers.SyncPlayer(OWNER, DodgeChance.Enabled, DodgeChance.Percent, player, Build)
end

return DodgeChance
