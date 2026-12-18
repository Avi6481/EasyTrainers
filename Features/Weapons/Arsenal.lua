local Safe = require("Core/Safe")
local Group = require("Core/Group")
local Catalog = require("Features/Weapons/Catalog")
local GameText = require("Utils/GameText")
local Inventory = require("Utils/Inventory")
local Items = require("Utils/Items")
local Math = require("Utils/Math")
local Notify = require("Utils/Notify")
local Player = require("Utils/Player")
local Records = require("Utils/Records")
local Weapon = require("Utils/Weapon")

local Arsenal = {
    Action = "Add",
    Quantity = 1,
    GiveTier = -1,
    EmptyMods = false,
    Ready = false,
    Changes = 0,
    OwnedVersion = 0,
    Kinds = 0,
    Copies = 0,
    IconicOwned = 0,
    WallOwned = 0,
    Hands = false,
    Slots = { false, false, false, false }
}

Arsenal.ACTIONS = { "Add", "Remove", "Drop", "DropMine" }
Arsenal.SLOTS = 4
Arsenal.MAX_QUANTITY = 50
Arsenal.MAX_TIER = 10

local WATCH_TIME = 1
local OWNED_REFRESH = 1
local STATS_REFRESH = 0.5
local STAT_KEYS = { "Damage", "Pellets", "FireRate", "Magazine", "Reload", "Range", "CritChance", "Headshot" }
local TIER_KEYS = {
    "Common", "CommonPlus", "Uncommon", "UncommonPlus", "Rare", "RarePlus",
    "Epic", "EpicPlus", "Legendary", "LegendaryPlus", "LegendaryPlusPlus"
}
local TIER_DELAY = 0.3
local TIER_RECHECK = 1.2
local TIER_BATCH = 25

local Try = Safe.Tracker()

local s_Owned = {}
local s_Watch = Group.Watch(WATCH_TIME)
local s_NextOwned = 0
local s_NextStats = 0
local s_HandsKey = nil
local s_HandsCatalog = nil
local s_Focus = nil
local s_Stats = nil
local s_StatsFor = nil
local s_StatsSignature = nil
local s_Names = {}
local s_Tags = {}
local s_TierJobs = {}
local s_SummaryKey = nil
local s_Summary = ""

local function Quantity()
    return Math.Quantity(Arsenal.Quantity, Arsenal.MAX_QUANTITY)
end

local function EnsureCatalog()
    if not Catalog.Loaded then Catalog.Load() end
end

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

local function Refuse(player)
    local why = Player.NotV(player)
    if why then Notify.Warning(L(why)) end
    return why ~= nil
end

function Arsenal.Watch()
    s_Watch:Touch()
end

function Arsenal.Removing()
    return Arsenal.Action == "Remove"
end

function Arsenal.Dropping()
    return Arsenal.Action == "Drop" or Arsenal.Action == "DropMine"
end

function Arsenal.Tier()
    local tier = math.floor(tonumber(Arsenal.GiveTier) or -1)
    if tier < 0 or tier > Arsenal.MAX_TIER then return -1 end
    return tier
end

function Arsenal.Summary()
    local count = Quantity()
    local key = Arsenal.Action .. count
    if key == s_SummaryKey then return s_Summary end

    s_SummaryKey = key
    if Arsenal.Action == "Drop" then
        s_Summary = tip("weapons.items.summary.drop", { count = count })
    elseif Arsenal.Action == "DropMine" then
        s_Summary = tip("weapons.items.summary.dropmine", { count = count })
    else
        s_Summary = (Arsenal.Removing() and "-" or "+") .. tostring(count)
    end
    return s_Summary
end

function Arsenal.Count(weapon)
    if not weapon then return 0 end
    return s_Owned[weapon.Id] or 0
end

function Arsenal.Focus(weapon)
    s_Focus = weapon
end

function Arsenal.Stats(weapon)
    if not weapon or s_StatsFor ~= weapon.Id or Arsenal.Count(weapon) == 0 then return nil end
    return s_Stats
end

local function Stat(data, kind)
    local value = Safe.Call(function() return data:GetStatValueByType(gamedataStatType[kind]) end)
    if type(value) == "number" then return value end
    return nil
end

local function TierQuality(tier)
    return math.min(math.floor(tier / 2), 4)
end

local function TierPlus(tier)
    return tier - (TierQuality(tier) * 2)
end

local function TierRight(data, tier)
    local quality, plus = Stat(data, "Quality"), Stat(data, "IsItemPlus")
    if not quality or not plus then return nil end
    return math.abs(quality - TierQuality(tier)) < 0.1 and math.abs(plus - TierPlus(tier)) < 0.1
