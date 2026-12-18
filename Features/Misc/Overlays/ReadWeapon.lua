local Safe = require("Core/Safe")
local GameText = require("Utils/GameText")
local Context = require("Features/Misc/Overlays/Context")
local Format = require("Features/Misc/Overlays/Format")

local ReadWeapon = {}

local function Data(weapon)
    return Safe.Call(function() return weapon:GetItemData() end)
end

local function Stat(data, stat)
    return Safe.Call(function() return data:GetStatValueByType(gamedataStatType[stat]) end) or 0
end

local function Ranged(weapon)
    return Safe.Call(function() return WeaponObject.IsRanged(weapon:GetItemID()) end) == true
end

local function Tier(data)
    local quality = Safe.Call(function() return UIItemsHelper.QualityToTierString(RPGManager.GetItemDataQuality(data)) end)
    local text = GameText.Get(quality, "") or ""
    local plus = Format.Round(Stat(data, "IsItemPlus"))
    if plus >= 1 then text = text .. "+" end
    if plus >= 2 then text = text .. "+" end
    if Safe.Call(function() return RPGManager.IsItemDataIconic(data) end) then
        text = Format.Fill("misc.overlays.text.iconic", { value = text })
    end
    return text
end

local function Rate(data, gun)
    local rate = Stat(data, "AttacksPerSecond")
    if gun then
        local cycle = Stat(data, "CycleTime")
        rate = cycle > 0 and (1 / cycle) or 0
    end
    if rate <= 0 then return "-" end
    return Format.Fill("misc.overlays.text.persecond", { value = string.format("%.1f", rate) })
end

local function Held(read, gunOnly)
    return function()
        local weapon = Context.Weapon()
        if not weapon then return "-" end
        local data = Data(weapon)
        if not data then return "-" end
        local gun = Ranged(weapon)
        if gunOnly and not gun then return "-" end
        return read(weapon, data, gun)
    end
end

ReadWeapon.Lines = {
    weapon = function()
        local weapon = Context.Weapon()
        if not weapon then return Format.Word("none") end
        local record = Safe.Call(function() return TweakDBInterface.GetItemRecord(weapon:GetItemID().id) end)
        return GameText.RecordName(record, Format.Word("unknown"))
    end,
    tier = Held(function(_, data) return Tier(data) end),
    ammo = function()
        local weapon = Context.Weapon()
        if not weapon or not Ranged(weapon) then return "-" end
        local loaded = Safe.Call(function() return WeaponObject.GetMagazineAmmoCount(weapon) end) or 0
        local room = Safe.Call(function() return WeaponObject.GetMagazineCapacity(weapon) end) or 0
        local total = Safe.Call(function() return weapon:GetTotalAmmoCount() end) or loaded
        local tone = nil
        if loaded == 0 then
            tone = Format.Tones.Bad
        elseif loaded * 4 <= room then
            tone = Format.Tones.Warn
        end
        return loaded .. " / " .. math.max(0, total - loaded), tone
    end,
    mag = Held(function(weapon)
        return tostring(Safe.Call(function() return WeaponObject.GetMagazineCapacity(weapon) end) or "-")
    end, true),
    dps = Held(function(_, data) return Format.Comma(Stat(data, "EffectiveDPS")) end),
    hitdmg = Held(function(_, data) return Format.Comma(Stat(data, "EffectiveDamagePerHit")) end),
    firerate = Held(function(_, data, gun) return Rate(data, gun) end),
    reload = Held(function(_, data)
        local wait = Stat(data, "ReloadTime")
        if wait <= 0 then return "-" end
        return string.format("%.2f s", wait)
    end, true),
    range = Held(function(_, data) return string.format("%.0f m", Stat(data, "EffectiveRange")) end, true),
    charge = Held(function(weapon)
        local most = Safe.Call(function() return weapon:GetMaxChargeTreshold() end) or 0
        if most <= 0 then return "-" end
        return Format.Percent((Safe.Call(function() return WeaponObject.GetWeaponChargeNormalized(weapon) end) or 0) * 100)
    end, true)
}

return ReadWeapon
