local Safe = require("Core/Safe")
local Math = require("Utils/Math")

local BreachTimer = {
    Enabled = false,
    Multiplier = 3
}

local KIND = "gamedataMinigame_Def_Record"
local FIELD = ".timeLimit"
local MIN = 1.5
local MAX = 20
local DEFAULT = 3
local INTERVAL = 0.25

local Try = Safe.Tracker()

local s_Boards = nil
local s_Applied = nil
local s_Next = 0

local function Board(record)
    local id = record:GetID()
    local flat = TweakDBID.new(id, FIELD)
    local value = TweakDB:GetFlat(flat)
    if type(value) ~= "number" or value <= 0 then return nil end
    return { Record = id, Flat = flat, Value = value }
end

local function Collect()
    local boards = {}
    local records = Safe.Call(function() return TweakDB:GetRecords(KIND) end) or {}
    for _, record in ipairs(records) do
        local board = Safe.Call(Board, record)
        if board then table.insert(boards, board) end
    end
    return boards
end

local function SetBoard(board, scale)
    TweakDB:SetFlat(board.Flat, board.Value * scale)
    TweakDB:Update(board.Record)
end

-- the time stat only counts when it isn't 0 and most players have it at 0, so the boards' own time limits get scaled instead
local function Scale(scale)
    s_Boards = s_Boards or Collect()
    for _, board in ipairs(s_Boards) do Try("Breach timer", SetBoard, board, scale) end
end

local function Multiplier()
    return Math.Clamp(tonumber(BreachTimer.Multiplier) or DEFAULT, MIN, MAX)
end

function BreachTimer.Update()
    local target = BreachTimer.Enabled and Multiplier() or nil
    if target == s_Applied then return end

    local now = os.clock()
    if now < s_Next then return end
    s_Next = now + INTERVAL

    Scale(target or 1)
    s_Applied = target
end

function BreachTimer.Shutdown()
    if s_Applied then Scale(1) end
    s_Applied = nil
end

return BreachTimer
