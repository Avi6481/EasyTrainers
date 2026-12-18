local Animation = require("Core/Animation")
local Draw = require("Core/Draw")
local Safe = require("Core/Safe")
local Session = require("Core/Session")
local State = require("Core/State")
local Style = require("Style/Style")
local Scale = require("Style/Scale")
local Hud = require("Utils/Hud")
local Math = require("Utils/Math")
local WorldFx = require("Utils/WorldFx")
local Pieces = require("Features/Misc/Hud/Pieces")

local Mark = {
    Show = true
}

local HEALTH = "health"
local HEALTH_CLASS = "healthbarWidgetGameController"
local PAINTER = "HUD mark"
local FRESH_FRAMES = 2
local GLIDE = 22
local FADE = 14
local EDGE = 4
local MIN_WIDTH = 60
local MIN_HEIGHT = 40
local TAG_GAP = 10
local TAG_MARGIN = 20
local TAG_PAD = 12
local TAG_LINE = 6
local NOTE_SCALE = 0.8
local FILL_ALPHA = 0.10
local BACK_ALPHA = 0.92
local NOTE_ALPHA = 0.7
local SPACER = "   "

local Try = Safe.Tracker("HUD mark ")

local s_Key = nil
local s_WantFrame = -100
local s_Marked = nil
local s_Live = false
local s_Alpha = 0
local s_Box = { X = 0, Y = 0, W = 0, H = 0 }
local s_Health = nil
local s_Holding = false

function Mark.Want(key)
    s_Key = key
    s_WantFrame = State.Time.Frame
end

local function Wanted()
    return Mark.Show == true and s_Key ~= nil and State.Time.Frame - s_WantFrame <= FRESH_FRAMES
end

local function Describe(key, live)
    local settings = Pieces.Setting(key)
    local text = L("misc.hud.mark.usual")
    if Pieces.Changed(key) then
        text = tip("misc.hud.mark.values", { x = settings.X, y = settings.Y, size = settings.Size, opacity = settings.Opacity })
    end
    if settings.Hide then text = text .. SPACER .. L("misc.hud.mark.hidden") end
    if not live then text = text .. SPACER .. L("misc.hud.mark.offscreen") end
    return text
end

local function Aim(target, speed, delta)
    if s_Alpha <= 0.02 or speed <= 0 then
        s_Box.X, s_Box.Y, s_Box.W, s_Box.H = target.X, target.Y, target.W, target.H
        return
    end
    s_Box.X = Animation.Animate(s_Box.X, target.X, speed, delta)
    s_Box.Y = Animation.Animate(s_Box.Y, target.Y, speed, delta)
    s_Box.W = Animation.Animate(s_Box.W, target.W, speed, delta)
    s_Box.H = Animation.Animate(s_Box.H, target.H, speed, delta)
end

local function Tag(x, y, w, h, title, note, alpha, width, height)
    local titleSize = Scale.FontSize()
    local noteSize = titleSize * NOTE_SCALE
    local titleWidth, titleHeight = Draw.TextSize(title, titleSize)
    local noteWidth, noteHeight = Draw.TextSize(note, noteSize)
    local pad = Scale.S(TAG_PAD)
    local line = Scale.S(TAG_LINE)
    local gap = Scale.S(TAG_GAP)
    local margin = Scale.S(TAG_MARGIN)
    local tagWidth = math.max(titleWidth, noteWidth) + (pad * 2) + line
    local tagHeight = titleHeight + noteHeight + (pad * 2)

    local right = math.max(margin, width - margin - tagWidth)
    local tagX = Math.Clamp(x, margin, right)
    if x + (w * 0.5) > width * 2 / 3 then tagX = Math.Clamp(x + w - tagWidth, margin, right) end
    local tagY = y - tagHeight - gap
    if tagY < margin then tagY = y + h + gap end
    tagY = math.min(tagY, height - margin - tagHeight)

    Draw.RectFilled(tagX, tagY, tagWidth, tagHeight, Draw.WithAlpha(Style.Background, BACK_ALPHA * alpha))
    Draw.RectFilled(tagX, tagY, line, tagHeight, Draw.WithAlpha(Style.Accent, alpha))
    Draw.Text(tagX + line + pad, tagY + pad, Draw.WithAlpha(Style.Text, alpha), title, titleSize)
    Draw.Text(tagX + line + pad, tagY + pad + titleHeight, Draw.WithAlpha(Style.Text, NOTE_ALPHA * alpha), note, noteSize)
end

local function Paint(_, width, height)
    local delta = State.Time.Delta
    local want = Wanted()
    s_Alpha = Animation.Animate(s_Alpha, want and 1 or 0, FADE, delta)
    if s_Alpha < 0.01 and not want then
        s_Alpha = 0
        s_Marked = nil
        return
    end

    local key = s_Key
    if want then
        local target, live = Pieces.Box(key, key ~= s_Marked)
        s_Marked = key
        if not target then return end
        s_Live = live
        Aim(target, GLIDE, delta)
    end
    if not s_Marked then return end

    local edge = s_Live and 1 or 0.5
    local w = math.max(s_Box.W, Scale.S(MIN_WIDTH))
    local h = math.max(s_Box.H, Scale.S(MIN_HEIGHT))
    local x = s_Box.X - ((w - s_Box.W) * 0.5)
    local y = s_Box.Y - ((h - s_Box.H) * 0.5)

    Draw.RectFilled(x, y, w, h, Draw.WithAlpha(Style.Accent, FILL_ALPHA * s_Alpha * edge))
    Draw.Rect(x, y, w, h, Draw.WithAlpha(Style.Accent, s_Alpha * edge), 0, nil, Scale.S(EDGE))
    Tag(x, y, w, h, L("misc.hud.pieces." .. s_Marked .. ".label"), Describe(s_Marked, s_Live), s_Alpha, width, height)
end

local function Live()
    return s_Alpha > 0 or Wanted()
end

local function Health()
    if s_Health and Safe.Call(function() return s_Health:GetRootWidget() end) ~= nil then return s_Health end
    s_Health = Hud.Controller(HEALTH_CLASS)
    return s_Health
end

local function Refresh()
    local controller = Health()
    if controller then controller:RequestHealthBarVisibilityUpdate() end
end

local function Visibility(controller)
    s_Health = controller
    if s_Holding then controller:ShowRequest() end
end

function Mark.Initialize()
    WorldFx.Add(PAINTER, Live, Paint)
    -- the game hides the health bar when everything's full, so its own show check gets a yes after it runs while you're on its rows
    ObserveAfter(HEALTH_CLASS, "OnInitialize", function(controller) s_Health = controller end)
    ObserveAfter(HEALTH_CLASS, "OnUpdateHealthBarVisibility", function(controller) Try("health", Visibility, controller) end)
end

function Mark.Update()
    local hold = Wanted() and s_Key == HEALTH
    if hold == s_Holding then return end
    s_Holding = hold
    Try("health refresh", Refresh)
end

function Mark.Reset()
    s_Holding = false
    if not Session.IsLoaded() then s_Health = nil end
    s_Marked = nil
    s_Alpha = 0
end

function Mark.Shutdown()
    if s_Holding then
        s_Holding = false
        Try("health refresh", Refresh)
    end
    s_Health = nil
    WorldFx.Remove(PAINTER)
end

return Mark
