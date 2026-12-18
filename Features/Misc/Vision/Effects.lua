local Safe = require("Core/Safe")
local Player = require("Utils/Player")

local Effects = {}

local SLOTS = 4
local TAG = "EasyTrainerVision"

local s_Body = nil
local s_Running = {}
local s_Names = {}
local s_Tags = {}

local function Name(text)
    local name = s_Names[text]
    if not name then
        name = CName.new(text)
        s_Names[text] = name
    end
    return name
end

local function Tag(slot)
    local tag = s_Tags[slot]
    if not tag then
        tag = CName.new(TAG .. slot)
        s_Tags[slot] = tag
    end
    return tag
end

local function Attached(body)
    return body ~= nil and Safe.Call(function() return body:IsAttached() end) == true
end

local function Forget()
    for slot = 1, SLOTS do s_Running[slot] = "" end
end

local function Play(body, slot, effect)
    Safe.Call(function()
        local event = entSpawnEffectEvent.new()
        event.effectName = Name(effect)
        event.effectInstanceName = Tag(slot)
        event.persistOnDetach = false
        body:QueueEvent(event)
    end)
end

local function Fade(body, slot, effect)
    Safe.Call(function()
        local event = entBreakEffectLoopEvent.new()
        event.effectName = Tag(slot)
        body:QueueEvent(event)
    end)
    if effect == "" then return end
    Safe.Call(function()
        local named = entBreakEffectLoopEvent.new()
        named.effectName = Name(effect)
        body:QueueEvent(named)
    end)
end

-- the exe reads like the tag alone stops it but nobody has seen that in game yet,
-- so the stop by name stays as a fallback even though it can end the game's own copy (the sneak look)
local function Kill(body, slot, effect)
    Safe.Call(function()
        local event = entKillEffectEvent.new()
        event.effectName = Tag(slot)
        body:QueueEvent(event)
    end)
    if effect == "" then return end
    Safe.Call(function()
        local named = entKillEffectEvent.new()
        named.effectName = Name(effect)
        body:QueueEvent(named)
    end)
end

local function Shared(slot, effect)
    for other = 1, SLOTS do
        if other ~= slot and s_Running[other] == effect then return true end
    end
    return false
end

function Effects.Any()
    for slot = 1, SLOTS do
        if s_Running[slot] and s_Running[slot] ~= "" then return true end
    end
    return false
end

function Effects.Clear()
    if Attached(s_Body) then
        for slot = 1, SLOTS do
            local effect = s_Running[slot]
            if effect and effect ~= "" then Kill(s_Body, slot, effect) end
        end
    end
    Forget()
end

function Effects.Follow(body)
    if s_Body and Player.Same(body, s_Body) then return end
    if s_Body then Effects.Clear() end
    s_Body = body
    Forget()
end

function Effects.Set(slot, effect)
    effect = effect or ""
    local old = s_Running[slot] or ""
    if not s_Body or old == effect then return end

    -- stop the old one first, switching looks used to play the new effect on top of the one still running
    if old ~= "" then
        local named = Shared(slot, old) and "" or old
        if effect == "" then
            Fade(s_Body, slot, named)
        else
            Kill(s_Body, slot, named)
        end
    end
    if effect ~= "" then Play(s_Body, slot, effect) end
    s_Running[slot] = effect
end

function Effects.Drop()
    Effects.Clear()
    s_Body = nil
end

Forget()

return Effects
