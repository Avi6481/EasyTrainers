local Ref = require("Core/Ref")
local Submenu = require("Navigation/Submenu")
local Widgets = require("Widgets/Widgets")
local World = require("Features/World/World")
local Time = require("Features/World/Time")
local SlowMotion = require("Features/World/SlowMotion")
local Rows = require("View/Rows")

local TimeView = {}

local KEY = "time."
local Row = Rows.Prefix(KEY)

local s_Clock = { Hours = 0, Minutes = 0, Seconds = 0 }
local s_Hour = Ref.Field(s_Clock, "Hours")
local s_Minute = Ref.Field(s_Clock, "Minutes")
local s_Second = Ref.Field(s_Clock, "Seconds")
local s_SkipDays = Ref.Field(Time, "SkipDays")
local s_SkipHours = Ref.Field(Time, "SkipHours")
local s_SkipStep = Ref.Field(Time, "SkipStep")
local s_DaySpeed = Ref.Field(Time, "DaySpeed")
local s_NightSpeed = Ref.Field(Time, "NightSpeed")
local s_LapseSpeed = Ref.Field(Time, "LapseSpeed")
local s_SlowMotion = Ref.Field(SlowMotion, "Enabled")
local s_SlowScale = Ref.Field(SlowMotion, "Scale")
local s_Smooth = Ref.Field(Time, "Smooth")
local s_Glide = Ref.Field(Time, "Glide")
local s_Modes = {}
local s_Shown = { Signature = -1, Text24 = "", Text12 = "" }
local s_PresetTimes = {}

local function Mode(key)
    local ref = s_Modes[key]
    if not ref then
        ref = Ref.New(function() return Time[key] end, function(value) Time.Set(key, value) end)
        s_Modes[key] = ref
    end
    return ref
end

local function Format12(hours, minutes, seconds)
    local hour12 = hours % 12
    if hour12 == 0 then hour12 = 12 end
    return string.format("%02d:%02d:%02d %s", hour12, minutes, seconds, hours < 12 and "AM" or "PM")
end

local function Shown(hours, minutes, seconds)
    local signature = (hours * 3600) + (minutes * 60) + seconds
    if s_Shown.Signature ~= signature then
        s_Shown.Signature = signature
        s_Shown.Text24 = string.format("%02d:%02d:%02d", hours, minutes, seconds)
        s_Shown.Text12 = Format12(hours, minutes, seconds)
    end
    return s_Shown
end

local function PresetTime(hours)
    local text = s_PresetTimes[hours]
    if not text then
        text = string.format("%02d:00", hours)
        s_PresetTimes[hours] = text
    end
    return text
end

local function Current()
    local shown = Shown(Time.Clock())
    Row.Value("current24", shown.Text24)
    Row.Value("current12", shown.Text12)
end

local function SetTime()
    Widgets.Break(L(KEY .. "settime"))
    s_Clock.Hours, s_Clock.Minutes, s_Clock.Seconds = Time.Clock()

    local changed = Widgets.SliderInt(L(KEY .. "hour.label"), s_Hour, 0, 23, 1, "%02d")
    if Widgets.Selected() then Widgets.Tip(tip(KEY .. "hour.tip", { time = Format12(s_Clock.Hours, 0, 0) })) end
    changed = Row.SliderInt("minute", s_Minute, 0, 59, 1, "%02d") or changed
    changed = Row.SliderInt("second", s_Second, 0, 59, 1, "%02d") or changed

    if changed then Time.SetClock(s_Clock.Hours, s_Clock.Minutes, s_Clock.Seconds) end
end

local function Presets()
    Widgets.Break(L(KEY .. "presets"))
    for _, preset in ipairs(Time.Presets) do
        local label = L(KEY .. preset.Key .. ".label")
        if Widgets.ValueRow(label, PresetTime(preset.Hours), true) then Time.Preset(preset.Hours, preset.Key) end
        Widgets.Tip(L(KEY .. preset.Key .. ".tip"))
    end
end

local function Skip()
    Widgets.Break(L(KEY .. "skip"))
    if Widgets.NumberActionInt(L(KEY .. "skiphours.label"), s_SkipHours, 1, 23, 1, "%d") then Time.SkipHoursNow() end
    Widgets.Tip(L(KEY .. "skiphours.tip"))
    if Widgets.NumberActionInt(L(KEY .. "skipdays.label"), s_SkipDays, 1, 100, 1, "%d") then Time.Skip() end
    Widgets.Tip(L(KEY .. "skipdays.tip"))
    Row.SliderInt("skipspeed", s_SkipStep, 100, 5000, 100, "%d")
end

local function Speed()
    Widgets.Break(L(KEY .. "speed"))
    Row.Toggle("freeze", Mode("Freeze"))
    Row.Toggle("sync", Mode("Sync"))
    Row.SliderFloat("dayspeed", s_DaySpeed, 1, 10, 0.5, "%.1fx", Mode("DayEnabled"))
    Row.SliderFloat("nightspeed", s_NightSpeed, 1, 10, 0.5, "%.1fx", Mode("NightEnabled"))
    Row.SliderInt("lapse", s_LapseSpeed, 1, 64, 1, "%dx", Mode("LapseEnabled"))
end

local function WorldSpeed()
    Widgets.Break(L(KEY .. "worldspeed"))
    Row.SliderFloat("slowmo", s_SlowScale, 0.1, 0.9, 0.1, "%.1fx", s_SlowMotion)
end

local function Options()
    Widgets.Break(L(KEY .. "options"))
    Row.Toggle("smooth", s_Smooth)
    Row.SliderFloat("glide", s_Glide, 0.5, 5, 0.5, "%.1f s")
end

local function View()
    World.Watch()

    Current()
    SetTime()
    Presets()
    Skip()
    Speed()
    WorldSpeed()
    Options()
end

TimeView.Menu = Submenu.Create("time.title", View)

return TimeView
