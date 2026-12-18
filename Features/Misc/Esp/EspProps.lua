local Safe = require("Core/Safe")
local GameText = require("Utils/GameText")
local Math = require("Utils/Math")
local EspText = require("Features/Misc/Esp/EspText")
local EspTargets = require("Features/Misc/Esp/EspTargets")

local EspProps = {}

EspProps.Sorts = {
    Doors = 0, Screens = 1, Access = 2, Boom = 3, Noise = 4, Vending = 5,
    Travel = 6, Stash = 7, Boxes = 8, Clues = 9, Rest = 10
}

EspProps.Devices = { None = 0, Camera = 1, Turret = 2, Mine = 3 }

local SORT = EspProps.Sorts
local DEVICE = EspProps.Devices
local NAME_ROOM = 34
local LEAN = 0.5
local MAPPIN_FAR = 6
local QUEST_TONE = 4
local QUEST_RANK = 260
local TONE_BASE = 20

local RANKS = { [SORT.Boom] = 70, [SORT.Access] = 50, [SORT.Clues] = 50, [SORT.Rest] = 2 }
local PLAIN_RANK = 5

local PLAIN_WORDS = {
    [SORT.Doors] = "door", [SORT.Screens] = "computer", [SORT.Access] = "accesspoint", [SORT.Boom] = "explosive",
    [SORT.Noise] = "distraction", [SORT.Vending] = "vending", [SORT.Travel] = "fasttravel", [SORT.Stash] = "stash",
    [SORT.Boxes] = "container", [SORT.Clues] = "clue", [SORT.Rest] = "object"
}

local CLASS_WORDS = {
    { "Ladder", "ladder" }, { "SlidingLadder", "ladder" }, { "ElevatorFloorTerminal", "elevator" },
    { "LiftDevice", "elevator" }, { "NcartTimetable", "timetable" }, { "ArcadeMachine", "arcade" },
    { "DropPoint", "droppoint" }, { "Wardrobe", "wardrobe" }, { "DisposalDevice", "bodyspot" },
    { "SecurityLocker", "locker" }, { "FuseBox", "fusebox" }, { "SimpleSwitch", "switch" }, { "Window", "window" },
    { "NetrunnerChair", "chair" }, { "TV", "tv" }, { "Radio", "radio" }, { "Jukebox", "jukebox" },
    { "Speaker", "speaker" }, { "Intercom", "intercom" }, { "MovableDevice", "movable" },
    { "SecurityAlarm", "alarm" }, { "SecurityGate", "gate" }, { "BillboardDevice", "billboard" }, { "Toilet", "toilet" }
}

local Flag = EspTargets.Flag
local IsA = EspTargets.IsA

local function DevicePS(object)
    return Safe.Call(function() return object:GetDevicePS() end)
end

function EspProps.DeviceSort(object)
    if not Flag(object, "IsDevice") then return DEVICE.None end
    if Flag(object, "IsTurret") then return DEVICE.Turret end
    if Flag(object, "IsSensor") then return DEVICE.Camera end
    if IsA(object, "ExplosiveTriggerDevice") then return DEVICE.Mine end
    return DEVICE.None
end

local function ClueSort(object)
    if Flag(object, "IsAnyClueEnabled") and not Flag(object, "IsClueInspected") then return SORT.Clues end
    return -1
end

local function LooseSort(object)
    if Flag(object, "IsVehicle") or IsA(object, "gameItemObject") then return -1 end

    local clue = Flag(object, "HasAnyClue")
    if clue and ClueSort(object) == SORT.Clues then return SORT.Clues end
    if Flag(object, "IsContainer") then return SORT.Boxes end
    if clue or IsA(object, "gameLootContainerBase") or IsA(object, "gameLootBag") or IsA(object, "gameLootObject") then
        return -1
    end
    return SORT.Rest
end

local function NoiseSort(object)
    if IsA(object, "VendingMachine") or IsA(object, "ArcadeMachine") or IsA(object, "DropPoint") then return SORT.Vending end
    if IsA(object, "FuseBox") then return SORT.Screens end
    if IsA(object, "NcartTimetable") then return SORT.Travel end
    if IsA(object, "BillboardDevice") or IsA(object, "GameplayLight") or IsA(object, "ElectricLight") then return SORT.Rest end
    return SORT.Noise
end

local function RoleSort(object, role)
    if role == "OpenPath" or role == "ClearPath" then
        if IsA(object, "Ladder") or IsA(object, "SlidingLadder") then return SORT.Travel end
        return SORT.Doors
    end
    if role == "ControlNetwork" then return SORT.Access end
    if role == "ControlOtherDevice" then
        if IsA(object, "ElevatorFloorTerminal") then return SORT.Travel end
        if IsA(object, "AccessPoint") then return SORT.Access end
        return SORT.Screens
    end
    if role == "GrantInformation" or role == "CutPower" then return SORT.Screens end
    if role == "ExplodeLethal" or role == "ExplodeNoneLethal" then return SORT.Boom end
    if role == "Distract" or role == "DistractVendingMachine" then return NoiseSort(object) end
    if role == "FastTravel" then return SORT.Travel end
    if role == "DropPoint" or role == "ServicePoint" then
        if IsA(object, "SecurityLocker") then return SORT.Stash end
        return SORT.Vending
    end
    if role == "HideBody" or role == "PlayerStash" or role == "Wardrobe" then return SORT.Stash end
    if role == "None" or role == "UnAssigned" or role == "Clue" then
        if Flag(object, "HasAnyClue") then return ClueSort(object) end
        if IsA(object, "LiftDevice") then return SORT.Travel end
    end
    return SORT.Rest
