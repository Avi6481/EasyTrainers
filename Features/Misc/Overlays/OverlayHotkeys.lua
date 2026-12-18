local Define = require("Features/Hotkeys/Define")
local Overlays = require("Features/Misc/Overlays/Overlays")

local Toggle = Define.Toggle

local OverlayHotkeys = {}

for index = 1, Overlays.COUNT do
    table.insert(OverlayHotkeys, Toggle("Overlay" .. index, "misc.overlays.box" .. index .. ".show", Overlays.Boxes[index], "Show", {
        Break = index == 1 and "misc.overlays.label" or nil
    }))
end

table.insert(OverlayHotkeys, Toggle("ActiveOptions", "misc.overlays.active.show", Overlays.Active, "Show"))

return OverlayHotkeys
