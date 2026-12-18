local Draw = require("Core/Draw")
local Input = require("Core/Input")
local State = require("Core/State")
local Style = require("Style/Style")

local ButtonIcons = {}

ButtonIcons.Style = {
    Height = 1.4,
    LabelScale = 0.8,
    FaceScale = 0.86,
    Gap = 0.22,
    KeyPadding = 0.3,
    TextTone = "TextDisabled",
    Family = "Auto"
}

ButtonIcons.Families = { "Auto", "Xbox", "PlayStation", "Switch" }

local FORCED = { Xbox = 1, PlayStation = 2, Switch = 3 }

local FACE = {
    A = "South", B = "East", X = "West", Y = "North",
    Cross = "South", Circle = "East", Square = "West", Triangle = "North"
}

local FACE_COLORS = {
    South = Draw.RGBA(108, 186, 70, 255),
    East = Draw.RGBA(222, 72, 62, 255),
    West = Draw.RGBA(58, 132, 222, 255),
    North = Draw.RGBA(238, 190, 38, 255)
}

local PLAYSTATION_COLORS = {
    South = Draw.RGBA(124, 162, 236, 255),
    East = Draw.RGBA(236, 96, 104, 255),
    West = Draw.RGBA(222, 132, 204, 255),
    North = Draw.RGBA(70, 204, 176, 255)
}

local XBOX_LABELS = { South = "A", East = "B", West = "X", North = "Y" }
local SWITCH_LABELS = { South = "B", East = "A", West = "Y", North = "X" }

local SHOULDERS = {
    LB = { "LB", "L1", "L" }, RB = { "RB", "R1", "R" },
    LT = { "LT", "L2", "ZL" }, RT = { "RT", "R2", "ZR" },
    L1 = { "LB", "L1", "L" }, R1 = { "RB", "R1", "R" },
    L2 = { "LT", "L2", "ZL" }, R2 = { "RT", "R2", "ZR" }
}

local PILLS = {
    Menu = { "Menu", "Options", "+" }, Start = { "Menu", "Options", "+" }, Options = { "Menu", "Options", "+" },
    View = { "View", "Create", "-" }, Back = { "View", "Create", "-" }, Create = { "View", "Create", "-" },
    Share = { "Share", "Mic", "Capture" }, Touchpad = { "Pad", "Pad", "Pad" }, Guide = { "Xbox", "PS", "Home" }
}

local STICKS = { LS = "L", RS = "R", L3 = "L", R3 = "R" }

local DPAD = {
    ["D-Pad"] = "All", ["Up/Down"] = "Vertical", ["Left/Right"] = "Horizontal",
    Up = "Up", Down = "Down", Left = "Left", Right = "Right",
    ["D-Pad Up"] = "Up", ["D-Pad Down"] = "Down", ["D-Pad Left"] = "Left", ["D-Pad Right"] = "Right"
}

local LIT = {
    All = { Up = true, Down = true, Left = true, Right = true },
    Vertical = { Up = true, Down = true },
    Horizontal = { Left = true, Right = true },
    Up = { Up = true }, Down = { Down = true }, Left = { Left = true }, Right = { Right = true }
}

local ARMS = {
    Up = { 0, -1 }, Down = { 0, 1 }, Left = { -1, 0 }, Right = { 1, 0 }
}

local ARROWS = {
    Up = { "Up" }, Down = { "Down" }, Left = { "Left" }, Right = { "Right" },
    ["Up/Down"] = { "Up", "Down" }, ["Left/Right"] = { "Left", "Right" }
}

local MOUSE = {
    Click = "Left", ["Left Click"] = "Left", ["Right Click"] = "Right",
    ["Middle Click"] = "Wheel", ["Middle Mouse"] = "Wheel", Wheel = "Wheel", Scroll = "Wheel"
}

local KEYS = {
    Enter = true, Backspace = true, Esc = true, Escape = true, Tab = true, Space = true,
    Shift = true, Ctrl = true, Alt = true, Del = true, Delete = true, Ins = true, Insert = true,
    Home = true, End = true, ["Page Up"] = true, ["Page Down"] = true, ["Caps Lock"] = true
}

local PHRASES = {
    ["Left Click"] = true, ["Right Click"] = true, ["Middle Click"] = true, ["Middle Mouse"] = true,
    ["D-Pad Up"] = true, ["D-Pad Down"] = true, ["D-Pad Left"] = true, ["D-Pad Right"] = true,
    ["Page Up"] = true, ["Page Down"] = true, ["Caps Lock"] = true, ["Num Lock"] = true,
    ["Scroll Lock"] = true, ["Print Screen"] = true
}

