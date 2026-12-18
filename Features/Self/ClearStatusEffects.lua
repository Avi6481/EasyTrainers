local Notify = require("Utils/Notify")

local ClearStatusEffects = {}

local AILMENTS = {
    "Bleeding", "Blind", "Burning", "Crippled", "EMP", "Electrocuted",
    "Exhausted", "Overheat", "Pain", "Poisoned", "Stunned", "Wounded"
}

local DEAF = {
    "BaseStatusEffect.Deaf",
    "BaseStatusEffect.HearingImpaired",
    "BaseStatusEffect.SeverelyHearingImpaired"
}

local s_Pending = false
local s_DeafIDs = nil

function ClearStatusEffects.Request()
    s_Pending = true
end

local function DeafIDs()
    if s_DeafIDs then return s_DeafIDs end

    s_DeafIDs = {}
    for _, name in ipairs(DEAF) do table.insert(s_DeafIDs, TweakDBID.new(name)) end
    return s_DeafIDs
end

-- clearing the whole deafened type also stripped braindance and swim tube effects, so only the deaf ones go, by id
local function ClearDeaf(effects, entityID)
    local removed = false
    for _, id in ipairs(DeafIDs()) do
        if effects:HasStatusEffect(entityID, id) and effects:RemoveStatusEffect(entityID, id) then removed = true end
    end
    return removed
end

local function Run(player)
    local effects = Game.GetStatusEffectSystem()
    if not effects then return 0 end

    local entityID = player:GetEntityID()
    local count = 0
    for _, ailment in ipairs(AILMENTS) do
        if effects:RemoveAllStatusEffectOfType(entityID, gamedataStatusEffectType[ailment]) then count = count + 1 end
    end
    if ClearDeaf(effects, entityID) then count = count + 1 end
    return count
end

function ClearStatusEffects.Update(player)
    if not s_Pending then return end
    s_Pending = false

    local count = Run(player)
    if count > 0 then
        Notify.Success(tip("notify.self.cleared", { count = count }))
    else
        Notify.Info(L("notify.self.nothingtoclear"))
    end
end

function ClearStatusEffects.Reset()
    s_Pending = false
end

return ClearStatusEffects
