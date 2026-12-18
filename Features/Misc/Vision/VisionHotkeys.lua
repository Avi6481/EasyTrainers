local Define = require("Features/Hotkeys/Define")
local Vision = require("Features/Misc/Vision/Vision")

local Toggle, Slider = Define.Toggle, Define.Slider

local VisionHotkeys = {
    Toggle("NightVision", "misc.vision.night", Vision, "Night", { Break = "misc.vision.label" }),
    Toggle("BrighterPicture", "misc.vision.bright", Vision, "Bright"),
    Slider("FieldOfView", "misc.vision.fov", Vision, "FovValue", "%.0f", { Field = "Fov" })
}

return VisionHotkeys
