local Logger = require("Core/Logger")
local Safe = require("Core/Safe")
local GameText = require("Utils/GameText")
local Items = require("Utils/Items")

local Describe = {}

local PREFIX = "[EasyTrainer] "
local MAX_EFFECT_TAGS = 4
local MAX_TEXT = 220

local s_Names = {}

function Describe.Write(text)
    Logger.Log(text)
end

function Describe.File(text)
    spdlog.info(PREFIX .. tostring(text))
end

function Describe.Yes(on)
    return on and "yes" or "no"
end

function Describe.Number(value, places)
    if type(value) ~= "number" then return "?" end
    return string.format("%." .. (places or 1) .. "f", value)
end

function Describe.Digits(value)
    if value == nil then return "?" end
    return (tostring(value):gsub("U?LL$", ""))
end

function Describe.Clip(text)
    text = tostring(text)
    if #text <= MAX_TEXT then return text end
    return text:sub(1, MAX_TEXT) .. "..."
end

function Describe.Name(value)
    if value == nil then return "?" end
    local text = Safe.Call(function() return Game.NameToString(value) end)
    if type(text) == "string" and text ~= "" then return text end
    return tostring(value)
end

function Describe.Enum(value)
    local text = value ~= nil and Safe.Call(function() return value.value end)
    if type(text) == "string" and text ~= "" then return text end
    return tostring(value)
end

function Describe.Record(id)
    if not id then return "?" end
    local text = Safe.Call(function() return TDBID.ToStringDEBUG(id) end)
    if type(text) == "string" and text ~= "" then return text end
    return "?"
end

function Describe.Position(object)
    local at = object and Safe.Call(function() return object:GetWorldPosition() end)
    if not at then return "?" end
    return string.format("%.1f, %.1f, %.1f", at.x, at.y, at.z)
end

function Describe.ItemName(itemID)
    local record = itemID and Describe.Record(itemID.id) or "?"
    local name = s_Names[record]
    if not name then
        name = GameText.RecordName(Safe.Call(function() return TweakDBInterface.GetItemRecord(itemID.id) end), record)
        s_Names[record] = name
    end
    return name
end

local function Data(player, itemID)
    return Safe.Call(function() return Game.GetTransactionSystem():GetItemData(player, itemID) end)
end

function Describe.Gear(itemID)
    return Safe.Call(function()
        return RPGManager.IsItemWeapon(itemID) or RPGManager.IsItemClothing(itemID) or RPGManager.IsItemCyberware(itemID)
    end) == true
end

local function Stat(data, stat)
    return Safe.Call(function() return data:GetStatValueByType(stat) end)
end

local function Quality(data)
    local quality = Safe.Call(function() return RPGManager.GetItemDataQuality(data).value end)
    if type(quality) ~= "string" or quality == "" or quality == "Invalid" then return nil end
    local plus = Stat(data, gamedataStatType.IsItemPlus)
    if type(plus) == "number" and plus >= 1 then quality = quality .. "+" end
    return quality
end

function Describe.Item(player, itemID)
    local text = Describe.ItemName(itemID)
    local data = Data(player, itemID)
    if not data then return text end

    if Describe.Gear(itemID) then
        local quality = Quality(data)
        if quality then text = text .. ", " .. quality end
    end
    if Items.IsIconic(data) then text = text .. ", iconic" end
    return text
end

