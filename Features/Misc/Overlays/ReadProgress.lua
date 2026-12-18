local Safe = require("Core/Safe")
local Context = require("Features/Misc/Overlays/Context")
local Format = require("Features/Misc/Overlays/Format")

local ReadProgress = {}

local APARTMENTS = {
    "dlc6_apart_cct_dtn_purchased",
    "dlc6_apart_hey_gle_purchased",
    "dlc6_apart_wat_nid_purchased",
    "dlc6_apart_wbr_jpn_purchased"
}

local SKILLS = {
    headhunter = "CoolSkill",
    netrunner = "IntelligenceSkill",
    shinobi = "ReflexesSkill",
    solo = "StrengthSkill",
    engineer = "TechnicalAbilitySkill"
}

local JOBS = {
    gigs = { StreetStory = true },
    sidejobs = { SideQuest = true, MinorQuest = true, CourierSideQuest = true },
    psychos = { CyberPsycho = true }
}

local function Level(data, kind)
    return Safe.Call(function() return data:GetProficiencyLevel(gamedataProficiencyType[kind]) end) or 0
end

local function Left(data, kind)
    return Safe.Call(function() return data:GetRemainingExpForLevelUp(gamedataProficiencyType[kind]) end) or -1
end

local function XpLeft(data, kind)
    local left = Left(data, kind)
    if left < 0 then return Format.Word("max") end
    return Format.Fill("misc.overlays.text.xp", { value = Format.Comma(left) })
end

local function Points(parts, count, word)
    if (count or 0) > 0 then table.insert(parts, Format.Fill("misc.overlays.text." .. word, { count = count })) end
end

local function Spent(data)
    -- the game's GetSpentPerkPoints always reads 0, so the bought levels get added up by hand
    local espionage = EnumInt(gamedataAttributeDataType.EspionageAttributeData)
    local total = 0
    for _, tree in ipairs(data.m_attributesData or {}) do
        if EnumInt(tree.type) ~= espionage then
            for _, perk in ipairs(tree.unlockedPerks or {}) do total = total + (perk.currLevel or 0) end
        end
    end
    return total
end

local function Whole(stat)
    return Format.Round(Context.Stat(stat))
end

local function Skill(key)
    return function(data)
        local kind = SKILLS[key]
        local level = Level(data, kind)
        if Left(data, kind) < 0 then return Format.Fill("misc.overlays.text.skillmax", { level = level }) end
        return Format.Fill("misc.overlays.text.skillleft", { level = level, xp = XpLeft(data, kind) })
    end
end

local function Request(filterField)
    local filter = JournalRequestStateFilter.new()
    filter[filterField] = true
    local context = JournalRequestContext.new()
    context.stateFilter = filter
    return context, filter
end

local function Entries(first, second)
    if type(second) == "table" then return second end
    if type(first) == "table" then return first end
    return {}
end

local function JobsDone(key)
    local journal = Game.GetJournalManager()
    local context = Request("succeeded")
    local jobs = Entries(journal:GetQuests(context))
    local wanted = JOBS[key]
    local done = 0
    for _, job in ipairs(jobs) do
        local kind = EnumValueToString("gameJournalQuestType", EnumInt(journal:GetQuestType(job)))
        if wanted[kind] then done = done + 1 end
    end
    return done
end

local function TarotFound()
    local journal = Game.GetJournalManager()
    local context, filter = Request("active")
    local found = 0
    for _, set in ipairs(Entries(journal:GetTarots(context))) do
        found = found + #Entries(journal:GetChildren(set, filter))
    end
    return found
end

local function WithData(read)
    return function()
        local data = Context.Dev()
        if not data then return "-" end
        return read(data)
    end
end

local function Owned(read)
    return function()
        local value = Safe.Call(read)
        if value == nil then return "-" end
        return tostring(value)
    end
end

ReadProgress.Lines = {
    level = WithData(function(data)
        return Format.Fill("misc.overlays.text.level", { level = Level(data, "Level"), cred = Level(data, "StreetCred") })
    end),
    xp = WithData(function(data) return XpLeft(data, "Level") end),
    cred = WithData(function(data) return XpLeft(data, "StreetCred") end),
    points = WithData(function(data)
        local parts = {}
        Points(parts, Safe.Call(function() return data:GetDevPoints(gamedataDevelopmentPointType.Primary) end), "perk")
        Points(parts, Safe.Call(function() return data:GetDevPoints(gamedataDevelopmentPointType.Attribute) end), "attribute")
        Points(parts, Safe.Call(function() return data:GetDevPoints(gamedataDevelopmentPointType.Espionage) end), "relic")
        if #parts == 0 then return Format.Word("none") end
        return table.concat(parts, ", ")
    end),
    spent = WithData(function(data) return tostring(Safe.Call(Spent, data) or 0) end),
    attributes = function()
        return Format.Fill("misc.overlays.text.attributes", {
            body = Whole("Strength"),
            reflexes = Whole("Reflexes"),
            tech = Whole("TechnicalAbility"),
            int = Whole("Intelligence"),
            cool = Whole("Cool")
        })
    end,
    skills = WithData(function(data)
        return Format.Fill("misc.overlays.text.skills", {
            head = Level(data, "CoolSkill"),
            net = Level(data, "IntelligenceSkill"),
            shin = Level(data, "ReflexesSkill"),
            solo = Level(data, "StrengthSkill"),
            eng = Level(data, "TechnicalAbilitySkill")
        })
    end),
    headhunter = WithData(Skill("headhunter")),
    netrunner = WithData(Skill("netrunner")),
    shinobi = WithData(Skill("shinobi")),
    solo = WithData(Skill("solo")),
    engineer = WithData(Skill("engineer")),
    cars = Owned(function() return #(Game.GetVehicleSystem():GetPlayerUnlockedVehicles() or {}) end),
    homes = Owned(function()
        local quests = Game.GetQuestsSystem()
        local bought = 0
        for _, fact in ipairs(APARTMENTS) do
            if quests:GetFactStr(fact) > 0 then bought = bought + 1 end
        end
        return bought .. " / " .. #APARTMENTS
    end),
    travelpoints = Owned(function() return Context.System("FastTravelSystem"):GetAmmountOfFastTravelPointsOnMap() end),
    tarot = Owned(TarotFound),
    gigs = Owned(function() return JobsDone("gigs") end),
    sidejobs = Owned(function() return JobsDone("sidejobs") end),
    psychos = Owned(function() return JobsDone("psychos") end)
}

return ReadProgress
