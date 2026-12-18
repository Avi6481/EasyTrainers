local Draw = require("Core/Draw")
local State = require("Core/State")
local Style = require("Style/Style")
local Scale = require("Style/Scale")
local Hud = require("Utils/Hud")
local Player = require("Utils/Player")
local Screen = require("Utils/Screen")
local EspText = require("Features/Misc/Esp/EspText")
local EspTargets = require("Features/Misc/Esp/EspTargets")

local EspDraw = {}

local KIND = EspTargets.Kinds
local WINDOW = "##EasyTrainerEsp"
local MOST_TAGS = 64
local ARRANGE_WAIT = 0.08
local MAX_DELTA = 0.1
local INK = 0.5
local EDGE_GAP = 16
local LABEL_RISE = 12
local SNAP = 0.002
local SNAP_PX = 0.35
local MIN_ALPHA = 0.01
local STEADY_ALPHA = 0.05
local NO_ROOM = -100000

local SPEED_VEIL = 12
local SPEED_LEAN = 14
local SPEED_FADE = 11
local SPEED_ROOM = 12
local SPEED_PUSH = 14
local SPEED_LIFE = 10
local SPEED_RING = 12

local NONE, BOX = 0, 2

local function Rgb(r, g, b)
    return Draw.RGBA(math.floor(r * 255 + 0.5), math.floor(g * 255 + 0.5), math.floor(b * 255 + 0.5), 255)
end

local TONES = {
    [0] = Rgb(0.90, 0.30, 0.30),
    [1] = Rgb(0.94, 0.67, 0.25),
    [2] = Rgb(0.32, 0.80, 0.50),
    [4] = Rgb(1.0, 0.86, 0.24),
    [11] = Rgb(0.28, 0.86, 0.48),
    [12] = Rgb(0.30, 0.66, 1.0),
    [13] = Rgb(0.74, 0.42, 1.0),
    [14] = Rgb(1.0, 0.58, 0.18),
    [15] = Rgb(1.0, 0.80, 0.35),
    [20] = Rgb(0.72, 0.80, 0.92),
    [21] = Rgb(0.36, 0.88, 0.96),
    [22] = Rgb(0.94, 0.46, 0.96),
    [23] = Rgb(1.0, 0.40, 0.24),
    [24] = Rgb(1.0, 0.70, 0.34),
    [25] = Rgb(0.46, 0.92, 0.72),
    [26] = Rgb(0.48, 0.70, 1.0),
    [27] = Rgb(0.78, 0.92, 0.40),
    [28] = Rgb(0.88, 0.76, 0.56),
    [29] = Rgb(1.0, 0.56, 0.72)
}

local s_VeilT = 1
local s_ArrangeWait = 0
local s_Order = {}
local s_Boxes = {}
local s_Point = { x = 0, y = 0, z = 0 }
local s_Width, s_Height = 1920, 1080

local function Approach(value, goal, speed, dt)
    local next = value + (goal - value) * (1 - math.exp(-speed * dt))
    if math.abs(goal - next) < SNAP then return goal end
    return next
end

local function ApproachPx(value, goal, speed, dt)
    local next = value + (goal - value) * (1 - math.exp(-speed * dt))
    if math.abs(goal - next) < SNAP_PX then return goal end
    return next
end

local function Mix(first, second, amount)
    local r1, g1, b1 = Draw.Channels(first)
    local r2, g2, b2 = Draw.Channels(second)
    return Draw.RGBA(
        math.floor(r1 + (r2 - r1) * amount + 0.5),
        math.floor(g1 + (g2 - g1) * amount + 0.5),
        math.floor(b1 + (b2 - b1) * amount + 0.5),
        255
    )
end

local function ToneColor(tone, now)
    if now.ThemeColours and tone <= 2 then
        local accent = Draw.Opaque(Style.Accent)
        if tone == 0 then return accent end
        local text = Draw.Opaque(Style.Text)
        if tone == 1 then return Mix(accent, text, 0.3) end
        return Mix(accent, text, 0.6)
    end
    return TONES[tone] or Draw.Opaque(Style.Text)
