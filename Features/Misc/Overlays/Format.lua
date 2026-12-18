local Format = {}

Format.Tones = {
    Plain = 0,
    Warn = 1,
    Bad = 2,
    Accent = 3
}

local s_Lists = {}

function Format.Round(value)
    return math.floor((value or 0) + 0.5)
end

function Format.Comma(value)
    local number = Format.Round(value)
    local text = tostring(math.abs(number))
    local grouped = text:reverse():gsub("(%d%d%d)", "%1,"):reverse()
    if grouped:sub(1, 1) == "," then grouped = grouped:sub(2) end
    if number < 0 then return "-" .. grouped end
    return grouped
end

function Format.Trim(value, places)
    local text = string.format("%." .. places .. "f", value or 0)
    if not text:find("%.") then return text end
    text = text:gsub("0+$", "")
    return (text:gsub("%.$", ""))
end

function Format.Percent(value)
    return Format.Round(value) .. "%"
end

function Format.Metres(distance)
    if distance >= 1000 then return string.format("%.2f km", distance / 1000) end
    return string.format("%.0f m", distance)
end

function Format.Two(value)
    return string.format("%02d", math.floor(value or 0))
end

function Format.Clock(seconds)
    local total = math.max(0, math.floor(seconds or 0))
    local hours = math.floor(total / 3600)
    local minutes = math.floor((total % 3600) / 60)
    return string.format("%d:%02d:%02d", hours, minutes, total % 60)
end

function Format.Short(seconds)
    local total = math.max(0, math.floor(seconds or 0))
    if total >= 3600 then return Format.Clock(total) end
    return string.format("%d:%02d", math.floor(total / 60), total % 60)
end

function Format.Low(percent)
    if percent <= 25 then return Format.Tones.Bad end
    if percent <= 50 then return Format.Tones.Warn end
    return Format.Tones.Plain
end

function Format.List(key)
    local text = L(key)
    local list = s_Lists[text]
    if list then return list end

    list = {}
    for part in (text .. "|"):gmatch("(.-)|") do table.insert(list, part) end
    s_Lists[text] = list
    return list
end

function Format.Pick(key, index)
    local list = Format.List(key)
    local name = index and list[index + 1]
    return name or "-"
end

function Format.Fill(key, values)
    local text = L(key)
    for name, value in pairs(values) do
        text = text:gsub("{" .. name .. "}", function() return tostring(value) end)
    end
    return text
end

function Format.Word(name)
    return L("misc.overlays.text." .. name)
end

return Format
