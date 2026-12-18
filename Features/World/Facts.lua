local Group = require("Core/Group")
local Logger = require("Core/Logger")
local Notify = require("Utils/Notify")
local Player = require("Utils/Player")
local GameFacts = require("Features/World/GameFacts")

local Facts = {
    Values = {},
    Counts = {},
    Pending = {},
    Custom = { Name = "", Value = nil },
    KeepCensorship = false,
    Kept = {}
}

Facts.Categories = {
    {
        Key = "romance",
        Db = { "romance", "mainstory" },
        Facts = {
            { Key = "judyromanceable", Name = "judy_romanceable" },
            { Key = "riverromanceable", Name = "river_romanceable" },
            { Key = "kerryromanceable", Name = "kerry_romanceable" },
            { Key = "judylover", Name = "sq030_judy_lover", Also = { "sq030_romance" } },
            { Key = "panamlover", Name = "sq027_panam_lover" },
            { Key = "riverlover", Name = "sq029_river_lover" },
            { Key = "kerrylover", Name = "sq028_kerry_relationship" },
            {
                Key = "endingpartner",
                Choice = { "q115_judy_romance_chosen", "q115_panam_romance_chosen", "q115_river_romance_chosen", "q115_kerry_romance_chosen" },
                Lovers = { "sq030_judy_lover", "sq027_panam_lover", "sq029_river_lover", "sq028_kerry_relationship" },
                Options = { "none", "judy", "panam", "river", "kerry" },
                Risky = true
            },
            { Key = "judyvisits", Name = "mq055_judy" },
            { Key = "panamvisits", Name = "mq055_panam" },
            { Key = "rivervisits", Name = "mq055_river" },
            { Key = "kerryvisits", Name = "mq055_kerry" },
            { Key = "meredith", Name = "q003_stout_sex_done" }
        }
    },
    {
        Key = "friends",
        Db = { "romance", "sidejobs", "mainstory" },
        Facts = {
            { Key = "judyfriend", Name = "sq030_friendship" },
            { Key = "kerryfriend", Name = "sq028_kerry_friend" },
            { Key = "riverfriend", Name = "sq021_sobchak_friend" },
            { Key = "helpedpanam", Name = "q103_helped_panam" },
            { Key = "roguedate", Name = "sq031_rogue_date_done" }
        }
    },
    {
        Key = "johnny",
        Db = { "sidejobs", "mainstory" },
        Facts = {
            { Key = "johnnyfriend", Name = "sq032_johnny_friend" },
            { Key = "roguemetjohnny", Name = "sq031_rogue_met_johnny" },
            { Key = "roguelover", Name = "sq031_rogue_lover" },
            {
                Key = "jackiebody",
                Choice = { "q005_14_body_at_victors", "q005_jackie_to_mama", "q005_jackie_stay_notell" },
                Options = { "notset", "vik", "mama", "delamain" }
            },
            { Key = "mamawelles", Name = "sq018_01_mama_welles_talked" }
        }
    },
    {
        Key = "story",
        Db = { "mainstory", "sidejobs" },
        Facts = {
            { Key = "dumdumdead", Name = "q003_dumdum_dead" },
            { Key = "roycedead", Name = "q003_royce_dead", Risky = true },
            { Key = "bricksaved", Name = "q003_brick_saved", Risky = true },
            { Key = "mitchrescued", Name = "q104_mitch_rescued" },
            { Key = "woodmandead", Name = "q105_woodman_dead", Risky = true },
            { Key = "voodooqueendead", Name = "q110_voodoo_queen_dead" },
            { Key = "takemuradead", Name = "q112_takemura_dead" },
            { Key = "randysaved", Name = "sq021_randy_saved" },
            { Key = "weylandsaved", Name = "q115_jungle_weyland_saved", Risky = true },
            { Key = "solotower", Name = "q115_did_it_solo", Risky = true },
            { Key = "roguedead", Name = "q116_rogue_dead" },
            { Key = "fingersdead", Name = "q105_fingers_dead", Risky = true },
            { Key = "placidedead", Name = "q110_placide_dead", Risky = true },
            { Key = "odadead", Name = "q112_oda_dead", Risky = true },
            { Key = "weylanddead", Name = "q115_weyland_dead", Risky = true },
            { Key = "sauldead", Name = "q116_saul_dead", Risky = true }
        }
    },
    {
        Key = "sidejobs",
        Db = { "sidejobs", "minorquests" },
        Facts = {
            { Key = "peraleztruth", Name = "sq006_fact_truth_hurts" },
            { Key = "sampsondead", Name = "sq024_sampson_dead", Risky = true },
            {
                Key = "delamainfate",
                Name = "sq025_delamain_fate",
                Values = { { Value = 0, Key = "notset" }, { Value = 1, Key = "reset" }, { Value = 2, Key = "destroyed" }, { Value = 3, Key = "merged" } }
            },
            { Key = "maikodead", Name = "sq026_maiko_dead", Risky = true },
            { Key = "graysonkilled", Name = "sq031_grayson_killed" },
            { Key = "fortunateson", Name = "mq021_happy_ending" },
            { Key = "bratchampion", Name = "mq025_08_finale_player_wins" },
            { Key = "hiromidead", Name = "sq026_hiromi_dead", Risky = true },
            { Key = "rubydead", Name = "sq031_ruby_dead", Risky = true },
            { Key = "joshuakilled", Name = "sq023_joshua_killed", Risky = true },
            { Key = "buckdead", Name = "mq025_buck_dead", Risky = true },
            { Key = "rhinodead", Name = "mq025_rhino_dead", Risky = true },
            { Key = "studdead", Name = "mq012_stud_dead", Risky = true }
        }
    },
    {
        Key = "phantomliberty",
        Db = { "phantomliberty", "gigs" },
        Facts = {
            { Key = "songbirdpath", Name = "q304_songbirds_path", Values = { { Value = 0, Key = "reed" }, { Value = 1, Key = "songbird" } } },
            { Key = "kurtdead", Name = "q304_kurt_dead" },
            { Key = "kurtspared", Name = "q304_kurt_spared" },
            { Key = "alexdead", Name = "q304_alex_dead" },
            { Key = "songbirdalive", Name = "q305_songbird_alive" },
            { Key = "songbirddead", Name = "q305_fact_songbird_dead" },
            { Key = "somibetrayed", Name = "q306_somi_betrayed" },
            { Key = "reedkilled", Name = "q306_reed_killed" },
            { Key = "andersondead", Name = "sts_ep1_01_anderson_dead", Risky = true },
            { Key = "wagnerdead", Name = "sts_ep1_03_wagner_dead", Risky = true },
            { Key = "dodgerdead", Name = "sts_ep1_10_dodger_dead", Risky = true },
            { Key = "milkodead", Name = "sts_ep1_12_milko_dead", Risky = true },
            { Key = "shankkilled", Name = "mq303_shank_killed", Risky = true },
            { Key = "jagokilled", Name = "mq304_jago_killed", Risky = true },
            { Key = "bennetkilled", Name = "mq304_bennet_killed", Risky = true },
            { Key = "breedead", Name = "mq305_bree_dead", Risky = true },
            { Key = "dantekilled", Name = "mq305_dante_killed", Risky = true }
        }
    },
    {
        Key = "arcade",
        Facts = {
            { Key = "traumadrama", Name = "shooter_position_1", Prefix = "shooter" },
            { Key = "roachrace", Name = "roach_race_position_1", Prefix = "roach_race" }
        }
    },
    {
        Key = "unlocks",
        Db = { "system", "mainstory" },
        Facts = {
            { Key = "crystalcoat", Name = "vvc_visual_customization_unlocked" },
            { Key = "crystalcoatall", Name = "vvc_visual_customization_for_all_vehicles" },
            { Key = "relictree", Name = "ep1_tree_unlocked" },
            { Key = "creole", Name = "creole_translator_unlocked" },
            { Key = "nibbles", Name = "nibbles_unlocked" },
            { Key = "apartmentdowntown", Name = "dlc6_apart_cct_dtn_purchased", Risky = true },
            { Key = "apartmentglen", Name = "dlc6_apart_hey_gle_purchased", Risky = true },
            { Key = "apartmentnorthside", Name = "dlc6_apart_wat_nid_purchased", Risky = true },
            { Key = "apartmentjapantown", Name = "dlc6_apart_wbr_jpn_purchased", Risky = true }
        }
    },
    {
        Key = "censorship",
        Keep = true,
        Facts = {
            { Key = "nudity", Name = "censorship_nudity" },
            { Key = "suggestive", Name = "censorship_suggestive" },
            { Key = "oversexualized", Name = "censorship_oversexualized" },
            { Key = "gore", Name = "censorship_gore" },
            { Key = "drugs", Name = "censorship_drugs" },
            { Key = "religion", Name = "censorship_religion" },
            { Key = "samesex", Name = "censorship_homosexuality" }
        }
    }
}

