local Animation = require("Core/Animation")
local ButtonIcons = require("Core/ButtonIcons")
local Draw = require("Core/Draw")
local State = require("Core/State")
local Style = require("Style/Style")
local Scale = require("Style/Scale")
local Math = require("Utils/Math")
local Hud = require("Utils/Hud")
local Vehicle = require("Utils/Vehicle")
local KeyBind = require("Widgets/KeyBind/KeyBind")
local FlyState = require("Features/Vehicles/Fly/FlyState")
local FlySteer = require("Features/Vehicles/Fly/FlySteer")
local FlyInput = require("Features/Vehicles/Fly/FlyInput")

local FlyHud = {}

local KEY = "vehicles.fly.panel."
local FADE = 10
local SHARE_EASE = 12
local GLOW_EASE = 8
local GLOW_BOOST = 0.7
local LIGHT_EASE = 14
local DIM_EASE = 6
local DIM_LANDING = 0.4
local KEY_REST = 0.75
local STALE_TIME = 0.5
local MIN_ALPHA = 0.01
local UNITS_EVERY = 1
local PRESSED = 0.05
local HOVER_SPEED = 1
local HOVER_CLIMB = 0.5
local COMPASS_STEP = 45
local TRACK_ALPHA = 0.16
local GUIDE_MIDDLE = 665 / 1080
local ROUNDING = 4
local STICK = "LS"

local GAUGE = { Width = 310, Height = 66, Bottom = 105, Side = 17, Right = 15, Bar = 3, SpeedY = 8, HeightY = 17, TrackY = 50, Track = 5 }
local GUIDE = { Edge = 50, Narrowest = 220, Side = 15, Pad = 13, Bar = 3, Top = 7, Line = 1, Gap = 5, KeyGap = 4, LabelGap = 10 }

local ROWS = {
    { Label = "forward", First = "Forward", Second = "SlowDown" },
    { Label = "turn", First = "TurnLeft", Second = "TurnRight" },
    { Label = "updown", First = "Up", Second = "Down" },
    { Label = "boost", First = "Boost" },
    { Label = "tilt", First = "NoseDown", Second = "NoseUp", Stick = true },
    { Label = "roll", First = "RollLeft", Second = "RollRight", Stick = true }
}

local CELLS = {
    { Key = "speed", Text = "Speed" },
    { Key = "height", Text = "Height" },
    { Key = "climb", Text = "Climb" },
    { Key = "heading", Text = "Heading" }
}
local COMPASS = { "n", "ne", "e", "se", "s", "sw", "w", "nw" }

local s_SeenAt = 0
local s_Gauge = 0
local s_Guide = 0
local s_Share = 0
local s_Glow = 0
local s_Dim = 1
local s_Lit = { 0, 0, 0, 0, 0, 0 }
local s_UseMph = false
local s_UnitsAt = 0
local s_Text = { Speed = "", Up = "", Height = "", Climb = "", Heading = "", Mode = "" }
local s_Hot = false

local function Lit(flight, index)
    local pad = flight.Pad
    if flight.State ~= FlyState.Flying or not pad then return false end
    if index == 1 then return pad.Gas > PRESSED or pad.Brake > PRESSED end
    if index == 2 then return pad.Yaw ~= 0 end
    if index == 3 then return pad.Climb ~= 0 end
    if index == 4 then return pad.Boosting end
    if index == 5 then return pad.Pitch ~= 0 end
    return pad.Roll ~= 0
end

local function Compass(yaw)
    local bearing = (-yaw) % 360
    local way = math.floor(bearing / COMPASS_STEP + 0.5) % #COMPASS
    return L(KEY .. "compass." .. COMPASS[way + 1])
end

local function Climb(rate)
    local whole = math.floor(rate + 0.5)
    local value = whole > 0 and ("+" .. tostring(whole)) or tostring(whole)
    return tip(KEY .. "climb", { value = value })
end

