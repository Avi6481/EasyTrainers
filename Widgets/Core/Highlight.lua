local Animation = require("Core/Animation")
local ButtonIcons = require("Core/ButtonIcons")
local Draw = require("Core/Draw")
local Language = require("Core/Language")
local State = require("Core/State")
local Style = require("Style/Style")
local Layout = require("Style/Layout")
local Scale = require("Style/Scale")
local Navigation = require("Navigation/Navigation")
local HighlightStyle = require("Widgets/Core/HighlightStyle")

local Highlight = {}

local s_Y = 0
local s_Velocity = 0
local s_Placed = false
local s_NextHint = ""
local s_Hint = ""
local s_HintAlpha = 0
local s_NextHintInset = 0
local s_HintInset = 0
local s_HoldFrames = 0

local function UpdateHint()
    if s_NextHint ~= "" then
        s_Hint = s_NextHint
        s_HintInset = Animation.Animate(s_HintInset, s_NextHintInset, HighlightStyle.HintFadeSpeed, State.Time.Delta)
    end

    local target = s_NextHint == "" and 0 or 1
    s_HintAlpha = Animation.Animate(s_HintAlpha, target, HighlightStyle.HintFadeSpeed, State.Time.Delta)
    s_NextHint = ""
    s_NextHintInset = 0
end

local function HintSize()
    return Scale.FontSize() * HighlightStyle.HintScale
end

local function DrawHint(x, y, w, h)
    if not HighlightStyle.ShowHint or s_Hint == "" or s_HintAlpha < 0.01 then return end

    local size = HintSize()
    local width = ButtonIcons.Width(s_Hint, size)
    local padding = Scale.S(Layout.Padding)
    local left = Language.IsRTL() and (x + padding + s_HintInset) or (x + w - padding - s_HintInset - width)
    ButtonIcons.Draw(s_Hint, left, y + (h * 0.5), size, s_HintAlpha)
end

function Highlight.HintWidth(text)
    if not HighlightStyle.ShowHint or not text or text == "" then return 0 end
    return ButtonIcons.Width(text, HintSize())
end

function Highlight.ResetHighlight()
    s_Placed = false
    s_Velocity = 0
    s_HintAlpha = 0
    s_HoldFrames = 1
end

function Highlight.SetHint(text, rightInset)
    s_NextHint = text or ""
    s_NextHintInset = rightInset or 0
end

function Highlight.SelectHint()
    local device = State.Device.Device
    if device == State.Devices.Controller then return HighlightStyle.ShowControllerHint and "A" or nil end
    if device == State.Devices.Keyboard then return HighlightStyle.ShowKeyboardHint and "Enter" or nil end
    return HighlightStyle.ShowMouseHint and "Click" or nil
end

function Highlight.DrawHighlight()
    local nav = Navigation.State
    UpdateHint()

    if s_HoldFrames > 0 then
        s_HoldFrames = s_HoldFrames - 1
        return
    end

    if nav.Total <= 0 or not Navigation.IsSelectable(nav.Current) then
        s_Placed = false
        return
    end

    local content = Navigation.Content()
    local height = Scale.S(Layout.OptionHeight)
    local rounding = Scale.S(HighlightStyle.Rounding)
    local target = Navigation.RowY(nav.Current)

    if not s_Placed then
        s_Y = target
        s_Velocity = 0
        s_Placed = true
    end

    s_Y, s_Velocity = Animation.SmoothDamp(s_Y, target, s_Velocity, HighlightStyle.SmoothTime, State.Time.Delta)

    Draw.RectFilled(content.X, s_Y, content.Width, height, HighlightStyle.Fill, rounding)
    if HighlightStyle.ShowAccent then
        if Language.IsRTL() then
            Draw.RightAccent(content.X + content.Width, s_Y, height, Style.Accent, rounding, Scale.S(HighlightStyle.AccentWidth))
        else
            Draw.LeftAccent(content.X, s_Y, height, Style.Accent, rounding, Scale.S(HighlightStyle.AccentWidth))
        end
    end
    if HighlightStyle.BorderSize > 0 then
        Draw.Rect(content.X, s_Y, content.Width, height, HighlightStyle.Border, rounding, 0, HighlightStyle.BorderSize)
    end

    DrawHint(content.X, s_Y, content.Width, height)
end

return Highlight
