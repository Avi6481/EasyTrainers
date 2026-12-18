local Safe = require("Core/Safe")
local Player = require("Utils/Player")

local Context = {}

local NONE = false

local s_Tick = {}
local s_Names = {}

function Context.Begin(player, now)
    for name in pairs(s_Tick) do s_Tick[name] = nil end
    s_Tick.Player = player
    s_Tick.Now = now
end

function Context.Clear()
    s_Tick = {}
end

function Context.Player()
    return s_Tick.Player
end

function Context.Now()
    return s_Tick.Now or os.clock()
end

local function Cached(name, read)
    local value = s_Tick[name]
    if value == nil then
        value = Safe.Call(read)
        if value == nil then value = NONE end
        s_Tick[name] = value
    end
    if value == NONE then return nil end
    return value
end

function Context.Name(text)
    local name = s_Names[text]
    if not name then
        name = CName.new(text)
        s_Names[text] = name
    end
    return name
end

function Context.Main()
    return Cached("Main", Player.Main) or s_Tick.Player
end

function Context.Id(object)
    object = object or s_Tick.Player
    return object and Safe.Call(function() return object:GetEntityID() end)
end

function Context.Stat(statName, object)
    local id = Context.Id(object)
    if not id then return 0 end
    return Safe.Call(function() return Game.GetStatsSystem():GetStatValue(id, gamedataStatType[statName]) end) or 0
end

function Context.HasPool(poolName, object)
    local id = Context.Id(object)
    if not id then return false end
    return Safe.Call(function() return Game.GetStatPoolsSystem():IsStatPoolAdded(id, gamedataStatPoolType[poolName]) end) == true
end

function Context.Pool(poolName, percent, object)
    local id = Context.Id(object)
    if not id then return 0 end
    return Safe.Call(function()
        return Game.GetStatPoolsSystem():GetStatPoolValue(id, gamedataStatPoolType[poolName], percent == true)
    end) or 0
end

function Context.PoolMax(poolName, object)
    local id = Context.Id(object)
    if not id then return 0 end
    return Safe.Call(function() return Game.GetStatPoolsSystem():GetStatPoolMaxPointValue(id, gamedataStatPoolType[poolName]) end) or 0
end

function Context.Psm(field)
    return Player.PsmInt(s_Tick.Player, field)
end

function Context.Weapon()
    return Cached("Weapon", function() return ScriptedPuppet.GetActiveWeapon(s_Tick.Player) end)
end

function Context.Vehicle()
    return Cached("Vehicle", function() return Player.Vehicle(s_Tick.Player) end)
end

function Context.Dev()
    return Cached("Dev", function() return PlayerDevelopmentSystem.GetData(Context.Main()) end)
end

function Context.Gear()
    return Cached("Gear", function() return EquipmentSystem.GetData(Context.Main()) end)
end

function Context.Position()
    return Cached("Position", function() return s_Tick.Player:GetWorldPosition() end)
end

function Context.InCombat()
    return Cached("Combat", function() return s_Tick.Player:IsInCombat() end) == true
end

function Context.Board(defName)
    return Safe.Call(function() return Game.GetBlackboardSystem():Get(GetAllBlackboardDefs()[defName]) end)
end

function Context.Def(defName, field)
    return Safe.Call(function() return GetAllBlackboardDefs()[defName][field] end)
end

function Context.System(name)
    return Cached("System." .. name, function() return Game.GetScriptableSystemsContainer():Get(name) end)
end

return Context
