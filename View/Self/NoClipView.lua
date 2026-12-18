local Ref = require("Core/Ref")
local Submenu = require("Navigation/Submenu")
local Widgets = require("Widgets/Widgets")
local Rows = require("View/Rows")
local Self = require("Features/Self/Self")

local NoClipView = {}

local s_Enabled = Ref.Field(Self.NoClip, "Enabled")
local s_Speed = Ref.Field(Self.NoClip, "Speed")
local s_Boost = Ref.Field(Self.NoClip, "Boost")
local s_FollowCamera = Ref.Field(Self.NoClip, "FollowCamera")
local s_KeepWeapon = Ref.Field(Self.NoClip, "KeepWeapon")

local function View()
    Rows.Toggle("noclip.enabled", s_Enabled)
    Rows.SliderFloat("noclip.speed", s_Speed, 0.5, 50, 0.5, "%.1fx")
    Rows.SliderFloat("noclip.boost", s_Boost, 1, 20, 0.5, "%.1fx")
    Rows.Toggle("noclip.followcamera", s_FollowCamera)
    Rows.Toggle("noclip.keepweapon", s_KeepWeapon)

    Widgets.Break(L("noclip.controls.title"))
    for _, action in ipairs(Self.NoClip.Actions) do
        Rows.KeyBind("noclip.controls." .. action:lower(), Self.NoClip.Controls[action], Self.NoClip.ApplyControls)
    end

    Rows.Button("noclip.resetcontrols", Self.NoClip.ResetControls)
end

NoClipView.Menu = Submenu.Create("noclip.title", View)

return NoClipView
