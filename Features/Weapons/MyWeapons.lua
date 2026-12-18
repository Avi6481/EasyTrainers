local Safe = require("Core/Safe")
local Group = require("Core/Group")
local Arsenal = require("Features/Weapons/Arsenal")
local OwnedUse = require("Features/Items/OwnedUse")
local StashBox = require("Features/Items/StashBox")
local GameText = require("Utils/GameText")
local Inventory = require("Utils/Inventory")
local Items = require("Utils/Items")
local Math = require("Utils/Math")
local Notify = require("Utils/Notify")
local Player = require("Utils/Player")
local Records = require("Utils/Records")

local MyWeapons = {
    Show = "All",
    Sort = "Name",
    Ready = false,
    Version = 0,
    Why = nil,
    Slots = { false, false, false },
    Parts = {},
    Details = {},
    PartsFor = nil,
    Closed = nil
}

MyWeapons.SHOWS = { "All", "Guns", "Melee", "Equipped", "NotEquipped", "Iconic" }
MyWeapons.SORTS = { "Name", "Tier", "Newest", "DPS", "Weight", "Value" }
MyWeapons.SLOTS = 3
MyWeapons.MAX_TIER = Arsenal.MAX_TIER

local WATCH_TIME = 1
local REFRESH = 1
local SOON = 0.5
local TIER_SOON = 2
local PART_CHECK = 0.5
local LEFT_SLOTS = 6
local ICONIC_SLOTS = { "AttachmentSlots.IconicWeaponModLegendary", "AttachmentSlots.IconicMeleeWeaponMod1" }
local MELEE = {
    Wea_TwoHandedClub = true, Wea_ShortBlade = true, Wea_OneHandedClub = true, Wea_Melee = true,
    Wea_LongBlade = true, Wea_Katana = true, Wea_Sword = true, Wea_Knife = true, Wea_Axe = true,
    Wea_Chainsword = true, Wea_Machete = true, Wea_Fists = true, Wea_Hammer = true
}
local PART_TYPES = {
    Prt_Mod = true, Prt_RangedMod = true, Prt_PowerMod = true, Prt_TechMod = true, Prt_SmartMod = true,
    Prt_AR_SMG_LMGMod = true, Prt_HandgunMod = true, Prt_Precision_Sniper_RifleMod = true, Prt_ShotgunMod = true,
    Prt_MeleeMod = true, Prt_BladeMod = true, Prt_BluntMod = true, Prt_ThrowableMod = true,
    Prt_Scope = true, Prt_ShortScope = true, Prt_LongScope = true, Prt_TechSniperScope = true, Prt_PowerSniperScope = true,
    Prt_Muzzle = true, Prt_RifleMuzzle = true, Prt_HandgunMuzzle = true
}
local SHOTGUNS = { Wea_Shotgun = true, Wea_ShotgunDual = true }
local TIER_SUFFIX = { "1", "1+", "2", "2+", "3", "3+", "4", "4+", "5", "5+", "5++" }

local Try = Safe.Tracker()

local s_Watch = Group.Watch(WATCH_TIME)
local s_Next = 0
local s_All = {}
local s_ByKey = {}
local s_PickKey = nil
local s_Off = nil
local s_Visible = {}
local s_VisibleFor = nil
local s_Tags = {}
local s_IconicSlots = nil
local s_Names = {}
local s_Sorters = {}

local function Tag(text)
    local name = s_Tags[text]
    if not name then
        name = CName.new(text)
        s_Tags[text] = name
    end
    return name
end

local function Tagged(data, tag)
    return Safe.Call(function() return data:HasTag(Tag(tag)) end) == true
end

local function Stat(data, kind)
    local value = Safe.Call(function() return data:GetStatValueByType(gamedataStatType[kind]) end)
    if type(value) == "number" then return value end
    return 0
end