local ITEMS = "facts.items."
local REFRESH_INTERVAL = 0.5
local WATCH_TIME = 1
local KEEP_INTERVAL = 2
local MAX_NAME = 128
local NONE = {}

local s_Queue = {}
local s_Watch = Group.Watch(WATCH_TIME)
local s_NextRefresh = 0
local s_NextKeep = 0
local s_Keepable = {}
local s_Also = {}

for _, category in ipairs(Facts.Categories) do
    for _, fact in ipairs(category.Facts) do
        if category.Keep then s_Keepable[fact.Name] = true end
        if fact.Also then s_Also[fact.Name] = fact.Also end
    end
end

function Facts.SetKeep(enabled)
    Facts.KeepCensorship = enabled
    Facts.Kept = {}
    s_NextKeep = 0
    if not enabled then return end

    for name in pairs(s_Keepable) do
        local value = Facts.Values[name]
        if value then Facts.Kept[name] = value end
    end
end

function Facts.Watch()
    local now = os.clock()
    if s_Watch:Expired(now) then Notify.Warning(L("notify.world.factssave"), 6) end
    s_Watch:Touch(now)
end

local function Valid(name)
    return type(name) == "string" and name ~= "" and #name <= MAX_NAME and name:match("^[%w_%-%.#%+ ]+$") ~= nil
