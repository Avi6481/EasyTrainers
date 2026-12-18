local Safe = require("Core/Safe")
local GameText = require("Utils/GameText")
local Math = require("Utils/Math")
local Nearest = require("Utils/Nearest")
local People = require("Utils/People")
local EspText = require("Features/Misc/Esp/EspText")
local EspTargets = require("Features/Misc/Esp/EspTargets")

local EspPeople = {}

local KIND = EspTargets.Kinds
local DRONES_MOST = 8
local FIGHTING = 0
local EVERYONE = 2
local FRIENDLY = 0
local HOSTILE = 2
local HEAD_RISE = 0.26
local HEAD_FAR = 6
local PERSON_HEIGHT = 1.95
local DRONE_HEIGHT = 0.6
local NAME_ROOM = 34
local GUN_ROOM = 26
local GAP = "   "

local RANK_PLAIN = 100
local RANK_AGGRESSIVE = 300
local RANK_HOSTILE = 500
local RANK_FIGHTS = 1000

local THREATS = {
    Weak = "weak",
    Trash = "weak",
    Rare = "tough",
    Officer = "officer",
    Elite = "elite",
    Boss = "boss",
    MaxTac = "maxtac"
}

local STATES = {
    Combat = "misc.esp.states.fighting",
    Alerted = "misc.esp.states.alerted",
    Fear = "misc.esp.states.scared"
}

local BEASTS = { Cerberus = true, Chimera = true }

local Flag = EspTargets.Flag
local Distance = Math.Distance

local s_People = Nearest.New(0, 0)
local s_Drones = Nearest.New(0, 0)
local s_Quickhack = nil
local s_Guns = {}
local s_Filter = nil

local function InCombat(someone, player)
    return Safe.Call(function() return NPCPuppet.IsInCombatWithTarget(someone, player) end) == true
end

local function Filter()
    if s_Filter == nil then
        s_Filter = Safe.Call(function() return TSF_NPC() end)
            or Safe.Call(function() return TargetSearchQuery.new().searchFilter end) or false
    end
    return s_Filter or nil
end

