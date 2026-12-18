local Safe = require("Core/Safe")
local GameText = require("Utils/GameText")
local Notify = require("Utils/Notify")
local Player = require("Utils/Player")
local Vehicle = require("Utils/Vehicle")
local Spawner = require("Features/Vehicles/Spawner")

local CarControls = {}

CarControls.Doors = {
    { Key = "fl", Seat = "seat_front_left" },
    { Key = "fr", Seat = "seat_front_right" },
    { Key = "bl", Seat = "seat_back_left" },
    { Key = "br", Seat = "seat_back_right" },
    { Key = "trunk", Seat = "trunk" },
    { Key = "hood", Seat = "hood" }
}

CarControls.Sirens = { "off", "lights", "sound", "both" }

local STATIONS = {
    "Downtempo", "AggroIndie", "GrowlFM", "Jazz", "ElectroIndie", "MinimTech", "Metal", "Pop",
    "Impulse", "HipHop", "HKGN", "AggroTechno", "Latino", "AttRock", "DarkStar"
}
local BODYWORK = { door = true, open = true, close = true, windown = true, winup = true, dome = true }
local OPEN = "vehicles.car.state.open"
local CLOSED = "vehicles.car.state.closed"
local GONE = "vehicles.car.state.gone"
local ON = "vehicles.car.state.on"
local OFF = "vehicles.car.state.off"
local DOOR_OPEN = 1
local DOOR_GONE = 2
local HONK_TIME = 0.8
local REFRESH = 0.5
local SOON = 1
local WATCH = 1

local s_Stations = nil
local s_State = { Doors = {}, Engine = "", Dome = "", Siren = 1, Radio = 1 }
local s_Next = 0
local s_WatchUntil = 0
local s_Names = {}

local function Name(text)
    local name = s_Names[text]
    if not name then
        name = CName.new(text)
        s_Names[text] = name
    end
    return name
end

local function Hash(entity)
    return entity and Safe.Call(function() return entity:GetEntityID().hash end)
end

local function Mounted(player, vehicle)
    local hash = Hash(vehicle)
    return hash ~= nil and Hash(Vehicle.Mounted(player)) == hash
end

local function PS(vehicle)
    return vehicle and Safe.Call(function() return vehicle:GetVehiclePS() end)
end

local function HasTag(entity, tag)
    return Safe.Call(function() return Game.GetStatusEffectSystem():HasStatusEffectWithTag(entity:GetEntityID(), Name(tag)) end) == true
end

function CarControls.Stations()
    if s_Stations then return s_Stations end

    s_Stations = {}
    for _, key in ipairs(STATIONS) do
        local record = Safe.Call(function() return TweakDB:GetRecord("RadioStation." .. key) end)
        local ui = record and Safe.Call(function() return record:Index() end)
        if ui then
            local title = GameText.Get(Safe.Call(function() return record:DisplayName() end), nil)
            if not title or title:find("^LocKey") then title = key end
            table.insert(s_Stations, { Label = title, Ui = ui })
        end
    end
    return s_Stations
end

local function Target(player)
    return Vehicle.Mounted(player) or Spawner.Last()
end

local function SendPS(vehicle, evt)
    local ps = PS(vehicle)
    if not ps then return false end
    -- the quest door, engine and dome events only work on the car's persistent state, queued straight to the car they do nothing
    Game.GetPersistencySystem():QueuePSEvent(ps:GetID(), ps:GetClassName(), evt)
    return true
end

local function HasDoor(vehicle, seat)
    if Vehicle.Kind(vehicle) ~= "car" then return false end
    if seat == "trunk" then return not vehicle:MatchVisualTag(Name("NoTrunk")) end
    if seat == "hood" then return not vehicle:MatchVisualTag(Name("NoHood")) end
    return Vehicle.HasSeat(vehicle, seat)
end

local function DoorState(vehicle, seat)
    local ps = PS(vehicle)
    return ps and Safe.Call(function() return EnumInt(ps:GetDoorState(EVehicleDoor[seat])) end)
end

local function DoorText(vehicle, seat)
    if not vehicle or not Safe.Call(HasDoor, vehicle, seat) then return "" end
    local state = DoorState(vehicle, seat)
    if not state then return "" end
    if state == DOOR_OPEN then return OPEN end
    if state == DOOR_GONE then return GONE end
    return CLOSED
end

local function HasSiren(vehicle)
    local data = Vehicle.Data(vehicle)
    return data ~= nil and Safe.Call(function() return data:UseAuxiliary() end) == true
end

local function SirenChoice(vehicle)
    local ps = PS(vehicle)
    if not ps or not HasSiren(vehicle) then return 1 end
    local choice = 1
    if ps:GetSirenLightsState() then choice = choice + 1 end
    if ps:GetSirenSoundsState() then choice = choice + 2 end
    return choice
end

