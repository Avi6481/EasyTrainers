local Draw = require("Core/Draw")
local Language = require("Core/Language")
local Ref = require("Core/Ref")
local Theme = require("Style/Theme")
local Submenu = require("Navigation/Submenu")
local Widgets = require("Widgets/Widgets")
local Rows = require("View/Rows")

local ThemeView = {}

local COLORS = {
    { Key = "Accent", Label = "theme.accent" },
    { Key = "Background", Label = "theme.background" },
    { Key = "BackgroundLight", Label = "theme.surface" },
    { Key = "Text", Label = "theme.text" },
    { Key = "TextSoft", Label = "theme.softtext", Alpha = true },
    { Key = "TextDisabled", Label = "theme.mutedtext" },
    { Key = "Border", Label = "theme.border" },
    { Key = "Overlay", Label = "theme.overlay" }
}

local BASE_GROUP = "base"

local s_Theme = Ref.New(Theme.Index, Theme.Select)
local s_Opacity = Ref.Field(Theme.Settings, "Opacity")
local s_Effect = Ref.Choice(Theme.Settings, "Effect", Theme.Effects)
local s_RgbAccent = Ref.Field(Theme.Settings, "RgbAccent")
local s_RgbBackground = Ref.Field(Theme.Settings, "RgbBackground")
local s_RgbText = Ref.Field(Theme.Settings, "RgbText")
local s_RgbBorder = Ref.Field(Theme.Settings, "RgbBorder")
local s_RgbCycle = Ref.Field(Theme.Settings, "RgbCycle")
local s_Editors = {}
local s_Items = nil
local s_ItemsKey = nil
local s_EffectItems = nil
local s_EffectCode = nil

for _, color in ipairs(COLORS) do
    s_Editors[color.Key] = {
        Value = {},
        OnChange = function(value) Theme.SetColor(color.Key, Draw.FromColorTable(value)) end
    }
end

local function ThemeItems()
    local current = Theme.Index()
    local edited = Theme.IsEdited()
    local cacheKey = string.format("%s|%d|%s", Language.GetCurrentCode(), current, tostring(edited))
    if s_Items and s_ItemsKey == cacheKey then return s_Items end

    local items = {}
    for index, theme in ipairs(Theme.List()) do
        local key = "themes." .. theme.Id
        local detail = theme.Group and L("theme.groups." .. theme.Group) or ""
        if index == current and edited then detail = L("theme.edited") end
        items[index] = { Label = L(key .. ".label"), Detail = detail, Tip = L(key .. ".tip"), Group = theme.Group or BASE_GROUP }
    end

    s_Items = items
    s_ItemsKey = cacheKey
    return items
end

local function EffectItems()
    local code = Language.GetCurrentCode()
    if s_EffectItems and s_EffectCode == code then return s_EffectItems end

    s_EffectItems = Rows.Choices(Theme.Effects, "theme.effects.", { Lower = true, Tips = true })
    s_EffectCode = code
    return s_EffectItems
end

local function ColorRow(color)
    local editor = s_Editors[color.Key]
    Draw.ToColorTable(Theme.Color(color.Key), editor.Value)
    Widgets.ColorPicker(L(color.Label .. ".label"), editor.Value, color.Alpha, editor.OnChange)
    Widgets.Tip(L(color.Label .. ".tip"))
end

local function View()
    Widgets.Dropdown(L("theme.theme.label"), s_Theme, ThemeItems(), Theme.Preview)
    Widgets.Tip(L("theme.theme.tip"))
    if Widgets.SliderInt(L("theme.opacity.label"), s_Opacity, 40, 100, 5, "%d%%") then Theme.Refresh(true) end
    Widgets.Tip(L("theme.opacity.tip"))
    Rows.Dropdown("theme.effect", s_Effect, EffectItems())

    Widgets.Break(L("theme.rgb"))
    Rows.Toggle("theme.rgbaccent", s_RgbAccent)
    Rows.Toggle("theme.rgbbackground", s_RgbBackground)
    Rows.Toggle("theme.rgbtext", s_RgbText)
    Rows.Toggle("theme.rgbborder", s_RgbBorder)
    Rows.SliderInt("theme.rgbcycle", s_RgbCycle, 1, 30, 1, "%d s")

    Widgets.Break(L("theme.colors"))
    for _, color in ipairs(COLORS) do ColorRow(color) end

    Widgets.Break()
    if Widgets.Button(L("theme.reset.label")) then Theme.ResetColors() end
    Widgets.Tip(L("theme.reset.tip"))
end

ThemeView.Menu = Submenu.Create("theme.title", View)

return ThemeView
