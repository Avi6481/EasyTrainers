local Define = require("Features/Hotkeys/Define")
local Flashlight = require("Features/Misc/Flashlight/Flashlight")

local Toggle = Define.Toggle

local FlashlightHotkeys = {
    Toggle("Flashlight", "misc.flashlight.enabled", Flashlight, "Enabled", { Break = "misc.flashlight.label" })
}

return FlashlightHotkeys
