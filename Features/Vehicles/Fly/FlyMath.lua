local FlyMath = {}

local TINY = 0.000001

function FlyMath.New(x, y, z)
    return { x = x or 0, y = y or 0, z = z or 0 }
end

function FlyMath.Copy(vector)
    return { x = vector.x, y = vector.y, z = vector.z }
end

function FlyMath.Add(a, b)
    return { x = a.x + b.x, y = a.y + b.y, z = a.z + b.z }
end

function FlyMath.Sub(a, b)
    return { x = a.x - b.x, y = a.y - b.y, z = a.z - b.z }
end

function FlyMath.Scale(vector, amount)
    return { x = vector.x * amount, y = vector.y * amount, z = vector.z * amount }
end

function FlyMath.Mad(base, way, amount)
    return { x = base.x + way.x * amount, y = base.y + way.y * amount, z = base.z + way.z * amount }
end

function FlyMath.Dot(a, b)
    return a.x * b.x + a.y * b.y + a.z * b.z
end

function FlyMath.Length(vector)
    return math.sqrt(vector.x * vector.x + vector.y * vector.y + vector.z * vector.z)
end

function FlyMath.Distance(a, b)
    local x, y, z = a.x - b.x, a.y - b.y, a.z - b.z
    return math.sqrt(x * x + y * y + z * z)
end

function FlyMath.Normalize(vector)
    local length = FlyMath.Length(vector)
    if length < TINY then return FlyMath.Copy(vector) end
    return FlyMath.Scale(vector, 1 / length)
end

function FlyMath.Ease(rate, delta)
    return 1 - math.exp(-rate * delta)
end

function FlyMath.Point(vector)
    return Vector4.new(vector.x, vector.y, vector.z, 1)
end

function FlyMath.Size(vector)
    return Vector4.new(vector.x, vector.y, vector.z, 0)
end

return FlyMath
