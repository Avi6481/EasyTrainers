local Safe = require("Core/Safe")
local Notify = require("Utils/Notify")
local Teleport = require("Utils/Teleport")
local Effects = require("Features/Misc/Vision/Effects")
local Filters = require("Features/Misc/Vision/Filters")
local Lens = require("Features/Misc/Vision/Lens")
local Camera = require("Features/Misc/Vision/Camera")

local Vision = {
    Night = false,
    Bright = false,
    Look = "None",
    Fun = "None",
    Tint = "Off",
    TintColor = { R = 1, G = 1, B = 1, A = 1 },
    TintStrength = 20,
    Scanlines = 0,
    Vignette = 0,
    Lens = "None",
    LensStrength = 100,
    Fov = false,
    FovValue = 90
}

Vision.Looks = { "None", "Faded", "HighContrast", "Cold", "Vivid", "Neon", "AcidGreen", "ArGame", "Overclock" }
Vision.Funs = { "None", "Sick", "Berserk", "Glitch", "Camera" }
Vision.Tints = Filters.Tints
Vision.Lenses = Lens.Names

local DEFAULTS = {
    Night = false,
    Bright = false,
    Look = "None",
    Fun = "None",
    Tint = "Off",
    TintStrength = 20,
    Scanlines = 0,
    Vignette = 0,
    Lens = "None",
    LensStrength = 100,
    Fov = false,
    FovValue = 90
}

local LOOK_EFFECTS = {
    Faded = "falling",
    HighContrast = "micro_generator",
    Cold = "blood_pump",
    Vivid = "status_drugged_low",
    Neon = "status_drugged_heavy",
    AcidGreen = "status_doused_with_acid",
    ArGame = "ar_game_screen_fx",
    Overclock = "perk_overclock"
}

-- tipsy, drunk, wasted and dizzy showed nothing: the game's drunk files are only colour fringes and extra motion blur,
-- the level 1 and 2 particle files are empty
local FUN_EFFECTS = {
    Sick = "status_poisoned",
    Berserk = "berserk",
    Glitch = "transition_glitch_loop",
    Camera = "camera_mask"
}

local ACID = "status_doused_with_acid"
local SNEAK = "stealth_mode"

local TICK = 0.25
local FOV_TICK = 0.1
local JUMP = 80
local SETTLE = 2

local s_NextTick = 0
local s_Last = nil
local s_FreshAt = nil

local function Position(player)
    local position = Safe.Call(function() return player:GetWorldPosition() end)
    if not position then return nil end
    return { x = position.x, y = position.y, z = position.z }
end

local function Far(first, second)
    if not first or not second then return false end
    local dx, dy, dz = first.x - second.x, first.y - second.y, first.z - second.z
    return ((dx * dx) + (dy * dy) + (dz * dz)) > (JUMP * JUMP)
end

local function Heard(_, spot)
    if Far(spot, s_Last) then s_FreshAt = os.clock() + SETTLE end
    s_Last = { x = spot.x, y = spot.y, z = spot.z }
end

local function Wanted()
    if Vision.Night or Vision.Bright or Vision.Fov then return true end
    if LOOK_EFFECTS[Vision.Look] or FUN_EFFECTS[Vision.Fun] then return true end
    return Vision.Lens ~= "None"
end

local function WatchJumps(player, now)
    local here = Position(player)
    if Far(here, s_Last) then s_FreshAt = now + SETTLE end
    s_Last = here

    if s_FreshAt and now >= s_FreshAt then
        s_FreshAt = nil
        -- kill them before Sync plays them again, just forgetting stacked a new copy on the old ones after every 80 m jump
        Effects.Clear()
    end
end

local function Sync(player)
    Effects.Follow(player)
    -- noctovision_mode never showed, its only track is a particle whose alpha curve is empty in the game file,
    -- so night vision is the acid green look plus the sneak brightness
    Effects.Set(1, Vision.Night and ACID or nil)
    Effects.Set(2, (Vision.Night or Vision.Bright) and SNEAK or nil)
    Effects.Set(3, LOOK_EFFECTS[Vision.Look])
    Effects.Set(4, FUN_EFFECTS[Vision.Fun])
end

function Vision.ResetAll()
    for key, value in pairs(DEFAULTS) do Vision[key] = value end
    Notify.Success(L("notify.misc.vision.reset"))
end

function Vision.Initialize()
    Teleport.Listen(Heard)
end

function Vision.Update(player)
    local now = os.clock()
    if now < s_NextTick then return end
    s_NextTick = now + (Vision.Fov and FOV_TICK or TICK)
    if not Wanted() and not Effects.Any() and not Camera.Applied() and not Lens.Shown() then
        s_Last = nil
        return
    end

    WatchJumps(player, now)
    Sync(player)
    Camera.Step(player, Vision.Fov, Vision.FovValue, now)
    Lens.Update(Vision.Lens, (tonumber(Vision.LensStrength) or 0) / 100, now)
end

function Vision.Draw()
    Filters.Draw(Vision)
end

function Vision.Reset()
    Effects.Drop()
    Camera.Drop()
    Lens.Reset()
    s_NextTick = 0
    s_Last = nil
    s_FreshAt = nil
end

function Vision.Shutdown()
    Vision.Reset()
end

return Vision
