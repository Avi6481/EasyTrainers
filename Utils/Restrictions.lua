local Logger = require("Core/Logger")
local Safe = require("Core/Safe")
local Records = require("Utils/Records")

local Restrictions = {}

local SOURCE = "EasyTrainer.Restriction"

local s_Entries = {}
local s_Ids = {}
local s_Source = nil

local function Id(record)
    local id = s_Ids[record]
    if not id then
        id = TweakDBID.new(record)
        s_Ids[record] = id
    end
    return id
end

local function Source()
    s_Source = s_Source or TweakDBID.new(SOURCE)
    return s_Source
end

local function Key(record, hash)
    return record .. "@" .. tostring(hash)
end

local function HasOn(entityId, record)
    return Safe.Call(function() return Game.GetStatusEffectSystem():HasStatusEffect(entityId, Id(record)) end) == true
end

local function ApplyOn(entityId, record)
    return Safe.Call(function()
        return Game.GetStatusEffectSystem():ApplyStatusEffect(entityId, Id(record), Source(), entityId, 1, Vector4.new(0, 0, 0, 0), false)
    end) == true
end

local function RemoveFrom(entityId, record)
    local ok, err = pcall(function() Game.GetStatusEffectSystem():RemoveStatusEffect(entityId, Id(record)) end)
    if not ok then Logger.Log("Restrictions: couldn't remove " .. record .. " (" .. tostring(err) .. ")") end
end

function Restrictions.Has(target, record)
    if not target then return false end
    local entityId = Safe.Call(function() return target:GetEntityID() end)
    return entityId ~= nil and HasOn(entityId, record)
end

function Restrictions.Add(owner, target, record)
    if not target or not record then return false end
    local entityId = Safe.Call(function() return target:GetEntityID() end)
    if not entityId then return false end

    local key = Key(record, entityId.hash)
    local entry = s_Entries[key]
    if not entry then
        entry = { Id = entityId, Record = record, Owners = {}, Added = false }
        s_Entries[key] = entry
    end
    if not entry.Added and not HasOn(entityId, record) then entry.Added = ApplyOn(entityId, record) end
    entry.Owners[owner] = true
    return entry.Added or HasOn(entityId, record)
end

local function Drop(key, entry, owner)
    entry.Owners[owner] = nil
    if next(entry.Owners) ~= nil then return end

    s_Entries[key] = nil
    if entry.Added then RemoveFrom(entry.Id, entry.Record) end
end

function Restrictions.Remove(owner, record)
    for key, entry in pairs(s_Entries) do
        if entry.Owners[owner] and (record == nil or entry.Record == record) then Drop(key, entry, owner) end
    end
end

function Restrictions.Clear(owner)
    Restrictions.Remove(owner, nil)
end

function Restrictions.ClearAll()
    local entries = s_Entries
    s_Entries = {}
    for _, entry in pairs(entries) do
        if entry.Added then RemoveFrom(entry.Id, entry.Record) end
    end
end

function Restrictions.Keep(owner)
    for _, entry in pairs(s_Entries) do
        if entry.Owners[owner] and entry.Added and not HasOn(entry.Id, entry.Record) then ApplyOn(entry.Id, entry.Record) end
    end
end

function Restrictions.Held(owner)
    for _, entry in pairs(s_Entries) do
        if owner == nil or entry.Owners[owner] then return true end
    end
    return false
end

function Restrictions.Owns(target, record)
    local hash = target and Safe.Call(function() return target:GetEntityID().hash end)
    if not hash then return false end
    local entry = s_Entries[Key(record, hash)]
    return entry ~= nil and entry.Added
end

local function Kept(entityId, recordId)
    for _, entry in pairs(s_Entries) do
        if entry.Id.hash == entityId.hash and Records.SameId(Id(entry.Record), recordId) then return true end
    end
    return false
end

function Restrictions.Sweep(target)
    if not target then return 0 end
    local system = Game.GetStatusEffectSystem()
    local entityId = Safe.Call(function() return target:GetEntityID() end)
    if not system or not entityId then return 0 end

    local swept = 0
    local effects = Safe.Call(function() return StatusEffectHelper.GetAppliedEffects(target) end) or {}
    for _, effect in ipairs(effects) do
        local record = Safe.Call(function() return effect:GetRecord() end)
        local recordId = record and Safe.Call(function() return record:GetID() end)
        local mine = Records.SameId(Safe.Call(function() return effect:GetInstigatorStaticDataID() end), Source())
        if mine and recordId and not Kept(entityId, recordId) then
            if pcall(function() system:RemoveStatusEffect(entityId, recordId, 0) end) then swept = swept + 1 end
        end
    end
    if swept > 0 then Logger.Log(string.format("Restrictions: swept %d left over restrictions", swept)) end
    return swept
end

return Restrictions
