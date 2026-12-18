local Notify = require("Utils/Notify")
local Theme = require("Features/Misc/Hud/Theme")
local Effects = require("Features/Misc/Hud/Effects")
local Pieces = require("Features/Misc/Hud/Pieces")

local Commands = {}

function Commands.WarnFade()
    if Effects.Mode() > 0 then Notify.Warning(L("notify.hud.fadecovers")) end
end

function Commands.PickTheme(id)
    if Theme.Theme == id then return end
    Theme.Use(id)
    Commands.WarnFade()
end

function Commands.UseSlot(slot)
    if not Theme.Archive() then
        Notify.Warning(L("notify.hud.needsarchive"))
        return
    end
    Theme.Use("Slot" .. slot)
    Notify.Info(tip("notify.hud.slot", { slot = slot }))
    Commands.WarnFade()
end

function Commands.SlotEdited(slot)
    if Theme.SlotInUse() == slot then return end
    Theme.Use("Slot" .. slot)
    Commands.WarnFade()
end

function Commands.ResetPiece(key)
    Pieces.ResetPiece(key)
    Notify.Info(tip("notify.hud.piecereset", { name = L("misc.hud.pieces." .. key .. ".label") }))
end

function Commands.ResetAll()
    Pieces.ResetAll()
    Effects.ResetAll()
    Theme.ResetAll()
    Notify.Success(L("notify.hud.resetall"))
end

return Commands
