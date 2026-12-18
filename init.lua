local Logger = require("Core/Logger")
local Safe = require("Core/Safe")
local Group = require("Core/Group")
local Input = require("Core/Input")
local State = require("Core/State")

local EasyTrainer = {
    Version = "2.5.0"
}

local MAX_DELTA = 0.1

local s_Render = nil
local s_Features = nil
local s_Clock = Group.Clock(MAX_DELTA, true, 1 / 60)

local Try = Safe.Tracker()

registerForEvent("onInit", function()
    Input.Initialize()
    require("Features/Settings/Settings").Initialize()

    local features = require("Features/Features")
    features.Initialize()

    local render = require("Render")
    render.Initialize(require("View/MainMenu").Root())

    s_Features = features
    s_Render = render
    Logger.Log("EasyTrainer " .. EasyTrainer.Version .. " initialized")
end)

registerForEvent("onUpdate", function()
    if s_Features then Try("Features", s_Features.Update) end
end)

registerForEvent("onOverlayOpen", function()
    State.OverlayOpen = true
end)

registerForEvent("onOverlayClose", function()
    State.OverlayOpen = false
end)

registerForEvent("onDraw", function()
    if not s_Render then return end
    Try("Render", s_Render.Draw, s_Clock:Tick())
end)

registerForEvent("onShutdown", function()
    if s_Features then Try("Features shutdown", s_Features.Shutdown) end
    if s_Render then Try("Render shutdown", s_Render.Shutdown) end
end)

return EasyTrainer