local function KeyOf(id)
    if not id then return nil end

    local hash = Safe.Call(function() return ItemID.GetCombinedHash(id) end)
    if hash then return tostring(hash) end
    return Safe.Call(function() return tostring(id.id.hash) .. ":" .. tostring(id.rngSeed) end)
end

local function Valid(id)
    if not id then return false end

    local valid = Safe.Call(function() return ItemID.IsValid(id) end)
    if valid ~= nil then return valid == true end
    return Safe.Call(function() return id.id.hash ~= 0 end) == true
end

local function SameRecord(first, second)
    return Records.SameId(Safe.Call(function() return first.id end), Safe.Call(function() return second.id end))
end

local function Transactions()
    return Game.GetTransactionSystem()
end

local function Gear(player)
    return Safe.Call(function() return EquipmentSystem.GetData(player) end)
end

local function Equipment()
    return Safe.Call(function() return Game.GetScriptableSystemsContainer():Get("EquipmentSystem") end)
end

local function Bench()
    return Safe.Call(function() return Game.GetScriptableSystemsContainer():Get("ItemModificationSystem") end)
end

local function RecordName(record)
    if not record then return nil end

    local name = s_Names[record]
    if name ~= nil then return name or nil end

    name = GameText.RecordName(TweakDB:GetRecord(record), nil)
    s_Names[record] = name or false
    return name
end

local function IdName(id)
    local record = Safe.Call(function() return TDBID.ToStringDEBUG(id.id) end)
    return RecordName(record) or record or ""
end

local function Timestamp(data)
    local seconds = Safe.Call(function() return GameTime.GetSeconds(data:GetTimestamp()) end)
    return tonumber(seconds) or 0
end

local function SlotIndex(gear, id)
    local index = gear and Safe.Call(function() return gear:GetSlotIndex(id) end)
    if type(index) == "number" then return index end
    return -1
end

local function Read(player, data, gear)
    local kind = Safe.Call(function() return data:GetItemType().value end)
    if type(kind) ~= "string" or kind:sub(1, 4) ~= "Wea_" or Inventory.Hidden(data) then return nil end

    local id = Safe.Call(function() return data:GetID() end)
    local record = Items.Record(data)
    local name = RecordName(record)
    local key = KeyOf(id)
    if not id or not name or not key then return nil end

    local worn = gear ~= nil and Safe.Call(function() return gear:IsEquipped(id) end) == true
    return {
        Id = id,
        Key = key,
        Record = record,
        Name = name,
        Lower = name:lower(),
        Kind = kind,
        Count = Safe.Call(function() return data:GetQuantity() end) or 1,
        Tier = Inventory.Tier(data, kind),
        Iconic = Items.IsIconic(data),
        Worn = worn,
        Slot = worn and SlotIndex(gear, id) or -1,
        Story = Items.Keeps(player, data),
        Melee = MELEE[kind] == true,
        Dps = Math.Round(Stat(data, "EffectiveDPS")),
        Weight = Inventory.Weight(data),
        Worth = Inventory.Worth(player, data),
        Time = Timestamp(data)
    }
end

local function IconicSlot(slot)
    if not s_IconicSlots then
        s_IconicSlots = {}
        for _, name in ipairs(ICONIC_SLOTS) do
            local id = Safe.Call(function() return TweakDBID.new(name) end)
            if id then table.insert(s_IconicSlots, id) end
        end
    end

    for _, id in ipairs(s_IconicSlots) do
        if Records.SameId(id, slot) then return true end
    end
    return false
end

local function Loose(part)
    local id = Safe.Call(function() return InnerItemData.GetItemID(part) end)
    local slot = Safe.Call(function() return InnerItemData.GetSlotID(part) end)
    local record = Safe.Call(function() return InnerItemData.GetStaticData(part) end)
    if not Valid(id) or not slot or not record or IconicSlot(slot) then return nil end
    if Safe.Call(function() return record:TagsContains(Tag("DummyPart")) end) ~= false then return nil end

    local name = GameText.RecordName(record, nil)
    if not name then return nil end

    local kind = Safe.Call(function() return record:ItemType():Type().value end)
    if Safe.Call(function() return record:TagsContains(Tag("Retrievable")) end) ~= true and not PART_TYPES[kind or ""] then
        return nil
    end
    return { Id = id, Slot = slot, Name = name }
