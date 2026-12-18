local StatModifiers = require("Utils/StatModifiers")

local QuickhackSpread = {
    Enabled = false,
    Amount = 3
}

local OWNER = "QuickhackSpread"

local function Build()
    return {
        { gamedataStatType.QuickHackSpreadNumber, gameStatModifierType.Additive, QuickhackSpread.Amount }
    }
end

function QuickhackSpread.Update(player)
    StatModifiers.SyncPlayer(OWNER, QuickhackSpread.Enabled, QuickhackSpread.Amount, player, Build)
end

return QuickhackSpread
