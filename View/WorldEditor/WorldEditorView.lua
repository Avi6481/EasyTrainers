local Ref = require("Core/Ref")
local Submenu = require("Navigation/Submenu")
local Widgets = require("Widgets/Widgets")
local Rows = require("View/Rows")
local Text = require("Utils/Text")
local WorldEditor = require("Features/WorldEditor/WorldEditor")
local Selection = require("Features/WorldEditor/Selection")
local Scene = require("Features/WorldEditor/Scene")
local History = require("Features/WorldEditor/History")
local SettingsView = require("View/WorldEditor/SettingsView")
local SpawnPropsView = require("View/WorldEditor/SpawnPropsView")
local SceneView = require("View/WorldEditor/SceneView")
local SelectionView = require("View/WorldEditor/SelectionView")
local SavesView = require("View/WorldEditor/SavesView")
local HowToView = require("View/WorldEditor/HowToView")

local WorldEditorView = {}

local s_Enabled = Ref.Field(WorldEditor, "Enabled")
local s_Badges = {}

local function View()
    WorldEditor.Watch()

    Rows.Link("worldeditor.settings", SettingsView.Menu)
    Rows.Link("worldeditor.spawnprops", SpawnPropsView.Menu)
    Rows.Link("worldeditor.scene", SceneView.Menu, Text.Badge(s_Badges, "Scene", Scene.Count()))
    Rows.Link("worldeditor.selection", SelectionView.Menu, Text.Badge(s_Badges, "Selection", Selection.Count()))
    Rows.Link("worldeditor.saves", SavesView.Menu)

    Widgets.Break("")
    Rows.Toggle("worldeditor.enabled", s_Enabled)
    Rows.Button("worldeditor.undo", History.Undo, nil, WorldEditor.Run)
    Rows.Button("worldeditor.redo", History.Redo, nil, WorldEditor.Run)
    Rows.Button("worldeditor.resetcamera", WorldEditor.ResetCamera, nil, WorldEditor.Run)
    Rows.Button("worldeditor.movev", WorldEditor.MovePlayerHere, nil, WorldEditor.Run)

    Widgets.Break("")
    Rows.Link("worldeditor.howto", HowToView.Menu)
end

WorldEditorView.Menu = Submenu.Create("worldeditor.title", View)

return WorldEditorView
