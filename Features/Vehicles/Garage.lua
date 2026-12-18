local Logger = require("Core/Logger")
local Safe = require("Core/Safe")
local Notify = require("Utils/Notify")
local Records = require("Utils/Records")
local Vehicle = require("Utils/Vehicle")
local Catalog = require("Features/Vehicles/Catalog")

local Garage = {}

local s_Unlocked = {}

function Garage.Refresh()
    local list = Safe.Call(function() return Game.GetVehicleSystem():GetPlayerUnlockedVehicles() end)
    if type(list) ~= "table" then return end

    local unlocked = {}
    for _, vehicle in ipairs(list) do unlocked[Records.Key(vehicle.recordID)] = true end
    s_Unlocked = unlocked
end

function Garage.IsUnlocked(vehicle)
    return s_Unlocked[vehicle.Key] == true
end

local function MountedKey()
    local vehicle = Vehicle.Mounted(Game.GetPlayer())
    local record = vehicle and Safe.Call(function() return vehicle:GetRecordID() end)
    return record and Records.Key(record)
end

local function Apply(system, vehicle, enable)
    -- taking the car V sits in out of the garage used to despawn it right under V
    local despawn = not enable and MountedKey() ~= vehicle.Key
    system:EnablePlayerVehicle(vehicle.Id, enable, despawn)
    if enable then
        s_Unlocked[vehicle.Key] = true
    else
        s_Unlocked[vehicle.Key] = nil
    end
end

function Garage.Set(vehicle, enable)
    Apply(Game.GetVehicleSystem(), vehicle, enable)
    Logger.Log("Vehicles: " .. (enable and "added " or "removed ") .. vehicle.Id .. (enable and " to" or " from") .. " the garage")
end

function Garage.SetMany(predicate, enable)
    local system = Game.GetVehicleSystem()
    local count = 0
    for _, vehicle in ipairs(Catalog.Browsable) do
        if predicate(vehicle) then
            Apply(system, vehicle, enable)
            for _, variant in ipairs(vehicle.Variants) do Apply(system, variant, enable) end
            count = count + 1
        end
    end
    Logger.Log(string.format("Vehicles: %s %d vehicles", enable and "added" or "removed", count))
    Notify.Success(tip(enable and "notify.vehicles.garageadded" or "notify.vehicles.garageremoved", { count = count }))
    return count
end

function Garage.Clear()
    s_Unlocked = {}
end

return Garage
