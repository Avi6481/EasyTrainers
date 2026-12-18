local Binding = {}

function Binding.Copy(binding)
    local copy = { Keys = {}, Buttons = {} }
    for index, key in ipairs(binding.Keys) do copy.Keys[index] = key end
    for index, button in ipairs(binding.Buttons) do copy.Buttons[index] = button end
    return copy
end

function Binding.Valid(binding)
    return type(binding) == "table" and type(binding.Keys) == "table" and type(binding.Buttons) == "table"
end

function Binding.Empty(binding)
    return #binding.Keys == 0 and #binding.Buttons == 0
end

function Binding.AllDown(codes, check)
    if #codes == 0 then return false end
    for _, code in ipairs(codes) do
        if not check(code) then return false end
    end
    return true
end

function Binding.Combo(codes, down, pressed)
    if #codes == 0 then return false, false end

    local fresh = false
    for _, code in ipairs(codes) do
        if not down(code) then return false, false end
        if pressed(code) then fresh = true end
    end
    return true, fresh
end

function Binding.Assign(list, codes)
    for index = #list, 1, -1 do list[index] = nil end
    for _, code in ipairs(codes) do table.insert(list, code) end
end

return Binding
