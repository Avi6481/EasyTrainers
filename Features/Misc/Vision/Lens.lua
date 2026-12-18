local Logger = require("Core/Logger")
local Safe = require("Core/Safe")
local Hud = require("Utils/Hud")

local Lens = {}

Lens.Names = { "None", "OldTv", "Kiroshi", "Binoculars", "Cracked", "Static", "RedGlitch" }

local PHOTO = "base\\gameplay\\gui\\fullscreen\\photo_mode\\frame\\"

local LENSES = {
    OldTv = { Atlas = PHOTO .. "oldtv_frame.inkatlas", Part = "frameCenterImage" },
    Kiroshi = { Atlas = PHOTO .. "kiroshi_blue_01_frame.inkatlas", Part = "frame" },
    Binoculars = { Atlas = "base\\gameplay\\devices\\binoculars\\binoculars_frame.inkatlas", Part = "all", Dark = true },
    Cracked = { Atlas = PHOTO .. "dead_broken_01.inkatlas", Part = "frame" },
    Static = { Atlas = PHOTO .. "interference_signal01.inkatlas", Part = "frame", Moves = true },
    RedGlitch = { Atlas = PHOTO .. "glitch_frame02.inkatlas", Part = "frame" }
}

local MIRRORS = { "NoMirror", "Both", "Horizontal", "Vertical" }

local NAME = "EasyTrainerVisionLens"
local MARGIN = -10
local FLIP_TIME = 0.5
local RETRY = 1

local s_Image = nil
local s_Parent = nil
local s_Shown = nil
local s_Strength = nil
local s_Flip = 1
local s_FlipAt = nil
local s_RetryAt = 0
local s_Failed = false
local s_Broken = nil

local function Detach(image, parent)
    if parent and Safe.Call(function() parent:RemoveChild(image) return true end) then return end
    Safe.Call(function() image:GetParentWidget():RemoveChild(image) end)
end

function Lens.Remove()
    local image, parent = s_Image, s_Parent
    s_Image, s_Parent, s_Shown, s_Strength, s_FlipAt = nil, nil, nil, nil, nil
    if image then Detach(image, parent) end
end

local function Alive()
    return Safe.Call(function() return s_Image:GetParentWidget() ~= nil end) == true
end

local function Atlas(path)
    if ResRef and ResRef.FromString then return ResRef.FromString(path) end
    return path
end

local function Fill(image, lens)
    image:SetName(CName.new(NAME))
    image:SetAnchor(inkEAnchor.Fill)
    image:SetMargin(MARGIN, MARGIN, MARGIN, MARGIN)
    image:SetInteractive(false)
    image:SetAtlasResource(Atlas(lens.Atlas))
    image:SetTexturePart(CName.new(lens.Part))
    if lens.Dark then image:SetTintColor(0, 0, 0, 255) end
    image:SetOpacity(0)
    image:Reparent(s_Parent, -1)
end

local function Build(key, lens)
    local window = Hud.Window()
    if not window then return end

    local image = Safe.Call(function() return inkImage.new() end)
    if not image then return end
    s_Image, s_Parent = image, window

    local ok, err = pcall(Fill, image, lens)
    if not ok then
        if not s_Failed then
            s_Failed = true
            Logger.Log("Vision lens failed: " .. tostring(err))
        end
        s_Broken = key
        Lens.Remove()
        return
    end

    s_Shown = key
    s_Strength = nil
    s_Flip = 1
    s_FlipAt = nil
end

local function Flip(now)
    if s_FlipAt and now >= s_FlipAt and now - s_FlipAt < FLIP_TIME then return end
    s_FlipAt = now
    s_Flip = (s_Flip % #MIRRORS) + 1
    local mirror = MIRRORS[s_Flip]
    Safe.Call(function() s_Image:SetBrushMirrorType(inkBrushMirrorType[mirror]) end)
end

function Lens.Shown()
    return s_Image ~= nil
end

function Lens.Update(key, strength, now)
    local lens = LENSES[key]
    if not lens or strength <= 0 or Hud.Loading() then
        if s_Image then Lens.Remove() end
        return
    end

    if s_Image and (s_Shown ~= key or not Alive()) then Lens.Remove() end
    if not s_Image then
        if now < s_RetryAt or s_Broken == key then return end
        s_RetryAt = now + RETRY
        Build(key, lens)
        if not s_Image then return end
    end

    if s_Strength ~= strength then
        s_Strength = strength
        local opacity = math.max(0, math.min(1, strength))
        Safe.Call(function() s_Image:SetOpacity(opacity) end)
    end
    if lens.Moves then Flip(now) end
end

function Lens.Reset()
    Lens.Remove()
    s_RetryAt = 0
    s_Broken = nil
end

return Lens
