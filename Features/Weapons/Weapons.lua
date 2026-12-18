local Safe = require("Core/Safe")
local Group = require("Core/Group")
local StatModifiers = require("Utils/StatModifiers")
local People = require("Utils/People")
local Weapon = require("Utils/Weapon")
local Catalog = require("Features/Weapons/Catalog")
local Arsenal = require("Features/Weapons/Arsenal")
local MyWeapons = require("Features/Weapons/MyWeapons")

local Weapons = {}

Weapons.Controls = require("Features/Weapons/Controls")
Weapons.Ammo = require("Features/Weapons/Ammo")
Weapons.Management = require("Features/Weapons/Management")
Weapons.InfiniteAmmo = require("Features/Weapons/InfiniteAmmo")
Weapons.BottomlessMagazine = require("Features/Weapons/BottomlessMagazine")
Weapons.SpeedCola = require("Features/Weapons/SpeedCola")
Weapons.RapidFire = require("Features/Weapons/RapidFire")
Weapons.NoRecoil = require("Features/Weapons/NoRecoil")
Weapons.OneHitKills = require("Features/Weapons/OneHitKills")
Weapons.AlwaysCrit = require("Features/Weapons/AlwaysCrit")
Weapons.InsaneCritDamage = require("Features/Weapons/InsaneCritDamage")
Weapons.ShotgunSpray = require("Features/Weapons/ShotgunSpray")
Weapons.ElementalRounds = require("Features/Weapons/ElementalRounds")
Weapons.HigherRange = require("Features/Weapons/HigherRange")
Weapons.PenetrationRounds = require("Features/Weapons/PenetrationRounds")
Weapons.HipfireAccuracy = require("Features/Weapons/HipfireAccuracy")
Weapons.AdsAccuracy = require("Features/Weapons/AdsAccuracy")
Weapons.ForceGun = require("Features/Weapons/ForceGun")
Weapons.PickUpGun = require("Features/Weapons/PickUpGun")
Weapons.MagnetGun = require("Features/Weapons/Magnet/MagnetGun")
Weapons.BlackHole = require("Features/Weapons/BlackHole/BlackHole")
Weapons.GunBeam = require("Features/Weapons/GunBeam")
Weapons.FlyingThunderGod = require("Features/Weapons/FlyingThunderGod")
Weapons.SmartBlade = require("Features/Weapons/SmartBlade")
Weapons.TeleportGun = require("Features/Weapons/TeleportGun")
Weapons.Blackwall = require("Features/Weapons/Blackwall")
Weapons.DualWield = require("Features/Weapons/DualWield")
Weapons.SlowMoGun = require("Features/Weapons/SlowMoGun")
Weapons.ZeroGun = require("Features/Weapons/ZeroGun")
Weapons.BalloonGun = require("Features/Weapons/BalloonGun")
Weapons.HighBlock = require("Features/Weapons/HighBlock")
Weapons.LowStaminaCost = require("Features/Weapons/LowStaminaCost")
Weapons.BladeCarnage = require("Features/Weapons/BladeCarnage")
Weapons.InfiniteCombo = require("Features/Weapons/InfiniteCombo")
Weapons.ExplosiveKnives = require("Features/Weapons/ExplosiveKnives")
Weapons.HomeRun = require("Features/Weapons/HomeRun")
Weapons.SmartFastLock = require("Features/Weapons/SmartFastLock")
Weapons.SmartWideLock = require("Features/Weapons/SmartWideLock")
Weapons.SmartExtraTargets = require("Features/Weapons/SmartExtraTargets")
Weapons.SmartPerfectAccuracy = require("Features/Weapons/SmartPerfectAccuracy")
Weapons.SmartFastProjectiles = require("Features/Weapons/SmartFastProjectiles")
Weapons.SmartLongRange = require("Features/Weapons/SmartLongRange")
Weapons.ExplosiveBullets = require("Features/Weapons/ExplosiveBullets")
Weapons.Tuning = require("Features/Weapons/Tuning")

local ENABLED = { "Enabled" }

