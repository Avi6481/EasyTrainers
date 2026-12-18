local Safe = require("Core/Safe")

local Explosion = {}

local s_Records = {}

local function Record(attack)
    local record = s_Records[attack]
    if record == nil then
        record = TweakDB:GetRecord(attack) or false
        s_Records[attack] = record
    end
    return record or nil
end

local function Spawn(effect, record, weapon, player, position, duration)
    effect:SpawnExplosionAttack(record, weapon, player, player, Vector4.new(position.x, position.y, position.z, 1), duration or 0.05)
end

function Explosion.At(player, position, attack, duration, weapon)
    local record = position and Record(attack)
    if not record then return false end

    local effect = GetSingleton("gameAttack_GameEffect")
    if not effect then return false end

    weapon = weapon or player:GetActiveWeapon()
    return Safe.Try("Explosion", Spawn, effect, record, weapon, player, position, duration)
end

return Explosion