end

local function ForceTier(player, data, tier)
    Try("Weapon tier", function() RPGManager.ForceItemTier(player, data, Tag(TIER_KEYS[tier + 1])) end)
end

local function AddSaved(stats, id, kind, value)
    Try("Weapon tier stat", function()
        stats:AddSavedModifier(id, RPGManager.CreateStatModifier(gamedataStatType[kind], gameStatModifierType.Additive, value))
    end)
end

local function SetTier(player, data, tier)
    if TierRight(data, tier) ~= false then return end

    local stats = Game.GetStatsSystem()
    local id = Safe.Call(function() return data:GetStatsObjectID() end)
    if not stats or not id then return end

    if Tagged(data, "IconicWeapon") then
        Try("Iconic tier", function()
            stats:RemoveAllModifiers(id, gamedataStatType.WasItemUpgraded, true)
            stats:AddSavedModifier(id, RPGManager.CreateStatModifier(gamedataStatType.WasItemUpgraded, gameStatModifierType.Additive, tier))
        end)
    else
        ForceTier(player, data, tier)
    end
    if TierRight(data, tier) ~= false then return end

    local quality = TierQuality(tier) - (Stat(data, "Quality") or TierQuality(tier))
    local plus = TierPlus(tier) - (Stat(data, "IsItemPlus") or TierPlus(tier))
    if math.abs(quality) > 0.01 then AddSaved(stats, id, "Quality", quality) end
    if math.abs(plus) > 0.01 then AddSaved(stats, id, "IsItemPlus", plus) end
end

function Arsenal.QueueTier(player, data, tier, drop)
    local id = data and Safe.Call(function() return data:GetID() end)
    if not id or not tier or tier < 0 then return false end

    tier = math.min(math.floor(tier), Arsenal.MAX_TIER)
    if not Tagged(data, "IconicWeapon") then ForceTier(player, data, tier) end
    -- the game resets an iconic's tier right after it's added, set it a moment later or tier 5++ came in as 1++
    table.insert(s_TierJobs, { Id = id, Tier = tier, Due = os.clock() + TIER_DELAY, Checked = false, Drop = drop == true })
    return true
end

function Arsenal.TierWaiting()
    return #s_TierJobs > 0
end

function Arsenal.Tick(player, now)
    if #s_TierJobs == 0 then return end
    player = Player.Main() or player
    if not player then return end
    now = now or os.clock()

    local system = Game.GetTransactionSystem()
    local left, picks, done = {}, {}, 0
    for _, job in ipairs(s_TierJobs) do
        if done >= TIER_BATCH or now < job.Due then
            table.insert(left, job)
        else
            done = done + 1
            local data = system and Safe.Call(function() return system:GetItemData(player, job.Id) end)
            if data then
                SetTier(player, data, job.Tier)
                if not job.Checked then
                    job.Checked = true
                    job.Due = now + TIER_RECHECK
                    table.insert(left, job)
                elseif job.Drop then
                    table.insert(picks, { Id = job.Id, Count = 1 })
                end
            end
        end
    end

    s_TierJobs = left
    if #picks > 0 then Items.DropMany(player, picks) end
end

local function EmptyMods(player, data)
    local system = Game.GetTransactionSystem()
    local itemID = Safe.Call(function() return data:GetID() end)
    local slots = Safe.Call(function() return RPGManager.GetModsSlotIDs(data:GetItemType()) end)
    local parts = Safe.Call(function() return data:GetItemParts() end)
    if not system or not itemID or type(slots) ~= "table" or type(parts) ~= "table" then return end

    local mods = {}
    for _, slot in ipairs(slots) do mods[Records.Key(slot)] = true end
    for _, part in ipairs(parts) do
        local slot = Safe.Call(function() return InnerItemData.GetSlotID(part) end)
        local record = Safe.Call(function() return InnerItemData.GetStaticData(part) end)
        if slot and record and mods[Records.Key(slot)] and Safe.Call(function() return record:TagsContains(Tag("DummyPart")) end) == false then
            Try("Empty mod slot", function() system:RemovePart(player, itemID, slot) end)
        end
    end
end

local function GiveCopies(player, weapon, count, drop)
    local system = Game.GetTransactionSystem()
    local tier = Arsenal.Tier()
    local copies = {}
    for _ = 1, count do
        local copy = Items.GiveCopy(player, weapon.Id)
        if copy then
            local data = system and Safe.Call(function() return system:GetItemData(player, copy) end)
            local waiting = false
            if data then
                if tier >= 0 then waiting = Arsenal.QueueTier(player, data, tier, drop) end
                if Arsenal.EmptyMods then EmptyMods(player, data) end
            end
            table.insert(copies, { Id = copy, Waiting = waiting })
        end
    end
    return copies
