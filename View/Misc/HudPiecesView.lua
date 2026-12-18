local Ref = require("Core/Ref")
local Submenu = require("Navigation/Submenu")
local Widgets = require("Widgets/Widgets")
local HudPieces = require("Data/HudPieces")
local Pieces = require("Features/Misc/Hud/Pieces")
local Mark = require("Features/Misc/Hud/Mark")
local Commands = require("Features/Misc/Hud/Commands")

local HudPiecesView = {}

local KEY = "misc.hud."
local PIECE = KEY .. "piece."

local s_Refs = {}
local s_Menus = {}

HudPiecesView.Groups = {}

local function Field(key, field)
    return Ref.New(function() return Pieces.Setting(key)[field] end, function(value) Pieces.Set(key, field, value) end)
end

local function RefsOf(key)
    local refs = s_Refs[key]
    if refs then return refs end

    refs = { Hide = Field(key, "Hide"), X = Field(key, "X"), Y = Field(key, "Y"), Size = Field(key, "Size"), Opacity = Field(key, "Opacity") }
    s_Refs[key] = refs
    return refs
end

local function Slider(name, ref, range, format)
    Widgets.SliderInt(L(PIECE .. name .. ".label"), ref, range.Min, range.Max, 5, format)
end

local function PieceView(key)
    local refs = RefsOf(key)
    local ranges = Pieces.Ranges
    Mark.Want(key)

    Widgets.Toggle(L(KEY .. "pieces." .. key .. ".hide.label"), refs.Hide)
    Widgets.Tip(L(PIECE .. "hide.tip"))
    Slider("x", refs.X, ranges.X, "%d")
    Slider("y", refs.Y, ranges.Y, "%d")
    Slider("size", refs.Size, ranges.Size, "%d%%")
    Slider("opacity", refs.Opacity, ranges.Opacity, "%d%%")
    Widgets.Tip(L(PIECE .. "opacity.tip"))
    if Widgets.Button(L(PIECE .. "reset.label")) then Commands.ResetPiece(key) end
    Widgets.Tip(L(PIECE .. "reset.tip"))
end

local function Badge(key)
    local settings = Pieces.Setting(key)
    if settings.Hide then return L(PIECE .. "hidden") end
    if Pieces.Changed(key) then return L(PIECE .. "changed") end
    return nil
end

local function GroupView(group)
    for _, piece in ipairs(HudPieces.List) do
        if piece.Group == group then
            Widgets.SubmenuButton(L(KEY .. "pieces." .. piece.Key .. ".label"), s_Menus[piece.Key], Badge(piece.Key))
            Widgets.Tip(L(PIECE .. "tip"))
            if Widgets.Selected() then Mark.Want(piece.Key) end
        end
    end
end

for _, piece in ipairs(HudPieces.List) do
    local key = piece.Key
    s_Menus[key] = Submenu.Create(KEY .. "pieces." .. key .. ".label", function() PieceView(key) end)
end

for _, group in ipairs(HudPieces.Groups) do
    HudPiecesView.Groups[group] = Submenu.Create(KEY .. "groups." .. group .. ".label", function() GroupView(group) end)
end

return HudPiecesView
