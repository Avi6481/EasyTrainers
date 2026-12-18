local Safe = require("Core/Safe")
local Session = require("Core/Session")

local Hud = {}

local HUD_LAYER = "inkHUDLayer"
local ARCHIVE_RECHECK = 10
local MAX_DEPTH = 32
local MAX_STEPS = 64
local MIN_UNIT = 0.05
local MIN_SIZE = 2
local REFERENCE_WIDTH = 3840
local REFERENCE_HEIGHT = 2160
local SAMPLE = 1000
local UNIT_LOW = 0.6
local UNIT_HIGH = 1.6
local HOST_CLASS = "CustomAnimationsHudGameController"
local BASE_WINDOW = "Base Window"
local MAX_HOSTS = 8

local s_LayerName = nil
local s_Archives = {}
local s_Hosts = {}
local s_Watching = false

function Hud.InMenu()
    local ok, inMenu = pcall(function()
        local defs = Game.GetAllBlackboardDefs()
        local blackboard = Game.GetBlackboardSystem():Get(defs.UI_System)
        return blackboard ~= nil and blackboard:GetBool(defs.UI_System.IsInMenu)
    end)
    return ok and inMenu == true
end

function Hud.PhotoMode()
    return Safe.Call(function() return Game.GetPhotoModeSystem():IsPhotoModeActive() end) == true
end

function Hud.Loading()
    return not Session.InGame()
end

function Hud.Hidden()
    return Hud.Loading() or Hud.InMenu() or Hud.PhotoMode()
end

function Hud.Window()
    s_LayerName = s_LayerName or CName.new(HUD_LAYER)
    local ok, window = pcall(function() return Game.GetInkSystem():GetLayer(s_LayerName):GetVirtualWindow() end)
    if not ok then return nil, window end
    if not window then return nil, "no HUD layer window" end
    return window
end

local function HostOf(controller)
    if Game.NameToString(controller:GetClassName()) ~= HOST_CLASS then return nil end
    return controller:GetRootWidget()
end

local function AddHost(controller)
    local root = Safe.Call(HostOf, controller)
    if root == nil then return end

    for index = #s_Hosts, 1, -1 do
        if not Hud.Alive(s_Hosts[index]) then table.remove(s_Hosts, index) end
    end
    if #s_Hosts >= MAX_HOSTS then table.remove(s_Hosts, 1) end
    table.insert(s_Hosts, root)
end

function Hud.WatchHosts()
    if s_Watching then return end
    s_Watching = true
    ObserveAfter(HOST_CLASS, "OnInitialize", AddHost)
end

function Hud.ForgetHosts()
    s_Hosts = {}
end

local function TopOf(widget)
    local current = widget
    local parent = current:GetParentWidget()
    local steps = 0
    while parent and steps < MAX_STEPS do
        if Game.NameToString(parent:GetName()) == BASE_WINDOW then return current end
        current = parent
        parent = current:GetParentWidget()
        steps = steps + 1
    end
    return current
end

function Hud.Root()
    for index = #s_Hosts, 1, -1 do
        local host = s_Hosts[index]
        if Hud.Alive(host) then
            local top = Safe.Call(TopOf, host)
            if top then return top, false end
        end
    end
    return Hud.Window(), true
end

local function ControllerOf(className)
    s_LayerName = s_LayerName or CName.new(HUD_LAYER)
    local controllers = Game.GetInkSystem():GetLayer(s_LayerName):GetGameControllers()
    for _, controller in ipairs(controllers or {}) do
        if controller and controller:IsA(className) then return controller end
    end
    return nil
end

function Hud.Controller(className)
    return Safe.Call(ControllerOf, className)
end

local function ArchiveLoaded(name)
    if type(ModArchiveExists) ~= "function" then return false end
    return ModArchiveExists(name) == true
end

function Hud.ArchiveExists(name)
    local now = os.clock()
    local known = s_Archives[name]
    if known and (known.Found or now < known.CheckAt) then return known.Found end

    local found = Safe.Call(ArchiveLoaded, name) == true
    s_Archives[name] = { Found = found, CheckAt = now + ARCHIVE_RECHECK }
    return found
end

function Hud.Vector(x, y)
    return Vector2.new({ X = x, Y = y })
end

local function ParentOf(widget)
    return widget:GetParentWidget()
end

function Hud.Alive(widget)
    if widget == nil then return false end
    local ok, parent = pcall(ParentOf, widget)
    return ok and parent ~= nil
end

local function NameOf(widget)
    return Game.NameToString(widget:GetName())
end

