local Ref = require("Core/Ref")
local Submenu = require("Navigation/Submenu")
local Widgets = require("Widgets/Widgets")
local Debug = require("Features/Debug/Debug")
local Rows = require("View/Rows")

local DebugView = {}

local REPORTS = { "all", "now", "options", "gear", "vehicle", "target", "effects" }

local s_ItemLog = Ref.Field(Debug.ItemLog, "Enabled")
local s_AutoUnblock = Ref.Field(Debug.UnblockDriving, "Auto")
local s_Run = {}

for _, id in ipairs(REPORTS) do
    s_Run[id] = function() Debug.Reports.Run(id) end
end

local function View()
    Rows.Toggle("debug.itemlog", s_ItemLog)

    Widgets.Break(L("debug.write"))
    Rows.Button("debug.reports.all", s_Run.all)
    Rows.Button("debug.reports.now", s_Run.now)
    Rows.Button("debug.reports.options", s_Run.options)
    Rows.Button("debug.reports.gear", s_Run.gear)
    Rows.Button("debug.reports.vehicle", s_Run.vehicle)
    Rows.Button("debug.reports.target", s_Run.target)
    Rows.Button("debug.reports.effects", s_Run.effects)

    Widgets.Break(L("debug.fix"))
    Rows.Toggle("debug.autounblock", s_AutoUnblock)
    -- a hold on purpose, as one press it pulled off NoDriving even when a quest had put it there
    Rows.Button("debug.unblock", Debug.UnblockDriving.Now, true)
end

DebugView.Menu = Submenu.Create("debug.title", View)

return DebugView
