local Safe = require("Core/Safe")
local Player = require("Utils/Player")
local Vehicle = require("Utils/Vehicle")

local StashBox = {}

local SCAN_GAP = 5
local SEEN_LIMIT = 8

local s_Box = nil
local s_Seen = {}
local s_Fixed = {}
local s_Restat = {}
local s_NextScan = 0
local s_NoTrunk = nil

local function NoTrunk()
    s_NoTrunk = s_NoTrunk or CName.new("NoTrunk")
    return s_NoTrunk
end

local function IsStash(thing)
    return Safe.Call(function() return thing:IsPlayerStash() end) == true
end

local function Attached(thing)
    return Safe.Call(function() return thing:IsAttached() end) == true
end

local function Car(thing)
    if not Vehicle.IsWheeled(thing) then return false end
    return Safe.Call(function()
        return thing:IsPlayerVehicle() and not thing:IsCrowdVehicle() and not thing:MatchVisualTag(NoTrunk())
    end) == true
end

local function Opens(thing)
    if not thing or not Attached(thing) then return false end
    return IsStash(thing) or Car(thing)
end

local function Hash(thing)
    return Safe.Call(function() return thing:GetEntityID().hash end)
end

local function Lookup(id)
    if not id then return nil end
    local thing = Safe.Call(function() return Game.FindEntityByID(id) end)
    if Opens(thing) then return thing end
    return nil
end

local function Remember(thing)
    local id = Safe.Call(function() return thing:GetEntityID() end)
    local hash = id and Safe.Call(function() return id.hash end)
    if not hash then return end

    for index, seen in ipairs(s_Seen) do
        if seen.Hash == hash then
            table.remove(s_Seen, index)
            break
        end
    end
    table.insert(s_Seen, { Id = id, Hash = hash })
    if #s_Seen > SEEN_LIMIT then table.remove(s_Seen, 1) end
end

local function Seen()
    for index = #s_Seen, 1, -1 do
        local box = Lookup(s_Seen[index].Id)
        if box then return box end
    end
    return nil
end

local function Scan()
    local list = Safe.Call(function() return Game.GetEntityList() end)
    if type(list) ~= "table" then return nil end

    local car = nil
    for _, thing in ipairs(list) do
        if IsStash(thing) and Attached(thing) then return thing end
        if not car and Car(thing) and Attached(thing) then car = thing end
    end
    return car
end

local function Adopt(box)
    s_Box = Safe.Call(function() return box:GetEntityID() end)
    local hash = Hash(box)
    if not hash or s_Fixed[hash] then return end

    s_Fixed[hash] = true
    s_Restat = {}
    Safe.Call(function() Stash.ProcessStashRetroFixes(box) end)
end

function StashBox.Initialize()
    Observe("Stash", "OnTakeControl", function(self) Safe.Try("Stash seen", Remember, self) end)
end

function StashBox.Find(player, scan)
    if not player then return nil end

    local box = Lookup(s_Box) or Seen()
    if not box then
        local seat = Player.Vehicle(player)
        if Opens(seat) then box = seat end
    end
    local now = os.clock()
    if not box and scan and now >= s_NextScan then
        s_NextScan = now + SCAN_GAP
        box = Scan()
    end
    if not box then
        s_Box = nil
        return nil
    end

    Adopt(box)
    return box
end

function StashBox.Restat(player, data, key)
    if not data or s_Restat[key] then return end
    s_Restat[key] = true
    Safe.Call(function() data:ReinitializePlayerStats(player:GetGame(), player:GetEntityID()) end)
end

function StashBox.Move(source, target, itemID, amount)
    local system = Game.GetTransactionSystem()
    if not system or not source or not target or not itemID then return 0 end

    local before = Safe.Call(function() return system:GetItemQuantity(source, itemID) end) or 0
    local there = Safe.Call(function() return system:GetTotalItemQuantity(target) end) or 0
    local moved = Safe.Call(function() return system:TransferItem(source, target, itemID, amount) end) == true
    local gone = before - (Safe.Call(function() return system:GetItemQuantity(source, itemID) end) or before)
    if moved and gone <= 0 then return amount end
    if not moved and gone > 0 and (Safe.Call(function() return system:GetTotalItemQuantity(target) end) or 0) <= there then
        Safe.Call(function() return system:GiveItem(source, itemID, gone) end)
        return 0
    end
    return math.max(0, gone)
end

function StashBox.Reset()
    s_Box = nil
    s_Fixed = {}
    s_Restat = {}
    s_NextScan = 0
end

return StashBox
