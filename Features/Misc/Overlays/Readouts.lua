local Logger = require("Core/Logger")
local Safe = require("Core/Safe")
local Context = require("Features/Misc/Overlays/Context")
local ReadYou = require("Features/Misc/Overlays/ReadYou")
local ReadProgress = require("Features/Misc/Overlays/ReadProgress")
local ReadBuild = require("Features/Misc/Overlays/ReadBuild")
local ReadGadgets = require("Features/Misc/Overlays/ReadGadgets")
local ReadFighting = require("Features/Misc/Overlays/ReadFighting")
local HitMeter = require("Features/Misc/Overlays/HitMeter")
local ReadWeapon = require("Features/Misc/Overlays/ReadWeapon")
local ReadMoving = require("Features/Misc/Overlays/ReadMoving")
local ReadPosition = require("Features/Misc/Overlays/ReadPosition")
local ReadVehicle = require("Features/Misc/Overlays/ReadVehicle")
local ReadWorld = require("Features/Misc/Overlays/ReadWorld")
local ReadTarget = require("Features/Misc/Overlays/ReadTarget")
local ReadMission = require("Features/Misc/Overlays/ReadMission")
local ReadGame = require("Features/Misc/Overlays/ReadGame")

local Readouts = {}

Readouts.Groups = { "you", "progress", "build", "gadgets", "fighting", "weapon", "moving", "position", "vehicle", "world", "target", "mission", "game" }

