local Safe = require("Core/Safe")
local Inventory = require("Utils/Inventory")
local Items = require("Utils/Items")
local Math = require("Utils/Math")
local Notify = require("Utils/Notify")
local Player = require("Utils/Player")
local Catalog = require("Features/Items/Catalog")

local ItemBrowserState = {
    Action = "Add",
    Quantity = 1,
    Ready = false,
    Changes = 0,
    OwnedVersion = 0,
    Kinds = 0,
    Copies = 0,
    Recent = {}
}

ItemBrowserState.ACTIONS = { "Add", "Remove", "RemoveAll", "Drop", "DropMine" }
ItemBrowserState.MAX_QUANTITY = 999

local RECENT_LIMIT = 20
local PROTECTED_MONEY = "Items.money"
local OWNED_REFRESH = 1
local EVERY = math.huge
local MAX_FRESH_COPIES = 20
local TAKING = { Remove = true, RemoveAll = true, DropMine = true }
local DROPPING = { Drop = true, DropMine = true }

local s_Owned = {}
local s_Shown = {}
local s_Summary = { Action = nil, Count = nil, Text = "" }
local s_OwnedItems = {}
local s_OwnedCatalog = nil
local s_NextOwned = 0
local s_Focus = nil

local Try = Safe.Tracker()

local function Quantity()
    return Math.Quantity(ItemBrowserState.Quantity, ItemBrowserState.MAX_QUANTITY)
end

local function Remember(item)
    item = Catalog.ByRecord[item.Id] or item
    local recent = ItemBrowserState.Recent
    for index, entry in ipairs(recent) do
        if entry.Id == item.Id then
            table.remove(recent, index)
            break
        end
    end
    table.insert(recent, 1, item)
    if #recent > RECENT_LIMIT then table.remove(recent) end
end

function ItemBrowserState.Removing()
    return ItemBrowserState.Action ~= "Add"
end

function ItemBrowserState.Taking()
    return TAKING[ItemBrowserState.Action] == true
end

function ItemBrowserState.Dropping()
    return DROPPING[ItemBrowserState.Action] == true
end

local function SummaryText(action, count)
    if action == "RemoveAll" then return "-ALL" end
    if action == "Drop" then return tip("items.summary.drop", { count = count }) end
    if action == "DropMine" then return tip("items.summary.dropmine", { count = count }) end
    return (action == "Add" and "+" or "-") .. tostring(count)
end

function ItemBrowserState.Summary()
    local action, count = ItemBrowserState.Action, Quantity()
    if s_Summary.Action ~= action or s_Summary.Count ~= count then
        s_Summary.Action = action
        s_Summary.Count = count
        s_Summary.Text = SummaryText(action, count)
    end
    return s_Summary.Text
end

function ItemBrowserState.Count(item)
    if not item then return 0 end
    return s_Owned[item.Id] or 0
end

function ItemBrowserState.Focus(item)
    s_Focus = item
end

function ItemBrowserState.OwnedItems()
    return s_OwnedItems
end

local function OwnedList()
    local list = {}
    for record in pairs(s_Owned) do
        if s_Shown[record] then table.insert(list, Catalog.Lookup(record)) end
    end
    return list
end

local function Owned(player)
    local owned, shown = Inventory.Counts(player)
    local kinds, copies, changed = 0, 0, not ItemBrowserState.Ready
    for record, quantity in pairs(owned) do
        kinds = kinds + 1
        copies = copies + quantity
        if s_Owned[record] ~= quantity then changed = true end
    end
    for record in pairs(s_Owned) do
        if not owned[record] then changed = true end
    end

    s_Owned = owned
    s_Shown = shown
    ItemBrowserState.Kinds = kinds
    ItemBrowserState.Copies = copies
    ItemBrowserState.Ready = true

    local rebuild = Catalog.Loaded and (changed or s_OwnedCatalog ~= Catalog.Version)
    if rebuild then
        s_OwnedItems = OwnedList()
        s_OwnedCatalog = Catalog.Version
    end
    if changed or rebuild then ItemBrowserState.OwnedVersion = ItemBrowserState.OwnedVersion + 1 end
end

local function Sync(player, now)
    s_NextOwned = now + OWNED_REFRESH
    Try("Item inventory", Owned, player)
end

function ItemBrowserState.Refresh(player)
    if not player then return end
    Sync(player, os.clock())
end

function ItemBrowserState.Update(player, now)
    now = now or os.clock()
    if not player then return end

    if s_Focus and not s_Focus.Resolved then Try("Item details", Catalog.Resolve, s_Focus) end
    if now >= s_NextOwned then Sync(player, now) end
end

local function Removed(item, removed, kept)
    if removed > 0 then
        Notify.Success(tip("notify.items.removed", { name = item.Name, count = removed }))
    elseif kept > 0 then
        Notify.Warning(tip("notify.items.kept", { name = item.Name }))
    else
        Notify.Info(tip("notify.items.notowned", { name = item.Name }))
    end
end

local function Refused(item, why)
    Notify.Warning(tip("notify.items.refused", { name = item.Name, reason = why }))
end

local function Dropped(item, dropped, why)
    if dropped > 0 then
        Notify.Success(tip("notify.items.dropped", { name = item.Name, count = dropped }))
    else
        Refused(item, why or "notify.items.why.nodrop")
    end
