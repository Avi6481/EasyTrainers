local Input = require("Core/Input")
local Safe = require("Core/Safe")
local Notify = require("Utils/Notify")
local Player = require("Utils/Player")
local Vehicle = require("Utils/Vehicle")
local Fly = require("Features/Vehicles/Fly/Fly")
local Describe = require("Features/Debug/Describe")
local Stores = require("Features/Debug/Stores")
local UnblockDriving = require("Features/Debug/UnblockDriving")

local CarCheck = {}

local STEP = 1
local GAS_TIME = 2
local BLOCK_TIME = 6
local STILL = 0.5
local FIRST_LOG = 5
local SECOND_LOG = 20
local STUCK_GAP = 15
local STICK_PULL = 0.3
local SLOW_MOTION = "EasyTrainerSlowMotion"
local SANDEVISTAN = "sandevistan"

local STATES = { "on foot", "driving", "combat", "passenger", "switching", "turret", "driver combat", "scene" }
local BLOCKS = {
    "NoDriving", "VehicleOnlyForward", "NoMovement", "VehicleScene", "VehicleNoInteraction", "VehicleBlockExit", "VehicleFPP",
    "NoCameraControl"
}

local s_Car = {}
local s_Quiet = false

local function Fresh()
    s_Car = {
        Inside = false, Since = 0, Written = 0, CheckedAt = -STEP, GasAt = 0, BlockedAt = 0, StuckAt = 0,
        Gas = 0, Brake = 0, Turn = 0, GasDown = false, BrakeDown = false, TurnDown = false
    }
end

Fresh()

local function Speed(vehicle)
    local velocity = Safe.Call(function() return vehicle:GetLinearVelocity() end)
    if not velocity then return 0 end
    return math.sqrt((velocity.x * velocity.x) + (velocity.y * velocity.y) + (velocity.z * velocity.z))
end

local function Detail(text)
    if s_Quiet then return Describe.File(text) end
    Describe.Write(text)
end

local function Board(defName)
    return Safe.Call(function() return Game.GetBlackboardSystem():Get(GetAllBlackboardDefs()[defName]) end)
end

local function BoardBool(defName, field)
    local board = Board(defName)
    return board ~= nil and Safe.Call(function() return board:GetBool(GetAllBlackboardDefs()[defName][field]) end) == true
end

local function Dilated(reason)
    return Safe.Call(function() return Game.GetTimeSystem():IsTimeDilationActive(CName.new(reason)) end) == true
end

local function StateName(state)
    return STATES[state + 1] or tostring(state)
end

function CarCheck.Name(vehicle)
    if not vehicle then return "on foot" end
    local name = Safe.Call(function() return vehicle:GetDisplayName() end)
    if type(name) == "string" and name ~= "" then return name end
    return Describe.Record(Safe.Call(function() return vehicle:GetRecordID() end))
end

function CarCheck.Blocks(player)
    local found = {}
    for _, tag in ipairs(BLOCKS) do
        if Player.HasTag(player, tag) then table.insert(found, tag) end
    end
    if #found == 0 then return " nothing" end
    return " " .. table.concat(found, " ")
end

function CarCheck.RowsOn()
    local names = Stores.On()
    if #names == 0 then return " none" end
    return " " .. Describe.Clip(table.concat(names, " "))
end

local function WriteRest(player)
    local camera = BoardBool("UI_ActiveVehicleData", "IsTPPCameraOn") and "third person" or "first person"
    Detail("car state " .. StateName(Player.PsmInt(player, "Vehicle")) .. ", camera " .. camera
        .. ", scene tier " .. Player.SceneTier(player)
        .. ", autodrive " .. Describe.Yes(BoardBool("UI_AutodriveData", "AutoDriveEnabled"))
        .. ", delamain " .. Describe.Yes(BoardBool("UI_AutodriveData", "AutoDriveDelamain"))
        .. ", cinematic camera " .. Describe.Yes(BoardBool("UI_AutodriveData", "CinematicCameraActive"))
        .. ", you are V " .. Describe.Yes(not Player.IsReplacer(player)))

    local device = Safe.Call(function() return player:PlayerLastUsedKBM() end) and "keyboard" or "pad"
    Detail("car input from " .. device .. ": accelerate " .. s_Car.Gas .. ", brake " .. s_Car.Brake .. ", turn " .. s_Car.Turn)

    local world = Safe.Call(function() return Game.GetTimeSystem():GetActiveTimeDilation() end)
    Detail("car time: world " .. Describe.Number(world, 3) .. ", sandevistan " .. Describe.Yes(Dilated(SANDEVISTAN))
        .. ", trainer slow motion " .. Describe.Yes(Dilated(SLOW_MOTION)))
    Detail("car blocked by:" .. CarCheck.Blocks(player))
    Detail("car trainer rows on:" .. CarCheck.RowsOn())
    Detail("car operating systems:" .. Describe.Systems(player))
end

