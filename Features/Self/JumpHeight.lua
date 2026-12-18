local StatModifiers = require("Utils/StatModifiers")

local JumpHeight = {
    Enabled = false,
    Multiplier = 3
}

local OWNER = "JumpHeight"

local function Build()
    return { { gamedataStatType.JumpHeight, gameStatModifierType.Multiplier, JumpHeight.Multiplier } }
end

function JumpHeight.Update(player)
    StatModifiers.SyncPlayer(OWNER, JumpHeight.Enabled and JumpHeight.Multiplier > 1, JumpHeight.Multiplier, player, Build)
end

return JumpHeight
