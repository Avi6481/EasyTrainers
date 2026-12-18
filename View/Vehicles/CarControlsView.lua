local Ref = require("Core/Ref")
local Submenu = require("Navigation/Submenu")
local Widgets = require("Widgets/Widgets")
local Rows = require("View/Rows")
local Vehicles = require("Features/Vehicles/Vehicles")

local CarControlsView = {}

local Car = Vehicles.CarControls
local Row = Rows.Prefix("vehicles.car.")

local s_Sirens = nil
local s_Stations = nil

local s_Siren = Ref.New(function() return Car.State().Siren end, function(index) Vehicles.Car("siren", index) end)
local s_Radio = Ref.New(function() return Car.State().Radio end, function(index) Vehicles.Car("radio", index) end)

local function Sirens()
    if s_Sirens then return s_Sirens end

    s_Sirens = Rows.Choices(Car.Sirens, "vehicles.car.sirens.")
    return s_Sirens
end

local function Stations()
    if s_Stations then return s_Stations end

    s_Stations = { { Label = L("vehicles.car.stations.off"), Tip = "" } }
    for _, station in ipairs(Car.Stations()) do table.insert(s_Stations, { Label = station.Label, Tip = "" }) end
    return s_Stations
end

local function Shown(key)
    if key == "" then return "" end
    return L(key)
end

local function OpenAll()
    Vehicles.Car("open")
end

local function CloseAll()
    Vehicles.Car("close")
end

local function WindowsDown()
    Vehicles.Car("windown")
end

local function WindowsUp()
    Vehicles.Car("winup")
end

local function Doors(state)
    Rows.Button("vehicles.car.open", OpenAll)
    Rows.Button("vehicles.car.close", CloseAll)
    for _, door in ipairs(Car.Doors) do
        if Row.Value(door.Key, Shown(state.Doors[door.Seat] or ""), true) then Vehicles.Car("door", door.Seat) end
    end
end

local function Windows()
    Widgets.Break(L("vehicles.car.windows"))
    Rows.Button("vehicles.car.windown", WindowsDown)
    Rows.Button("vehicles.car.winup", WindowsUp)
end

local function Controls(state)
    Widgets.Break(L("vehicles.car.car"))
    if Rows.Value("vehicles.car.engine", Shown(state.Engine), true) then Vehicles.Engine() end
    Rows.Button("vehicles.car.horn", Vehicles.Honk)
    Rows.Dropdown("vehicles.car.siren", s_Siren, Sirens())
    if Rows.Value("vehicles.car.dome", Shown(state.Dome), true) then Vehicles.Car("dome") end
end

local function Radio()
    Widgets.Break(L("vehicles.car.radio"))
    Rows.Dropdown("vehicles.car.station", s_Radio, Stations())
end

local function View()
    Car.Watch()
    local state = Car.State()

    Doors(state)
    Windows()
    Controls(state)
    Radio()
end

CarControlsView.Menu = Submenu.Create("vehicles.car.label", View)

return CarControlsView
