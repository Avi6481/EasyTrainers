local Ref = require("Core/Ref")
local Submenu = require("Navigation/Submenu")
local Widgets = require("Widgets/Widgets")
local Rows = require("View/Rows")
local FirstEquip = require("Features/Misc/FirstEquip/FirstEquip")

local FirstEquipView = {}

local s_Enabled = Ref.Field(FirstEquip, "Enabled")
local s_Chance = Ref.Field(FirstEquip, "Chance")
local s_Cooldown = Ref.Field(FirstEquip, "Cooldown")
local s_Same = Ref.Choice(FirstEquip, "SameWeapon", FirstEquip.Sames)
local s_Handguns = Ref.Field(FirstEquip, "Handguns")
local s_Smgs = Ref.Field(FirstEquip, "Smgs")
local s_Rifles = Ref.Field(FirstEquip, "Rifles")
local s_Shotguns = Ref.Field(FirstEquip, "Shotguns")
local s_Snipers = Ref.Field(FirstEquip, "Snipers")
local s_Blades = Ref.Field(FirstEquip, "Blades")
local s_Blunt = Ref.Field(FirstEquip, "Blunt")
local s_Other = Ref.Field(FirstEquip, "Other")
local s_Sames = nil

local function Sames()
    if s_Sames then return s_Sames end

    s_Sames = Rows.Choices(FirstEquip.Sames, "misc.firstequip.sames.", { Lower = true })
    return s_Sames
end

local function Kinds()
    Widgets.Break(L("misc.firstequip.types"))
    Rows.Toggle("misc.firstequip.handguns", s_Handguns)
    Rows.Toggle("misc.firstequip.smgs", s_Smgs)
    Rows.Toggle("misc.firstequip.rifles", s_Rifles)
    Rows.Toggle("misc.firstequip.shotguns", s_Shotguns)
    Rows.Toggle("misc.firstequip.snipers", s_Snipers)
    Rows.Toggle("misc.firstequip.blades", s_Blades)
    Rows.Toggle("misc.firstequip.blunt", s_Blunt)
    Rows.Toggle("misc.firstequip.other", s_Other)
end

local function View()
    Rows.Toggle("misc.firstequip.enabled", s_Enabled)
    Rows.SliderInt("misc.firstequip.chance", s_Chance, 5, 100, 5, "%d%%")
    Rows.SliderInt("misc.firstequip.cooldown", s_Cooldown, 0, 120, 5, "%d s")
    Rows.Dropdown("misc.firstequip.same", s_Same, Sames())
    Kinds()

    Widgets.Break(L("misc.firstequip.more"))
    Rows.Button("misc.firstequip.clear", FirstEquip.ClearCooldown)
    Rows.Button("misc.firstequip.reset", FirstEquip.ResetSettings, true)
end

FirstEquipView.Menu = Submenu.Create("misc.firstequip.label", View)

return FirstEquipView
