local Logger = require("Core/Logger")
local Safe = require("Core/Safe")
local Session = require("Core/Session")
local Hud = require("Utils/Hud")
local Math = require("Utils/Math")
local HudPieces = require("Data/HudPieces")
local Theme = require("Features/Misc/Hud/Theme")
local Slots = require("Features/Misc/Hud/Slots")
local Effects = require("Features/Misc/Hud/Effects")

local Pieces = {
    Pieces = {}
}

Pieces.Ranges = {
    X = { Min = -2000, Max = 2000, Stock = 0 },
    Y = { Min = -1200, Max = 1200, Stock = 0 },
    Size = { Min = 25, Max = 300, Stock = 100 },
    Opacity = { Min = 5, Max = 100, Stock = 100 }
}

local FIELDS = { "X", "Y", "Size", "Opacity" }
local DEFAULT = { Hide = false, X = 0, Y = 0, Size = 100, Opacity = 100 }
local PHONE_ICON = "phone_icon_slot"
local IMAGE_CLASS = "inkImageWidget"
local BASE_WINDOW = "Base Window"
local KEEP_INTERVAL = 0.25
local FX_INTERVAL = 0.04
local FIND_BUDGET = 80
local FIND_DEPTH = 9
local FIND_SOON = 1
local FIND_MIN = 1
local FIND_MAX = 15
local OPACITY_SLACK = 0.005
local SCALE_SLACK = 0.0005
local MARKER_SLACK = 0.01
local ICON_SLACK = 1
local REFERENCE_LEFT = 1280
local REFERENCE_RIGHT = 2560
local REFERENCE_TOP = 720
local REFERENCE_BOTTOM = 1440

local Try = Safe.Tracker("HUD pieces ")

local s_Entries = {}
local s_ByKey = {}
local s_Images = {}
local s_Names = {}
local s_Seen = {}
local s_Icon = nil
local s_Checked = nil
local s_Possessed = false
local s_FxOn = false
local s_FxPainted = false
local s_FxState = {}
local s_MixOn = false
local s_Mix = { 1, 1, 1 }
local s_NextFx = 0
local s_NextKeep = 0
local s_FindAt = 0
local s_FindWait = 0
local s_Walk = nil
local s_Logged = nil

for _, piece in ipairs(HudPieces.List) do
    local first = piece.Images[1]
    local corner = first:sub(-5) == "_slot" and first ~= PHONE_ICON
    local entries = {}
    for _, image in ipairs(piece.Images) do
        local marker = image:sub(-7) == "_marker"
        local entry = {
            Key = piece.Key,
            Image = image,
            Marker = marker,
            Inside = marker or image:sub(-5) == "_slot",
            Corner = corner,
            Box = piece.Box,
            Unit = 1,
            Touched = false,
            Tinted = false
        }
        table.insert(s_Entries, entry)
        table.insert(entries, entry)
        s_Images[image] = true
        if image == PHONE_ICON then s_Icon = entry end
    end
    s_ByKey[piece.Key] = entries
    s_Seen[piece.Key] = { Hide = false, X = 0, Y = 0, Size = 100, Opacity = 100 }
end

local function ImageName(image)
    local name = s_Names[image]
    if not name then
        name = CName.new(image)
        s_Names[image] = name
    end
    return name
end

local function Clean()
    if type(Pieces.Pieces) ~= "table" then Pieces.Pieces = {} end
    local all = Pieces.Pieces
    for key, saved in pairs(all) do
        if not s_ByKey[key] or type(saved) ~= "table" then
            all[key] = nil
        else
            saved.Hide = saved.Hide == true
            for _, field in ipairs(FIELDS) do saved[field] = Math.InRange(Pieces.Ranges[field], saved[field], true) end
        end
    end
    s_Checked = all
end

function Pieces.Setting(key)
    if Pieces.Pieces ~= s_Checked then Clean() end
    return Pieces.Pieces[key] or DEFAULT
end

local function Changed(settings)
    return settings.Hide or settings.X ~= 0 or settings.Y ~= 0 or settings.Size ~= 100 or settings.Opacity ~= 100
end

function Pieces.Changed(key)
    return Changed(Pieces.Setting(key))
end