local FEATURES = {
    { "InfiniteAmmo", Weapons.InfiniteAmmo, ENABLED },
    { "BottomlessMagazine", Weapons.BottomlessMagazine, ENABLED },
    { "SpeedCola", Weapons.SpeedCola, ENABLED },
    { "RapidFire", Weapons.RapidFire, ENABLED },
    { "NoRecoil", Weapons.NoRecoil, ENABLED },
    { "OneHitKills", Weapons.OneHitKills, ENABLED },
    { "AlwaysCrit", Weapons.AlwaysCrit, ENABLED },
    { "InsaneCritDamage", Weapons.InsaneCritDamage, ENABLED },
    { "ShotgunSpray", Weapons.ShotgunSpray, ENABLED },
    { "ElementalRounds", Weapons.ElementalRounds, { "Type" } },
    { "HigherRange", Weapons.HigherRange, ENABLED },
    { "PenetrationRounds", Weapons.PenetrationRounds, ENABLED },
    { "HipfireAccuracy", Weapons.HipfireAccuracy, ENABLED },
    { "AdsAccuracy", Weapons.AdsAccuracy, ENABLED },
    { "GunBeam", Weapons.GunBeam, { "Style" } },
    { "ForceGun", Weapons.ForceGun, { "Enabled", "Power" } },
    -- the gun got renamed to pick up gun, the saved section keeps the old name so old options still load
    { "GravityGun", Weapons.PickUpGun, { "Enabled", "Distance", "KeepHolding" } },
    { "MagnetGun", Weapons.MagnetGun, { "Enabled", "Distance", "Range", "Power" } },
    { "BlackHole", Weapons.BlackHole, { "Enabled", "Range", "Time", "End", "Look" } },
    { "FlyingThunderGod", Weapons.FlyingThunderGod, ENABLED },
    { "SmartBlade", Weapons.SmartBlade, ENABLED },
    { "TeleportGun", Weapons.TeleportGun, { "Enabled", "Range" } },
    { "Blackwall", Weapons.Blackwall, { "Enabled", "Mode" } },
    { "DualWield", Weapons.DualWield, ENABLED },
    { "SlowMoGun", Weapons.SlowMoGun, { "Enabled", "Seconds" } },
    { "ZeroGun", Weapons.ZeroGun, { "Enabled", "Seconds" } },
    { "BalloonGun", Weapons.BalloonGun, ENABLED },
    { "HighBlock", Weapons.HighBlock, ENABLED },
    { "LowStaminaCost", Weapons.LowStaminaCost, ENABLED },
    { "BladeCarnage", Weapons.BladeCarnage, ENABLED },
    { "InfiniteCombo", Weapons.InfiniteCombo, ENABLED },
    { "ExplosiveKnives", Weapons.ExplosiveKnives, ENABLED },
    { "HomeRun", Weapons.HomeRun, { "Enabled", "Power" } },
    { "SmartFastLock", Weapons.SmartFastLock, ENABLED },
    { "SmartWideLock", Weapons.SmartWideLock, ENABLED },
    { "SmartExtraTargets", Weapons.SmartExtraTargets, ENABLED },
    { "SmartPerfectAccuracy", Weapons.SmartPerfectAccuracy, ENABLED },
    { "SmartFastProjectiles", Weapons.SmartFastProjectiles, ENABLED },
    { "SmartLongRange", Weapons.SmartLongRange, ENABLED },
    { "ExplosiveBullets", Weapons.ExplosiveBullets, { "Enabled", "Type", "Damage", "Rate", "Chance", "OnEnemies", "OnSurfaces" } }
}

local WATCH_TIME = 1

local Try = Safe.Tracker()

local s_Queue = Group.Queue("Weapon action", Try)
local s_Watch = Group.Watch(WATCH_TIME)

function Weapons.Watch()
    s_Watch:Touch()
end

function Weapons.Watching()
    return s_Watch:Active()
end

function Weapons.Run(action)
    s_Queue:Add(action)
end

local function Shot()
    Weapons.ExplosiveBullets.OnShot()
    Weapons.ForceGun.OnShot()
end

local function HitGuns()
    return Weapons.OneHitKills.Enabled or Weapons.Blackwall.Shooting() or Weapons.SlowMoGun.Enabled
        or Weapons.HomeRun.Enabled or Weapons.BalloonGun.Enabled or Weapons.ZeroGun.Enabled
end

local function Floaters(player, target, attack)
    -- with zero-g on the balloon never got a body and a bat swing got yanked back to float,
    -- so bat hits go to home run, then balloon, then zero-g
    if Weapons.HomeRun.OnHit(player, target, attack) then
        Weapons.ZeroGun.Drop(target)
        Weapons.BalloonGun.Pop(target)
        return
    end
    if Weapons.HomeRun.Holds(target) then return end

    if Weapons.BalloonGun.OnHit(player, target, attack) then
        Weapons.ZeroGun.Drop(target)
        return
    end
    if not Weapons.BalloonGun.Holds(target) then Weapons.ZeroGun.OnHit(player, target, attack) end
