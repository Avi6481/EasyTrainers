local Math = {}

function Math.Clamp(value, minimum, maximum)
    return math.max(minimum, math.min(maximum, value))
end

function Math.InRange(range, value, round)
    value = tonumber(value) or range.Stock
    value = Math.Clamp(value, range.Min, range.Max)
    if round then return math.floor(value + 0.5) end
    return value
end

function Math.Quantity(value, maximum)
    return Math.Clamp(math.floor(tonumber(value) or 1), 1, maximum)
end

function Math.Round(value)
    return math.floor(value + 0.5)
end

function Math.Length(x, y, z)
    return math.sqrt((x * x) + (y * y) + (z * z))
end

function Math.Distance(a, b)
    if not a or not b then return nil end
    return math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2 + (a.z - b.z) ^ 2)
end

function Math.WrapYaw(yaw, fromMinus)
    if fromMinus then return ((yaw + 180) % 360) - 180 end

    yaw = yaw % 360
    if yaw > 180 then return yaw - 360 end
    return yaw
end

function Math.Axis(positive, negative)
    return (positive and 1 or 0) - (negative and 1 or 0)
end

return Math
