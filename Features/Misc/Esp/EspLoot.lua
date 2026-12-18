local Safe = require("Core/Safe")
local GameText = require("Utils/GameText")
local Math = require("Utils/Math")
local EspText = require("Features/Misc/Esp/EspText")
local EspTargets = require("Features/Misc/Esp/EspTargets")

local EspLoot = {}

local SCAN = 40
local QUEST_SCORE = 100
local ICONIC_SCORE = 50
local TIER_SCORE = 10
local RANK_BASE = 50
local TOP_TIER = 4
local TITLE_ROOM = 34
local NEXT_ROOM = 28
local CRATE_RISE = 0.55
local BODY_RISE = 0.4
local HEAD_RISE = 0.3
local HEAD_FAR = 6
local DROP_RISE = 0.25
local GAP = "   "

local WEAPONS, WEAR, USE, JUNK, CRAFT, SHARDS = 0, 1, 2, 3, 4, 5

local TYPE_KINDS = {
    Gen_Junk = JUNK,
    Gen_Jewellery = JUNK,
    Gen_MoneyShard = JUNK,
    Gen_CraftingMaterial = CRAFT,
    Con_Skillbook = SHARDS,
    Gen_Readable = SHARDS,
    Gen_DataBank = SHARDS,
    Gen_Keycard = SHARDS,
    Gen_Tarot = SHARDS,
    Prt_Program = WEAR,
    Prt_Fragment = WEAR,
    CyberwareUpgradeShard = WEAR,
    CyberwareStatsShard = WEAR
}

local CATEGORY_KINDS = {
    Weapon = WEAPONS,
    WeaponMod = WEAPONS,
    Part = WEAPONS,
    Clothing = WEAR,
    Cyberware = WEAR,
    Consumable = USE,
    Gadget = USE
}

local KIND_SCORES = { [WEAPONS] = 5, [WEAR] = 4, [SHARDS] = 3, [CRAFT] = 1, [USE] = 1 }

local Flag = EspTargets.Flag
local IsA = EspTargets.IsA

local s_Tags = {}
local s_Info = {}
local s_Names = {}
local s_Shards = {}
local s_Weigh = { Best = nil, Next = nil, Count = 0, BestScore = -1, NextScore = -1 }

local function Tag(text)
    local name = s_Tags[text]
    if not name then
        name = CName.new(text)
        s_Tags[text] = name
    end
    return name
end

local function HasTag(data, tag)
    return Safe.Call(function() return data:HasTag(Tag(tag)) end) == true
end

local function RecordId(data)
    return Safe.Call(function() return data:GetID().id end)
end

local function RecordKey(id)
    return id and Safe.Call(function() return tostring(id.hash) end)
end

local function Learn(data, key, id)
    local info = { Type = Safe.Call(function() return data:GetItemType().value end) or "" }
    local kind = TYPE_KINDS[info.Type]
    if kind == JUNK or HasTag(data, "Currency") then
        info.Kind = JUNK
    elseif kind == CRAFT or HasTag(data, "Recipe") then
        info.Kind = CRAFT
    elseif kind then
        info.Kind = kind
    else
        local category = Safe.Call(function() return TweakDB:GetRecord(id):ItemCategory():Type().value end)
        info.Kind = CATEGORY_KINDS[category or ""] or JUNK
    end
    s_Info[key] = info
    return info
end

local function Info(data)
    local id = RecordId(data)
    local key = RecordKey(id)
    if not key then return nil end
    return s_Info[key] or Learn(data, key, id)
end

local function Iconic(data)
    local value = Safe.Call(function() return data:GetStatValueByType(gamedataStatType.IsItemIconic) end)
    return type(value) == "number" and value > 0
end

local function Tier(data)
    local tier = Safe.Call(function() return UIItemsHelper.QualityEnumToInt(RPGManager.GetItemDataQuality(data)) end)
    return Math.Clamp(tonumber(tier) or 0, 0, TOP_TIER)
end

local function Score(data, dead, seen, now)
    local info = Info(data)
    if not info then return -1 end
    if dead and info.Type == "Con_Ammo" then return -1 end
    if HasTag(data, "Quest") then
        if not now.LootKinds[SHARDS] then return -1 end
        return QUEST_SCORE
    end

    local kind = info.Kind
    if not now.LootKinds[kind] then return -1 end
    local iconic = Iconic(data)
    if now.IconicOnly and not iconic then return -1 end
    local tier = Tier(data)
    if tier < now.Rarity and not iconic then return -1 end
    if seen and tier == 0 and not iconic and kind >= USE and kind ~= SHARDS then return -1 end

    local score = tier * TIER_SCORE
    if iconic then score = score + ICONIC_SCORE end
    return score + (KIND_SCORES[kind] or 0)
end

