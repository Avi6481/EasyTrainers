local Safe = require("Core/Safe")
local People = require("Utils/People")
local Player = require("Utils/Player")

local SlowMoGun = {
    Enabled = false,
    Seconds = 6
}

local REASON = "EasyTrainerSlowMo"
local MOST = 16
local MIN_SECONDS = 1
-- this was the freeze gun, but at 0.02 people only slowed way down and the game never stopped a body.
-- 0.00001 is the slowest the game sets itself (the breach minigame slows the world to it)
local CRAWL = 0.00001

local s_Slowed = {}
local s_Reason = nil

local function Reason()
    s_Reason = s_Reason or CName.new(REASON)
    return s_Reason
end

local function Find(hash)
    for index, entry in ipairs(s_Slowed) do
        if entry.Hash == hash then return index end
    end
    return nil
end

local function Body(entry)
    return Safe.Call(Game.FindEntityByID, entry.Id)
end

local function Slowed(body)
    return Safe.Call(function() return body:HasIndividualTimeDilation(Reason()) end) == true
end

local function Downed(body)
    return Safe.Call(function() return ScriptedPuppet.IsDefeated(body) end) == true
end

local function Ends(body, left, scene)
    if not body or not SlowMoGun.Enabled then return true end
    -- a body killed while slowed hung in its death pose until the time ran out
    if People.IsDead(body) or left <= 0 or scene then return true end
    -- a boss downed by the slowing shot would crawl through his defeat scene, the game clears it and this kept putting it back
    return Downed(body)
end

local function Release(body)
    if body and Slowed(body) then Safe.Try("Slow-mo release", function() body:UnsetIndividualTimeDilation() end) end
end

function SlowMoGun.OnHit(target, attack)
    if not SlowMoGun.Enabled or #s_Slowed >= MOST then return end
    if not People.IsBody(target) or People.IsDead(target) or not People.RealHit(attack) then return end

    local id = Safe.Call(function() return target:GetEntityID() end)
    if not id or Find(id.hash) then return end
    if People.OffLimits(target) or Downed(target) then return end

    local seconds = math.max(MIN_SECONDS, tonumber(SlowMoGun.Seconds) or 6)
    table.insert(s_Slowed, { Id = id, Hash = id.hash, Until = os.clock() + seconds })
end

function SlowMoGun.Update(player, now)
    if #s_Slowed == 0 then return end

    local scene = Player.SceneLocks(player)
    for index = #s_Slowed, 1, -1 do
        local entry = s_Slowed[index]
        local body = Body(entry)
        local left = entry.Until - now
        if Ends(body, left, scene) then
            Release(body)
            table.remove(s_Slowed, index)
        elseif not Slowed(body) then
            -- the game's hit reactions and dodges set their own time on a body and can wipe ours, so it goes back on until the time is up
            Safe.Try("Slow-mo", function() body:SetIndividualTimeDilation(Reason(), CRAWL, left) end)
        end
    end
end

function SlowMoGun.Reset()
    s_Slowed = {}
end

function SlowMoGun.Shutdown()
    for _, entry in ipairs(s_Slowed) do Release(Body(entry)) end
    s_Slowed = {}
end

return SlowMoGun
