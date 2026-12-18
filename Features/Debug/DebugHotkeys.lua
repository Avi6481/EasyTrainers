local Define = require("Features/Hotkeys/Define")
local ItemLog = require("Features/Debug/ItemLog")
local UnblockDriving = require("Features/Debug/UnblockDriving")

local Toggle, Action = Define.Toggle, Define.Action

-- the reports read the settings, which load the hotkeys, so they're only looked up when the key is pressed
local function Report(id)
    return function() require("Features/Debug/Reports").Run(id) end
end

local DebugHotkeys = {
    Toggle("ItemLog", "debug.itemlog", ItemLog),
    Toggle("AutoUnblock", "debug.autounblock", UnblockDriving, "Auto"),
    Action("ReportAll", "debug.reports.all", Report("all"), { Silent = true }),
    Action("ReportNow", "debug.reports.now", Report("now"), { Silent = true })
}

return DebugHotkeys
