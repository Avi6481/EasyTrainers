local StatModifiers = require("Utils/StatModifiers")
local StatPools = require("Utils/StatPools")

local Quicksilver = {
    Enabled = false
}

local OWNER = "Quicksilver"
local REASON = "sandevistan"
local SLOWDOWN = 0.1
local FREEZE = 0.005
local HOLD = 999
local DRAIN = 1000
local FREEZE_FRAMES = 2
local REFILL_BELOW = 10
local FULL = 100
local REFILL_INTERVAL = 0.25

local s_Reason = nil
local s_NextRefill = 0
local s_Frozen = 0
local s_Stat = nil

local function Build()
    return {
        { gamedataStatType.TimeDilationSandevistanTimeScale, gameStatModifierType.Multiplier, SLOWDOWN },
        { gamedataStatType.TimeDilationSandevistanDuration, gameStatModifierType.Multiplier, DRAIN }
    }
end

local function Reason()
    s_Reason = s_Reason or CName.new(REASON)
    return s_Reason
end

local function Running()
    return Game.GetTimeSystem():IsTimeDilationActive(Reason())
end

local function TimeScale(player)
    return Game.GetStatsSystem():GetStatValue(player:GetEntityID(), gamedataStatType.TimeDilationSandevistanTimeScale)
end

local function Dilate(value)
    Game.GetTimeSystem():SetTimeDilation(Reason(), value, HOLD)
end

local function Freeze(player)
    if not Running() then
        s_Frozen = 0
        return
    end

    -- the game sets sandevistan's speed again whenever the time scale stat changes, so it gets frozen again after that
    local stat = TimeScale(player)
    if stat ~= s_Stat then
        s_Stat = stat
        s_Frozen = 0
    end
    if s_Frozen >= FREEZE_FRAMES then return end

    s_Frozen = s_Frozen + 1
    Dilate(FREEZE)
end

local function Thaw(player)
    if s_Frozen > 0 and player and Running() then Dilate(TimeScale(player)) end
    s_Frozen = 0
    s_Stat = nil
end

-- topping up every tick replayed the recharge sound over and over, the drain is slowed instead and this only refills when nearly empty
local function Refill()
    local now = os.clock()
    if now < s_NextRefill then return end
    s_NextRefill = now + REFILL_INTERVAL

    local value = StatPools.Get(gamedataStatPoolType.SandevistanCharge)
    if value and value < REFILL_BELOW then StatPools.Set(gamedataStatPoolType.SandevistanCharge, FULL) end
end

function Quicksilver.Update(player)
    StatModifiers.SyncPlayer(OWNER, Quicksilver.Enabled, true, player, Build)
    if not Quicksilver.Enabled then
        if s_Frozen > 0 then Thaw(player) end
        return
    end

    Freeze(player)
    Refill()
end

function Quicksilver.Reset()
    s_Frozen = 0
    s_Stat = nil
end

function Quicksilver.Shutdown(player)
    StatModifiers.Remove(OWNER)
    Thaw(player)
end

return Quicksilver