function Hud.Name(widget)
    if widget == nil then return nil end
    local ok, name = pcall(NameOf, widget)
    if not ok then return nil end
    return name
end

local function FirstChild(widget)
    if not widget:IsA("inkCompoundWidget") or widget:GetNumChildren() == 0 then return nil end
    return widget:GetWidgetByIndex(0)
end

function Hud.Inner(widget)
    if widget == nil then return nil end
    return Safe.Call(FirstChild, widget)
end

local function UnitOf(widget)
    local unit = 1
    local current = widget:GetParentWidget()
    local steps = 0
    while current and steps < MAX_DEPTH do
        unit = unit * current:GetScale().X
        current = current:GetParentWidget()
        steps = steps + 1
    end
    if unit < MIN_UNIT then return 1 end
    return unit
end

function Hud.UnitOf(widget)
    if widget == nil then return 1 end
    return Safe.Call(UnitOf, widget) or 1
end

local function Shown(widget)
    local current = widget
    local steps = 0
    while current and steps < MAX_DEPTH do
        if not current:IsVisible() then return false end
        current = current:GetParentWidget()
        steps = steps + 1
    end
    return true
end

function Hud.OnScreen(widget)
    if not Hud.Alive(widget) then return false end
    return Safe.Call(Shown, widget) == true
end

local function Spot(widget)
    local x, y, scaleX, scaleY = 0, 0, 1, 1
    local current = widget
    local steps = 0
    while current and steps < MAX_STEPS do
        local parent = current:GetParentWidget()
        if not parent or not parent:IsA("inkCompoundWidget") then break end

        local at = parent:GetChildPosition(current)
        local size = parent:GetChildSize(current)
        local move = current:GetTranslation()
        local scale = current:GetScale()
        local pivot = current:GetRenderTransformPivot()
        x = at.X + move.X + (size.X * pivot.X * (1 - scale.X)) + (x * scale.X)
        y = at.Y + move.Y + (size.Y * pivot.Y * (1 - scale.Y)) + (y * scale.Y)
        scaleX = scaleX * scale.X
        scaleY = scaleY * scale.Y
        current = parent
        steps = steps + 1
    end
    return { X = x, Y = y, ScaleX = scaleX, ScaleY = scaleY, Top = current }
end

function Hud.Reference()
    local width, height = GetDisplayResolution()
    local scale = math.min(width / REFERENCE_WIDTH, height / REFERENCE_HEIGHT)
    return scale, (width - (REFERENCE_WIDTH * scale)) * 0.5, (height - (REFERENCE_HEIGHT * scale)) * 0.5
end

local function ScreenMap(top)
    local first = WidgetUtils.LocalToGlobal(top, Hud.Vector(0, 0))
    local second = WidgetUtils.LocalToGlobal(top, Hud.Vector(SAMPLE, SAMPLE))
    local unitX = (second.X - first.X) / SAMPLE
    local unitY = (second.Y - first.Y) / SAMPLE
    local scale = Hud.Reference()
    if not (unitX > scale * UNIT_LOW and unitX < scale * UNIT_HIGH and unitY > scale * UNIT_LOW and unitY < scale * UNIT_HIGH) then return nil end
    return { X = first.X, Y = first.Y, UnitX = unitX, UnitY = unitY }
end

local function SizeMap(top)
    local size = top:GetSize()
    if not (size.X > 1 and size.Y > 1) then return nil end
    local width, height = GetDisplayResolution()
    return { X = 0, Y = 0, UnitX = width / size.X, UnitY = height / size.Y }
end

local function Map(top)
    local map = Safe.Call(ScreenMap, top) or Safe.Call(SizeMap, top)
    if map then return map end

    local scale, left, up = Hud.Reference()
    return { X = left, Y = up, UnitX = scale, UnitY = scale }
end

local function SizeOf(widget)
    local parent = widget:GetParentWidget()
    if not parent or not parent:IsA("inkCompoundWidget") then return nil end
    return parent:GetChildSize(widget)
end

function Hud.ScreenBox(widget)
    if not Hud.OnScreen(widget) then return nil end

    local size = Safe.Call(SizeOf, widget)
    if not size or size.X < MIN_SIZE or size.Y < MIN_SIZE then return nil end

    local spot = Safe.Call(Spot, widget)
    if not spot or not spot.Top then return nil end

    local map = Map(spot.Top)
    return {
        X = map.X + (spot.X * map.UnitX),
        Y = map.Y + (spot.Y * map.UnitY),
        W = size.X * spot.ScaleX * map.UnitX,
        H = size.Y * spot.ScaleY * map.UnitY
    }
end

return Hud
