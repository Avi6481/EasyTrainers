local Safe = require("Core/Safe")
local Player = require("Utils/Player")

local DualWield = {
    Enabled = false
}

local FIRST_LEFT_SLOT = 3
local LAST_LEFT_SLOT = 5

local s_Tags = nil
local s_Clearing = false
local s_WasOn = nil

local function Tags()
    if not s_Tags then
        s_Tags = { Ranged = CName.new("RangedWeapon"), Quest = CName.new("QuestPreventDualWield") }
    end
    return s_Tags
end

-- the override used to beat the quest lock, the mq008 nova and the toy lexington are kept out of dual wield on purpose
local function Allowed(itemData)
    if not itemData then return false end
    local tags = Tags()
    return Safe.Call(function() return itemData:HasTag(tags.Ranged) and not itemData:HasTag(tags.Quest) end) == true
end

local function CanDualWield(itemData, owner, wrapped)
    if DualWield.Enabled and not s_Clearing and Allowed(itemData) then return true end
    return wrapped(owner)
end

local function HasPlayerDualWield(_, wrapped)
    if DualWield.Enabled and not s_Clearing then return true end
    return wrapped()
end

local function Unequip(player, system, gear, transactions, slot)
    local item = gear:GetItemInEquipSlot(gamedataEquipmentArea.Weapon, slot)
    local hash = item and item.id and item.id.hash
    if not hash or hash == 0 then return end

    local data = transactions:GetItemData(player, item)
    if not data or data:CanDualWield(player) then return end

    local request = UnequipRequest.new()
    request.owner = player
    request.areaType = gamedataEquipmentArea.Weapon
    request.slotIndex = slot
    system:QueueRequest(request)
end

-- the inventory hides the left slots without the perk and the game puts that gun back on every load, so clear it here
local function EmptyLeftHand(player)
    player = Player.Main() or player
    local container = Game.GetScriptableSystemsContainer()
    local system = container and container:Get("EquipmentSystem")
    local gear = system and Safe.Call(function() return system:GetPlayerData(player) end)
    local transactions = Game.GetTransactionSystem()
    if not player or not gear or not transactions then return end

    s_Clearing = true
    for slot = FIRST_LEFT_SLOT, LAST_LEFT_SLOT do
        Safe.Try("Dual wield left hand", Unequip, player, system, gear, transactions, slot)
    end
    s_Clearing = false
end

function DualWield.Initialize()
    Override("gameItemData", "CanDualWield", CanDualWield)
    Override("InventoryDataManagerV2", "HasPlayerDualWield", HasPlayerDualWield)
end

function DualWield.Update(player)
    local on = DualWield.Enabled
    if s_WasOn and not on then EmptyLeftHand(player) end
    s_WasOn = on
end

function DualWield.Reset()
    s_WasOn = nil
end

function DualWield.Shutdown(player)
    if DualWield.Enabled and player then EmptyLeftHand(player) end
    s_WasOn = nil
end

return DualWield
