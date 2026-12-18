local Ref = require("Core/Ref")
local Widgets = require("Widgets/Widgets")
local Rows = require("View/Rows")
local MagnetGun = require("Features/Weapons/Magnet/MagnetGun")

local MagnetView = {}

local KEY = "weapons.settings.magnet."

local Row = Rows.Prefix(KEY)

local s_Distance = Ref.Field(MagnetGun, "Distance")
local s_Range = Ref.Field(MagnetGun, "Range")
local s_Power = Ref.Field(MagnetGun, "Power")

function MagnetView.Rows()
    Widgets.Break(L(KEY .. "title"))
    Row.SliderFloat("distance", s_Distance, 5, 40, 1, "%.0f m")
    Row.SliderFloat("range", s_Range, 10, 60, 5, "%.0f m")
    Row.SliderFloat("power", s_Power, 10, 60, 5, "%.0f")
end

return MagnetView
