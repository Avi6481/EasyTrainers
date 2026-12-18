local Ref = require("Core/Ref")
local Widgets = require("Widgets/Widgets")
local Rows = require("View/Rows")
local BlackHole = require("Features/Weapons/BlackHole/BlackHole")

local BlackHoleView = {}

local KEY = "weapons.settings.blackhole."

local Row = Rows.Prefix(KEY)

local s_Range = Ref.Field(BlackHole, "Range")
local s_Time = Ref.Field(BlackHole, "Time")
local s_End = Ref.Choice(BlackHole, "End", BlackHole.Ends)
local s_Look = Ref.Choice(BlackHole, "Look", BlackHole.Looks)
local s_Ends = nil
local s_Looks = nil

local function Ends()
    if s_Ends then return s_Ends end

    s_Ends = Rows.Choices(BlackHole.Ends, KEY .. "ends.", { Lower = true })
    return s_Ends
end

local function Looks()
    if s_Looks then return s_Looks end

    s_Looks = Rows.Choices(BlackHole.Looks, KEY .. "looks.", { Lower = true })
    return s_Looks
end

function BlackHoleView.Rows()
    Widgets.Break(L(KEY .. "title"))
    Row.SliderFloat("range", s_Range, 5, 100, 5, "%.0f m")
    Row.SliderFloat("time", s_Time, 3, 15, 1, "%.0f s")
    Row.Dropdown("end", s_End, Ends())
    Row.Dropdown("look", s_Look, Looks())
end

return BlackHoleView
