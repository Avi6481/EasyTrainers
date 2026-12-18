local Safe = require("Core/Safe")
local State = require("Core/State")
local Hud = require("Utils/Hud")
local Notify = require("Utils/Notify")
local Player = require("Utils/Player")
local Format = require("Features/Misc/Overlays/Format")
local Readouts = require("Features/Misc/Overlays/Readouts")
local ActiveList = require("Features/Misc/Overlays/ActiveList")
local HitMeter = require("Features/Misc/Overlays/HitMeter")
local ReadyMade = require("Features/Misc/Overlays/ReadyMade")
local Overlay = require("Panels/Overlay/Overlay")
local Placement = require("Panels/Overlay/Placement")
local Shades = require("Panels/Overlay/Shades")

local Overlays = {}

Overlays.COUNT = 3
Overlays.MAX_LINES = 20
Overlays.ACTIVE_ID = "Active"
Overlays.Places = Placement.Places
Overlays.Flows = { "Stacked", "SideBySide" }
Overlays.Whens = { "Always", "OnFoot", "InVehicle", "InCombat", "WeaponOut" }
Overlays.Styles = { "Strips", "OneBox", "JustText" }
Overlays.Orders = ActiveList.Orders
Overlays.Filters = ActiveList.Filters
Overlays.ReadyMade = ReadyMade.List
Overlays.Groups = Readouts.Groups
Overlays.InGroup = Readouts.InGroup
Overlays.Colours = { "theme" }
Overlays.ActiveColours = { "theme", "fade", "rainbow" }

for _, name in ipairs(Shades.Names) do
    table.insert(Overlays.Colours, name)
    table.insert(Overlays.ActiveColours, name)
end

Overlays.BOX_KEYS = { "Show", "Lines", "Place", "X", "Y", "Flow", "Size", "Colour", "Back", "Names", "Bar", "When", "HideInMenu" }
Overlays.ACTIVE_KEYS = {
    "Show", "FromSelf", "FromModifiers", "FromVehicles", "FromWeapons", "FromTeleports", "FromTime", "FromMisc",
    "Order", "Most", "Values", "Title", "Place", "X", "Y", "Style", "Size", "Colour", "Back", "Bar", "When", "HideInMenu"
}

local BOX_PLACES = { "MiddleRight", "TopCenter", "BottomCenter" }
local GRID_STEP = 50
local EDIT_HOLD = 0.25
local SITUATION_STEP = 0.1
local ROWS_STEP = 0.1
local MOST_LINES = 22
local PART_TONE = 3
local MORE_TONE = 1
local ACTIVE = Overlays.ACTIVE_ID

local s_Edit = {}
local s_Situation = { InVehicle = false, InCombat = false, Weapon = false }
local s_NextSituation = 0
local s_Rows = {}
local s_Badges = {}
local s_Wanted = {}
local s_Entries = {}
local s_Builders = {}

local function Grid(place)
    local column, row = Placement.Grid(place)
    return (column or 0) * GRID_STEP, (row or 0) * GRID_STEP
end

local function BoxDefaults(index)
    local place = BOX_PLACES[index]
    local x, y = Grid(place)
    return {
        Show = true,
        Lines = {},
        Place = place,
        X = x,
        Y = y,
        Flow = index == 2 and "SideBySide" or "Stacked",
        Size = 100,
        Colour = "theme",
        Back = 70,
        Names = true,
        Bar = true,
        When = "Always",
        HideInMenu = false
    }
end

local function ActiveDefaults()
    local defaults = {
        Show = false,
        Order = "Longest",
        Most = 14,
        Values = true,
        Title = false,
        Place = "MiddleRight",
        X = 100,
        Y = 50,
        Style = "Strips",
        Size = 100,
        Colour = "fade",
        Back = 70,
        Bar = true,
        When = "Always",
        HideInMenu = false
    }
    for _, filter in ipairs(ActiveList.Filters) do defaults[filter.Field] = true end
    return defaults
end

local function Apply(target, values)
    for key, value in pairs(values) do
        if type(value) == "table" then
            local copy = {}
            for index, item in ipairs(value) do copy[index] = item end
            target[key] = copy
        else
            target[key] = value
        end
    end
end

Overlays.Boxes = {}
for index = 1, Overlays.COUNT do Overlays.Boxes[index] = BoxDefaults(index) end
Overlays.Active = ActiveDefaults()

local function OneOf(value, list, default)
    for _, item in ipairs(list) do
        if item == value then return value end
    end
    return default
end

local function Number(value, minimum, maximum, step, default)
    value = tonumber(value)
    if not value then return default end
    value = math.max(minimum, math.min(maximum, value))
    return math.floor((value / step) + 0.5) * step
end

local function CleanLines(lines)
    local clean, seen = {}, {}
    for _, key in ipairs(type(lines) == "table" and lines or {}) do
        if type(key) == "string" and Readouts.ByKey[key] and not seen[key] then
            seen[key] = true
            table.insert(clean, key)
        end
    end
    return clean
end

