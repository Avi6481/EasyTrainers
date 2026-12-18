local Hud = require("Utils/Hud")
local Math = require("Utils/Math")
local Notify = require("Utils/Notify")
local Player = require("Utils/Player")
local GameWorld = require("Utils/World")

local Time = {
    Freeze = false,
    Sync = false,
    DayEnabled = false,
    DaySpeed = 2,
    NightEnabled = false,
    NightSpeed = 2,
    LapseEnabled = false,
    LapseSpeed = 2,
    SkipDays = 1,
    SkipHours = 1,
    SkipStep = 500,
    Smooth = true,
    Glide = 1.5,
    Now = { Hours = 0, Minutes = 0, Seconds = 0 }
}

Time.Presets = {
    { Key = "midnight", Hours = 0 },
    { Key = "dawn", Hours = 5 },
    { Key = "sunrise", Hours = 6 },
    { Key = "morning", Hours = 8 },
    { Key = "noon", Hours = 12 },
    { Key = "afternoon", Hours = 15 },
    { Key = "goldenhour", Hours = 18 },
    { Key = "sunset", Hours = 19 },
    { Key = "evening", Hours = 21 },
    { Key = "night", Hours = 23 }
}

local DAY = 86400
local HOUR = 3600
local HALF_DAY = 43200
local AHEAD = 30
local MAX_DAYS = 100
local MAX_HOURS = 23
local FREEZE_INTERVAL = 0.25
local FREEZE_DRIFT = 1
local FREEZE_JUMP = 300
local SYNC_INTERVAL = 0.5
local SKIP_INTERVAL = 0.05
local TRANSITION_INTERVAL = 0.03
local MIN_GLIDE = 0.2
local GAME_PACE = 8
local DAY_START = 6
local DAY_END = 20

local EXCLUSIVE = { Freeze = true, Sync = true }
local SPEEDS = { LapseEnabled = true, DayEnabled = true, NightEnabled = true }

local s_FreezeAt = nil
local s_FreezeElapsed = 0
local s_Announce = false
local s_SyncElapsed = 0
local s_Carry = 0
local s_Request = nil
local s_Transition = nil
local s_Skip = nil

local function System()
    return Game.GetTimeSystem()
end

local function Stamp()
    return System():GetGameTimeStamp()
end

local function SetStamp(stamp)
    System():SetGameTimeBySeconds(math.max(0, math.floor(stamp + 0.5)))
end

local function ReadTime()
    local gameTime = System():GetGameTime()
    return gameTime:Hours() % 24, gameTime:Minutes() % 60, gameTime:Seconds() % 60
end

local function SecondsOfDay()
    local hours, minutes, seconds = ReadTime()
    return (hours * HOUR) + (minutes * 60) + seconds
end

local function Format()
    local hours, minutes = ReadTime()
    return string.format("%02d:%02d", hours, minutes)
end

local function StampAt(wanted, forward)
    local stamp = Stamp()
    local into = SecondsOfDay()
    local target = math.floor(stamp) - into + wanted
    if forward then
        if target <= stamp + AHEAD then target = target + DAY end
    elseif wanted + HALF_DAY < into then
        target = target + DAY
    end
    return target
end

function Time.Set(key, value)
    Time[key] = value
    if key == "Freeze" then s_Announce = value == true end
    if not value then return end

    if EXCLUSIVE[key] then
        for mode in pairs(EXCLUSIVE) do
            if mode ~= key then Time[mode] = false end
        end
        for speed in pairs(SPEEDS) do Time[speed] = false end
        return
    end
    if SPEEDS[key] then
        for mode in pairs(EXCLUSIVE) do Time[mode] = false end
    end
end

function Time.SetClock(hours, minutes, seconds)
    s_Request = { Kind = "Clock", Wanted = (hours * HOUR) + (minutes * 60) + seconds }
    Time.Now.Hours = hours
    Time.Now.Minutes = minutes
    Time.Now.Seconds = seconds
end

function Time.Clock()
    return Time.Now.Hours, Time.Now.Minutes, Time.Now.Seconds
end

function Time.Preset(hours, key)
    s_Request = { Kind = "Preset", Wanted = hours * HOUR, Key = key }
