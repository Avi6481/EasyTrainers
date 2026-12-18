local Define = require("Features/Hotkeys/Define")
local HudPieces = require("Data/HudPieces")
local Slots = require("Features/Misc/Hud/Slots")
local Pieces = require("Features/Misc/Hud/Pieces")
local Commands = require("Features/Misc/Hud/Commands")

local Toggle, Action = Define.Toggle, Define.Action

local HudHotkeys = {}

local function Hidden(key)
    return setmetatable({}, {
        __index = function(_, field)
            if field == "Hide" then return Pieces.Setting(key).Hide end
            return nil
        end
    })
end

for slot = 1, Slots.Count() do
    table.insert(HudHotkeys, Action("UseCustom" .. slot, "misc.hud.slots.slot" .. slot .. ".use", function() Commands.UseSlot(slot) end, {
        Silent = true,
        Note = "misc.hud.slots.use.tip",
        Break = slot == 1 and "misc.hud.label" or nil
    }))
end

for index, piece in ipairs(HudPieces.List) do
    local key = piece.Key
    table.insert(HudHotkeys, Toggle("Hide" .. key:sub(1, 1):upper() .. key:sub(2), "misc.hud.pieces." .. key .. ".hide", Hidden(key), "Hide", {
        Set = function(value) Pieces.Set(key, "Hide", value) end,
        Note = "misc.hud.piece.hide.tip",
        Break = index == 1 and "misc.hud.breaks.move" or nil
    }))
end

return HudHotkeys
