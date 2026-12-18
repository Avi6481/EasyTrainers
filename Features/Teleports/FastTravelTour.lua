local Logger = require("Core/Logger")
local Safe = require("Core/Safe")
local Hud = require("Utils/Hud")
local Landing = require("Utils/Landing")
local Notify = require("Utils/Notify")
local Player = require("Utils/Player")
local Records = require("Utils/Records")
local Teleport = require("Utils/Teleport")
local GameWorld = require("Utils/World")
local Points = require("Features/Teleports/FastTravelPoints")

local FastTravelTour = {}

local OWNER = "Fast travel unlock"
local LOCK_FACT = "watson_prolog_lock"
local BLOCK_TAG = "BlockFastTravel"
local CHECK_INTERVAL = 0.25
local NO_GROUND = 20
local MIN_WAIT = 6
local NOTICE_INTERVAL = 4
local GIVE_UP = 6
local ABOVE = 2
local RAY_UP = 1
local RAY_DOWN = 8
local STAND = 0.2
local HOME_LIFT = 0.5
local MAX_STEP = 0.25

local s_Ids = nil
local s_Exists = nil
local s_Running = false
local s_Owner = nil
local s_Queue = {}
local s_Step = 0
local s_Target = nil
local s_Home = nil
local s_HomeYaw = 0
local s_Time = 0
local s_LastClock = nil
local s_ArrivedAt = 0
local s_CheckAt = 0
local s_Landed = false
local s_LandedAt = 0
local s_NoticeAt = 0
local s_Unlocked = 0
local s_Missed = 0

local function Load()
    if s_Ids then return end

    s_Ids = {}
    s_Exists = {}
    for index, point in ipairs(Points) do
        s_Ids[index] = Records.Key(TweakDBID.new(point[1]))
        s_Exists[index] = Safe.Call(function() return TweakDB:GetRecord(point[1]) end) ~= nil
    end
end

local function System()
    return Safe.Call(function() return Game.GetScriptableSystemsContainer():Get("FastTravelSystem") end)
end

local function Registered()
    local known = {}
    local system = System()
    if not system then return known end

    Safe.Call(function()
        for _, point in ipairs(system:GetFastTravelPoints()) do
            if point then known[Records.Key(point:GetPointRecord())] = true end
        end
    end)
    return known
end

local function Locked()
    local system = System()
    if not system or Safe.Call(function() return system:IsFastTravelEnabled() end) ~= true then return true end

    -- the tour used to carry V out of watson during the act 1 lockdown, and the points it writes into the save can't be undone
    local lock = Safe.Call(function() return Game.GetQuestsSystem():GetFactStr(LOCK_FACT) end)
    return type(lock) ~= "number" or lock >= 1
end

local function Place(player, spot, yaw)
    local ok = pcall(function()
        local angle = yaw or player:GetWorldYaw()
        Game.GetTeleportationFacility():Teleport(player, Vector4.new(spot.x, spot.y, spot.z, 1), EulerAngles.new(0, 0, angle))
    end)
    if ok then Teleport.Moved(player, spot) end
    return ok
end

local function Stop()
    s_Running = false
    s_Owner = nil
    s_Target = nil
    Landing.Hold(OWNER, false)
end

local function Finish(player, stopped, home, why)
    Stop()
    Place(player, { x = s_Home.x, y = s_Home.y, z = s_Home.z + HOME_LIFT }, s_HomeYaw)
    if home then home(true) end

    if why then return Notify.Warning(L(why)) end

    local key = stopped and "teleports.unlockft.stopped" or "teleports.unlockft.finished"
    if s_Missed > 0 then key = key .. "missed" end
    Notify.Success(tip(key, { count = s_Unlocked, missed = s_Missed }))
end

local function Halt(home)
    Stop()
    if home then home(false) end
    Notify.Warning(tip("teleports.unlockft.halted", { count = s_Unlocked }))
end

local function Next(player, known, home)
    s_Step = s_Step + 1
    while s_Step <= #s_Queue and known[s_Ids[s_Queue[s_Step]]] do s_Step = s_Step + 1 end
    if s_Step > #s_Queue then return Finish(player, false, home) end

    local point = Points[s_Queue[s_Step]]
    s_Target = { x = point[3], y = point[4], z = point[5] + ABOVE }
    s_ArrivedAt = s_Time
    s_CheckAt = s_Time + CHECK_INTERVAL
    s_Landed = false
    s_LandedAt = 0
    Place(player, s_Target)
end

