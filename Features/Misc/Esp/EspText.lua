local Safe = require("Core/Safe")
local GameText = require("Utils/GameText")

local EspText = {}

local CHARACTER = "[%z\1-\127\194-\244][\128-\191]*"
local KM = 1000

local s_Metres = {}

function EspText.Clean(text)
    if type(text) ~= "string" then return "" end
    if text == GameText.MISSING or text == "None" or text:sub(1, 6) == "LocKey" then return "" end
    return text
end

function EspText.Fit(text, most)
    text = text or ""
    if most <= 3 or #text <= most then return text end

    local count, cut = 0, 1
    for at in text:gmatch("()" .. CHARACTER) do
        count = count + 1
        if count == most - 2 then cut = at end
        if count > most then return text:sub(1, cut - 1) .. "..." end
    end
    return text
end

function EspText.Comma(value)
    local digits = tostring(math.floor(math.abs(value)))
    local text = ""
    while #digits > 3 do
        text = "," .. digits:sub(-3) .. text
        digits = digits:sub(1, -4)
    end
    text = digits .. text
    if value < 0 then return "-" .. text end
    return text
end

function EspText.Join(text, more, between)
    if not more or more == "" then return text end
    if text == "" then return more end
    return text .. between .. more
end

function EspText.Fill(key, values)
    local text = L(key)
    for name, value in pairs(values) do
        local shown = tostring(value)
        text = text:gsub("{" .. name .. "}", function() return shown end)
    end
    return text
end

function EspText.NameOf(object)
    local text = Safe.Call(function() return object:GetDisplayName() end)
    if type(text) ~= "string" then return "" end
    if text:sub(1, 6) == "LocKey" then text = GameText.Get(text, "") end
    return EspText.Clean(text)
end

function EspText.Loc(key)
    if not key then return "" end
    return EspText.Clean(GameText.FromName(key, ""))
end

function EspText.Distance(metres)
    if metres >= KM then return EspText.Fill("misc.esp.units.km", { count = string.format("%.1f", metres / KM) }) end

    local whole = math.floor(metres)
    local text = s_Metres[whole]
    if not text then
        text = EspText.Fill("misc.esp.units.metres", { count = whole })
        s_Metres[whole] = text
    end
    return text
end

function EspText.Forget()
    s_Metres = {}
end

return EspText
