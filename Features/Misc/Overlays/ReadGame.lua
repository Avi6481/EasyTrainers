local Safe = require("Core/Safe")
local Format = require("Features/Misc/Overlays/Format")
local ActiveList = require("Features/Misc/Overlays/ActiveList")

local ReadGame = {}

local FPS_WINDOW = 0.5
local FPS_STALE = 1.5
local LOW_AFTER = 6
local OPTIONS_ROOM = 48

local s_Fps = {}
local s_StartAt = nil

local function Clear()
    s_Fps = { At = nil, Frames = 0, Now = 0, Low = 0, Samples = 0, AllFrames = 0, AllTime = 0 }
end

Clear()

function ReadGame.Clear()
    Clear()
end

function ReadGame.Start(now)
    if not s_StartAt then s_StartAt = now end
end

function ReadGame.Forget()
    s_StartAt = nil
end

function ReadGame.StepFps(now)
    local fps = s_Fps
    if not fps.At then
        fps.At = now
        fps.Frames = 0
        return
    end

    fps.Frames = fps.Frames + 1
    local gap = now - fps.At
    if gap < FPS_WINDOW then return end

    local frames = fps.Frames
    fps.At = now
    fps.Frames = 0
    if gap > FPS_STALE or frames <= 0 then return end

    fps.Now = frames / gap
    fps.Samples = fps.Samples + 1
    fps.AllFrames = fps.AllFrames + frames
    fps.AllTime = fps.AllTime + gap
    if fps.Samples > LOW_AFTER and (fps.Low <= 0 or fps.Now < fps.Low) then fps.Low = fps.Now end
end

function ReadGame.Pause()
    s_Fps.At = nil
end

local function CanSave()
    local locked, locks = Game.IsSavingLocked()
    if not locked then return Format.Word("yes") end
    local first = type(locks) == "table" and locks[1]
    if not first then return Format.Word("no"), Format.Tones.Warn end
    local reason = EnumInt(first.reason)
    return Format.Fill("misc.overlays.text.nosave", { why = Format.Pick("misc.overlays.text.savelocks", reason) }), Format.Tones.Warn
end

ReadGame.Lines = {
    fps = function()
        if s_Fps.Now <= 0 then return "-" end
        return tostring(Format.Round(s_Fps.Now))
    end,
    frametime = function()
        if s_Fps.Now <= 0 then return "-" end
        return string.format("%.1f ms", 1000 / s_Fps.Now)
    end,
    lowfps = function()
        if s_Fps.Low <= 0 then return "-" end
        return tostring(Format.Round(s_Fps.Low))
    end,
    avgfps = function()
        if s_Fps.AllTime <= 0 then return "-" end
        return tostring(Format.Round(s_Fps.AllFrames / s_Fps.AllTime))
    end,
    session = function()
        if not s_StartAt then return "-" end
        return Format.Clock(os.clock() - s_StartAt)
    end,
    playtime = function()
        local seconds = Safe.Call(function() return EngineTime.ToFloat(Game.GetPlaythroughTime()) end)
        if not seconds then return "-" end
        return Format.Clock(seconds)
    end,
    cansave = function()
        local ok, text, tone = pcall(CanSave)
        if not ok or not text then return "-" end
        return text, tone
    end,
    options = function()
        local rows = ActiveList.Rows()
        local parts = {}
        for index, row in ipairs(rows) do parts[index] = row.Line end
        return ActiveList.Text(rows, OPTIONS_ROOM), nil, nil, parts
    end
}

return ReadGame
