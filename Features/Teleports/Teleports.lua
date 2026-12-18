local Group = require("Core/Group")
local Safe = require("Core/Safe")
local Landing = require("Utils/Landing")
local List = require("Utils/List")
local Notify = require("Utils/Notify")
local Player = require("Utils/Player")
local Teleport = require("Utils/Teleport")
local MapPins = require("Features/Teleports/MapPins")
local Markers = require("Features/Teleports/Markers")
local Locations = require("Features/Teleports/Locations")
local Distances = require("Features/Teleports/Distances")
local Listing = require("Features/Teleports/Listing")
local Auto = require("Features/Teleports/Auto")
local Nearest = require("Features/Teleports/Nearest")
local Categories = require("Features/Teleports/Categories")
local FastTravelTour = require("Features/Teleports/FastTravelTour")

local Teleports = {
    SafeLanding = false,
    ShowUndiscovered = false,
    AutoWaypoint = false,
    AutoObjective = false,
    ForwardDistance = 5,
    FastTravelWait = 10,
    SortBy = "Closest",
    District = "",
    Area = "",
    NearestType = Nearest.Default,
    ShowDistance = true,
    ShowPanel = true,
    Custom = {},
    Districts = {},
    Areas = {}
}

Teleports.Sorts = Listing.Sorts

local OWNER = "Teleport"
local WATCH_TIME = 1
local DISTANCE_INTERVAL = 1
local SAFE_LANDING = 4
local UP_DISTANCE = 50
local UP_LANDING = 10

local Try = Safe.Tracker()

local s_Queue = Group.Queue("Teleport", Try)
local s_Watch = Group.Watch(WATCH_TIME)
local s_Watching = false
local s_CollectedUndiscovered = nil
local s_NextDistance = 0
local s_LandingUntil = 0
local s_Remeasure = false
local s_AreaDistrict = nil

function Teleports.Distance(item)
    return Distances.Text(item)
end

local function AreaLists()
    return { MapPins.All, Locations.All }
end

local function SyncArea()
    if Teleports.District == s_AreaDistrict then return end
    if s_AreaDistrict ~= nil then Teleports.Area = "" end
    s_AreaDistrict = Teleports.District
    Teleports.Areas = Listing.Areas(AreaLists(), Teleports.District)
end

function Teleports.AreaList()
    SyncArea()
    return Teleports.Areas
end

function Teleports.Filtered(list)
    SyncArea()
    return Listing.Filter(list, Teleports.District, Teleports.Area)
end

function Teleports.List(list)
    return Listing.Sort(Teleports.Filtered(list), Teleports.SortBy)
end

function Teleports.Saved()
    local loose = Categories.Group(Teleports.Custom)
    return Listing.Sort(loose, Teleports.SortBy, true)
end

function Teleports.SavedGroups()
    local _, groups = Categories.Group(Teleports.Custom)
    return groups
end

function Teleports.SavedIn(category)
    return Listing.Sort(Categories.Spots(Teleports.Custom, category), Teleports.SortBy, true)
end

function Teleports.CategoryChoices(current)
    return Categories.Choices(current)
end

function Teleports.NearestTypes()
    return Nearest.Available()
end

function Teleports.Watch()
    s_Watch:Touch()
end

local function Landed(seconds)
    if not Teleports.SafeLanding then return end
    Landing.Hold(OWNER, true)
    s_LandingUntil = math.max(s_LandingUntil, os.clock() + (seconds or SAFE_LANDING))
end

local function Go(player, place, landing)
    if FastTravelTour.Running() then
        Notify.Warning(L("teleports.unlockft.busy"))
        return false
    end

    local ok, why = Teleport.To(player, place.X, place.Y, place.Z)
    if not ok then
        Notify.Warning(L(why))
        return false
    end
    Landed(landing)
    return true
end

local function Home(landed)
    s_Watching = false
    if landed then Landed() end
end

function Teleports.To(place)
    s_Queue:Add(function(player) Go(player, place) end)
end

function Teleports.ToWaypoint()
    s_Queue:Add(function(player)
        local place = Markers.Waypoint()
        if not place then return Notify.Warning(L("teleports.waypoint.none")) end
        Go(player, place)
    end)
end

function Teleports.ToObjective()
    s_Queue:Add(function(player)
        local place = Markers.Objective(player)
        if not place then return Notify.Warning(L("teleports.objective.none")) end
        Go(player, place)
    end)
end

function Teleports.ToNearest()
    s_Queue:Add(function(player)
        if not s_Watching or not MapPins.Ready then MapPins.Collect(Teleports.ShowUndiscovered) end
        if not Nearest.Valid(Teleports.NearestType) then Teleports.NearestType = Nearest.Default end

        local pin, distance = Nearest.Find(Teleports.NearestType, player:GetWorldPosition(), Teleports.Filtered)
        if not pin then return Notify.Warning(tip("teleports.teleportto.none", { type = Nearest.Label(Teleports.NearestType) })) end
        if not Go(player, pin) then return end
        Notify.Info(tip("teleports.teleportto.done", { name = pin.Name, distance = Distances.Format(distance) }))
    end)
end

function Teleports.Forward()
    s_Queue:Add(function(player)
        local position = player:GetWorldPosition()
        local forward = player:GetWorldForward()
        local distance = Teleports.ForwardDistance
        Go(player, {
            X = position.x + (forward.x * distance),
            Y = position.y + (forward.y * distance),
            Z = position.z
        })
    end)
end