end

function Facts.ValidName(name)
    return Valid(name)
end

function Facts.SetCustomName(name)
    Facts.Custom.Name = name or ""
    Facts.Custom.Value = nil
    s_NextRefresh = 0
end

local function Stage(name, value)
    value = math.floor(tonumber(value) or 0)
    Facts.Values[name] = value
    Facts.Pending[name] = nil
    if name == Facts.Custom.Name then Facts.Custom.Value = value end
    if Facts.KeepCensorship and s_Keepable[name] then Facts.Kept[name] = value end
    return { Name = name, Value = value }
end

local function Also(writes, name, value)
    for _, other in ipairs(s_Also[name] or NONE) do table.insert(writes, Stage(other, value)) end
end

function Facts.Set(name, value)
    if not Valid(name) then return end
    table.insert(s_Queue, { Writes = { Stage(name, value) } })
end

function Facts.Toggle(name, on)
    if not Valid(name) then return end
    -- turning a counted fact back on wrote a plain 1, so counted facts like sq021_sobchak_friend lost theirs. the last count read comes back instead
    local value = on and math.max(1, Facts.Counts[name] or 1) or 0
    local writes = { Stage(name, value) }
    Also(writes, name, value)
    table.insert(s_Queue, { Writes = writes })
end

function Facts.Picked(entry)
    for index, name in ipairs(entry.Choice) do
        if (Facts.Values[name] or 0) > 0 then return index end
    end
    return 0
end

function Facts.SetChoice(entry, index)
    local option = entry.Options[index]
    if not option then return end

    local pick = index - 1
    local writes = {}
    for position, name in ipairs(entry.Choice) do
        table.insert(writes, Stage(name, position == pick and 1 or 0))
    end

    local lover = entry.Lovers and entry.Lovers[pick]
    if lover then
        table.insert(writes, Stage(lover, 1))
        Also(writes, lover, 1)
    end

    local key = ITEMS .. entry.Key
    table.insert(s_Queue, { Writes = writes, Message = tip("notify.world.choiceset", { name = key .. ".label", value = key .. ".values." .. option }) })
end

function Facts.WinArcade(entry)
    table.insert(s_Queue, { Arcade = entry })
end

