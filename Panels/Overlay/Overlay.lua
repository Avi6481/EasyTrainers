local Draw = require("Core/Draw")
local State = require("Core/State")
local Scale = require("Style/Scale")
local Shades = require("Panels/Overlay/Shades")
local Placement = require("Panels/Overlay/Placement")
local ActivePanel = require("Panels/Overlay/ActivePanel")

local Overlay = {}

local PAD = 10
local GAP = 12
local BAR = 3
local LINE = 1.4
local LABEL_ALPHA = 0.65
local WRAP = 0.6
local ROUNDING = 4
local MIN_ALPHA = 0.01

local s_Motions = {}

local function Motion(id)
    local motion = s_Motions[id]
    if not motion then
        motion = { Alpha = 0 }
        s_Motions[id] = motion
    end
    return motion
end

local function Look(settings)
    local size = (settings.Size or 100) / 100
    local accent, text, background = Shades.Theme()
    local custom = settings.Colour ~= "theme" and Shades.Hud(settings.Colour)
    if custom then accent, text = custom, custom end
    return {
        Size = size,
        Font = Scale.FontSize() * size,
        Pad = Scale.S(PAD) * size,
        Gap = Scale.S(GAP) * size,
        Bar = settings.Bar and math.max(1, Scale.S(BAR) * size) or 0,
        Names = settings.Names ~= false,
        Stacked = settings.Flow ~= "SideBySide",
        Accent = accent,
        Text = text,
        Back = Draw.WithAlpha(background, (settings.Back or 0) / 100)
    }
end