end

local function Hit(target, hitEvent)
    if not hitEvent or not target or target:IsPlayer() then return end

    local attack = hitEvent.attackData
    local instigator = attack and attack:GetInstigator()
    if not instigator or not instigator:IsPlayer() then return end

    -- one-hit kills and blackwall don't go through the game's friendly fire, a graze was killing allies it protects
    if HitGuns() and not People.Spared(instigator, target) then
        Weapons.OneHitKills.OnHit(target)
        Weapons.Blackwall.OnHit(target)
        Weapons.SlowMoGun.OnHit(target, attack)
        Floaters(instigator, target, attack)
    end
    Weapons.ExplosiveBullets.OnHit(attack, hitEvent)
end

local function Thrown()
    return Weapons.FlyingThunderGod.Enabled or Weapons.ExplosiveKnives.Enabled or Weapons.SmartBlade.Enabled
end

local function ProjectileHit(projectile, eventData)
    if not Thrown() or not projectile or not eventData then return end

    local instigator = projectile:GetInstigator()
    if not instigator or not instigator:IsPlayer() then return end

    Weapons.FlyingThunderGod.OnProjectileHit(eventData)
    Weapons.ExplosiveKnives.OnProjectileHit(eventData)
    Weapons.SmartBlade.OnProjectileHit(projectile)
end

function Weapons.Bind(store)
    Group.Bind(store, "Weapons", FEATURES)
    store:Bind("Weapons.Controls", Weapons.Controls, { "Binds" })
    store:Bind("Weapons.Items", Arsenal, { "Quantity", "Action", "GiveTier", "EmptyMods" })
    store:Bind("Weapons.MyWeapons", MyWeapons, { "Show", "Sort" })
    store:Bind("Weapons.Ammo", Weapons.Ammo, { "AddAmounts", "RemoveAmounts" })
    store:Bind("Weapons.Tuning", Weapons.Tuning, {
        "Enabled", "Damage", "FireRate", "ReloadSpeed", "ExtraMagazine", "Recoil", "Spread", "Range",
        "CritChance", "CritDamage", "HeadshotBonus", "ExtraPellets", "Presets"
    })
    Weapons.Controls.Fill()
end

function Weapons.Initialize()
    Observe("PlayerPuppet", "OnAction", function(_, action) Try("Weapon input", Weapon.Action, action) end)
    Observe("ShootEvents", "OnEnter", function() Try("Weapon shot", Shot) end)
    Observe("ScriptedPuppet", "OnHit", function(target, hitEvent) Try("Weapon hit", Hit, target, hitEvent) end)
    Observe("BaseProjectile", "ProjectileHit", function(projectile, eventData) Try("Thrown weapon", ProjectileHit, projectile, eventData) end)
    Group.Each(FEATURES, Try, "Initialize")
end

function Weapons.Update(player)
    local now = os.clock()
    Try("Held weapon", Weapon.Update, player, now)
    s_Queue:Flush(player)
    if Weapons.Blackwall.Looking() then Try("Weapon controls", Weapons.Controls.Update) end
    Group.Each(FEATURES, Try, "Update", player, now)
    if Weapons.Tuning.Active() then Try("Weapon tuning", Weapons.Tuning.Update, player, now) end
    Try("Weapon tier jobs", Arsenal.Tick, player, now)
    Try("My weapons", MyWeapons.Update, player, now)

    if not Weapons.Watching() then return end
    if not Catalog.Loaded then Try("Weapon catalog", Catalog.Load) end
    Try("Weapon arsenal", Arsenal.Update, player, now)
end

function Weapons.Reset()
    s_Queue:Clear()
    Group.Each(FEATURES, Try, "Reset")
    Try("Weapon tuning", Weapons.Tuning.Reset)
    Try("Weapon arsenal", Arsenal.Reset)
    Try("My weapons", MyWeapons.Reset)
    StatModifiers.RemoveAll()
    Weapon.Reset()
end

function Weapons.Draw()
    Group.Each(FEATURES, Try, "Draw")
end

function Weapons.Shutdown(player)
    s_Queue:Clear()
    Group.Each(FEATURES, Try, "Shutdown", player)
    Try("Weapon tuning", Weapons.Tuning.Shutdown)
    StatModifiers.RemoveAll()
end

return Weapons
