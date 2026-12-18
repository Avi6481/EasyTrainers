local Config = require("Core/Config")
local Session = require("Core/Session")
local Restrictions = require("Utils/Restrictions")
local Self = require("Features/Self/Self")
local Modifiers = require("Features/Modifiers/Modifiers")
local Development = require("Features/Development/Development")
local Teleports = require("Features/Teleports/Teleports")
local Vehicles = require("Features/Vehicles/Vehicles")
local Weapons = require("Features/Weapons/Weapons")
local Items = require("Features/Items/Items")
local World = require("Features/World/World")
local Misc = require("Features/Misc/Misc")
local WorldEditor = require("Features/WorldEditor/WorldEditor")
local Hotkeys = require("Features/Hotkeys/Hotkeys")
local Debug = require("Features/Debug/Debug")

local Features = {}

local GROUPS = {
    Self,
    Modifiers,
    Development,
    Teleports,
    Vehicles,
    Weapons,
    Items,
    World,
    Misc,
    WorldEditor,
    Debug
}

local s_Store = Config.New("Config/Options.json")

local function Each(stage, ...)
    for _, group in ipairs(GROUPS) do group[stage](...) end
end

function Features.Store()
    return s_Store
end

function Features.Initialize()
    s_Store:Load()
    Each("Bind", s_Store)
    Each("Initialize")

    Session.Initialize()
    Session.Listen(function(loaded)
        Hotkeys.Reset()
        Each("Reset")
        Restrictions.ClearAll()
        -- loading a save from in game crashed for some players, collecting here lets go of the old save before it unloads
        if not loaded and collectgarbage then collectgarbage() end
    end)
end

function Features.Update()
    s_Store:Update()
    Session.Update()
    if not Session.IsLoaded() then return end

    local player = Game.GetPlayer()
    if not player then return end

    Hotkeys.Update()
    Each("Update", player)
end

function Features.Draw()
    if not Session.IsLoaded() then return end
    for _, group in ipairs(GROUPS) do
        if group.Draw then group.Draw() end
    end
end

function Features.Shutdown()
    s_Store:Flush()

    local player = Session.IsLoaded() and Game.GetPlayer() or nil
    Each("Shutdown", player)
    Restrictions.ClearAll()
end

return Features
