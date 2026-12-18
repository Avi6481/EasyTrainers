local Logger = require("Core/Logger")
local Safe = require("Core/Safe")
local Hud = require("Utils/Hud")
local Math = require("Utils/Math")
local Player = require("Utils/Player")
local HudThemes = require("Data/HudThemes")
local Slots = require("Features/Misc/Hud/Slots")
local Effects = require("Features/Misc/Hud/Effects")

local Theme = {
    Theme = "None",
    MenuBackgrounds = 0
}

Theme.Backgrounds = { "tint", "game", "black" }

local NONE = "None"
local JOHNNY = 1
local POSSESSED_FACT = "isPlayerPossessedByJohnny"
local CHECK_INTERVAL = 0.1
local PICK_DELAY = 0.35
local LOAD_DELAY = 0.5
local POSSESSED_DELAY = 1
local BODY_DELAY = 2.5
local SWITCH_GAP = 1

local s_Known = {}
for _, theme in ipairs(HudThemes.List) do s_Known[theme.Id] = theme end

local s_Want = NONE
local s_Shown = nil
local s_Pending = false
local s_Due = 0
local s_SwitchedAt = nil
local s_Body = nil
local s_Possessed = false
local s_NextCheck = 0

function Theme.Archive()
    return Hud.ArchiveExists(HudThemes.Archive)
end

function Theme.NeedsArchive(id)
    return id:sub(1, 4) == "Slot" or id:sub(1, 7) == "EasyHud"
end

function Theme.Offered(id)
    return s_Known[id] ~= nil and (not Theme.NeedsArchive(id) or Theme.Archive())
end

function Theme.Current()
    local id = Theme.Theme
    if type(id) ~= "string" or not Theme.Offered(id) then return NONE end
    return id
end

function Theme.SlotInUse()
    local id = Theme.Current()
    if id:sub(1, 4) ~= "Slot" then return 0 end
    return tonumber(id:sub(5)) or 0
end

function Theme.HasBackgrounds()
    return Effects.Mode() == 0 and Theme.Current():sub(1, 7) == "EasyHud"
end

local function Background()
    return Math.Clamp(math.floor((tonumber(Theme.MenuBackgrounds) or 0) + 0.5), 0, #Theme.Backgrounds - 1)
end

local function Wanted(now)
    local fade = Effects.WantedTheme(now)
    if fade then return fade end

    local id = Theme.Current()
    if id == NONE then return NONE end

    local slot = Theme.SlotInUse()
    if slot > 0 then return Slots.ThemeOf(slot) end

    local background = Background()
    if id:sub(1, 7) == "EasyHud" and background > 0 then return id .. "b" .. background end
    return id
end

function Theme.Possessed()
    return s_Possessed
end

local function UI()
    return Game.GetUISystem()
end

local function Clear()
    UI():ClearGlobalThemeOverride()
end

local function Put(id)
    UI():SetGlobalThemeOverride(CName.new(id))
end

local function Note(text)
    if Effects.Stepping() then return end
    Logger.Log("HUD theme set to " .. text)
end

local function Possessed()
    return Safe.Call(function() return Game.GetQuestsSystem():GetFactStr(POSSESSED_FACT) end) or 0
end

local function Watch(player, now)
    -- while johnny has the body the game puts on its own Possessed theme and clears it after, so wait and put ours back then
    local possessed = Possessed() > 0
    if possessed ~= s_Possessed then
        s_Possessed = possessed
        s_Shown = nil
        if not possessed and s_Want ~= NONE then
            s_Pending = true
            s_Due = now + POSSESSED_DELAY
        end
    end

    if not Player.Same(player, s_Body) then
        s_Body = player
        if s_Want ~= NONE and not s_Pending then
            s_Shown = nil
            s_Pending = true
            s_Due = now + BODY_DELAY
        end
    end
end

local function Step(now)
    local want = Wanted(now)
    if want ~= s_Want then
        s_Want = want
        s_Pending = true
        s_Due = Effects.Stepping() and now or (now + PICK_DELAY)
    end

    if s_Possessed or not s_Pending or now < s_Due then return end
    if s_SwitchedAt and now - s_SwitchedAt < SWITCH_GAP then return end
    s_Pending = false

    if s_Want == NONE then
        -- only clear it if we put one on, with no theme picked the trainer leaves the game's override alone
        if s_Shown then
            local ok, err = pcall(Clear)
            if not ok then Logger.Log("HUD theme: couldn't clear the theme override (" .. tostring(err) .. ")") end
            s_SwitchedAt = now
            Note("the game's own")
        end
        s_Shown = nil
        return
    end

    if s_Shown == s_Want then return end
    local ok, err = pcall(Put, s_Want)
    if not ok then
        Logger.Log("HUD theme: couldn't set " .. s_Want .. " (" .. tostring(err) .. ")")
        return
    end
    s_Shown = s_Want
    s_SwitchedAt = now
    Note(s_Want)
end

function Theme.Update(player)
    local now = os.clock()
    if now < s_NextCheck then return end
    s_NextCheck = now + CHECK_INTERVAL

    Watch(player, now)
    Step(now)
end

function Theme.Use(id)
    if not s_Known[id] then return false end
    Theme.Theme = id
    return Theme.Offered(id)
end

function Theme.Clean()
    if type(Theme.Theme) ~= "string" or not s_Known[Theme.Theme] then Theme.Theme = NONE end
    Theme.MenuBackgrounds = Background()
end

local function Cleared(possession)
    if not s_Shown then return end
    s_Shown = nil
    if s_Want == NONE or Safe.Call(EnumInt, possession) == JOHNNY then return end
    s_Pending = true
    s_Due = math.max(s_Due, os.clock() + LOAD_DELAY)
end

function Theme.Initialize()
    Theme.Clean()
    -- the game clears the theme override itself when a save is restored and when johnny lets go of the body,
    -- so whenever it does, ours goes back on a moment later
    ObserveAfter("PlayerSystem", "OnLocalPlayerPossesionChanged", function(_, possession) pcall(Cleared, possession) end)
end

function Theme.ResetAll()
    Theme.MenuBackgrounds = 0
    Theme.Theme = NONE
end

local function Release()
    if s_Shown then pcall(Clear) end
    s_Shown = nil
end

function Theme.Reset()
    Release()
    s_Body = nil
    s_Possessed = false
    s_SwitchedAt = nil
    s_NextCheck = 0
    -- the game clears the theme override itself on every load, so ours has to go on again
    s_Want = Wanted(os.clock())
    s_Pending = s_Want ~= NONE
    s_Due = os.clock() + LOAD_DELAY
end

function Theme.Shutdown()
    Release()
    s_Pending = false
end

return Theme
