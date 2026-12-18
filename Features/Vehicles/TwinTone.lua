local Safe = require("Core/Safe")
local Catalog = require("Features/Vehicles/Catalog")

local TwinTone = {}

local SCAN_DISABLED = "twintone_scan_disabled"

local function Fact(name)
    return Game.GetQuestsSystem():GetFactStr(name) > 0
end

local function PlayingJohnny()
    local name = Safe.Call(Game.GetPlayAsJohnnyFactName)
    return name ~= nil and Game.GetQuestsSystem():GetFact(name) > 0
end

local function Scannable(controller)
    local object = controller.m_scannedObject
    if not object or not object:IsVehicle() then return false end
    if Fact(SCAN_DISABLED) or PlayingJohnny() then return false end
    return not Catalog.IsOriginal(object:GetRecordID())
end

local function ShouldDisplay(controller, wrapped)
    local shown = wrapped()
    if shown or not Catalog.Injected then return shown end

    return Safe.Call(Scannable, controller) == true
end

function TwinTone.Initialize()
    Override("scannerDetailsGameController", "ShouldDisplayTwintoneTab", ShouldDisplay)
end

return TwinTone
