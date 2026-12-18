local Logger = require("Core/Logger")

local Safe = {}

function Safe.Tracker(prefix)
    prefix = prefix or ""
    local failed = {}

    return function(name, callback, ...)
        local ok, err = pcall(callback, ...)
        if not ok and not failed[name] then
            failed[name] = true
            Logger.Log(prefix .. name .. " failed: " .. tostring(err))
        end
        return ok
    end
end

Safe.Try = Safe.Tracker()

function Safe.Call(callback, ...)
    local ok, value = pcall(callback, ...)
    if ok then return value end
    return nil
end

return Safe
