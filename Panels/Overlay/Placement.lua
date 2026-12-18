local Animation = require("Core/Animation")
local Input = require("Core/Input")
local State = require("Core/State")
local Scale = require("Style/Scale")

local Placement = {}

Placement.Places = { "TopLeft", "TopCenter", "TopRight", "MiddleLeft", "Center", "MiddleRight", "BottomLeft", "BottomCenter", "BottomRight", "Custom" }

local EDGE = 30
local GAP = 7
local MOVE_SPEED = 12
local FADE_SPEED = 10

local s_Spots = {}
local s_Drag = nil

for index, place in ipairs(Placement.Places) do
    s_Spots[place] = index - 1
end

function Placement.Custom(place)
    return s_Spots[place] == nil or s_Spots[place] >= 9
end

function Placement.Grid(place)
    local spot = s_Spots[place] or 9
    if spot >= 9 then return nil, nil end
    return spot % 3, math.floor(spot / 3)
end

function Placement.Anchor(place, x, y)
    local column, row = Placement.Grid(place)
    if not column then return Animation.Clamp(x / 100, 0, 1), Animation.Clamp(y / 100, 0, 1) end
    return column / 2, row / 2
end

function Placement.Bottom(place)
    local _, row = Placement.Grid(place)
    return row == 2
end

function Placement.Middle(place)
    local _, row = Placement.Grid(place)
    return row == 1
end

function Placement.Side(place, x)
    local column = Placement.Grid(place)
    if column then return column end
    if x < 34 then return 0 end
    if x > 66 then return 2 end
    return 1
end

function Placement.Gap()
    return Scale.S(GAP)
end

local function Room(width, height)
    local screenWidth, screenHeight = GetDisplayResolution()
    local edge = Scale.S(EDGE)
    return edge, math.max(0, screenWidth - (edge * 2) - width), math.max(0, screenHeight - (edge * 2) - height)
end

function Placement.Spot(px, py, width, height, lift)
    local edge, roomX, roomY = Room(width, height)
    local screenWidth, screenHeight = GetDisplayResolution()
    local x = edge + (roomX * px)
    local y = edge + (roomY * py) + (lift or 0)
    return Animation.Clamp(x, 0, math.max(0, screenWidth - width)), Animation.Clamp(y, 0, math.max(0, screenHeight - height))
end

function Placement.Glide(motion, x, y, width, height, live)
    local delta = State.Time.Delta
    if not motion.X or motion.Alpha <= 0.01 or (s_Drag and s_Drag.Motion == motion) then
        motion.X, motion.Y = x, y
    else
        motion.X = Animation.Animate(motion.X, x, MOVE_SPEED, delta)
        motion.Y = Animation.Animate(motion.Y, y, MOVE_SPEED, delta)
    end
    motion.Width = width
    motion.Height = height
    motion.Alpha = Animation.Animate(motion.Alpha or 0, live and 1 or 0, FADE_SPEED, delta)
    return motion.X, motion.Y
end

local function OverMenu()
    local menu = State.Menu
    return Input.MouseIn(menu.X, menu.Y, menu.Width, menu.Height)
end

function Placement.Drag(motion, target)
    if not State.CursorShown() or not motion.X or (motion.Alpha or 0) < 0.5 then
        if s_Drag and s_Drag.Motion == motion then s_Drag = nil end
        return false
    end

    local mouseX, mouseY = Input.MousePos()
    if not s_Drag then
        if Input.MousePressed(Input.Mouse.Left) and Input.MouseIn(motion.X, motion.Y, motion.Width, motion.Height) and not OverMenu() then
            s_Drag = { Motion = motion, MouseX = mouseX, MouseY = mouseY, X = motion.X, Y = motion.Y }
        end
        return s_Drag ~= nil and s_Drag.Motion == motion
    end
    if s_Drag.Motion ~= motion then return false end

    if not Input.MouseDown(Input.Mouse.Left) then
        s_Drag = nil
        return false
    end

    local edge, roomX, roomY = Room(motion.Width, motion.Height)
    local x = s_Drag.X + (mouseX - s_Drag.MouseX)
    local y = s_Drag.Y + (mouseY - s_Drag.MouseY)
    target.Place = "Custom"
    target.X = roomX > 0 and Animation.Clamp(math.floor(((x - edge) / roomX) * 100 + 0.5), 0, 100) or 0
    target.Y = roomY > 0 and Animation.Clamp(math.floor(((y - edge) / roomY) * 100 + 0.5), 0, 100) or 0
    return true
end

function Placement.Dragging(motion)
    return s_Drag ~= nil and s_Drag.Motion == motion
end

function Placement.Clear()
    s_Drag = nil
end

return Placement
