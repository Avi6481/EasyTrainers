local StatModifiers = require("Utils/StatModifiers")

local MeleeResistance = {
    Enabled = false,
    Percent = 50
}

local OWNER = "MeleeResistance"

local function Build()
    return {
        { gamedataStatType.MeleeResistance, gameStatModifierType.Additive, MeleeResistance.Percent }
    }
end

function MeleeResistance.Update(player)
    StatModifiers.SyncPlayer(OWNER, MeleeResistance.Enabled, MeleeResistance.Percent, player, Build)
end

return MeleeResistance