function Pieces.Set(key, field, value)
    if not s_ByKey[key] then return end
    local current = Pieces.Setting(key)
    if field == "Hide" then
        value = value == true
    else
        value = Math.InRange(Pieces.Ranges[field], value, true)
    end
    if current[field] == value then return end

    if current == DEFAULT then
        current = { Hide = false, X = 0, Y = 0, Size = 100, Opacity = 100 }
        Pieces.Pieces[key] = current
    end
    current[field] = value
end

function Pieces.ResetPiece(key)
    if Pieces.Pieces ~= s_Checked then Clean() end
    Pieces.Pieces[key] = nil
end

function Pieces.ResetAll()
    if Pieces.Pieces ~= s_Checked then Clean() end
    for key in pairs(Pieces.Pieces) do Pieces.Pieces[key] = nil end
end

function Pieces.ChangedIn(group)
    local count = 0
    for _, piece in ipairs(HudPieces.List) do
        if piece.Group == group and Pieces.Changed(piece.Key) then count = count + 1 end
    end
    return count
end

local function MoveOf(entry)
    local settings = Pieces.Setting(entry.Key)
    local x, y = settings.X, settings.Y
    if not entry.Marker or not s_Icon then return x, y end
    if entry.Key == s_Icon.Key then x, y = 0, 0 end
    local icon = Pieces.Setting(s_Icon.Key)
    return x - icon.X, y - icon.Y
end

local function Wanted(entry)
    if entry.Marker then
        local x, y = MoveOf(entry)
        return x ~= 0 or y ~= 0
    end
    local changed = Changed(Pieces.Setting(entry.Key))
    if entry.Inside then return changed end
    return changed or s_MixOn or s_FxOn
end

local function Tint(r, g, b, a)
    return HDRColor.new({ Red = r, Green = g, Blue = b, Alpha = a })
end

local function MoveMarker(marker, x, y)
    local was = marker:GetTranslation()
    if math.abs(was.X - x) < MARKER_SLACK and math.abs(was.Y - y) < MARKER_SLACK then return end
    marker:SetTranslation(Hud.Vector(x, y))

    local phone = marker:GetParentWidget()
    if not phone or not phone:IsA("inkCompoundWidget") then return end
    local icon = phone:GetWidgetByPathName(ImageName(PHONE_ICON))
    if not icon then return end

    local spot = phone:GetChildPosition(marker)
    local at = icon:GetTranslation()
    if math.abs(at.X - spot.X - was.X) < ICON_SLACK and math.abs(at.Y - spot.Y - was.Y) < ICON_SLACK then
        icon:SetTranslation(Hud.Vector(spot.X + x, spot.Y + y))
    end
end

local function Follow(entry, widget)
    entry.Unit = Hud.UnitOf(widget)
    if not entry.Corner then return end
    local scale = widget:GetScale()
    if math.abs(scale.X - entry.ScaleSet) > SCALE_SLACK then
        entry.BaseScaleX, entry.BaseScaleY = scale.X, scale.Y
        entry.ScaleSet = scale.X
    end
end

local function Capture(entry, widget)
    local move = widget:GetTranslation()
    local scale = widget:GetScale()
    local tint = widget:GetTintColor()
    local pivot = widget:GetRenderTransformPivot()
    entry.BaseX, entry.BaseY = move.X, move.Y
    entry.BaseScaleX, entry.BaseScaleY = scale.X, scale.Y
    entry.ScaleSet = scale.X
    entry.BaseOpacity = widget:GetOpacity()
    entry.OpacitySet, entry.OpacityRead = entry.BaseOpacity, entry.BaseOpacity
    entry.BaseTint = { tint.Red, tint.Green, tint.Blue, tint.Alpha }
    entry.Unit = Hud.UnitOf(widget)
    entry.PivotX, entry.PivotY = pivot.X, pivot.Y
    if entry.Corner and not entry.Inside then widget:SetRenderTransformPivot(Hud.Vector(0, 0)) end
    entry.Tinted = false
    entry.Touched = true
end

