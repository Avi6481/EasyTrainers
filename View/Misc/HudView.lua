local Language = require("Core/Language")
local Ref = require("Core/Ref")
local Submenu = require("Navigation/Submenu")
local Widgets = require("Widgets/Widgets")
local Rows = require("View/Rows")
local HudThemes = require("Data/HudThemes")
local HudPieces = require("Data/HudPieces")
local Theme = require("Features/Misc/Hud/Theme")
local Effects = require("Features/Misc/Hud/Effects")
local Pieces = require("Features/Misc/Hud/Pieces")
local Mark = require("Features/Misc/Hud/Mark")
local Commands = require("Features/Misc/Hud/Commands")
local HudSlotsView = require("View/Misc/HudSlotsView")
local HudPiecesView = require("View/Misc/HudPiecesView")

local HudView = {}

local KEY = "misc.hud."

local Row = Rows.Prefix(KEY)

local s_Themes = { Code = nil }
local s_Lists = { Code = nil }

local function Themes()
    local code = Language.GetCurrentCode()
    local archive = Theme.Archive()
    if s_Themes.Code == code and s_Themes.Archive == archive then return s_Themes end

    local items, ids = {}, {}
    for _, theme in ipairs(HudThemes.List) do
        if Theme.Offered(theme.Id) then
            table.insert(ids, theme.Id)
            table.insert(items, { Label = L(KEY .. "themes." .. theme.Id:lower()), Detail = L(KEY .. "themegroups." .. theme.Group), Group = theme.Group })
        end
    end
    s_Themes = { Code = code, Archive = archive, Items = items, Ids = ids }
    return s_Themes
end

local function Lists()
    local code = Language.GetCurrentCode()
    if s_Lists.Code == code then return s_Lists end

    s_Lists = {
        Code = code,
        Backgrounds = Rows.Choices(Theme.Backgrounds, KEY .. "menubg."),
        Modes = Rows.Choices(Effects.Modes, KEY .. "rgb."),
        Kinds = Rows.Choices(Effects.Kinds, KEY .. "fx.")
    }
    return s_Lists
end

local function ThemeIndex()
    local current = Theme.Current()
    for index, id in ipairs(Themes().Ids) do
        if id == current then return index end
    end
    return 1
end

local function PickTheme(index)
    local id = Themes().Ids[index]
    if id then Commands.PickTheme(id) end
end

local function Index(target, field)
    return Ref.New(function() return (tonumber(target[field]) or 0) + 1 end, function(index) target[field] = index - 1 end)
end

local s_Theme = Ref.New(ThemeIndex, PickTheme)
local s_Background = Index(Theme, "MenuBackgrounds")
local s_Mode = Index(Effects, "RgbMode")
local s_Kind = Index(Effects, "Effect")
local s_Cycle = Ref.Field(Effects, "RgbCycle")
local s_Show = Ref.Field(Mark, "Show")

local function Colours(archive, lists)
    if not archive then
        Row.Value("archive", L(KEY .. "archive.missing"))
        return
    end

    local slot = Theme.SlotInUse()
    Row.Link("slots", HudSlotsView.Menu, slot > 0 and L(KEY .. "slots.slot" .. slot .. ".label") or nil)
    if Theme.HasBackgrounds() then
        Row.Dropdown("menubg", s_Background, lists.Backgrounds)
    elseif Theme.Current() == "None" then
        Row.Value("menubg", L(KEY .. "menubg.picktheme"))
    else
        Row.Value("menubg", L(KEY .. "menubg.settheme"))
    end
end

local function Groups()
    for _, group in ipairs(HudPieces.Groups) do
        local changed = Pieces.ChangedIn(group)
        Row.Link("groups." .. group, HudPiecesView.Groups[group], changed > 0 and tip(KEY .. "groups.changed", { count = changed }) or nil)
    end
end

local function Fade(archive, lists)
    if not archive then return end

    Row.Dropdown("rgb", s_Mode, lists.Modes)
    if Effects.RgbMode == 0 then
        Row.Value("rgbcycle", L(KEY .. "rgbcycle.off"))
        return
    end
    Row.SliderInt("rgbcycle", s_Cycle, 2, 60, 1, "%d s")
end

local function View()
    local archive = Theme.Archive()
    local lists = Lists()

    Row.Dropdown("theme", s_Theme, Themes().Items)
    Colours(archive, lists)

    Widgets.Break(L(KEY .. "breaks.move"))
    Groups()
    Row.Toggle("show", s_Show)

    Widgets.Break(L(KEY .. "breaks.effects"))
    Fade(archive, lists)
    Row.Dropdown("fx", s_Kind, lists.Kinds)

    Widgets.Break(L(KEY .. "breaks.reset"))
    Row.Button("resetall", Commands.ResetAll, true)
end

HudView.Menu = Submenu.Create(KEY .. "label", View)

return HudView
