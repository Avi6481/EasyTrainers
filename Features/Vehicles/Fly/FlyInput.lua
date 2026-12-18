local Binding = require("Core/Binding")
local Input = require("Core/Input")
local InputBlock = require("Core/InputBlock")
local Logger = require("Core/Logger")
local Safe = require("Core/Safe")
local State = require("Core/State")
local Math = require("Utils/Math")
local Restrictions = require("Utils/Restrictions")

local FlyInput = {}

FlyInput.Actions = { "Forward", "SlowDown", "Boost", "TurnLeft", "TurnRight", "Up", "Down", "NoseDown", "NoseUp", "RollLeft", "RollRight" }

local OWNER = "Fly"
local VK_E = 0x45
local DEAD_ZONE = 0.12
local BOOST_PULL = 0.3
local TRIGGER_SCALE = 32767 / 255

local DEFAULTS = {
    Forward = { Keys = { Input.VK.W }, Buttons = { Input.Button.RightTrigger } },
    SlowDown = { Keys = { Input.VK.S }, Buttons = { Input.Button.LeftTrigger } },
    Boost = { Keys = { VK_E }, Buttons = { Input.Button.A } },
    TurnLeft = { Keys = { Input.VK.A }, Buttons = { Input.Button.LeftShoulder } },
    TurnRight = { Keys = { Input.VK.D }, Buttons = { Input.Button.RightShoulder } },
    Up = { Keys = { Input.VK.Space }, Buttons = { Input.Button.Y } },
    Down = { Keys = { Input.VK.Control }, Buttons = { Input.Button.X } },
    NoseDown = { Keys = { Input.VK.Up }, Buttons = {} },
    NoseUp = { Keys = { Input.VK.Down }, Buttons = {} },
    RollLeft = { Keys = { Input.VK.Left }, Buttons = {} },
    RollRight = { Keys = { Input.VK.Right }, Buttons = {} }
}

local HOLDS = {
    "GameplayRestriction.NoDriving",
    "GameplayRestriction.VehicleBlockExit",
    "GameplayRestriction.NoRadialMenus",
    "GameplayRestriction.NoScanning",
    "GameplayRestriction.NoCombat"
}

local TRIGGERS = {
    [Input.Button.LeftTrigger] = Input.Axis.LeftTrigger,
    [Input.Button.RightTrigger] = Input.Axis.RightTrigger
}

local OPEN_MENU_BUTTONS = {
    [Input.Button.LeftShoulder] = true,
    [Input.Button.RightShoulder] = true
}

local SIDES = {
    [Input.VK.Shift] = { Input.VK.LShift, Input.VK.RShift },
    [Input.VK.Control] = { Input.VK.LControl, Input.VK.RControl },
    [Input.VK.Menu] = { Input.VK.LMenu, Input.VK.RMenu }
}

local s_Begun = false

local function Bind(binds, action)
    local binding = binds and binds[action]
    if Binding.Valid(binding) then return binding end
    return DEFAULTS[action]
end

function FlyInput.Fill(binds)
    if type(binds) ~= "table" then binds = {} end
    for _, action in ipairs(FlyInput.Actions) do
        if not Binding.Valid(binds[action]) then binds[action] = Binding.Copy(DEFAULTS[action]) end
    end
    return binds
end

function FlyInput.Binding(binds, action)
    return Bind(binds, action)
end

function FlyInput.BlockSpec(binds)
    local keys, seenKeys = {}, {}
    local buttons, seenButtons = 0, {}

    local function AddKey(vk)
        if seenKeys[vk] then return end
        seenKeys[vk] = true
        table.insert(keys, vk)
        for _, side in ipairs(SIDES[vk] or {}) do AddKey(side) end
    end

    for _, action in ipairs(FlyInput.Actions) do
        local binding = Bind(binds, action)
        for _, vk in ipairs(binding.Keys) do AddKey(vk) end
        for _, flag in ipairs(binding.Buttons) do
            if not seenButtons[flag] then
                seenButtons[flag] = true
                buttons = buttons + flag
            end
        end
    end

    return { Keys = keys, Buttons = buttons, Sticks = { Input.Stick.Left } }
end

function FlyInput.Uses(binds, codes, keyboard)
    if #codes == 0 then return false end
    for _, code in ipairs(codes) do
        local used = false
        for _, action in ipairs(FlyInput.Actions) do
            local binding = Bind(binds, action)
            for _, mine in ipairs(keyboard and binding.Keys or binding.Buttons) do
                if mine == code then used = true end
            end
        end
        if not used then return false end
    end
    return true