end

local function GiveWeapon(player, weapon, count)
    if Arsenal.Tier() < 0 and not Arsenal.EmptyMods then
        return Inventory.Give(weapon.Id, count) and count or 0
    end
    return #GiveCopies(player, weapon, count, false)
end

local function Removable(player, data)
    if Items.Keeps(player, data) then return false end
    -- keeps only checks cyberware for in use, remove was deleting the gun v had equipped on one press
    return not Items.InUse(player, data)
end

local function Take(player, data, count)
    local system = Game.GetTransactionSystem()
    local id = Safe.Call(function() return data:GetID() end)
    local have = Safe.Call(function() return data:GetQuantity() end) or 1
    local take = math.min(count, have)
    if not system or not id or take <= 0 then return 0 end

    Items.ReturnMods(player, data)
    if Safe.Call(function() return system:RemoveItem(player, id, take) end) == true then return take end
    return 0
end

local function RemoveCounts(player, counts)
    local removed, kept = 0, 0
    local taken = {}
    for _, data in ipairs(Inventory.List(player)) do
        local record = Items.Record(data)
        local left = record and ((counts[record] or 0) - (taken[record] or 0)) or 0
        if left > 0 then
            if Removable(player, data) then
                local take = Take(player, data, left)
                taken[record] = (taken[record] or 0) + take
                removed = removed + take
            else
                kept = kept + 1
            end
        end
    end
    return removed, kept
end

function Arsenal.Remove(player, weapon, count)
    return RemoveCounts(player, { [weapon.Id] = count or 1 })
end

local function Owned(player)
    local owned = {}
    local slots = {}
    local kinds, copies, iconic, wall = 0, 0, 0, 0
    for record, quantity in pairs(Inventory.Counts(player)) do
        local weapon = Catalog.ByRecord[record]
        if weapon then
            owned[record] = quantity
            kinds = kinds + 1
            copies = copies + quantity
            if weapon.Iconic then iconic = iconic + 1 end
            if weapon.Wall and not slots[weapon.Slot] then
                slots[weapon.Slot] = true
                wall = wall + 1
            end
        end
    end

    local changed = not Arsenal.Ready or kinds ~= Arsenal.Kinds or copies ~= Arsenal.Copies
        or iconic ~= Arsenal.IconicOwned or wall ~= Arsenal.WallOwned
    s_Owned = owned
    Arsenal.Kinds = kinds
    Arsenal.Copies = copies
    Arsenal.IconicOwned = iconic
    Arsenal.WallOwned = wall
    Arsenal.Ready = true
    if changed then Arsenal.OwnedVersion = Arsenal.OwnedVersion + 1 end
end

local function NameOf(record)
    local name = s_Names[record]
    if name then return name end

    name = GameText.RecordName(TweakDB:GetRecord(record), record)
    s_Names[record] = name
    return name
end

local function Entry(record, previous)
    local weapon = Catalog.ByRecord[record]
    if previous and previous.Record == record and previous.Weapon == weapon then return previous end
    return { Record = record, Weapon = weapon, Name = weapon and weapon.Name or NameOf(record) }
end

local function EquipData(player)
    local container = Game.GetScriptableSystemsContainer()
    local system = container and container:Get("EquipmentSystem")
    return system and system:GetPlayerData(player) or nil
end

local function SlotRecord(data, index)
    local item = Safe.Call(function() return data:GetItemInEquipSlot(gamedataEquipmentArea.Weapon, index) end)
    local hash = item and Safe.Call(function() return item.id.hash end)
    if not item or hash == 0 then return nil end
    return Safe.Call(function() return TDBID.ToStringDEBUG(item.id) end)
end

local function Loadout(player)
    local data = EquipData(player)
    for index = 1, Arsenal.SLOTS do
        local record = data and SlotRecord(data, index - 1)
        Arsenal.Slots[index] = record and record ~= "" and Entry(record, Arsenal.Slots[index] or nil) or false
    end
end

local function Hands()
    local hand = Weapon.Right
    if hand.Key == s_HandsKey and s_HandsCatalog == Catalog.Version then return end
    s_HandsKey = hand.Key
    s_HandsCatalog = Catalog.Version
    Arsenal.Hands = hand.Record and Entry(hand.Record, Arsenal.Hands or nil) or false
end

local function Sync(player, now)
    s_NextOwned = now + OWNED_REFRESH
    Try("Weapon inventory", Owned, player)
    Try("Weapon loadout", Loadout, player)