end

local function Parts(data)
    local list = {}
    local parts = Safe.Call(function() return data:GetItemParts() end)
    if type(parts) ~= "table" then return list end

    for _, part in ipairs(parts) do
        local loose = Loose(part)
        if loose then table.insert(list, loose) end
    end
    return list
end

local function PartIn(data, slot)
    local parts = slot and Safe.Call(function() return data:GetItemParts() end)
    if type(parts) ~= "table" then return nil end

    for _, part in ipairs(parts) do
        if Records.SameId(Safe.Call(function() return InnerItemData.GetSlotID(part) end), slot) then
            return Safe.Call(function() return InnerItemData.GetItemID(part) end)
        end
    end
    return nil
end

local function Rate(data, record)
    local rate = Stat(data, "AttacksPerSecond")
    local pellets = Stat(data, "ProjectilesPerShot")
    local divide = record and Safe.Call(function() return TweakDB:GetFlat(record .. ".divideAttacksByPelletsOnUI") end)
    if pellets > 0 and divide == true then return rate / pellets end
    return rate
end

local function Damage(data, entry)
    if Tagged(data, "Melee") then return tostring(Math.Round(Stat(data, "EffectiveDamagePerHit"))) end

    local low = Math.Round(Stat(data, "EffectiveDamagePerHitMin"))
    local high = Math.Round(Stat(data, "EffectiveDamagePerHitMax"))
    local text = tostring(low) .. " - " .. tostring(high)
    local pellets = Math.Round(Stat(data, "ProjectilesPerShot"))
    if pellets > 1 and SHOTGUNS[entry.Kind] then return text .. " x" .. tostring(pellets) end
    return text
end

local function Each(entry, text)
    if entry.Count > 1 then return tip("weapons.myweapons.details.each", { value = text }) end
    return text
end

local function Details(data, entry)
    local list = {
        { Key = "damage", Value = Damage(data, entry) },
        { Key = "dps", Value = GameText.Number(entry.Dps) },
        { Key = "rate", Value = GameText.Number(Rate(data, entry.Record)) }
    }
    if entry.Count > 1 then table.insert(list, { Key = "count", Value = Inventory.Comma(entry.Count) }) end
    if entry.Weight > 0 then table.insert(list, { Key = "weight", Value = Each(entry, GameText.Number(entry.Weight)) }) end
    if entry.Worth > 0 then
        local eddies = tip("weapons.myweapons.details.eddies", { value = Inventory.Comma(entry.Worth) })
        table.insert(list, { Key = "value", Value = Each(entry, eddies) })
    end
    return list
end

local function ReadSlots(gear)
    for index = 1, MyWeapons.SLOTS do
        local id = gear and Safe.Call(function() return gear:GetItemInEquipSlot(gamedataEquipmentArea.Weapon, index - 1) end)
        if Valid(id) then
            local key = KeyOf(id)
            local entry = key and s_ByKey[key]
            MyWeapons.Slots[index] = { Key = key, Name = entry and entry.Name or IdName(id) }
        else
            MyWeapons.Slots[index] = false
        end
    end
end

local function ReadPick(player)
    local entry = s_PickKey and s_ByKey[s_PickKey]
    local system = Transactions()
    local data = entry and system and Safe.Call(function() return system:GetItemData(player, entry.Id) end)
    if not data then
        MyWeapons.Parts = {}
        MyWeapons.Details = {}
        MyWeapons.PartsFor = nil
        return
    end

    MyWeapons.Parts = Parts(data)
    MyWeapons.Details = Details(data, entry)
    MyWeapons.PartsFor = s_PickKey
end