local function RadioUi(vehicle)
    if not vehicle:IsRadioReceiverActive() then return -1 end
    return RadioStationDataProvider.GetRadioStationUIIndex(vehicle:GetCurrentRadioIndex())
end

local function RadioChoice(vehicle)
    local ui = Safe.Call(RadioUi, vehicle)
    if not ui or ui < 0 then return 1 end
    for index, station in ipairs(CarControls.Stations()) do
        if station.Ui == ui then return index + 1 end
    end
    return 1
end

local function Refresh(player)
    local vehicle = Target(player)
    for _, door in ipairs(CarControls.Doors) do s_State.Doors[door.Seat] = DoorText(vehicle, door.Seat) end
    s_State.Engine, s_State.Dome, s_State.Siren, s_State.Radio = "", "", 1, 1
    if not vehicle then return end

    s_State.Engine = Safe.Call(function() return vehicle:IsEngineTurnedOn() end) and ON or OFF
    local ps = PS(vehicle)
    if ps and Vehicle.Kind(vehicle) == "car" then s_State.Dome = Safe.Call(function() return ps:GetCrystalDomeState() end) and ON or OFF end
    s_State.Siren = Safe.Call(SirenChoice, vehicle) or 1
    s_State.Radio = RadioChoice(vehicle)
end

local function Soon()
    s_Next = os.clock() + SOON
end

local function Refusal(player, vehicle, id)
    if vehicle:IsDestroyed() then return "notify.vehicles.car.wrecked" end
    local mounted = Mounted(player, vehicle)
    if vehicle:IsInQuestOrScenePhysicsState() or (mounted and (Vehicle.StoryRide(player) or Player.SceneLocks(player))) then
        return "notify.vehicles.story.scene"
    end

    local kind = Vehicle.Kind(vehicle)
    if id == "radio" then
        if kind == "tank" then return "notify.vehicles.car.noradio" end
        return nil
    end
    if mounted and (not Player.IsDriver(player) or not Player.AtTheWheel(player)) then return "notify.vehicles.driveronly" end
    if BODYWORK[id] and kind == "bike" then return "notify.vehicles.car.bike" end
    if BODYWORK[id] and kind == "tank" then return "notify.vehicles.notthis" end
    if id == "engine" and (vehicle:IsVehicleOnStateLocked() or vehicle:IsQuest()) then return "notify.vehicles.car.enginelocked" end
    return nil
end

local function Door(_, vehicle, seat)
    if not HasDoor(vehicle, seat) then
        if seat == "trunk" then return Notify.Warning(L("notify.vehicles.car.notrunk")) end
        if seat == "hood" then return Notify.Warning(L("notify.vehicles.car.nohood")) end
        return Notify.Warning(L("notify.vehicles.car.nodoor"))
    end

    local state = DoorState(vehicle, seat)
    if not state then return end
    if state == DOOR_GONE then return Notify.Warning(L("notify.vehicles.car.gone")) end

    local opening = state ~= DOOR_OPEN
    local evt = VehicleQuestChangeDoorStateEvent.new()
    evt.door = EVehicleDoor[seat]
    evt.forceScene = false
    evt.newState = opening and EQuestVehicleDoorState.ForceOpen or EQuestVehicleDoorState.ForceClose
    if not SendPS(vehicle, evt) then return end
    s_State.Doors[seat] = opening and OPEN or CLOSED
    Soon()
end

local function AllDoors(vehicle, opening)
    local evt = VehicleQuestChangeDoorStateEvent.new()
    evt.forceScene = false
    -- OpenAll would also try all six slots, OpenAllRegular only opens the doors of the car's own seats
    evt.newState = opening and EQuestVehicleDoorState.OpenAllRegular or EQuestVehicleDoorState.CloseAll
    if not SendPS(vehicle, evt) then return end
    Notify.Success(L(opening and "notify.vehicles.car.opened" or "notify.vehicles.car.closed"))
    Soon()
end

local function Windows(vehicle, down)
    local data = Vehicle.Data(vehicle)
    local seats = Vehicle.Seats(vehicle)
    if not data or not data:WindowsRollDown() or #seats == 0 then return Notify.Warning(L("notify.vehicles.car.nowindows")) end

    for _, seat in ipairs(seats) do
        local evt = VehicleExternalWindowRequestEvent.new()
        evt.slotName = seat
        evt.shouldOpen = down
        vehicle:QueueEvent(evt)
    end
    Notify.Success(L(down and "notify.vehicles.car.windowsdown" or "notify.vehicles.car.windowsup"))
end

local function Engine(_, vehicle)
    local running = vehicle:IsEngineTurnedOn()
    local evt = VehicleQuestToggleEngineEvent.new()
    evt.toggle = not running
    evt.lockState = VehicleQuestEngineLockState.DontToggleIfLocked
    evt.vehicleOnEngineOff = false
    if not SendPS(vehicle, evt) then return end
    s_State.Engine = running and OFF or ON
    Notify.Success(L(running and "notify.vehicles.car.engineoff" or "notify.vehicles.car.engineon"))
    Soon()
