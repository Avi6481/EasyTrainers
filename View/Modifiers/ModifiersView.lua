local Ref = require("Core/Ref")
local Submenu = require("Navigation/Submenu")
local Widgets = require("Widgets/Widgets")
local Rows = require("View/Rows")
local Modifiers = require("Features/Modifiers/Modifiers")

local ModifiersView = {}

local COOLDOWN_KEYS = {
    Healing = "modifiers.healing",
    Grenades = "modifiers.grenades",
    ProjectileLauncher = "modifiers.projectilelauncher",
    OpticalCamo = "modifiers.opticalcamo",
    Sandevistan = "modifiers.sandevistan",
    Berserk = "modifiers.berserk",
    Kerenzikov = "modifiers.kerenzikov",
    Overclock = "modifiers.overclock",
    Quickhacks = "modifiers.quickhacks"
}

local s_ExtraRam = Ref.Field(Modifiers.ExtraRam, "Amount")
local s_ExtraRamOn = Ref.Field(Modifiers.ExtraRam, "Enabled")
local s_RamRegen = Ref.Field(Modifiers.RamRegen, "Multiplier")
local s_RamRegenOn = Ref.Field(Modifiers.RamRegen, "Enabled")
local s_QuickhackCost = Ref.Field(Modifiers.QuickhackCost, "Percent")
local s_QuickhackCostOn = Ref.Field(Modifiers.QuickhackCost, "Enabled")
local s_AirThrusters = Ref.Field(Modifiers.AirThrusters, "Enabled")
local s_AirHover = Ref.Field(Modifiers.AirHover, "Enabled")
local s_SandevistanDuration = Ref.Field(Modifiers.SandevistanDuration, "Multiplier")
local s_SandevistanDurationOn = Ref.Field(Modifiers.SandevistanDuration, "Enabled")
local s_SandevistanTimeScale = Ref.Field(Modifiers.SandevistanTimeScale, "Multiplier")
local s_SandevistanTimeScaleOn = Ref.Field(Modifiers.SandevistanTimeScale, "Enabled")
local s_CarryCapacity = Ref.Field(Modifiers.CarryCapacity, "Amount")
local s_CarryCapacityOn = Ref.Field(Modifiers.CarryCapacity, "Enabled")
local s_ExtraHealth = Ref.Field(Modifiers.ExtraHealth, "Amount")
local s_ExtraHealthOn = Ref.Field(Modifiers.ExtraHealth, "Enabled")
local s_DodgeChance = Ref.Field(Modifiers.DodgeChance, "Percent")
local s_DodgeChanceOn = Ref.Field(Modifiers.DodgeChance, "Enabled")
local s_FasterUploads = Ref.Field(Modifiers.FasterUploads, "Percent")
local s_FasterUploadsOn = Ref.Field(Modifiers.FasterUploads, "Enabled")
local s_QuickhackSpread = Ref.Field(Modifiers.QuickhackSpread, "Amount")
local s_QuickhackSpreadOn = Ref.Field(Modifiers.QuickhackSpread, "Enabled")
local s_BreachTimer = Ref.Field(Modifiers.BreachTimer, "Multiplier")
local s_BreachTimerOn = Ref.Field(Modifiers.BreachTimer, "Enabled")
local s_BreachBuffer = Ref.Field(Modifiers.BreachBuffer, "Amount")
local s_BreachBufferOn = Ref.Field(Modifiers.BreachBuffer, "Enabled")
local s_ShortDaemons = Ref.Field(Modifiers.ShortDaemons, "Enabled")
local s_OpticalCamoDuration = Ref.Field(Modifiers.OpticalCamoDuration, "Multiplier")
local s_OpticalCamoDurationOn = Ref.Field(Modifiers.OpticalCamoDuration, "Enabled")
local s_KerenzikovDuration = Ref.Field(Modifiers.KerenzikovDuration, "Multiplier")
local s_KerenzikovDurationOn = Ref.Field(Modifiers.KerenzikovDuration, "Enabled")
local s_BerserkDuration = Ref.Field(Modifiers.BerserkDuration, "Multiplier")
local s_BerserkDurationOn = Ref.Field(Modifiers.BerserkDuration, "Enabled")
local s_StrongerHeals = Ref.Field(Modifiers.StrongerHeals, "Percent")
local s_StrongerHealsOn = Ref.Field(Modifiers.StrongerHeals, "Enabled")
local s_ElementalResistance = Ref.Field(Modifiers.ElementalResistance, "Percent")
local s_ElementalResistanceOn = Ref.Field(Modifiers.ElementalResistance, "Enabled")
local s_ExplosionResistance = Ref.Field(Modifiers.ExplosionResistance, "Percent")
local s_ExplosionResistanceOn = Ref.Field(Modifiers.ExplosionResistance, "Enabled")
local s_MeleeResistance = Ref.Field(Modifiers.MeleeResistance, "Percent")
local s_HealthRegen = Ref.Field(Modifiers.HealthRegen, "Rate")
local s_HealthRegenOn = Ref.Field(Modifiers.HealthRegen, "Enabled")
local s_HealthBuffer = Ref.Field(Modifiers.HealthBuffer, "Amount")
local s_HealthBufferOn = Ref.Field(Modifiers.HealthBuffer, "Enabled")
local s_AllResistances = Ref.Field(Modifiers.AllResistances, "Percent")
local s_AllResistancesOn = Ref.Field(Modifiers.AllResistances, "Enabled")
local s_MeleeResistanceOn = Ref.Field(Modifiers.MeleeResistance, "Enabled")
local s_DetectionSpeed = Ref.Field(Modifiers.DetectionSpeed, "Percent")
local s_DetectionSpeedOn = Ref.Field(Modifiers.DetectionSpeed, "Enabled")

