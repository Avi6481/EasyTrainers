local Binding = require("Core/Binding")
local Input = require("Core/Input")
local State = require("Core/State")

local Controls = {
    Binds = {}
}

Controls.Actions = { "Blackwall" }

local DEFAULTS = {
    Blackwall = { Keys = { Input.VK.B }, Buttons = {} }
}

local s_Held = {}
local s_Pressed = {}

function Controls.Fill()
    if type(Controls.Binds) ~= "table" then Controls.Binds = {} end
    for action in pairs(Controls.Binds) do
        if not DEFAULTS[action] then Controls.Binds[action] = nil end
    end
    for _, action in ipairs(Controls.Actions) do
        if not Binding.Valid(Controls.Binds[action]) then Controls.Binds[action] = Binding.Copy(DEFAULTS[action]) end
    end
end

function Controls.Reset()
    for _, action in ipairs(Controls.Actions) do Controls.Binds[action] = Binding.Copy(DEFAULTS[action]) end
end

Controls.Fill()

function Controls.Update()
    local blocked = State.Menu.Open or State.OverlayOpen
    for _, action in ipairs(Controls.Actions) do
        local binding = Controls.Binds[action]
        local held = not blocked and (Binding.AllDown(binding.Keys, Input.KeyDown) or Binding.AllDown(binding.Buttons, Input.ButtonDown))
        s_Pressed[action] = held and not s_Held[action]
        s_Held[action] = held
    end
end

function Controls.Pressed(action)
    return s_Pressed[action] == true
end

return Controls