local PREFIXES = { Num = true, Mouse = true, Key = true }

local SEPARATORS = { ["+"] = true, ["/"] = true, ["|"] = true }

local PAD_BODY = Draw.RGBA(52, 54, 62, 255)
local PLAYSTATION_BODY = Draw.RGBA(30, 31, 38, 255)
local SWITCH_BODY = Draw.RGBA(70, 72, 80, 255)
local FACE_TEXT = Draw.RGBA(18, 18, 20, 255)
local KEY_FACE = Draw.RGBA(62, 64, 74, 255)
local KEY_LIP = Draw.RGBA(22, 22, 26, 255)
local MOUSE_BODY = Draw.RGBA(44, 46, 54, 255)

local MAX_CACHE = 256

local s_Cache = {}
local s_CacheSize = 0
local s_Alpha = 1

local function Faded(color)
    if s_Alpha >= 0.999 then return color end
    return Draw.ScaleAlpha(color, s_Alpha)
end

local function Family()
    local forced = FORCED[ButtonIcons.Style.Family]
    if forced then return forced end

    local pad = Input.PadType()
    if pad == Input.PadTypes.PlayStation4 or pad == Input.PadTypes.PlayStation5 then return 2 end
    if pad == Input.PadTypes.Switch then return 3 end
    return 1
end

local function Words(text)
    local words = {}
    for word in tostring(text):gmatch("%S+") do table.insert(words, word) end

    local tokens = {}
    local index = 1
    while index <= #words do
        local pair = words[index + 1] and (words[index] .. " " .. words[index + 1])
        if pair and (PHRASES[pair] or PREFIXES[words[index]]) then
            table.insert(tokens, pair)
            index = index + 2
        else
            table.insert(tokens, words[index])
            index = index + 1
        end
    end
    return tokens
end

local function IsKey(token, pad, keys)
    if KEYS[token] or token:match("^F%d%d?$") or PREFIXES[token:match("^(%a+) ") or ""] then return true end
    if not pad and #token == 1 and token:match("%w") then return true end
    return keys and not pad
end

local function Classify(token, pad, keys, family, parts, single)
    if SEPARATORS[token] and not single then
        table.insert(parts, { Kind = "Text", Text = token })
        return
    end

    if token == "Drag" then
        table.insert(parts, { Kind = "Mouse", Lit = "Left" })
        table.insert(parts, { Kind = "Text", Text = token })
        return
    end

    if pad then
        if FACE[token] then
            local face = FACE[token]
            local labels = family == 3 and SWITCH_LABELS or XBOX_LABELS
            table.insert(parts, { Kind = "Face", Face = face, Family = family, Label = labels[face] })
            return
        end
        if SHOULDERS[token] then
            table.insert(parts, { Kind = "Pill", Label = SHOULDERS[token][family], Square = true })
            return
        end
        if PILLS[token] then
            table.insert(parts, { Kind = "Pill", Label = PILLS[token][family] })
            return
        end
        if STICKS[token] then
            table.insert(parts, { Kind = "Stick", Label = STICKS[token] })
            return
        end
        if DPAD[token] then
            table.insert(parts, { Kind = "Dpad", Lit = DPAD[token] })
            return
        end
    end

    if MOUSE[token] then
        table.insert(parts, { Kind = "Mouse", Lit = MOUSE[token] })
        return
    end

    if not pad and ARROWS[token] then
        for _, direction in ipairs(ARROWS[token]) do table.insert(parts, { Kind = "Arrow", Direction = direction }) end
        return
    end

    if IsKey(token, pad, keys) then
        table.insert(parts, { Kind = "Key", Label = token })
        return
    end

    table.insert(parts, { Kind = "Text", Text = token })
end

local function Measure(part, size, height)
    local style = ButtonIcons.Style
    local labelSize = size * style.LabelScale
    local kind = part.Kind

    if kind == "Text" then
        part.Size = size
        part.Width = Draw.TextSize(part.Text, size)
    elseif kind == "Face" then
        part.Size = size * style.FaceScale
        part.Width = height
    elseif kind == "Pill" then
        part.Size = labelSize
        part.Width = math.max(height * (part.Square and 1.5 or 1.3), Draw.TextSize(part.Label, labelSize) + (height * 0.6))
    elseif kind == "Stick" then
        part.Size = labelSize
        part.Width = height
    elseif kind == "Dpad" then
        part.Width = height
    elseif kind == "Mouse" then
        part.Width = height * 0.68
    elseif kind == "Arrow" then
        part.Width = height * 0.95
    elseif kind == "Key" then
        part.Size = labelSize
        part.Width = math.max(height * 0.95, Draw.TextSize(part.Label, labelSize) + (height * style.KeyPadding * 2))
    end