local function MeasureStacked(rows, look)
    local labelWidth, valueWidth = 0, 0
    for _, row in ipairs(rows) do
        row.ValueWidth = Draw.TextSize(row.Value, look.Font)
        valueWidth = math.max(valueWidth, row.ValueWidth)
        if look.Names and row.Label ~= "" then labelWidth = math.max(labelWidth, Draw.TextSize(row.Label, look.Font)) end
    end
    local lineHeight = look.Font * LINE
    local gap = labelWidth > 0 and look.Gap or 0
    look.LabelWidth = labelWidth
    look.LineHeight = lineHeight
    return (look.Pad * 2) + look.Bar + labelWidth + gap + valueWidth, (look.Pad * 2) + (#rows * lineHeight)
end

local function MeasureSide(rows, look)
    local screenWidth = GetDisplayResolution()
    local limit = screenWidth * WRAP
    local lineHeight = look.Font * LINE
    local x, line, widest = 0, 0, 0
    for _, row in ipairs(rows) do
        local labelWidth = (look.Names and row.Label ~= "") and Draw.TextSize(row.Label, look.Font) or 0
        local valueWidth = Draw.TextSize(row.Value, look.Font)
        local width = labelWidth + (labelWidth > 0 and look.Gap * 0.5 or 0) + valueWidth
        if x > 0 and x + look.Gap + width > limit then
            line = line + 1
            x = 0
        end
        if x > 0 then x = x + look.Gap end
        row.X, row.Line, row.LabelWidth = x, line, labelWidth
        x = x + width
        widest = math.max(widest, x)
    end
    look.LineHeight = lineHeight
    return (look.Pad * 2) + look.Bar + widest, (look.Pad * 2) + ((line + 1) * lineHeight)
end

local function PaintRows(x, y, width, rows, look)
    local left = x + look.Pad + look.Bar
    local labelColor = Draw.ScaleAlpha(look.Text, LABEL_ALPHA)
    for index, row in ipairs(rows) do
        local color = Shades.Tone(row.Tone, look.Text, look.Accent)
        if look.Stacked then
            local top = y + look.Pad + ((index - 1) * look.LineHeight) + ((look.LineHeight - look.Font) * 0.5)
            if look.LabelWidth > 0 then
                if row.Label ~= "" then Draw.Text(left, top, labelColor, row.Label, look.Font) end
                Draw.Text(x + width - look.Pad - row.ValueWidth, top, color, row.Value, look.Font)
            else
                Draw.Text(left, top, color, row.Value, look.Font)
            end
        else
            local top = y + look.Pad + (row.Line * look.LineHeight) + ((look.LineHeight - look.Font) * 0.5)
            local at = left + row.X
            if row.LabelWidth > 0 then
                Draw.Text(at, top, labelColor, row.Label, look.Font)
                at = at + row.LabelWidth + (look.Gap * 0.5)
            end
            Draw.Text(at, top, color, row.Value, look.Font)
        end
    end
end

local function Paint(entry)
    local look, motion = entry.Look, entry.Motion
    local x, y, width, height = motion.X, motion.Y, entry.Width, entry.Height
    local rounding = Scale.S(ROUNDING) * look.Size
    Draw.RectFilled(x, y, width, height, look.Back, rounding)
    if look.Bar > 0 then Draw.LeftAccent(x, y, height, look.Accent, rounding, look.Bar) end
    PaintRows(x, y, width, entry.Rows, look)
    if State.CursorShown() then Draw.Rect(x, y, width, height, look.Accent, rounding, nil, Placement.Dragging(motion) and 2 or 1) end
end

local function Window(entry, paint)
    local motion = entry.Motion
    local previous = Draw.GetAlpha()
    Draw.SetAlpha(previous * motion.Alpha)

    local ok, err = true, nil
    if Draw.BeginWindow("##EasyTrainerOverlay" .. entry.Id, motion.X, motion.Y, entry.Width, entry.Height) then
        ok, err = pcall(paint, entry)
    end
    Draw.EndWindow()
    Draw.SetAlpha(previous)
    if not ok then error(err, 0) end
end

local function Measure(entry)
    entry.Motion = Motion(entry.Id)
    if entry.Live then entry.Motion.Rows = entry.Rows end
    entry.Rows = entry.Motion.Rows
    if not entry.Rows or (not entry.Live and entry.Motion.Alpha < MIN_ALPHA) then return false end

    if entry.Active then
        entry.Width, entry.Height = ActivePanel.Measure(entry)
        return true
    end
    entry.Look = Look(entry.Settings)
    if entry.Look.Stacked then
        entry.Width, entry.Height = MeasureStacked(entry.Rows, entry.Look)
    else
        entry.Width, entry.Height = MeasureSide(entry.Rows, entry.Look)
    end
    return true
end

local function Lift(entries, index)
    local entry = entries[index]
    local place = entry.Settings.Place
    if Placement.Custom(place) then return 0 end

    local lift, first = 0, nil
    for before = 1, index - 1 do
        local other = entries[before]
        if other.Live and other.Shown and other.Settings.Place == place then
            first = first or other.Height
            if Placement.Bottom(place) then
                lift = lift - (other.Height + Placement.Gap())
            else
                lift = lift + other.Height + Placement.Gap()
            end
        end
    end
    if first and Placement.Middle(place) then lift = lift + ((entry.Height - first) * 0.5) end
    return lift
end

function Overlay.Draw(entries)
    for _, entry in ipairs(entries) do entry.Shown = Measure(entry) end

    for index, entry in ipairs(entries) do
        if entry.Shown then
            local settings = entry.Settings
            local px, py = Placement.Anchor(settings.Place, settings.X, settings.Y)
            local x, y = Placement.Spot(px, py, entry.Width, entry.Height, Lift(entries, index))
            Placement.Glide(entry.Motion, x, y, entry.Width, entry.Height, entry.Live)
            if entry.Live and Placement.Drag(entry.Motion, settings) then
                px, py = Placement.Anchor(settings.Place, settings.X, settings.Y)
                entry.Motion.X, entry.Motion.Y = Placement.Spot(px, py, entry.Width, entry.Height, 0)
            end
            if entry.Motion.Alpha >= MIN_ALPHA then
                Window(entry, entry.Active and ActivePanel.Paint or Paint)
            end
        end
    end
end

function Overlay.Hide()
    for _, motion in pairs(s_Motions) do motion.Alpha = 0 end
    Placement.Clear()
end

function Overlay.Reset()
    s_Motions = {}
    Placement.Clear()
    ActivePanel.Reset()
end

return Overlay
