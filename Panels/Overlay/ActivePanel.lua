local Animation = require("Core/Animation")
local Draw = require("Core/Draw")
local State = require("Core/State")
local Scale = require("Style/Scale")
local Shades = require("Panels/Overlay/Shades")
local Placement = require("Panels/Overlay/Placement")

local ActivePanel = {}

local PAD = 8
local GAP = 10
local BAR = 3
local LINE = 1.45
local STRIP_GAP = 2
local VALUE_ALPHA = 0.7
local SLIDE = 40
local SLIDE_SPEED = 9
local RAINBOW_SPEED = 40
local RAINBOW_STEP = 18
local ROUNDING = 3

local s_Slides = {}

local function Look(settings)
    local size = (settings.Size or 100) / 100
    local accent, text, background = Shades.Theme()
    local font = Scale.FontSize() * size
    return {
        Size = size,
        Font = font,
        Pad = Scale.S(PAD) * size,
        Gap = Scale.S(GAP) * size,
        Bar = settings.Bar and math.max(1, Scale.S(BAR) * size) or 0,
        LineHeight = font * LINE,
        Style = settings.Style,
        Colour = settings.Colour,
        Accent = accent,
        Text = text,
        Back = Draw.WithAlpha(background, (settings.Back or 0) / 100),
        Side = Placement.Side(settings.Place, settings.X)
    }
end

local function Shade(look, index, count)
    if look.Colour == "theme" then return look.Accent end
    if look.Colour == "fade" then
        if count <= 1 then return look.Accent end
        return Shades.Mix(look.Accent, look.Text, (index - 1) / (count - 1))
    end
    if look.Colour == "rainbow" then return Shades.Hsv((State.Time.Time * RAINBOW_SPEED) + (index * RAINBOW_STEP), 70, 100) end
    return Shades.Hud(look.Colour) or look.Accent
end

function ActivePanel.Measure(entry)
    local look = Look(entry.Settings)
    entry.Look = look

    local widest = 0
    for _, row in ipairs(entry.Rows) do
        row.TextWidth = Draw.TextSize(row.Text, look.Font)
        row.ValueWidth = row.Value and Draw.TextSize(row.Value, look.Font) or 0
        row.Width = row.TextWidth + (row.Value and (look.Gap + row.ValueWidth) or 0)
        widest = math.max(widest, row.Width)
    end
    look.Inner = widest
    local width = widest + (look.Pad * 2) + look.Bar
    local height = #entry.Rows * look.LineHeight
    if look.Style == "OneBox" then height = height + look.Pad end
    return width, height
end

local function Slide(row, live)
    local key = row.Key or row.Text
    local progress = s_Slides[key] or 0
    progress = Animation.Animate(progress, live and 1 or 0, SLIDE_SPEED, State.Time.Delta)
    s_Slides[key] = progress
    return progress
end

local function StripX(x, width, stripWidth, side)
    if side == 2 then return x + width - stripWidth end
    if side == 1 then return x + ((width - stripWidth) * 0.5) end
    return x
end

local function PaintRow(look, row, shade, left, top, valueColor)
    local textTop = top + ((look.LineHeight - look.Font) * 0.5)
    local nameColor = row.Kind == "item" and shade or look.Text
    if look.Style == "JustText" then
        Draw.ShadowText(left, textTop, nameColor, row.Text, look.Font, Draw.RGBA(0, 0, 0, 160))
        if row.Value then Draw.ShadowText(left + row.TextWidth + look.Gap, textTop, valueColor, row.Value, look.Font, Draw.RGBA(0, 0, 0, 160)) end
        return
    end
    Draw.Text(left, textTop, nameColor, row.Text, look.Font)
    if row.Value then Draw.Text(left + row.TextWidth + look.Gap, textTop, valueColor, row.Value, look.Font) end
end

function ActivePanel.Paint(entry)
    local look, motion = entry.Look, entry.Motion
    local x, y, width, height = motion.X, motion.Y, entry.Width, entry.Height
    local rounding = Scale.S(ROUNDING) * look.Size
    local valueColor = Draw.ScaleAlpha(look.Text, VALUE_ALPHA)
    local count = 0
    for _, row in ipairs(entry.Rows) do
        if row.Kind == "item" then count = count + 1 end
    end

    if look.Style == "OneBox" then
        Draw.RectFilled(x, y, width, height, look.Back, rounding)
        if look.Bar > 0 then
            local barX = look.Side == 2 and (x + width - look.Bar) or x
            Draw.RectFilled(barX, y, look.Bar, height, look.Accent)
        end
    end

    local seen, item = {}, 0
    for index, row in ipairs(entry.Rows) do
        if row.Kind == "item" then item = item + 1 end
        local shade = Shade(look, item, count)
        local top = y + ((index - 1) * look.LineHeight) + (look.Style == "OneBox" and look.Pad * 0.5 or 0)
        local stripWidth = row.Width + (look.Pad * 2) + look.Bar
        local stripX = StripX(x, width, stripWidth, look.Side)
        local left = stripX + look.Pad + ((look.Side ~= 2) and look.Bar or 0)

        if look.Style == "Strips" then
            local progress = Slide(row, entry.Live)
            seen[row.Key or row.Text] = true
            local shift = (1 - Animation.EaseOut(progress)) * Scale.S(SLIDE) * (look.Side == 2 and 1 or -1)
            stripX, left = stripX + shift, left + shift
            local previous = Draw.GetAlpha()
            Draw.SetAlpha(previous * progress)
            Draw.RectFilled(stripX, top, stripWidth, look.LineHeight - Scale.S(STRIP_GAP), look.Back, rounding)
            if look.Bar > 0 then
                local barX = look.Side == 2 and (stripX + stripWidth - look.Bar) or stripX
                Draw.RectFilled(barX, top, look.Bar, look.LineHeight - Scale.S(STRIP_GAP), shade)
            end
            PaintRow(look, row, shade, left, top, valueColor)
            Draw.SetAlpha(previous)
        else
            if look.Style == "JustText" then left = StripX(x, width, row.Width, look.Side) end
            PaintRow(look, row, shade, left, top, valueColor)
        end
    end

    if look.Style == "Strips" then
        for key in pairs(s_Slides) do
            if not seen[key] then s_Slides[key] = nil end
        end
    end
    if State.CursorShown() then Draw.Rect(x, y, width, height, look.Accent, rounding, nil, Placement.Dragging(motion) and 2 or 1) end
end

function ActivePanel.Reset()
    s_Slides = {}
end

return ActivePanel
