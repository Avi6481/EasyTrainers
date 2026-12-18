local Safe = require("Core/Safe")
local Actors = require("Utils/Actors")
local Nearest = require("Utils/Nearest")
local Player = require("Utils/Player")
local EspText = require("Features/Misc/Esp/EspText")
local EspTargets = require("Features/Misc/Esp/EspTargets")
local EspLoot = require("Features/Misc/Esp/EspLoot")
local EspProps = require("Features/Misc/Esp/EspProps")

local EspWalk = {}

local KIND = EspTargets.Kinds
local TYPE = Actors.Types
local DEVICE = EspProps.Devices
local DEVICES_MOST = 10
local CARS_MOST = 8
local QUESTS_MOST = 8
local REST = 0.3
local NAME_ROOM = 34
local EVERYONE = 2

local HOSTILE_TONE = 0
local FRIENDLY_TONE = 2
local PLAIN_TONE = 3
local QUEST_TONE = 4

local DEVICE_LEAN = 0.3
local TURRET_LEAN = 0.9
local CAR_LEAN = 1.7
local QUEST_LEAN = 0.5
local PERSON_LEAN = 1.95

local DEVICE_RANK = 80
local HOSTILE_DEVICE_RANK = 320
local CAR_RANK = 10
local QUEST_CAR_RANK = 260
local QUEST_RANK = 400

local DEVICE_WORDS = { [DEVICE.Camera] = "camera", [DEVICE.Turret] = "turret", [DEVICE.Mine] = "mine" }

local Flag = EspTargets.Flag
local IsA = EspTargets.IsA

local s_Walk = Actors.New()
local s_Devices = Nearest.New(0, 0)
local s_Loot = Nearest.New(0, 0)
local s_Cars = Nearest.New(0, 0)
local s_Quests = Nearest.New(0, 0)
local s_Props = Nearest.New(0, 0)
local s_Walking = false
local s_RestUntil = 0
local s_LootAt = 0
local s_Player = nil
local s_Now = nil

function EspWalk.Walks(now)
    return now.Devices or now.Items or now.Cars or now.Quests or now.Props
end

local function Room(on, most)
    if on then return most end
    return 0
end

local function Clear()
    s_Devices:Start(0, 0)
    s_Loot:Start(0, 0)
    s_Cars:Start(0, 0)
    s_Quests:Start(0, 0)
    s_Props:Start(0, 0)
end

function EspWalk.Stop()
    s_Walk:Stop()
    s_Walking = false
    s_RestUntil = 0
    Clear()
end

local function Start(player, now)
    if not s_Walk:Start(player) then return false end
    s_Devices:Start(Room(now.Devices, DEVICES_MOST), now.DeviceRange)
    s_Loot:Start(Room(now.Items, now.LootMost), now.ItemRange)
    s_Cars:Start(Room(now.Cars, CARS_MOST), now.CarRange)
    s_Quests:Start(Room(now.Quests, QUESTS_MOST), now.QuestRange)
    s_Props:Start(Room(now.Props, now.PropMost), now.PropRange)
    s_Walking = true
    return true
end

local function WantsActor(kind, now)
    if now.Quests then return true end
    if kind == TYPE.Vehicle then return now.Cars end
    if kind == TYPE.Device then return now.Devices or now.Items or now.Props end
    if kind == TYPE.BodyDisposal or kind == TYPE.GameObject then return now.Items or now.Props end
    return now.Items
end

function EspWalk.DeviceTone(object)
    local outline = Safe.Call(function() return object:GetCurrentOutline().value end)
    if outline == "FRIENDLY" then return FRIENDLY_TONE end
    if outline == "HOSTILE" then return HOSTILE_TONE end
    if IsA(object, "ExplosiveTriggerDevice") then return HOSTILE_TONE end
    return PLAIN_TONE
end

local function WantsDevice(object, now)
    if EspProps.DeviceSort(object) == DEVICE.None or not IsA(object, "Device") then return false end
    if not Flag(object, "IsActive") then return false end
    if Safe.Call(function() return object:GetDevicePS():IsBroken() end) ~= false then return false end
    if now.Who < EVERYONE then return EspWalk.DeviceTone(object) == HOSTILE_TONE end
    return true
end

local function WantsCar(object, player)
    if not Flag(object, "IsVehicle") then return false end
    if Flag(object, "IsDestroyed") then return false end

    return not Player.Same(Player.Vehicle(player), object)
end