end

local function DropMine(player, item, count)
    if Player.InVehicle(player) then return 0, "notify.items.drop.vehicle" end

    local picks, left, why = {}, count, "notify.items.why.notowned"
    for _, data in ipairs(Inventory.List(player)) do
        if left <= 0 then break end
        if Items.Record(data) == item.Id then
            local refusal = Items.DropRefusal(player, data)
            if refusal then
                why = refusal
            else
                local take = math.min(left, Safe.Call(function() return data:GetQuantity() end) or 1)
                table.insert(picks, { Id = data:GetID(), Count = take })
                left = left - take
            end
        end
    end
    if #picks == 0 then return 0, why end

    local dropped, failed = Items.DropMany(player, picks)
    return dropped, failed or "notify.items.why.nodrop"
end

-- giveitem says true even when the stack is full, so count what really came in
local function GiveStack(player, system, item, count)
    local stack = Safe.Call(function() return ItemID.FromTDBID(TweakDBID.new(item.Id)) end)
    if not stack then return {}, "notify.items.why.nodrop" end

    local had = Safe.Call(function() return system:GetItemQuantity(player, stack) end) or 0
    Safe.Call(function() return system:GiveItem(player, stack, count) end)
    local added = (Safe.Call(function() return system:GetItemQuantity(player, stack) end) or had) - had
    if added <= 0 then return {}, "notify.items.why.full" end
    return { { Id = stack, Count = added } }, nil
end

local function DropFresh(player, item, count)
    local system = Game.GetTransactionSystem()
    local record = TweakDB:GetRecord(item.Id)
    if not system or not record then return 0, "notify.items.why.nodrop" end
    if Player.InVehicle(player) then return 0, "notify.items.drop.vehicle" end
    if Items.UsedAtOnce(item.Id) then return 0, "notify.items.drop.usedatonce" end

    local picks, why = {}, nil
    if Safe.Call(function() return record:IsSingleInstance() end) == true then
        picks, why = GiveStack(player, system, item, count)
    else
        for _ = 1, math.min(count, MAX_FRESH_COPIES) do
            local copy = Items.GiveCopy(player, item.Id)
            if not copy then break end
            table.insert(picks, { Id = copy, Count = 1 })
        end
    end
    if #picks == 0 then return 0, why or "notify.items.why.nodrop" end

    local dropped, failed = Items.DropMany(player, picks)
    return dropped, failed or "notify.items.why.nodrop"
end

function ItemBrowserState.Apply(player, item)
    if not item or not item.Id then return end

    local action = ItemBrowserState.Action
    if item.Story and action ~= "Add" then
        Refused(item, "notify.items.why.quest")
        return
    end

    if action == "Add" then
        local count = Quantity()
        if Inventory.Give(item.Id, count) then
            Notify.Success(tip("notify.items.added", { name = item.Name, count = count }))
        else
            Notify.Error(tip("notify.items.addfailed", { name = item.Name }))
        end
    elseif action == "Drop" then
        Dropped(item, DropFresh(player, item, Quantity()))
    elseif action == "DropMine" then
        Dropped(item, DropMine(player, item, Quantity()))
    else
        Removed(item, Inventory.RemoveLoose(player, item.Id, action == "RemoveAll" and EVERY or Quantity(), false))
    end

    Remember(item)
    ItemBrowserState.Refresh(player)
end

local function Protected(item)
    return item.Story or item.Category == "quest" or item.Id == PROTECTED_MONEY
end

function ItemBrowserState.ApplyAll(player, items)
    if not items or #items == 0 then
        Notify.Info(L("notify.items.nothingshown"))
        return
    end
    if ItemBrowserState.Dropping() then return end

    local removing = ItemBrowserState.Removing()
    local count = ItemBrowserState.Action == "RemoveAll" and EVERY or Quantity()
    local applied = {}
    local done, failed = 0, 0
    if removing then
        local counts = {}
        for _, item in ipairs(items) do
            if not Protected(item) then
                counts[item.Id] = count
                if (s_Owned[item.Id] or 0) > 0 then table.insert(applied, item) end
            end
        end
        done = Inventory.RemoveLooseMany(player, counts, true)
    else
        for _, item in ipairs(items) do
            if Inventory.Give(item.Id, count) then
                done = done + count
                table.insert(applied, item)
            else
                failed = failed + 1
            end
        end
    end

    for index = math.min(#applied, RECENT_LIMIT), 1, -1 do Remember(applied[index]) end
    ItemBrowserState.Refresh(player)
    ItemBrowserState.Changes = ItemBrowserState.Changes + 1
    Notify.Bulk("notify.items.", removing, done, failed)
end

function ItemBrowserState.Reset()
    ItemBrowserState.Action = "Add"
    s_Owned = {}
    s_Shown = {}
    s_OwnedItems = {}
    s_OwnedCatalog = nil
    s_NextOwned = 0
    s_Focus = nil
    ItemBrowserState.Ready = false
    ItemBrowserState.Kinds = 0
    ItemBrowserState.Copies = 0
    ItemBrowserState.OwnedVersion = ItemBrowserState.OwnedVersion + 1
    ItemBrowserState.Changes = ItemBrowserState.Changes + 1
end

return ItemBrowserState
