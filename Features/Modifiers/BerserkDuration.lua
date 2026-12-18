local StatModifiers = require("Utils/StatModifiers")

local BerserkDuration = {
    Enabled = false,
    Multiplier = 2
}

local OWNER = "BerserkDuration"

local function Build()
    return {
        { gamedataStatType.BerserkDurationBase, gameStatModifierType.Multiplier, BerserkDuration.Multiplier }
    }
end

function BerserkDuration.Update(player)
    StatModifiers.SyncPlayer(OWNER, BerserkDuration.Enabled, BerserkDuration.Multiplier, player, Build)
end

return BerserkDuration