Readouts.Lines = {
    { Key = "health", Group = "you", Rate = "Fast" },
    { Key = "healthpct", Group = "you", Rate = "Fast" },
    { Key = "healthregen", Group = "you", Rate = "Slow" },
    { Key = "stamina", Group = "you", Rate = "Fast" },
    { Key = "ram", Group = "you", Rate = "Fast" },
    { Key = "ramregen", Group = "you", Rate = "Slow" },
    { Key = "oxygen", Group = "you", Rate = "Fast" },
    { Key = "armor", Group = "you", Rate = "Slow" },
    { Key = "carry", Group = "you", Rate = "Slow" },
    { Key = "carryleft", Group = "you", Rate = "Slow" },
    { Key = "money", Group = "you", Rate = "Slow" },
    { Key = "earned", Group = "you", Rate = "Slow" },
    { Key = "level", Group = "progress", Rate = "Slow" },
    { Key = "xp", Group = "progress", Rate = "Slow" },
    { Key = "cred", Group = "progress", Rate = "Slow" },
    { Key = "points", Group = "progress", Rate = "Slow" },
    { Key = "spent", Group = "progress", Rate = "Slow" },
    { Key = "attributes", Group = "progress", Rate = "Slow" },
    { Key = "skills", Group = "progress", Rate = "Slow" },
    { Key = "headhunter", Group = "progress", Rate = "Slow" },
    { Key = "netrunner", Group = "progress", Rate = "Slow" },
    { Key = "shinobi", Group = "progress", Rate = "Slow" },
    { Key = "solo", Group = "progress", Rate = "Slow" },
    { Key = "engineer", Group = "progress", Rate = "Slow" },
    { Key = "cars", Group = "progress", Rate = "Late" },
    { Key = "homes", Group = "progress", Rate = "Late" },
    { Key = "travelpoints", Group = "progress", Rate = "Late" },
    { Key = "tarot", Group = "progress", Rate = "Late" },
    { Key = "gigs", Group = "progress", Rate = "Late" },
    { Key = "sidejobs", Group = "progress", Rate = "Late" },
    { Key = "psychos", Group = "progress", Rate = "Late" },
    { Key = "critchance", Group = "build", Rate = "Slow" },
    { Key = "critdamage", Group = "build", Rate = "Slow" },
    { Key = "headshot", Group = "build", Rate = "Slow" },
    { Key = "quickcrit", Group = "build", Rate = "Slow" },
    { Key = "quickdamage", Group = "build", Rate = "Slow" },
    { Key = "mitchance", Group = "build", Rate = "Slow" },
    { Key = "mitstrength", Group = "build", Rate = "Slow" },
    { Key = "evasion", Group = "build", Rate = "Slow" },
    { Key = "resist", Group = "build", Rate = "Slow" },
    { Key = "falldamage", Group = "build", Rate = "Slow" },
    { Key = "movespeed", Group = "build", Rate = "Slow" },
    { Key = "cyberware", Group = "build", Rate = "Slow" },
    { Key = "heals", Group = "gadgets", Rate = "Slow" },
    { Key = "grenades", Group = "gadgets", Rate = "Slow" },
    { Key = "launcher", Group = "gadgets", Rate = "Slow" },
    { Key = "os", Group = "gadgets", Rate = "Slow" },
    { Key = "oscharge", Group = "gadgets", Rate = "Fast" },
    { Key = "effects", Group = "gadgets", Rate = "Slow" },
    { Key = "combat", Group = "fighting", Rate = "Slow" },
    { Key = "enemies", Group = "fighting", Rate = "Slow" },
    { Key = "nearest", Group = "fighting", Rate = "Slow" },
    { Key = "lasthit", Group = "fighting", Rate = "Fast", Track = "Hits" },
    { Key = "besthit", Group = "fighting", Rate = "Fast", Track = "Hits" },
    { Key = "livedps", Group = "fighting", Rate = "Fast", Track = "Hits" },
    { Key = "dealt", Group = "fighting", Rate = "Fast", Track = "Hits" },
    { Key = "hurt", Group = "fighting", Rate = "Fast", Track = "Hits" },
    { Key = "downs", Group = "fighting", Rate = "Slow" },
    { Key = "downsall", Group = "fighting", Rate = "Slow" },
    { Key = "shots", Group = "fighting", Rate = "Slow" },
    { Key = "quickhacks", Group = "fighting", Rate = "Slow" },
    { Key = "wanted", Group = "fighting", Rate = "Slow" },
    { Key = "stars", Group = "fighting", Rate = "Fast" },
    { Key = "police", Group = "fighting", Rate = "Slow" },
    { Key = "weapon", Group = "weapon", Rate = "Slow" },
    { Key = "tier", Group = "weapon", Rate = "Slow" },
    { Key = "ammo", Group = "weapon", Rate = "Fast" },
    { Key = "mag", Group = "weapon", Rate = "Slow" },
    { Key = "dps", Group = "weapon", Rate = "Slow" },
    { Key = "hitdmg", Group = "weapon", Rate = "Slow" },
    { Key = "firerate", Group = "weapon", Rate = "Slow" },
    { Key = "reload", Group = "weapon", Rate = "Slow" },
    { Key = "range", Group = "weapon", Rate = "Slow" },
    { Key = "charge", Group = "weapon", Rate = "Fast" },
    { Key = "speed", Group = "moving", Rate = "Fast", Track = "Motion" },
    { Key = "topspeed", Group = "moving", Rate = "Fast", Track = "Motion" },
    { Key = "climb", Group = "moving", Rate = "Fast" },
    { Key = "move", Group = "moving", Rate = "Fast" },
    { Key = "travelled", Group = "moving", Rate = "Fast", Track = "Travel" },
    { Key = "height", Group = "moving", Rate = "Slow" },
    { Key = "coords", Group = "position", Rate = "Fast" },
    { Key = "posx", Group = "position", Rate = "Fast" },
    { Key = "posy", Group = "position", Rate = "Fast" },
    { Key = "posz", Group = "position", Rate = "Fast" },
    { Key = "heading", Group = "position", Rate = "Fast" },
    { Key = "angle", Group = "position", Rate = "Fast" },
    { Key = "pitch", Group = "position", Rate = "Fast" },
    { Key = "fov", Group = "position", Rate = "Fast" },
    { Key = "vehicle", Group = "vehicle", Rate = "Slow" },
    { Key = "carinfo", Group = "vehicle", Rate = "Slow" },
    { Key = "carhealth", Group = "vehicle", Rate = "Slow" },
    { Key = "gear", Group = "vehicle", Rate = "Fast" },
    { Key = "rpm", Group = "vehicle", Rate = "Fast" },
    { Key = "tires", Group = "vehicle", Rate = "Slow" },
    { Key = "riders", Group = "vehicle", Rate = "Slow" },
    { Key = "launch", Group = "vehicle", Rate = "Fast", Track = "Launch" },
    { Key = "airtime", Group = "vehicle", Rate = "Fast", Track = "Stunts" },
    { Key = "jump", Group = "vehicle", Rate = "Fast", Track = "Stunts" },
    { Key = "flips", Group = "vehicle", Rate = "Fast", Track = "Stunts" },
    { Key = "race", Group = "vehicle", Rate = "Slow" },
    { Key = "autodrive", Group = "vehicle", Rate = "Slow" },
    { Key = "area", Group = "world", Rate = "Slow" },
    { Key = "gangs", Group = "world", Rate = "Slow" },
    { Key = "zone", Group = "world", Rate = "Slow" },
    { Key = "clock", Group = "world", Rate = "Slow" },
    { Key = "rain", Group = "world", Rate = "Slow" },
    { Key = "music", Group = "world", Rate = "Slow" },
    { Key = "timespeed", Group = "world", Rate = "Slow" },
    { Key = "people", Group = "world", Rate = "Slow" },
    { Key = "target", Group = "target", Rate = "Slow" },
    { Key = "targethp", Group = "target", Rate = "Slow" },
    { Key = "targetside", Group = "target", Rate = "Slow" },
    { Key = "targetrank", Group = "target", Rate = "Slow" },
    { Key = "quest", Group = "mission", Rate = "Slow" },
    { Key = "questtype", Group = "mission", Rate = "Slow" },
    { Key = "objective", Group = "mission", Rate = "Slow" },
    { Key = "objdist", Group = "mission", Rate = "Slow" },
    { Key = "waypoint", Group = "mission", Rate = "Slow" },
    { Key = "timer", Group = "mission", Rate = "Slow" },
    { Key = "fps", Group = "game", Rate = "Fast", Track = "Fps" },
    { Key = "avgfps", Group = "game", Rate = "Fast", Track = "Fps" },
    { Key = "frametime", Group = "game", Rate = "Fast", Track = "Fps" },
    { Key = "lowfps", Group = "game", Rate = "Fast", Track = "Fps" },
    { Key = "session", Group = "game", Rate = "Slow" },
    { Key = "playtime", Group = "game", Rate = "Slow" },
    { Key = "cansave", Group = "game", Rate = "Slow" },
    { Key = "options", Group = "game", Rate = "Fast" }
}

