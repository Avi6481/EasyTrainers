local Settings = require("Features/Settings/Settings")
local Describe = require("Features/Debug/Describe")

local Stores = {}

local SKIP = {
    Window = true,
    OptionHotkeys = true
}

local s_Options = nil

local function Same(first, second)
    if type(first) ~= "table" or type(second) ~= "table" then return first == second end

    for key, value in pairs(first) do
        if not Same(value, second[key]) then return false end
    end
    for key in pairs(second) do
        if first[key] == nil then return false end
    end
    return true
end

local function Text(value)
    if type(value) ~= "table" then return tostring(value) end

    local parts = {}
    for key, item in pairs(value) do table.insert(parts, tostring(key) .. "=" .. Text(item)) end
    table.sort(parts)
    return "{" .. table.concat(parts, ",") .. "}"
end

local function EachIn(store, callback)
    for _, binding in ipairs(store and store.Bindings or {}) do
        if not SKIP[binding.Section] then callback(binding) end
    end
end

local function Each(callback)
    EachIn(s_Options, callback)
    EachIn(Settings.Store(), callback)
end

function Stores.Bind(store)
    s_Options = store
end

function Stores.On()
    local names = {}
    for _, binding in ipairs(s_Options and s_Options.Bindings or {}) do
        if binding.Target.Enabled == true and binding.Defaults.Enabled ~= true then table.insert(names, binding.Section) end
    end
    return names
end

function Stores.Changed()
    local changed = {}
    Each(function(binding)
        for _, key in ipairs(binding.Keys) do
            local value = binding.Target[key]
            if not Same(value, binding.Defaults[key]) then
                table.insert(changed, { Name = binding.Section .. "." .. key, Value = Describe.Clip(Text(value)) })
            end
        end
    end)
    return changed
end

return Stores
