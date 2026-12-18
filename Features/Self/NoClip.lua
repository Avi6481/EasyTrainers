local Input = require("Core/Input")
local InputBlock = require("Core/InputBlock")
local Logger = require("Core/Logger")
local Safe = require("Core/Safe")
local State = require("Core/State")
local Binding = require("Core/Binding")
local Group = require("Core/Group")
local Landing = require("Utils/Landing")
local Math = require("Utils/Math")
local Player = require("Utils/Player")
local Restrictions = require("Utils/Restrictions")
local Teleport = require("Utils/Teleport")

local NoClip = {
    Enabled = false,
    Speed = 2,
    Boost = 4,
    FollowCamera = true,
    KeepWeapon = false,
    Controls = {}
}

NoClip.Actions = { "Forward", "Back", "Left", "Right", "Up", "Down", "Boost" }

local DEFAULT_CONTROLS = {
    Forward = { Keys = { Input.VK.W }, Buttons = {} },
    Back = { Keys = { Input.VK.S }, Buttons = {} },
    Left = { Keys = { Input.VK.A }, Buttons = {} },
    Right = { Keys = { Input.VK.D }, Buttons = {} },
    Up = { Keys = { Input.VK.Space }, Buttons = { Input.Button.RightShoulder } },
    Down = { Keys = { Input.VK.Control }, Buttons = { Input.Button.LeftShoulder } },
    Boost = { Keys = { Input.VK.Shift }, Buttons = { Input.Button.LeftStick } }
}

local OWNER = "NoClip"
local NO_COMBAT = "GameplayRestriction.NoCombat"
local BASE_SPEED = 8
local MIN_SPEED = 0.5
local MAX_SPEED = 50
local SPEED_STEP = 0.5
local MAX_DELTA = 0.1
local EASE = 14
local MOUSE_SCALE = 1 / 35
local MOUSE_DEFAULT = 2.9
local PAD_RATE = 100
local PAD_DEFAULT = 10
local PAD_DEADZONE = 0.24
local LOCKED_SCENE_TIER = 2
local VITALS_DEAD = 1
local START_TRUST = 0.5
local MOVED_TRUST = 2
local DRIFT = 10
local DRIFT_PER_SPEED = 0.3
local SOFT_LANDING = 10
local HOLSTER_INTERVAL = 0.25

local ALWAYS_KEYS = { Input.VK.Space, Input.VK.Control }
local ALWAYS_BUTTONS = { Input.Button.A, Input.Button.B }

local SIDES = {
    [Input.VK.Shift] = { Input.VK.LShift, Input.VK.RShift },
    [Input.VK.Control] = { Input.VK.LControl, Input.VK.RControl },
    [Input.VK.Menu] = { Input.VK.LMenu, Input.VK.RMenu }
}

local s_Active = false
local s_Position = nil
local s_VelocityX, s_VelocityY, s_VelocityZ = 0, 0, 0
local s_Yaw = 0
local s_Body = nil
local s_Trust = 0
local s_GraceUntil = 0
local s_NextHolster = 0
local s_Clock = Group.Clock(MAX_DELTA)
local s_MouseSensitivity = 1
local s_PadSensitivity = 1
local s_MouseX = nil

local function FillControls()
    if type(NoClip.Controls) ~= "table" then NoClip.Controls = {} end

    for _, action in ipairs(NoClip.Actions) do
        if not Binding.Valid(NoClip.Controls[action]) then NoClip.Controls[action] = Binding.Copy(DEFAULT_CONTROLS[action]) end
    end
end

FillControls()

local function Held(action)
    local binding = NoClip.Controls[action]
    return Binding.AllDown(binding.Keys, Input.KeyDown) or Binding.AllDown(binding.Buttons, Input.ButtonDown)
end

