local Safe = require("Core/Safe")
local Format = require("Features/Misc/Overlays/Format")

local HitMeter = {}

local FIGHT_GAP = 6
local MIN_DAMAGE = 0.5

local s_Watching = false
local s_Hooked = false
local s_State = {}

local function Clear()
    s_State = {
        Last = 0,
        Note = "",
        Best = 0,
        Dealt = 0,
        Hurt = 0,
        HurtSeen = false,
        FightDamage = 0,
        FightAt = 0,
        FightLast = 0
    }
end

Clear()

local function IsPlayer(object)
    return object ~= nil and Safe.Call(function() return object:IsPlayer() end) == true
end

local function Damage(attack, computed)
    if attack:HasFlag(hitFlag.DamageNullified) or attack:HasFlag(hitFlag.DealNoDamage) then return 0 end
    local total = 0
    for _, value in ipairs(computed:GetAttackValues() or {}) do total = total + value end
    return total
end

local function Note(attack)
    local parts = {}
    local kind = EnumInt(attack:GetHitType())
    if kind == EnumInt(gameuiHitType.CriticalHit) or kind == EnumInt(gameuiHitType.CriticalHit_x2) then
        table.insert(parts, Format.Word("crit"))
    end
    if attack:HasFlag(hitFlag.Headshot) then table.insert(parts, Format.Word("headshot")) end
    if #parts == 0 then return "" end
    return ", " .. table.concat(parts, ", ")
end

local function Count(target, hit)
    local attack = hit.attackData
    local computed = hit.attackComputed
    if not attack or not computed then return end

    local mine = false
    if not IsPlayer(target) then
        if not IsPlayer(attack:GetInstigator()) then return end
        mine = true
    end

    local damage = Damage(attack, computed)
    if damage < MIN_DAMAGE then return end

    local state = s_State
    if not mine then
        state.Hurt = damage
        state.HurtSeen = true
        return
    end

    local now = os.clock()
    state.Last = damage
    state.Note = Note(attack)
    state.Best = math.max(state.Best, damage)
    state.Dealt = state.Dealt + damage
    if state.FightAt <= 0 or now - state.FightLast > FIGHT_GAP then
        state.FightAt = now
        state.FightDamage = 0
    end
    state.FightDamage = state.FightDamage + damage
    state.FightLast = now
end

-- the damage numbers aren't final in OnHit, so this reads them once the game's damage pipeline is done
function HitMeter.Hook()
    if s_Hooked then return end
    s_Hooked = true
    ObserveAfter("ScriptedPuppet", "DamagePipelineFinalized", function(target, hit)
        if not s_Watching or not hit then return end
        Safe.Call(Count, target, hit)
    end)
end

function HitMeter.Watch(on)
    s_Watching = on == true
end

function HitMeter.Clear()
    Clear()
end

local function Dealt(read)
    return function()
        if s_State.Dealt <= 0 then return "-" end
        return read(s_State)
    end
end

HitMeter.Lines = {
    hurt = function()
        if not s_State.HurtSeen then return "-" end
        return Format.Comma(s_State.Hurt)
    end,
    lasthit = Dealt(function(state) return Format.Comma(state.Last) .. state.Note end),
    besthit = Dealt(function(state) return Format.Comma(state.Best) end),
    dealt = Dealt(function(state) return Format.Comma(state.Dealt) end),
    livedps = Dealt(function(state)
        local length = math.max(1, state.FightLast - state.FightAt)
        return Format.Fill("misc.overlays.text.persecond", { value = Format.Comma(state.FightDamage / length) })
    end)
}

return HitMeter
