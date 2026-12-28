local ButtonIcons = require("Core/ButtonIcons")
local Draw = require("Core/Draw")
local Input = require("Core/Input")
local Language = require("Core/Language")
local State = require("Core/State")
local Style = require("Style/Style")
local Scale = require("Style/Scale")
local ControlsHudStyle = require("Panels/ControlsHud/ControlsHudStyle")

local ControlsHud = {}

local s_Controls = nil
local s_BindHint = false
local s_BindKey = "F3"
local s_BindButton = "Y"

local function WithBind(list, key)
    local copy = {}
    for _, control in ipairs(list) do table.insert(copy, control) end
    table.insert(copy, { Key = key, Label = "Bind" })
    return copy
end

local function BuildControls()
    local controls = {
        Keyboard = {
            { Key = "Up/Down", Label = "Move" },
            { Key = "Enter", Label = "Select" },
            { Key = "Backspace", Label = "Back" },
            { Key = "X", Label = "Mouse" },
            { Key = "F4", Label = "Close" }
        },
        Controller = {
            { Key = "Up/Down", Label = "Move" },
            { Key = "A", Label = "Select" },
            { Key = "B", Label = "Back" },
            { Key = "RB + Right", Label = "Close" }
        },
        Mouse = {
            { Key = "Wheel", Label = "Move" },
            { Key = "Left Click", Label = "Select" },
            { Key = "Right Click", Label = "Back" },
            { Key = "X", Label = "Cursor" }
        },
        Cursor = {
            { Key = "Click", Label = "Select" },
            { Key = "Right Click", Label = "Back" },
            { Key = "Wheel", Label = "Move" },
            { Key = "X", Label = "Hide Cursor" }
        }
    }

    controls.KeyboardBind = WithBind(controls.Keyboard, s_BindKey)
    controls.ControllerBind = WithBind(controls.Controller, s_BindButton)
    controls.MouseBind = WithBind(controls.Mouse, s_BindKey)
    controls.CursorBind = WithBind(controls.Cursor, s_BindKey)
    return controls
end

function ControlsHud.SetBindKeys(key, button)
    s_BindKey = key
    s_BindButton = button
    s_Controls = nil
end

function ControlsHud.SetBindHint(shown)
    s_BindHint = shown == true and Input.IsAvailable()
end

local function CurrentControls()
    s_Controls = s_Controls or BuildControls()

    local device = State.Device.Device
    local bind = s_BindHint
    if device == State.Devices.Keyboard then return bind and s_Controls.KeyboardBind or s_Controls.Keyboard end
    if device == State.Devices.Controller then return bind and s_Controls.ControllerBind or s_Controls.Controller end
    if State.Menu.Cursor then return bind and s_Controls.CursorBind or s_Controls.Cursor end
    return bind and s_Controls.MouseBind or s_Controls.Mouse
end

local function CurrentSizes()
    local fontSize = Scale.FontSize()
    return {
        Key = fontSize * ControlsHudStyle.KeyScale,
        Label = fontSize * ControlsHudStyle.LabelScale,
        KeySpacing = Scale.S(ControlsHudStyle.KeySpacing),
        ItemSpacing = Scale.S(ControlsHudStyle.ItemSpacing)
    }
end

local LABEL_AR = {
    Move = "تحرك",
    Select = "اختيار",
    Back = "رجوع",
    Mouse = "ماوس",
    Close = "إغلاق",
    Cursor = "مؤشر",
    ["Hide Cursor"] = "إخفاء المؤشر",
    Bind = "تعيين"
}

local function DisplayLabel(label)
    if Language.IsRTL() then return LABEL_AR[label] or label end
    return label
end

local function MeasureControl(control, sizes)
    local label = DisplayLabel(control.Label)
    local item = { Item = control, Label = label }
    item.KeyWidth = ButtonIcons.Width(control.Key, sizes.Key, true)
    item.LabelWidth, item.LabelHeight = Draw.TextSize(label, sizes.Label)
    item.Width = item.KeyWidth + sizes.KeySpacing + item.LabelWidth
    return item
end

local function Measure(controls, sizes, available)
    local fitted = {}
    local total = 0

    for _, control in ipairs(controls) do
        local item = MeasureControl(control, sizes)
        local nextTotal = total + (#fitted == 0 and 0 or sizes.ItemSpacing) + item.Width
        if nextTotal > available then break end

        total = nextTotal
        table.insert(fitted, item)
    end

    return fitted
end

local function HudPosition(height)
    local menu = State.Menu
    local gap = Scale.S(ControlsHudStyle.Gap)
    local _, screenHeight = GetDisplayResolution()

    local below = menu.Y + menu.Height + gap
    if below + height <= screenHeight - gap then return menu.X, below end

    return menu.X, menu.Y - gap - height
end

local function DrawItems(x, y, width, height)
    local sizes = CurrentSizes()
    local padding = Scale.S(ControlsHudStyle.Padding)
    local items = Measure(CurrentControls(), sizes, width - (padding * 2))
    if #items == 0 then return end

    local total = sizes.ItemSpacing * (#items - 1)
    for _, item in ipairs(items) do total = total + item.Width end

    local cursor = x + ((width - total) * 0.5)
    local centerY = y + (height * 0.5)

    local isRTL = Language.IsRTL()
    for _, item in ipairs(items) do
        if isRTL then
            Draw.Text(cursor, centerY - (item.LabelHeight * 0.5), Style.TextDisabled, item.Label, sizes.Label)
            ButtonIcons.Draw(item.Item.Key, cursor + item.LabelWidth + sizes.KeySpacing, centerY, sizes.Key, 1, true)
        else
            ButtonIcons.Draw(item.Item.Key, cursor, centerY, sizes.Key, 1, true)

            local labelX = cursor + item.KeyWidth + sizes.KeySpacing
            Draw.Text(labelX, centerY - (item.LabelHeight * 0.5), Style.TextDisabled, item.Label, sizes.Label)
        end

        cursor = cursor + item.Width + sizes.ItemSpacing
    end
end

local function DrawHud(x, y, width, height)
    Draw.RectFilled(x, y, width, height, Style.Background, Scale.S(ControlsHudStyle.Rounding))
    DrawItems(x, y, width, height)
end

function ControlsHud.Below()
    if not ControlsHudStyle.Enabled then return 0 end

    local height = Scale.S(ControlsHudStyle.Height)
    local _, y = HudPosition(height)
    if y < State.Menu.Y then return 0 end

    return height + Scale.S(ControlsHudStyle.Gap)
end

function ControlsHud.Above()
    if not ControlsHudStyle.Enabled then return 0 end

    local height = Scale.S(ControlsHudStyle.Height)
    local _, y = HudPosition(height)
    if y >= State.Menu.Y then return 0 end

    return height + Scale.S(ControlsHudStyle.Gap)
end

function ControlsHud.Draw()
    if not ControlsHudStyle.Enabled then return end

    local width = State.Menu.Width
    local height = Scale.S(ControlsHudStyle.Height)
    local x, y = HudPosition(height)

    local ok, err = true, nil
    if Draw.BeginWindow("##EasyTrainerControls", x, y, width, height) then
        ok, err = pcall(DrawHud, x, y, width, height)
    end
    Draw.EndWindow()

    if not ok then error(err, 0) end
end

return ControlsHud
