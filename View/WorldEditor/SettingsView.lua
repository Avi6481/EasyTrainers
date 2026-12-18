local Ref = require("Core/Ref")
local Submenu = require("Navigation/Submenu")
local Widgets = require("Widgets/Widgets")
local Rows = require("View/Rows")
local Controls = require("Features/WorldEditor/Controls")
local FreeCam = require("Features/WorldEditor/FreeCam")
local Grab = require("Features/WorldEditor/Grab")
local Selection = require("Features/WorldEditor/Selection")
local PropSpawner = require("Features/WorldEditor/PropSpawner")
local Hud = require("Features/WorldEditor/Hud")
local GameHud = require("Features/WorldEditor/GameHud")
local Player = require("Features/WorldEditor/Player")
local Inspector = require("Features/WorldEditor/Inspector")
local Picker = require("Features/WorldEditor/Picker")

local SettingsView = {}

local s_MoveSpeed = Ref.Field(FreeCam, "MoveSpeed")
local s_FastMultiplier = Ref.Field(FreeCam, "FastMultiplier")
local s_SlowMultiplier = Ref.Field(FreeCam, "SlowMultiplier")
local s_Smoothing = Ref.Field(FreeCam, "Smoothing")
local s_MouseSensitivity = Ref.Field(FreeCam, "MouseSensitivity")
local s_StickLookSpeed = Ref.Field(FreeCam, "StickLookSpeed")
local s_InvertLook = Ref.Field(FreeCam, "InvertLook")
local s_FieldOfView = Ref.Field(FreeCam, "FieldOfView")
local s_BlendTime = Ref.Field(FreeCam, "BlendTime")
local s_WheelSpeed = Ref.Field(FreeCam, "WheelAdjustsSpeed")
local s_StickDeadzone = Ref.Field(FreeCam, "StickDeadzone")

local s_HoldDelay = Ref.Field(Grab, "HoldDelay")
local s_NudgeSpeed = Ref.Field(Grab, "NudgeSpeed")
local s_RotateSpeed = Ref.Field(Grab, "RotateSpeed")
local s_KeepFacing = Ref.Field(Grab, "KeepFacing")
local s_StandPeds = Ref.Field(Grab, "SnapPedsToGround")
local s_Outline = Ref.Field(Selection, "Highlight")

local s_HideGameHud = Ref.Field(GameHud, "Hide")
local s_ShowInfo = Ref.Field(Hud, "ShowInfo")
local s_ShowDebug = Ref.Field(Hud, "ShowDebug")
local s_ShowCrosshair = Ref.Field(Hud, "ShowCrosshair")
local s_ShowControls = Ref.Field(Hud, "ShowControls")
local s_ShowMarkers = Ref.Field(Hud, "ShowGrabMarkers")
local s_ShowBox = Ref.Field(Hud, "ShowTargetBox")
local s_ShowLinks = Ref.Field(Hud, "ShowAttachmentLinks")
local s_TraceDistance = Ref.Field(Inspector, "TraceDistance")
local s_SearchRange = Ref.Field(Picker, "SearchRange")

local s_Preview = Ref.Field(PropSpawner, "PreviewEnabled")
local s_PreviewDistance = Ref.Field(PropSpawner, "PreviewDistance")
local s_PreviewSpin = Ref.Field(PropSpawner, "PreviewSpin")
local s_HidePlayer = Ref.Field(Player, "Hide")
local s_FollowPlayer = Ref.Field(Player, "Follow")
local s_FollowDistance = Ref.Field(Player, "FollowDistance")

local function CameraView()
    Rows.SliderFloat("worldeditor.camera.movespeed", s_MoveSpeed, FreeCam.MinSpeed, FreeCam.MaxSpeed, 0.5, "%.1f m/s")
    Rows.SliderFloat("worldeditor.camera.fast", s_FastMultiplier, 1, 20, 0.5, "%.1fx")
    Rows.SliderFloat("worldeditor.camera.slow", s_SlowMultiplier, 0.05, 1, 0.05, "%.2fx")
    Rows.SliderInt("worldeditor.camera.smoothing", s_Smoothing, 0, 30, 1, "%d")
    Rows.SliderFloat("worldeditor.camera.mouse", s_MouseSensitivity, 0.1, 5, 0.1, "%.1fx")
    Rows.SliderInt("worldeditor.camera.stick", s_StickLookSpeed, 20, 400, 10, "%d deg/s")
    Rows.Toggle("worldeditor.camera.invert", s_InvertLook)
    Rows.SliderInt("worldeditor.camera.fov", s_FieldOfView, 20, 120, 1, "%d deg")
    Rows.SliderFloat("worldeditor.camera.blend", s_BlendTime, 0, 3, 0.1, "%.1f s")
    Rows.Toggle("worldeditor.camera.wheel", s_WheelSpeed)
    Rows.SliderFloat("worldeditor.camera.deadzone", s_StickDeadzone, 0, 0.5, 0.01, "%.2f")
