local Group = require("Core/Group")
local Safe = require("Core/Safe")
local Math = require("Utils/Math")
local People = require("Utils/People")
local PickUpRules = require("Utils/PickUpRules")
local World = require("Utils/World")

local ZeroGun = {
    Enabled = false,
    Seconds = 8
}

local MOST = 8
local MIN_SECONDS = 1
local EASE = 1.5
local RISE = 2.5
local BOB = 0.25
local BOB_SPEED = 1.6
local FASTEST = 5
local LIMP_AGAIN = 0.5
local MIN_STEP = 0.005
local CATCH_UP = 3
local MOST_PUSH = 10
local LIFT = 35
local REACH = 10000
local MAX_DELTA = 0.1
local TURN = math.pi * 2

local s_Floaters = {}
local s_Clock = Group.Clock(MAX_DELTA, true)

function ZeroGun.Track(body)
    local id = body and Safe.Call(function() return body:GetEntityID() end)
    if not id then return nil end
    return { Id = id, Hash = id.hash, LimpAt = 0 }
end

function ZeroGun.Body(entry)
    return Safe.Call(Game.FindEntityByID, entry.Id)
end

function ZeroGun.Hash(body)
    local id = body and Safe.Call(function() return body:GetEntityID() end)
    return id and id.hash
end

function ZeroGun.LeaveAlone(player, body)
    if People.OffLimits(body) or People.Tough(body) then return true end
    return PickUpRules.Refuse(player, body) ~= nil
end

function ZeroGun.Ragdolling(body)
    return Safe.Call(function() return body:IsRagdolling() end) == true
end

function ZeroGun.Kick(body, at, push)
    return Safe.Try("Ragdoll push", function()
        body:QueueEvent(CreateRagdollApplyImpulseEvent(Vector4.new(at.x, at.y, at.z, 1), Vector4.new(push.x, push.y, push.z, 0), REACH))
    end)
end

local function Capped(x, y, z, most)
    local size = Math.Length(x, y, z)
    if size <= most then return x, y, z end
    local scale = most / size
    return x * scale, y * scale, z * scale
end

function ZeroGun.Steer(floater, body, goal, fastest, dt, now)
    -- a live npc gets back up on its own, so it goes limp again whenever the ragdoll ends
    if not ZeroGun.Ragdolling(body) and now >= floater.LimpAt then
        floater.LimpAt = now + LIMP_AGAIN
        People.Limp(body)
    end

    local at = People.Hips(body)
    if not at then return end
    local last = floater.Last or at
    local step = math.max(dt, MIN_STEP)
    local px, py, pz = (at.x - last.x) / step, (at.y - last.y) / step, (at.z - last.z) / step
    floater.Last = at
    if not ZeroGun.Ragdolling(body) then return end

    local wx, wy, wz = Capped((goal.x - at.x) * CATCH_UP, (goal.y - at.y) * CATCH_UP, (goal.z - at.z) * CATCH_UP, fastest)
    local fx, fy, fz = Capped(wx - px, wy - py, wz - pz, MOST_PUSH)
    ZeroGun.Kick(body, at, { x = fx, y = fy, z = fz + LIFT * dt })
end

function ZeroGun.Holds(body)
    local hash = ZeroGun.Hash(body)
    for _, floater in ipairs(s_Floaters) do
        if floater.Hash == hash then return true end
    end
    return false
end

function ZeroGun.Drop(body)
    local hash = ZeroGun.Hash(body)
    for index = #s_Floaters, 1, -1 do
        if s_Floaters[index].Hash == hash then table.remove(s_Floaters, index) end
    end
end

function ZeroGun.OnHit(player, target, attack)
    if not ZeroGun.Enabled or #s_Floaters >= MOST or not People.RealHit(attack) then return false end
    if not People.IsBody(target) or ZeroGun.Holds(target) or ZeroGun.LeaveAlone(player, target) then return false end

    local floater = ZeroGun.Track(target)
    local start = People.Hips(target)
    if not floater or not start then return false end

    local now = os.clock()
    floater.Start, floater.Last = start, start
    floater.Born = now
    floater.Until = now + math.max(MIN_SECONDS, tonumber(ZeroGun.Seconds) or 8)
    floater.Phase = math.random() * TURN
    table.insert(s_Floaters, floater)
    return true
end

local function Drift(floater, dt, now)
    local body = ZeroGun.Body(floater)
    if not body or now >= floater.Until then return false end

    local ease = math.min(Math.Clamp((now - floater.Born) / EASE, 0, 1), Math.Clamp((floater.Until - now) / EASE, 0, 1))
    local rise = ease * (RISE + BOB * math.sin(now * BOB_SPEED + floater.Phase))
    local start = floater.Start
    ZeroGun.Steer(floater, body, { x = start.x, y = start.y, z = start.z + rise }, FASTEST, dt, now)
    return true
end

function ZeroGun.Update(_, now)
    local dt = s_Clock:Tick(now)
    if #s_Floaters == 0 then return end
    if not ZeroGun.Enabled then
        s_Floaters = {}
        return
    end
    -- with time stopped by the world map or a tutorial every frame stacked another push on the bodies
    if World.Frozen() then return end

    for index = #s_Floaters, 1, -1 do
        if not Drift(s_Floaters[index], dt, now) then table.remove(s_Floaters, index) end
    end
end

function ZeroGun.Reset()
    s_Floaters = {}
    s_Clock:Reset()
end

function ZeroGun.Shutdown()
    s_Floaters = {}
end

return ZeroGun
