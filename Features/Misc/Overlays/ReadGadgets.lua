local Safe = require("Core/Safe")
local GameText = require("Utils/GameText")
local Context = require("Features/Misc/Overlays/Context")
local Format = require("Features/Misc/Overlays/Format")

local ReadGadgets = {}

local EFFECT_ROOM = 48
local CHEAP_GRENADES = { "FlashGrenade", "SmokeGrenade", "ReconGrenade" }

local function Charges(pool, duration, rateStat)
    local cost = math.floor(duration)
    if cost <= 0 or not Context.HasPool(pool) then return "-" end

    local points = Context.Pool(pool)
    local have = math.floor(Format.Round(points) / cost)
    local most = math.floor(Format.Round(Context.PoolMax(pool)) / cost)
    local text = have .. " / " .. most
    local rate = Context.Stat(rateStat)
    if have < most and rate > 0 then
        local wait = (((have + 1) * cost) - points) / rate
        text = Format.Fill("misc.overlays.text.nextin", { value = text, seconds = math.max(0, math.ceil(wait)) })
    end
    return text, have == 0 and Format.Tones.Bad or nil
end

local function GrenadeCost(gear)
    local cost = Context.Stat("GrenadesRechargeDuration")
    local data = Context.Dev()
    if not data or Safe.Call(function() return data:IsNewPerkBought(gamedataNewPerkType.Tech_Left_Perk_3_3) end) ~= 1 then return cost end

    local record = Safe.Call(function() return TweakDBInterface.GetGrenadeRecord(gear:GetActiveGadget().id) end)
    if not record then return cost end
    for _, tag in ipairs(CHEAP_GRENADES) do
        if Safe.Call(function() return record:TagsContains(Context.Name(tag)) end) then return cost * 0.5 end
    end
    return cost
end

local function Valid(item)
    return item ~= nil and Safe.Call(function() return ItemID.IsValid(item) end) == true
end

local function SystemOf(gear)
    local area = gamedataEquipmentArea.SystemReplacementCW
    local count = Safe.Call(function() return gear:GetNumberOfSlots(area, true) end) or 0
    for index = 0, count - 1 do
        local found = Safe.Call(function() return gear:GetItemInEquipSlot(area, index) end)
        if Valid(found) then return found end
    end
    return nil
end

local function Charge(pool, active)
    local text = Format.Percent(Context.Pool(pool, true))
    if active then return Format.Fill("misc.overlays.text.active", { value = text }), Format.Tones.Warn end
    return text
end

local function Kind(system)
    local value = TweakDB:GetFlat(TweakDBID.new(system.id, ".cyberwareType"))
    if type(value) == "string" then return value end
    return Game.NameToString(value)
end

local function SystemCharge(system)
    local kind = Safe.Call(Kind, system)
    local player = Context.Player()
    if kind == "Berserk" then
        local active = Safe.Call(function() return StatusEffectSystem.ObjectHasStatusEffectWithTag(player, Context.Name("BerserkBuff")) end)
        return Charge("BerserkCharge", active == true)
    end
    if kind == "Sandevistan" then return Charge("SandevistanCharge", Context.Psm("TimeDilation") == 1) end
    if kind == "Cyberdeck" then
        local data = Context.Dev()
        local bought = data and Safe.Call(function() return data:IsNewPerkBought(gamedataNewPerkType.Intelligence_Central_Milestone_3) end) or 0
        if bought >= 3 then
            local active = Safe.Call(function() return QuickHackableHelper.IsOverclockedStateActive(player) end)
            return Charge("CyberdeckOverclock", active == true)
        end
        return Format.Word("nooverclock")
    end
    return "-"
end

local function EffectText(info)
    local record = TweakDBInterface.GetStatusEffectRecord(info.buffID)
    local looks = record and record:UiData()
    if not looks or (looks:IconPath() or "") == "" then return nil end

    local title = GameText.Get(looks:DisplayName(), nil)
    if not title or title == "" or title:find("^LocKey") then return nil end
    local stacks = info.stackCount or 0
    if stacks > 1 then title = title .. " x" .. stacks end
    if (info.timeRemaining or 0) > 0 then title = title .. " " .. Format.Short(info.timeRemaining) end
    return title
end

local function Buffs(board, field)
    local id = Context.Def("UI_PlayerBioMonitor", field)
    if not id then return {} end
    local list = Safe.Call(function() return FromVariant(board:GetVariant(id)) end)
    return type(list) == "table" and list or {}
end

local function Effects()
    local board = Context.Board("UI_PlayerBioMonitor")
    if not board then return "-" end

    local text, more = "", 0
    local function Add(info)
        local part = Safe.Call(EffectText, info)
        if not part then return end
        if text == "" then
            text = part
        elseif more == 0 and #text + #part <= EFFECT_ROOM then
            text = text .. ", " .. part
        else
            more = more + 1
        end
    end

    for _, info in ipairs(Buffs(board, "BuffsList")) do Add(info) end
    for _, info in ipairs(Buffs(board, "DebuffsList")) do Add(info) end
    if text == "" then return Format.Word("none") end
    if more > 0 then return Format.Fill("misc.overlays.text.andmore", { value = text, count = more }) end
    return text
end

local function WithGear(read)
    return function()
        local gear = Context.Gear()
        if not gear then return "-" end
        return read(gear)
    end
end

ReadGadgets.Lines = {
    heals = function()
        return Charges("HealingItemsCharges", Context.Stat("HealingItemsRechargeDuration"), "HealingItemsChargesRegenRate")
    end,
    grenades = WithGear(function(gear)
        return Charges("GrenadesCharges", GrenadeCost(gear), "GrenadesChargesRegenRate")
    end),
    launcher = WithGear(function(gear)
        local arms = Safe.Call(function() return gear:GetItemInEquipSlot(gamedataEquipmentArea.ArmsCW, 0) end)
        if not Valid(arms) then return "-" end
        local kind = Safe.Call(function() return EnumInt(RPGManager.GetItemType(arms)) end)
        if kind ~= EnumInt(gamedataItemType.Cyb_Launcher) then return "-" end
        return Charges("ProjectileLauncherCharges", Context.Stat("ProjectileLauncherRechargeDuration"), "ProjectileLauncherChargesRegenRate")
    end),
    os = WithGear(function(gear)
        local system = SystemOf(gear)
        if not system then return Format.Word("none") end
        return GameText.RecordName(TweakDBInterface.GetItemRecord(system.id), "-")
    end),
    oscharge = WithGear(function(gear)
        local system = SystemOf(gear)
        if not system then return Format.Word("none") end
        return SystemCharge(system)
    end),
    effects = Effects
}

return ReadGadgets