local function Refresh(player, now)
    s_Next = now + REFRESH
    local why = Player.NotV(player)
    local all, byKey = {}, {}
    local gear = not why and Gear(player) or nil
    if not why then
        for _, data in ipairs(Inventory.List(player)) do
            local entry = Read(player, data, gear)
            if entry and not byKey[entry.Key] then
                table.insert(all, entry)
                byKey[entry.Key] = entry
            end
        end
    end

    s_All = all
    s_ByKey = byKey
    MyWeapons.Why = why
    ReadSlots(gear)
    ReadPick(player)
    MyWeapons.Ready = true
    MyWeapons.Version = MyWeapons.Version + 1
end

local function Shows(entry, show)
    if show == "Guns" then return not entry.Melee end
    if show == "Melee" then return entry.Melee end
    if show == "Equipped" then return entry.Worn end
    if show == "NotEquipped" then return not entry.Worn end
    if show == "Iconic" then return entry.Iconic end
    return true
end

local function Score(entry, sort)
    if sort == "Tier" then return entry.Tier + 1 end
    if sort == "Newest" then return entry.Time end
    if sort == "DPS" then return entry.Dps end
    if sort == "Weight" then return Math.Round(entry.Weight * 100) end
    if sort == "Value" then return entry.Worth end
    return 0
end

local function Sorter(sort)
    local sorter = s_Sorters[sort]
    if sorter then return sorter end

    sorter = function(first, second)
        local a, b = Score(first, sort), Score(second, sort)
        if a ~= b then return a > b end
        if first.Lower ~= second.Lower then return first.Lower < second.Lower end
        return first.Key < second.Key
    end
    s_Sorters[sort] = sorter
    return sorter
end

function MyWeapons.TierName(tier)
    if not tier or tier < 0 then return "" end
    return L("weapons.tiers.t" .. math.min(tier, MyWeapons.MAX_TIER))
end

function MyWeapons.TierMark(entry)
    if not entry.Iconic then return MyWeapons.TierName(entry.Tier) end
    if entry.Tier < 0 then return L("weapons.myweapons.mark.iconic") end
    return tip("weapons.myweapons.mark.iconictier", { tier = TIER_SUFFIX[entry.Tier + 1] })
end

function MyWeapons.Mark(entry)
    if entry.Worn then
        if entry.Slot >= 0 and entry.Slot < MyWeapons.SLOTS then
            return tip("weapons.myweapons.mark.slot", { slot = entry.Slot + 1 })
        end
        if entry.Slot >= MyWeapons.SLOTS and entry.Slot < LEFT_SLOTS then
            return tip("weapons.myweapons.mark.left", { slot = entry.Slot - MyWeapons.SLOTS + 1 })
        end
        return L("weapons.myweapons.mark.equipped")
    end
    if entry.Story then return L("weapons.myweapons.mark.quest") end
    return ""
end

local function Join(parts, text)
    if text and text ~= "" then table.insert(parts, text) end
end

local function RowValue(entry, sort)
    local parts = {}
    Join(parts, MyWeapons.Mark(entry))
    if entry.Count > 1 then Join(parts, "x" .. Inventory.Comma(entry.Count)) end
    if sort == "Weight" then
        Join(parts, tip("weapons.myweapons.value.weight", { value = GameText.Number(entry.Weight) }))
    elseif sort == "Value" then
        Join(parts, tip("weapons.myweapons.value.eddies", { value = Inventory.Comma(entry.Worth) }))
    elseif sort == "DPS" then
        Join(parts, tip("weapons.myweapons.value.dps", { value = GameText.Number(entry.Dps) }))
    else
        Join(parts, MyWeapons.TierMark(entry))
    end
    return table.concat(parts, "  ")
end

