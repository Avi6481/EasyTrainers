local Colors = require("Utils/Color")
local Math = require("Utils/Math")
local HudColours = require("Data/HudColours")

local Slots = {}

local COUNT = 3
local MIX_SATURATION = 85
local MIX_VALUE = 100
local MIX_MAX = 2.5
local MIX_FLOOR = 0.2
local TOP_FLOOR = 0.1

local function Shade(hue, saturation, value)
    local h = (tonumber(hue) or 0) % 360
    local s = Math.Clamp((tonumber(saturation) or 0) / 100, 0, 1)
    local v = Math.Clamp((tonumber(value) or 0) / 100, 0, 1)
    local r, g, b = Colors.HsvToRgb(h / 360, s, v)
    return Math.Round(r * 255) / 255, Math.Round(g * 255) / 255, Math.Round(b * 255) / 255
end

Slots.Shade = Shade

local function MixDefault()
    local r, g, b = Shade(HudColours.MixHue, MIX_SATURATION, MIX_VALUE)
    return { R = r, G = g, B = b, A = 1 }
end

local function NewSlot(index)
    local stock = HudColours.Slots[index]
    return { Main = stock.Main, Second = stock.Second, Accent = stock.Accent, MixColor = MixDefault(), MixAmount = 0 }
end

Slots.Slots = { NewSlot(1), NewSlot(2), NewSlot(3) }

local s_Checked = nil

local function Pick(value, count, stock)
    value = tonumber(value)
    if not value then return stock end
    return Math.Clamp(math.floor(value + 0.5), 0, count - 1)
end

local function Channel(value)
    return Math.Clamp(tonumber(value) or 1, 0, 1)
end

local function Clean()
    if type(Slots.Slots) ~= "table" then Slots.Slots = {} end
    local all = Slots.Slots
    for index = 1, COUNT do
        local stock = NewSlot(index)
        local slot = all[index]
        if type(slot) ~= "table" then
            all[index] = stock
        else
            slot.Main = Pick(slot.Main, #HudColours.Main, stock.Main)
            slot.Second = Pick(slot.Second, #HudColours.Main, stock.Second)
            slot.Accent = Pick(slot.Accent, #HudColours.Accents, stock.Accent)
            slot.MixAmount = Math.Clamp(Math.Round(tonumber(slot.MixAmount) or 0), 0, 100)
            local mix = slot.MixColor
            if type(mix) ~= "table" then
                slot.MixColor = stock.MixColor
            else
                mix.R, mix.G, mix.B, mix.A = Channel(mix.R), Channel(mix.G), Channel(mix.B), 1
            end
        end
    end
    s_Checked = all
end

function Slots.Get(index)
    if Slots.Slots ~= s_Checked then Clean() end
    return Slots.Slots[Math.Clamp(index, 1, COUNT)]
end

function Slots.Count()
    return COUNT
end

function Slots.Initialize()
    Clean()
end

-- free colours would need hooks, so every main, second and accent combo is a ready-made theme in the archive
-- change the colour lists and the archive has to be rebuilt
function Slots.ThemeOf(index)
    local slot = Slots.Get(index)
    return "EasyHudC" .. slot.Main .. "_" .. slot.Second .. "_" .. slot.Accent
end

function Slots.MainShade(index)
    local hsv = HudColours.Main[Slots.Get(index).Main + 1].Hsv
    return Shade(hsv[1], hsv[2], hsv[3])
end

local function MixChannel(main, target, amount)
    return Math.Clamp((main + ((target - main) * amount)) / math.max(main, MIX_FLOOR), 0, MIX_MAX)
end

function Slots.MixTint(index)
    local slot = Slots.Get(index)
    local amount = slot.MixAmount / 100
    if amount <= 0 then return nil end

    local r, g, b = Slots.MainShade(index)
    local top = math.max(r, g, b, TOP_FLOOR)
    local mix = slot.MixColor
    return MixChannel(r / top, mix.R, amount), MixChannel(g / top, mix.G, amount), MixChannel(b / top, mix.B, amount)
end

return Slots