end

local function Trigger(axis)
    -- the input handler gives triggers as 0 to 255, AxisValue divides by the stick range
    return Math.Clamp(Input.AxisValue(axis) * TRIGGER_SCALE, 0, 1)
end

local function Button(flag, menuOpen)
    local axis = TRIGGERS[flag]
    if axis then return Trigger(axis) end
    if menuOpen and not OPEN_MENU_BUTTONS[flag] then return 0 end
    return Input.ButtonDown(flag) and 1 or 0
end

local function Pull(binding, menuOpen)
    if #binding.Buttons == 0 then return 0 end
    local value = 1
    for _, flag in ipairs(binding.Buttons) do value = math.min(value, Button(flag, menuOpen)) end
    return value
end

local function Amount(binds, action, menuOpen)
    local binding = Bind(binds, action)
    if not menuOpen and Binding.AllDown(binding.Keys, Input.KeyDown) then return 1 end
    return Pull(binding, menuOpen)
end

local function Stick(value)
    local size = math.abs(value)
    if size < DEAD_ZONE then return 0 end
    local amount = math.min((size - DEAD_ZONE) / (1 - DEAD_ZONE), 1)
    if value < 0 then return -amount end
    return amount
end

function FlyInput.Read(pad, binds)
    pad.Gas, pad.Brake, pad.Pitch, pad.Roll, pad.Yaw, pad.Climb, pad.Boosting = 0, 0, 0, 0, 0, 0, false
    if State.OverlayOpen or not Input.IsAvailable() then return end

    -- the arrows and the face buttons move through the menu, so only triggers, bumpers and the stick fly while it's open
    local menuOpen = State.Menu.Open
    pad.Gas = Amount(binds, "Forward", menuOpen)
    pad.Brake = Amount(binds, "SlowDown", menuOpen)
    pad.Boosting = Amount(binds, "Boost", menuOpen) > BOOST_PULL
    pad.Yaw = Math.Clamp(Amount(binds, "TurnLeft", menuOpen) - Amount(binds, "TurnRight", menuOpen), -1, 1)
    pad.Climb = Math.Clamp(Amount(binds, "Up", menuOpen) - Amount(binds, "Down", menuOpen), -1, 1)

    local pitch = Amount(binds, "NoseUp", menuOpen) - Amount(binds, "NoseDown", menuOpen)
    local roll = Amount(binds, "RollRight", menuOpen) - Amount(binds, "RollLeft", menuOpen)
    pad.Pitch = Math.Clamp(pitch - Stick(Input.AxisValue(Input.Axis.LeftY)), -1, 1)
    pad.Roll = Math.Clamp(roll + Stick(Input.AxisValue(Input.Axis.LeftX)), -1, 1)
end

-- the horn, siren and iconic cyberware sit on the fly pad buttons, so the fly keys are kept from the game while flying
function FlyInput.Begin(player, vehicle, binds)
    s_Begun = true
    InputBlock.Hold(OWNER, FlyInput.BlockSpec(binds))
    for _, record in ipairs(HOLDS) do Restrictions.Add(OWNER, player, record) end

    local ok, err = pcall(function() vehicle:QueueEvent(VehicleHornOffDelayEvent.new()) end)
    if not ok then Logger.Log("Fly vehicle: horn off failed: " .. tostring(err)) end
end

function FlyInput.Apply(binds)
    if s_Begun then InputBlock.Hold(OWNER, FlyInput.BlockSpec(binds)) end
end

function FlyInput.Keep()
    Restrictions.Keep(OWNER)
end

local function Hash(object)
    return object and Safe.Call(function() return object:GetEntityID().hash end)
end

local function SoftReset(vehicleHash)
    local player = Game.GetPlayer()
    local mounted = player and Safe.Call(Game.GetMountedVehicle, player)
    if not mounted or vehicleHash == nil or Hash(mounted) ~= vehicleHash then return end

    local ok, err = pcall(function() player:QueueEvent(vehicleRequestTPPCameraSoftResetEvent.new()) end)
    if not ok then Logger.Log("Fly vehicle: camera reset failed: " .. tostring(err)) end
end

function FlyInput.End(vehicleHash)
    InputBlock.Release(OWNER)
    Restrictions.Clear(OWNER)
    if not s_Begun then return end

    s_Begun = false
    SoftReset(vehicleHash)
end

return FlyInput
