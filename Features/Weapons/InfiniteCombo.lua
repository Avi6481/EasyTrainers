local HeldStats = require("Features/Weapons/HeldStats")

local InfiniteCombo = {
    Enabled = false
}

local OWNERS = HeldStats.Owners("InfiniteCombo")

local function ComboStats()
    local stat = gamedataStatType
    local add = gameStatModifierType.Additive
    return {
        { stat.CanWeaponInfinitlyCombo, add, 1 },
        { stat.CanMeleeInfinitelyCombo, add, 1 }
    }
end

function InfiniteCombo.Update(player)
    -- with one stat on the weapon and the other on the player it only worked on fists, so both stats go on both
    HeldStats.Weapon(OWNERS, InfiniteCombo.Enabled, ComboStats)
    HeldStats.Player(OWNERS, InfiniteCombo.Enabled, player, ComboStats)
end

return InfiniteCombo
