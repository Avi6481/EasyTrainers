local Ref = require("Core/Ref")
local Widgets = require("Widgets/Widgets")
local Rows = require("View/Rows")
local PerkFilter = require("Features/Development/PerkFilter")

local PerkFilterRow = {}

local s_Mode = Ref.Choice(PerkFilter, "Mode", PerkFilter.Modes)
local s_Items = nil

local function Items()
    if s_Items then return s_Items end

    s_Items = Rows.Choices(PerkFilter.Modes, "development.perkfilter.modes.", { Lower = true })
    return s_Items
end

function PerkFilterRow.Draw()
    Rows.Dropdown("development.perkfilter", s_Mode, Items())
end

function PerkFilterRow.Empty()
    Widgets.ValueRow(L("development.perkfilter.none"), "")
end

return PerkFilterRow