local s_Cooldowns = {}
for _, ability in ipairs(Modifiers.Cooldowns.Abilities) do
    s_Cooldowns[ability] = Ref.Field(Modifiers.Cooldowns, ability)
end

local function View()
    Rows.SliderInt("modifiers.extraram", s_ExtraRam, 1, 1000, 1, "+%d", s_ExtraRamOn)
    Rows.SliderFloat("modifiers.ramregen", s_RamRegen, 1.5, 100, 0.5, "%.1fx", s_RamRegenOn)
    Rows.SliderInt("modifiers.quickhackcost", s_QuickhackCost, 10, 100, 10, "-%d%%", s_QuickhackCostOn)
    Rows.SliderInt("modifiers.fasteruploads", s_FasterUploads, 10, 100, 10, "%d%%", s_FasterUploadsOn)
    Rows.SliderInt("modifiers.quickhackspread", s_QuickhackSpread, 1, 50, 1, "+%d", s_QuickhackSpreadOn)

    Widgets.Break(L("modifiers.breach"))
    Rows.SliderFloat("modifiers.breachtimer", s_BreachTimer, 1.5, 20, 0.5, "%.1fx", s_BreachTimerOn)
    Rows.SliderInt("modifiers.breachbuffer", s_BreachBuffer, 1, 5, 1, "+%d", s_BreachBufferOn)
    Rows.Toggle("modifiers.breachshort", s_ShortDaemons)

    Widgets.Break(L("modifiers.cooldowns"))
    for _, ability in ipairs(Modifiers.Cooldowns.Abilities) do
        Rows.Toggle(COOLDOWN_KEYS[ability], s_Cooldowns[ability])
    end

    Widgets.Break(L("modifiers.cyberware"))
    Rows.Toggle("modifiers.airthrusters", s_AirThrusters)
    Rows.Toggle("modifiers.airhover", s_AirHover)
    Rows.SliderFloat("modifiers.sandevistanduration", s_SandevistanDuration, 1.5, 100, 0.5, "%.1fx", s_SandevistanDurationOn)
    Rows.SliderFloat("modifiers.sandevistantimescale", s_SandevistanTimeScale, 0.1, 0.9, 0.1, "%.1fx", s_SandevistanTimeScaleOn)
    Rows.SliderFloat("modifiers.opticalcamoduration", s_OpticalCamoDuration, 1.5, 100, 0.5, "%.1fx", s_OpticalCamoDurationOn)
    Rows.SliderFloat("modifiers.kerenzikovduration", s_KerenzikovDuration, 1.5, 100, 0.5, "%.1fx", s_KerenzikovDurationOn)
    Rows.SliderFloat("modifiers.berserkduration", s_BerserkDuration, 1.5, 100, 0.5, "%.1fx", s_BerserkDurationOn)

    Widgets.Break(L("modifiers.body"))
    Rows.SliderInt("modifiers.carrycapacity", s_CarryCapacity, 100, 100000, 100, "+%d", s_CarryCapacityOn)
    Rows.SliderInt("modifiers.extrahealth", s_ExtraHealth, 100, 50000, 100, "+%d", s_ExtraHealthOn)
    Rows.SliderInt("modifiers.healthregen", s_HealthRegen, 1, 1000, 1, "%d/s", s_HealthRegenOn)
    Rows.SliderInt("modifiers.healthbuffer", s_HealthBuffer, 50, 50000, 50, "+%d", s_HealthBufferOn)
    Rows.SliderInt("modifiers.dodgechance", s_DodgeChance, 10, 100, 10, "%d%%", s_DodgeChanceOn)
    Rows.SliderInt("modifiers.strongerheals", s_StrongerHeals, 25, 1000, 25, "+%d%%", s_StrongerHealsOn)
    Rows.SliderInt("modifiers.allresistances", s_AllResistances, 10, 100, 10, "%d%%", s_AllResistancesOn)
    Rows.SliderInt("modifiers.elementalresistance", s_ElementalResistance, 10, 100, 10, "%d%%", s_ElementalResistanceOn)
    Rows.SliderInt("modifiers.explosionresistance", s_ExplosionResistance, 10, 100, 10, "%d%%", s_ExplosionResistanceOn)
    Rows.SliderInt("modifiers.meleeresistance", s_MeleeResistance, 10, 100, 10, "%d%%", s_MeleeResistanceOn)
    Rows.SliderInt("modifiers.detectionspeed", s_DetectionSpeed, 10, 90, 10, "%d%%", s_DetectionSpeedOn)
end

ModifiersView.Menu = Submenu.Create("modifiers.title", View)

return ModifiersView