local function Parts(data)
    local parts = Safe.Call(function() return data:GetItemParts() end) or {}
    local text = " | parts " .. #parts
    for _, part in ipairs(parts) do
        local slot = Safe.Call(function() return InnerItemData.GetSlotID(part) end)
        local id = Safe.Call(function() return InnerItemData.GetItemID(part) end)
        text = text .. " [" .. Describe.Record(slot) .. " = " .. (id and Describe.ItemName(id) or "?") .. "]"
    end
    local empty = Safe.Call(function() return data:GetEmptySlotsOnItem() end)
    return text .. " | empty slots " .. (type(empty) == "table" and #empty or "?")
end

local function Tags(data, record)
    local text = " | tags"
    for _, tag in ipairs(record and Safe.Call(function() return record:Tags() end) or {}) do text = text .. " " .. Describe.Name(tag) end

    local added = Safe.Call(function() return data:GetDynamicTags() end) or {}
    if #added > 0 then text = text .. " | dynamic tags" end
    for _, tag in ipairs(added) do text = text .. " " .. Describe.Name(tag) end
    return text
end

function Describe.Details(player, itemID)
    local data = Data(player, itemID)
    local text = Describe.ItemName(itemID) .. " | record " .. Describe.Record(itemID.id)
    if not data then return text .. " gone before it could be read" end

    local record = Safe.Call(function() return TweakDBInterface.GetItemRecord(itemID.id) end)
    text = text .. " x" .. tostring(Safe.Call(function() return data:GetQuantity() end) or "?")
    text = text .. " | seed " .. Describe.Digits(Safe.Call(function() return itemID.rngSeed end))
    text = text .. " | hash " .. Describe.Digits(Safe.Call(function() return ItemID.GetCombinedHash(itemID) end))
    text = text .. " | quality " .. (Quality(data) or "none")
    text = text .. " (stat " .. Describe.Number(Stat(data, gamedataStatType.Quality), 2)
        .. ", plus " .. Describe.Number(Stat(data, gamedataStatType.IsItemPlus), 0)
        .. ", upgraded " .. Describe.Number(Stat(data, gamedataStatType.WasItemUpgraded), 0)
        .. ", tier " .. Describe.Number(Stat(data, gamedataStatType.EffectiveTier), 1) .. ")"
    if Items.IsIconic(data) then text = text .. " | iconic" end
    text = text .. " | item level " .. Describe.Number(Stat(data, gamedataStatType.ItemLevel), 0)
        .. ", power level " .. Describe.Number(Stat(data, gamedataStatType.PowerLevel), 1)
        .. ", loot level " .. Describe.Number(Stat(data, gamedataStatType.LootLevel), 1)
    text = text .. " | type " .. Describe.Enum(Safe.Call(function() return data:GetItemType() end))
    text = text .. " | category " .. Describe.Enum(Safe.Call(function() return RPGManager.GetItemCategory(itemID) end))
    text = text .. " | area " .. Describe.Enum(Safe.Call(function() return EquipmentSystem.GetEquipAreaType(itemID) end))
    local base = record and Safe.Call(function() return record:Quality():Type() end)
    if base then text = text .. " | record quality " .. Describe.Enum(base) end
    if Safe.Call(function() return RPGManager.IsItemEquipped(player, itemID) end) then text = text .. " | equipped" end
    return text .. Parts(data) .. Tags(data, record)
end

function Describe.Effects(target)
    local list = target and Safe.Call(function() return StatusEffectHelper.GetAppliedEffects(target) end) or {}
    local parts = {}
    for _, effect in ipairs(list) do
        local record = Safe.Call(function() return effect:GetRecord() end)
        if record then
            local text = Describe.Record(Safe.Call(function() return record:GetID() end))
            local tags = Safe.Call(function() return record:GameplayTags() end) or {}
            for index = 1, math.min(#tags, MAX_EFFECT_TAGS) do text = text .. " " .. Describe.Name(tags[index]) end

            local left = Safe.Call(function() return effect:GetRemainingDuration() end)
            if type(left) == "number" and left > 0 then text = text .. string.format(" %.1f s", left) end
            table.insert(parts, text)
        end
    end
    if #parts == 0 then return " none" end
    return " " .. table.concat(parts, "; ") .. ";"
end

function Describe.Systems(player)
    local data = player and Safe.Call(function() return EquipmentSystem.GetData(player) end)
    if not data then return " unknown" end

    local area = gamedataEquipmentArea.SystemReplacementCW
    local count = Safe.Call(function() return data:GetNumberOfSlots(area, true) end) or 0
    local text = " " .. count .. " slots"
    for index = 0, count - 1 do
        local item = Safe.Call(function() return data:GetItemInEquipSlot(area, index) end)
        if item and Safe.Call(function() return ItemID.IsValid(item) end) then text = text .. ", " .. Describe.ItemName(item) end
    end
    return text
end

return Describe
