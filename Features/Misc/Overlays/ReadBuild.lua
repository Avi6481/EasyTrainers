local Context = require("Features/Misc/Overlays/Context")
local Format = require("Features/Misc/Overlays/Format")

local ReadBuild = {}

local function WithWeapon(stat)
    local total = Context.Stat(stat)
    local weapon = Context.Weapon()
    if weapon then total = total + Context.Stat(stat, weapon) end
    return total
end

local function Whole(stat)
    return Format.Round(Context.Stat(stat))
end

ReadBuild.Lines = {
    critchance = function() return Format.Percent(math.min(100, WithWeapon("CritChance"))) end,
    critdamage = function() return Format.Percent(WithWeapon("CritDamage")) end,
    headshot = function() return Format.Percent(WithWeapon("HeadshotDamageMultiplier") * 100) end,
    quickcrit = function()
        if Context.Stat("CanQuickHackCriticallyHit") <= 0 then return Format.Word("none") end
        return Format.Percent(Context.Stat("QuickHackCritChance"))
    end,
    quickdamage = function() return "+" .. Format.Percent(Context.Stat("BonusQuickHackDamage") * 100) end,
    mitchance = function() return Format.Percent(Context.Stat("MitigationChance")) end,
    mitstrength = function() return Format.Percent(Context.Stat("MitigationStrength")) end,
    evasion = function() return Format.Percent(Context.Stat("Evasion")) end,
    falldamage = function() return Format.Percent(Context.Stat("FallDamageReduction") * 100) end,
    resist = function()
        return Format.Fill("misc.overlays.text.resist", {
            heat = Whole("ThermalResistance"),
            chem = Whole("ChemicalResistance"),
            shock = Whole("ElectricResistance")
        })
    end,
    movespeed = function() return string.format("%.1f m/s", Context.Stat("MaxSpeed")) end,
    cyberware = function()
        local text = Whole("HumanityAllocated") .. " / " .. Whole("HumanityTotalMaxValue")
        if Context.Stat("HumanityOverallocated") > 0 then return text, Format.Tones.Warn end
        return text
    end
}

return ReadBuild