local function Mode(flight, boosting)
    if flight.State ~= FlyState.Flying then return L(KEY .. "modes.landing"), false end
    if boosting then return L(KEY .. "modes.boost"), true end
    if flight.Speed < HOVER_SPEED and math.abs(flight.Move.z) < HOVER_CLIMB then return L(KEY .. "modes.hover"), false end
    return L(KEY .. "modes.flying"), false
end

local function Read(flight, now)
    if now >= s_UnitsAt or now < s_UnitsAt - UNITS_EVERY * 2 then
        s_UnitsAt = now + UNITS_EVERY
        s_UseMph = Vehicle.GameUsesMph()
    end

    local height = tostring(math.floor(flight.Height + 0.5))
    s_Text.Speed = Vehicle.SpeedText(Vehicle.MetresToMph(flight.Speed), s_UseMph)
    s_Text.Up = tip("vehicles.fly.gauge.up", { height = height })
    s_Text.Height = tip(KEY .. "height", { height = height })
    s_Text.Climb = Climb(flight.Move.z)
    s_Text.Heading = Compass(flight.Yaw)
end

function FlyHud.Step(flight, options, delta, now, onPage)
    s_SeenAt = now
    local flying = flight.State ~= FlyState.Idle
    if not flying and s_Gauge == 0 and s_Guide == 0 then return end

    local quiet = not flying or Hud.Hidden()
    local gauge = options.Hud and not quiet
    local guide = options.Guide and not quiet and (not State.Menu.Open or onPage)
    s_Gauge = Animation.Animate(s_Gauge, gauge and 1 or 0, FADE, delta)
    s_Guide = Animation.Animate(s_Guide, guide and 1 or 0, FADE, delta)
    if s_Gauge < MIN_ALPHA and not gauge then s_Gauge = 0 end
    if s_Guide < MIN_ALPHA and not guide then s_Guide = 0 end
    if not flying or (s_Gauge == 0 and s_Guide == 0) then return end

    local boosting = flight.State == FlyState.Flying and flight.Pad.Boosting == true
    local top = math.max(FlySteer.TopNow(options, true), 1)
    s_Share = Animation.Animate(s_Share, Math.Clamp(flight.Speed / top, 0, 1), SHARE_EASE, delta)
    s_Glow = Animation.Animate(s_Glow, boosting and GLOW_BOOST or 0, GLOW_EASE, delta)
    s_Dim = Animation.Animate(s_Dim, flight.State == FlyState.Flying and 1 or DIM_LANDING, DIM_EASE, delta)
    for index = 1, #ROWS do
        s_Lit[index] = Animation.Animate(s_Lit[index], Lit(flight, index) and 1 or 0, LIGHT_EASE, delta)
    end

    s_Text.Mode, s_Hot = Mode(flight, boosting)
    Read(flight, now)
end

local function Paint(name, x, y, width, height, alpha, painter, ...)
    local previous = Draw.GetAlpha()
    Draw.SetAlpha(alpha)

    local ok, err = true, nil
    if Draw.BeginWindow(name, x, y, width, height) then ok, err = pcall(painter, x, y, width, height, ...) end
    Draw.EndWindow()
    Draw.SetAlpha(previous)

    if not ok then error(err, 0) end
end

local function RightText(right, y, color, text, size)
    local width = Draw.TextSize(text, size)
    Draw.Text(right - width, y, color, text, size)
end

local function PaintGauge(x, y, width, height)
    local font = Scale.FontSize()
    Draw.Card(x, y, width, height, Scale.S(ROUNDING), Style.Background, Style.Accent, Scale.S(GAUGE.Bar))
    Draw.Text(x + Scale.S(GAUGE.Side), y + Scale.S(GAUGE.SpeedY), Style.Text, s_Text.Speed, font * 1.8)
    RightText(x + width - Scale.S(GAUGE.Right), y + Scale.S(GAUGE.HeightY), Style.TextSoft, s_Text.Up, font * 1.1)

    local trackX = x + Scale.S(GAUGE.Side)
    local trackWidth = width - Scale.S(GAUGE.Side + GAUGE.Right)
    local trackY = y + Scale.S(GAUGE.TrackY)
    local trackHeight = Scale.S(GAUGE.Track)
    Draw.RectFilled(trackX, trackY, trackWidth, trackHeight, Draw.WithAlpha(Style.Text, TRACK_ALPHA), trackHeight * 0.5)
    if s_Share > 0.001 then
        local fill = Animation.LerpColor(Style.Accent, Style.Text, s_Glow)
        Draw.RectFilled(trackX, trackY, math.max(trackHeight, trackWidth * s_Share), trackHeight, fill, trackHeight * 0.5)
    end
