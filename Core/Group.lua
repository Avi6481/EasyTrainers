local Group = {}

function Group.Each(features, try, stage, ...)
    for _, entry in ipairs(features) do
        local callback = entry[2][stage]
        if callback then try(entry[1], callback, ...) end
    end
end

function Group.Bind(store, name, features)
    for _, entry in ipairs(features) do
        if #entry[3] > 0 then store:Bind(name .. "." .. entry[1], entry[2], entry[3]) end
    end
end

local Watch = {}
Watch.__index = Watch

function Group.Watch(seconds)
    return setmetatable({ Seconds = seconds, Until = 0 }, Watch)
end

function Watch:Touch(now)
    self.Until = (now or os.clock()) + self.Seconds
end

function Watch:Active(now)
    return (now or os.clock()) < self.Until
end

function Watch:Expired(now)
    return (now or os.clock()) > self.Until
end

local Queue = {}
Queue.__index = Queue

function Group.Queue(label, try)
    return setmetatable({ Label = label, Try = try, Items = {} }, Queue)
end

function Queue:Add(action)
    table.insert(self.Items, action)
end

function Queue:Size()
    return #self.Items
end

function Queue:Flush(...)
    local items = self.Items
    if #items == 0 then return 0 end

    self.Items = {}
    for _, action in ipairs(items) do self.Try(self.Label, action, ...) end
    return #items
end

function Queue:Clear()
    self.Items = {}
end

local Clock = {}
Clock.__index = Clock

function Group.Clock(maxDelta, positive, first)
    return setmetatable({ MaxDelta = maxDelta, Positive = positive == true, First = first or 0, Last = nil }, Clock)
end

function Clock:Tick(now)
    now = now or os.clock()
    local delta = self.First
    if self.Last then
        delta = math.min(self.MaxDelta, now - self.Last)
        if self.Positive then delta = math.max(0, delta) end
    end
    self.Last = now
    return delta
end

function Clock:Reset()
    self.Last = nil
end

return Group