local function CleanLook(target, defaults, colours)
    target.Place = OneOf(target.Place, Overlays.Places, defaults.Place)
    target.X = Number(target.X, 0, 100, 1, defaults.X)
    target.Y = Number(target.Y, 0, 100, 1, defaults.Y)
    target.Size = Number(target.Size, 60, 200, 5, defaults.Size)
    target.Back = Number(target.Back, 0, 100, 5, defaults.Back)
    target.Colour = OneOf(target.Colour, colours, defaults.Colour)
    target.When = OneOf(target.When, Overlays.Whens, defaults.When)
end

local function Clean()
    for index, box in ipairs(Overlays.Boxes) do
        local defaults = BoxDefaults(index)
        box.Lines = CleanLines(box.Lines)
        box.Flow = OneOf(box.Flow, Overlays.Flows, defaults.Flow)
        CleanLook(box, defaults, Overlays.Colours)
    end

    local active, defaults = Overlays.Active, ActiveDefaults()
    active.Order = OneOf(active.Order, Overlays.Orders, defaults.Order)
    active.Style = OneOf(active.Style, Overlays.Styles, defaults.Style)
    active.Most = Number(active.Most, 3, MOST_LINES, 1, defaults.Most)
    CleanLook(active, defaults, Overlays.ActiveColours)
end

function Overlays.Edit(id)
    s_Edit[id] = os.clock()
end

local function Edited(id)
    return State.Menu.Open and s_Edit[id] ~= nil and os.clock() - s_Edit[id] < EDIT_HOLD
end

local function Situation(player, now)
    if now < s_NextSituation then return end
    s_NextSituation = now + SITUATION_STEP
    s_Situation.InVehicle = Player.InVehicle(player)
    s_Situation.InCombat = Safe.Call(function() return player:IsInCombat() end) == true
    s_Situation.Weapon = Safe.Call(function() return ScriptedPuppet.GetActiveWeapon(player) end) ~= nil
end

local function Fits(when)
    if when == "OnFoot" then return not s_Situation.InVehicle end
    if when == "InVehicle" then return s_Situation.InVehicle end
    if when == "InCombat" then return s_Situation.InCombat end
    if when == "WeaponOut" then return s_Situation.Weapon end
    return true
end

local function Live(box, index)
    if not box.Show then return false end
    if Edited(index) then return true end
    if #box.Lines == 0 or (State.Menu.Open and box.HideInMenu) then return false end
    return Fits(box.When)
end

local function ActiveLive()
    local active = Overlays.Active
    if not active.Show then return false end
    if Edited(ACTIVE) then return true end
    if ActiveList.Count() == 0 or (State.Menu.Open and active.HideInMenu) then return false end
    return Fits(active.When)
end

function Overlays.Initialize()
    Clean()
    HitMeter.Hook()
    ActiveList.Remember()
end

