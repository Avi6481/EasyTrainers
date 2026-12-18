local Ref = require("Core/Ref")
local Submenu = require("Navigation/Submenu")
local Widgets = require("Widgets/Widgets")
local Rows = require("View/Rows")
local Doc = require("View/Doc")
local Text = require("Utils/Text")
local Items = require("Features/Items/Items")

local OwnedView = {}

local Owned = Items.Owned
local MINE = Owned.MINE
local BOX = Owned.BOX

local Row = Doc.Rows("items.owned.info.")

local SIDES = {
    [MINE] = { Key = "items.mine.", Settings = Owned.Mine, Jobs = Owned.JOBS, Note = "items.owned.note.mine" },
    [BOX] = { Key = "items.stash.", Settings = Owned.Box, Jobs = Owned.BOX_JOBS, Note = "items.owned.note.stash" }
}

local s_Choices = {}
local s_Links = { [MINE] = {}, [BOX] = {} }
local s_Headings = {}
local s_HideRef = Ref.Field(Owned.Mine, "HideEquipped")

for _, side in pairs(SIDES) do
    side.ActionRef = Ref.Field(side.Settings, "Action")
    side.AmountRef = Ref.Field(side.Settings, "Amount")
    side.TierRef = Ref.Field(side.Settings, "Tier")
    side.SortRef = Ref.Field(side.Settings, "Sort")
end

local function Choices(name, list, prefix)
    local items = s_Choices[name]
    if items then return items end

    items = Rows.Choices(list, prefix, { Lower = true })
    s_Choices[name] = items
    return items
end

local function Note(why)
    Widgets.ValueRow(L("items.owned.unavailable"), "")
    Widgets.Tip(L(why))
end

local function Heading(count)
    local text = s_Headings[count]
    if text then return text end

    text = Text.Plural("items.owned.count", count)
    s_Headings[count] = text
    return text
end

local function Info(entry)
    local details = entry.Details
    if entry.Doc and entry.DocDetails == details then return entry.Doc end

    local eyebrow = entry.Iconic and L("items.owned.marks.iconic") or Owned.TierName(entry.Tier)
    if eyebrow == "" then eyebrow = L("items.owned.info.item") end

    local doc = Doc.New(eyebrow, entry.Title)
    if details then Row(doc, "type", details.Type) end
    if entry.Tier >= 0 then Row(doc, "tier", Owned.TierName(entry.Tier)) end
    for _, number in ipairs(Owned.Numbers(entry)) do Row(doc, number.Key, number.Value) end
    if entry.Worn then Row(doc, "equipped", entry.Group == "weapons" and Owned.SlotName(entry.Slot) or L("items.owned.info.yes"), "Strong") end
    if entry.Story then Row(doc, "quest", L("items.owned.info.yes"), "Strong") end
    if entry.Loved then Row(doc, "favourite", L("items.owned.info.yes")) end
    if details and details.Description ~= "" then Doc.Text(doc, details.Description, "Soft") end
    Doc.Text(doc, entry.Info.Record, "Dim")

    entry.Doc = doc
    entry.DocDetails = details
    return doc
end

local function BulkTip(index, job)
    if job == "TakeOut" then return "items.owned.all.takeout.tip" end
    if job ~= "Stash" and Owned.IconicShown(index) then return "items.owned.all.iconic" end
    return "items.owned.all." .. job:lower() .. ".tip"
end

local function Top(index, list)
    local job = Owned.Job(index)
    if job == "Details" then return Rows.Empty(SIDES[index].Note) end
    if job == "Use" then return Rows.Empty("items.owned.note.use") end

    if Widgets.HoldButton(L("items.owned.all." .. job:lower() .. ".label")) then
        Items.Run(function(player) Owned.All(player, index, list) end)
    end
    Widgets.Tip(L(BulkTip(index, job)))
end

local function ItemRow(index, entry, rowTip)
    if Widgets.ValueRow(entry.Title, entry.Badge or "", true) then
        Items.Run(function(player) Owned.Press(player, index, entry) end)
    end
    Widgets.Tip(rowTip)
    if Widgets.Selected() then Owned.Focus(index, entry) end
    Widgets.Info(Info, entry)
end

local function Watch(index)
    Items.Watch()
    Owned.Watch(index)
end

local function ListView(index, group)
    Watch(index)
    if not Owned.Ready(index) then return Rows.Empty("items.owned.loading") end

    local why = Owned.Why(index)
    if why then return Note(why) end

    local list = Owned.List(index, group)
    if #list == 0 then return Rows.Empty("items.owned.empty") end

    Top(index, list)
    Widgets.Break(Heading(#list))
    local rowTip = L("items.owned.rowtips." .. Owned.Job(index):lower())
    for _, entry in ipairs(list) do ItemRow(index, entry, rowTip) end
end

local function Link(index, group)
    local link = s_Links[index][group]
    if link then return link end

    local key = "items.owned.groups." .. Owned.GroupKey(group)
    link = { Label = key .. ".label", Tip = key .. ".tip" }
    link.Menu = Submenu.Create(link.Label, function() ListView(index, group) end)
    s_Links[index][group] = link
    return link
end

local function Controls(index)
    local side = SIDES[index]
    Rows.Dropdown(side.Key .. "action", side.ActionRef, Choices(side.Key, side.Jobs, side.Key .. "jobs."))
    Rows.Dropdown("items.owned.amount", side.AmountRef, Choices("amount", Owned.AMOUNTS, "items.owned.amounts."))
    Rows.Dropdown("items.owned.tier", side.TierRef, Choices("tier", Owned.TIERS, "items.owned.tierfilter."))
    Rows.Dropdown("items.owned.sort", side.SortRef, Choices("sort", Owned.SORTS, "items.owned.sorts."))
end

local function Categories(index)
    Widgets.Break(L("items.owned.categories"))
    local counted = Owned.Ready(index) and not Owned.Why(index)
    for group = 1, #Owned.GROUPS do
        local link = Link(index, group)
        Widgets.SubmenuButton(L(link.Label), link.Menu, counted and Text.Count(Owned.Count(index, group)) or nil)
        Widgets.Tip(L(link.Tip))
    end
end

local function MineView()
    Watch(MINE)
    Controls(MINE)
    Rows.Toggle("items.mine.hide", s_HideRef)
    Categories(MINE)
end

OwnedView.MineMenu = Submenu.Create("items.mine.title", MineView)

local function PutIn(why)
    if why then
        Widgets.ValueRow(L("items.stash.putin.label"), "")
        Widgets.Tip(L(why))
        return
    end
    if Rows.Link("items.stash.putin", OwnedView.MineMenu) then Owned.PutIn() end
end

local function StashView()
    Watch(BOX)
    local why = Owned.Ready(BOX) and Owned.Why(BOX) or nil
    if why then Note(why) end

    Controls(BOX)
    PutIn(why)
    Categories(BOX)
end

OwnedView.StashMenu = Submenu.Create("items.stash.title", StashView)

return OwnedView
