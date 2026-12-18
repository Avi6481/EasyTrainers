local StatModifiers = require("Utils/StatModifiers")
local Explosion = require("Utils/Explosion")
local Aim = require("Utils/Aim")
local Math = require("Utils/Math")
local Weapon = require("Utils/Weapon")
local World = require("Utils/World")

local ExplosiveBullets = {
    Enabled = false,
    Type = 1,
    Damage = 500,
    Rate = 25,
    Chance = 100,
    OnEnemies = true,
    OnSurfaces = true
}

ExplosiveBullets.Types = {
    { Key = "rounds", Attack = "Attacks.BulletExplosion" },
    { Key = "frag", Attack = "Attacks.LegendaryFragGrenade" },
    { Key = "incendiary", Attack = "Attacks.LegendaryPlusIncendiaryGrenade" },
    { Key = "emp", Attack = "Attacks.EMPGrenadeLegendary" },
    { Key = "biohazard", Attack = "Attacks.LegendaryPlusBiotechGrenade" },
    { Key = "rocket", Attack = "Attacks.RocketChargedExplosion" },
    { Key = "missile", Attack = "Attacks.PanzerMissileEffect" }
}

local OWNER = "Weapons.ExplosiveBullets"
local DURATION = 0.05
local MOST_SHOTS = 8
local MOST_HITS = 12
local HIT_KEEP = 0.15
local SHOT_KEEP = 4
local SHOT_KEEP_SURFACES = 0.25
local HIT_WINDOW = 0.05
local MIN_BUDGET = 4
local BUDGET_SHARE = 0.8
local SLOWEST_PACE = 0.02
local MAX_GAP = 10

local s_Shots = {}
local s_Hits = {}
local s_Blasts = 0
local s_FilledAt = nil
local s_LastExplosion = -1
local s_Ranged = nil

local function Ranged()
    s_Ranged = s_Ranged or EnumInt(gamedataAttackType.Ranged)
    return s_Ranged
end

local function Rate()
    return math.max(1, tonumber(ExplosiveBullets.Rate) or 25)
end

local function Attack()
    local entry = ExplosiveBullets.Types[ExplosiveBullets.Type] or ExplosiveBullets.Types[1]
    return entry.Attack
end

local function DamageStats()
    local bonus = ExplosiveBullets.Damage
    return {
        { gamedataStatType.ExplosionDamagePercentBonus, gameStatModifierType.Additive, bonus },
        { gamedataStatType.GrenadeDamagePercentBonus, gameStatModifierType.Additive, bonus }
    }
end

local function Clear()
    s_Shots, s_Hits = {}, {}
end

local function Gun()
    if not Weapon.Right.Ranged and Weapon.Left.Ranged then return Weapon.Left.Item end
    return nil
end

local function Fill(now)
    local rate = Rate()
    local most = math.max(MIN_BUDGET, rate * BUDGET_SHARE)
    local passed = s_FilledAt and Math.Clamp(now - s_FilledAt, 0, MAX_GAP) or MAX_GAP
    s_FilledAt = now
    -- blasts refill on game time, on real time sandevistan let way more explosions go off at once
    local pace = Math.Clamp(World.Pace(), SLOWEST_PACE, 1)
    s_Blasts = math.min(most, s_Blasts + passed * rate * pace)
end

local function Blast(player, position, now)
    if not position or s_Blasts < 1 then return end
    s_Blasts = s_Blasts - 1
    if Explosion.At(player, position, Attack(), DURATION, Gun()) then s_LastExplosion = now end
end

local function Expire(now)
    while #s_Hits > 0 and now - s_Hits[1].At > HIT_KEEP do table.remove(s_Hits, 1) end
    local keep = ExplosiveBullets.OnSurfaces and SHOT_KEEP_SURFACES or SHOT_KEEP
    while #s_Shots > 0 and now - s_Shots[1] > keep do table.remove(s_Shots, 1) end
end

function ExplosiveBullets.OnShot()
    if not ExplosiveBullets.Enabled or not Weapon.Ranged() then return end
    if math.random(100) > ExplosiveBullets.Chance then return end
    if #s_Shots >= MOST_SHOTS then table.remove(s_Shots, 1) end
    table.insert(s_Shots, os.clock())
end

function ExplosiveBullets.OnHit(attack, hitEvent)
    if not ExplosiveBullets.Enabled or not ExplosiveBullets.OnEnemies or #s_Hits >= MOST_HITS then return end
    if EnumInt(attack:GetAttackType()) ~= Ranged() then return end

    local position = hitEvent.hitPosition
    if not position then return end
    table.insert(s_Hits, { x = position.x, y = position.y, z = position.z, At = os.clock() })
end

function ExplosiveBullets.Update(player, now)
    local damage = ExplosiveBullets.Enabled and ExplosiveBullets.Damage > 0
    StatModifiers.SyncPlayer(OWNER, damage, ExplosiveBullets.Damage, player, DamageStats)

    if not ExplosiveBullets.Enabled then return Clear() end

    Expire(now)
    Fill(now)
    if #s_Shots == 0 or now - s_LastExplosion < 1 / Rate() then return end

    if #s_Hits > 0 then
        local hit = table.remove(s_Hits, 1)
        table.remove(s_Shots, 1)
        return Blast(player, hit, now)
    end

    -- it used to explode where you looked, not where the bullet hit. give the hit event a moment to bring the real spot first
    if not ExplosiveBullets.OnSurfaces or now - s_Shots[1] < HIT_WINDOW then return end
    table.remove(s_Shots, 1)
    Blast(player, Aim.Point(player), now)
end

function ExplosiveBullets.Reset()
    Clear()
    s_Blasts, s_FilledAt = 0, nil
end

return ExplosiveBullets
