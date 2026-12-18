local ShortDaemons = {
    Enabled = false
}

local SHORT = 2

local function DefineLength(_, power, buffer, count, wrapped)
    local length = wrapped(power, buffer, count)
    if ShortDaemons.Enabled and type(length) == "number" and length > SHORT then return SHORT end
    return length
end

function ShortDaemons.Initialize()
    Override("MinigameGenerationRuleScalingPrograms", "DefineLength", DefineLength)
end

return ShortDaemons