local function BlockSpec()
    local keys, seenKeys = {}, {}
    local buttons, seenButtons = 0, {}

    local function AddKey(vk)
        if seenKeys[vk] then return end
        seenKeys[vk] = true
        table.insert(keys, vk)
        for _, side in ipairs(SIDES[vk] or {}) do AddKey(side) end
    end

    local function AddButton(flag)
        if seenButtons[flag] then return end
        seenButtons[flag] = true
        buttons = buttons + flag
    end

    for _, vk in ipairs(ALWAYS_KEYS) do AddKey(vk) end
    for _, flag in ipairs(ALWAYS_BUTTONS) do AddButton(flag) end
    for _, action in ipairs(NoClip.Actions) do
        local binding = NoClip.Controls[action]
        for _, vk in ipairs(binding.Keys) do AddKey(vk) end
        for _, flag in ipairs(binding.Buttons) do AddButton(flag) end
    end

    return { Keys = keys, Buttons = buttons, Sticks = { Input.Stick.Left }, Wheel = true }
end

local function Setting(group, name, default)
    local value = Safe.Call(function()
        return Game.GetSettingsSystem():GetVar(group, name):GetValue()
    end)
    if type(value) ~= "number" or value <= 0 then return 1 end
    return value / default
end

local function Body(player)
    return Safe.Call(function() return player:GetEntityID().hash end)
end

-- noclip used to fight scenes, seats, beds and death by putting v back every frame, now it just pauses
local function Paused(player)
    if Player.InVehicle(player) or Player.SceneTier(player) > LOCKED_SCENE_TIER then return true end
    return Player.PsmInt(player, "Vitals") == VITALS_DEAD or Player.InWorkspot(player)
end

local function Look(action)
    if not s_Active or not ListenerAction.IsAction(action, s_MouseX) then return end
    s_Yaw = Math.WrapYaw(s_Yaw - (ListenerAction.GetValue(action) * MOUSE_SCALE * s_MouseSensitivity), true)
end

local function TurnWithStick(delta)
    local stick = Input.AxisValue(Input.Axis.RightX)
    if math.abs(stick) < PAD_DEADZONE then return end
    s_Yaw = Math.WrapYaw(s_Yaw - (stick * PAD_RATE * s_PadSensitivity * delta), true)
end

local function ScrollSpeed()
    local wheel = Input.MouseWheel()
    if wheel == 0 then return end

    local speed = NoClip.Speed + ((wheel > 0 and 1 or -1) * SPEED_STEP)
    NoClip.Speed = Math.Clamp(speed, MIN_SPEED, MAX_SPEED)
end

local function Pitch(camera)
    if not NoClip.FollowCamera then return 0 end
    return Math.Clamp(camera:GetActiveCameraForward().z, -1, 1)
end

local function Want(camera)
    local stickX, stickY = Input.LeftStick()
    local forward = Math.Clamp(Math.Axis(Held("Forward"), Held("Back")) + stickY, -1, 1)
    local right = Math.Clamp(Math.Axis(Held("Right"), Held("Left")) + stickX, -1, 1)
    local up = Math.Axis(Held("Up"), Held("Down"))
    if forward == 0 and right == 0 and up == 0 then return 0, 0, 0 end

    local yaw = math.rad(s_Yaw)
    local climb = Pitch(camera)
    local level = math.sqrt(1 - (climb * climb))
    local speed = BASE_SPEED * NoClip.Speed * (Held("Boost") and NoClip.Boost or 1)

    -- each direction used to overwrite the last so diagonals didn't work, forward and sideways add up here now
    local x = (-math.sin(yaw) * level * forward) + (math.cos(yaw) * right)
    local y = (math.cos(yaw) * level * forward) + (math.sin(yaw) * right)
    local z = (climb * forward) + up
    return x * speed, y * speed, z * speed
end

local function Move(wantX, wantY, wantZ, delta)
    local ease = Math.Clamp(delta * EASE, 0, 1)
    s_VelocityX = s_VelocityX + ((wantX - s_VelocityX) * ease)
    s_VelocityY = s_VelocityY + ((wantY - s_VelocityY) * ease)
    s_VelocityZ = s_VelocityZ + ((wantZ - s_VelocityZ) * ease)

    -- a fixed step every frame tied the speed to the frame rate, scaling by the frame time keeps it even
    local x = s_Position.x + (s_VelocityX * delta)
    local y = s_Position.y + (s_VelocityY * delta)
    local z = s_Position.z + (s_VelocityZ * delta)
    s_Position = Vector4.new(x, y, z, 1)
end

