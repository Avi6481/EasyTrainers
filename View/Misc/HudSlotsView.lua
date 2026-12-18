local Language = require("Core/Language")
local Ref = require("Core/Ref")
local Submenu = require("Navigation/Submenu")
local Widgets = require("Widgets/Widgets")
local HudColours = require("Data/HudColours")
local Slots = require("Features/Misc/Hud/Slots")
local Theme = require("Features/Misc/Hud/Theme")
local Commands = require("Features/Misc/Hud/Commands")

local HudSlotsView = {}

local KEY = "misc.hud.slots."

local s_Refs = {}
local s_Menus = {}
local s_Items = { Code = nil }

local function Items()
    local code = Language.GetCurrentCode()
    if s_Items.Code == code then return s_Items end

    local colours, accents = {}, {}
    for index, colour in ipairs(HudColours.Main) do colours[index] = { Label = L(KEY .. "colours." .. colour.Key) } end
    for index, accent in ipairs(HudColours.Accents) do accents[index] = { Label = L(KEY .. "accents." .. accent) } end
    s_Items = { Code = code, Colours = colours, Accents = accents }
    return s_Items
end

local function Pick(slot, field)
    return Ref.New(function() return Slots.Get(slot)[field] + 1 end, function(index) Slots.Get(slot)[field] = index - 1 end)
end

local function RefsOf(slot)
    local refs = s_Refs[slot]
    if refs then return refs end

    refs = {
        Main = Pick(slot, "Main"),
        Second = Pick(slot, "Second"),
        Accent = Pick(slot, "Accent"),
        MixAmount = Ref.New(function() return Slots.Get(slot).MixAmount end, function(value) Slots.Get(slot).MixAmount = value end),
        Edited = function() Commands.SlotEdited(slot) end
    }
    s_Refs[slot] = refs
    return refs
end

local function Colour(name, ref, items, refs)
    if Widgets.Dropdown(L(KEY .. name .. ".label"), ref, items) then refs.Edited() end
    Widgets.Tip(L(KEY .. name .. ".tip"))
end

local function SlotView(slot)
    local refs = RefsOf(slot)
    local items = Items()

    if Widgets.Button(L(KEY .. "slot" .. slot .. ".use.label")) then Commands.UseSlot(slot) end
    Widgets.Tip(L(KEY .. "use.tip"))
    Colour("main", refs.Main, items.Colours, refs)
    Colour("second", refs.Second, items.Colours, refs)
    Colour("accent", refs.Accent, items.Accents, refs)

    Widgets.Break(L("misc.hud.breaks.mix"))
    Widgets.ColorPicker(L(KEY .. "mixcolor.label"), Slots.Get(slot).MixColor, false, refs.Edited)
    Widgets.Tip(L(KEY .. "mixcolor.tip"))
    if Widgets.SliderInt(L(KEY .. "mixamount.label"), refs.MixAmount, 0, 100, 5, "%d%%") then refs.Edited() end
    Widgets.Tip(L(KEY .. "mixamount.tip"))
end

local function View()
    local inUse = Theme.SlotInUse()
    for slot = 1, Slots.Count() do
        Widgets.SubmenuButton(L(KEY .. "slot" .. slot .. ".label"), s_Menus[slot], inUse == slot and L(KEY .. "inuse") or nil)
        Widgets.Tip(L(KEY .. "slot.tip"))
    end
end

for slot = 1, Slots.Count() do
    s_Menus[slot] = Submenu.Create(KEY .. "slot" .. slot .. ".label", function() SlotView(slot) end)
end

HudSlotsView.Menu = Submenu.Create(KEY .. "label", View)

return HudSlotsView
