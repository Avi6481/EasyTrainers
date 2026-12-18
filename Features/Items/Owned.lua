local Safe = require("Core/Safe")
local Group = require("Core/Group")
local GameText = require("Utils/GameText")
local Inventory = require("Utils/Inventory")
local Items = require("Utils/Items")
local Math = require("Utils/Math")
local Notify = require("Utils/Notify")
local Player = require("Utils/Player")
local StashBox = require("Features/Items/StashBox")
local OwnedUse = require("Features/Items/OwnedUse")

local Owned = {
    Mine = { Action = 1, Amount = 1, Tier = 1, Sort = 1, HideEquipped = false },
    Box = { Action = 2, Amount = 3, Tier = 1, Sort = 1 }
}

Owned.MINE = 1
Owned.BOX = 2
Owned.JOBS = { "Details", "Use", "Drop", "Remove", "Stash", "Sell" }
Owned.BOX_JOBS = { "Details", "TakeOut", "Unstash" }
Owned.AMOUNTS = { "one", "ten", "all" }
Owned.TIERS = { "any", "iconic", "tier5", "tier4", "tier3", "tier2", "tier1" }
Owned.SORTS = { "name", "tier", "newest", "count", "weight", "value" }
Owned.GROUPS = { "weapons", "consumables", "grenades", "clothing", "cyberware", "quickhacks", "mods", "crafting", "junk", "readables", "misc" }

local DEFAULT_ACTIONS = { 1, 2 }
local STASH_JOB = 5
local GONE = "notify.items.owned.why.gone"
local TOO_FAR = "notify.items.stash.toofar"
local REMOVES = { Remove = true, Sell = true, Unstash = true }
local ICONIC_TIER = 2
local AMOUNT_COUNTS = { 1, 10, math.huge }
local REFRESH = 3
local LATER = 0.5
local WATCH_TIME = 1
local MAX_TIER_NAME = 10
local MAX_SCORE = 999999999

local GROUP_INDEX = {}
for index, key in ipairs(Owned.GROUPS) do GROUP_INDEX[key] = index end

local HOTKEY_KINDS = { Gad_Grenade = true, Con_Inhaler = true, Con_Injector = true }
local CYBERWARE_KINDS = {
    Cyb_Launcher = true, Cyb_MantisBlades = true, Cyb_NanoWires = true, Cyb_StrongArms = true, Cyberware = true,
    Cyb_Ability = true, Cyb_HealingAbility = true, CyberwareStatsShard = true, CyberwareUpgradeShard = true
}
local CLOTHING_KINDS = { Clo_Face = true, Clo_Feet = true, Clo_Head = true, Clo_InnerChest = true, Clo_Legs = true, Clo_OuterChest = true, Clo_Outfit = true }
local CRAFTING_KINDS = { Gen_CraftingMaterial = true, Grenade_Core = true, GrenadeDelivery = true }
local MOD_CATEGORIES = { Part = true, WeaponMod = true }
local JUNK_KINDS = { Gen_Junk = true, Gen_Jewellery = true }
local READABLE_KINDS = { Gen_Readable = true, Gen_DataBank = true }
local SHOTGUNS = { Wea_Shotgun = true, Wea_ShotgunDual = true }
local MOD_KINDS = {
    Prt_Mod = true, Prt_RangedMod = true, Prt_PowerMod = true, Prt_TechMod = true, Prt_SmartMod = true, Prt_AR_SMG_LMGMod = true,
    Prt_HandgunMod = true, Prt_Precision_Sniper_RifleMod = true, Prt_ShotgunMod = true, Prt_MeleeMod = true, Prt_BladeMod = true,
    Prt_BluntMod = true, Prt_ThrowableMod = true, Prt_Scope = true, Prt_ShortScope = true, Prt_LongScope = true,
    Prt_TechSniperScope = true, Prt_PowerSniperScope = true, Prt_Muzzle = true, Prt_RifleMuzzle = true, Prt_HandgunMuzzle = true,
    Prt_FabricEnhancer = true, Prt_HeadFabricEnhancer = true, Prt_FaceFabricEnhancer = true, Prt_TorsoFabricEnhancer = true,
    Prt_OuterTorsoFabricEnhancer = true, Prt_PantsFabricEnhancer = true, Prt_BootsFabricEnhancer = true
}

local s_Static = {}
local s_Names = {}
local s_TierNames = {}