local function Weigh(object, body, now)
    local weigh = s_Weigh
    weigh.Best, weigh.Next, weigh.Count, weigh.BestScore, weigh.NextScore = nil, nil, 0, -1, -1

    local system = Game.GetTransactionSystem()
    local ok, found, list = pcall(function() return system:GetItemList(object) end)
    if not ok or not found or type(list) ~= "table" then return false end

    local seen = now.HideScanned and Flag(object, "IsScanned")
    for index = 1, math.min(#list, SCAN) do
        local data = list[index]
        local score = data and Score(data, body, seen, now) or -1
        if score >= 0 then
            weigh.Count = weigh.Count + 1
            if score > weigh.BestScore then
                weigh.Next, weigh.NextScore = weigh.Best, weigh.BestScore
                weigh.Best, weigh.BestScore = data, score
            elseif score > weigh.NextScore then
                weigh.Next, weigh.NextScore = data, score
            end
        end
    end
    return weigh.Count > 0
end

function EspLoot.Wants(object, body, now)
    if Flag(object, "IsPlayerStash") or Flag(object, "IsVehicle") then return false end
    if IsA(object, "gameItemObject") then return false end
    if not Flag(object, "IsContainer") then return false end
    return Weigh(object, body, now)
end

local function Tone(score)
    if score >= QUEST_SCORE then return 4 end
    if score >= ICONIC_SCORE then return 15 end
    return 10 + math.floor(score / TIER_SCORE)
end

local function Place(target, object, body)
    local lean = target.Lean
    lean.x, lean.y, lean.z = 0, 0, CRATE_RISE
    if body then
        lean.z = BODY_RISE
        local head = EspTargets.Head(object)
        local spot = EspTargets.Point(object)
        if head and spot and Math.Distance(head, spot) < HEAD_FAR then
            lean.x, lean.y, lean.z = head.x - spot.x, head.y - spot.y, head.z - spot.z + HEAD_RISE
        end
        return
    end
    if IsA(object, "gameItemDropObject") then
        lean.z = DROP_RISE
        target.Still = false
    end
end

local function ItemName(record, key)
    local name = s_Names[key]
    if name then return name end

    local made = Safe.Call(function() return record:CraftingResult():Item() end)
    name = EspText.Clean(GameText.RecordName(made or record, ""))
    s_Names[key] = name
    return name
end

local function ShardName(record, key, object)
    local name = s_Shards[key]
    if name then return name end

    local title = Safe.Call(function() return UIItemsHelper.GetShardName(record, object:GetGame()) end)
    name = type(title) == "string" and EspText.Clean(GameText.Get(title, title)) or ""
    s_Shards[key] = name
    return name
end

local function Quantity(data)
    return tonumber(Safe.Call(function() return data:GetQuantity() end)) or 1
end

local function LootName(data, object, room)
    if not data then return "" end
    local id = RecordId(data)
    local key = RecordKey(id)
    local record = key and Safe.Call(function() return TweakDB:GetRecord(id) end)
    if not record then return L("misc.esp.words.item") end

    local info = Info(data)
    local text = ""
    if info and info.Type == "Gen_Readable" then text = ShardName(record, key, object) end
    if text == "" then text = ItemName(record, key) end
    if text == "" then text = L("misc.esp.words.item") end

    text = EspText.Fit(text, room)
    local amount = Quantity(data)
    if amount > 1 then text = text .. " x" .. EspText.Comma(amount) end
    return text
end

local function LootType(data, title)
    local id = RecordId(data)
    local kind = id and Safe.Call(function() return TweakDB:GetRecord(id):ItemType():LocalizedType() end)
    local text = EspText.Loc(kind)
    if text == title then text = "" end

    if Safe.Call(function() return RPGManager.IsItemWeapon(data:GetID()) end) == true then
        local damage = Safe.Call(function() return data:GetStatValueByType(gamedataStatType.EffectiveDPS) end)
        if type(damage) == "number" and damage >= 1 then
            text = EspText.Join(text, EspText.Fill("misc.esp.loot.dps", { count = EspText.Comma(math.floor(damage + 0.5)) }), GAP)
        end
    end
    return text
end

local function ItemKey(data)
    return Safe.Call(function()
        local id = data:GetID()
        return tostring(id.id.hash) .. ":" .. tostring(id.rngSeed)
    end) or RecordKey(RecordId(data))
end

function EspLoot.Read(target, object, now, fresh)
    local body = IsA(object, "ScriptedPuppet")
    if not Flag(object, "IsContainer") or not Weigh(object, body, now) then return false end

    local weigh = s_Weigh
    target.Still = not body
    Place(target, object, body)
    target.ForQuest = weigh.BestScore >= QUEST_SCORE
    target.Rank = RANK_BASE + weigh.BestScore
    target.Tone = Tone(weigh.BestScore)
    if not now.LootLabels then
        target.Title, target.Note = "", ""
        return true
    end

    local best = ItemKey(weigh.Best)
    local amount = Quantity(weigh.Best)
    if best == target.Best and amount == target.Amount and weigh.Count == target.Count and target.Title ~= "" and not fresh then
        return true
    end

    target.Best, target.Amount, target.Count = best, amount, weigh.Count
    target.Title = LootName(weigh.Best, object, TITLE_ROOM)
    local note = ""
    if weigh.Count > 2 then
        note = EspText.Fill("misc.esp.loot.plusmore", { name = LootName(weigh.Next, object, NEXT_ROOM), count = weigh.Count - 2 })
    elseif weigh.Count > 1 then
        note = EspText.Fill("misc.esp.loot.plus", { name = LootName(weigh.Next, object, NEXT_ROOM) })
    elseif now.LootType then
        note = LootType(weigh.Best, target.Title)
    end
    target.Note = note
    return true
end

function EspLoot.Reset()
    s_Weigh.Best, s_Weigh.Next = nil, nil
    s_Names = {}
    s_Shards = {}
end

return EspLoot
