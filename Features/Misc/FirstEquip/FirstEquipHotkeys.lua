local Define = require("Features/Hotkeys/Define")
local FirstEquip = require("Features/Misc/FirstEquip/FirstEquip")

local Toggle, Action = Define.Toggle, Define.Action

local FirstEquipHotkeys = {
    Toggle("FirstEquip", "misc.firstequip.enabled", FirstEquip, "Enabled", { Break = "misc.firstequip.label" }),
    Action("ClearFirstEquipCooldown", "misc.firstequip.clear", FirstEquip.ClearCooldown, { Silent = true })
}

return FirstEquipHotkeys