local function Write(entry)
    local widget = entry.Widget
    if not entry.Touched then
        Capture(entry, widget)
    else
        local current = widget:GetOpacity()
        if math.abs(current - entry.OpacitySet) > OPACITY_SLACK and math.abs(current - entry.OpacityRead) > OPACITY_SLACK then
            entry.BaseOpacity = current
        end
        if entry.Inside then Follow(entry, widget) end
    end

    local goalX, goalY = MoveOf(entry)
    if entry.Marker then
        MoveMarker(widget, entry.BaseX + (goalX / entry.Unit), entry.BaseY + (goalY / entry.Unit))
        return
    end

    local settings = Pieces.Setting(entry.Key)
    local factor = settings.Size / 100
    local opacity = 0
    if not settings.Hide then opacity = entry.BaseOpacity * settings.Opacity * Effects.Level() / 100 end
    local jumpX, jumpY = 0, 0
    if not entry.Inside then jumpX, jumpY = Effects.Jitter() end

    widget:SetTranslation(Hud.Vector(entry.BaseX + ((goalX + jumpX) / entry.Unit), entry.BaseY + ((goalY + jumpY) / entry.Unit)))
    widget:SetScale(Hud.Vector(entry.BaseScaleX * factor, entry.BaseScaleY * factor))
    entry.ScaleSet = entry.BaseScaleX * factor
    widget:SetOpacity(opacity)
    entry.OpacitySet = opacity
    entry.OpacityRead = widget:GetOpacity()

    if not entry.Inside and (Effects.Tinting() or s_MixOn) then
        local mix = s_MixOn and s_Mix or nil
        widget:SetTintColor(Tint(Effects.Colour(entry.Box, entry.BaseTint, mix, s_Possessed)))
        entry.Tinted = true
    elseif entry.Tinted then
        local base = entry.BaseTint
        widget:SetTintColor(Tint(base[1], base[2], base[3], base[4]))
        entry.Tinted = false
    end
end

local function Restore(entry)
    local widget = entry.Widget
    entry.Touched = false
    if entry.Marker then
        MoveMarker(widget, entry.BaseX, entry.BaseY)
        return
    end
    if entry.Inside then Follow(entry, widget) end

    widget:SetTranslation(Hud.Vector(entry.BaseX, entry.BaseY))
    widget:SetScale(Hud.Vector(entry.BaseScaleX, entry.BaseScaleY))
    widget:SetOpacity(entry.BaseOpacity)
    if entry.Corner and not entry.Inside then widget:SetRenderTransformPivot(Hud.Vector(entry.PivotX, entry.PivotY)) end
    if entry.Tinted then
        local base = entry.BaseTint
        widget:SetTintColor(Tint(base[1], base[2], base[3], base[4]))
        entry.Tinted = false
    end
end

local function Put(entry)
    Try("write", Write, entry)
end

local function PutBack(entry)
    if not entry.Touched then return end
    if not Hud.Alive(entry.Widget) then
        if entry.Widget == nil then entry.Touched = false end
        return
    end
    Try("restore", Restore, entry)
end

local function SetExact(entry, widget)
    if entry.Exact or widget == nil then return end
    entry.Exact = widget
    s_Walk.Left = s_Walk.Left - 1
end

local function CollectInside(slot)
    local phone = slot:GetParentWidget()
    if not phone or not phone:IsA("inkCompoundWidget") then return end
    for _, entry in ipairs(s_Entries) do
        if entry.Inside and not entry.Exact then
            if entry == s_Icon then
                SetExact(entry, Hud.Inner(slot))
            else
                SetExact(entry, phone:GetWidgetByPathName(ImageName(entry.Image)))
            end
        end
    end
end

local function Candidate(name)
    if s_Images[name] then return true end
    for _, entry in ipairs(s_Entries) do
        if not entry.Loose and name:find(entry.Image, 1, true) then return true end
    end
    return false
end

local function Match(widget, name)
    local known = s_Images[name] == true
    for _, entry in ipairs(s_Entries) do
        if name == entry.Image then
            SetExact(entry, widget)
        elseif not known and not entry.Loose and name:find(entry.Image, 1, true) then
            entry.Loose = widget
        end
    end
end

local function Visit(widget, depth, stack)
    local name = Game.NameToString(widget:GetName())
    if name == PHONE_ICON then
        CollectInside(widget)
        return
    end
    if name == BASE_WINDOW then depth = FIND_DEPTH + 1 end
    if Candidate(name) and Game.NameToString(widget:GetClassName()) == IMAGE_CLASS then Match(widget, name) end
    if depth <= 0 or not widget:IsA("inkCompoundWidget") then return end

    for index = widget:GetNumChildren() - 1, 0, -1 do
        local child = widget:GetWidgetByIndex(index)
        if child then table.insert(stack, { child, depth - 1 }) end
    end
end