function MyWeapons.Visible()
    local seen = s_VisibleFor
    if seen and seen.Version == MyWeapons.Version and seen.Show == MyWeapons.Show and seen.Sort == MyWeapons.Sort then
        return s_Visible
    end

    local list = {}
    for _, entry in ipairs(s_All) do
        if Shows(entry, MyWeapons.Show) then table.insert(list, entry) end
    end
    table.sort(list, Sorter(MyWeapons.Sort))
    for _, entry in ipairs(list) do entry.Value = RowValue(entry, MyWeapons.Sort) end

    s_Visible = list
    s_VisibleFor = { Version = MyWeapons.Version, Show = MyWeapons.Show, Sort = MyWeapons.Sort }
    return list
end

function MyWeapons.Get(key)
    return key and s_ByKey[key] or nil
end

function MyWeapons.Watch()
    s_Watch:Touch()
end

function MyWeapons.Pick(key)
    if key == s_PickKey then return end

    s_PickKey = key
    MyWeapons.Parts = {}
    MyWeapons.Details = {}
    MyWeapons.PartsFor = nil
    s_Next = 0
end

local function Soon(delay)
    s_Next = math.min(s_Next, os.clock() + (delay or SOON))
end

local function Say(entry, reason)
    Notify.Warning(tip("notify.weapons.why", { name = entry.Name, reason = L(reason) }))
end

local function Fresh(player, key)
    local why = Player.NotV(player)
    if why then
        Notify.Warning(L(why))
        return nil
    end

    local entry = MyWeapons.Get(key)
    if not entry then
        Notify.Warning(L("notify.weapons.mine.gone"))
        return nil
    end

    local system = Transactions()
    local data = system and Safe.Call(function() return system:GetItemData(player, entry.Id) end)
    if not data then
        Say(entry, "notify.weapons.mine.notthere")
        Soon(0)
        return nil
    end
    return entry, data, system
end

local function Refusal(player, entry, data, job)
    if entry.Story or Items.IsQuest(data) then return "notify.weapons.mine.quest" end
    if job ~= "Stash" and entry.Iconic and MyWeapons.Show ~= "Iconic" then return "notify.weapons.mine.iconic" end
    if Items.InUse(player, data) then return "notify.weapons.mine.worn" end
    if job == "Drop" then return Items.DropRefusal(player, data) end
    if job == "Stash" then
        if Inventory.NoStash(data) then return "notify.weapons.mine.nostash" end
        if not StashBox.Find(player, true) then return "notify.weapons.mine.toofar" end
    end
    if job == "Sell" and Inventory.Worth(player, data) <= 0 then return "notify.weapons.mine.worthless" end
    return nil
end

local function Done(entry, count, key, values)
    if count <= 0 then
        Say(entry, "notify.weapons.mine.failed")
        return
    end

    values = values or {}
    values.name = entry.Name
    Notify.Success(tip(key, values))
    MyWeapons.Closed = entry.Key
    Soon(0)
end

local function Take(system, player, itemID, amount)
    local before = Safe.Call(function() return system:GetItemQuantity(player, itemID) end) or 0
    local take = math.min(before, amount)
    if take <= 0 then return 0 end

    local removed = Safe.Call(function() return system:RemoveItem(player, itemID, take) end) == true
    local done = before - (Safe.Call(function() return system:GetItemQuantity(player, itemID) end) or before)
    if done <= 0 and removed then done = take end
    return math.max(0, done)
end

local function Queue(system, request, label)
    if not system then return false end
    return Try(label, function() system:QueueRequest(request) end)
end