end

local function PropSort(object)
    if not Flag(object, "IsDevice") then return LooseSort(object) end
    if EspProps.DeviceSort(object) ~= DEVICE.None or not IsA(object, "Device") then return -1 end

    local part = DevicePS(object)
    if not part or Flag(part, "IsDisabled") or Flag(part, "IsBroken") then return -1 end
    if IsA(part, "ExplosiveDeviceControllerPS") and Flag(part, "IsExploded") then return -1 end
    return RoleSort(object, Safe.Call(function() return object:GetCurrentGameplayRole().value end) or "")
end

function EspProps.Pick(object, now)
    local sort = PropSort(object)
    if sort < 0 or sort > SORT.Rest then return -1 end
    if sort == SORT.Boxes and now.Items then return -1 end
    if not now.PropKinds[sort] then return -1 end
    return sort
end

local function Lean(target, object)
    local lean = target.Lean
    lean.x, lean.y, lean.z = 0, 0, LEAN
    if not Flag(object, "IsDevice") or not Safe.Call(function() return object:GetUISlotComponent() end) then return end

    local here = EspTargets.Point(object)
    local spot = Safe.Call(function() return object:GetPlaystyleMappinSlotWorldPos() end)
    if not here or not spot or Math.Distance(here, spot) > MAPPIN_FAR then return end
    lean.x, lean.y, lean.z = spot.x - here.x, spot.y - here.y, spot.z - here.z
end

local function Word(object, sort)
    for _, entry in ipairs(CLASS_WORDS) do
        if IsA(object, entry[1]) then return L("misc.esp.words." .. entry[2]) end
    end
    return L("misc.esp.words." .. (PLAIN_WORDS[sort] or PLAIN_WORDS[SORT.Rest]))
end

local function NameOf(object, sort)
    local text = EspText.NameOf(object)
    if text == "" and IsA(object, "Device") then
        local raw = Safe.Call(function() return object:GetDeviceName() end)
        if type(raw) == "string" and (raw:sub(1, 6) == "LocKey" or raw:sub(1, 9) == "Gameplay-") then
            text = EspText.Clean(GameText.Get(raw, ""))
        end
    end
    if text == "" or text:sub(1, 9) == "Gameplay-" then return Word(object, sort) end
    return text
end

local function DoorNote(door)
    if Flag(door, "IsOpen") then return "open" end
    if Flag(door, "IsSealed") then return "sealed" end
    if Flag(door, "IsUnpowered") then return "nopower" end
    if not Flag(door, "IsLocked") then return "closed" end
    if Flag(door, "CanPayToUnlock") then return "lockedmoney" end
    if Flag(door, "HasAnySkillCheckActive") then return "lockedskill" end
    if Flag(door, "IsDeviceSecuredWithPassword") then return "lockedcode" end
    if Flag(door, "IsDeviceSecuredWithKeycard") then return "lockedkeycard" end
    return "locked"
end

local function BoxNote(object, sort)
    if sort ~= SORT.Boxes or not IsA(object, "gameLootContainerBase") then return nil end
    if Flag(object, "IsIllegal") then return "stealing" end
    return nil
end

local function DeviceNote(object, part, sort)
    if sort == SORT.Doors and IsA(part, "DoorControllerPS") then return DoorNote(part) end
    if sort == SORT.Boom then return "explosive" end
    if Flag(part, "IsUnpowered") then return "nopower" end
    if sort == SORT.Access and Flag(part, "IsBreached") then return "hacked" end
    if Flag(object, "HasActiveDistraction") then return "distracting" end
    if IsA(part, "VendingMachineControllerPS") and Flag(part, "IsSoldOut") then return "soldout" end
    if Flag(part, "HasAnySkillCheckActive") then return "needsskill" end
    if Flag(part, "IsOFF") then return "off" end
    return nil
end

local function Note(object, sort)
    local part = IsA(object, "Device") and DevicePS(object)
    local key
    if part then key = DeviceNote(object, part, sort) else key = BoxNote(object, sort) end
    return key and L("misc.esp.props.notes." .. key) or ""
end

function EspProps.Read(target, object, now)
    local sort = EspProps.Pick(object, now)
    if sort < 0 then return false end

    target.Still = true
    Lean(target, object)
    target.Health = -1
    target.Sort = sort
    target.Tone = TONE_BASE + sort
    target.Rank = RANKS[sort] or PLAIN_RANK
    target.ForQuest = Flag(object, "IsQuest")
    if target.ForQuest then
        target.Tone = QUEST_TONE
        target.Rank = QUEST_RANK
    end

    target.Note = ""
    if not now.PropLabels then
        target.Title = ""
        return true
    end
    if target.Title == "" then target.Title = EspText.Fit(NameOf(object, sort), NAME_ROOM) end
    if now.PropState then target.Note = Note(object, sort) end
    return true
end

return EspProps
