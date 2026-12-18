local Logger = require("Core/Logger")
local Safe = require("Core/Safe")
local Items = require("Utils/Items")
local Math = require("Utils/Math")

local Inventory = {}

local MONEY = "Items.money"
local MAX_TIER = 10
local HIDDEN_TAGS = { "SoftwareShsard", "TppHead", "HideInUI", "Currency", "Ammo", "base_fists", "DummyPart", "Recipe", "Cosmetic", "MoneyShard" }
local NO_STASH_TAGS = { "HideInBackpackUI", "Grenade", "Inhaler", "Injector" }
local QUALITY_VALUE = { Common = 0, Uncommon = 1, Rare = 2, Epic = 3, Legendary = 4 }

local HIDE_TIER = {
    Clo_Face = true, Clo_Feet = true, Clo_Head = true, Clo_InnerChest = true, Clo_Legs = true, Clo_OuterChest = true, Clo_Outfit = true,
    Con_Ammo = true, Con_Edible = true, Gen_Keycard = true, Gen_Misc = true, Gen_Tarot = true, Gen_Jewellery = true, Gen_Junk = true, Gen_Readable = true
}

local s_Names = {}
local s_Tags = {}
local s_AnyOfTags = true

local function Name(text)
    local name = s_Names[text]
    if not name then
        name = CName.new(text)
        s_Names[text] = name
    end
    return name
end

local function Tags(list)
    local names = s_Tags[list]
    if not names then
        names = {}
        for index, tag in ipairs(list) do names[index] = Name(tag) end
        s_Tags[list] = names
    end
    return names
end

local function HasAny(data, list)
    if s_AnyOfTags then
        local ok, found = pcall(function() return data:HasAnyOfTags(Tags(list)) end)
        if ok then return found == true end
        s_AnyOfTags = false
    end

    for _, tag in ipairs(Tags(list)) do
        if Safe.Call(function() return data:HasTag(tag) end) then return true end
    end
    return false
end

local function List(player, system)
    local ok, found, items = pcall(function() return system:GetItemList(player) end)
    if ok and found and type(items) == "table" then return items end
    return {}
end

function Inventory.Give(record, count)
    if not record or record == "" then return false end

    local ok, err = pcall(Game.AddToInventory, record, count or 1)
    if not ok then Logger.Log("Inventory: couldn't give " .. record .. " (" .. tostring(err) .. ")") end
    return ok
end

function Inventory.GiveMoney(amount)
    if not amount or amount <= 0 then return false end
    return Inventory.Give(MONEY, amount)
end

function Inventory.List(owner)
    local system = Game.GetTransactionSystem()
    if not owner or not system then return {} end
    return List(owner, system)
end

function Inventory.Counts(player)
    local system = Game.GetTransactionSystem()
    local counts, shown = {}, {}
    if not player or not system then return counts, shown end

    for _, data in ipairs(List(player, system)) do
        local id = data:GetID()
        local record = TDBID.ToStringDEBUG(id.id)
        counts[record] = (counts[record] or 0) + (data:GetQuantity() or 1)
        if not shown[record] and not Inventory.Hidden(data) then shown[record] = true end
    end
    return counts, shown
end

function Inventory.Find(player, record)
    local system = Game.GetTransactionSystem()
    if not player or not system then return nil end

    for _, data in ipairs(List(player, system)) do
        if TDBID.ToStringDEBUG(data:GetID().id) == record then return data end
    end
    return nil
end

function Inventory.Remove(player, record, count)
    local system = Game.GetTransactionSystem()
    if not player or not system or not record then return 0 end

    local removed = 0
    count = count or 1
    for _, data in ipairs(List(player, system)) do
        if removed >= count then break end
        local id = data:GetID()
        if TDBID.ToStringDEBUG(id.id) == record then
            local take = math.min(count - removed, data:GetQuantity() or 1)
            local ok = pcall(function() system:RemoveItem(player, id, take) end)
            if ok then removed = removed + take end
        end
    end
    return removed
end

function Inventory.Memory()
    local container = Game.GetScriptableSystemsContainer()
    return container and Safe.Call(function() return container:Get("UIScriptableSystem") end) or nil
end