end

function Arsenal.Refresh(player)
    if not player then return end
    Sync(player, os.clock())
    s_NextStats = 0
end

local function StatOf(system, id, kind)
    local value = Safe.Call(function() return system:GetStatValue(id, gamedataStatType[kind]) end)
    if type(value) == "number" then return value end
    return nil
end

local function StatsID(player, weapon)
    local hand = Weapon.Right
    if hand.Record == weapon.Id and hand.StatsID then return hand.StatsID end

    local data = Inventory.Find(player, weapon.Id)
    return data and data:GetStatsObjectID() or nil
end

local function Read(player, weapon)
    local system = Game.GetStatsSystem()
    local id = system and StatsID(player, weapon)
    if not id then return nil end

    local cycle = StatOf(system, id, "CycleTime")
    local stats = {
        Damage = StatOf(system, id, "DamagePerHit"),
        Pellets = math.max(1, StatOf(system, id, "ProjectilesPerShot") or 1),
        FireRate = (cycle and cycle > 0) and (1 / cycle) or nil,
        Magazine = StatOf(system, id, "MagazineCapacity"),
        Reload = StatOf(system, id, "ReloadTime"),
        Range = StatOf(system, id, "EffectiveRange"),
        CritChance = StatOf(system, id, "CritChance"),
        Headshot = StatOf(system, id, "HeadshotDamageMultiplier")
    }
    if stats.Damage and stats.FireRate then stats.DPS = stats.Damage * stats.FireRate * stats.Pellets end
    return stats
end

local function Signature(stats)
    if not stats then return "" end

    local parts = {}
    for index, key in ipairs(STAT_KEYS) do parts[index] = string.format("%.2f", stats[key] or -1) end
    return table.concat(parts, "|")
end

local function Stats(player, now)
    local weapon = s_Focus
    if not weapon then return end
    if weapon.Id ~= s_StatsFor then s_NextStats = 0 end
    if now < s_NextStats then return end
    s_NextStats = now + STATS_REFRESH

    local stats = (s_Owned[weapon.Id] or 0) > 0 and Read(player, weapon) or nil
    local signature = Signature(stats)
    if weapon.Id == s_StatsFor and signature == s_StatsSignature then return end

    s_Stats = stats
    s_StatsFor = weapon.Id
    s_StatsSignature = signature
end

function Arsenal.Update(player, now)
    now = now or os.clock()
    if not s_Watch:Active(now) or not player or not Catalog.Loaded then return end

    if s_Focus and not s_Focus.Resolved then Try("Weapon details", Catalog.Resolve, s_Focus) end
    if now >= s_NextOwned then Sync(player, now) end
    Try("Weapon in hands", Hands)
    Try("Weapon stats", Stats, player, now)
end

local function DropFresh(player, weapon, count)
    if Player.InVehicle(player) then return Notify.Warning(L("notify.items.drop.vehicle")) end

    local picks, waiting = {}, 0
    for _, copy in ipairs(GiveCopies(player, weapon, count, true)) do
        if copy.Waiting then
            waiting = waiting + 1
        else
            table.insert(picks, { Id = copy.Id, Count = 1 })
        end
    end

    local dropped = #picks > 0 and Items.DropMany(player, picks) or 0
    if dropped + waiting <= 0 then return Notify.Warning(tip("notify.weapons.dropfailed", { name = weapon.Name })) end
    Notify.Success(tip("notify.weapons.dropped", { name = weapon.Name, count = dropped + waiting }))
end

local function DropMine(player, weapon, count)
    if Player.InVehicle(player) then return Notify.Warning(L("notify.items.drop.vehicle")) end

    local picks, left, why = {}, count, "notify.weapons.donthave"
    for _, data in ipairs(Inventory.List(player)) do
        if left <= 0 then break end
        if Items.Record(data) == weapon.Id then
            local refusal = Items.Keeps(player, data) and "notify.items.drop.quest" or Items.DropRefusal(player, data)
            local id = Safe.Call(function() return data:GetID() end)
            if refusal then
                why = refusal
            elseif id then
                local take = math.min(left, Safe.Call(function() return data:GetQuantity() end) or 1)
                table.insert(picks, { Id = id, Count = take })
                left = left - take
            end
        end
    end

    local dropped, refusal = 0, nil
    if #picks > 0 then dropped, refusal = Items.DropMany(player, picks) end
    if dropped <= 0 then
        return Notify.Warning(tip("notify.weapons.why", { name = weapon.Name, reason = L(refusal or why) }))
    end
    Notify.Success(tip("notify.weapons.dropped", { name = weapon.Name, count = dropped }))
