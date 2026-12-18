local StatModifiers = require("Utils/StatModifiers")

local FasterUploads = {
    Enabled = false,
    Percent = 50
}

local OWNER = "FasterUploads"
local MAX_CUT = 0.99

local function Build()
    -- the game only uses the cut while it's under 1, so 100% did nothing
    local cut = math.min(FasterUploads.Percent / 100, MAX_CUT)
    return {
        { gamedataStatType.QuickHackUploadTimeDecrease, gameStatModifierType.Additive, cut },
        { gamedataStatType.QuickHackQueueUploadTimeDecrease, gameStatModifierType.Additive, cut }
    }
end

function FasterUploads.Update(player)
    StatModifiers.SyncPlayer(OWNER, FasterUploads.Enabled, FasterUploads.Percent, player, Build)
end

return FasterUploads
