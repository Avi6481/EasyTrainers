local List = {}

function List.Remove(list, value)
    for index, entry in ipairs(list) do
        if entry == value then
            table.remove(list, index)
            return true
        end
    end
    return false
end

function List.ByOrderId(first, second)
    if first.Order ~= second.Order then return first.Order < second.Order end
    return first.Id < second.Id
end

return List
