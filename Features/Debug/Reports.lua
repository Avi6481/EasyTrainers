local Input = require("Core/Input")
local Safe = require("Core/Safe")
local State = require("Core/State")
local Aim = require("Utils/Aim")
local Notify = require("Utils/Notify")
local Player = require("Utils/Player")
local Police = require("Utils/Police")
local Vehicle = require("Utils/Vehicle")
local Weapon = require("Utils/Weapon")
local KeyBind = require("Widgets/KeyBind/KeyBind")
local FooterStyle = require("Panels/Footer/FooterStyle")
local Hotkeys = require("Features/Hotkeys/Hotkeys")
local Describe = require("Features/Debug/Describe")
local Stores = require("Features/Debug/Stores")
local CarCheck = require("Features/Debug/CarCheck")

local Reports = {}

Reports.Ids = { "now", "options", "gear", "target", "effects", "vehicle" }

local MAX_ROWS = 800

local function GameVersion()
    local version = Safe.Call(function() return GetSingleton("inkMenuScenario"):GetSystemRequestsHandler():GetGameVersion() end)
    if type(version) == "string" and version ~= "" then return version end
    return "?"
end

local function VersionLine()
    local cet = Safe.Call(GetVersion)
    return "EasyTrainer " .. tostring(FooterStyle.Version) .. " on game " .. GameVersion() .. ", CET " .. tostring(cet or "?")
end

local function TimeText()
    local time = Safe.Call(function() return Game.GetTimeSystem():GetGameTime() end)
    if not time then return "time ?" end
    local hours = Safe.Call(function() return time:Hours() % 24 end) or 0
    local minutes = Safe.Call(function() return time:Minutes() % 60 end) or 0
    return string.format("time %02d:%02d", hours, minutes)
end

local function SpeedText(player, vehicle)
    if vehicle then return Vehicle.SpeedText(Vehicle.SpeedMph(vehicle)) end

    local velocity = Safe.Call(function() return player:GetVelocity() end)
    if not velocity then return "?" end
    local metres = math.sqrt((velocity.x * velocity.x) + (velocity.y * velocity.y) + (velocity.z * velocity.z))
    return Vehicle.SpeedText(Vehicle.MetresToMph(metres))
end

local function Held()
    local names = {}
    for _, key in ipairs(Input.PressedKeys()) do
        local code = tonumber(key)
        if code then table.insert(names, KeyBind.KeyName(code)) end
    end
    for _, flag in ipairs(Input.ButtonList()) do
        if Input.ButtonDown(flag) then table.insert(names, KeyBind.ButtonName(flag)) end
    end
    if #names == 0 then return "none" end
    return table.concat(names, ", ")
end

local function Now(player)
    local vehicle = Player.Vehicle(player)
    local wanted = Safe.Call(Police.GetLevel) or 0
    local dilation = Safe.Call(function() return Game.GetTimeSystem():GetActiveTimeDilation() end)
    local rows = Stores.On()

    Describe.Write("now " .. VersionLine())
    Describe.Write("now at " .. Describe.Position(player) .. ", " .. TimeText())
    Describe.Write("now in " .. CarCheck.Name(vehicle) .. ", holding " .. (Weapon.Name(Weapon.Right) or "nothing")
        .. ", speed " .. SpeedText(player, vehicle) .. ", wanted " .. wanted)
    Describe.Write("now state: combat " .. Player.PsmInt(player, "Combat") .. ", moving " .. Player.PsmInt(player, "LocomotionDetailed")
        .. ", zone " .. Player.PsmInt(player, "Zones") .. ", scene " .. Player.SceneTier(player)
        .. ", high level " .. Player.HighLevel(player) .. ", time speed " .. Describe.Number(dilation, 2)
        .. ", you are V " .. Describe.Yes(Player.IsV(player)))
    Describe.Write("now buttons held: " .. Held())
    Describe.Write("now trainer: " .. (#rows == 0 and "none" or table.concat(rows, ", "):sub(1, MAX_ROWS)))
end

local function Options()
    local changed = Stores.Changed()
    for _, entry in ipairs(changed) do Describe.File("option " .. entry.Name .. " = " .. entry.Value) end

    local bound = Hotkeys.Bound()
    for _, definition in ipairs(bound) do
        Describe.File("hotkey " .. definition.Id .. " = " .. KeyBind.FormatBinding(Hotkeys.Binding(definition)))
    end
    Describe.Write("options changed: " .. #changed .. ", hotkeys: " .. #bound .. ", hotkeys on " .. Describe.Yes(Hotkeys.Enabled)
        .. ", menu opens with " .. KeyBind.FormatBinding(State.ToggleBinding()))
end

local function Gear(player)
    local system = Game.GetTransactionSystem()
    local ok, _, items = pcall(function() return system:GetItemList(player) end)
    if not ok or type(items) ~= "table" then items = {} end

    local worn = 0
    for _, data in ipairs(items) do
        local id = Safe.Call(function() return data:GetID() end)
        if id and Describe.Gear(id) and Safe.Call(function() return RPGManager.IsItemEquipped(player, id) end) then
            worn = worn + 1
            Describe.Write("gear " .. Describe.Item(player, id))
            Describe.File("gear details " .. Describe.Details(player, id))
        end
    end
    Describe.Write("gear equipped: " .. worn .. ", kinds of items: " .. #items .. ", operating systems:" .. Describe.Systems(player))
end

local function Target(player)
    local target = Aim.Object(player)
    if not target then return Describe.Write("target nothing") end

    local name = Safe.Call(function() return target:GetDisplayName() end)
    local class = Describe.Name(Safe.Call(function() return target:GetClassName() end))
    Describe.Write("target " .. ((type(name) == "string" and name ~= "") and name or "?") .. ", " .. class)

    local appearance = Describe.Name(Safe.Call(function() return target:GetCurrentAppearanceName() end))
    local hash = Safe.Call(function() return target:GetEntityID().hash end)
    Describe.File("target appearance " .. appearance .. ", at " .. Describe.Position(target) .. ", entity " .. Describe.Digits(hash))

    local record = Describe.Record(Safe.Call(function() return target:GetRecordID() end))
    if Aim.IsPuppet(target) then
        local id = target:GetEntityID()
        local health = Safe.Call(function() return Game.GetStatPoolsSystem():GetStatPoolValue(id, gamedataStatPoolType.Health, true) end)
        local level = Safe.Call(function() return Game.GetStatsSystem():GetStatValue(id, gamedataStatType.Level) end)
        Describe.Write("target record " .. record .. ", level " .. Describe.Number(level, 0) .. ", health "
            .. Describe.Number(health, 0) .. "%, effects:" .. Describe.Effects(target))
        return
    end
    if Aim.IsVehicle(target) then Describe.Write("target record " .. record) end
end

local function Effects(player)
    Describe.Write("effects on you:" .. Describe.Effects(player))
end

local function Car(player)
    CarCheck.Write(player, "asked for")
end

local RUN = {
    now = Now,
    options = Options,
    gear = Gear,
    vehicle = Car,
    target = Target,
    effects = Effects
}

function Reports.Run(id)
    local player = Game.GetPlayer()
    if not player then return Notify.Warning(L("notify.player.missing")) end

    local all = id == "all"
    for _, name in ipairs(Reports.Ids) do
        if all or name == id then
            local ok, err = pcall(RUN[name], player)
            if not ok then Describe.Write(name .. " report failed: " .. tostring(err)) end
        end
    end
    Notify.Success(tip("notify.debug.written", { what = L("debug.reports." .. id .. ".what") }))
end

return Reports
