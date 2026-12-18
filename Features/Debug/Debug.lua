local Group = require("Core/Group")
local Safe = require("Core/Safe")
local Stores = require("Features/Debug/Stores")

local Debug = {}

Debug.ItemLog = require("Features/Debug/ItemLog")
Debug.UnblockDriving = require("Features/Debug/UnblockDriving")
Debug.CarCheck = require("Features/Debug/CarCheck")
Debug.Reports = require("Features/Debug/Reports")

local FEATURES = {
    { "ItemLog", Debug.ItemLog, {} },
    { "UnblockDriving", Debug.UnblockDriving, { "Auto" } },
    { "CarCheck", Debug.CarCheck, {} }
}

local Try = Safe.Tracker()

function Debug.Bind(store)
    Group.Bind(store, "Debug", FEATURES)
    Stores.Bind(store)
end

function Debug.Initialize()
    Group.Each(FEATURES, Try, "Initialize")
end

function Debug.Update(player)
    Group.Each(FEATURES, Try, "Update", player)
end

function Debug.Draw()
    Group.Each(FEATURES, Try, "Draw")
end

function Debug.Reset()
    Group.Each(FEATURES, Try, "Reset")
end

function Debug.Shutdown(player)
    Group.Each(FEATURES, Try, "Shutdown", player)
end

return Debug
