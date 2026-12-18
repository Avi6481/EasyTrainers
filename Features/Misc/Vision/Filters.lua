local Draw = require("Core/Draw")
local Colors = require("Utils/Color")
local Hud = require("Utils/Hud")

local Filters = {}

Filters.Tints = { "Off", "Green", "Amber", "Red", "Blue", "Cyan", "Purple", "Pink", "Sepia", "White", "Black", "Custom" }

local TINTS = {
    Green = { 40, 255, 90 },
    Amber = { 255, 167, 38 },
    Red = { 255, 32, 32 },
    Blue = { 40, 96, 255 },
    Cyan = { 40, 243, 255 },
    Purple = { 144, 36, 255 },
    Pink = { 255, 74, 186 },
    Sepia = { 160, 111, 58 },
    White = { 255, 255, 255 },
    Black = { 0, 0, 0 }
}

local WINDOW = "##EasyTrainerVisionFilters"
local BLEED = 20
local LINE_DARK = 0.45
local LINE_ROWS = 360
local EDGE_DARK = 0.9
local EDGE_DEPTH = 0.3

local s_Background = nil

local function Unit(value)
    return math.max(0, math.min(1, tonumber(value) or 0))
end

local function Byte(value)
    return math.floor((Unit(value) * 255) + 0.5)
end

local function TintColor(vision)
    local key = vision.Tint
    if key == "Off" then return nil end

    local strength = Unit((tonumber(vision.TintStrength) or 0) / 100)
    if strength <= 0 then return nil end

    if key == "Custom" then
        local color = vision.TintColor or {}
        return Draw.RGBA(Colors.Byte(color.R, 1), Colors.Byte(color.G, 1), Colors.Byte(color.B, 1), Byte(strength))
    end

    local rgb = TINTS[key]
    if not rgb then return nil end
    return Draw.RGBA(rgb[1], rgb[2], rgb[3], Byte(strength))
end

local function List(width, height)
    if s_Background ~= false then
        local ok, list = pcall(ImGui.GetBackgroundDrawList)
        if ok and list then return list, false end
        s_Background = false
    end
    if Draw.BeginWindow(WINDOW, 0, 0, width, height) then return ImGui.GetWindowDrawList(), true end
    return nil, true
end

local function Lines(list, width, height, strength)
    local gap = math.max(3, math.floor((height / LINE_ROWS) + 0.5))
    local thickness = math.max(1, math.floor(gap / 3))
    local first = LINE_DARK * math.min(1, strength * 2)
    local second = LINE_DARK * Unit((strength * 2) - 1)
    local color = Draw.RGBA(0, 0, 0, Byte(1 - ((1 - first) * (1 - second))))

    for y = 0, height, gap do
        ImGui.ImDrawListAddRectFilled(list, 0, y, width, y + thickness, color)
    end
end

local function Edges(list, width, height, strength)
    local dark = Draw.RGBA(0, 0, 0, Byte(EDGE_DARK * strength))
    local clear = Draw.RGBA(0, 0, 0, 0)
    local side = width * EDGE_DEPTH
    local top = height * EDGE_DEPTH

    ImGui.ImDrawListAddRectFilledMultiColor(list, 0, 0, side, height, dark, clear, clear, dark)
    ImGui.ImDrawListAddRectFilledMultiColor(list, width - side, 0, width, height, clear, dark, dark, clear)
    ImGui.ImDrawListAddRectFilledMultiColor(list, 0, 0, width, top, dark, dark, clear, clear)
    ImGui.ImDrawListAddRectFilledMultiColor(list, 0, height - top, width, height, clear, clear, dark, dark)
end

function Filters.Draw(vision)
    local tint = TintColor(vision)
    local lines = Unit((tonumber(vision.Scanlines) or 0) / 100)
    local edge = Unit((tonumber(vision.Vignette) or 0) / 100)
    if not tint and lines <= 0 and edge <= 0 then return end
    if Hud.Hidden() then return end

    local width, height = GetDisplayResolution()
    local list, window = List(width, height)
    if list then
        if tint then ImGui.ImDrawListAddRectFilled(list, -BLEED, -BLEED, width + BLEED, height + BLEED, tint) end
        if lines > 0 then Lines(list, width, height, lines) end
        if edge > 0 then Edges(list, width, height, edge) end
    end
    if window then Draw.EndWindow() end
end

return Filters
