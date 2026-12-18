local Group = require("Core/Group")
local Logger = require("Core/Logger")
local Safe = require("Core/Safe")
local Math = require("Utils/Math")
local People = require("Utils/People")
local World = require("Utils/World")
local ZeroGun = require("Features/Weapons/ZeroGun")

local HomeRun = {
    Enabled = false,
    Power = 40
}

local MOST = 8
local MIN_POWER = 10
local MAX_POWER = 100
local SPEED = 6
local AWAY = 0.82
local UP = 0.57
local MIN_FLAT = 0.1
local LIMP_AGAIN = 0.25
local GIVE_UP = 1.5
local SECOND_KICK = 0.3
local STILL = 1
local CHEER_FAR = 15
local CHEER_CHANCE = 0.34
local FLIGHT = 3
local MAX_DELTA = 0.1
local RIGHT_HAND = "AttachmentSlots.WeaponRight"
local CHEERS = {
    "amb_ext_crowd_sys_cheering_small_02_radio_victory_01",
    "amb_ext_crowd_sys_cheering_small_02_radio_victory_02"
}

local s_Runs = {}
local s_Clock = Group.Clock(MAX_DELTA, true)
local s_Names = {}
local s_Melee = nil

local function Name(text)
    local name = s_Names[text]
    if not name then
        name = CName.new(text)
        s_Names[text] = name
    end
    return name
end

local function Melee(attack)
    if not s_Melee then
        local kinds = gamedataAttackType
        s_Melee = { EnumInt(kinds.Melee), EnumInt(kinds.QuickMelee), EnumInt(kinds.StrongMelee) }
    end
    local kind = Safe.Call(function() return EnumInt(attack:GetAttackType()) end)
    if kind == nil then return false end
    for _, melee in ipairs(s_Melee) do
        if kind == melee then return true end
    end
    return false
end

local function Bat(player, attack)
    local weapon = Safe.Call(function() return attack:GetWeapon() end)
    if not weapon then
        weapon = Safe.Call(function() return Game.GetTransactionSystem():GetItemInSlot(player, TweakDBID.new(RIGHT_HAND)) end)
    end
    if not weapon then return false end
    return Safe.Call(function() return weapon:GetItemData():HasTag(Name("Baseball_Bat")) end) == true
end

local function Swing(player, body)
    -- the old 7.5 hit its 600 cap at 80, so the top of the slider did nothing
    local speed = Math.Clamp(tonumber(HomeRun.Power) or 40, MIN_POWER, MAX_POWER) * SPEED
    local from = player:GetWorldPosition()
    local to = body:GetWorldPosition()
    local x, y = to.x - from.x, to.y - from.y
    local flat = math.sqrt(x * x + y * y)
    if flat < MIN_FLAT then
        local forward = player:GetWorldForward()
        x, y = forward.x, forward.y
        flat = math.sqrt(x * x + y * y)
    end
    if flat < MIN_FLAT then x, y, flat = 1, 0, 1 end
    return { x = x / flat * speed * AWAY, y = y / flat * speed * AWAY, z = speed * UP }
end

-- the game has no home run sound, these two radio crowd cheers sit in the always loaded sfx_container bank
local function Cheer(player)
    local sound = CHEERS[math.random(#CHEERS)]
    Safe.Try("Home run cheer", function() GameObject.PlaySoundEvent(player, Name(sound)) end)
end

function HomeRun.Holds(body)
    local hash = ZeroGun.Hash(body)
    for _, run in ipairs(s_Runs) do
        if run.Hash == hash then return true end
    end
    return false
end

function HomeRun.OnHit(player, target, attack)
    if not HomeRun.Enabled or not Melee(attack) or not People.IsBody(target) or HomeRun.Holds(target) then return false end
    if not Bat(player, attack) or ZeroGun.LeaveAlone(player, target) or #s_Runs >= MOST then return false end

    local run = ZeroGun.Track(target)
    local swing = run and Safe.Call(Swing, player, target)
    if not swing then return false end

    run.Swing = swing
    run.Age, run.LimpAt, run.Flight, run.Far, run.High, run.Kicks = 0, 0, 0, 0, 0, 0
    run.Rolled, run.Cheered = false, false
    table.insert(s_Runs, run)
    return true
end

local function Fly(player, run, dt)
    local body = ZeroGun.Body(run)
    if not body then return false end

    run.Age = run.Age + dt
    local at = People.Hips(body)
    if not at then return false end

    if run.Kicks == 0 then
        -- the old one-shot fling fired 0.1 s after the hit while the bat's stagger animation still held the body, so the push got lost
        -- now it keeps the body limp and only swings once the ragdoll is really on
        if ZeroGun.Ragdolling(body) then
            run.Kicks = 1
            run.Start = at
            ZeroGun.Kick(body, at, run.Swing)
            return true
        end
        if run.Age > GIVE_UP then
            Logger.Log("Home run: the body never went limp, nothing launched")
            return false
        end
        if run.Age >= run.LimpAt then
            run.LimpAt = run.Age + LIMP_AGAIN
            People.Limp(body)
        end
        return true
    end

    run.Flight = run.Flight + dt
    local x, y = at.x - run.Start.x, at.y - run.Start.y
    run.High = math.max(run.High, at.z - run.Start.z)
    run.Far = math.max(run.Far, math.sqrt(x * x + y * y))

    if run.Kicks == 1 and run.Flight > SECOND_KICK and run.Far < STILL then
        run.Kicks = 2
        ZeroGun.Kick(body, at, run.Swing)
    end
    if not run.Rolled and run.Far >= CHEER_FAR then
        run.Rolled = true
        run.Cheered = math.random() < CHEER_CHANCE
        if run.Cheered then Cheer(player) end
    end
    return run.Flight < FLIGHT
end

function HomeRun.Update(player, now)
    local dt = s_Clock:Tick(now)
    if #s_Runs == 0 then return end
    if not HomeRun.Enabled then
        s_Runs = {}
        return
    end
    if World.Frozen() then return end

    for index = #s_Runs, 1, -1 do
        if not Fly(player, s_Runs[index], dt) then table.remove(s_Runs, index) end
    end
end

function HomeRun.Reset()
    s_Runs = {}
    s_Clock:Reset()
end

function HomeRun.Shutdown()
    s_Runs = {}
end

return HomeRun
