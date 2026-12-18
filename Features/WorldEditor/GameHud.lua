local Logger = require("Core/Logger")
local Hud = require("Utils/Hud")

local GameHud = {
    Hide = true
}

local s_Hidden = false
local s_Failed = false

function GameHud.InMenu()
    return Hud.InMenu()
end

function GameHud.SetHidden(hidden)
    if s_Hidden == hidden then return end

    local ok, err = pcall(function()
        local window, problem = Hud.Window()
        if not window then error(problem, 0) end
        window:SetVisible(not hidden)
    end)
    if not ok then
        if not s_Failed then Logger.Log("WorldEditor: failed to change game HUD visibility (" .. tostring(err) .. ")") end
        s_Failed = true
        return
    end
    s_Hidden = hidden
end

function GameHud.Forget()
    s_Hidden = false
end

return GameHud