end

local function TitleFont(size, unit)
    return math.max(10, math.floor(28 * size + 0.5)) * unit
end

local function NoteFont(size, unit)
    return math.max(9, math.floor(23 * size + 0.5)) * unit
end

local function Measure(text, font)
    if text == "" then return 0 end
    local width = Draw.TextSize(text, font)
    return width * 1.06
end

local function Shape(target, now, unit)
    local s = now.Size
    local k = unit * s
    local titleFont, noteFont = TitleFont(s, unit), NoteFont(s, unit)
    local pad = 12 * k
    local left = pad + 6 * k
    local titleW = Measure(target.TitleShown, titleFont)
    local noteW = Measure(target.NoteShown, noteFont)
    local farW = Measure(target.FarShown, noteFont)
    local bar = target.LifeGoal >= 0
    local top = titleW > 0 or farW > 0
    target.Empty = titleW <= 0 and noteW <= 0 and not bar

    local first = titleW + farW
    if titleW > 0 and farW > 0 then first = first + 22 * k end
    local body = math.max(first, noteW)
    local wordsW = 0
    if bar then
        wordsW = Measure(target.LifeWords, noteFont) + 12 * k
        body = math.max(body, 130 * k + wordsW)
    end

    local w = body + left + pad
    if target.Shaped and w < target.W and target.W - w < 34 * k then w = target.W end

    local y = 7 * k
    target.Left, target.Pad = left, pad
    target.TitleFont, target.NoteFont = titleFont, noteFont
    target.TitleY, target.NoteY, target.BarY = -1, -1, -1
    if top then
        target.TitleY = y
        y = y + 34 * k
    end
    if noteW > 0 then
        target.NoteY = y
        y = y + 29 * k
    end
    if bar then
        target.BarY = y
        target.LifeW = w - left - pad - wordsW
        y = y + 29 * k
    end
    target.W = w
    target.H = y + 7 * k
    target.Shaped = true
end

local function Say(target, now, unit)
    local words = target.Title ~= "" or target.Note ~= "" or target.Health >= 0
    local far = ""
    if now.Distance and words then far = EspText.Distance(target.Far) end
    local life = target.Health >= 0 and target.HealthText or ""

    local shape = not target.Shaped or target.ShapeSize ~= now.Size or target.ShapeUnit ~= unit
    if target.Title ~= target.TitleShown or target.Note ~= target.NoteShown then shape = true end
    if #far ~= #target.FarShown or #life ~= #target.LifeWords then shape = true end
    if (target.Health >= 0) ~= (target.LifeGoal >= 0) then
        shape = true
        target.LifeShown = target.Health
    end

    target.TitleShown, target.NoteShown, target.FarShown, target.LifeWords = target.Title, target.Note, far, life
    target.LifeGoal = target.Health
    if not shape then return end
    target.ShapeSize, target.ShapeUnit = now.Size, unit
    Shape(target, now, unit)
end

local function Take(target)
    target.Tagged = true
    target.Shaped = false
    target.Empty = true
    target.Push, target.PushGoal, target.Crowded = 0, 0, false
    target.TitleShown, target.NoteShown, target.FarShown, target.LifeWords = "", "", "", ""
    target.LifeGoal, target.LifeShown = -1, -1
    target.W, target.H = 0, 0
end

local function Release(target)
    target.Tagged = false
    target.Alpha, target.RingAlpha = 0, 0
end

local function NeedsFoot(target, now)
    return target.Kind <= KIND.Drone and (now.Frame > NONE or now.Line)
end

local function OnScreen(x, y)
    return x >= 0 and y >= 0 and x <= s_Width and y <= s_Height
end

