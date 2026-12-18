local Widgets = require("Widgets/Widgets")

local Rows = {}

local s_Keys = {}
local s_Prefixed = {}

local function Keys(key, prefix)
    prefix = prefix or ""
    local cache = s_Keys[prefix]
    if not cache then
        cache = {}
        s_Keys[prefix] = cache
    end

    local keys = cache[key]
    if not keys then
        local full = prefix .. key
        keys = { Label = full .. ".label", Tip = full .. ".tip" }
        cache[key] = keys
    end
    return keys
end

local function Toggle(keys, ref)
    local result = Widgets.Toggle(L(keys.Label), ref)
    Widgets.Tip(L(keys.Tip))
    return result
end

local function SliderFloat(keys, ref, min, max, step, format, enabled)
    local changed = Widgets.SliderFloat(L(keys.Label), ref, min, max, step, format, enabled)
    Widgets.Tip(L(keys.Tip))
    return changed
end

local function SliderInt(keys, ref, min, max, step, format, enabled)
    local changed = Widgets.SliderInt(L(keys.Label), ref, min, max, step, format, enabled)
    Widgets.Tip(L(keys.Tip))
    return changed
end

local function Button(keys, action, hold, via)
    local pressed
    if hold then
        pressed = Widgets.HoldButton(L(keys.Label))
    else
        pressed = Widgets.Button(L(keys.Label))
    end
    if pressed and action then
        if via then via(action) else action() end
    end
    Widgets.Tip(L(keys.Tip))
    return pressed
end

local function Link(keys, menu, badge)
    local pressed = Widgets.SubmenuButton(L(keys.Label), menu, badge)
    Widgets.Tip(L(keys.Tip))
    return pressed
end

local function Value(keys, value, action)
    local pressed = Widgets.ValueRow(L(keys.Label), value, action)
    Widgets.Tip(L(keys.Tip))
    return pressed
end

local function KeyBind(keys, binding, onChange)
    local changed = Widgets.KeyBind(L(keys.Label), binding)
    if changed and onChange then onChange() end
    Widgets.Tip(L(keys.Tip))
    return changed
end

local function Dropdown(keys, ref, items, preview, always)
    local result = Widgets.Dropdown(L(keys.Label), ref, items, preview, always)
    Widgets.Tip(L(keys.Tip))
    return result
end

function Rows.Toggle(key, ref)
    return Toggle(Keys(key), ref)
end

function Rows.SliderFloat(key, ref, min, max, step, format, enabled)
    return SliderFloat(Keys(key), ref, min, max, step, format, enabled)
end

function Rows.SliderInt(key, ref, min, max, step, format, enabled)
    return SliderInt(Keys(key), ref, min, max, step, format, enabled)
end

function Rows.Button(key, action, hold, via)
    return Button(Keys(key), action, hold, via)
end

function Rows.Link(key, menu, badge)
    return Link(Keys(key), menu, badge)
end

function Rows.Value(key, value, action)
    return Value(Keys(key), value, action)
end

function Rows.Empty(key)
    return Value(Keys(key), "")
end

function Rows.KeyBind(key, binding, onChange)
    return KeyBind(Keys(key), binding, onChange)
end

function Rows.Dropdown(key, ref, items, preview, always)
    return Dropdown(Keys(key), ref, items, preview, always)
end

function Rows.Prefix(prefix)
    local rows = s_Prefixed[prefix]
    if rows then return rows end

    rows = {
        Toggle = function(key, ref) return Toggle(Keys(key, prefix), ref) end,
        SliderFloat = function(key, ref, min, max, step, format, enabled)
            return SliderFloat(Keys(key, prefix), ref, min, max, step, format, enabled)
        end,
        SliderInt = function(key, ref, min, max, step, format, enabled)
            return SliderInt(Keys(key, prefix), ref, min, max, step, format, enabled)
        end,
        Button = function(key, action, hold, via) return Button(Keys(key, prefix), action, hold, via) end,
        Link = function(key, menu, badge) return Link(Keys(key, prefix), menu, badge) end,
        Value = function(key, value, action) return Value(Keys(key, prefix), value, action) end,
        Empty = function(key) return Value(Keys(key, prefix), "") end,
        KeyBind = function(key, binding, onChange) return KeyBind(Keys(key, prefix), binding, onChange) end,
        Dropdown = function(key, ref, items, preview, always) return Dropdown(Keys(key, prefix), ref, items, preview, always) end
    }
    s_Prefixed[prefix] = rows
    return rows
end

function Rows.Choices(list, prefix, options)
    options = options or {}
    local items = {}
    for index, entry in ipairs(list) do
        local key = entry
        if options.Field then key = entry[options.Field] end
        if options.Lower then key = key:lower() end
        key = prefix .. key

        if options.Tips then
            items[index] = { Label = L(key .. ".label"), Tip = L(key .. ".tip") }
        else
            items[index] = { Label = L(key), Tip = "" }
        end
    end
    return items
end

return Rows