function Facts.Shown(name)
    local pending = Facts.Pending[name]
    if pending then return pending end
    return Facts.Values[name] or 0
end

-- left and right only pick the number, writing on every step let a quest waiting on an in-between value fire on the way
function Facts.SetPending(name, value)
    if value == (Facts.Values[name] or 0) then
        Facts.Pending[name] = nil
        return
    end
    Facts.Pending[name] = value
end

function Facts.Apply(name)
    local pending = Facts.Pending[name]
    if pending then
        Facts.Set(name, pending)
        return
    end
    Facts.Set(name, (Facts.Values[name] or 0) > 0 and 0 or 1)
end

local function Read(quests, name)
    local value = quests:GetFactStr(name)
    Facts.Values[name] = value
    if value > 0 then Facts.Counts[name] = value end
    return value
end

local function Win(quests, entry)
    local why = Player.NotV(Player.Controlled())
    if why then return Notify.Warning(L(why)) end

    local game = ITEMS .. entry.Key .. ".name"
    if Read(quests, entry.Name) > 0 then return Notify.Info(tip("notify.world.arcadealready", { game = game })) end

    quests:SetFactStr(entry.Prefix .. "_appeared_on_leaderboard", 1)
    quests:SetFactStr(entry.Name, 1)
    if Read(quests, entry.Name) > 0 then
        Notify.Success(tip("notify.world.arcadewon", { game = game }))
    else
        Notify.Error(tip("notify.world.factfailed", { name = entry.Name }))
    end
end

local function Write(quests, entry)
    if entry.Arcade then return Win(quests, entry.Arcade) end

    local failed = nil
    for _, write in ipairs(entry.Writes) do
        quests:SetFactStr(write.Name, write.Value)
        if Read(quests, write.Name) ~= write.Value and not failed then failed = write.Name end
    end

    if failed then
        Notify.Error(tip("notify.world.factfailed", { name = failed }))
    elseif entry.Message then
        Notify.Success(entry.Message)
    else
        local first = entry.Writes[1]
        Notify.Success(tip("notify.world.factset", { name = first.Name, value = Facts.Values[first.Name] }))
    end
end

local function Refresh(quests)
    for _, category in ipairs(Facts.Categories) do
        for _, fact in ipairs(category.Facts) do
            if fact.Choice then
                for _, name in ipairs(fact.Choice) do Read(quests, name) end
            else
                Read(quests, fact.Name)
            end
        end
    end

    local custom = Facts.Custom
    if Valid(custom.Name) then
        custom.Value = quests:GetFactStr(custom.Name)
    else
        custom.Value = nil
    end
end

local function Keep(now)
    if now < s_NextKeep then return end
    s_NextKeep = now + KEEP_INTERVAL

    local quests = Game.GetQuestsSystem()
    if not quests then return end

    -- the game resets the censorship facts on every load, so the kept ones get written back
    for name, value in pairs(Facts.Kept) do
        if s_Keepable[name] and quests:GetFactStr(name) ~= value then
            quests:SetFactStr(name, value)
            Facts.Values[name] = value
            Logger.Log(string.format("Facts: set %s back to %d", name, value))
        end
    end
end

function Facts.Update(now)
    if Facts.KeepCensorship then Keep(now) end
    if not s_Watch:Active(now) and #s_Queue == 0 and not GameFacts.Busy() then return end

    GameFacts.Load()

    local quests = Game.GetQuestsSystem()
    if not quests then return end

    local queue = s_Queue
    s_Queue = {}
    for _, entry in ipairs(queue) do Write(quests, entry) end

    GameFacts.Update(quests, now, Facts.Values)

    if #queue == 0 and now < s_NextRefresh then return end
    s_NextRefresh = now + REFRESH_INTERVAL
    Refresh(quests)
end

function Facts.Reset()
    s_Queue = {}
    s_NextRefresh = 0
    s_NextKeep = 0
    -- facts from the old save stayed on the page after loading another one, so they're dropped and read again
    Facts.Values = {}
    Facts.Counts = {}
    Facts.Pending = {}
    Facts.Custom.Value = nil
    GameFacts.Reset()
end

function Facts.Shutdown()
    s_Queue = {}
end

return Facts