local function NewSide(settings, jobs)
    return {
        Settings = settings, Jobs = jobs, Entries = {}, Counts = {}, Lists = {}, Why = nil, Ready = false,
        Version = 0, Next = 0, Later = 0, Sig = nil, Scan = false, Focus = nil, Watch = Group.Watch(WATCH_TIME)
    }
end

local s_Sides = { NewSide(Owned.Mine, Owned.JOBS), NewSide(Owned.Box, Owned.BOX_JOBS) }

local function Name(text)
    local name = s_Names[text]
    if not name then
        name = CName.new(text)
        s_Names[text] = name
    end
    return name
end

local function Tagged(data, tag)
    return Safe.Call(function() return data:HasTag(Name(tag)) end) == true
end

local function Fix(settings, key, count)
    settings[key] = Math.Clamp(math.floor(tonumber(settings[key]) or 1), 1, count)
end

local function FixAll()
    for index, side in ipairs(s_Sides) do
        Fix(side.Settings, "Action", #side.Jobs)
        Fix(side.Settings, "Amount", #Owned.AMOUNTS)
        Fix(side.Settings, "Tier", #Owned.TIERS)
        Fix(side.Settings, "Sort", #Owned.SORTS)
        if index == Owned.MINE then side.Settings.HideEquipped = side.Settings.HideEquipped == true end
    end
end

function Owned.Initialize()
    FixAll()
    StashBox.Initialize()
end

function Owned.Settings(index)
    return s_Sides[index].Settings
end

function Owned.Job(index)
    local side = s_Sides[index]
    return side.Jobs[side.Settings.Action] or side.Jobs[1]
end

function Owned.Amount(index)
    return AMOUNT_COUNTS[s_Sides[index].Settings.Amount] or 1
end

function Owned.IconicShown(index)
    return s_Sides[index].Settings.Tier == ICONIC_TIER
end

function Owned.PutIn()
    Owned.Mine.Action = STASH_JOB
end

function Owned.Watch(index)
    local side = s_Sides[index]
    local now = os.clock()
    if side.Watch:Expired(now) then
        side.Next = 0
        side.Scan = true
    end
    side.Watch:Touch(now)
end

function Owned.Touch(index, later)
    local side = s_Sides[index]
    side.Next = 0
    if later then side.Later = os.clock() + LATER end
end

function Owned.Focus(index, entry)
    s_Sides[index].Focus = entry
end

function Owned.Why(index)
    return s_Sides[index].Why
end

function Owned.Ready(index)
    return s_Sides[index].Ready
end

function Owned.Count(index, group)
    return s_Sides[index].Counts[group] or 0
end

function Owned.List(index, group)
    return s_Sides[index].Lists[group] or {}
end

function Owned.GroupKey(group)
    return Owned.GROUPS[group]
end

function Owned.TierName(tier)
    if not tier or tier < 0 then return "" end
    tier = math.min(tier, MAX_TIER_NAME)
    local name = s_TierNames[tier]
    if not name then
        name = L("items.owned.tiers.t" .. tier)
        s_TierNames[tier] = name
    end
    return name
end

function Owned.SlotName(slot)
    if slot and slot >= 0 and slot < 3 then return tip("items.owned.marks.slot", { slot = slot + 1 }) end
    if slot and slot >= 3 and slot < 6 then return tip("items.owned.marks.slotleft", { slot = slot - 2 }) end
    return L("items.owned.marks.equipped")
end

local function GroupOf(data, kind, id)
    local category = Safe.Call(function() return RPGManager.GetItemCategory(id).value end) or ""
    if CYBERWARE_KINDS[kind] or category == "Cyberware" then return "cyberware" end
    if kind:find("^Wea_") or category == "Weapon" then return "weapons" end
    if kind == "Gad_Grenade" then return "grenades" end
    if kind == "Prt_Program" then return "quickhacks" end
    if CLOTHING_KINDS[kind] or category == "Clothing" then return "clothing" end
    if CRAFTING_KINDS[kind] or Tagged(data, "CraftingPart") then return "crafting" end
    if category == "Consumable" then return "consumables" end
    if MOD_CATEGORIES[category] or MOD_KINDS[kind] then return "mods" end
    if JUNK_KINDS[kind] then return "junk" end
    if READABLE_KINDS[kind] then return "readables" end
    return "misc"
end

local function Title(player, record, kind)
    local name = GameText.RecordName(record, nil)
    if name or kind ~= "Gen_Readable" then return name end

    local key = Safe.Call(function() return UIItemsHelper.GetShardName(record, player:GetGame()) end)
        or Safe.Call(function() return UIItemsHelper.GetShardName(record) end)
    local shard = key and key ~= "" and GameText.Get(key, nil)
    return shard or L("items.owned.shard")
end

local function Static(player, data, id)
    local key = Safe.Call(function() return tostring(id.id.hash) .. ":" .. tostring(id.id.length) end)
    if not key then return nil end

    local info = s_Static[key]
    if info then return info end

    local record = Safe.Call(function() return TweakDB:GetRecord(id.id) end)
    local kind = Safe.Call(function() return data:GetItemType().value end) or ""
    info = {
        Key = key,
        Record = Safe.Call(function() return TDBID.ToStringDEBUG(id.id) end) or "",
        Kind = kind,
        Hidden = true
    }
    s_Static[key] = info
    if not record or Inventory.HiddenTags(data) then return info end

    info.Title = Title(player, record, kind)
    if not info.Title then return info end

    info.Hidden = false
    info.Order = info.Title:lower()
    info.Group = GroupOf(data, kind, id)
    info.Iconic = Items.IsIconic(data)
    info.Keycard = kind == "Gen_Keycard"
    return info
end

local function InUse(gear, kind, id)
    if not gear then return false end
    return Safe.Call(function()
        if HOTKEY_KINDS[kind] then return gear:IsItemInHotkey(id) end
        return gear:IsEquipped(id)
    end) == true
end

local function Stamp(data)
    local stamp = Safe.Call(function() return data:GetTimestamp() end)
    if not stamp then return 0 end
    return tonumber(Safe.Call(function() return GameTime.GetSeconds(stamp) end) or Safe.Call(function() return stamp.seconds end)) or 0
end

local function Score(player, entry, data, sort)
    if sort == "tier" then return entry.Tier + 1 end
    if sort == "newest" then return Stamp(data) end
    if sort == "count" then return entry.Count end
    if sort == "weight" then
        entry.Weight = Inventory.Weight(data)
        return Math.Round(entry.Weight * 100)
    end
    if sort == "value" then
        entry.Worth = Inventory.Worth(player, data)
        return entry.Worth
    end
    return 0
end

local function Entry(player, data, stored, gear, memory, sort)
    local id = Safe.Call(function() return data:GetID() end)
    local info = id and Static(player, data, id)
    if not info or info.Hidden then return nil end
    if Inventory.Preview(id) then return nil end

    local unique = Safe.Call(function() return info.Key .. ":" .. tostring(id.rngSeed) end) or info.Key
    if stored then StashBox.Restat(player, data, unique) end

    local entry = {
        Id = id,
        Key = unique,
        Info = info,
        Title = info.Title,
        Order = info.Order,
        Kind = info.Kind,
        Group = info.Group,
        Iconic = info.Iconic,
        Keycard = info.Keycard,
        Count = Safe.Call(function() return data:GetQuantity() end) or 1,
        Story = Items.IsQuest(data),
        Tier = Inventory.Tier(data, info.Kind),
        Worn = false,
        Slot = -1,
        Loved = Inventory.Favourite(memory, id),
        Weight = nil,
        Worth = nil,
        Details = nil
    }
    if not stored then
        entry.Worn = InUse(gear, info.Kind, id)
        if entry.Worn and entry.Group == "weapons" then entry.Slot = Safe.Call(function() return gear:GetSlotIndex(id) end) or -1 end
    end
    entry.Score = Math.Clamp(Score(player, entry, data, sort), 0, MAX_SCORE)
    return entry
end

local function Fits(settings, entry)
    local tier = settings.Tier
    if tier == ICONIC_TIER then
        if not entry.Iconic then return false end
    elseif tier > ICONIC_TIER then
        if entry.Tier < 0 or math.min(math.floor(entry.Tier / 2), 4) ~= 7 - tier then return false end
    end
    return not (settings.HideEquipped and entry.Worn)
end

local function Join(text, extra)
    if not extra or extra == "" then return text end
    if text == "" then return extra end
    return text .. "  " .. extra
end

local function TierMark(entry)
    local name = Owned.TierName(entry.Tier)
    if not entry.Iconic then return name end
    if name == "" then return L("items.owned.marks.iconic") end
    return tip("items.owned.marks.iconictier", { tier = name:match("%s(.+)$") or name })
end

local function Mark(entry)
    if entry.Worn then
        if entry.Group == "weapons" then return Owned.SlotName(entry.Slot) end
        return L("items.owned.marks.equipped")
    end
    if entry.Story then return L("items.owned.marks.quest") end
    return ""
end

local function Badge(entry, sort)
    local text = Mark(entry)
    if entry.Count > 1 then text = Join(text, "x" .. Inventory.Comma(entry.Count)) end
    if sort == "weight" then return Join(text, tip("items.owned.marks.weight", { value = GameText.Number(entry.Weight or 0) })) end
    if sort == "value" then return Join(text, tip("items.owned.marks.eddies", { value = Inventory.Comma(entry.Worth or 0) })) end
    return Join(text, TierMark(entry))
end

local function ByScore(first, second)
    if first.Score ~= second.Score then return first.Score > second.Score end
    if first.Order ~= second.Order then return first.Order < second.Order end
    return first.Key < second.Key
end

local function Build(side)
    local sort = Owned.SORTS[side.Settings.Sort]
    side.Counts = {}
    side.Lists = {}
    for index = 1, #Owned.GROUPS do
        side.Counts[index] = 0
        side.Lists[index] = {}
    end

    for _, entry in ipairs(side.Entries) do
        if Fits(side.Settings, entry) then
            local group = GROUP_INDEX[entry.Group] or #Owned.GROUPS
            side.Counts[group] = side.Counts[group] + 1
            entry.Badge = Badge(entry, sort)
            table.insert(side.Lists[group], entry)
        end
    end
    for _, list in ipairs(side.Lists) do table.sort(list, ByScore) end
end

local function Read(player, index)
    FixAll()
    local side = s_Sides[index]
    local owner = player
    side.Entries = {}
    side.Focus = nil
    side.Why = Player.NotV(player)
    if not side.Why and index == Owned.BOX then
        owner = StashBox.Find(player, side.Scan)
        if not owner then side.Why = TOO_FAR end
    end
    side.Scan = false

    if not side.Why then
        local stored = index == Owned.BOX
        local gear = not stored and Safe.Call(function() return EquipmentSystem.GetData(player) end) or nil
        local memory = Inventory.Memory()
        local sort = Owned.SORTS[side.Settings.Sort]
        for _, data in ipairs(Inventory.List(owner)) do
            local entry = Entry(player, data, stored, gear, memory, sort)
            if entry then table.insert(side.Entries, entry) end
        end
    end

    Build(side)
    side.Ready = true
    side.Version = side.Version + 1
end

local function Signature(settings)
    return settings.Tier * 100 + settings.Sort * 10 + (settings.HideEquipped and 1 or 0)
end

local function Rate(data, record)
    local rate = tonumber(Safe.Call(function() return data:GetStatValueByType(gamedataStatType.AttacksPerSecond) end)) or 0
    local pellets = tonumber(Safe.Call(function() return data:GetStatValueByType(gamedataStatType.ProjectilesPerShot) end)) or 0
    local divide = Safe.Call(function() return TweakDB:GetFlat(record .. ".divideAttacksByPelletsOnUI") end) == true
    if pellets > 0 and divide then return rate / pellets end
    return rate
end

local function Damage(data, kind)
    local function Stat(stat)
        return Math.Round(tonumber(Safe.Call(function() return data:GetStatValueByType(gamedataStatType[stat]) end)) or 0)
    end

    if Tagged(data, "Melee") then return tostring(Stat("EffectiveDamagePerHit")) end
    local text = tostring(Stat("EffectiveDamagePerHitMin")) .. " - " .. tostring(Stat("EffectiveDamagePerHitMax"))
    local pellets = Stat("ProjectilesPerShot")
    if pellets > 1 and SHOTGUNS[kind] then return text .. " x" .. tostring(pellets) end
    return text
end

function Owned.Owner(player, index)
    if index == Owned.BOX then return StashBox.Find(player, false) end
    return player
end

function Owned.Details(player, index, entry)
    if entry.Details then return entry.Details end

    local owner = Owned.Owner(player, index)
    local data = owner and Safe.Call(function() return Game.GetTransactionSystem():GetItemData(owner, entry.Id) end)
    local record = Safe.Call(function() return TweakDB:GetRecord(entry.Id.id) end)
    local details = { Type = nil, Description = "", Weight = 0, Worth = 0 }
    if record then
        local kind = Safe.Call(function() return record:ItemType():LocalizedType() end)
        details.Type = kind and GameText.FromName(kind, nil)
        if details.Type == GameText.MISSING then details.Type = nil end
        details.Description = GameText.RecordDescription(record)
    end
    if data then
        if entry.Group == "weapons" then
            details.Damage = Damage(data, entry.Kind)
            details.Dps = Math.Round(tonumber(Safe.Call(function() return data:GetStatValueByType(gamedataStatType.EffectiveDPS) end)) or 0)
            details.Rate = Rate(data, entry.Info.Record)
        end
        details.Weight = Inventory.Weight(data)
        details.Worth = Inventory.Worth(player, data)
    end
    entry.Details = details
    return details
end

function Owned.Numbers(entry)
    local details = entry.Details
    local rows = {}
    if details and details.Damage then
        table.insert(rows, { Key = "damage", Value = details.Damage })
        table.insert(rows, { Key = "dps", Value = GameText.Number(details.Dps) })
        table.insert(rows, { Key = "rate", Value = GameText.Number(details.Rate) })
    end
    if entry.Count > 1 then table.insert(rows, { Key = "count", Value = Inventory.Comma(entry.Count) }) end
    if details and details.Weight > 0 then
        local weight = GameText.Number(details.Weight)
        table.insert(rows, { Key = "weight", Value = entry.Count > 1 and tip("items.owned.info.each", { value = weight }) or weight })
    end
    if details and details.Worth > 0 then
        local key = entry.Count > 1 and "items.owned.info.eddieseach" or "items.owned.info.eddies"
        table.insert(rows, { Key = "value", Value = tip(key, { value = Inventory.Comma(details.Worth) }) })
    end
    return rows
end

local function Data(owner, id)
    if not owner or not id then return nil end
    return Safe.Call(function() return Game.GetTransactionSystem():GetItemData(owner, id) end)
end

local function Quantity(owner, id)
    return Safe.Call(function() return Game.GetTransactionSystem():GetItemQuantity(owner, id) end) or 0
end

local function Keeper(player, job)
    if job == "TakeOut" or job == "Unstash" then return StashBox.Find(player, false) end
    return player
end

local function Refusal(player, index, entry, job)
    local owner = Keeper(player, job)
    if not owner then return TOO_FAR end
    local data = Data(owner, entry.Id)
    if not data then return GONE end
    if job == "TakeOut" then return nil end

    if Items.IsQuest(data) then return "notify.items.owned.why.quest" end
    -- most keycards, quest ones too, have no quest tag, removing one mid quest can leave a door shut for good
    if job ~= "Stash" and Items.IsKeycard(data) then return "notify.items.owned.why.keycard" end
    if job ~= "Stash" and entry.Iconic and not Owned.IconicShown(index) then return "notify.items.owned.why.iconic" end
    if job == "Unstash" then return nil end

    if Items.InUse(player, data) then return "notify.items.owned.why.worn" end
    if Items.Keeps(player, data) then return "notify.items.owned.why.story" end
    if job == "Drop" then return Items.DropRefusal(player, data) end
    if job == "Stash" then
        if Inventory.NoStash(data) then return "notify.items.owned.why.nostash" end
        if not StashBox.Find(player, true) then return TOO_FAR end
    end
    if job == "Sell" and Inventory.Worth(player, data) <= 0 then return "notify.items.owned.why.worthless" end
    return nil
end

local function Do(player, entry, job, amount)
    local system = Game.GetTransactionSystem()
    local owner = Keeper(player, job)
    if not system or not owner then return 0, 0 end

    local before = Quantity(owner, entry.Id)
    local take = math.min(before, amount)
    if take <= 0 then return 0, 0 end

    if REMOVES[job] then Items.ReturnMods(owner, Data(owner, entry.Id)) end
    if job == "Drop" then return Items.Drop(player, entry.Id, take) or 0, 0 end
    if job == "Stash" then return StashBox.Move(player, StashBox.Find(player, false), entry.Id, take), 0 end
    if job == "TakeOut" then return StashBox.Move(owner, player, entry.Id, take), 0 end

    local worth = job == "Sell" and Inventory.Worth(player, Data(owner, entry.Id)) or 0
    local removed = Safe.Call(function() return system:RemoveItem(owner, entry.Id, take) end) == true
    local done = before - Quantity(owner, entry.Id)
    if done <= 0 and removed then done = take end
    done = math.max(0, done)
    return done, worth * done
end

local function Pay(earned)
    if earned > 0 then Inventory.GiveMoney(earned) end
end

local function Said(job, what, earned)
    return tip("notify.items.owned.said." .. job:lower(), { what = what, sum = Inventory.Comma(earned) })
end

local function TouchAll(later)
    for index = 1, #s_Sides do Owned.Touch(index, later) end
end

local function Brief(player, index, entry)
    Owned.Details(player, index, entry)
    local parts = { entry.Title .. "." }
    if entry.Tier >= 0 then table.insert(parts, Owned.TierName(entry.Tier) .. ".") end
    for _, row in ipairs(Owned.Numbers(entry)) do
        if row.Key ~= "rate" then table.insert(parts, L("items.owned.info." .. row.Key) .. " " .. row.Value .. ".") end
    end
    return table.concat(parts, " ")
end

local function One(player, index, entry, job, amount)
    local why = Refusal(player, index, entry, job)
    if why then
        Notify.Warning(tip("notify.items.refused", { name = entry.Title, reason = why }))
        return
    end

    local done, earned = Do(player, entry, job, amount)
    Pay(earned)
    if done <= 0 then
        Notify.Error(tip("notify.items.owned.failed", { name = entry.Title }))
        return
    end

    local what = entry.Title
    if done > 1 then what = tip("notify.items.owned.many", { count = done, name = entry.Title }) end
    Notify.Success(Said(job, what, earned))
end

function Owned.Press(player, index, entry)
    if not entry then return end

    local job = Owned.Job(index)
    if job == "Details" then
        Notify.Info(Brief(player, index, entry))
        return
    end
    if job == "Use" then
        OwnedUse.Use(player, entry)
        TouchAll(true)
        return
    end

    local amount = Owned.Amount(index)
    if amount == math.huge then amount = entry.Count end
    One(player, index, entry, job, amount)
    TouchAll(job == "Drop")
end

local function Held(index, entry, job)
    if job == "TakeOut" then return false end
    return entry.Loved or entry.Keycard or (entry.Iconic and job ~= "Stash" and not Owned.IconicShown(index))
end

function Owned.All(player, index, list)
    local job = Owned.Job(index)
    if job == "Details" or job == "Use" or not list or #list == 0 then return end
    if job == "Drop" and Player.InVehicle(player) then return Notify.Warning(L("notify.items.drop.vehicle")) end
    if job == "Stash" and not StashBox.Find(player, true) then return Notify.Warning(L(TOO_FAR)) end

    local picks = {}
    local done, kinds, earned = 0, 0, 0
    for _, entry in ipairs(list) do
        if not Held(index, entry, job) and not Refusal(player, index, entry, job) then
            if job == "Drop" then
                table.insert(picks, { Id = entry.Id, Count = entry.Count })
                kinds = kinds + 1
            else
                local moved, worth = Do(player, entry, job, entry.Count)
                if moved > 0 then
                    done = done + moved
                    kinds = kinds + 1
                    earned = earned + worth
                end
            end
        end
    end
    if job == "Drop" and #picks > 0 then done = Items.DropMany(player, picks) or 0 end
    Pay(earned)
    TouchAll(job == "Drop")

    if done <= 0 then return Notify.Warning(L("notify.items.owned.nothing")) end

    local what = done == 1 and L("notify.items.owned.one") or tip("notify.items.owned.items", { count = Inventory.Comma(done) })
    local text = Said(job, what, earned)
    if kinds < #list then text = text .. " " .. tip("notify.items.owned.stayed", { count = #list - kinds }) end
    Notify.Success(text)
end

function Owned.Update(player, now)
    for index, side in ipairs(s_Sides) do
        if side.Watch:Active(now) then
            local sig = Signature(side.Settings)
            local later = side.Later > 0 and now >= side.Later
            if sig ~= side.Sig or now >= side.Next or later then
                side.Sig = sig
                side.Next = now + REFRESH
                if later then side.Later = 0 end
                Read(player, index)
            end
            local focus = side.Focus
            if focus and not focus.Details and not side.Why then Owned.Details(player, index, focus) end
        end
    end
end

function Owned.Reset()
    for index, side in ipairs(s_Sides) do
        side.Settings.Action = DEFAULT_ACTIONS[index]
        side.Entries = {}
        side.Counts = {}
        side.Lists = {}
        side.Why = nil
        side.Ready = false
        side.Next = 0
        side.Later = 0
        side.Sig = nil
        side.Focus = nil
        side.Version = side.Version + 1
    end
    s_Static = {}
    StashBox.Reset()
end

return Owned
