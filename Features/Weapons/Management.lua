local Notify = require("Utils/Notify")
local Player = require("Utils/Player")
local Arsenal = require("Features/Weapons/Arsenal")
local Raygun = require("Features/Weapons/Raygun")
local Specials = require("Features/Weapons/Specials")

local Management = {}

local function Refused(player)
    local why = Player.NotV(player)
    if why then Notify.Warning(L(why)) end
    return why ~= nil
end

local function Counted(key, empty, count)
    if count > 0 then
        Notify.Success(tip("notify.weapons." .. key, { count = count }))
        return
    end
    Notify.Info(L("notify.weapons." .. empty))
end

function Management.GiveWall(player)
    if Refused(player) then return end
    Counted("givewall", "nothing", Arsenal.GiveWall(player))
end

function Management.GiveIconic(player)
    if Refused(player) then return end
    Counted("giveiconic", "nothing", Arsenal.GiveIconic(player))
end

function Management.RemoveAll(player)
    if Refused(player) then return end
    Counted("removeall", "noneremoved", Arsenal.RemoveAll(player))
end

Management.Specials = Specials.List
Management.SpecialName = Specials.Name

local s_SpecialActions = {}

function Management.GiveSpecial(special)
    local action = s_SpecialActions[special.Key]
    if action then return action end

    action = function(player)
        if Refused(player) then return end
        local name = Specials.Name(special)
        if Specials.Give(special) then
            Notify.Success(tip("notify.weapons.special", { name = name }))
            return
        end
        Notify.Error(tip("notify.weapons.specialfailed", { name = name }))
    end
    s_SpecialActions[special.Key] = action
    return action
end

function Management.GiveRaygun(player)
    if Refused(player) then return end
    if Raygun.Give() then
        Notify.Success(L("notify.weapons.raygun"))
        return
    end
    Notify.Error(L("notify.weapons.raygunfailed"))
end

return Management
