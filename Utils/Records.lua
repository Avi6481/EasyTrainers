local Safe = require("Core/Safe")

local Records = {}

local Call = Safe.Call

function Records.Key(id)
    return tostring(id.hash) .. ":" .. tostring(id.length)
end

function Records.SameId(first, second)
    if not first or not second then return false end
    local ok, same = pcall(function() return first.hash == second.hash and first.length == second.length end)
    return ok and same
end

function Records.Id(record)
    return Call(function() return record:GetID().value end)
end

function Records.Text(value)
    if type(value) == "string" then return value end
    if value == nil then return "" end
    local text = Call(function() return value.value end) or Call(function() return Game.NameToString(value) end)
    if type(text) ~= "string" or text == "None" then return "" end
    return text
end

function Records.Tags(record)
    local tags = {}
    for _, tag in ipairs(Call(function() return record:Tags() end) or {}) do
        local value = Call(function() return tag.value end)
        if value then table.insert(tags, value) end
    end
    return tags
end

function Records.LowerTags(record)
    local list = {}
    local set = {}
    for _, tag in ipairs(Call(function() return record:Tags() end) or {}) do
        local value = Call(function() return tag.value end)
        if value then
            local lower = value:lower()
            table.insert(list, lower)
            set[lower] = true
        end
    end
    return list, set
end

return Records