local function StartFind()
    local now = os.clock()
    if s_Walk or now < s_FindAt then return end
    s_FindWait = Math.Clamp(s_FindWait * 2, FIND_MIN, FIND_MAX)
    s_FindAt = now + s_FindWait

    local root, window = Hud.Root()
    if not root then return end
    for _, entry in ipairs(s_Entries) do
        entry.Exact = nil
        entry.Loose = nil
    end
    s_Walk = { Stack = { { root, window and (FIND_DEPTH + 1) or FIND_DEPTH } }, Left = #s_Entries }
end

local function Report()
    local found, missing = 0, {}
    for _, piece in ipairs(HudPieces.List) do
        local alive = false
        for _, entry in ipairs(s_ByKey[piece.Key]) do
            if Hud.Alive(entry.Widget) then alive = true end
        end
        if alive then
            found = found + 1
        else
            table.insert(missing, piece.Key)
        end
    end

    local text = "HUD pieces found " .. found .. " of " .. #HudPieces.List .. ", not on screen now: " .. (#missing > 0 and table.concat(missing, " ") or "none")
    if text == s_Logged then return end
    s_Logged = text
    Logger.Log(text)
end

local function Assign()
    for _, entry in ipairs(s_Entries) do
        if not Hud.Alive(entry.Widget) then
            local before = entry.Widget
            entry.Widget = entry.Exact
            if not Hud.Alive(entry.Widget) then entry.Widget = entry.Loose end
            -- keep the old widget when nothing new turns up, it can come back into the tree with our changes still on it
            if not Hud.Alive(entry.Widget) and before ~= nil then entry.Widget = before end
            if entry.Widget ~= before then entry.Touched = false end
            if Hud.Alive(entry.Widget) and Wanted(entry) then Put(entry) end
        end
        entry.Exact = nil
        entry.Loose = nil
    end
    Report()
end

local function StepFind()
    local walk = s_Walk
    if not walk then return end

    local stack = walk.Stack
    local budget = FIND_BUDGET
    while budget > 0 and #stack > 0 and walk.Left > 0 do
        local item = table.remove(stack)
        Try("find", Visit, item[1], item[2], stack)
        budget = budget - 1
    end
    if #stack > 0 and walk.Left > 0 then return end

    s_Walk = nil
    Assign()
end

local function Place(entry)
    if not Wanted(entry) then
        PutBack(entry)
        return
    end
    if not Hud.Alive(entry.Widget) then
        -- only forget a piece that's really gone, one that just left the tree can come back still wearing our changes
        -- forget it then and Write takes our own move and size as its normal ones, so they stick
        if entry.Widget == nil then entry.Touched = false end
        s_FindAt = math.min(s_FindAt, os.clock() + FIND_SOON)
        StartFind()
        return
    end
    Put(entry)
end

local function PlaceAll()
    for _, entry in ipairs(s_Entries) do Place(entry) end
end

local function Changes()
    for _, piece in ipairs(HudPieces.List) do
        local key = piece.Key
        local settings = Pieces.Setting(key)
        local seen = s_Seen[key]
        if seen.Hide ~= settings.Hide or seen.X ~= settings.X or seen.Y ~= settings.Y or seen.Size ~= settings.Size or seen.Opacity ~= settings.Opacity then
            seen.Hide, seen.X, seen.Y, seen.Size, seen.Opacity = settings.Hide, settings.X, settings.Y, settings.Size, settings.Opacity
            s_FindWait = 0
            for _, entry in ipairs(s_Entries) do
                if entry.Key == key or entry.Marker then Place(entry) end
            end
        end
    end
end

local function ReadMix()
    local was = s_MixOn
    local r, g, b = nil, nil, nil
    local slot = Theme.SlotInUse()
    if slot > 0 and Effects.Mode() == 0 and not s_Possessed then r, g, b = Slots.MixTint(slot) end

    s_MixOn = r ~= nil
    if not was and not s_MixOn then return end
    if was and s_MixOn and s_Mix[1] == r and s_Mix[2] == g and s_Mix[3] == b then return end

    if s_MixOn then s_Mix[1], s_Mix[2], s_Mix[3] = r, g, b end
    PlaceAll()
end

local function WatchEffects()
    local mode, effect, cycle = Effects.RgbMode, Effects.Effect, Effects.RgbCycle
    if mode == s_FxState[1] and effect == s_FxState[2] and cycle == s_FxState[3] then return end
    s_FxState[1], s_FxState[2], s_FxState[3] = mode, effect, cycle
    s_FindWait = 0
    s_NextFx = 0
    Effects.Wake()
end

local function ClearFx()
    s_FxPainted = false
    Effects.Clear()
    for _, entry in ipairs(s_Entries) do
        if Wanted(entry) then
            if Hud.Alive(entry.Widget) then Put(entry) end
        else
            PutBack(entry)
        end
    end
end

local function Fx(now)
    if not s_FxOn then
        if s_FxPainted then ClearFx() end
        return
    end
    if now < s_NextFx then return end
    s_NextFx = now + FX_INTERVAL
    s_FxPainted = true

    Effects.Read(now, s_Possessed)
    for _, entry in ipairs(s_Entries) do
        if Hud.Alive(entry.Widget) then Put(entry) end
    end
end

local function Keep()
    local missing = false
    for _, entry in ipairs(s_Entries) do
        if Wanted(entry) then
            if Hud.Alive(entry.Widget) then
                Put(entry)
            else
                if entry.Widget == nil then entry.Touched = false end
                missing = true
            end
        elseif entry.Touched and not s_FxOn then
            PutBack(entry)
        end
    end
    if missing then StartFind() end
end

function Pieces.Update()
    local now = os.clock()
    s_Possessed = Theme.Possessed()
    s_FxOn = Effects.On(s_Possessed)

    WatchEffects()
    ReadMix()
    Changes()
    Fx(now)
    if now >= s_NextKeep then
        s_NextKeep = now + KEEP_INTERVAL
        Keep()
    end
    StepFind()
end

local function UsualBox(entry)
    local settings = Pieces.Setting(entry.Key)
    local scale, left, up = Hud.Reference()
    local box = entry.Box
    local middleX, middleY = box[1] + (box[3] * 0.5), box[2] + (box[4] * 0.5)
    local x, y = (box[1] * scale) + left, (box[2] * scale) + up
    if not entry.Inside then
        if middleX < REFERENCE_LEFT then x = x - left end
        if middleX > REFERENCE_RIGHT then x = x + left end
        if middleY < REFERENCE_TOP then y = y - up end
        if middleY > REFERENCE_BOTTOM then y = y + up end
    end

    local width, height = box[3] * scale, box[4] * scale
    local factor = settings.Size / 100
    local pivot = entry.Corner and 0 or 0.5
    return {
        X = x + (settings.X * scale) + (width * pivot * (1 - factor)),
        Y = y + (settings.Y * scale) + (height * pivot * (1 - factor)),
        W = width * factor,
        H = height * factor
    }
end

function Pieces.Box(key, fresh)
    local entries = s_ByKey[key]
    if not entries then return nil, false end

    local first = entries[1]
    if not Hud.Alive(first.Widget) then
        if fresh then
            s_FindWait = 0
            s_FindAt = math.min(s_FindAt, os.clock())
        end
        StartFind()
    end
    for _, entry in ipairs(entries) do
        if entry.Inside == first.Inside and not entry.Marker and entry.Widget ~= nil then
            local widget = entry.Widget
            if entry.Inside and entry.Corner then widget = Hud.Inner(widget) end
            local box = Hud.ScreenBox(widget)
            if box then return box, true end
        end
    end
    return UsualBox(first), false
end

local function RestoreAll()
    for _, entry in ipairs(s_Entries) do PutBack(entry) end
end

local function Forget()
    for _, entry in ipairs(s_Entries) do
        entry.Widget = nil
        entry.Exact = nil
        entry.Loose = nil
        entry.Touched = false
        entry.Tinted = false
    end
    for _, seen in pairs(s_Seen) do
        seen.Hide, seen.X, seen.Y, seen.Size, seen.Opacity = false, 0, 0, 100, 100
    end
    s_Walk = nil
    s_FindAt = 0
    s_FindWait = 0
    s_NextFx = 0
    s_NextKeep = 0
    s_FxPainted = false
    s_FxState = {}
    s_MixOn = false
    s_Logged = nil
    Effects.Clear()
end

function Pieces.Initialize()
    Clean()
    Hud.WatchHosts()
end

function Pieces.Reset()
    RestoreAll()
    Forget()
    if not Session.IsLoaded() then Hud.ForgetHosts() end
end

function Pieces.Shutdown()
    RestoreAll()
    Forget()
    Hud.ForgetHosts()
end

return Pieces
