local Safe = require("Core/Safe")
local Context = require("Features/Misc/Overlays/Context")
local Format = require("Features/Misc/Overlays/Format")

local ReadYou = {}

local s_Start = { Money = nil }

local function Money()
    local main = Context.Main()
    if not main then return nil end
    return Safe.Call(function() return Game.GetTransactionSystem():GetItemQuantity(main, MarketSystem.Money()) end)
end

function ReadYou.Start()
    if s_Start.Money == nil then s_Start.Money = Money() end
    return s_Start.Money ~= nil
end

function ReadYou.Forget()
    s_Start.Money = nil
end

local function Carry()
    local board = Context.Board("UI_PlayerStats")
    local field = Context.Def("UI_PlayerStats", "currentInventoryWeight")
    if not board or not field then return nil, nil end
    local weight = Safe.Call(function() return board:GetFloat(field) end)
    if not weight then return nil, nil end
    return weight, Context.Stat("CarryCapacity")
end

local function Regen()
    local rate = 0
    if Context.InCombat() then
        if Context.Stat("HealthInCombatRegenEnabled") > 0 then rate = Context.Stat("HealthInCombatRegenRate") end
    else
        rate = Context.Stat("HealthOutOfCombatRegenRate")
    end
    if rate <= 0 then return Format.Word("none") end
    return Format.Fill("misc.overlays.text.persecondpercent", { value = Format.Trim(rate, 1) })
end

ReadYou.Lines = {
    health = function()
        local percent = Context.Pool("Health", true)
        local text = math.ceil(Context.Pool("Health")) .. " / " .. Format.Round(Context.PoolMax("Health"))
        return text, Format.Low(percent)
    end,
    healthpct = function()
        local percent = Context.Pool("Health", true)
        return math.ceil(percent) .. "%", Format.Low(percent)
    end,
    healthregen = Regen,
    stamina = function()
        local left = Context.Pool("Stamina", true)
        return Format.Percent(left), Format.Low(left)
    end,
    ram = function()
        return math.floor(Context.Pool("Memory")) .. " / " .. math.floor(Context.Stat("Memory"))
    end,
    ramregen = function()
        return Format.Fill("misc.overlays.text.persecond", { value = Format.Trim(Context.Stat("MemoryRegenRate"), 2) })
    end,
    oxygen = function()
        if not Context.HasPool("Oxygen") then return "-" end
        local air = Context.Pool("Oxygen", true)
        return Format.Percent(air), Format.Low(air)
    end,
    armor = function()
        return Format.Comma(Context.Stat("Armor"))
    end,
    carry = function()
        local weight, limit = Carry()
        if not weight then return "-" end
        return Format.Round(weight) .. " / " .. Format.Round(limit), weight > limit and Format.Tones.Bad or nil
    end,
    carryleft = function()
        local weight, limit = Carry()
        if not weight then return "-" end
        return tostring(Format.Round(limit - weight)), weight > limit and Format.Tones.Bad or nil
    end,
    money = function()
        local money = Money()
        if not money then return "-" end
        return Format.Comma(money)
    end,
    earned = function()
        local money = Money()
        if not money or not s_Start.Money then return "-" end
        local earned = money - s_Start.Money
        return (earned > 0 and "+" or "") .. Format.Comma(earned)
    end
}

return ReadYou
