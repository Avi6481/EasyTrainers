local Logger = require("Core/Logger")
local Safe = require("Core/Safe")
local Player = require("Utils/Player")
local World = require("Utils/World")

local Items = {}

local DROP_BAG = "playerDropBag"
local DROP_DISTANCE = 1.2
local STORY_PISTOL = "Items.Preset_V_Unity_Cutscene"
local HOTKEY_TYPES = { Gad_Grenade = true, Con_Inhaler = true, Con_Injector = true }
local USED_AT_ONCE_TYPES = { Con_Skillbook = true, Gen_Readable = true, Gen_MoneyShard = true }
local USED_AT_ONCE_TAGS = { "Recipe", "PermanentFood" }

local s_Names = {}

local function Name(text)
    local name = s_Names[text]
    if not name then
        name = CName.new(text)
        s_Names[text] = name
    end
    return name
end

local function Tagged(data, tag)
    return Safe.Call(function() return data:HasTag(Name(tag)) end)
end

local function TypeName(data)
    return Safe.Call(function() return data:GetItemType().value end)
end

local function Transactions()
    return Game.GetTransactionSystem()
end

function Items.Record(data)
    local id = data and Safe.Call(function() return data:GetID() end)
    return id and Safe.Call(function() return TDBID.ToStringDEBUG(id.id) end)
end

function Items.IsQuest(data)
    if not data then return true end
    return Tagged(data, "Quest") ~= false or Tagged(data, "UnequipBlocked") ~= false
end

function Items.IsIconic(data)
    if not data then return false end
    if Tagged(data, "IconicWeapon") then return true end
    local iconic = Safe.Call(function() return data:GetStatValueByType(gamedataStatType.IsItemIconic) end)
    return type(iconic) == "number" and iconic > 0
end

function Items.IsKeycard(data)
    return data ~= nil and TypeName(data) == "Gen_Keycard"
end

function Items.InUse(player, data)
    if not player or not data then return true end
    local used = Safe.Call(function()
        local gear = EquipmentSystem.GetData(player)
        local id = data:GetID()
        if HOTKEY_TYPES[TypeName(data) or ""] then return gear:IsItemInHotkey(id) end
        return gear:IsEquipped(id)
    end)
    return used ~= false
end

-- v's hidden story pistol has no quest tag, the game falls back to it in forced car shootouts so it can never go
function Items.Keeps(player, data)
    if not data then return true end
    if Items.IsQuest(data) or Tagged(data, "base_fists") ~= false or Items.Record(data) == STORY_PISTOL then return true end
    return Tagged(data, "Cyberware") ~= false and Items.InUse(player, data)
end

function Items.DropRefusal(player, data)
    if Player.InVehicle(player) then return "notify.items.drop.vehicle" end
    if Items.IsQuest(data) then return "notify.items.drop.quest" end
    if Items.InUse(player, data) then return "notify.items.drop.equipped" end
    -- the game won't drop iconics at all, skipping its check is on purpose so drop mine and my weapons drop still work
    if Items.IsIconic(data) then return nil end
    if Safe.Call(function() return RPGManager.CanItemBeDropped(player, data) end) ~= true then return "notify.items.drop.blocked" end
    return nil
end

-- these get used the second they hit the inventory, so give then drop would just use them up
function Items.UsedAtOnce(recordName)
    local record = recordName and TweakDB:GetRecord(recordName)
    if not record then return false end

    local kind = Safe.Call(function() return record:ItemType():Type().value end)
    if USED_AT_ONCE_TYPES[kind or ""] then return true end
    for _, tag in ipairs(USED_AT_ONCE_TAGS) do
        if Safe.Call(function() return record:TagsContains(Name(tag)) end) then return true end
    end
    return false
end

-- dropping a gun by script loses its chimera mods unless this runs first
function Items.ReturnMods(player, data)
    if not player or not data then return end
    local ok, err = pcall(function() RPGManager.ReturnRetrievableWeaponMods(data, player) end)
    if not ok then Logger.Log("Items: couldn't return weapon mods (" .. tostring(err) .. ")") end