end

local function RemoveOne(player, weapon, count)
    local removed, kept = Arsenal.Remove(player, weapon, count)
    if removed > 0 then
        Notify.Success(tip("notify.weapons.removed", { name = weapon.Name, count = removed }))
    elseif kept > 0 then
        Notify.Info(tip("notify.weapons.kept", { name = weapon.Name }))
    else
        Notify.Info(tip("notify.weapons.notowned", { name = weapon.Name }))
    end
end

function Arsenal.Apply(player, weapon)
    if Refuse(player) then return end

    local count = Quantity()
    if Arsenal.Action == "Drop" then
        DropFresh(player, weapon, count)
    elseif Arsenal.Action == "DropMine" then
        DropMine(player, weapon, count)
    elseif Arsenal.Removing() then
        RemoveOne(player, weapon, count)
    else
        local given = GiveWeapon(player, weapon, count)
        if given > 0 then
            Notify.Success(tip("notify.weapons.added", { name = weapon.Name, count = given }))
        else
            Notify.Error(tip("notify.weapons.addfailed", { name = weapon.Name }))
        end
    end
    Arsenal.Refresh(player)
end

function Arsenal.ApplyAll(player, weapons)
    if Refuse(player) or Arsenal.Dropping() then return end
    if not weapons or #weapons == 0 then
        Notify.Info(L("notify.weapons.nothingshown"))
        return
    end

    local count = Quantity()
    local removing = Arsenal.Removing()
    local done, failed = 0, 0
    if removing then
        local counts = {}
        for _, weapon in ipairs(weapons) do counts[weapon.Id] = count end
        done = RemoveCounts(player, counts)
    else
        for _, weapon in ipairs(weapons) do
            local given = GiveWeapon(player, weapon, count)
            if given > 0 then
                done = done + given
            else
                failed = failed + 1
            end
        end
    end

    Arsenal.Refresh(player)
    Arsenal.Changes = Arsenal.Changes + 1
    Notify.Bulk("notify.weapons.", removing, done, failed)
end

local function GiveEach(player, weapons)
    local given = 0
    for _, weapon in ipairs(weapons) do
        if GiveWeapon(player, weapon, 1) > 0 then given = given + 1 end
    end
    Items.GiveBackPistol(player)
    Arsenal.Refresh(player)
    Arsenal.Changes = Arsenal.Changes + 1
    return given
end

local function BySlot(first, second)
    return first.Slot < second.Slot
end

function Arsenal.GiveWall(player)
    EnsureCatalog()
    local best = {}
    for _, weapon in ipairs(Catalog.Wall) do
        local held = best[weapon.Slot]
        if not held or #weapon.Id < #held.Id then best[weapon.Slot] = weapon end
    end

    local list = {}
    for _, weapon in pairs(best) do table.insert(list, weapon) end
    table.sort(list, BySlot)
    return GiveEach(player, list)
end

function Arsenal.GiveIconic(player)
    EnsureCatalog()
    return GiveEach(player, Catalog.Iconic)
end

function Arsenal.RemoveAll(player)
    local removed = 0
    for _, data in ipairs(Inventory.List(player)) do
        local id = Safe.Call(function() return data:GetID() end)
        -- arm cyberware counts as a weapon to the game, remove all was deleting mantis blades, gorilla arms and monowire
        if id and Safe.Call(function() return RPGManager.IsItemWeapon(id) end) == true and not Tagged(data, "Cyberware")
            and not Items.Keeps(player, data) then
            removed = removed + Take(player, data, Safe.Call(function() return data:GetQuantity() end) or 1)
        end
    end

    Items.GiveBackPistol(player)
    Arsenal.Refresh(player)
    Arsenal.Changes = Arsenal.Changes + 1
    return removed
end

function Arsenal.Reset()
    s_Owned = {}
    s_NextOwned = 0
    s_NextStats = 0
    s_HandsKey = nil
    s_HandsCatalog = nil
    s_Focus = nil
    s_Stats = nil
    s_StatsFor = nil
    s_StatsSignature = nil
    s_TierJobs = {}
    Arsenal.Ready = false
    Arsenal.Kinds = 0
    Arsenal.Copies = 0
    Arsenal.IconicOwned = 0
    Arsenal.WallOwned = 0
    Arsenal.Hands = false
    Arsenal.Slots = { false, false, false, false }
    Arsenal.OwnedVersion = Arsenal.OwnedVersion + 1
    Arsenal.Changes = Arsenal.Changes + 1
end

return Arsenal