local function Meet(object, far, player, now)
    if Flag(object, "IsPlayer") then return end

    local puppet = IsA(object, "ScriptedPuppet")
    local living = puppet and Flag(object, "IsActive")
    if not living then
        local taken = false
        if s_Loot:Wants(far) and EspLoot.Wants(object, puppet, now) then taken = s_Loot:Add(object, far) end
        if not taken and not puppet and s_Devices:Wants(far) and WantsDevice(object, now) then
            taken = s_Devices:Add(object, far)
        end
        if not taken and not puppet and s_Cars:Wants(far) and WantsCar(object, player) then
            taken = s_Cars:Add(object, far)
        end
        if not taken and not puppet and s_Props:Wants(far) and EspProps.Pick(object, now) >= 0 then
            s_Props:Add(object, far)
        end
    end

    if s_Quests:Wants(far) and Flag(object, "IsQuest") then
        if not living or not EspTargets.Find(EspTargets.Key(object), true) then s_Quests:Add(object, far) end
    end
end

local function Visit(object, far)
    Meet(object, far, s_Player, s_Now)
end

local function Wanted(kind)
    return WantsActor(kind, s_Now)
end

function EspWalk.Step(player, now, clock)
    if not EspWalk.Walks(now) then
        if s_Walking then EspWalk.Stop() end
        return
    end
    if not s_Walking then
        if clock < s_RestUntil or not Start(player, now) then return end
    end

    s_Player, s_Now = player, now
    local finished = s_Walk:Step(Visit, Wanted)
    s_Player, s_Now = nil, nil
    if not finished then return end

    s_Walking = false
    s_RestUntil = clock + REST
    EspTargets.Settle(s_Devices, KIND.Device, clock)
    EspTargets.Settle(s_Loot, KIND.Loot, clock)
    EspTargets.Settle(s_Cars, KIND.Car, clock)
    EspTargets.Settle(s_Props, KIND.Prop, clock)
    EspTargets.Settle(s_Quests, KIND.Quest, clock)
    Clear()
end

function EspWalk.Due(target, clock, fresh)
    if clock < target.NextRead and not fresh then return false end
    s_LootAt = (s_LootAt + 1) % 3
    target.Placed = false
    target.NextRead = clock + 0.45 + 0.25 * s_LootAt
    return true
end

function EspWalk.ReadDevice(target, object, now)
    if not WantsDevice(object, now) then return false end

    local sort = EspProps.DeviceSort(object)
    target.Still = true
    target.Lean.x, target.Lean.y = 0, 0
    target.Lean.z = sort == DEVICE.Turret and TURRET_LEAN or DEVICE_LEAN
    target.Tone = EspWalk.DeviceTone(object)
    target.Rank = target.Tone == HOSTILE_TONE and HOSTILE_DEVICE_RANK or DEVICE_RANK
    target.Title, target.Note, target.Health = "", "", -1
    if not now.PeopleLabels then return true end

    target.Title = EspText.Fit(EspText.NameOf(object), NAME_ROOM)
    if target.Title == "" then target.Title = L("misc.esp.words." .. (DEVICE_WORDS[sort] or "camera")) end
    return true
end

local function CarName(object)
    local key = Safe.Call(function() return object:GetRecord():DisplayName() end)
    local text = EspText.Loc(key)
    if text ~= "" then return text end
    return EspText.NameOf(object)
end

function EspWalk.ReadCar(target, object, player, now)
    if not WantsCar(object, player) then return false end

    target.Lean.x, target.Lean.y, target.Lean.z = 0, 0, CAR_LEAN
    target.Tone = PLAIN_TONE
    target.Rank = CAR_RANK
    target.ForQuest = Flag(object, "IsQuest")
    if target.ForQuest then
        target.Tone = QUEST_TONE
        target.Rank = QUEST_CAR_RANK
    end
    target.Title, target.Note = "", ""
    if not now.LootLabels then return true end

    target.Title = EspText.Fit(CarName(object), NAME_ROOM)
    if target.Title == "" then target.Title = L("misc.esp.words.vehicle") end
    if Flag(object, "IsPlayerVehicle") then
        target.Note = L("misc.esp.words.yours")
        target.Tone = FRIENDLY_TONE
    end
    return true
end

function EspWalk.ReadQuest(target, object, now)
    if not Flag(object, "IsQuest") then return false end

    target.ForQuest = true
    target.Tone = QUEST_TONE
    target.Rank = QUEST_RANK
    target.Lean.x, target.Lean.y, target.Lean.z = 0, 0, QUEST_LEAN
    if IsA(object, "ScriptedPuppet") and Flag(object, "IsActive") then
        target.Lean.z = PERSON_LEAN
        if EspTargets.Find(target.Key, true) then return false end
    end

    target.Title, target.Note = "", ""
    if not now.LootLabels then return true end
    target.Title = EspText.Fit(EspText.NameOf(object), NAME_ROOM)
    if target.Title == "" then
        target.Title = L("misc.esp.words.questtarget")
    else
        target.Note = L("misc.esp.words.questtarget")
    end
    return true
end

function EspWalk.Reset()
    EspWalk.Stop()
    s_LootAt = 0
end

return EspWalk
