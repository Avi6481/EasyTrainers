local Ref = require("Core/Ref")
local Submenu = require("Navigation/Submenu")
local Widgets = require("Widgets/Widgets")
local Rows = require("View/Rows")
local Weapons = require("Features/Weapons/Weapons")
local WeaponSettingsView = require("View/Weapons/WeaponSettingsView")
local WeaponItemsView = require("View/Weapons/WeaponItemsView")
local MyWeaponsView = require("View/Weapons/MyWeaponsView")
local AmmoView = require("View/Weapons/AmmoView")
local TuningView = require("View/Weapons/TuningView")
local ExplosiveBulletsView = require("View/Weapons/ExplosiveBulletsView")

local WeaponsView = {}

local KEY = "weapons."

local Row = Rows.Prefix(KEY)

local s_Refs = {}
local s_Elements = nil

local function Field(name, field)
    local id = name .. "." .. field
    local ref = s_Refs[id]
    if not ref then
        ref = Ref.Field(Weapons[name], field)
        s_Refs[id] = ref
    end
    return ref
end

local function Enabled(name)
    return Field(name, "Enabled")
end

local function Toggle(key, name)
    Row.Toggle(key, Enabled(name))
end

local function Seconds(key, name, min, max)
    Row.SliderInt(key, Field(name, "Seconds"), min, max, 1, "%d s", Enabled(name))
end

local function Elements()
    if s_Elements then return s_Elements end

    s_Elements = Rows.Choices(Weapons.ElementalRounds.Types, KEY .. "elementalrounds.types.")
    return s_Elements
end

local function Manage(key, action, hold)
    if Row.Button(key, nil, hold) then Weapons.Run(action) end
end

local function Links()
    Row.Link("settings", WeaponSettingsView.Menu)
    Row.Link("weaponitems", WeaponItemsView.Menu)
    Row.Link("myweapons", MyWeaponsView.Menu)
    Row.Link("ammo", AmmoView.Menu)
    Row.Link("tuning", TuningView.Menu)
    Row.Link("explosivebullets", ExplosiveBulletsView.Menu)
end

local function Ammo()
    Toggle("infiniteammo", "InfiniteAmmo")
    Toggle("bottomlessmagazine", "BottomlessMagazine")
    Toggle("speedcola", "SpeedCola")
    Toggle("rapidfire", "RapidFire")
    Toggle("norecoil", "NoRecoil")
end

local function Damage()
    Widgets.Break(L(KEY .. "damage"))
    Toggle("onehitkills", "OneHitKills")
    Toggle("alwayscrit", "AlwaysCrit")
    Toggle("insanecritdamage", "InsaneCritDamage")
    Toggle("shotgunspray", "ShotgunSpray")
    Row.Dropdown("elementalrounds", Field("ElementalRounds", "Type"), Elements())
end

local function Accuracy()
    Widgets.Break(L(KEY .. "accuracy"))
    Toggle("higherrange", "HigherRange")
    Toggle("penetrationrounds", "PenetrationRounds")
    Toggle("hipfireaccuracy", "HipfireAccuracy")
    Toggle("adsaccuracy", "AdsAccuracy")
end

local function Special()
    Widgets.Break(L(KEY .. "specialweapons"))
    Toggle("forcegun", "ForceGun")
    Toggle("pickupgun", "PickUpGun")
    Toggle("blackhole", "BlackHole")
    Toggle("magnetgun", "MagnetGun")
    Toggle("flyingthundergod", "FlyingThunderGod")
    Toggle("smartblade", "SmartBlade")
    Toggle("teleportgun", "TeleportGun")
    Toggle("dualwield", "DualWield")
    Toggle("blackwall", "Blackwall")
    Seconds("slowmogun", "SlowMoGun", 2, 20)
    Seconds("zerogun", "ZeroGun", 3, 20)
    Toggle("balloongun", "BalloonGun")
end

local function Melee()
    Widgets.Break(L(KEY .. "melee"))
    Toggle("highblock", "HighBlock")
    Toggle("lowstaminacost", "LowStaminaCost")
    Toggle("bladecarnage", "BladeCarnage")
    Toggle("infinitecombo", "InfiniteCombo")
    Toggle("explosiveknives", "ExplosiveKnives")
    Row.SliderInt("homerun", Field("HomeRun", "Power"), 10, 100, 5, "%d", Enabled("HomeRun"))
end

local function Smart()
    Widgets.Break(L(KEY .. "smart"))
    Toggle("smartfastlock", "SmartFastLock")
    Toggle("smartwidelock", "SmartWideLock")
    Toggle("smartextratargets", "SmartExtraTargets")
    Toggle("smartperfectaccuracy", "SmartPerfectAccuracy")
    Toggle("smartfastprojectiles", "SmartFastProjectiles")
    Toggle("smartlongrange", "SmartLongRange")
end

local function Management()
    local manage = Weapons.Management
    Widgets.Break(L(KEY .. "management"))
    Manage("raygun", manage.GiveRaygun)
    for _, special in ipairs(manage.Specials) do
        local pressed = Widgets.Button(tip(KEY .. "special.label", { name = manage.SpecialName(special) }))
        Widgets.Tip(L(KEY .. "special." .. special.Key))
        if pressed then Weapons.Run(manage.GiveSpecial(special)) end
    end
    Manage("givewall", manage.GiveWall)
    Manage("giveiconic", manage.GiveIconic)
    Manage("removeall", manage.RemoveAll, true)
end

local function View()
    Weapons.Watch()

    Links()
    Widgets.Break("")
    Ammo()
    Damage()
    Accuracy()
    Special()
    Melee()
    Smart()
    Management()
end

WeaponsView.Menu = Submenu.Create("weapons.title", View)

return WeaponsView