end

local function Honk(_, vehicle)
    local ps = PS(vehicle)
    if not ps or not ps:IsHornEnabled() then return Notify.Warning(L("notify.vehicles.car.nohorn")) end

    local evt = VehicleQuestHornEvent.new()
    evt.honkTime = HONK_TIME
    vehicle:QueueEvent(evt)
    local stims = Safe.Call(function() return vehicle:GetStimBroadcasterComponent() end)
    if stims then stims:TriggerSingleBroadcast(vehicle, gamedataStimType.VehicleHorn) end
end

local function Dome(_, vehicle)
    local ps = PS(vehicle)
    if not ps then return end
    if ps:GetIsCrystalDomeQuestModified() then return Notify.Warning(L("notify.vehicles.car.domestory")) end

    local shut = not ps:GetCrystalDomeState()
    local evt = VehicleQuestCrystalDomeEvent.new()
    evt.toggle = shut
    -- without this the game marks the dome as story controlled and stops opening and closing it with the car, for good in that save
    evt.removeQuestControl = true
    if not SendPS(vehicle, evt) then return end
    s_State.Dome = shut and ON or OFF
    Soon()
end

local function Siren(_, vehicle, choice)
    if not HasSiren(vehicle) then
        s_State.Siren = 1
        return Notify.Warning(L("notify.vehicles.car.nosiren"))
    end

    local parts = vehicle:GetVehicleComponent()
    if not parts then return end
    local mode = choice - 1
    -- the quest siren event writes the light state before the toggle reads it, so the light bar never switched. the direct call doesn't
    parts:ToggleLightsAndSirens(mode == 1 or mode == 3, mode == 2 or mode == 3)
    s_State.Siren = choice
    Soon()
end

local function RadioLocked(player, vehicle)
    if HasTag(vehicle, "VehicleBlockRadioInput") or HasTag(player, "VehicleBlockRadioInput") then return true end
    local defs = GetAllBlackboardDefs().UIGameData
    local board = Game.GetBlackboardSystem():Get(defs)
    return board ~= nil and not board:GetBool(defs.Popup_Radio_Enabled)
end

local function RadioEngine(ui)
    for engine = 0, RadioStationDataProvider.GetStationsCount() - 1 do
        if RadioStationDataProvider.GetRadioStationUIIndex(engine) == ui then return engine end
    end
    return -1
end

local function Radio(player, vehicle, choice)
    if RadioLocked(player, vehicle) then
        s_Next = 0
        return Notify.Warning(L("notify.vehicles.car.radiolocked"))
    end

    local station = CarControls.Stations()[choice - 1]
    local ui = station and station.Ui or -1
    s_State.Radio = station and choice or 1
    Soon()
    if Mounted(player, vehicle) then
        local slots = Safe.Call(function() return player:GetQuickSlotsManager() end)
        if slots then return slots:SendRadioEvent(ui >= 0, ui >= 0, ui) end
    end

    -- sent to V on foot the pocket radio would switch on too, so a parked car only gets it straight
    local evt = VehicleRadioEvent.new()
    evt.toggle = ui >= 0
    evt.setStation = ui >= 0
    evt.station = ui >= 0 and RadioEngine(ui) or -1
    vehicle:QueueEvent(evt)
end

local ACTIONS = {
    door = Door,
    open = function(_, vehicle) AllDoors(vehicle, true) end,
    close = function(_, vehicle) AllDoors(vehicle, false) end,
    windown = function(_, vehicle) Windows(vehicle, true) end,
    winup = function(_, vehicle) Windows(vehicle, false) end,
    engine = Engine,
    horn = Honk,
    dome = Dome,
    siren = Siren,
    radio = Radio
}

function CarControls.Run(player, id, value)
    local action = ACTIONS[id]
    if not action then return end

    local vehicle = Target(player)
    if not vehicle then
        s_Next = 0
        return Notify.Warning(L("notify.vehicles.car.none"))
    end

    local why = Refusal(player, vehicle, id)
    if why then
        s_Next = 0
        return Notify.Warning(L(why))
    end
    action(player, vehicle, value)
end

function CarControls.State()
    return s_State
end

function CarControls.Watch()
    s_WatchUntil = os.clock() + WATCH
end

function CarControls.Update(player, now)
    if now > s_WatchUntil or now < s_Next then return end
    s_Next = now + REFRESH
    Refresh(player)
end

function CarControls.Reset()
    s_Next = 0
    s_WatchUntil = 0
    s_State.Doors = {}
    s_State.Engine, s_State.Dome, s_State.Siren, s_State.Radio = "", "", 1, 1
end

return CarControls