local function Around(player, range)
    local filter = Filter()
    local found = filter and Safe.Call(function() return player:GetEntitiesAroundObject(range, filter) end)
    local bodies = {}
    for _, entity in ipairs(type(found) == "table" and found or {}) do
        if People.IsBody(entity) then bodies[#bodies + 1] = entity end
    end
    return bodies
end

local function Wants(someone, player, now)
    if Flag(someone, "IsPlayer") or not Flag(someone, "IsActive") then return false end
    if now.Who < EVERYONE then
        local attitude = People.Attitude(someone, player)
        if attitude == FRIENDLY then return false end
        if attitude ~= HOSTILE and not People.Aggressive(someone) then return false end
    end
    if now.Who == FIGHTING then return InCombat(someone, player) end
    return true
end

function EspPeople.Find(player, clock, now)
    if not now.People and not now.Devices then return end

    local most, range = 0, 0
    if now.People then most, range = now.PeopleMost, now.PeopleRange end
    s_People:Start(most, range)
    most = 0
    if now.Devices then
        most = DRONES_MOST
        range = math.max(range, now.DeviceRange)
    end
    s_Drones:Start(most, now.DeviceRange)

    local here = EspTargets.Point(player)
    if not here then return end
    for _, someone in ipairs(Around(player, range)) do
        local list = Flag(someone, "IsDrone") and s_Drones or s_People
        local at = EspTargets.Point(someone)
        if at then
            local far = Distance(here, at)
            if list:Wants(far) and Wants(someone, player, now) then list:Add(someone, far) end
        end
    end

    EspTargets.Settle(s_People, KIND.Person, clock)
    EspTargets.Settle(s_Drones, KIND.Drone, clock)
    s_People:Start(0, 0)
    s_Drones:Start(0, 0)
end

local function ReadHead(target, someone)
    local goal = target.LeanGoal
    goal.x, goal.y = 0, 0
    goal.z = target.Kind == KIND.Drone and DRONE_HEIGHT or PERSON_HEIGHT

    local spot = EspTargets.Point(someone)
    local head = EspTargets.Head(someone)
    if spot and head and Distance(head, spot) < HEAD_FAR then
        goal.x, goal.y, goal.z = head.x - spot.x, head.y - spot.y, head.z - spot.z + HEAD_RISE
    end

    if target.LeanReady then return end
    target.LeanReady = true
    target.Lean.x, target.Lean.y, target.Lean.z = goal.x, goal.y, goal.z
end

local function ReadHealth(target, someone)
    local system = Game.GetStatPoolsSystem()
    local part = Safe.Call(function() return system:GetStatPoolValue(someone:GetEntityID(), gamedataStatPoolType.Health, true) end)
    local full = Safe.Call(function() return system:GetStatPoolMaxPointValue(someone:GetEntityID(), gamedataStatPoolType.Health) end)
    if type(part) ~= "number" or type(full) ~= "number" or full <= 0 then return end

    target.Health = Math.Clamp(part / 100, 0, 1)
    target.HealthText = EspText.Comma(math.max(1, math.floor(target.Health * full + 0.5)))
end

local function ReadGun(target, someone)
    local record = Safe.Call(function() return ScriptedPuppet.GetActiveWeapon(someone):GetItemID().id end)
    local key = record and Safe.Call(function() return tostring(record.hash) end)
    if not key then
        target.Gun = ""
        target.GunKey = nil
        return
    end
    if key == target.GunKey then return end

    target.GunKey = key
    local name = s_Guns[key]
    if not name then
        local data = Safe.Call(function() return TweakDB:GetRecord(record) end)
        name = EspText.Fit(EspText.Clean(GameText.RecordName(data, "")), GUN_ROOM)
        s_Guns[key] = name
    end
    target.Gun = name
end

local function ThreatOf(someone)
    local level = Safe.Call(function()
        return Game.GetStatsSystem():GetStatValue(someone:GetEntityID(), gamedataStatType.PowerLevel)
    end)
    local text = ""
    if type(level) == "number" and level >= 1 then text = tip("misc.esp.threat.level", { count = math.floor(level + 0.5) }) end

    local word = THREATS[Safe.Call(function() return someone:GetNPCRarity().value end) or ""]
    if not word then return text end
    return EspText.Join(text, L("misc.esp.threat." .. word), " ")
end

local function StateOf(someone, fights)
    s_Quickhack = s_Quickhack or CName.new("Quickhack")
    local hacked = Safe.Call(function()
        return Game.GetStatusEffectSystem():HasStatusEffectWithTag(someone:GetEntityID(), s_Quickhack)
    end)
    if hacked == true then return L("misc.esp.states.hacked") end
    if Safe.Call(function() return someone:GetUpperBodyStateFromBlackboard().value end) == "Reload" then
        return L("misc.esp.states.reloading")
    end
    if fights then return L("misc.esp.states.fightingyou") end

    local key = STATES[Safe.Call(function() return someone:GetHighLevelStateFromBlackboard().value end) or ""]
    return key and L(key) or ""
end

function EspPeople.Read(target, someone, player, now)
    if not Flag(someone, "IsActive") then return false end

    ReadHead(target, someone)
    local attitude = People.Attitude(someone, player)
    target.Fights = InCombat(someone, player)
    target.ForQuest = Flag(someone, "IsQuest")
    target.Beast = BEASTS[Safe.Call(function() return someone:GetNPCType().value end) or ""] == true
    target.Rank = RANK_PLAIN
    target.Tone = 3
    if attitude == FRIENDLY then
        target.Tone = 2
    elseif attitude == HOSTILE or target.Fights then
        target.Tone = 0
        target.Rank = RANK_HOSTILE
    elseif People.Aggressive(someone) then
        target.Tone = 1
        target.Rank = RANK_AGGRESSIVE
    end
    if target.Fights then target.Rank = RANK_FIGHTS end

    target.Title, target.Note, target.Health = "", "", -1
    if not now.PeopleLabels then return true end

    if now.Name then target.Title = EspText.Fit(EspText.NameOf(someone), NAME_ROOM) end
    local note = ""
    if now.State then note = StateOf(someone, target.Fights) end
    if now.Level then note = EspText.Join(note, ThreatOf(someone), GAP) end
    if now.Weapon then
        ReadGun(target, someone)
        note = EspText.Join(note, target.Gun, GAP)
    end
    target.Note = note
    if now.Health then ReadHealth(target, someone) end
    return true
end

function EspPeople.Reset()
    s_People:Start(0, 0)
    s_Drones:Start(0, 0)
    s_Guns = {}
end

return EspPeople
