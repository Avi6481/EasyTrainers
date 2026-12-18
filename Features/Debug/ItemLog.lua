local Safe = require("Core/Safe")
local Player = require("Utils/Player")
local Describe = require("Features/Debug/Describe")

local ItemLog = {
    Enabled = false
}

local INTERVAL = 0.5
local MAX_LINES = 25

local s_Owner = nil
local s_Counts = nil
local s_Order = nil
local s_Total = nil
local s_Kinds = nil
local s_Dirty = false
local s_Next = 0

local function Hash(object)
    return object and Safe.Call(function() return object:GetEntityID().hash end)
end

local function Key(itemID)
    return tostring(itemID.id.hash) .. ":" .. tostring(itemID.id.length) .. ":" .. tostring(itemID.rngSeed)
end

local function Totals(system, player)
    local total = Safe.Call(function() return system:GetTotalItemQuantity(player) end)
    local kinds = Safe.Call(function() return system:GetNumItems(player) end)
    return total, kinds
end

local function Read(system, player)
    local ok, _, items = pcall(function() return system:GetItemList(player) end)
    if not ok or type(items) ~= "table" then return nil, nil end

    local counts, order = {}, {}
    for _, data in ipairs(items) do
        local id = Safe.Call(function() return data:GetID() end)
        if id then
            local key = Key(id)
            if not counts[key] then table.insert(order, key) end
            counts[key] = { Id = id, Count = Safe.Call(function() return data:GetQuantity() end) or 0 }
        end
    end
    return counts, order
end

local function Snapshot(system, player)
    s_Counts, s_Order = Read(system, player)
    s_Total, s_Kinds = Totals(system, player)
    s_Dirty = false
end

local function Write(player, itemID, change, left, written)
    if written > MAX_LINES then return end

    local line = "item " .. (change > 0 and "+" or "") .. change .. " " .. Describe.Item(player, itemID)
    if left > 0 and left ~= change then line = line .. ", you have " .. left end
    Describe.Write(line)
    if change > 0 then Describe.File("item details " .. Describe.Details(player, itemID)) end
end

local function Compare(player, oldCounts, oldOrder)
    local written = 0
    for _, key in ipairs(s_Order) do
        local entry = s_Counts[key]
        local old = oldCounts[key]
        local change = entry.Count - (old and old.Count or 0)
        if change ~= 0 then
            written = written + 1
            Write(player, entry.Id, change, entry.Count, written)
        end
    end
    for _, key in ipairs(oldOrder) do
        local old = oldCounts[key]
        if not s_Counts[key] and old.Count ~= 0 then
            written = written + 1
            Write(player, old.Id, -old.Count, 0, written)
        end
    end
    if written > MAX_LINES then Describe.Write("item and " .. (written - MAX_LINES) .. " more changes") end
end

local function Forget()
    s_Owner = nil
    s_Counts = nil
    s_Order = nil
    s_Total = nil
    s_Kinds = nil
    s_Dirty = false
    s_Next = 0
end

local function Watched(object)
    local hash = Hash(object)
    return hash ~= nil and hash == s_Owner
end

local function Part(request, what)
    if not ItemLog.Enabled or not Watched(request.owner) then return end

    local part = Describe.ItemName(request.partID)
    Describe.Write("item " .. part .. " " .. what .. " " .. Describe.ItemName(request.itemID))
    s_Dirty = true
end

function ItemLog.Initialize()
    Observe("EquipmentSystemPlayerData", "OnPartInstallRequest", function(_, request)
        pcall(Part, request, "fitted to")
    end)
    Observe("EquipmentSystemPlayerData", "OnPartUninstallRequest", function(_, request)
        pcall(Part, request, "taken off")
    end)
end

function ItemLog.Update()
    if not ItemLog.Enabled then
        if s_Owner then Forget() end
        return
    end

    local now = os.clock()
    if now < s_Next then return end

    local player = Player.Main()
    local system = Game.GetTransactionSystem()
    if not player or not system then return end

    s_Next = now + INTERVAL
    local hash = Hash(player)
    if hash ~= s_Owner or not s_Counts then
        s_Owner = hash
        Snapshot(system, player)
        return
    end

    local total, kinds = Totals(system, player)
    if not s_Dirty and total == s_Total and kinds == s_Kinds then return end

    local oldCounts, oldOrder = s_Counts, s_Order
    Snapshot(system, player)
    if s_Counts then
        Compare(player, oldCounts, oldOrder)
    else
        s_Counts, s_Order, s_Total = oldCounts, oldOrder, nil
    end
end

function ItemLog.Reset()
    Forget()
end

function ItemLog.Shutdown()
    Forget()
end

return ItemLog
