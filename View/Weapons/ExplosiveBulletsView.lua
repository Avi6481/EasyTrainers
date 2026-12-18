local Ref = require("Core/Ref")
local Submenu = require("Navigation/Submenu")
local Widgets = require("Widgets/Widgets")
local Rows = require("View/Rows")
local Weapons = require("Features/Weapons/Weapons")

local ExplosiveBulletsView = {}

local Explosive = Weapons.ExplosiveBullets

local KEY = "weapons.explosivebullets."

local Row = Rows.Prefix(KEY)

local s_Enabled = Ref.Field(Explosive, "Enabled")
local s_Type = Ref.Field(Explosive, "Type")
local s_Damage = Ref.Field(Explosive, "Damage")
local s_Rate = Ref.Field(Explosive, "Rate")
local s_Chance = Ref.Field(Explosive, "Chance")
local s_OnEnemies = Ref.Field(Explosive, "OnEnemies")
local s_OnSurfaces = Ref.Field(Explosive, "OnSurfaces")
local s_Types = nil

local function Types()
    if s_Types then return s_Types end

    s_Types = Rows.Choices(Explosive.Types, KEY .. "types.", { Field = "Key" })
    return s_Types
end

local function View()
    Rows.Toggle("weapons.explosivebullets", s_Enabled)
    Row.Dropdown("type", s_Type, Types())

    Widgets.Break(L(KEY .. "explosions"))
    Row.SliderInt("damage", s_Damage, 0, 5000, 100, "%d%%")
    Row.SliderInt("rate", s_Rate, 1, 25, 1, "%d/s")
    Row.SliderInt("chance", s_Chance, 5, 100, 5, "%d%%")
    Row.Toggle("onenemies", s_OnEnemies)
    Row.Toggle("onsurfaces", s_OnSurfaces)
end

ExplosiveBulletsView.Menu = Submenu.Create("weapons.explosivebullets.label", View)

return ExplosiveBulletsView