function Teleports.Up()
    s_Queue:Add(function(player)
        local mover = Player.Vehicle(player) or player
        local position = mover:GetWorldPosition()
        Go(player, { X = position.x, Y = position.y, Z = position.z + UP_DISTANCE }, UP_LANDING)
    end)
end

function Teleports.UnlockFastTravel()
    s_Queue:Add(function(player) FastTravelTour.Start(player, Home) end)
end

function Teleports.StopFastTravel()
    s_Queue:Add(function(player)
        if not FastTravelTour.Running() then return Notify.Info(L("teleports.stopft.idle")) end
        FastTravelTour.Stop(player, Home)
    end)
end

function Teleports.FastTravelRunning()
    return FastTravelTour.Running()
end

function Teleports.SetAutoObjective(value)
    Teleports.AutoObjective = value
    if value then Notify.Warning(L("teleports.autoobjective.warn")) end
end

function Teleports.Capture()
    s_Queue:Add(function()
        local read, added, total = MapPins.Capture()
        Notify.Info(tip("teleports.capture.done", { read = read, added = added, total = total }))
        s_Watching = false
    end)
end

function Teleports.SaveHere(name)
    s_Queue:Add(function(player)
        local position = player:GetWorldPosition()
        if not name or name == "" then name = tip("teleports.custom.default", { count = #Teleports.Custom + 1 }) end
        table.insert(Teleports.Custom, {
            Name = name,
            X = position.x,
            Y = position.y,
            Z = position.z,
            Category = ""
        })
        s_Remeasure = true
    end)
end

function Teleports.MoveHere(spot)
    s_Queue:Add(function(player)
        local position = player:GetWorldPosition()
        spot.X = position.x
        spot.Y = position.y
        spot.Z = position.z
        s_Remeasure = true
    end)
end

function Teleports.Delete(spot)
    List.Remove(Teleports.Custom, spot)
end

function Teleports.DeleteAll()
    for index = #Teleports.Custom, 1, -1 do Teleports.Custom[index] = nil end
    s_Remeasure = true
    Notify.Success(L("teleports.custom.deleteall.done"))
end

function Teleports.Bind(store)
    store:Bind("Teleports", Teleports, {
        "SafeLanding", "ShowUndiscovered", "AutoWaypoint", "AutoObjective", "ForwardDistance", "FastTravelWait", "SortBy",
        "District", "Area", "NearestType", "ShowDistance", "ShowPanel", "Custom"
    })
end

function Teleports.Initialize()
    if not Nearest.Valid(Teleports.NearestType) then Teleports.NearestType = Nearest.Default end
    Landing.Initialize()
end

local function Match(list, value, same)
    for _, item in ipairs(list) do
        if item == value or (same and same(item, value)) then return item end
    end
    return ""
end

local function Districts()
    local lists = AreaLists()
    local districts = Listing.Districts(lists)
    Teleports.Districts = districts
    if #districts == 0 then return end

    if Teleports.District ~= "" then Teleports.District = Match(districts, Teleports.District) end
    s_AreaDistrict = Teleports.District

    local areas = Listing.Areas(lists, Teleports.District)
    Teleports.Areas = areas
    if Teleports.Area ~= "" then Teleports.Area = Match(areas, Teleports.Area, Listing.SameArea) end
end

local function Measure(player)
    local position = player:GetWorldPosition()
    Distances.Update(position, { Teleports.Custom, MapPins.All, Locations.All }, s_Remeasure)
end

local function Watched(player, now)
    if not s_Watching or s_CollectedUndiscovered ~= Teleports.ShowUndiscovered then
        s_Watching = true
        s_CollectedUndiscovered = Teleports.ShowUndiscovered
        s_Remeasure = true
        Try("Map pins", MapPins.Collect, Teleports.ShowUndiscovered)
    end
    if not Locations.Loaded then
        s_Remeasure = true
        Try("Locations", Locations.Load)
    end
    if s_Remeasure then Try("Districts", Districts) end

    if s_Remeasure or now >= s_NextDistance then
        s_NextDistance = now + DISTANCE_INTERVAL
        Try("Distances", Measure, player)
        s_Remeasure = false
    end
end

local function AutoGo(player, place, kind)
    if not Go(player, place) then return false end
    Notify.Info(L(kind == "Objective" and "teleports.autoobjective.done" or "teleports.autowaypoint.done"))
    return true
end

function Teleports.Update(player)
    local now = os.clock()
    Try("Auto teleport", Auto.Update, player, now, Teleports.AutoWaypoint, Teleports.AutoObjective, AutoGo)

    if s_LandingUntil > 0 and now >= s_LandingUntil then
        s_LandingUntil = 0
        Landing.Hold(OWNER, false)
    end

    s_Queue:Flush(player)
    if not Try("Fast travel unlock", FastTravelTour.Update, player, Teleports.FastTravelWait, Home) and FastTravelTour.Running() then
        FastTravelTour.Shutdown(not Teleport.Blocked(player) and player or nil)
        Home(true)
        Notify.Warning(L("teleports.unlockft.failed"))
    end

    if s_Watch:Active(now) then
        Watched(player, now)
    elseif s_Watching then
        s_Watching = false
    end
end

function Teleports.Reset()
    s_Queue:Clear()
    FastTravelTour.Reset()
    Auto.Reset()
    s_Watching = false
    s_LandingUntil = 0
    Landing.Hold(OWNER, false)
    MapPins.Clear()
    Distances.Reset()
end

function Teleports.Shutdown(player)
    s_Queue:Clear()
    FastTravelTour.Shutdown(player)
    Landing.Hold(OWNER, false)
end

return Teleports