local function Settle(x, y, z, trust)
    s_Position = Vector4.new(x, y, z, 1)
    s_VelocityX, s_VelocityY, s_VelocityZ = 0, 0, 0
    s_Trust = trust
end

-- a quest moving v during noclip got undone on the next frame, a big jump now means the game moved v and noclip takes the new spot
local function Follow(player, delta)
    if s_Trust > 0 then
        s_Trust = s_Trust - delta
        return
    end

    local at = player:GetWorldPosition()
    local reach = DRIFT + (Math.Length(s_VelocityX, s_VelocityY, s_VelocityZ) * DRIFT_PER_SPEED)
    if Math.Length(at.x - s_Position.x, at.y - s_Position.y, at.z - s_Position.z) <= reach then return end
    Settle(at.x, at.y, at.z, 0)
end

local function Moved(_, spot)
    if not s_Active then return end
    Settle(spot.x, spot.y, spot.z, MOVED_TRUST)
end

local function Holster(player, now)
    if now < s_NextHolster then return end
    s_NextHolster = now + HOLSTER_INTERVAL

    if NoClip.KeepWeapon then
        Restrictions.Remove(OWNER, NO_COMBAT)
    else
        Restrictions.Add(OWNER, player, NO_COMBAT)
    end
end

local function Start(player)
    local position = player:GetWorldPosition()
    Settle(position.x, position.y, position.z, START_TRUST)
    s_Yaw = player:GetWorldOrientation():ToEulerAngles().yaw
    s_Body = Body(player)
    s_MouseSensitivity = Setting("/controls/fppcameramouse", "FPP_MouseX", MOUSE_DEFAULT)
    s_PadSensitivity = Setting("/controls/fppcamerapad", "FPP_PadX", PAD_DEFAULT)
    s_Clock:Reset()
    s_NextHolster = 0
    s_GraceUntil = 0
    s_Active = true

    InputBlock.Hold(OWNER, BlockSpec())
    Landing.Hold(OWNER, true)
    Logger.Log("NoClip on")
end

local function Stop(grace)
    if not s_Active then return end

    s_Active = false
    s_Position = nil
    s_Body = nil
    InputBlock.Release(OWNER)
    Restrictions.Clear(OWNER)
    if grace then
        s_GraceUntil = os.clock() + SOFT_LANDING
    else
        Landing.Hold(OWNER, false)
    end
    Logger.Log("NoClip off")
end

local function EndGrace(now)
    if s_GraceUntil == 0 or now < s_GraceUntil then return end
    s_GraceUntil = 0
    Landing.Hold(OWNER, false)
end

local function Release()
    Stop(false)
    Restrictions.Clear(OWNER)
    s_GraceUntil = 0
    Landing.Hold(OWNER, false)
end

function NoClip.ApplyControls()
    FillControls()
    if s_Active then InputBlock.Hold(OWNER, BlockSpec()) end
end

function NoClip.ResetControls()
    NoClip.Controls = {}
    NoClip.ApplyControls()
end

function NoClip.Initialize()
    FillControls()
    Landing.Initialize()
    s_MouseX = CName.new("CameraMouseX")
    Observe("PlayerPuppet", "OnAction", function(_, action) Look(action) end)
    Teleport.Listen(Moved)
end

function NoClip.Update(player)
    local now = os.clock()
    EndGrace(now)

    if not NoClip.Enabled or Paused(player) then
        Stop(true)
        return
    end

    if s_Active and Body(player) ~= s_Body then Stop(true) end
    if not s_Active then Start(player) end

    local camera = Game.GetCameraSystem()
    if not camera then return end

    local delta = s_Clock:Tick()
    Follow(player, delta)
    Holster(player, now)
    TurnWithStick(delta)

    local wantX, wantY, wantZ = 0, 0, 0
    if not State.Menu.Open and not State.OverlayOpen then
        ScrollSpeed()
        wantX, wantY, wantZ = Want(camera)
    end
    Move(wantX, wantY, wantZ, delta)

    -- yaw only, noclip has to send the player a clean rotation
    Game.GetTeleportationFacility():Teleport(player, s_Position, EulerAngles.new(0, 0, s_Yaw))
end

function NoClip.Reset()
    Release()
    NoClip.Enabled = false
end

function NoClip.Shutdown()
    Release()
end

return NoClip
