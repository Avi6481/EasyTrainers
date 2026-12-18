local Logger = require("Core/Logger")
local Safe = require("Core/Safe")
local Notify = require("Utils/Notify")
local Aim = require("Utils/Aim")
local People = require("Utils/People")
local Restrictions = require("Utils/Restrictions")
local Controls = require("Features/Weapons/Controls")

local Blackwall = {
    Enabled = false,
    Mode = 1
}

Blackwall.Modes = { "shoot", "look" }

local LOOK = 2
local OWNER = "Weapons.Blackwall"
local MARK = "BaseStatusEffect.SoMi_Q306_BlackwallMark"
local UPLOAD = "BaseStatusEffect.SoMi_Q306_BlackwallHackUpload"
local HACK_TAG = "BlackwallHack"
local JOHNNY_GLITCH = "BaseStatusEffect.JohnnySicknessMedium"
local KNOCKDOWN = "BaseStatusEffect.Knockdown"
local MAX_DISTANCE = 70
local GLITCH_TIME = 3
local KID_MESSAGES = 6
local SHOVE_STRIKES = { [3] = true, [5] = true, [6] = true }
local TOAST_WAIT = 3

local s_KidStrikes = 0
local s_GlitchUntil = nil
local s_HackTag = nil
local s_Targets = {}
local s_Queued = {}
local s_Toasts = {}

function Blackwall.Looking()
    return Blackwall.Enabled and Blackwall.Mode == LOOK
end

function Blackwall.Shooting()
    return Blackwall.Enabled and Blackwall.Mode ~= LOOK
end

local function Queue(target)
    local hash = Safe.Call(function() return tostring(target:GetEntityID().hash) end)
    if not hash or s_Queued[hash] then return end
    s_Queued[hash] = true
    table.insert(s_Targets, target)
end

-- full auto lands a hit every few frames, so the same toast waits a few seconds before it shows again
local function Toast(key, now)
    if now < (s_Toasts[key] or 0) then return end
    s_Toasts[key] = now + TOAST_WAIT
    Notify.Warning(L(key), 2)
end

local function Usable(player, target)
    if not target or Aim.IsOwn(player, target) then return false end

    if not Safe.Call(function() return target:IsNPC() end) then return false end
    return not Safe.Call(function() return target:IsDead() end)
end

local function FindTarget(player)
    local target = Aim.Object(player)
    if Usable(player, target) then return target end

    local targeting = Game.GetTargetingSystem()
    local closest = Safe.Call(function()
        local query = TSQ_NPC()
        query.maxDistance = MAX_DISTANCE
        return targeting:GetObjectClosestToCrosshair(player, EulerAngles.new(0, 0, 0), query)
    end)
    if Usable(player, closest) then return closest end
    return nil
end

local function IsChild(target)
    return Safe.Call(function() return target:GetRecord():IsChild() end) == true
end

-- johnny's sickness never runs out and saves by default, a save in this 3 s window kept the glitch on v for good
local function JohnnyShove(player, now)
    Restrictions.Clear(OWNER)
    Restrictions.Add(OWNER, player, JOHNNY_GLITCH)
    Restrictions.Add(OWNER, player, KNOCKDOWN)
    s_GlitchUntil = now + GLITCH_TIME
end

local function Scold(player, now)
    s_KidStrikes = s_KidStrikes + 1
    if SHOVE_STRIKES[s_KidStrikes] then JohnnyShove(player, now) end

    local message = L("weapons.blackwall.kid" .. math.min(s_KidStrikes, KID_MESSAGES))
    if s_KidStrikes < KID_MESSAGES then
        Notify.Warning(message, 4)
        return
    end

    Notify.Warning(message, 6)
    Blackwall.Enabled = false
    s_KidStrikes = 0
end

local function Hack(player, target, now)
    if not Usable(player, target) then return end
    local system = Game.GetStatusEffectSystem()
    if not system then return end
    if IsChild(target) then return Scold(player, now) end

    -- the upload chains into the q306 force kill with the kill flag, it went straight through companions
    if People.Spared(player, target) or People.Tough(target) then return Toast("notify.weapons.blackwalloff", now) end

    local id = target:GetEntityID()
    s_HackTag = s_HackTag or CName.new(HACK_TAG)
    if system:HasStatusEffectWithTag(id, s_HackTag) then return end

    local record, entity = player:GetRecordID(), player:GetEntityID()
    local marked = system:ApplyStatusEffect(id, TweakDBID.new(MARK), record, entity)
    local uploaded = system:ApplyStatusEffect(id, TweakDBID.new(UPLOAD), record, entity)
    if not marked and not uploaded then return Toast("notify.weapons.blackwallfailed", now) end
    Logger.Log("Blackwall: uploaded to " .. tostring(id.hash))
end

function Blackwall.OnHit(target)
    if target and Blackwall.Shooting() then Queue(target) end
end

function Blackwall.Use(player)
    local target = FindTarget(player)
    if not target then return Notify.Info(L("notify.weapons.blackwallnone"), 2) end
    Queue(target)
end

local function Glitch(now)
    if not s_GlitchUntil or now < s_GlitchUntil then return end
    s_GlitchUntil = nil
    Restrictions.Clear(OWNER)
end

function Blackwall.Update(player, now)
    Glitch(now)
    if Blackwall.Looking() and Controls.Pressed("Blackwall") then Blackwall.Use(player) end
    if #s_Targets == 0 then return end

    local targets = s_Targets
    s_Targets, s_Queued = {}, {}
    for _, target in ipairs(targets) do
        if not Blackwall.Enabled then return end
        Safe.Try("Blackwall hack", Hack, player, target, now)
    end
end

function Blackwall.Reset()
    s_GlitchUntil = nil
    s_Targets, s_Queued, s_Toasts = {}, {}, {}
    Restrictions.Clear(OWNER)
end

function Blackwall.Shutdown()
    Blackwall.Reset()
end

return Blackwall
