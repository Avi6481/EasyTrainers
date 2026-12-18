local Ref = require("Core/Ref")
local Submenu = require("Navigation/Submenu")
local Widgets = require("Widgets/Widgets")
local Rows = require("View/Rows")
local Weapons = require("Features/Weapons/Weapons")
local GunBeamView = require("View/Weapons/GunBeamView")
local BlackHoleView = require("View/Weapons/BlackHoleView")
local MagnetView = require("View/Weapons/MagnetView")

local WeaponSettingsView = {}

local KEY = "weapons.settings."

local Row = Rows.Prefix(KEY)

local s_Power = Ref.Field(Weapons.ForceGun, "Power")
local s_Distance = Ref.Field(Weapons.PickUpGun, "Distance")
local s_KeepHolding = Ref.Field(Weapons.PickUpGun, "KeepHolding")
local s_Range = Ref.Field(Weapons.TeleportGun, "Range")
local s_BlackwallMode = Ref.Field(Weapons.Blackwall, "Mode")
local s_BlackwallModes = nil

local function BlackwallModes()
    if s_BlackwallModes then return s_BlackwallModes end

    s_BlackwallModes = Rows.Choices(Weapons.Blackwall.Modes, KEY .. "blackwallmodes.")
    return s_BlackwallModes
end

local function Blackwall()
    Widgets.Break(L(KEY .. "blackwall"))
    Row.Dropdown("blackwallmode", s_BlackwallMode, BlackwallModes())
end

local function Controls()
    local controls = Weapons.Controls
    Widgets.Break(L(KEY .. "controls"))
    for _, action in ipairs(controls.Actions) do
        Row.KeyBind("keys." .. action:lower(), controls.Binds[action], controls.Fill)
    end
    Row.Button("resetkeys", controls.Reset)
end

local function View()
    Row.SliderFloat("forcepower", s_Power, 5, 100, 5, "%.0f")
    Row.SliderFloat("pickupdistance", s_Distance, 3, 20, 0.5, "%.1f m")
    Row.Toggle("keepholding", s_KeepHolding)
    GunBeamView.Row()
    Row.SliderFloat("teleportrange", s_Range, 25, 500, 25, "%.0f m")
    BlackHoleView.Rows()
    MagnetView.Rows()
    Blackwall()
    Controls()
end

WeaponSettingsView.Menu = Submenu.Create("weapons.settings.label", View)

return WeaponSettingsView
