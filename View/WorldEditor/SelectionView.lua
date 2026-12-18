local State = require("Core/State")
local Submenu = require("Navigation/Submenu")
local Widgets = require("Widgets/Widgets")
local Rows = require("View/Rows")
local Text = require("Utils/Text")
local WorldEditor = require("Features/WorldEditor/WorldEditor")
local Selection = require("Features/WorldEditor/Selection")
local Clipboard = require("Features/WorldEditor/Clipboard")
local Editing = require("Features/WorldEditor/Editing")
local ContextMenu = require("Features/WorldEditor/ContextMenu")

local SelectionView = {}

local function SelectedRows(selected)
    if #selected == 0 then
        Rows.Empty("worldeditor.selection.empty")
        return
    end

    local rowTip = L(State.IsController() and "worldeditor.selection.row.controller" or "worldeditor.selection.row.keyboard")
    local label = Text.UniqueLabels()
    for _, entry in ipairs(selected) do
        Widgets.ValueRow(label(entry.Name), "")
        Widgets.Tip(rowTip)
    end
end

local function AttachSelection()
    ContextMenu.StartAttach(Selection.GetAll())
end

local function View()
    WorldEditor.Watch()

    Rows.Button("worldeditor.selection.attach", AttachSelection, nil, WorldEditor.Run)
    Rows.Button("worldeditor.selection.detach", WorldEditor.DetachSelection, nil, WorldEditor.Run)
    Rows.Button("worldeditor.selection.copy", Clipboard.Copy, nil, WorldEditor.Run)
    Rows.Button("worldeditor.selection.cut", Clipboard.Cut, nil, WorldEditor.Run)
    if Widgets.ValueRow(L("worldeditor.selection.paste.label"), Text.Count(Clipboard.Count()), true) then WorldEditor.Run(Clipboard.Paste) end
    Widgets.Tip(L("worldeditor.selection.paste.tip"))
    Rows.Button("worldeditor.selection.delete", Clipboard.DeleteSelection, nil, WorldEditor.Run)
    Rows.Button("worldeditor.selection.addtoscene", Editing.AddSelectionToScene, nil, WorldEditor.Run)
    Rows.Button("worldeditor.selection.clear", Selection.Clear, nil, WorldEditor.Run)

    local selected = Selection.GetAll()
    Widgets.Break(tip("worldeditor.selection.selected", { count = #selected }))
    SelectedRows(selected)
end

SelectionView.Menu = Submenu.Create("worldeditor.selection.label", View)

return SelectionView
