local Safe = require("Core/Safe")
local Player = require("Utils/Player")

local JohnnyArm = {
    Enabled = false
}

local MARK = "easytrainerlite_arm_mark"
local SLOT = "AttachmentSlots.SilverhandArm"
local RECORD = "Items.PlayerSilverhandArm"
local INTERVAL = 0.5

local NONE = 0
local GIVEN = 1
local OWNED = 2
local WORN = 3

local Try = Safe.Tracker()

local s_Slot = nil
local s_Record = nil
local s_Read = false
local s_On = false
local s_Requested = false
local s_Next = 0

local function Slot()
    s_Slot = s_Slot or TweakDBID.new(SLOT)
    return s_Slot
end

local function Record()
    s_Record = s_Record or TweakDBID.new(RECORD)
    return s_Record
end

local function Mark()
    return Game.GetQuestsSystem():GetFactStr(MARK)
end

local function SetMark(value)
    Game.GetQuestsSystem():SetFactStr(MARK, value)
end

local function Worn(v)
    return Game.GetTransactionSystem():GetItemInSlot(v, Slot()) ~= nil
end

local function Data(v)
    return Game.GetTransactionSystem():GetItemDataByTDBID(v, Record())
end

local function Equipment()
    return Game.GetScriptableSystemsContainer():Get("EquipmentSystem")
end

local function Equip(v)
    if Worn(v) then return end

    local transactions = Game.GetTransactionSystem()
    local data = Data(v)
    if not data then
        if not transactions:GiveItemByTDBID(v, Record(), 1) then return end
        SetMark(GIVEN)
        data = Data(v)
        if not data then return end
    end
    if Mark() == NONE then SetMark(OWNED) end
    if transactions:AddItemToSlot(v, Slot(), data:GetID()) or s_Requested then return end

    s_Requested = true
    local request = EquipRequest.new()
    request.owner = v
    request.itemID = data:GetID()
    request.slotIndex = -1
    request.addToInventory = true
    Equipment():QueueRequest(request)
end

local function Adopt(v)
    if Mark() == NONE and Worn(v) then SetMark(WORN) end
end

local function Remove(v)
    local mark = Mark()
    if mark == NONE then return end

    SetMark(NONE)
    if mark == WORN then return end

    local transactions = Game.GetTransactionSystem()
    local data = Data(v)
    if data and EquipmentSystem.GetData(v):IsEquipped(data:GetID()) then
        local request = UnequipRequest.new()
        request.owner = v
        request.areaType = gamedataEquipmentArea.SilverhandArm
        request.slotIndex = 0
        Equipment():QueueRequest(request)
    end
    if Worn(v) then transactions:RemoveItemFromSlot(v, Slot()) end
    if data and mark == GIVEN then transactions:RemoveItemByTDBID(v, Record(), 1) end
end

local function ReadMark()
    s_Read = true
    local mark = Safe.Call(Mark)
    JohnnyArm.Enabled = mark ~= nil and mark ~= NONE
    s_On = JohnnyArm.Enabled
    s_Requested = false
    s_Next = 0
end

function JohnnyArm.Update(player)
    if not s_Read then ReadMark() end

    -- always v, in a johnny part the tick gave his body the arm and turning it off later deleted v's own arm
    if not Player.IsV(player) then return end

    if JohnnyArm.Enabled ~= s_On then
        s_On = JohnnyArm.Enabled
        s_Requested = false
        s_Next = 0
        Try("Johnny's Arm", s_On and Adopt or Remove, player)
    end
    if not s_On or Player.SceneLocks(player) then return end

    local now = os.clock()
    if now < s_Next then return end
    s_Next = now + INTERVAL
    Try("Johnny's Arm", Equip, player)
end

function JohnnyArm.Reset()
    JohnnyArm.Enabled = false
    s_Read = false
    s_On = false
    s_Requested = false
end

function JohnnyArm.Shutdown(player)
    if s_On and Player.IsV(player) then Try("Johnny's Arm", Remove, player) end
    s_On = false
end

return JohnnyArm