function MyWeapons.Equip(player, key, slot)
    local entry, data, system = Fresh(player, key)
    if not entry then return end

    local gear = Gear(player)
    if not gear then return Say(entry, "notify.weapons.mine.notthere") end
    if Safe.Call(function() return gear:IsEquippable(data) end) ~= true then return Say(entry, "notify.weapons.mine.cantequip") end
    if Tagged(data, "UnequipBlocked") then return Say(entry, "notify.weapons.mine.storyputs") end

    local current = Safe.Call(function() return gear:GetItemInEquipSlot(gamedataEquipmentArea.Weapon, slot - 1) end)
    if Valid(current) then
        if KeyOf(current) == entry.Key then
            Notify.Info(tip("notify.weapons.mine.already", { name = entry.Name }))
            return
        end
        local worn = Safe.Call(function() return system:GetItemData(player, current) end)
        if worn and Tagged(worn, "UnequipBlocked") then
            Notify.Warning(L("notify.weapons.mine.slotstory"))
            return
        end
    end

    OwnedUse.TakeOff(player, entry.Id)
    local request = GameplayEquipRequest.new()
    request.owner = player
    request.itemID = entry.Id
    request.slotIndex = slot - 1
    request.forceEquipWeapon = true
    if not Queue(Equipment(), request, "Weapon equip") then return Say(entry, "notify.weapons.mine.failed") end

    Notify.Success(tip("notify.weapons.mine.equipped", { name = entry.Name, slot = slot }))
    Soon()
end

function MyWeapons.Unequip(player, key)
    local entry, data = Fresh(player, key)
    if not entry then return end

    local gear = Gear(player)
    if not gear or Safe.Call(function() return gear:IsEquipped(entry.Id) end) ~= true then
        Notify.Info(tip("notify.weapons.mine.notworn", { name = entry.Name }))
        return
    end
    if Tagged(data, "UnequipBlocked") then return Say(entry, "notify.weapons.mine.storyneeds") end

    OwnedUse.TakeOff(player, entry.Id)
    Notify.Success(tip("notify.weapons.mine.tookoff", { name = entry.Name }))
    Soon()
end

function MyWeapons.Drop(player, key)
    local entry, data = Fresh(player, key)
    if not entry then return end

    local why = Refusal(player, entry, data, "Drop")
    if why then return Say(entry, why) end
    Done(entry, Items.Drop(player, entry.Id, 1), "notify.weapons.mine.dropped")
end

function MyWeapons.Stash(player, key)
    local entry, data = Fresh(player, key)
    if not entry then return end

    local why = Refusal(player, entry, data, "Stash")
    if why then return Say(entry, why) end
    Done(entry, StashBox.Move(player, StashBox.Find(player, false), entry.Id, 1), "notify.weapons.mine.stashed")
end

function MyWeapons.Sell(player, key)
    local entry, data, system = Fresh(player, key)
    if not entry then return end

    local why = Refusal(player, entry, data, "Sell")
    if why then return Say(entry, why) end

    Items.ReturnMods(player, data)
    local worth = Inventory.Worth(player, data)
    local sold = Take(system, player, entry.Id, 1)
    local sum = worth * sold
    if sum > 0 then
        Try("Weapon sale", function() system:GiveItem(player, MarketSystem.Money(), sum) end)
    end
    Done(entry, sold, "notify.weapons.mine.sold", { eddies = Inventory.Comma(sum) })
end

function MyWeapons.Remove(player, key)
    local entry, data, system = Fresh(player, key)
    if not entry then return end

    local why = Refusal(player, entry, data, "Remove")
    if why then return Say(entry, why) end

    Items.ReturnMods(player, data)
    Done(entry, Take(system, player, entry.Id, 1), "notify.weapons.mine.removed")
end

local function GiveRecord(player, system, tdbid)
    local copy = tdbid and Safe.Call(function() return ItemID.FromTDBID(tdbid) end)
    if not copy then return nil end
    if Safe.Call(function() return system:GiveItem(player, copy, 1) end) ~= true then return nil end
    return copy
end

local function CopyParts(player, system, data, made, copy)
    local bench = Bench()
    if not bench then return end

    for _, part in ipairs(Parts(data)) do
        local slot = part.Slot
        if Safe.Call(function() return made:HasAttachmentSlot(slot) end) == true then
            local there = PartIn(made, slot)
            if not Valid(there) or not SameRecord(there, part.Id) then
                local spare = GiveRecord(player, system, Safe.Call(function() return part.Id.id end))
                if spare then
                    local request = InstallItemPart.new()
                    request:Set(player, copy, spare, slot)
                    Queue(bench, request, "Copy attachment")
                end
            end
        end
    end
