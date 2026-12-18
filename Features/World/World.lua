local Group = require("Core/Group")
local Safe = require("Core/Safe")

local World = {}

World.Time = require("Features/World/Time")
World.SlowMotion = require("Features/World/SlowMotion")
World.Weather = require("Features/World/Weather")
World.Facts = require("Features/World/Facts")

local FEATURES = {
    {
        "Time", World.Time,
        {
            "Freeze", "Sync", "DayEnabled", "DaySpeed", "NightEnabled", "NightSpeed", "LapseEnabled", "LapseSpeed", "SkipDays",
            "SkipHours", "SkipStep", "Smooth", "Glide"
        }
    },
    { "SlowMotion", World.SlowMotion, { "Enabled", "Scale" } },
    { "Weather", World.Weather, { "Freeze", "Blend" } },
    { "Facts", World.Facts, { "KeepCensorship", "Kept" } }
}

local WATCH_TIME = 1
local MAX_DELTA = 0.1

local Try = Safe.Tracker()

local s_Queue = Group.Queue("World action", Try)
local s_Watch = Group.Watch(WATCH_TIME)
local s_Clock = Group.Clock(MAX_DELTA, true)

function World.Watch()
    s_Watch:Touch()
end

function World.Watching()
    return s_Watch:Active()
end

function World.Run(action)
    s_Queue:Add(action)
end

function World.Bind(store)
    Group.Bind(store, "World", FEATURES)
end

function World.Initialize()
end

function World.Update(player)
    local now = os.clock()
    local delta = s_Clock:Tick(now)

    s_Queue:Flush(player)
    Try("Time", World.Time.Update, player, delta)
    Try("Slow motion", World.SlowMotion.Update)
    Try("Weather", World.Weather.Update)
    Try("Facts", World.Facts.Update, now)

    if not World.Watching() then return end
    Try("Time refresh", World.Time.Refresh)
    Try("Weather refresh", World.Weather.Refresh)
end

function World.Draw()
    Group.Each(FEATURES, Try, "Draw")
end

function World.Reset()
    s_Queue:Clear()
    s_Clock:Reset()
    Group.Each(FEATURES, Try, "Reset")
end

function World.Shutdown(player)
    s_Queue:Clear()
    Group.Each(FEATURES, Try, "Shutdown", player)
end

return World