end

local function Count(value, maximum)
    return Math.Clamp(math.floor(tonumber(value) or 1), 1, maximum)
end

function Time.Skip()
    s_Request = { Kind = "Skip", Count = Count(Time.SkipDays, MAX_DAYS), Unit = DAY, Note = "notify.world.skippeddays" }
end

function Time.SkipHoursNow()
    s_Request = { Kind = "Skip", Count = Count(Time.SkipHours, MAX_HOURS), Unit = HOUR, Note = "notify.world.skippedhours" }
end

function Time.Refresh()
    if s_Request and s_Request.Kind == "Clock" then return end

    local wanted = s_Transition and s_Transition.Wanted
    if wanted then
        Time.Now.Hours = math.floor(wanted / HOUR)
        Time.Now.Minutes = math.floor((wanted % HOUR) / 60)
        Time.Now.Seconds = wanted % 60
        return
    end
    Time.Now.Hours, Time.Now.Minutes, Time.Now.Seconds = ReadTime()
end

local function Arrived(target, note)
    -- setting the time while frozen used to snap straight back, so the frozen time moves with it
    if s_FreezeAt then s_FreezeAt = target end
    if note then Notify.Success(tip(note.Key, { name = note.Name, count = note.Count, time = Format() })) end
end

local function TimeTo(target, note, wanted)
    if not Time.Smooth then
        SetStamp(target)
        Arrived(target, note)
        return
    end
    s_Transition = { Distance = target - Stamp(), Target = target, Wanted = wanted, Note = note, Applied = 0, Elapsed = 0, Tick = 0 }
end

local function Plural(key, count)
    return key .. (count == 1 and ".one" or ".many")
end

local function StartSkip(request)
    local seconds = request.Count * request.Unit
    local note = { Key = Plural(request.Note, request.Count), Count = request.Count }
    if not Time.Smooth then
        local target = Stamp() + seconds
        SetStamp(target)
        Arrived(target, note)
        return
    end
    s_Skip = { Remaining = seconds, Note = note, Elapsed = 0 }
end

local function CanSkip(player)
    local ok, allowed = pcall(function() return GameTimeUtils.CanPlayerTimeSkip(player) end)
    if ok and type(allowed) == "boolean" then return allowed end
    return not Player.StoryHoldsClock(player)
end

local function StopSync()
    if not Time.Sync then return end
    Time.Sync = false
    Notify.Info(L("notify.world.syncoff"))
end

local function Apply(player, request)
    if request.Kind == "Skip" then
        -- skip time used to move the clock even when the game blocks its own time skip, in combat, calls, chases and scenes
        if not CanSkip(player) then return Notify.Warning(L("notify.world.clocklocked")) end
        StopSync()
        s_Transition = nil
        StartSkip(request)
        return
    end

    StopSync()
    s_Skip = nil
    if request.Kind == "Clock" then
        TimeTo(StampAt(request.Wanted, false), nil, request.Wanted)
        return
    end
    local note = request.Key and { Key = "notify.world.preset", Name = L("time." .. request.Key .. ".label") } or nil
    TimeTo(StampAt(request.Wanted, true), note)
end

local function Every(elapsed, delta, interval)
    elapsed = elapsed + delta
    if elapsed < interval then return elapsed, false end
    return 0, true
end

local function Ease(progress)
    if progress < 0.5 then return 2 * progress * progress end
    return 1 - (((-2 * progress) + 2) ^ 2) / 2
end

local function TickTransition(delta)
    local transition = s_Transition
    if not transition then return false end

    transition.Elapsed = transition.Elapsed + delta
    transition.Tick = transition.Tick + delta
    local progress = math.min(1, transition.Elapsed / math.max(MIN_GLIDE, Time.Glide))
    if progress < 1 and transition.Tick < TRANSITION_INTERVAL then return true end
    transition.Tick = 0

    if progress >= 1 then
        s_Transition = nil
        SetStamp(transition.Target)
        Arrived(transition.Target, transition.Note)
        return true
    end

    local offset = transition.Distance * Ease(progress)
    SetStamp(Stamp() + offset - transition.Applied)
    transition.Applied = offset
    return true