end

function MyWeapons.Duplicate(player, key, held)
    local entry, data, system = Fresh(player, key)
    if not entry then return end
    if entry.Story and not held then
        Notify.Warning(tip("notify.weapons.mine.holdcopy", { name = entry.Name }))
        return
    end

    local copy = GiveRecord(player, system, Safe.Call(function() return entry.Id.id end))
    local made = copy and Safe.Call(function() return system:GetItemData(player, copy) end)
    if not made then
        Notify.Error(tip("notify.weapons.mine.copyfailed", { name = entry.Name }))
        return
    end

    if entry.Tier >= 0 then Arsenal.QueueTier(player, made, entry.Tier, false) end
    Try("Copy attachments", CopyParts, player, system, data, made, copy)
    Notify.Success(tip("notify.weapons.mine.copied", { name = entry.Name }))
    Soon()
end

function MyWeapons.SetTier(player, key, tier)
    local entry, data = Fresh(player, key)
    if not entry then return end

    tier = Math.Clamp(math.floor(tonumber(tier) or 0), 0, MyWeapons.MAX_TIER)
    if not Arsenal.QueueTier(player, data, tier, false) then return Say(entry, "notify.weapons.mine.failed") end
    Notify.Success(tip("notify.weapons.mine.tier", { name = entry.Name, tier = MyWeapons.TierName(tier) }))
    Soon(TIER_SOON)
end

function MyWeapons.TakePart(player, key, index)
    if s_Off then return end

    local entry, data, system = Fresh(player, key)
    local part = MyWeapons.PartsFor == key and MyWeapons.Parts[index] or nil
    if not entry or not part then return end

    local fitted = PartIn(data, part.Slot)
    local bench = Bench()
    if not Valid(fitted) or not bench then
        Soon(0)
        return
    end

    s_Off = {
        Weapon = entry.Id,
        Part = fitted,
        Slot = part.Slot,
        Name = part.Name,
        Had = Safe.Call(function() return system:GetItemQuantity(player, fitted) end) or 0,
        Due = os.clock() + PART_CHECK
    }
    local request = RemoveItemPart.new()
    request:Set(player, entry.Id, part.Slot)
    if not Queue(bench, request, "Take off attachment") then s_Off = nil end
end

local function CheckOff(player, now)
    if now < s_Off.Due then return end

    local off = s_Off
    s_Off = nil
    local system = Transactions()
    local data = system and player and Safe.Call(function() return system:GetItemData(player, off.Weapon) end)
    if not data then return end

    local there = PartIn(data, off.Slot)
    if Valid(there) and KeyOf(there) == KeyOf(off.Part) then
        Notify.Warning(tip("notify.weapons.mine.stuck", { name = off.Name }))
        return
    end
    if (Safe.Call(function() return system:GetItemQuantity(player, off.Part) end) or 0) <= off.Had then
        Try("Return attachment", function() system:GiveItem(player, off.Part, 1) end)
    end
    Notify.Success(tip("notify.weapons.mine.tookoff", { name = off.Name }))
    Soon(0)
end

function MyWeapons.Update(player, now)
    now = now or os.clock()
    if s_Off then Try("Attachment check", CheckOff, player, now) end
    if not player or not s_Watch:Active(now) or now < s_Next then return end
    Try("My weapons", Refresh, player, now)
end

function MyWeapons.Reset()
    s_Next = 0
    s_All = {}
    s_ByKey = {}
    s_PickKey = nil
    s_Off = nil
    s_Visible = {}
    s_VisibleFor = nil
    MyWeapons.Ready = false
    MyWeapons.Why = nil
    MyWeapons.Slots = { false, false, false }
    MyWeapons.Parts = {}
    MyWeapons.Details = {}
    MyWeapons.PartsFor = nil
    MyWeapons.Closed = nil
    MyWeapons.Version = MyWeapons.Version + 1
end

return MyWeapons