end

local function MoveView()
    Rows.SliderFloat("worldeditor.move.holddelay", s_HoldDelay, 0.1, 1, 0.05, "%.2f s")
    Rows.SliderFloat("worldeditor.move.nudgespeed", s_NudgeSpeed, 0.05, 5, 0.05, "%.2f m/s")
    Rows.SliderFloat("worldeditor.move.rotatespeed", s_RotateSpeed, 0.1, 5, 0.1, "%.1fx")
    Rows.Toggle("worldeditor.move.keepfacing", s_KeepFacing)
    Rows.Toggle("worldeditor.move.standpeds", s_StandPeds)
    Rows.Toggle("worldeditor.move.outline", s_Outline)
end

local function HudView()
    Rows.Toggle("worldeditor.hudsettings.hidegamehud", s_HideGameHud)
    Rows.Toggle("worldeditor.hudsettings.info", s_ShowInfo)
    Rows.Toggle("worldeditor.hudsettings.debug", s_ShowDebug)
    Rows.Toggle("worldeditor.hudsettings.crosshair", s_ShowCrosshair)
    Rows.Toggle("worldeditor.hudsettings.controlsbar", s_ShowControls)
    Rows.Toggle("worldeditor.hudsettings.grabmarkers", s_ShowMarkers)
    Rows.Toggle("worldeditor.hudsettings.targetbox", s_ShowBox)
    Rows.Toggle("worldeditor.hudsettings.links", s_ShowLinks)
    Rows.SliderInt("worldeditor.hudsettings.tracedistance", s_TraceDistance, 10, 1000, 10, "%d m")
    Rows.SliderInt("worldeditor.hudsettings.searchrange", s_SearchRange, 20, 500, 10, "%d m")
end

local function ControlsView()
    for index, group in ipairs(Controls.Groups) do
        if index > 1 then Widgets.Break(L("worldeditor.controls." .. group.Key)) end
        for _, action in ipairs(group.Actions) do
            Rows.KeyBind("worldeditor.controls." .. action:lower(), Controls.Binds[action], Controls.Changed)
        end
    end

    Widgets.Break("")
    Rows.Button("worldeditor.controls.reset", Controls.Reset)
end

local s_CameraMenu = Submenu.Create("worldeditor.settings.camera.label", CameraView)
local s_MoveMenu = Submenu.Create("worldeditor.settings.move.label", MoveView)
local s_HudMenu = Submenu.Create("worldeditor.settings.hud.label", HudView)
local s_ControlsMenu = Submenu.Create("worldeditor.settings.controls.label", ControlsView)

local function View()
    Rows.Link("worldeditor.settings.camera", s_CameraMenu)
    Rows.Link("worldeditor.settings.move", s_MoveMenu)
    Rows.Link("worldeditor.settings.hud", s_HudMenu)
    Rows.Link("worldeditor.settings.controls", s_ControlsMenu)

    Widgets.Break(L("worldeditor.settings.spawning"))
    Rows.Toggle("worldeditor.settings.preview", s_Preview)
    Rows.SliderFloat("worldeditor.settings.previewdistance", s_PreviewDistance, 1.5, 20, 0.5, "%.1f m")
    Rows.Toggle("worldeditor.settings.previewspin", s_PreviewSpin)

    Widgets.Break(L("worldeditor.settings.player"))
    Rows.Toggle("worldeditor.settings.hidev", s_HidePlayer)
    Rows.Toggle("worldeditor.settings.bringv", s_FollowPlayer)
    Rows.SliderInt("worldeditor.settings.bringdistance", s_FollowDistance, 20, 300, 10, "%d m")
end

SettingsView.Menu = Submenu.Create("worldeditor.settings.label", View)

return SettingsView
