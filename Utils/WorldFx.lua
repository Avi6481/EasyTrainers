local Draw = require("Core/Draw")
local Logger = require("Core/Logger")
local Hud = require("Utils/Hud")
local Screen = require("Utils/Screen")

local WorldFx = {}

local WINDOW = "##EasyTrainerWorldFx"

local s_Painters = {}
local s_Failed = {}

function WorldFx.Add(name, live, paint)
    for _, painter in ipairs(s_Painters) do
        if painter.Name == name then
            painter.Live, painter.Paint = live, paint
            return
        end
    end
    table.insert(s_Painters, { Name = name, Live = live, Paint = paint })
end

function WorldFx.Remove(name)
    for index, painter in ipairs(s_Painters) do
        if painter.Name == name then
            table.remove(s_Painters, index)
            return
        end
    end
end

local function Live()
    local live = nil
    for _, painter in ipairs(s_Painters) do
        local ok, on = pcall(painter.Live)
        if ok and on then
            live = live or {}
            table.insert(live, painter)
        end
    end
    return live
end

local function Paint(painters, width, height)
    local project = Screen.Projector(width, height)
    for _, painter in ipairs(painters) do
        local ok, err = pcall(painter.Paint, project, width, height)
        if not ok and not s_Failed[painter.Name] then
            s_Failed[painter.Name] = true
            Logger.Log("World effects: " .. painter.Name .. " failed to draw (" .. tostring(err) .. ")")
        end
    end
end

function WorldFx.Draw()
    if #s_Painters == 0 then return end
    local painters = Live()
    if not painters or Hud.Hidden() then return end

    local width, height = GetDisplayResolution()
    local previous = Draw.GetAlpha()
    Draw.SetAlpha(1)
    if Draw.BeginWindow(WINDOW, 0, 0, width, height) then Paint(painters, width, height) end
    Draw.EndWindow()
    Draw.SetAlpha(previous)
end

return WorldFx
