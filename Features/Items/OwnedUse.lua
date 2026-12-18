local Safe = require("Core/Safe")
local Notify = require("Utils/Notify")

local OwnedUse = {}

local QUICK_KINDS = { Con_Inhaler = true, Con_Injector = true }
local REFUSE_GROUPS = {
    cyberware = "notify.items.owned.use.cyberware",
    quickhacks = "notify.items.owned.use.quickhack",
    mods = "notify.items.owned.use.mod"
}
local USE_FINDERS = { "GetConsumeAction", "GetEatAction", "GetDrinkAction", "GetLearnAction", "GetDownloadFunds" }

local s_Blocked = nil

local function Blocked()
    s_Blocked = s_Blocked or CName.new("UnequipBlocked")
    return s_Blocked
end

local function Gear(player)
    return Safe.Call(function() return EquipmentSystem.GetData(player) end)
end

local function Equipment()
    return Safe.Call(function() return Game.GetScriptableSystemsContainer():Get("EquipmentSystem") end)
end

local function Data(player, id)
    return Safe.Call(function() return Game.GetTransactionSystem():GetItemData(player, id) end)
end

local function StoryWear(data)
    return data ~= nil and Safe.Call(function() return data:HasTag(Blocked()) end) == true
end

local function Say(key, entry, level)
    local text = tip(key, { name = entry.Title })
    if level == "warning" then return Notify.Warning(text) end
    if level == "info" then return Notify.Info(text) end
    if level == "error" then return Notify.Error(text) end
    Notify.Success(text)
end

local function Queue(request)
    local system = Equipment()
    if not system then return false end
    return pcall(function() system:QueueRequest(request) end)
end

local function Valid(id)
    return id ~= nil and Safe.Call(function() return ItemID.IsValid(id) end) == true
end

local function Same(first, second)
    return Safe.Call(function()
        return first.id.hash == second.id.hash and first.id.length == second.id.length and first.rngSeed == second.rngSeed
    end) == true
end

local function InSlot(player, area, index)
    local system = Equipment()
    return system and Safe.Call(function() return system:GetItemInEquipSlot(player, area, index) end)
end

function OwnedUse.TakeOff(player, id)
    local gear = Gear(player)
    local area = Safe.Call(function() return EquipmentSystem.GetEquipAreaType(id) end)
    if not gear or not area then return false end

    local count = Safe.Call(function() return gear:GetNumberOfSlots(area, true) end) or 0
    local queued = false
    for index = 0, count - 1 do
        local there = InSlot(player, area, index)
        if Valid(there) and Same(there, id) then
            local request = UnequipRequest.new()
            request.owner = player
            request.areaType = area
            request.slotIndex = index
            request.force = true
            queued = Queue(request) or queued
        end
    end
    return queued
end

local function SlotTaken(player, area, entry)
    local current = InSlot(player, area, 0)
    if not Valid(current) then return nil end
    if Same(current, entry.Id) then return "notify.items.owned.use.already" end
    -- the game never takes unequipblocked outfits off or lets anything over them, v got stuck in the diving suit for good
    if StoryWear(Data(player, current)) then return "notify.items.owned.use.slotstory" end
    return nil
end

local function PutOn(player, entry, data, slot)
    local gear = Gear(player)
    if not gear then return Say("notify.items.owned.use.gone", entry, "warning") end
    if Safe.Call(function() return gear:IsEquippable(data) end) ~= true then return Say("notify.items.owned.use.cantequip", entry, "warning") end
    if StoryWear(data) then return Say("notify.items.owned.use.storyputs", entry, "warning") end

    local area = Safe.Call(function() return EquipmentSystem.GetEquipAreaType(entry.Id) end)
    if slot >= 0 and area then
        local why = SlotTaken(player, area, entry)
        if why == "notify.items.owned.use.already" then return Say(why, entry, "info") end
        if why then return Notify.Warning(L(why)) end
    end
    if area == gamedataEquipmentArea.Weapon then OwnedUse.TakeOff(player, entry.Id) end

    local request = GameplayEquipRequest.new()
    request.owner = player
    request.itemID = entry.Id
    request.slotIndex = slot
    request.forceEquipWeapon = true
    if not Queue(request) then return Say("notify.items.owned.use.failed", entry, "error") end
    Say("notify.items.owned.use.equipped", entry)
end

local function Wear(player, entry, data)
    if Safe.Call(function() return RPGManager.IsItemEquipped(player, entry.Id) end) == true then
        if StoryWear(data) then return Say("notify.items.owned.use.storyneeds", entry, "warning") end
        if not OwnedUse.TakeOff(player, entry.Id) then return Say("notify.items.owned.use.failed", entry, "error") end
        return Say("notify.items.owned.use.tookoff", entry)
    end
    PutOn(player, entry, data, entry.Group == "weapons" and -1 or 0)
end

local function QuickSlot(player, entry, data)
    local gear = Gear(player)
    if not gear then return Say("notify.items.owned.use.failed", entry, "error") end
    if Safe.Call(function() return gear:IsItemInHotkey(entry.Id) end) == true then return Say("notify.items.owned.use.onslot", entry, "info") end
    if Safe.Call(function() return gear:IsEquippable(data) end) ~= true then return Say("notify.items.owned.use.cantequip", entry, "warning") end

    local ok = pcall(function() gear:AssignItemToHotkey(entry.Id, gear:GetHotkeyTypeForItemID(entry.Id)) end)
    if not ok then return Say("notify.items.owned.use.failed", entry, "error") end
    Say("notify.items.owned.use.equipped", entry)
end

local function HasUse(id)
    for _, finder in ipairs(USE_FINDERS) do
        if Safe.Call(function() return ItemActionsHelper[finder](id) end) then return true end
    end
    return false
end

function OwnedUse.Use(player, entry)
    local data = Data(player, entry.Id)
    if not data then return Say("notify.items.owned.use.gone", entry, "warning") end

    local refusal = REFUSE_GROUPS[entry.Group]
    if refusal then return Say(refusal, entry, "warning") end
    if entry.Group == "weapons" or entry.Group == "clothing" then return Wear(player, entry, data) end
    if entry.Group == "grenades" or QUICK_KINDS[entry.Kind] then return QuickSlot(player, entry, data) end
    if not HasUse(entry.Id) then return Say("notify.items.owned.use.nothing", entry, "warning") end

    local ok = pcall(function() ItemActionsHelper.PerformItemAction(player, entry.Id) end)
    if not ok then return Say("notify.items.owned.use.failed", entry, "error") end
    Say("notify.items.owned.use.used", entry)
end

return OwnedUse
