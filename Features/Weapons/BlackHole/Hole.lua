local Safe = require("Core/Safe")
local Logger = require("Core/Logger")
local GameText = require("Utils/GameText")
local Math = require("Utils/Math")
local PickUpRules = require("Utils/PickUpRules")
local World = require("Utils/World")
local PickUpGun = require("Features/Weapons/PickUpGun")

local Hole = {
    Idle = 0,
    Open = 1,
    Closing = 2,
    CloseTime = 0.45,
    DropTime = 0.25,
    State = 0,
    Range = 35,
    Time = 6,
    Beam = false,
    Clock = 0
}

local Kinds = PickUpRules.Kinds

local BURY_DEPTH = 1000
local GRAVE_WAIT = 0.3
local PROP_REACH = 30
local GULP_AGO = 10
local TAU = math.pi * 2

function Hole.Begin(player, at, floor)
    Hole.State = Hole.Open
    Hole.Player = player
    Hole.At = at
    Hole.Floor = floor
    Hole.Age = 0
    Hole.CloseAge = 0
    Hole.Blast = false
    Hole.KickLater = false
    Hole.CarSpin = 0
    Hole.GulpAt = Hole.Clock - GULP_AGO
    Hole.Things = {}
    Hole.Eaten = {}
    Hole.Refused = {}
    Hole.RefusedCount = 0
    Hole.AllySpots = {}
    Hole.GuardSpots = {}
    Hole.AteBodies = 0
    Hole.AteCars = 0
    Hole.AteItems = 0
    Hole.Kept = 0
    Hole.Why = ""
end

function Hole.Forget()
    Hole.Begin(nil, nil, 0)
    Hole.State = Hole.Idle
    Hole.Graves = {}
end

function Hole.Note(text)
    Logger.Log("Black hole: " .. text)
end

function Hole.Key(object)
    if not object then return nil end
    return Safe.Call(function() return tostring(object:GetEntityID().hash) end)
end

function Hole.Flag(object, method, fallback)
    if not object then return fallback end
    local ok, value = pcall(function() return object[method](object) end)
    if not ok or value == nil then return fallback end
    return value == true
end

function Hole.Attached(object)
    return Hole.Flag(object, "IsAttached", false)
end

function Hole.IsQuest(object)
    return Hole.Flag(object, "IsQuest", true)
end

function Hole.Position(object)
    local at = object and Safe.Call(function() return object:GetWorldPosition() end)
    if not at then return nil end
    return { x = at.x, y = at.y, z = at.z }
end

function Hole.Held(object)
    return Safe.Call(PickUpGun.Touches, object) == true
end

function Hole.Called(object, sort)
    if sort == Kinds.Body then return "a person" end
    if sort == Kinds.Loot then return "an item" end
    local record = object and Safe.Call(function() return object:GetRecord() end)
    return GameText.RecordName(record, "a car")
end

function Hole.Refuse(object, sort)
    if Hole.Why == "" then return end
    Hole.Note("left " .. Hole.Called(object, sort) .. " alone, " .. Hole.Why)
end

function Hole.Hide(body)
    return Safe.Try("Black hole hide", function()
        local hide = HidePuppetDelayEvent.new()
        hide.m_target = body
        body:QueueEvent(hide)
        body:SetDisableRagdoll(true, true)
    end)
end

function Hole.Bury(object, spot)
    return World.Place(object, { x = spot.x, y = spot.y, z = spot.z - BURY_DEPTH }, 0, 0, 0)
end

function Hole.Grave(object, sort, spot)
    local grave = { Who = object, Key = Hole.Key(object), Sort = sort, Spot = spot, Crew = {}, Tries = 0, Next = Hole.Clock + GRAVE_WAIT }
    table.insert(Hole.Graves, grave)
    return grave
end

function Hole.Lay(thing)
    thing.Tries = 0
    thing.Next = Hole.Clock + GRAVE_WAIT
    table.insert(Hole.Graves, thing)
end

function Hole.PropReach()
    -- a prop kick only moves junk a metre or two, so far rays just rattled things that never reached the hole
    return math.min(Hole.Range, PROP_REACH)
end

function Hole.Flat(a, b)
    return math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2)
end

function Hole.Smoothstep(value)
    local t = Math.Clamp(value, 0, 1)
    return t * t * (3 - 2 * t)
end

function Hole.Lerp(k, from, to)
    return from + (to - from) * k
end

function Hole.Wrap(angle)
    return (angle + math.pi) % TAU - math.pi
end

Hole.Forget()

return Hole
