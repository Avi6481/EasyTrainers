local StatModifiers = require("Utils/StatModifiers")

local RunSpeed = {
    Enabled = false,
    Multiplier = 2
}

local OWNER = "RunSpeed"

local function Build()
    return { { gamedataStatType.MaxSpeed, gameStatModifierType.Multiplier, RunSpeed.Multiplier } }
end

function RunSpeed.Update(player)
    StatModifiers.SyncPlayer(OWNER, RunSpeed.Enabled and RunSpeed.Multiplier > 1, RunSpeed.Multiplier, player, Build)
end

return RunSpeed
