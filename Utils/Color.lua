local Math = require("Utils/Math")

local Color = {}

function Color.Byte(value, default)
    return math.floor((Math.Clamp(tonumber(value) or default or 0, 0, 1) * 255) + 0.5)
end

function Color.ToHex(color, alpha)
    if alpha then
        return string.format("#%02X%02X%02X%02X", Color.Byte(color.R), Color.Byte(color.G), Color.Byte(color.B), Color.Byte(color.A, 1))
    end
    return string.format("#%02X%02X%02X", Color.Byte(color.R), Color.Byte(color.G), Color.Byte(color.B))
end

function Color.HexDigits(text)
    if type(text) ~= "string" then return nil end
    return text:match("^%s*#?(%x%x%x%x%x%x)%s*$")
end

function Color.FromDigits(color, digits)
    color.R = tonumber(digits:sub(1, 2), 16) / 255
    color.G = tonumber(digits:sub(3, 4), 16) / 255
    color.B = tonumber(digits:sub(5, 6), 16) / 255
    color.A = 1
end

function Color.FromHex(text, color)
    local hex = (tostring(text or ""):gsub("[# ]", ""))
    if hex:find("%X") then return false end
    if #hex ~= 6 and #hex ~= 8 then return false end

    color.R = tonumber(hex:sub(1, 2), 16) / 255
    color.G = tonumber(hex:sub(3, 4), 16) / 255
    color.B = tonumber(hex:sub(5, 6), 16) / 255
    if #hex == 8 then color.A = tonumber(hex:sub(7, 8), 16) / 255 end

    return true
end

function Color.RgbToHsv(r, g, b)
    local maximum = math.max(r, g, b)
    local chroma = maximum - math.min(r, g, b)
    local saturation = maximum > 0 and (chroma / maximum) or 0
    if chroma <= 0 then return 0, saturation, maximum end

    local hue = 0
    if maximum == r then
        hue = ((g - b) / chroma) % 6
    elseif maximum == g then
        hue = ((b - r) / chroma) + 2
    else
        hue = ((r - g) / chroma) + 4
    end

    return hue / 6, saturation, maximum
end

function Color.HsvToRgb(h, s, v)
    if s <= 0 then return v, v, v end

    h = math.fmod(h, 1) * 6
    local sector = math.floor(h)
    local f = h - sector
    local p = v * (1 - s)
    local q = v * (1 - (s * f))
    local t = v * (1 - (s * (1 - f)))

    if sector == 0 then return v, t, p end
    if sector == 1 then return q, v, p end
    if sector == 2 then return p, v, t end
    if sector == 3 then return p, q, v end
    if sector == 4 then return t, p, v end
    return v, p, q
end

return Color