local READERS = {
    ReadYou.Lines,
    ReadProgress.Lines,
    ReadBuild.Lines,
    ReadGadgets.Lines,
    ReadFighting.Lines,
    HitMeter.Lines,
    ReadWeapon.Lines,
    ReadMoving.Lines,
    ReadPosition.Lines,
    ReadVehicle.Lines,
    ReadWorld.Lines,
    ReadTarget.Lines,
    ReadMission.Lines,
    ReadGame.Lines
}

local RATES = { Fast = 0, Slow = 0.5, Late = 5 }
local TICK = 0.1
local MAX_TEXT = 60
local START_RETRY = 1

Readouts.ByKey = {}
Readouts.InGroup = {}

for _, group in ipairs(Readouts.Groups) do Readouts.InGroup[group] = {} end

for _, line in ipairs(Readouts.Lines) do
    for _, reader in ipairs(READERS) do
        if reader[line.Key] then line.Read = reader[line.Key] end
    end
    Readouts.ByKey[line.Key] = line
    table.insert(Readouts.InGroup[line.Group], line)
end

local s_Values = {}
local s_NextTick = 0
local s_Started = false
local s_StartAt = 0
local s_Failed = {}
local s_Tracks = {}

local Try = Safe.Tracker("Overlay step ")

local function Cut(text)
    if #text <= MAX_TEXT then return text end
    local cut, count = "", 0
    for character in text:gmatch("[%z\1-\127\194-\244][\128-\191]*") do
        count = count + 1
        if count > MAX_TEXT - 3 then break end
        cut = cut .. character
    end
    return cut .. "..."
end

local function Read(line, now)
    local ok, text, tone, label, parts = pcall(line.Read)
    if not ok then
        if not s_Failed[line.Key] then
            s_Failed[line.Key] = true
            Logger.Log("Overlay line " .. line.Key .. " failed: " .. tostring(text))
        end
        text, tone, label, parts = "-", nil, nil, nil
    end
    text = tostring(text or "")
    if text == "" then text = "-" end
    s_Values[line.Key] = { Text = Cut(text), Tone = tone or 0, Label = label, Parts = parts, ReadAt = now }
end

local function Start(now)
    if s_Started or now < s_StartAt then return end
    s_StartAt = now + START_RETRY
    ReadGame.Start(now)
    local money = ReadYou.Start()
    local downs = ReadFighting.Start()
    s_Started = money and downs
end

local function Tracks(wanted)
    local tracks = s_Tracks
    for track in pairs(tracks) do tracks[track] = nil end
    for key in pairs(wanted) do
        local line = Readouts.ByKey[key]
        if line and line.Track then tracks[line.Track] = true end
    end
    return tracks
end

local function Step(tracks, now)
    HitMeter.Watch(tracks.Hits == true)
    if tracks.Fps then Try("fps", ReadGame.StepFps, now) else ReadGame.Pause() end
    if tracks.Travel then Try("travel", ReadMoving.StepTravel, now) end
    if tracks.Motion or tracks.Launch then Try("motion", ReadMoving.StepMotion, now) end
    if tracks.Stunts then Try("stunts", ReadVehicle.StepStunts, now) end
    if tracks.Launch then Try("launch", ReadVehicle.StepLaunch, now) end
end

function Readouts.Update(player, now, wanted)
    Context.Begin(player, now)
    Start(now)
    Step(Tracks(wanted), now)

    if now < s_NextTick then return end
    s_NextTick = now + TICK
    for key in pairs(wanted) do
        local line = Readouts.ByKey[key]
        local value = s_Values[key]
        if line and line.Read and (not value or now - value.ReadAt >= RATES[line.Rate] or now < value.ReadAt) then
            Read(line, now)
        end
    end
end

function Readouts.Value(key)
    return s_Values[key]
end

function Readouts.Reset()
    s_Values = {}
    s_NextTick = 0
    s_Started = false
    s_StartAt = 0
    Context.Clear()
    ReadYou.Forget()
    ReadFighting.Forget()
    ReadGame.Forget()
    ReadGame.Clear()
    ReadMoving.Clear()
    ReadVehicle.Clear()
    ReadTarget.Clear()
    HitMeter.Watch(false)
    HitMeter.Clear()
end

return Readouts