local function Aim(target, project, now, dt)
    if not target.Still and not target.Gone then
        local spot = EspTargets.Point(EspTargets.Object(target))
        if spot then target.Spot = spot end
    end

    local lean, spot = target.Lean, target.Spot
    if target.Kind <= KIND.Drone then
        local goal = target.LeanGoal
        lean.x = Approach(lean.x, goal.x, SPEED_LEAN, dt)
        lean.y = Approach(lean.y, goal.y, SPEED_LEAN, dt)
        lean.z = Approach(lean.z, goal.z, SPEED_LEAN, dt)
    end

    s_Point.x, s_Point.y, s_Point.z = spot.x + lean.x, spot.y + lean.y, spot.z + lean.z
    local x, y = project(s_Point)
    target.Front = x ~= nil
    target.Inside = x ~= nil and OnScreen(x, y)
    if x then target.X, target.Y = x, y end

    target.FootFront = false
    if not target.Front or not NeedsFoot(target, now) then return end
    local footX, footY = project(spot)
    if not footX then return end
    target.FootFront = true
    target.FootX, target.FootY = footX, footY
    if OnScreen(footX, footY) then target.Inside = true end
end

local function LabelX(target, unit)
    local least = EDGE_GAP * unit
    local most = s_Width - EDGE_GAP * unit - target.W
    return math.max(least, math.min(target.X - target.W * 0.5, math.max(least, most)))
end

local function LabelY(target, unit)
    local least = EDGE_GAP * unit
    local most = s_Height - EDGE_GAP * unit - target.H
    return math.max(least, math.min(target.Y - target.H - LABEL_RISE * unit, math.max(least, most)))
end

local function Before(first, second)
    if first.Rank ~= second.Rank then return first.Rank > second.Rank end
    return first.Far < second.Far
end

local function Clear(x, from, w, h, gap, step)
    local y = from
    for _ = 1, 6 do
        local moved = false
        for _, box in ipairs(s_Boxes) do
            if x < box[1] + box[3] + gap and box[1] < x + w + gap and y < box[2] + box[4] + gap and box[2] < y + h + gap then
                y = box[2] - h - step
                moved = true
            end
        end
        if not moved then return y end
    end
    return from + NO_ROOM
end

