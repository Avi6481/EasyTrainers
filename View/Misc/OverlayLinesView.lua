local Ref = require("Core/Ref")
local Submenu = require("Navigation/Submenu")
local Widgets = require("Widgets/Widgets")
local Overlays = require("Features/Misc/Overlays/Overlays")

local OverlayLinesView = {}

local KEY = "misc.overlays.lines."

local s_Menus = {}
local s_Refs = {}
local s_Keys = {}
local s_Labels = {}

local function Keys(line)
    local keys = s_Keys[line.Key]
    if not keys then
        keys = { Label = KEY .. line.Key .. ".label", Tip = KEY .. line.Key .. ".tip" }
        s_Keys[line.Key] = keys
    end
    return keys
end

local function Label(text)
    local label = s_Labels[text]
    if not label then
        label = text .. " "
        s_Labels[text] = label
    end
    return label
end

local function LineRef(index, key)
    local refs = s_Refs[index]
    if not refs then
        refs = {}
        s_Refs[index] = refs
    end
    local ref = refs[key]
    if not ref then
        ref = Ref.New(function() return Overlays.HasLine(index, key) end, function(on) Overlays.SetLine(index, key, on) end)
        refs[key] = ref
    end
    return ref
end

local function LinesView(index, group)
    return function()
        Overlays.Edit(index)
        for _, line in ipairs(Overlays.InGroup[group]) do
            local keys = Keys(line)
            -- hotkeys find their row by its text, a trailing space keeps these from grabbing the key of an option with the same name, like Armor
            Widgets.Toggle(Label(L(keys.Label)), LineRef(index, line.Key))
            local text = L(keys.Tip)
            if text ~= keys.Tip then Widgets.Tip(text) end
        end
    end
end

function OverlayLinesView.Menu(index, group)
    local menus = s_Menus[index]
    if not menus then
        menus = {}
        s_Menus[index] = menus
    end
    local menu = menus[group]
    if not menu then
        menu = Submenu.Create("misc.overlays.groups." .. group .. ".label", LinesView(index, group))
        menus[group] = menu
    end
    return menu
end

return OverlayLinesView
