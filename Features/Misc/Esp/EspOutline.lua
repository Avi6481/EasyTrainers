local Safe = require("Core/Safe")

local EspOutline = {}

EspOutline.Glows = {
    None = 0,
    Reveal = 1,
    Hostile = 2,
    Friendly = 3,
    Neutral = 4,
    Item = 5,
    Quest = 6,
    Hackable = 7,
    Distraction = 8,
    Backdoor = 9
}

local GLOW = EspOutline.Glows
local SOURCE = "EasyTrainerEsp"
local FADE = 0.2
local REFRESH = 4
local LOOT = 3
local QUEST = 5
local PROP = 6

local TYPES = {
    [GLOW.Hostile] = "HOSTILE",
    [GLOW.Friendly] = "FRIENDLY",
    [GLOW.Neutral] = "NEUTRAL",
    [GLOW.Item] = "ITEM",
    [GLOW.Quest] = "QUEST",
    [GLOW.Hackable] = "HACKABLE",
    [GLOW.Distraction] = "DISTRACTION",
    [GLOW.Backdoor] = "BACKDOOR"
}

local PROP_GLOWS = {
    [1] = GLOW.Hackable,
    [2] = GLOW.Backdoor,
    [3] = GLOW.Hostile,
    [4] = GLOW.Distraction,
    [9] = GLOW.Hackable
}

local Try = Safe.Tracker("ESP outline ")

local s_Source = nil

local function Source()
    s_Source = s_Source or CName.new(SOURCE)
    return s_Source
end

local function Highlight(id, glow, on)
    local name = TYPES[glow] or TYPES[GLOW.Neutral]
    local data = FocusForcedHighlightData.new()
    data.sourceID = id
    data.sourceName = Source()
    data.priority = EPriority.Absolute
    data.isRevealed = true
    data.inTransitionTime = FADE
    data.outTransitionTime = FADE
    data.outlineType = EFocusOutlineType[name]
    data.highlightType = EFocusForcedHighlightType[name]

    local event = ForceVisionApperanceEvent.new()
    event.forcedHighlight = data
    event.apply = on
    return event
end

local function RevealEvent(object, on)
    local event = RevealObjectEvent.new()
    local reason = gameVisionModeSystemRevealIdentifier.new()
    reason.reason = Source()
    event.reveal = on
    event.reason = reason
    object:QueueEvent(event)
end

local function Reveal(object, on)
    if pcall(RevealEvent, object, on) then return end
    GameObject.SendForceRevealObjectEvent(object, on, Source())
end

local function Outline(object, glow, on)
    local id = object:GetEntityID()
    object:QueueEvent(Highlight(id, glow, on))
    if not object:IsA("gameItemDropObject") then return end

    local item = object:GetItemEntityID()
    if item and item.hash ~= 0 then object:QueueEventForEntityID(item, Highlight(id, glow, on)) end
end

function EspOutline.Send(object, glow, on)
    if not object or glow <= GLOW.None then return end
    if glow == GLOW.Reveal then
        Try("reveal", Reveal, object, on)
        return
    end
    Try("highlight", Outline, object, glow, on)
end

local function PropGlow(target, now)
    if not now.PropOutline then return GLOW.None end
    if target.ForQuest then return GLOW.Quest end
    return PROP_GLOWS[target.Sort] or GLOW.Neutral
end

function EspOutline.For(target, now)
    if target.Kind == PROP then return PropGlow(target, now) end
    if target.Kind <= 2 then
        if not now.PeopleOutline then return GLOW.None end
    elseif not now.LootOutline then
        return GLOW.None
    end

    if target.Kind == LOOT then return target.ForQuest and GLOW.Quest or GLOW.Item end
    if target.Kind == QUEST or target.ForQuest then return GLOW.Quest end
    if target.Kind <= 1 then
        if target.Beast then return GLOW.None end
        if target.Tone <= 1 then return GLOW.Reveal end
    end
    if target.Tone == 0 then return GLOW.Hostile end
    if target.Tone == 2 then return GLOW.Friendly end
    return GLOW.Neutral
end

function EspOutline.Glow(target, object, glow, now)
    if glow == target.Glow then
        if glow > GLOW.Reveal and (target.Kind == LOOT or target.Kind == QUEST) and now - target.GlowAt > REFRESH then
            target.GlowAt = now
            EspOutline.Send(object, glow, true)
        end
        return
    end

    if target.Glow > GLOW.None then EspOutline.Send(object, target.Glow, false) end
    if glow > GLOW.None then EspOutline.Send(object, glow, true) end
    target.Glow = glow
    target.GlowAt = now
end

return EspOutline