end

local function TickSkip(delta)
    local skip = s_Skip
    if not skip then return false end

    skip.Elapsed = skip.Elapsed + delta
    if skip.Elapsed < SKIP_INTERVAL then return true end
    skip.Elapsed = 0

    local step = math.min(math.max(1, Time.SkipStep), skip.Remaining)
    SetStamp(Stamp() + step)
    skip.Remaining = skip.Remaining - step
    if skip.Remaining > 0 then return true end

    s_Skip = nil
    Arrived(Stamp(), skip.Note)
    return true
end

local function TickFreeze(delta)
    if not Time.Freeze then
        s_FreezeAt = nil
        s_FreezeElapsed = 0
        return false
    end

    if not s_FreezeAt then
        s_FreezeAt = Stamp()
        s_FreezeElapsed = 0
        if s_Announce then Notify.Info(tip("notify.world.frozen", { time = Format() })) end
        s_Announce = false
        return true
    end

    local ready
    s_FreezeElapsed, ready = Every(s_FreezeElapsed, delta, FREEZE_INTERVAL)
    if not ready then return true end

    local stamp = Stamp()
    local drift = math.abs(stamp - s_FreezeAt)
    -- a big jump is a quest or sleeping moving the clock. freeze used to drag it back, so freeze at the new time
    if drift >= FREEZE_JUMP then
        s_FreezeAt = stamp
    elseif drift >= FREEZE_DRIFT then
        SetStamp(s_FreezeAt)
    end
    return true
end

local function TickSync(delta)
    if not Time.Sync then
        s_SyncElapsed = 0
        return
    end

    local ready
    s_SyncElapsed, ready = Every(s_SyncElapsed, delta, SYNC_INTERVAL)
    if not ready then return end

    local now = os.date("*t")
    SetStamp(StampAt((now.hour * HOUR) + (now.min * 60) + now.sec, false))
end

local function TickSpeed(delta)
    local speed = Time.LapseEnabled and Time.LapseSpeed or 1
    local hours = ReadTime()
    if hours >= DAY_START and hours < DAY_END then
        if Time.DayEnabled then speed = speed * Time.DaySpeed end
    elseif Time.NightEnabled then
        speed = speed * Time.NightSpeed
    end
    if speed <= 1 then
        s_Carry = 0
        return
    end

    s_Carry = s_Carry + ((speed - 1) * GAME_PACE * delta * GameWorld.Pace())
    if s_Carry < 1 then return end

    local target = Stamp() + s_Carry
    local whole = math.floor(target)
    s_Carry = target - whole
    SetStamp(whole)
end

local function Active()
    return Time.Freeze or Time.Sync or Time.LapseEnabled or Time.DayEnabled or Time.NightEnabled
        or s_Request ~= nil or s_Transition ~= nil or s_Skip ~= nil
end

local function Blocked()
    if s_Request or s_Transition or s_Skip then Notify.Warning(L("notify.world.scenetime")) end
    s_Request = nil
    s_Transition = nil
    s_Skip = nil
    s_FreezeAt = nil
    s_Carry = 0
end

local function Paused()
    return Hud.InMenu() or Hud.PhotoMode() or GameWorld.Frozen()
end

function Time.Update(player, delta)
    if not Active() then
        s_FreezeAt = nil
        s_Carry = 0
        return
    end

    if Player.StoryHoldsClock(player) then
        Blocked()
        return
    end

    if s_Request then
        local request = s_Request
        s_Request = nil
        Apply(player, request)
    end
    if TickTransition(delta) then return end
    -- freeze kept putting the clock back so skip days did nothing while frozen
    if TickSkip(delta) then return end
    if Paused() then return end
    if TickFreeze(delta) then return end

    TickSync(delta)
    TickSpeed(delta)
end

function Time.Reset()
    s_FreezeAt = nil
    s_FreezeElapsed = 0
    s_Announce = false
    s_SyncElapsed = 0
    s_Carry = 0
    s_Request = nil
    s_Transition = nil
    s_Skip = nil
end

function Time.Shutdown()
    Time.Reset()
end

return Time
