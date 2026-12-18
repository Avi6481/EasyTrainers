local Text = {}

local s_Counts = {}

function Text.Trim(text)
    return (tostring(text or ""):gsub("^%s+", ""):gsub("%s+$", ""))
end

function Text.UniqueLabels()
    local seen = {}
    return function(label)
        seen[label] = (seen[label] or 0) + 1
        if seen[label] == 1 then return label end
        return string.format("%s (%d)", label, seen[label])
    end
end

function Text.Count(value)
    local text = s_Counts[value]
    if text then return text end

    text = tostring(value)
    s_Counts[value] = text
    return text
end

function Text.Badge(cache, key, count)
    local badge = cache[key]
    if not badge or badge.Count ~= count then
        badge = { Count = count, Text = tostring(count) }
        cache[key] = badge
    end
    return badge.Text
end

function Text.Plural(key, count)
    return tip(key .. (count == 1 and ".one" or ".many"), { count = count })
end

return Text