end

local function DrawGauge()
    local screenWidth, screenHeight = GetDisplayResolution()
    local width, height = Scale.S(GAUGE.Width), Scale.S(GAUGE.Height)
    local x = (screenWidth - width) * 0.5
    local y = screenHeight - Scale.S(GAUGE.Bottom) - height
    Paint("##EasyTrainerFlyGauge", x, y, width, height, s_Gauge, PaintGauge)
end

local function Names(binding, pad)
    local parts = {}
    if pad then
        for _, flag in ipairs(binding.Buttons) do table.insert(parts, KeyBind.ButtonName(flag)) end
    else
        for _, vk in ipairs(binding.Keys) do table.insert(parts, KeyBind.KeyName(vk)) end
    end
    return table.concat(parts, " + ")
end

local function RowKeys(row, binds, pad)
    local first = Names(FlyInput.Binding(binds, row.First), pad)
    local second = row.Second and Names(FlyInput.Binding(binds, row.Second), pad) or ""
    if pad and row.Stick then
        local extra = first ~= "" and (first .. " + " .. STICK) or STICK
        return extra, second
    end
    return first, second
end

local function Measure(options, scale)
    local pad = State.IsController()
    local font = Scale.FontSize() * scale
    local iconSize = font * 0.85
    local gap = Scale.S(GUIDE.KeyGap) * scale
    local layout = { Font = font, Small = font * 0.8, Icon = iconSize, Rows = {}, KeysWidth = 0, LabelWidth = 0 }

    for index, row in ipairs(ROWS) do
        local first, second = RowKeys(row, options.Binds, pad)
        local firstWidth = ButtonIcons.Width(first, iconSize, true)
        local secondWidth = ButtonIcons.Width(second, iconSize, true)
        local keys = firstWidth + secondWidth + ((firstWidth > 0 and secondWidth > 0) and gap * 2 or 0)
        local label = L(KEY .. "rows." .. row.Label)
        layout.Rows[index] = { First = first, Second = second, FirstWidth = firstWidth, Label = label }
        layout.KeysWidth = math.max(layout.KeysWidth, keys)
        layout.LabelWidth = math.max(layout.LabelWidth, (Draw.TextSize(label, font)))
    end

    local side = Scale.S(GUIDE.Side) * scale
    local padRight = Scale.S(GUIDE.Pad) * scale
    layout.Side = side
    layout.Pad = padRight
    layout.Gap = gap
    layout.LabelX = side + layout.KeysWidth + Scale.S(GUIDE.LabelGap) * scale
    layout.Width = math.max(Scale.S(GUIDE.Narrowest) * scale, layout.LabelX + layout.LabelWidth + padRight)
    layout.TitleY = Scale.S(GUIDE.Top) * scale
    layout.LineTop = layout.TitleY + font * 1.35
    layout.RowH = font * 1.9
    layout.RowsTop = layout.LineTop + Scale.S(GUIDE.Gap) * scale
    layout.LineLow = layout.RowsTop + layout.RowH * #ROWS + Scale.S(GUIDE.Gap) * scale
    layout.NameY = layout.LineLow + Scale.S(GUIDE.Gap) * scale
    layout.ValueY = layout.NameY + layout.Small * 1.25
    layout.Height = layout.ValueY + font * 1.3 + Scale.S(GUIDE.Top) * scale
    return layout
end

