local Logger = require("Core/Logger")
local Notify = require("Utils/Notify")
local Records = require("Utils/Records")
local WeaponKinds = require("Features/Misc/FirstEquip/WeaponKinds")

local FirstEquip = {
    Enabled = false,
    Chance = 100,
    Cooldown = 0,
    SameWeapon = "Every",
    Handguns = true,
    Smgs = true,
    Rifles = true,
    Shotguns = true,
    Snipers = true,
    Blades = true,
    Blunt = true,
    Other = true
}

FirstEquip.Sames = { "Every", "New" }

local DEFAULTS = {
    Enabled = false,
    Chance = 100,
    Cooldown = 0,
    SameWeapon = "Every",
    Handguns = true,
    Smgs = true,
    Rifles = true,
    Shotguns = true,
    Snipers = true,
    Blades = true,
    Blunt = true,
    Other = true
}

local SAME_DRAW = 2

local s_AskedKey = nil
local s_AskedAt = 0
local s_Answer = false
local s_LastKey = nil
local s_LastAt = nil
local s_Forced = {}
local s_Failed = {}

local function Log(name, err)
    if s_Failed[name] then return end
    s_Failed[name] = true
    Logger.Log(name .. " failed: " .. tostring(err))
end

local function Blocked(key, weaponID, now)
    if FirstEquip[WeaponKinds.Of(key, weaponID)] ~= true then return true end
    if FirstEquip.SameWeapon == "New" and s_LastKey == key then return true end

    local cooldown = tonumber(FirstEquip.Cooldown) or 0
    if cooldown > 0 and s_LastAt then
        local since = now - s_LastAt
        if since >= 0 and since < cooldown then return true end
    end

    local chance = tonumber(FirstEquip.Chance) or 100
    return chance < 100 and (math.random() * 100) >= chance
end

local function Decide(weaponID, played)
    local now = os.clock()
    local key = Records.Key(weaponID)
    local since = now - s_AskedAt
    -- the psm asks again right before the flourish starts, so one draw keeps the answer it got first
    if key == s_AskedKey and since >= 0 and since < SAME_DRAW then return s_Answer end

    s_AskedKey, s_AskedAt, s_Answer = key, now, played
    if played and not Blocked(key, weaponID, now) then
        s_Answer = false
        s_Forced[key] = true
    end
    return s_Answer
end

local function HasPlayed(_, weaponID, wrapped)
    local played = wrapped(weaponID)
    if not FirstEquip.Enabled then return played end

    local ok, answer = pcall(Decide, weaponID, played)
    if ok then return answer end
    Log("First equip draw", answer)
    return played
end

local function Recorded(system, weaponID)
    for _, entry in ipairs(system.m_equipDataArray or {}) do
        if Records.SameId(entry.weaponID, weaponID) then return true end
    end
    return false
end

local function Finished(system, request)
    local weaponID = request.weaponID
    local key = Records.Key(weaponID)
    s_LastKey, s_LastAt = key, os.clock()
    s_AskedKey = nil
    if not s_Forced[key] then return false end

    s_Forced[key] = nil
    -- the game pushes a second entry for a gun it already has when a forced flourish ends,
    -- skipping that keeps the saved list from growing with every draw
    local ok, recorded = pcall(Recorded, system, weaponID)
    return ok and recorded
end

local function Completed(system, request, wrapped)
    local ok, skip = pcall(Finished, system, request)
    if not ok then Log("First equip end", skip) end
    if ok and skip then return end
    wrapped(request)
end

local function Forget()
    s_AskedKey = nil
    s_AskedAt = 0
    s_Answer = false
    s_LastKey = nil
    s_LastAt = nil
end

function FirstEquip.ClearCooldown()
    s_LastKey = nil
    s_LastAt = nil
    s_AskedKey = nil
    Notify.Success(L("notify.misc.firstequip.cleared"))
end

function FirstEquip.ResetSettings()
    for key, value in pairs(DEFAULTS) do FirstEquip[key] = value end
    Forget()
    Notify.Success(L("notify.misc.firstequip.reset"))
end

function FirstEquip.Initialize()
    Override("FirstEquipSystem", "HasPlayedFirstEquip", HasPlayed)
    Override("FirstEquipSystem", "OnCompletionOfFirstEquip", Completed)
end

function FirstEquip.Reset()
    Forget()
    s_Forced = {}
end

function FirstEquip.Shutdown()
    FirstEquip.Reset()
end

return FirstEquip
