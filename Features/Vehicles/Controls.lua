local Binding = require("Core/Binding")
local Input = require("Core/Input")
local State = require("Core/State")

local Controls = {
    Binds = {}
}

Controls.Actions = { "Nitro", "BunnyHop", "Stop", "Cruise" }

local VK_C = 0x43

local DEFAULTS = {
    Nitro = { Keys = { Input.VK.Shift }, Buttons = {} },
    BunnyHop = { Keys = { Input.VK.Menu }, Buttons = {} },
    Stop = { Keys = { Input.VK.Control }, Buttons = {} },
    -- lb + d-pad down switched the tracked quest in a car, l3 is only the camera reset, same as c
    Cruise = { Keys = { VK_C }, Buttons = { Input.Button.LeftStick } }
}

local s_All = Controls.Actions

local s_Held = {}
local s_Down = {}
local s_Pressed = {}

function Controls.Fill()
    if type(Controls.Binds) ~= "table" then Controls.Binds = {} end
    for action in pairs(Controls.Binds) do
        if not DEFAULTS[action] then Controls.Binds[action] = nil end
    end
    for _, action in ipairs(s_All) do
        if not Binding.Valid(Controls.Binds[action]) then Controls.Binds[action] = Binding.Copy(DEFAULTS[action]) end
    end
end

function Controls.Reset(actions)
    for _, action in ipairs(actions or s_All) do Controls.Binds[action] = Binding.Copy(DEFAULTS[action]) end
    Controls.Fill()
end

Controls.Fill()

function Controls.Blocked()
    return State.OverlayOpen or (State.Menu ~= nil and State.Menu.Open)
end

function Controls.Update()
    local blocked = Controls.Blocked()
    for _, action in ipairs(s_All) do
        local binding = Controls.Binds[action]
        local held = not blocked and (Binding.AllDown(binding.Keys, Input.KeyDown) or Binding.AllDown(binding.Buttons, Input.ButtonDown))
        s_Pressed[action] = held and not s_Down[action]
        s_Down[action] = held or blocked
        s_Held[action] = held
    end
end

function Controls.Clear()
    for _, action in ipairs(s_All) do
        s_Pressed[action] = false
        s_Held[action] = false
        s_Down[action] = true
    end
end

function Controls.Held(action)
    return s_Held[action] == true
end

function Controls.Pressed(action)
    return s_Pressed[action] == true
end

function Controls.Gas()
    if Input.KeyDown(Input.VK.W) or Input.ButtonDown(Input.Button.RightTrigger) then return 1 end
    return 0
end

function Controls.Brake()
    if Input.KeyDown(Input.VK.S) or Input.ButtonDown(Input.Button.LeftTrigger) then return 1 end
    return 0
end

function Controls.Handbrake()
    return Input.KeyDown(Input.VK.Space) or Input.ButtonDown(Input.Button.A)
end

return Controls