function CarCheck.Write(player, reason)
    if not player then return false end

    local vehicle = Player.Vehicle(player)
    if not vehicle then
        Describe.Write("car (" .. reason .. ") not in a vehicle")
        WriteRest(player)
        return false
    end

    local seat = Player.IsDriver(player) and "driver" or "passenger"
    Describe.Write("car (" .. reason .. ") " .. CarCheck.Name(vehicle) .. ", seat " .. seat .. ", speed "
        .. Describe.Number(Speed(vehicle), 1) .. " m/s")

    local function Asks(method) return Describe.Yes(Safe.Call(function() return vehicle[method](vehicle) end) == true) end
    Detail("car body: power " .. Asks("IsVehicleTurnedOn") .. ", engine " .. Asks("IsEngineTurnedOn")
        .. ", power locked " .. Asks("IsVehicleOnStateLocked") .. ", destroyed " .. Asks("IsDestroyed")
        .. ", upside down " .. Asks("IsFlippedOver") .. ", in air " .. Asks("IsInAir")
        .. ", remote " .. Asks("IsVehicleRemoteControlled") .. ", following orders " .. Asks("IsExecutingAnyCommand"))
    WriteRest(player)
    return true
end

local function WriteQuiet(player, reason)
    s_Quiet = true
    pcall(CarCheck.Write, player, reason)
    s_Quiet = false
end

local function Unblock(player, vehicle, now)
    -- 45 quest files put NoDriving on on purpose, so this only acts after 2 s of gas on a car blocked for 6 s, and never in a scene
    if s_Car.GasAt <= 0 or now - s_Car.GasAt < GAS_TIME or s_Car.BlockedAt <= 0 or now - s_Car.BlockedAt < BLOCK_TIME then return end
    if not UnblockDriving.Allowed(player) or Speed(vehicle) > STILL then return end

    s_Car.BlockedAt = 0
    if not UnblockDriving.Remove(player) then return end
    Describe.Write("car: driving was blocked, unblocked it")
    Notify.Success(L("notify.debug.unblock.fixed"))
end

local function CheckStuck(player, vehicle, now)
    if Fly.Busy() then
        s_Car.GasAt = 0
        return
    end
    if s_Car.GasAt <= 0 or now - s_Car.GasAt < GAS_TIME then return end
    if s_Car.StuckAt > 0 and now - s_Car.StuckAt < STUCK_GAP then return end
    if Speed(vehicle) > STILL then return end

    s_Car.StuckAt = now
    WriteQuiet(player, "accelerating but not moving")
end

local function SeeBlock(player, now)
    if not Vehicle.DrivingBlocked(player) then
        s_Car.BlockedAt = 0
        return
    end
    if s_Car.BlockedAt <= 0 then s_Car.BlockedAt = now end
end

local function Edge(down, field)
    local was = s_Car[field]
    s_Car[field] = down
    return down and not was
end

local function ReadInput(player, vehicle, now)
    if not Input.IsAvailable() then return end

    local gas = Input.KeyDown(Input.VK.W) or Input.ButtonDown(Input.Button.RightTrigger)
    if Edge(gas, "GasDown") then
        s_Car.GasAt = now
        s_Car.Gas = s_Car.Gas + 1
    elseif not gas and s_Car.GasAt > 0 then
        CheckStuck(player, vehicle, now)
        Unblock(player, vehicle, now)
        s_Car.GasAt = 0
    end

    if Edge(Input.KeyDown(Input.VK.S) or Input.ButtonDown(Input.Button.LeftTrigger), "BrakeDown") then s_Car.Brake = s_Car.Brake + 1 end
    local stick = Input.LeftStick()
    local turning = Input.KeyDown(Input.VK.A) or Input.KeyDown(Input.VK.D) or math.abs(stick) > STICK_PULL
    if Edge(turning, "TurnDown") then s_Car.Turn = s_Car.Turn + 1 end
end

local function Step(player, vehicle, now)
    if not s_Car.Inside then
        Fresh()
        s_Car.Inside = true
        s_Car.Since = now
        s_Car.CheckedAt = now
        SeeBlock(player, now)
        return
    end

    SeeBlock(player, now)
    Unblock(player, vehicle, now)
    if s_Car.Written == 0 and now - s_Car.Since > FIRST_LOG then
        s_Car.Written = 1
        return WriteQuiet(player, "5 s after getting in")
    end
    if s_Car.Written == 1 and now - s_Car.Since > SECOND_LOG then
        s_Car.Written = 2
        return WriteQuiet(player, "20 s after getting in")
    end
    CheckStuck(player, vehicle, now)
end

function CarCheck.Update(player)
    local vehicle = Player.Vehicle(player)
    if not vehicle then
        if s_Car.Inside then Fresh() end
        return
    end

    local now = os.clock()
    if s_Car.Inside then ReadInput(player, vehicle, now) end
    if now - s_Car.CheckedAt < STEP then return end
    s_Car.CheckedAt = now
    Step(player, vehicle, now)
end

function CarCheck.Reset()
    Fresh()
end

function CarCheck.Shutdown()
    Fresh()
end

return CarCheck
