local Safe = require("Core/Safe")
local GameText = require("Utils/GameText")
local Aim = require("Utils/Aim")
local Context = require("Features/Misc/Overlays/Context")
local Format = require("Features/Misc/Overlays/Format")
local ReadWorld = require("Features/Misc/Overlays/ReadWorld")

local ReadTarget = {}

local s_Look = { Frame = nil, Target = nil }

local function Look()
    local now = Context.Now()
    if s_Look.Frame ~= now then
        s_Look.Frame = now
        s_Look.Target = Aim.Object(Context.Player())
    end
    return s_Look.Target
end

function ReadTarget.Clear()
    s_Look = { Frame = nil, Target = nil }
end

local function Name(target)
    local text = Safe.Call(function() return target:GetDisplayName() end) or ""
    if text:find("^LocKey") then text = GameText.Get(text, "") or "" end
    if text == "" then text = Safe.Call(function() return Game.NameToString(target:GetClassName()) end) or "" end
    return text
end

local function Puppet(target)
    return Safe.Call(function() return target:IsA("ScriptedPuppet") end) == true
end

local function Attitude(target)
    local player = Context.Player()
    local mood = Safe.Call(function() return EnumInt(GameObject.GetAttitudeTowards(target, player)) end)
    if mood == EnumInt(EAIAttitude.AIA_Friendly) then return Format.Word("friendly") end
    if mood == EnumInt(EAIAttitude.AIA_Hostile) then return Format.Word("hostile"), Format.Tones.Bad end
    return Format.Word("neutral")
end

local function Target(read)
    return function()
        local target = Look()
        if not target then return "-" end
        return read(target)
    end
end

ReadTarget.Lines = {
    target = function()
        local target = Look()
        if not target then return Format.Word("nothing") end
        local here = Context.Position()
        local there = Safe.Call(function() return target:GetWorldPosition() end)
        if not here or not there then return Name(target) end
        local away = math.sqrt((here.x - there.x) ^ 2 + (here.y - there.y) ^ 2 + (here.z - there.z) ^ 2)
        return Name(target) .. "   " .. string.format("%.1f m", away)
    end,
    targethp = Target(function(target)
        if not Context.HasPool("Health", target) then return "-" end
        return Format.Comma(math.ceil(Context.Pool("Health", false, target))) .. " / " .. Format.Comma(Context.PoolMax("Health", target))
    end),
    targetrank = Target(function(target)
        if not Puppet(target) then return "-" end
        local rank = Safe.Call(function() return EnumInt(target:GetNPCRarity()) end)
        return Format.Pick("misc.overlays.text.ranks", rank)
    end),
    targetside = Target(function(target)
        if not Puppet(target) then return "-" end
        local record = Safe.Call(function() return target:GetRecord():Affiliation() end)
        local faction = record and ReadWorld.Faction(record) or ""
        local mood, tone = Attitude(target)
        if faction == "" then faction = Format.Word("none") end
        return faction .. ", " .. mood, tone
    end)
}

return ReadTarget