local function PaintRow(layout, index, x, y)
    local row = layout.Rows[index]
    local lit = s_Lit[index]
    local middle = y + layout.RowsTop + layout.RowH * (index - 0.5)
    local keyAlpha = Animation.Lerp(KEY_REST, 1, lit) * s_Dim
    local cursor = x + layout.Side
    if row.First ~= "" then
        ButtonIcons.Draw(row.First, cursor, middle, layout.Icon, keyAlpha, true)
        cursor = cursor + row.FirstWidth + layout.Gap * 2
    end
    if row.Second ~= "" then ButtonIcons.Draw(row.Second, cursor, middle, layout.Icon, keyAlpha, true) end

    local _, textHeight = Draw.TextSize(row.Label, layout.Font)
    local color = Animation.LerpColor(Style.Text, Style.Accent, lit)
    Draw.Text(x + layout.LabelX, middle - textHeight * 0.5, Draw.ScaleAlpha(color, s_Dim), row.Label, layout.Font)
end

local function Cells(options)
    if options.Hud then return 3, 2 end
    return 1, 3
end

local function PaintCells(layout, x, y, options)
    local first, count = Cells(options)
    local span = (layout.Width - layout.Side - layout.Pad) / count
    for slot = 0, count - 1 do
        local cell = CELLS[first + slot]
        local cellX = x + layout.Side + span * slot
        Draw.Text(cellX, y + layout.NameY, Style.TextSoft, L(KEY .. "cells." .. cell.Key), layout.Small)
        Draw.Text(cellX, y + layout.ValueY, Style.Text, s_Text[cell.Text], layout.Font)
    end
end

local function PaintGuide(x, y, width, height, layout, options)
    Draw.Card(x, y, width, height, Scale.S(ROUNDING), Style.Background, Style.Accent, Scale.S(GUIDE.Bar))
    Draw.Text(x + layout.Side, y + layout.TitleY, Style.Text, L(KEY .. "title"), layout.Font)
    RightText(x + width - layout.Pad, y + layout.TitleY, s_Hot and Style.Accent or Style.TextSoft, s_Text.Mode, layout.Font)

    local lineWidth = width - layout.Side - layout.Pad
    local line = math.max(1, Scale.S(GUIDE.Line))
    Draw.RectFilled(x + layout.Side, y + layout.LineTop, lineWidth, line, Style.Border)
    for index = 1, #ROWS do PaintRow(layout, index, x, y) end
    Draw.RectFilled(x + layout.Side, y + layout.LineLow, lineWidth, line, Style.Border)
    PaintCells(layout, x, y, options)
end

local function DrawGuide(options)
    local scale = Math.Clamp((tonumber(options.GuideScale) or 100) / 100, 0.5, 1.5)
    local layout = Measure(options, scale)
    local screenWidth, screenHeight = GetDisplayResolution()
    local edge = Scale.S(GUIDE.Edge)
    local x = options.GuideSide == "Left" and edge or (screenWidth - edge - layout.Width)
    local y = Math.Clamp(screenHeight * GUIDE_MIDDLE - layout.Height * 0.5, 0, math.max(0, screenHeight - layout.Height))
    Paint("##EasyTrainerFlyGuide", x, y, layout.Width, layout.Height, s_Guide, PaintGuide, layout, options)
end

-- the frame loop keeps running in the pause menu, map and photo mode, so the fly huds have to hide themselves there
function FlyHud.Draw(options)
    if (s_Gauge <= 0 and s_Guide <= 0) or os.clock() - s_SeenAt > STALE_TIME or Hud.Hidden() then return end
    if s_Gauge > MIN_ALPHA then DrawGauge() end
    if s_Guide > MIN_ALPHA then DrawGuide(options) end
end

function FlyHud.Reset()
    s_SeenAt = 0
    s_Gauge = 0
    s_Guide = 0
    s_Share = 0
    s_Glow = 0
    s_Dim = 1
    for index = 1, #s_Lit do s_Lit[index] = 0 end
    s_Hot = false
end

return FlyHud
