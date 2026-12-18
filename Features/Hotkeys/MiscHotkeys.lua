local MiscHotkeys = {}

local LISTS = {
    require("Features/Misc/Hud/HudHotkeys"),
    require("Features/Misc/Overlays/OverlayHotkeys"),
    require("Features/Misc/Esp/EspHotkeys"),
    require("Features/Misc/Vision/VisionHotkeys"),
    require("Features/Misc/Flashlight/FlashlightHotkeys"),
    require("Features/Misc/FirstEquip/FirstEquipHotkeys")
}

for _, list in ipairs(LISTS) do
    for _, definition in ipairs(list) do table.insert(MiscHotkeys, definition) end
end

return MiscHotkeys