end

local function DropSpot(player)
    local spot = World.Spot(player, DROP_DISTANCE, 0)
    if not spot then return nil end
    return Vector4.new(spot.x, spot.y, spot.z, 1)
end

local function SingleDrop(itemID)
    return Safe.Call(function()
        if not RPGManager.IsItemWeapon(itemID) then return false end
        local record = TweakDB:GetRecord(itemID.id)
        if not record or record:IsSingleInstance() then return false end
        local entity = Game.NameToString(record:EntityName())
        return entity ~= nil and entity ~= "" and entity ~= "None"
    end) == true
end

function Items.Drop(player, itemID, count)
    local system = Transactions()
    if not player or not system or not itemID then return 0 end
    if Player.InVehicle(player) then return 0, "notify.items.drop.vehicle" end

    local before = Safe.Call(function() return system:GetItemQuantity(player, itemID) end) or 0
    local take = math.min(before, count or 1)
    local spot = DropSpot(player)
    if take <= 0 or not spot then return 0 end

    Items.ReturnMods(player, Safe.Call(function() return system:GetItemData(player, itemID) end))
    local ok, err = pcall(function()
        local loot = Game.GetLootManager()
        local facing = player:GetWorldOrientation()
        if SingleDrop(itemID) then
            loot:SpawnItemDrop(player, itemID, spot, facing)
        else
            loot:SpawnItemDropOfManyItems(player, { DropInstruction.Create(itemID, take) }, Name(DROP_BAG), spot, facing)
        end
    end)
    if not ok then Logger.Log("Items: drop failed (" .. tostring(err) .. ")") end

    local after = Safe.Call(function() return system:GetItemQuantity(player, itemID) end) or before
    return before - after
end

function Items.DropMany(player, picks)
    local system = Transactions()
    if not player or not system or not picks or #picks == 0 then return 0 end
    if Player.InVehicle(player) then return 0, "notify.items.drop.vehicle" end
    if #picks == 1 then return Items.Drop(player, picks[1].Id, picks[1].Count) end

    local spot = DropSpot(player)
    if not spot then return 0 end

    local list, total = {}, 0
    for _, pick in ipairs(picks) do
        Items.ReturnMods(player, Safe.Call(function() return system:GetItemData(player, pick.Id) end))
        table.insert(list, DropInstruction.Create(pick.Id, pick.Count))
        total = total + (Safe.Call(function() return system:GetItemQuantity(player, pick.Id) end) or 0)
    end

    local ok, err = pcall(function()
        Game.GetLootManager():SpawnItemDropOfManyItems(player, list, Name(DROP_BAG), spot, player:GetWorldOrientation())
    end)
    if not ok then Logger.Log("Items: drop failed (" .. tostring(err) .. ")") end

    for _, pick in ipairs(picks) do
        total = total - (Safe.Call(function() return system:GetItemQuantity(player, pick.Id) end) or 0)
    end
    return total
end

function Items.DropMoney(player, amount)
    local money = Safe.Call(function() return MarketSystem.Money() end)
    if not money or not amount or amount <= 0 then return 0 end
    return Items.DropMany(player, { { Id = money, Count = amount } })
end

function Items.GiveCopy(player, recordName)
    local system = Transactions()
    if not player or not system or not recordName then return nil end

    local copy = Safe.Call(function() return ItemID.FromTDBID(TweakDBID.new(recordName)) end)
    if not copy then return nil end
    if Safe.Call(function() return system:GiveItem(player, copy, 1) end) ~= true then return nil end
    return copy
end

-- the game only gives this pistol at the start, saves that lost it to the old remove all never get it back otherwise
function Items.GiveBackPistol(player)
    local system = Transactions()
    if not player or not system then return false end

    local have = Safe.Call(function() return system:GetItemQuantity(player, ItemID.CreateQuery(TweakDBID.new(STORY_PISTOL))) end)
    if have == nil or have > 0 then return false end
    return Items.GiveCopy(player, STORY_PISTOL) ~= nil
end

return Items
