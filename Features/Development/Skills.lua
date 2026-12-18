local Dev = require("Features/Development/Dev")
local Notify = require("Utils/Notify")
local Text = require("Utils/Text")

local Skills = {
    Wanted = {}
}

local PROGRESSION = {
    Level = true,
    StreetCred = true
}

local function RaiseTo(data, skill, level)
    local proficiency = gamedataProficiencyType[skill.Type]
    level = math.min(data:GetProficiencyAbsoluteMaxLevel(proficiency), level)
    if level <= data:GetProficiencyLevel(proficiency) then return false end

    -- false on purpose, with true it counts as a debug level up and the game skipped the perk and attribute points
    data:SetLevel(proficiency, level, telemetryLevelGainReason.Gameplay, false)
    return true
end

local function MaxWhere(predicate, doneKey)
    local data = Dev.Data()
    if not data then return end

    local raised = 0
    for _, skill in ipairs(Dev.Skills) do
        if predicate(skill) then
            local proficiency = gamedataProficiencyType[skill.Type]
            if RaiseTo(data, skill, data:GetProficiencyAbsoluteMaxLevel(proficiency)) then raised = raised + 1 end
        end
    end

    if raised == 0 then
        Notify.Info(L("notify.dev.alreadymax"))
        return
    end
    data:UpdateUIBB()
    Notify.Success(L(doneKey))
end

local function IsProgression(skill)
    return PROGRESSION[skill.Id] == true
end

local function IsSkill(skill)
    if PROGRESSION[skill.Id] then return false end
    return not skill.Relic or Dev.RelicUnlocked()
end

local function IsWanted(skill)
    return not skill.Relic or Dev.RelicUnlocked()
end

-- sliders only pick a target here, they used to level up on every arrow step and skills never go back down
function Skills.Want(skill, level, current)
    Skills.Wanted[skill.Id] = level > current and level or nil
end

function Skills.ClearWanted()
    Skills.Wanted = {}
end

function Skills.RaiseWanted()
    local wanted = Skills.Wanted
    Skills.Wanted = {}

    local data = Dev.Data()
    if not data then return end

    local raised = 0
    for _, skill in ipairs(Dev.Skills) do
        local level = wanted[skill.Id]
        if level and IsWanted(skill) and RaiseTo(data, skill, level) then raised = raised + 1 end
    end
    if raised == 0 then
        Notify.Info(L("notify.dev.setabove"))
        return
    end
    data:UpdateUIBB()
    Notify.Success(Text.Plural("notify.dev.raised", raised))
end

function Skills.Raise(skill, level)
    local data = Dev.Data()
    if not data then return end

    if RaiseTo(data, skill, level) then data:UpdateUIBB() end
end

function Skills.MaxLevelAndStreetCred()
    MaxWhere(IsProgression, "notify.dev.maxlevel")
end

function Skills.MaxAll()
    MaxWhere(IsSkill, "notify.dev.maxskills")
end

return Skills