function Inventory.Favourite(memory, id)
    if not memory or not id then return false end
    return Safe.Call(function() return memory:IsItemPlayerFavourite(id) end) == true
end

local function Loose(player, data, strict, memory)
    if Items.Keeps(player, data) or Items.InUse(player, data) then return false end
    if not strict then return true end
    if Items.IsKeycard(data) or Items.IsIconic(data) then return false end
    return not Inventory.Favourite(memory, data:GetID())
end

local function Take(player, system, data, take)
    Items.ReturnMods(player, data)
    local id = data:GetID()
    return Safe.Call(function() return system:RemoveItem(player, id, take) end) == true
end

function Inventory.RemoveLoose(player, record, count, strict)
    local system = Game.GetTransactionSystem()
    if not player or not system or not record then return 0, 0 end

    local memory = strict and Inventory.Memory() or nil
    local removed, kept = 0, 0
    count = count or 1
    for _, data in ipairs(List(player, system)) do
        if removed >= count then break end
        if TDBID.ToStringDEBUG(data:GetID().id) == record then
            if Loose(player, data, strict, memory) then
                local take = math.min(count - removed, data:GetQuantity() or 1)
                if Take(player, system, data, take) then removed = removed + take end
            else
                kept = kept + 1
            end
        end
    end
    return removed, kept
end

function Inventory.RemoveLooseMany(player, counts, strict)
    local system = Game.GetTransactionSystem()
    if not player or not system or not counts then return 0, 0 end

    local memory = strict and Inventory.Memory() or nil
    local removed, kept = 0, 0
    local taken = {}
    for _, data in ipairs(List(player, system)) do
        local record = TDBID.ToStringDEBUG(data:GetID().id)
        local left = (counts[record] or 0) - (taken[record] or 0)
        if left > 0 then
            if Loose(player, data, strict, memory) then
                local take = math.min(left, data:GetQuantity() or 1)
                if Take(player, system, data, take) then
                    taken[record] = (taken[record] or 0) + take
                    removed = removed + take
                end
            else
                kept = kept + 1
            end
        end
    end
    return removed, kept
end

function Inventory.HiddenTags(data)
    return not data or HasAny(data, HIDDEN_TAGS)
end

function Inventory.Preview(id)
    return id ~= nil and Safe.Call(function() return ItemID.HasFlag(id, gameEItemIDFlag.Preview) end) == true
end

function Inventory.Hidden(data)
    if Inventory.HiddenTags(data) then return true end
    return Inventory.Preview(Safe.Call(function() return data:GetID() end))
end

function Inventory.NoStash(data)
    return data ~= nil and HasAny(data, NO_STASH_TAGS)
end

function Inventory.Tier(data, kind)
    if not data or HIDE_TIER[kind or ""] then return -1 end

    local quality = (Safe.Call(function() return data:GetStatValueByType(gamedataStatType.Quality) end) or 0) * 2
    if quality < 0.5 then
        local name = Safe.Call(function() return RPGManager.GetItemDataQuality(data).value end)
        quality = (QUALITY_VALUE[name or ""] or 0) * 2
    end
    local plus = Safe.Call(function() return data:GetStatValueByType(gamedataStatType.IsItemPlus) end) or 0
    return Math.Clamp(Math.Round(quality + plus), 0, MAX_TIER)
end

function Inventory.Worth(player, data)
    if not player or not data then return 0 end
    local worth = Safe.Call(function() return RPGManager.CalculateSellPriceItemData(player:GetGame(), player, data) end)
        or Safe.Call(function() return RPGManager.CalculateSellPriceItemData(player, data) end)
    return math.max(0, math.floor(tonumber(worth) or 0))
end

function Inventory.Weight(data)
    if not data then return 0 end
    return tonumber(Safe.Call(function() return RPGManager.GetItemWeight(data) end)) or 0
end

function Inventory.Comma(value)
    local text = tostring(math.floor(tonumber(value) or 0))
    local sign, digits = text:match("^(%-?)(%d+)$")
    if not digits then return text end

    local grouped = digits:reverse():gsub("(%d%d%d)", "%1,"):reverse()
    return sign .. (grouped:gsub("^,", ""))
end

return Inventory
