local Safe = require("Core/Safe")
local Format = require("Features/Misc/Overlays/Format")

local ActiveList = {}

ActiveList.Filters = {
    { Id = "self", Field = "FromSelf" },
    { Id = "modifiers", Field = "FromModifiers" },
    { Id = "vehicles", Field = "FromVehicles" },
    { Id = "weapons", Field = "FromWeapons" },
    { Id = "teleports", Field = "FromTeleports" },
    { Id = "time", Field = "FromTime" },
    { Id = "misc", Field = "FromMisc" }
}

ActiveList.Orders = { "Longest", "AToZ", "Newest", "MenuOrder" }

local GROUPS = {
    Self = "FromSelf",
    Modifiers = "FromModifiers",
    Vehicles = "FromVehicles",
    Weapons = "FromWeapons",
    Teleports = "FromTeleports",
    World = "FromTime",
    Time = "FromTime",
    Weather = "FromTime",
    Misc = "FromMisc"
}

local SKIPPED_SECTIONS = { "^Misc%.Overlay", "^Misc%.ActiveOptions", "^Misc%.Hud", "^World%.Facts" }
local SKIPPED_KEYS = { "^misc%.overlays%.", "^misc%.hud%.", "^misc%.esp%.people%.", "^noclip%.keepweapon$" }
local REFRESH = 0.5
local SLIDER = "Slider"
local ACTION = "Action"

local s_Index = nil
local s_All = {}
local s_Rows = {}
local s_Seen = {}
local s_NextAt = 0
local s_Start = {}

local function Skipped(text, patterns)
    for _, pattern in ipairs(patterns) do
        if text:find(pattern) then return true end
    end
    return false
end

local function Index(hotkeys)
    if s_Index then return s_Index end

    s_Index = {}
    for _, category in ipairs(hotkeys.Categories) do
        for _, definition in ipairs(category.List) do
            if definition.Kind ~= ACTION and definition.Target and not Skipped(definition.Key, SKIPPED_KEYS) then
                local fields = s_Index[definition.Target]
                if not fields then
                    fields = {}
                    s_Index[definition.Target] = fields
                end
                if not fields[definition.Field] then fields[definition.Field] = definition end
            end
        end
    end
    return s_Index
end

local function Value(definition)
    if definition.Kind ~= SLIDER or not definition.Value or not definition.Format then return nil end
    local ok, text = pcall(string.format, definition.Format, definition.Target[definition.Value])
    if ok then return text end
    return nil
end

local function Guess(section)
    local key = section:lower() .. ".label"
    local name = L(key)
    if name == key then return nil end
    return name
end

local function Add(list, id, name, filter, order, definition)
    table.insert(list, { Id = id, Name = name, Filter = filter, Order = order, Rank = #list + 1, Definition = definition })
end

local function FromBindings(store, index, covered, list)
    for order, binding in ipairs(store.Bindings) do
        local filter = GROUPS[binding.Section:match("^[^.]+") or ""]
        local fields = index[binding.Target]
        for _, key in ipairs(binding.Keys) do
            local definition = fields and fields[key]
            if definition then covered[definition] = true end
        end
        if filter and not Skipped(binding.Section, SKIPPED_SECTIONS) then
            for _, key in ipairs(binding.Keys) do
                if binding.Defaults[key] == false and binding.Target[key] == true then
                    local definition = fields and fields[key]
                    if definition then
                        Add(list, definition.Id, nil, filter, order, definition)
                    elseif key == "Enabled" then
                        local name = Guess(binding.Section)
                        if name then Add(list, binding.Section, name, filter, order) end
                    end
                end
            end
        end
    end
end

local function FromHotkeys(hotkeys, covered, list, order)
    for _, category in ipairs(hotkeys.Categories) do
        local filter = GROUPS[category.Id]
        if filter then
            for _, definition in ipairs(category.List) do
                if not covered[definition] and definition.Kind ~= ACTION and definition.Target and not s_Start[definition]
                    and not Skipped(definition.Key, SKIPPED_KEYS) and hotkeys.IsOn(definition) then
                    order = order + 1
                    Add(list, definition.Id, nil, filter, order, definition)
                end
            end
        end
    end
end

local function Name(entry, hotkeys)
    if entry.Definition then
        entry.Name = hotkeys.Name(entry.Definition)
        entry.Value = Value(entry.Definition)
    end
end

local function Collect()
    local loaded, features = pcall(require, "Features/Features")
    local found, hotkeys = pcall(require, "Features/Hotkeys/Hotkeys")
    if not loaded or not found or type(features.Store) ~= "function" then return {} end

    local store = features.Store()
    if not store or type(store.Bindings) ~= "table" then return {} end

    local index = Index(hotkeys)
    local covered, list = {}, {}
    FromBindings(store, index, covered, list)
    FromHotkeys(hotkeys, covered, list, #store.Bindings)
    for _, entry in ipairs(list) do Name(entry, hotkeys) end
    return list
end

local function Line(entry, values)
    if values and entry.Value then return entry.Name .. "  " .. entry.Value end
    return entry.Name
end

local SORTS = {
    Longest = function(a, b)
        if #a.Line ~= #b.Line then return #a.Line > #b.Line end
        return a.Rank < b.Rank
    end,
    AToZ = function(a, b)
        local first, second = a.Name:lower(), b.Name:lower()
        if first ~= second then return first < second end
        return a.Rank < b.Rank
    end,
    Newest = function(a, b)
        if a.Seen ~= b.Seen then return a.Seen > b.Seen end
        return a.Rank < b.Rank
    end,
    MenuOrder = function(a, b)
        return a.Rank < b.Rank
    end
}

local function Filtered(settings, now)
    local seen, rows = {}, {}
    for _, entry in ipairs(s_All) do
        seen[entry.Id] = s_Seen[entry.Id] or now
        entry.Seen = seen[entry.Id]
        if entry.Name and settings[entry.Filter] ~= false then
            entry.Line = Line(entry, settings.Values)
            table.insert(rows, entry)
        end
    end
    s_Seen = seen
    table.sort(rows, SORTS[settings.Order] or SORTS.Longest)
    return rows
end

function ActiveList.Remember()
    local found, hotkeys = pcall(require, "Features/Hotkeys/Hotkeys")
    if not found then return end
    s_Start = {}
    for _, category in ipairs(hotkeys.Categories) do
        for _, definition in ipairs(category.List) do
            if definition.Kind ~= ACTION and definition.Target then
                s_Start[definition] = Safe.Call(hotkeys.IsOn, definition) == true
            end
        end
    end
end

function ActiveList.Refresh(settings, now, force)
    if not force and now < s_NextAt then return end
    s_NextAt = now + REFRESH
    s_All = Collect()
    s_Rows = Filtered(settings, now)
end

function ActiveList.Rows()
    return s_Rows
end

function ActiveList.Count()
    return #s_Rows
end

function ActiveList.Text(rows, room)
    if #rows == 0 then return Format.Word("none") end

    local text, more = "", 0
    for _, row in ipairs(rows) do
        if text == "" then
            text = row.Line
        elseif more == 0 and #text + #row.Line <= room then
            text = text .. ", " .. row.Line
        else
            more = more + 1
        end
    end
    if more > 0 then return Format.Fill("misc.overlays.text.andmore", { value = text, count = more }) end
    return text
end

function ActiveList.Clear()
    s_All = {}
    s_Rows = {}
    s_Seen = {}
    s_NextAt = 0
end

return ActiveList
