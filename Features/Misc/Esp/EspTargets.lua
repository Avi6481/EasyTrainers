local Safe = require("Core/Safe")
local EspOutline = require("Features/Misc/Esp/EspOutline")

local EspTargets = {}

EspTargets.Kinds = { Person = 0, Drone = 1, Device = 2, Loot = 3, Car = 4, Quest = 5, Prop = 6 }

local KIND = EspTargets.Kinds
local GONE_TIME = 1
local HEAD = "Head"

local s_List = {}
local s_Head = nil

function EspTargets.List()
    return s_List
end

function EspTargets.Flag(object, method)
    return Safe.Call(function() return object[method](object) end) == true
end

function EspTargets.IsA(object, class)
    return object ~= nil and Safe.Call(function() return object:IsA(class) end) == true
end

function EspTargets.Head(object)
    s_Head = s_Head or CName.new(HEAD)
    local ok, found, at = pcall(function() return AIActionHelper.GetTargetSlotPosition(object, s_Head) end)
    if not ok or not found or not at then return nil end
    return at
end

function EspTargets.Living(target)
    return target.Kind <= KIND.Drone
end

function EspTargets.Key(object)
    local hash = object and Safe.Call(function() return object:GetEntityID().hash end)
    return hash and tostring(hash) or nil
end

function EspTargets.Object(target)
    return Safe.Call(function() return Game.FindEntityByID(target.Id) end)
end

function EspTargets.Point(object)
    local at = object and Safe.Call(function() return object:GetWorldPosition() end)
    if not at then return nil end
    return { x = at.x, y = at.y, z = at.z }
end

function EspTargets.Create(object, kind, key)
    local id = Safe.Call(function() return object:GetEntityID() end)
    local spot = EspTargets.Point(object)
    if not id or not spot then return nil end

    local target = {
        Kind = kind, Key = key, Id = id, Spot = spot,
        Lean = { x = 0, y = 0, z = 0 }, LeanGoal = { x = 0, y = 0, z = 0 }, LeanReady = false,
        Still = false, Placed = false, Gone = false, GoneAt = 0,
        Far = 0, Rank = 0, Tone = 3, Sort = -1, ForQuest = false, Fights = false, Beast = false, Dim = 1,
        Title = "", Note = "", Health = -1, HealthText = "", Gun = "", GunKey = nil,
        Best = nil, Amount = 0, Count = 0, NextRead = 0,
        Glow = EspOutline.Glows.None, GlowAt = 0,
        Tagged = false, Alpha = 0, RingAlpha = 0, X = 0, Y = 0, FootX = 0, FootY = 0,
        Front = false, Inside = false, FootFront = false, Push = 0, PushGoal = 0, Crowded = false, Room = 1
    }
    table.insert(s_List, target)
    return target
end

function EspTargets.Find(key, living)
    for _, target in ipairs(s_List) do
        if not target.Gone and target.Key == key and EspTargets.Living(target) == living then return target end
    end
    return nil
end

function EspTargets.Drop(target, now, object)
    if target.Glow > EspOutline.Glows.None then
        EspOutline.Glow(target, object or EspTargets.Object(target), EspOutline.Glows.None, now)
    end
    target.Gone = true
    target.GoneAt = now
end

function EspTargets.Settle(list, kind, now)
    local keys, wanted = {}, {}
    for index, object in ipairs(list.Objects) do
        local key = EspTargets.Key(object)
        keys[index] = key or false
        if key then wanted[key] = true end
    end

    for _, target in ipairs(s_List) do
        if not target.Gone and target.Kind == kind and not wanted[target.Key] then EspTargets.Drop(target, now) end
    end

    local living = kind <= KIND.Drone
    for index, object in ipairs(list.Objects) do
        local key = keys[index]
        if key then
            local known = EspTargets.Find(key, living)
            if known and known.Kind ~= kind and kind ~= KIND.Quest then
                EspTargets.Drop(known, now, object)
                known = nil
            end
            if not known then
                local twin = living and EspTargets.Find(key, false)
                if twin then EspTargets.Drop(twin, now, object) end
                EspTargets.Create(object, kind, key)
            end
        end
    end
end

function EspTargets.Sweep(all, now)
    for index = #s_List, 1, -1 do
        local target = s_List[index]
        if target.Gone and (all or (target.Alpha <= 0 and target.RingAlpha <= 0) or now - target.GoneAt > GONE_TIME) then
            table.remove(s_List, index)
        end
    end
end

local function Attached(object)
    return object ~= nil and Safe.Call(function() return object:IsAttached() end) == true
end

function EspTargets.Clear(send, now)
    if send then
        for _, target in ipairs(s_List) do
            if target.Glow > EspOutline.Glows.None then
                local object = EspTargets.Object(target)
                if Attached(object) then EspOutline.Glow(target, object, EspOutline.Glows.None, now) end
            end
        end
    end
    s_List = {}
end

return EspTargets
