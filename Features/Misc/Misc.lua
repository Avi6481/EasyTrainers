local Safe = require("Core/Safe")
local Group = require("Core/Group")

local Misc = {}

Misc.HudTheme = require("Features/Misc/Hud/Theme")
Misc.HudSlots = require("Features/Misc/Hud/Slots")
Misc.HudEffects = require("Features/Misc/Hud/Effects")
Misc.HudPieces = require("Features/Misc/Hud/Pieces")
Misc.HudMark = require("Features/Misc/Hud/Mark")
Misc.Overlays = require("Features/Misc/Overlays/Overlays")
Misc.Esp = require("Features/Misc/Esp/Esp")
Misc.Vision = require("Features/Misc/Vision/Vision")
Misc.Flashlight = require("Features/Misc/Flashlight/Flashlight")
Misc.FirstEquip = require("Features/Misc/FirstEquip/FirstEquip")

local FEATURES = {
    { "HudTheme", Misc.HudTheme, { "Theme", "MenuBackgrounds" } },
    { "HudSlots", Misc.HudSlots, { "Slots" } },
    { "HudEffects", Misc.HudEffects, { "RgbMode", "RgbCycle", "Effect" } },
    { "HudPieces", Misc.HudPieces, { "Pieces" } },
    { "HudMark", Misc.HudMark, { "Show" } },
    { "Overlays", Misc.Overlays, {} },
    { "Overlay1", Misc.Overlays.Boxes[1], Misc.Overlays.BOX_KEYS },
    { "Overlay2", Misc.Overlays.Boxes[2], Misc.Overlays.BOX_KEYS },
    { "Overlay3", Misc.Overlays.Boxes[3], Misc.Overlays.BOX_KEYS },
    { "ActiveOptions", Misc.Overlays.Active, Misc.Overlays.ACTIVE_KEYS },
    { "Esp", Misc.Esp, Misc.Esp.Keys },
    {
        "Vision", Misc.Vision,
        { "Night", "Bright", "Look", "Fun", "Tint", "TintColor", "TintStrength", "Scanlines", "Vignette", "Lens", "LensStrength", "Fov", "FovValue" }
    },
    {
        "Flashlight", Misc.Flashlight,
        {
            "Enabled", "Look", "Brightness", "Range", "Width", "Flicker", "Color", "CustomColor", "CycleTime", "WhileAiming", "OnlyAtNight",
            "OffWhileScanning", "ClickSound"
        }
    },
    {
        "FirstEquip", Misc.FirstEquip,
        { "Enabled", "Chance", "Cooldown", "SameWeapon", "Handguns", "Smgs", "Rifles", "Shotguns", "Snipers", "Blades", "Blunt", "Other" }
    }
}

local Try = Safe.Tracker()

function Misc.Bind(store)
    Group.Bind(store, "Misc", FEATURES)
end

function Misc.Initialize()
    Group.Each(FEATURES, Try, "Initialize")
end

function Misc.Update(player)
    Group.Each(FEATURES, Try, "Update", player)
end

function Misc.Draw()
    Group.Each(FEATURES, Try, "Draw")
end

function Misc.Reset()
    Group.Each(FEATURES, Try, "Reset")
end

function Misc.Shutdown(player)
    Group.Each(FEATURES, Try, "Shutdown", player)
end

return Misc