local function Arrange(list, unit)
    for index = #s_Order, 1, -1 do s_Order[index] = nil end
    for index = #s_Boxes, 1, -1 do s_Boxes[index] = nil end
    for _, target in ipairs(list) do
        if target.Tagged and target.Inside and not target.Gone and target.Shaped and not target.Empty then
            s_Order[#s_Order + 1] = target
        end
    end
    table.sort(s_Order, Before)

    for _, target in ipairs(s_Order) do
        local w, h = target.W, target.H
        local x, from = LabelX(target, unit), LabelY(target, unit)
        local y = Clear(x, from, w, h, 4 * unit, 5 * unit)
        local limit = h * 2.6 + 60 * unit
        if target.Crowded then limit = h * 2 + 40 * unit end
        target.Crowded = from - y > limit or y < 0
        if not target.Crowded then
            target.PushGoal = y - from
            s_Boxes[#s_Boxes + 1] = { x, y, w, h }
        end
    end
    for index = #s_Order, 1, -1 do s_Order[index] = nil end
end

local function DrawLabel(target, now, unit, alpha, color)
    local x = LabelX(target, unit)
    local y = LabelY(target, unit) + target.Push
    local k = unit * now.Size
    local text = Draw.Opaque(Style.Text)

    if now.Background then
        Draw.RectFilled(x, y, target.W, target.H, Draw.ScaleAlpha(Draw.Opaque(Style.Background), 0.62 * alpha))
        Draw.RectFilled(x, y, math.max(3 * unit, 5 * k), target.H, Draw.ScaleAlpha(color, alpha))
    end
    if target.TitleY >= 0 then
        Draw.Text(x + target.Left, y + target.TitleY, Draw.ScaleAlpha(color, alpha), target.TitleShown, target.TitleFont)
        if target.FarShown ~= "" then
            local farW = Draw.TextSize(target.FarShown, target.NoteFont)
            local farX = x + target.W - target.Pad - farW
            Draw.Text(farX, y + target.TitleY + 4 * k, Draw.ScaleAlpha(text, 0.7 * alpha), target.FarShown, target.NoteFont)
        end
    end
    if target.NoteY >= 0 then
        Draw.Text(x + target.Left, y + target.NoteY, Draw.ScaleAlpha(text, 0.85 * alpha), target.NoteShown, target.NoteFont)
    end
    if target.BarY >= 0 then
        local barY = y + target.BarY + 11 * k
        local shown = math.max(0, math.min(1, target.LifeShown))
        Draw.RectFilled(x + target.Left, barY, target.LifeW, 7 * k, Draw.ScaleAlpha(text, 0.22 * alpha))
        Draw.RectFilled(x + target.Left, barY, target.LifeW * shown, 7 * k, Draw.ScaleAlpha(color, alpha))
        local wordsW = Draw.TextSize(target.LifeWords, target.NoteFont)
        local wordsX = x + target.W - target.Pad - wordsW
        Draw.Text(wordsX, y + target.BarY, Draw.ScaleAlpha(text, 0.7 * alpha), target.LifeWords, target.NoteFont)
    end
end

local function ShowLabel(target, now, unit, alpha, color, dt)
    target.Room = Approach(target.Room, target.Crowded and 0 or 1, SPEED_ROOM, dt)
    if not target.Shaped or target.Empty then return end

    if target.Alpha <= STEADY_ALPHA then
        target.Push = target.PushGoal
    else
        target.Push = ApproachPx(target.Push, target.PushGoal, SPEED_PUSH, dt)
    end
    if target.LifeGoal >= 0 and target.LifeShown ~= target.LifeGoal then
        if target.LifeShown < 0 then
            target.LifeShown = target.LifeGoal
        else
            target.LifeShown = Approach(target.LifeShown, target.LifeGoal, SPEED_LIFE, dt)
        end
    end

    local shown = alpha * target.Room
    if shown > MIN_ALPHA then DrawLabel(target, now, unit, shown, color) end
end

local function DrawFrame(kind, x, y, w, h, color, unit)
    local thick = math.max(1, 3 * unit)
    local armX = w * 0.28
    local armY = math.min(h * 0.2, w * 0.4)
    if kind == BOX then
        armX, armY = w * 0.5, h * 0.5
    end
    Draw.RectFilled(x, y, armX, thick, color)
    Draw.RectFilled(x + w - armX, y, armX, thick, color)
    Draw.RectFilled(x, y + h - thick, armX, thick, color)
    Draw.RectFilled(x + w - armX, y + h - thick, armX, thick, color)
    Draw.RectFilled(x, y, thick, armY, color)
    Draw.RectFilled(x + w - thick, y, thick, armY, color)
    Draw.RectFilled(x, y + h - armY, thick, armY, color)
    Draw.RectFilled(x + w - thick, y + h - armY, thick, armY, color)
end

local function ShowBody(target, now, unit, alpha, color)
    if not target.FootFront or alpha <= MIN_ALPHA then return end

    local high = math.abs(target.FootY - target.Y)
    if now.Frame > NONE and high >= 14 * unit and high <= 4000 * unit then
        local wide = high * 0.48
        if target.Kind == KIND.Drone then wide = high end
        local middle = (target.X + target.FootX) * 0.5
        DrawFrame(now.Frame, middle - wide * 0.5, math.min(target.Y, target.FootY), wide, high, Draw.ScaleAlpha(color, alpha * 0.9), unit)
    end
    if now.Line then
        Draw.Line(s_Width * 0.5, s_Height, target.FootX, target.FootY, Draw.ScaleAlpha(color, alpha * 0.55), math.max(1, 2.5 * unit))
    end
end

local function ShowRing(target, now, unit, color, eye, dt)
    local goal = 0
    if now.Edge and target.Fights and not target.Inside and not target.Gone and target.Kind == KIND.Person then goal = 1 end
    target.RingAlpha = Approach(target.RingAlpha, goal, SPEED_RING, dt)
    if target.RingAlpha <= MIN_ALPHA or not eye then return end

    local x, y, angle = Screen.Edge(target.Spot, eye)
    if not x then return end
    local half = 45 * unit
    local turn = math.rad(angle)
    local dx, dy = math.cos(turn) * half, math.sin(turn) * half
    Draw.Line(x - dx, y - dy, x + dx, y + dy, Draw.ScaleAlpha(color, target.RingAlpha * 0.9 * s_VeilT), math.max(2, 8 * unit))
end

local function Show(target, now, unit, eye, dt)
    if not target.Tagged then
        target.Alpha, target.RingAlpha = 0, 0
        return
    end

    local goal = (target.Inside and not target.Gone) and 1 or 0
    target.Alpha = Approach(target.Alpha, goal, SPEED_FADE, dt)
    if not target.Front then target.Alpha = 0 end

    local alpha = target.Alpha * target.Dim * s_VeilT
    local color = ToneColor(target.Tone, now)
    if target.Kind <= KIND.Drone then
        ShowBody(target, now, unit, alpha, color)
        ShowRing(target, now, unit, color, eye, dt)
    end
    ShowLabel(target, now, unit, alpha, color, dt)

    if target.Alpha > 0 or target.RingAlpha > 0 then return end
    if not target.Inside and not (target.Fights and now.Edge and not target.Gone) then Release(target) end
end

local function WantsEye(list, now)
    if not now.Edge then return false end
    for _, target in ipairs(list) do
        if target.Tagged and target.Fights and (not target.Inside or target.RingAlpha > 0) then return true end
    end
    return false
end

local function Frame(list, now, veiled, dt)
    local unit = Scale.S(INK)
    local project = Screen.Projector(s_Width, s_Height)
    s_VeilT = Approach(s_VeilT, veiled and 0 or 1, SPEED_VEIL, dt)

    local tags = 0
    for _, target in ipairs(list) do
        if target.Tagged then tags = tags + 1 end
    end
    for _, target in ipairs(list) do
        Aim(target, project, now, dt)
        if not target.Tagged and not target.Gone and tags < MOST_TAGS and (target.Inside or (target.Fights and now.Edge)) then
            Take(target)
            tags = tags + 1
        end
        if target.Tagged then Say(target, now, unit) end
    end

    s_ArrangeWait = s_ArrangeWait - dt
    if s_ArrangeWait <= 0 then
        s_ArrangeWait = ARRANGE_WAIT
        Arrange(list, unit)
    end

    local eye = WantsEye(list, now) and Player.Eye(Game.GetPlayer()) or nil
    for _, target in ipairs(list) do Show(target, now, unit, eye, dt) end
end

function EspDraw.HideAll()
    for _, target in ipairs(EspTargets.List()) do Release(target) end
end

function EspDraw.Draw(now, veiled, clock)
    local list = EspTargets.List()
    if #list == 0 then return end
    if Hud.Hidden() then
        EspDraw.HideAll()
        EspTargets.Sweep(false, clock)
        return
    end

    s_Width, s_Height = GetDisplayResolution()
    local dt = math.min(MAX_DELTA, math.max(0, State.Time.Delta or 0))
    local previous = Draw.GetAlpha()
    Draw.SetAlpha(1)

    -- imgui needs the window ended even when drawing fails, so the error waits until after EndWindow
    local ok, err = true, nil
    if Draw.BeginWindow(WINDOW, 0, 0, s_Width, s_Height) then ok, err = pcall(Frame, list, now, veiled, dt) end
    Draw.EndWindow()
    Draw.SetAlpha(previous)
    EspTargets.Sweep(false, clock)

    if not ok then error(err, 0) end
end

function EspDraw.Reset()
    s_VeilT = 1
    s_ArrangeWait = 0
end

return EspDraw
