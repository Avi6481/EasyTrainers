local Ref = require("Core/Ref")
local Rows = require("View/Rows")
local GunBeam = require("Features/Weapons/GunBeam")

local GunBeamView = {}

local KEY = "weapons.settings.gunbeam"

local s_Style = Ref.Choice(GunBeam, "Style", GunBeam.Styles)
local s_Styles = nil

local function Styles()
    if s_Styles then return s_Styles end

    s_Styles = Rows.Choices(GunBeam.Styles, KEY .. ".styles.", { Lower = true })
    return s_Styles
end

function GunBeamView.Row()
    Rows.Dropdown(KEY, s_Style, Styles())
end

return GunBeamView
