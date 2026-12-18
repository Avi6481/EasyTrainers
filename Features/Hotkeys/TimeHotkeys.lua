local Define = require("Features/Hotkeys/Define")
local Time = require("Features/World/Time")
local SlowMotion = require("Features/World/SlowMotion")

local Toggle, Slider, Action = Define.Toggle, Define.Slider, Define.Action

local SET_TIME = "hotkeys.names.settime"

local function Mode(key)
    return function(value) Time.Set(key, value) end
end

local function Preset(preset)
    return function() Time.Preset(preset.Hours, preset.Key) end
end

local TimeHotkeys = {
    Toggle("Freeze", "time.freeze", Time, "Freeze", { Set = Mode("Freeze") }),
    Toggle("Sync", "time.sync", Time, "Sync", { Set = Mode("Sync") }),
    Slider("DaySpeed", "time.dayspeed", Time, "DaySpeed", "%.1fx", { Field = "DayEnabled", Set = Mode("DayEnabled") }),
    Slider("NightSpeed", "time.nightspeed", Time, "NightSpeed", "%.1fx", { Field = "NightEnabled", Set = Mode("NightEnabled") }),
    Slider("Lapse", "time.lapse", Time, "LapseSpeed", "%dx", { Field = "LapseEnabled", Set = Mode("LapseEnabled") }),
    Action("SkipHours", "time.skiphours", Time.SkipHoursNow),
    Action("SkipDays", "time.skipdays", Time.Skip),
    Slider("SlowMotion", "time.slowmo", SlowMotion, "Scale", "%.1fx"),
    Toggle("Smooth", "time.smooth", Time, "Smooth")
}

for index, preset in ipairs(Time.Presets) do
    local name = preset.Key:sub(1, 1):upper() .. preset.Key:sub(2)
    table.insert(TimeHotkeys, Action(name, "time." .. preset.Key, Preset(preset), {
        Break = index == 1 and "time.presets" or nil,
        Pattern = SET_TIME
    }))
end

return TimeHotkeys
