local InputBlock = require("Core/InputBlock")
local Language = require("Core/Language")
local Settings = require("Features/Settings/Settings")
local Hotkeys = require("Features/Hotkeys/Hotkeys")
local Theme = require("Style/Theme")
local Text = require("Utils/Text")
local Submenu = require("Navigation/Submenu")
local Widgets = require("Widgets/Widgets")
local FooterStyle = require("Panels/Footer/FooterStyle")
local Notification = require("Panels/Notification/Notification")
local Welcome = require("Panels/Welcome/Welcome")
local Rows = require("View/Rows")
local HotkeysView = require("View/Settings/HotkeysView")
local TrainerEffectsView = require("View/Settings/TrainerEffectsView")
local ThemeView = require("View/Settings/ThemeView")
local LayoutView = require("View/Settings/LayoutView")
local NavigationView = require("View/Settings/NavigationView")
local BlockedControlsView = require("View/Settings/BlockedControlsView")
local NotificationsView = require("View/Settings/NotificationsView")
local LanguageView = require("View/Settings/LanguageView")
local AboutView = require("View/Settings/AboutView")
local DebugView = require("View/Settings/DebugView")

local SettingsView = {}

local s_ThemeKeys = {}
local s_LanguageCode = nil
local s_LanguageName = nil

local function OnOff(enabled)
    return L(enabled and "hotkeys.info.on" or "hotkeys.info.off")
end

local function BoundCount()
    local count = #Hotkeys.Bound()
    if count == 0 then return nil end
    return Text.Count(count)
end

local function ThemeName()
    local theme = Theme.List()[Theme.Index()]
    if not theme then return nil end
    if not s_ThemeKeys[theme.Id] then s_ThemeKeys[theme.Id] = "themes." .. theme.Id .. ".label" end
    return L(s_ThemeKeys[theme.Id])
end

local function LanguageName()
    local code = Language.GetCurrentCode()
    if s_LanguageCode ~= code then
        s_LanguageCode = code
        s_LanguageName = Language.GetCurrentName()
    end
    return s_LanguageName
end

local function Links()
    Rows.Link("settings.hotkeys", HotkeysView.Menu, BoundCount())
    Widgets.Info(HotkeysView.BoundInfo)
    Rows.Link("settings.effects", TrainerEffectsView.Menu, TrainerEffectsView.Count())
    Rows.Link("settings.theme", ThemeView.Menu, ThemeName())
    Rows.Link("settings.layout", LayoutView.Menu)
    Rows.Link("settings.navigation", NavigationView.Menu)
    Rows.Link("settings.blockedcontrols", BlockedControlsView.Menu, OnOff(InputBlock.Enabled))
    Rows.Link("settings.notifications", NotificationsView.Menu, OnOff(Notification.Style.Enabled))
    Rows.Link("settings.language", LanguageView.Menu, LanguageName())
    Rows.Link("settings.debug", DebugView.Menu)
    Rows.Button("settings.welcome", Welcome.Show)
    Rows.Link("settings.about", AboutView.Menu, FooterStyle.Version)
end

local function View()
    Links()

    Widgets.Break("")
    Rows.Button("settings.reset", Settings.Reset, true)
end

SettingsView.Menu = Submenu.Create("settings.title", View)

return SettingsView