end

local function Layout(text, size, keys)
    local pad = State.IsController()
    local family = pad and Family() or 0
    local key = string.format("%s|%d|%d|%s", text, family, math.floor(size * 100), keys and "k" or "h")

    local cached = s_Cache[key]
    if cached then return cached end

    local parts = {}
    local tokens = Words(text)
    for _, token in ipairs(tokens) do Classify(token, pad, keys, family, parts, #tokens == 1) end

    local height = size * ButtonIcons.Style.Height
    local gap = height * ButtonIcons.Style.Gap
    local width = 0
    for index, part in ipairs(parts) do
        Measure(part, size, height)
        width = width + part.Width + (index > 1 and gap or 0)
    end

    cached = { Parts = parts, Width = width, Height = height, Gap = gap }
    if Draw.TextSize("A", size) <= 0 then return cached end

    if s_CacheSize >= MAX_CACHE then
        s_Cache = {}
        s_CacheSize = 0
    end

    s_Cache[key] = cached
    s_CacheSize = s_CacheSize + 1
    return cached
end

local function Triangle(ax, ay, bx, by, cx, cy, color)
    if ((bx - ax) * (cy - ay)) - ((by - ay) * (cx - ax)) < 0 then
        bx, by, cx, cy = cx, cy, bx, by
    end
    Draw.TriangleFilled(ax, ay, bx, by, cx, cy, color)
end

local function Pointer(cx, cy, direction, length, width, color)
    local arm = ARMS[direction]
    local tipX, tipY = cx + (arm[1] * length), cy + (arm[2] * length)
    local baseX, baseY = cx - (arm[1] * length), cy - (arm[2] * length)
    local sideX, sideY = -arm[2] * width, arm[1] * width
    Triangle(tipX, tipY, baseX + sideX, baseY + sideY, baseX - sideX, baseY - sideY, color)
end

local function CenteredText(cx, cy, color, text, size)
    local width, height = Draw.TextSize(text, size)
    Draw.Text(cx - (width * 0.5), cy - (height * 0.5), color, text, size)
end

-- loading textures broke the game for some people, so the prompts are drawn from shapes instead of icon images
local DRAWERS = {}

function DRAWERS.Text(part, x, cy)
    local _, height = Draw.TextSize(part.Text, part.Size)
    Draw.Text(x, cy - (height * 0.5), Faded(Style[ButtonIcons.Style.TextTone]), part.Text, part.Size)
end

function DRAWERS.Face(part, x, cy, h)
    local radius = h * 0.5
    local cx = x + radius

    if part.Family == 2 then
        Draw.CircleFilled(cx, cy, radius, Faded(PLAYSTATION_BODY))
        local color = Faded(PLAYSTATION_COLORS[part.Face])
        local span = radius * 0.42
        local thickness = math.max(1.2, h * 0.09)

        if part.Face == "South" then
            Draw.Line(cx - span, cy - span, cx + span, cy + span, color, thickness)
            Draw.Line(cx - span, cy + span, cx + span, cy - span, color, thickness)
        elseif part.Face == "East" then
            Draw.Circle(cx, cy, span * 1.1, color, thickness)
        elseif part.Face == "West" then
            Draw.Rect(cx - span, cy - span, span * 2, span * 2, color, 0, 0, thickness)
        else
            local top, bottom, side = cy - (span * 1.15), cy + (span * 0.8), span * 1.15
            Draw.Line(cx, top, cx + side, bottom, color, thickness)
            Draw.Line(cx + side, bottom, cx - side, bottom, color, thickness)
            Draw.Line(cx - side, bottom, cx, top, color, thickness)
        end
        return
    end

    local switch = part.Family == 3
    Draw.CircleFilled(cx, cy, radius, Faded(switch and SWITCH_BODY or FACE_COLORS[part.Face]))
    CenteredText(cx, cy, Faded(switch and Style.Text or FACE_TEXT), part.Label, part.Size)
end

function DRAWERS.Pill(part, x, cy, h)
    local top = cy - (h * 0.5)
    local rounding = part.Square and (h * 0.3) or (h * 0.5)
    Draw.RectFilled(x, top, part.Width, h, Faded(PAD_BODY), rounding)
    Draw.Rect(x, top, part.Width, h, Faded(Style.Border), rounding, 0, 1)
    CenteredText(x + (part.Width * 0.5), cy, Faded(Style.Text), part.Label, part.Size)
end

function DRAWERS.Stick(part, x, cy, h)
    local radius = h * 0.5
    local cx = x + radius
    Draw.CircleFilled(cx, cy, radius, Faded(PAD_BODY))
    Draw.Circle(cx, cy, radius * 0.66, Faded(Style.TextSoft), math.max(1, h * 0.06))
    CenteredText(cx, cy, Faded(Style.Text), part.Label, part.Size * 0.85)
end

function DRAWERS.Dpad(part, x, cy, h)
    local cx = x + (h * 0.5)
    local reach = h * 0.5
    local thickness = h * 0.36
    local half = thickness * 0.5
    local rounding = h * 0.08
    local body = Faded(PAD_BODY)

    Draw.RectFilled(cx - half, cy - reach, thickness, reach * 2, body, rounding)
    Draw.RectFilled(cx - reach, cy - half, reach * 2, thickness, body, rounding)

    local lit = LIT[part.Lit] or LIT.All
    local on = Faded(Style.Text)
    local off = Faded(Draw.ScaleAlpha(Style.TextDisabled, 0.55))
    for direction, arm in pairs(ARMS) do
        local px, py = cx + (arm[1] * reach * 0.62), cy + (arm[2] * reach * 0.62)
        Pointer(px, py, direction, thickness * 0.24, thickness * 0.26, lit[direction] and on or off)
    end
end

function DRAWERS.Mouse(part, x, cy, h)
    local w = part.Width
    local top = cy - (h * 0.5)
    local rounding = w * 0.48
    local split = h * 0.42
    local cx = x + (w * 0.5)
    local accent = Faded(Style.Accent)
    local edge = Faded(Style.TextSoft)

    Draw.RectFilled(x, top, w, h, Faded(MOUSE_BODY), rounding)

    if part.Lit == "Left" or part.Lit == "Right" then
        Draw.PushClip(part.Lit == "Left" and x or cx, top, w * 0.5, split)
        Draw.RectFilled(x, top, w, h, accent, rounding)
        Draw.PopClip()
    end

    Draw.Rect(x, top, w, h, edge, rounding, 0, math.max(1, h * 0.06))
    Draw.Line(x + 1, top + split, x + w - 1, top + split, edge, 1)
    Draw.Line(cx, top + 1, cx, top + split, edge, 1)

    local wheelWidth = w * 0.2
    local wheel = part.Lit == "Wheel" and accent or Faded(Style.Text)
    Draw.RectFilled(cx - (wheelWidth * 0.5), top + (h * 0.12), wheelWidth, h * 0.2, wheel, wheelWidth * 0.5)
end

local function Keycap(x, top, w, h)
    local rounding = math.max(2, h * 0.2)
    local face = h * 0.9
    Draw.RectFilled(x, top + (h - face), w, face, Faded(KEY_LIP), rounding)
    Draw.RectFilled(x, top, w, face, Faded(KEY_FACE), rounding)
    Draw.Rect(x, top, w, face, Faded(Style.Border), rounding, 0, 1)
    return top + (face * 0.5)
end

function DRAWERS.Key(part, x, cy, h)
    local center = Keycap(x, cy - (h * 0.5), part.Width, h)
    CenteredText(x + (part.Width * 0.5), center, Faded(Style.Text), part.Label, part.Size)
end

function DRAWERS.Arrow(part, x, cy, h)
    local center = Keycap(x, cy - (h * 0.5), part.Width, h)
    Pointer(x + (part.Width * 0.5), center, part.Direction, h * 0.16, h * 0.2, Faded(Style.Text))
end

function ButtonIcons.Width(text, size, keys)
    if not text or text == "" then return 0 end
    return Layout(text, size, keys).Width
end

function ButtonIcons.Draw(text, x, centerY, size, alpha, keys)
    if not text or text == "" then return 0 end

    local layout = Layout(text, size, keys)
    s_Alpha = alpha or 1

    local cursor = x
    for index, part in ipairs(layout.Parts) do
        if index > 1 then cursor = cursor + layout.Gap end
        DRAWERS[part.Kind](part, cursor, centerY, layout.Height)
        cursor = cursor + part.Width
    end

    s_Alpha = 1
    return layout.Width
end

return ButtonIcons