local function Wanted()
    if Overlays.Active.Show then return true end
    for index, box in ipairs(Overlays.Boxes) do
        if box.Show and (#box.Lines > 0 or Edited(index)) then return true end
    end
    return false
end

function Overlays.Update(player)
    local now = os.clock()
    if Wanted() then Situation(player, now) end

    local wanted = s_Wanted
    for key in pairs(wanted) do wanted[key] = nil end
    for index, box in ipairs(Overlays.Boxes) do
        if Live(box, index) then
            for _, key in ipairs(box.Lines) do wanted[key] = true end
        end
    end
    if Overlays.Active.Show or wanted.options or Edited(ACTIVE) then ActiveList.Refresh(Overlays.Active, now) end
    Readouts.Update(player, now, wanted)
end

function Overlays.Reset()
    s_Edit = {}
    s_Rows = {}
    s_NextSituation = 0
    s_Situation = { InVehicle = false, InCombat = false, Weapon = false }
    Readouts.Reset()
    ActiveList.Clear()
    Overlay.Reset()
end

function Overlays.Shutdown()
    Overlays.Reset()
end

local function Short(key)
    return L("misc.overlays.lines." .. key .. ".short")
end

local function BuildRows(box, index)
    local rows = {}
    local stacked = box.Flow ~= "SideBySide"
    for _, key in ipairs(box.Lines) do
        local value = Readouts.Value(key)
        local label = (value and value.Label) or Short(key)
        if stacked and value and value.Parts and #value.Parts > 0 then
            for part, text in ipairs(value.Parts) do
                table.insert(rows, { Label = part == 1 and label or "", Value = text, Tone = PART_TONE })
            end
        else
            table.insert(rows, { Label = label, Value = value and value.Text or "-", Tone = value and value.Tone or 0 })
        end
    end

    if #rows == 0 then
        table.insert(rows, { Label = L("misc.overlays.box" .. index .. ".label"), Value = L("misc.overlays.preview.hint"), Tone = 0 })
    end
    local most = Overlays.MAX_LINES
    if #rows > most then
        local hidden = #rows - most + 1
        for extra = #rows, most + 1, -1 do rows[extra] = nil end
        rows[most] = { Label = L("misc.overlays.preview.more"), Value = Format.Fill("misc.overlays.preview.dontfit", { count = hidden }), Tone = MORE_TONE }
    end
    return rows
end

local function BuildActive()
    local active = Overlays.Active
    local list = ActiveList.Rows()
    local most = math.min(active.Most, MOST_LINES)
    local rows = {}
    if active.Title then
        table.insert(rows, { Kind = "title", Key = "title", Text = L("misc.overlays.active.label"), Value = tostring(#list) })
    end
    if #list == 0 then
        table.insert(rows, { Kind = "empty", Key = "empty", Text = L("misc.overlays.active.empty") })
        return rows
    end

    local shown = math.min(#list, most)
    for index = 1, shown do
        local entry = list[index]
        table.insert(rows, { Kind = "item", Key = entry.Id, Text = entry.Name, Value = active.Values and entry.Value or nil })
    end
    if #list > shown then
        table.insert(rows, { Kind = "more", Key = "more", Text = Format.Fill("misc.overlays.active.more", { count = #list - shown }) })
    end
    return rows
end

local function Rows(id, build)
    local now = os.clock()
    local cached = s_Rows[id]
    if not cached or now >= cached.At or now < cached.At - ROWS_STEP then
        cached = { At = now + ROWS_STEP, Rows = build() }
        s_Rows[id] = cached
    end
    return cached.Rows
end

function Overlays.Draw()
    if Hud.Hidden() then
        Overlay.Hide()
        return
    end

    local entries = s_Entries
    for index, box in ipairs(Overlays.Boxes) do
        local live = Live(box, index)
        local build = s_Builders[index]
        if not build then
            build = function() return BuildRows(Overlays.Boxes[index], index) end
            s_Builders[index] = build
        end
        local entry = entries[index] or {}
        entry.Id, entry.Settings, entry.Live = index, box, live
        entry.Rows = live and Rows(index, build) or nil
        entries[index] = entry
    end
    local live = ActiveLive()
    local at = #Overlays.Boxes + 1
    local entry = entries[at] or { Id = ACTIVE, Active = true }
    entry.Settings, entry.Live = Overlays.Active, live
    entry.Rows = live and Rows(ACTIVE, BuildActive) or nil
    entries[at] = entry
    Overlay.Draw(entries)
end

function Overlays.HasLine(index, key)
    for _, line in ipairs(Overlays.Boxes[index].Lines) do
        if line == key then return true end
    end
    return false
end

function Overlays.SetLine(index, key, on)
    local lines = Overlays.Boxes[index].Lines
    for at, line in ipairs(lines) do
        if line == key then
            if not on then table.remove(lines, at) end
            return
        end
    end
    if on and Readouts.ByKey[key] then table.insert(lines, key) end
end

function Overlays.GroupCount(index, group)
    local count = 0
    for _, key in ipairs(Overlays.Boxes[index].Lines) do
        local line = Readouts.ByKey[key]
        if line and line.Group == group then count = count + 1 end
    end
    return count
end

local function Badge(id, count, key)
    local badge = s_Badges[id]
    if not badge or badge.Count ~= count or badge.Key ~= key then
        badge = { Count = count, Key = key, Text = tip(key, { count = count }) }
        s_Badges[id] = badge
    end
    return badge.Text
end

function Overlays.BoxBadge(index)
    local box = Overlays.Boxes[index]
    local count = #box.Lines
    if count == 0 then return L("misc.overlays.badge.empty") end
    if not box.Show then return L("misc.overlays.badge.off") end
    if count == 1 then return L("misc.overlays.badge.line") end
    return Badge("box" .. index, count, "misc.overlays.badge.lines")
end

function Overlays.GroupBadge(index, group)
    local count = Overlays.GroupCount(index, group)
    if count == 0 then return nil end
    return Badge(index .. "." .. group, count, "misc.overlays.badge.on")
end

function Overlays.ActiveBadge()
    return L(Overlays.Active.Show and "misc.overlays.badge.shown" or "misc.overlays.badge.off")
end

function Overlays.IsCustom(place)
    return Placement.Custom(place)
end

function Overlays.SetPlace(target, place)
    target.Place = place
    if not Placement.Custom(place) then target.X, target.Y = Grid(place) end
end

function Overlays.Fill(index, preset)
    local box = Overlays.Boxes[index]
    box.Lines = {}
    for _, key in ipairs(preset.Lines) do Overlays.SetLine(index, key, true) end
    if #preset.Lines == 0 then
        Notify.Info(tip("misc.overlays.notify.empty", { n = index }))
        return
    end
    box.Show = true
    Notify.Success(tip("misc.overlays.notify.filled", { n = index, name = "misc.overlays.ready." .. preset.Id .. ".label" }))
end

function Overlays.ResetBox(index)
    Apply(Overlays.Boxes[index], BoxDefaults(index))
    s_Rows[index] = nil
    Notify.Success(tip("misc.overlays.notify.reset", { n = index }))
end

function Overlays.ResetActive()
    Apply(Overlays.Active, ActiveDefaults())
    s_Rows[ACTIVE] = nil
    Notify.Success(L("misc.overlays.notify.activereset"))
end

return Overlays
