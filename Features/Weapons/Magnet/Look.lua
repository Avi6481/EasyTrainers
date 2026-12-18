local Draw = require("Core/Draw")
local Math = require("Utils/Math")
local GunBeam = require("Features/Weapons/GunBeam")
local Field = require("Features/Weapons/Magnet/Field")

local Look = {}

local PARTS = GunBeam.Parts
local WHITE = Draw.RGBA(255, 255, 255, 255)
local PI = math.pi
local TAU = math.pi * 2
local SIXTH = 1.0471976
local MOST_TETHERS = 10
local LOBES = 6
local LOBE_STEPS = 12

local function Stream(from, field, bright)
    local at = Field.At
    local span = Field.Sub(at, from)
    GunBeam.Stroke(from, at, 9, field, 0.1)
    GunBeam.Stroke(from, at, 2.5, bright, 0.5)
    local speed = Field.Repel and 3.5 or 1.2
    for pulse = 0, 3 do
        local along = Field.Fract(Field.Clock * speed + 0.25 * pulse)
        GunBeam.Stroke(Field.Along(from, span, along), Field.Along(from, span, math.min(1, along + 0.06)), 6, field, 0.8 * math.sin(along * PI))
    end
end

local function Tethers(field, bright)
    local at = Field.At
    local shown = 0
    for _, thing in ipairs(Field.Things) do
        if shown >= MOST_TETHERS then return end
        local from = thing.Shown
        local span = Field.Sub(at, from)
        if Field.Length(span) > 1.2 then
            GunBeam.Stroke(from, at, 2, field, 0.18)
            for pulse = 0, 2 do
                local along = Field.Fract(Field.Clock * 0.9 + thing.Seed + 0.3333333 * pulse)
                GunBeam.Stroke(Field.Along(from, span, along), Field.Along(from, span, math.min(1, along + 0.08)), 4, bright, 0.7 * math.sin(along * PI))
            end
            shown = shown + 1
        end
    end
end

local function Lobes(unit, field)
    local at = Field.At
    local reach = 1.3 + (Field.Glow + Field.Burst * 3) * 1.6 + 0.12 * math.sin(Field.Clock * 2.5)
    local width = Math.Clamp(0.04 * unit, 1.2, 6)
    local flow = Field.Clock * 6
    if Field.Repel then flow = -flow end
    local eye, ahead = GunBeam.Eye(), GunBeam.Ahead()
    local depth = Field.Dot(Field.Sub(at, eye), ahead)
    for lobe = 0, LOBES - 1 do
        local phi = SIXTH * lobe + Field.Clock * 0.7
        local sideX, sideY = math.cos(phi), math.sin(phi)
        local lastX, lastY = nil, nil
        for step = 0, LOBE_STEPS do
            local theta = 0.25 + 2.6415927 * step / LOBE_STEPS
            local s = math.sin(theta)
            local r = reach * s * s
            local point = { x = at.x + sideX * r * s, y = at.y + sideY * r * s, z = at.z + r * math.cos(theta) }
            local x, y = GunBeam.Point(point)
            if lastX and x then
                local glow = 0.5 + 0.5 * math.sin(theta * 4 - flow)
                local shade = Field.Dot(Field.Sub(point, eye), ahead) > depth and 0.45 or 1
                GunBeam.Flat(lastX, lastY, x, y, width, field, (0.18 + 0.42 * glow) * shade)
            end
            lastX, lastY = x, y
        end
    end
end

local function Heart(x, y, unit, field, bright)
    local pulse = 0.5 + 0.5 * math.sin(Field.Clock * 5)
    local r = math.max((Field.Glow + Field.Burst * 3) * unit, 6)
    local fill = 0.5 - 0.32 * Math.Clamp(Field.Burst, 0, 1)
    GunBeam.Dot(x, y, r * 2.6, field, 0.07 + 0.04 * pulse)
    GunBeam.Dot(x, y, r * 1.6, field, 0.14)
    GunBeam.Dot(x, y, r, field, fill)
    GunBeam.Dot(x, y, math.max(r * 0.42, 3), bright, 0.92)
    GunBeam.Arc(x, y, r, 0, TAU, 24, Math.Clamp(r * 0.06, 1.5, 5), bright, 0.35 + 0.25 * pulse)
end

function Look.Paint(project, _, height)
    if not Field.At or not GunBeam.Begin(project, height) then return end
    local x, y = GunBeam.Point(Field.At)
    if not x then return end
    local unit = GunBeam.Scale(Field.At)
    if unit < 0.5 then return end

    local heat = Math.Clamp(Field.Burst, 0, 1)
    local inner = GunBeam.Shade(PARTS.Inner)
    local field = GunBeam.Mix(GunBeam.Shade(PARTS.Main), inner, heat * 0.6)
    local bright = GunBeam.Mix(inner, WHITE, heat)
    if Field.Muzzle then Stream(Field.Muzzle, field, bright) end
    Tethers(field, bright)
    Lobes(unit, field)
    Heart(x, y, unit, field, bright)
end

return Look
