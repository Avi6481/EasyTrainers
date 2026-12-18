local Safe = require("Core/Safe")
local Group = require("Core/Group")
local Notify = require("Utils/Notify")
local Player = require("Utils/Player")
local Catalog = require("Features/Development/Catalog")
local Snapshot = require("Features/Development/Snapshot")
local SkillRewards = require("Features/Development/SkillRewards")
local PerkFilter = require("Features/Development/PerkFilter")
local Skills = require("Features/Development/Skills")

local Development = {
    ForceBuy = true
}

local REFRESH_INTERVAL = 0.5
local WATCH_TIME = 1

local s_Queue = {}
local s_Watch = Group.Watch(WATCH_TIME)
local s_NextRefresh = 0

local Try = Safe.Tracker()

function Development.Watch()
    local now = os.clock()
    if s_Watch:Expired(now) then Notify.Warning(L("notify.dev.save"), 6) end
    s_Watch:Touch(now)
end

function Development.Queue(action, ...)
    table.insert(s_Queue, { Action = action, Args = { n = select("#", ...), ... } })
end

local function RunQueue()
    local queue = s_Queue
    s_Queue = {}

    for _, entry in ipairs(queue) do
        Try("Development action", entry.Action, unpack(entry.Args, 1, entry.Args.n))
    end
    return #queue > 0
end

function Development.Bind(store)
    store:Bind("Development", Development, { "ForceBuy" })
    store:Bind("Development.PerkFilter", PerkFilter, { "Mode" })
end

function Development.Initialize()
end

local function NotV(player)
    local why = Player.NotV(player)
    if not why then return false end

    if #s_Queue > 0 then
        s_Queue = {}
        Notify.Warning(L(why))
    end
    return true
end

function Development.Update(player)
    local now = os.clock()
    if not s_Watch:Active(now) and #s_Queue == 0 then return end
    if NotV(player) then return end

    local data = PlayerDevelopmentSystem.GetData(player)
    if not data then return end

    if not Catalog.Loaded and not Try("Development catalog", Catalog.Load, data) then return end
    if not SkillRewards.Loaded then Try("Skill rewards", SkillRewards.Load) end

    local acted = RunQueue()
    if acted or now >= s_NextRefresh then
        s_NextRefresh = now + REFRESH_INTERVAL
        Try("Development refresh", Snapshot.Refresh, data, player)
    end
end

function Development.Reset()
    s_Queue = {}
    Skills.ClearWanted()
    Snapshot.Clear()
end

function Development.Shutdown()
    s_Queue = {}
    Skills.ClearWanted()
end

return Development
