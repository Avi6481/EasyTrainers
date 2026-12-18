local Safe = require("Core/Safe")
local StatModifiers = require("Utils/StatModifiers")

local BreachBuffer = {
    Enabled = false,
    Amount = 2
}

local OWNER = "BreachBuffer"
local FLOOR = 4
local PENALTY = { [3] = 1, [4] = 1, [5] = 2 }

local s_Extra = 0

local function Build()
    return { { gamedataStatType.MinigameBufferExtension, gameStatModifierType.Additive, BreachBuffer.Amount + s_Extra } }
end

local function Sync(player)
    StatModifiers.SyncPlayer(OWNER, BreachBuffer.Enabled, BreachBuffer.Amount + s_Extra, player, Build)
end

local function Ours()
    for _, applied in ipairs(StatModifiers.Active()) do
        if applied.Owner == OWNER then return tonumber(applied.Key) or 0 end
    end
    return 0
end

local function Difficulty(entity)
    if not entity:IsA("Device") then return 0 end
    return EnumInt(entity:GetDevicePS():GetBackdoorAccessPoint():GetSkillCheckContainer():GetHackingSlot():GetDifficulty())
end

-- the stat counts before the game's minimum of 4 but the console adds after it, so small decks on hard boards got nothing
-- the stat gets topped up by what the minimum would swallow right before the board is sized
local function Size(entity)
    local player = Game.GetPlayer()
    if not player then return end

    local stats = Game.GetStatsSystem()
    local id = player:GetEntityID()
    local others = stats:GetStatValue(id, gamedataStatType.MinigameBufferExtension) - Ours()
    local deck = stats:GetStatValue(id, gamedataStatType.BufferSize) + player:GetBufferModifier() + others
    local penalty = PENALTY[tonumber(Safe.Call(Difficulty, entity)) or 0] or 0
    s_Extra = math.max(0, FLOOR - (deck - penalty))
    Sync(player)
end

function BreachBuffer.Initialize()
    ObserveBefore("HackingMinigameGameController", "ScaleBuffer", function(_, entity)
        if BreachBuffer.Enabled then pcall(Size, entity) end
    end)
    ObserveAfter("HackingMinigameGameController", "ScaleBuffer", function() s_Extra = 0 end)
end

function BreachBuffer.Update(player)
    Sync(player)
end

function BreachBuffer.Reset()
    s_Extra = 0
end

return BreachBuffer
