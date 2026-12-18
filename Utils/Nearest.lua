local Nearest = {}
Nearest.__index = Nearest

function Nearest.New(limit, range)
    local list = setmetatable({}, Nearest)
    list:Start(limit, range)
    return list
end

function Nearest:Start(limit, range)
    self.Objects = {}
    self.Distances = {}
    self.Most = limit or 0
    self.Range = range or 0
end

function Nearest:Wants(distance)
    if distance > self.Range or self.Most <= 0 then return false end
    local count = #self.Distances
    return count < self.Most or distance < self.Distances[count]
end

function Nearest:Add(object, distance)
    if not self:Wants(distance) then return false end

    local at = #self.Distances + 1
    while at > 1 and self.Distances[at - 1] > distance do at = at - 1 end
    table.insert(self.Objects, at, object)
    table.insert(self.Distances, at, distance)
    if #self.Distances > self.Most then
        table.remove(self.Objects)
        table.remove(self.Distances)
    end
    return true
end

function Nearest:Count()
    return #self.Objects
end

return Nearest