local function Land(player)
    local target = s_Target
    local from = { x = target.x, y = target.y, z = target.z + RAY_UP }
    local hit = GameWorld.Ray(from, { x = target.x, y = target.y, z = target.z - RAY_DOWN })
    if not hit then return false end

    s_Landed = true
    s_LandedAt = s_Time
    s_Target = { x = target.x, y = target.y, z = hit.position.z + STAND }
    Place(player, s_Target)
    return true
end

function FastTravelTour.Running()
    return s_Running
end

function FastTravelTour.Stop(player, home)
    if not s_Running or not player then return end
    if not Player.Same(player, s_Owner) or Player.SceneHolds(player) then return Halt(home) end
    Finish(player, true, home)
end

function FastTravelTour.Start(player, home)
    if not player then return end
    if s_Running then return FastTravelTour.Stop(player, home) end
    if Player.InVehicle(player) then return Notify.Warning(L("teleports.unlockft.vehicle")) end
    if Player.StoryHolds(player) or Locked() then return Notify.Warning(L("teleports.unlockft.story")) end

    local position = Safe.Call(function() return player:GetWorldPosition() end)
    local yaw = Safe.Call(function() return player:GetWorldYaw() end)
    if not position or not yaw then return end

    Load()
    local known = Registered()
    s_Queue = {}
    for index in ipairs(Points) do
        if s_Exists[index] and not known[s_Ids[index]] then table.insert(s_Queue, index) end
    end
    if #s_Queue == 0 then return Notify.Info(L("teleports.unlockft.alldone")) end

    s_Owner = player
    s_Home = { x = position.x, y = position.y, z = position.z }
    s_HomeYaw = yaw
    s_Running = true
    s_Step = 0
    s_Time = 0
    s_LastClock = nil
    s_NoticeAt = 0
    s_Unlocked = 0
    s_Missed = 0
    Landing.Hold(OWNER, true)
    Logger.Log("Fast travel unlock: " .. #s_Queue .. " points to visit")
    Notify.Info(tip("teleports.unlockft.start", { count = #s_Queue }))
    Next(player, known, home)
end

local function Tick()
    local now = os.clock()
    local delta = s_LastClock and math.min(MAX_STEP, math.max(0, now - s_LastClock)) or 0
    s_LastClock = now
    return delta
end

local function Check(player, wait, home)
    local known = Registered()
    local index = s_Queue[s_Step]
    local done = known[s_Ids[index]] == true
    local shown = s_Time - s_LandedAt
    if s_Landed and shown < wait then return end
    if not done and s_Landed and shown < math.max(wait, MIN_WAIT) then return end

    if done then
        s_Unlocked = s_Unlocked + 1
    else
        s_Missed = s_Missed + 1
        Logger.Log("Fast travel unlock: " .. Points[index][2] .. " didn't unlock")
        if s_Unlocked == 0 and s_Missed >= GIVE_UP then return Finish(player, true, home, "teleports.unlockft.nothing") end
    end

    if s_Time >= s_NoticeAt then
        s_NoticeAt = s_Time + NOTICE_INTERVAL
        Notify.Info(tip("teleports.unlockft.progress", { step = s_Step, total = #s_Queue }))
    end
    Next(player, known, home)
end

function FastTravelTour.Update(player, wait, home)
    local delta = Tick()
    if not s_Running then return end

    -- a scene, braindance or johnny part starting mid tour used to get whatever body V had teleported every frame
    if not Player.Same(player, s_Owner) or Player.SceneHolds(player) or Player.InVehicle(player) then return Halt(home) end
    if Hud.InMenu() or Hud.PhotoMode() or GameWorld.Frozen() then return end
    s_Time = s_Time + delta

    if Player.HasTag(player, BLOCK_TAG) then
        s_ArrivedAt = s_Time
        s_LandedAt = s_Time
        if not s_Landed then Place(player, s_Target) end
        return
    end

    if not s_Landed then Place(player, s_Target) end
    if s_Time < s_CheckAt then return end
    s_CheckAt = s_Time + CHECK_INTERVAL

    if not s_Landed and not Land(player) and s_Time - s_ArrivedAt < NO_GROUND then return end
    Check(player, math.max(0, tonumber(wait) or 0), home)
end

function FastTravelTour.Reset()
    Stop()
    s_Queue = {}
    s_Home = nil
    s_LastClock = nil
end

function FastTravelTour.Shutdown(player)
    if s_Running and s_Home and Player.Same(player, s_Owner) and not Player.SceneHolds(player) then
        Place(player, { x = s_Home.x, y = s_Home.y, z = s_Home.z + HOME_LIFT }, s_HomeYaw)
    end
    FastTravelTour.Reset()
end

return FastTravelTour
