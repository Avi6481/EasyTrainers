local Safe = require("Core/Safe")

local Actors = {}
Actors.__index = Actors

Actors.Types = { GameObject = 1, Vehicle = 2, Device = 3, BodyDisposal = 4, Puppet = 5, Item = 6 }

local STEP_MIN = 40
local STEP_MAX = 130
local STEP_SHARE = 5

function Actors.New()
    return setmetatable({ List = nil, At = 0, Here = nil }, Actors)
end

function Actors:Start(player)
    self:Stop()
    local hud = player and Safe.Call(function() return player:GetHudManager() end)
    local list = hud and Safe.Call(function() return hud:GetAllActors() end)
    local here = player and Safe.Call(function() return player:GetWorldPosition() end)
    if type(list) ~= "table" or not here then return false end

    self.List = list
    self.At = 0
    self.Here = { x = here.x, y = here.y, z = here.z }
    return true
end

function Actors:Busy()
    return self.List ~= nil
end

function Actors:Stop()
    self.List = nil
    self.At = 0
    self.Here = nil
end

function Actors:Step(visit, wants)
    local list = self.List
    if not list then return true end

    local total = #list
    local last = math.min(total, self.At + math.max(STEP_MIN, math.min(STEP_MAX, math.floor(total / STEP_SHARE) + 1)))
    local here = self.Here
    while self.At < last do
        self.At = self.At + 1
        local actor = list[self.At]
        local kind = actor and Safe.Call(function() return EnumInt(actor:GetType()) end)
        if kind and (not wants or wants(kind)) then
            local object = Safe.Call(function() return Game.FindEntityByID(actor:GetEntityID()) end)
            local at = object and Safe.Call(function() return object:GetWorldPosition() end)
            if at then
                local distance = math.sqrt((at.x - here.x) ^ 2 + (at.y - here.y) ^ 2 + (at.z - here.z) ^ 2)
                visit(object, distance, kind)
            end
        end
    end

    if self.At < total then return false end
    self:Stop()
    return true
end

return Actors
