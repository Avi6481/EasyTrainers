local Math = require("Utils/Math")
local MapPins = require("Features/Teleports/MapPins")

local Nearest = {
    Default = "Ripperdoc",
    Types = {}
}

local GROUPS = { "Locations", "Vendors", "Activities" }
local TOO_CLOSE = 5

for _, group in ipairs(GROUPS) do
    for _, id in ipairs(MapPins.SectionIds(group)) do table.insert(Nearest.Types, id) end
end

local s_Source = nil
local s_Available = {}

function Nearest.Valid(id)
    for _, value in ipairs(Nearest.Types) do
        if value == id then return true end
    end
    return false
end

function Nearest.Available()
    if s_Source == MapPins.Sections then return s_Available end

    s_Source = MapPins.Sections
    s_Available = {}
    for _, id in ipairs(Nearest.Types) do
        local section = MapPins.Sections[id]
        if section and section.Count > 0 then table.insert(s_Available, id) end
    end
    return s_Available
end

function Nearest.Label(id)
    local section = MapPins.Sections[id]
    return section and section.Label or id
end

function Nearest.Find(id, position, filter)
    local section = MapPins.Sections[id]
    if not section then return nil end

    local best, bestDistance = nil, math.huge
    for _, pin in ipairs(filter(section.All)) do
        local distance = Math.Length(pin.X - position.x, pin.Y - position.y, pin.Z - position.z)
        if distance > TOO_CLOSE and distance < bestDistance then
            best = pin
            bestDistance = distance
        end
    end
    return best, bestDistance
end

return Nearest
