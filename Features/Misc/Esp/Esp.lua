local Aim = require("Utils/Aim")
local Hud = require("Utils/Hud")
local Math = require("Utils/Math")
local Notify = require("Utils/Notify")
local EspOptions = require("Features/Misc/Esp/EspOptions")
local EspText = require("Features/Misc/Esp/EspText")
local EspTargets = require("Features/Misc/Esp/EspTargets")
local EspOutline = require("Features/Misc/Esp/EspOutline")
local EspPeople = require("Features/Misc/Esp/EspPeople")
local EspLoot = require("Features/Misc/Esp/EspLoot")
local EspProps = require("Features/Misc/Esp/EspProps")
local EspWalk = require("Features/Misc/Esp/EspWalk")
local EspDraw = require("Features/Misc/Esp/EspDraw")

local Esp = EspOptions

local KIND = EspTargets.Kinds
local TICK = 0.25
local WALK_WAIT = 0.1
local BEATS = 1000
local HIDE_SCANNING = { [1] = true, [3] = true }
local HIDE_AIMING = { [2] = true, [3] = true }

local s_Fresh = true
local s_Veiled = false
local s_NextTick = 0
local s_NextWalk = 0
local s_Beat = 0

local function On(now)
    return now.People or now.Devices or EspWalk.Walks(now)
end

local function KindOn(kind, now)
    if kind == KIND.Person then return now.People end
    if kind == KIND.Drone or kind == KIND.Device then return now.Devices end
    if kind == KIND.Loot then return now.Items end
    if kind == KIND.Car then return now.Cars end
    if kind == KIND.Prop then return now.Props end
    return now.Quests
end

local function KindRange(kind, now)
    if kind == KIND.Person then return now.PeopleRange end
    if kind == KIND.Drone or kind == KIND.Device then return now.DeviceRange end
    if kind == KIND.Loot then return now.ItemRange end
    if kind == KIND.Car then return now.CarRange end
    if kind == KIND.Prop then return now.PropRange end
    return now.QuestRange
end

local function DropUnwanted(now, clock)
    for _, target in ipairs(EspTargets.List()) do
        if not target.Gone and not KindOn(target.Kind, now) then EspTargets.Drop(target, clock) end
    end
end

local function Smoothstep(value)
    local t = Math.Clamp(value, 0, 1)
    return t * t * (3 - 2 * t)
end

local function DimOf(target, now)
    if not now.Fade or target.Fights or target.ForQuest then return 1 end
    local range = math.max(KindRange(target.Kind, now), 1)
    return 1 - 0.6 * Smoothstep((target.Far / range - 0.3) / 0.7)
end

local function ReadTarget(target, object, player, now, clock)
    local kind = target.Kind
    if kind <= KIND.Drone then return EspPeople.Read(target, object, player, now) end
    if not EspWalk.Due(target, clock, s_Fresh) then return true end

    if kind == KIND.Device then return EspWalk.ReadDevice(target, object, now) end
    if kind == KIND.Loot then return EspLoot.Read(target, object, now, s_Fresh) end
    if kind == KIND.Car then return EspWalk.ReadCar(target, object, player, now) end
    if kind == KIND.Prop then return EspProps.Read(target, object, now) end
    return EspWalk.ReadQuest(target, object, now)
end

local function ReadTargets(player, now, clock)
    local here = EspTargets.Point(player)
    if not here then return end

    for _, target in ipairs(EspTargets.List()) do
        if not target.Gone then
            local object = EspTargets.Object(target)
            if not object then
                EspTargets.Drop(target, clock)
            else
                if not target.Still or not target.Placed then
                    target.Placed = true
                    target.Spot = EspTargets.Point(object) or target.Spot
                end
                target.Far = Math.Distance(here, target.Spot)
                if ReadTarget(target, object, player, now, clock) then
                    target.Dim = DimOf(target, now)
                    EspOutline.Glow(target, object, EspOutline.For(target, now), clock)
                else
                    EspTargets.Drop(target, clock, object)
                end
            end
        end
    end
    s_Fresh = false
end

local function Veiled(player, now)
    if HIDE_SCANNING[now.HideWhen] and Aim.Scanning(player) then return true end
    if HIDE_AIMING[now.HideWhen] and Aim.Aiming(player) then return true end
    return false
end

local function Clear(send)
    EspTargets.Clear(send, os.clock())
    EspWalk.Reset()
    EspPeople.Reset()
    EspLoot.Reset()
    EspDraw.Reset()
    EspText.Forget()
    EspOptions.Forget()
    s_Fresh = true
    s_Veiled = false
    s_NextTick, s_NextWalk, s_Beat = 0, 0, 0
end

local function Tick(player, now, clock)
    s_Beat = (s_Beat + 1) % BEATS
    if s_Beat % 4 == 0 or (s_Beat % 2 == 0 and now.Who < 2) then EspPeople.Find(player, clock, now) end
    ReadTargets(player, now, clock)
    s_Veiled = Veiled(player, now)
end

function Esp.Update(player)
    local now = EspOptions.Refresh()
    local clock = os.clock()
    EspTargets.Sweep(false, clock)
    if EspOptions.Changed() then
        s_Fresh = true
        s_Beat, s_NextTick = BEATS - 1, 0
        EspWalk.Stop()
        DropUnwanted(now, clock)
    end

    if not On(now) then
        if #EspTargets.List() > 0 then DropUnwanted(now, clock) end
        return
    end
    if not player or Hud.Hidden() then return end

    if clock >= s_NextWalk then
        s_NextWalk = clock + WALK_WAIT
        EspWalk.Step(player, now, clock)
    end
    if clock < s_NextTick then return end
    s_NextTick = clock + TICK
    Tick(player, now, clock)
    DropUnwanted(now, clock)
end

function Esp.Draw()
    EspDraw.Draw(EspOptions.Now, s_Veiled, os.clock())
end

function Esp.Reset()
    Clear(true)
end

function Esp.Shutdown(player)
    Clear(player ~= nil)
end

function Esp.ResetAll()
    EspOptions.Restore()
    Notify.Success(L("misc.esp.reset.done"))
end

function Esp.CountText()
    local now = EspOptions.Now
    if not On(now) then return L("misc.esp.showing.nothing") end

    local people, devices, items, props, others = 0, 0, 0, 0, 0
    for _, target in ipairs(EspTargets.List()) do
        if not target.Gone then
            local kind = target.Kind
            if kind == KIND.Person then
                people = people + 1
            elseif kind == KIND.Drone or kind == KIND.Device then
                devices = devices + 1
            elseif kind == KIND.Loot then
                items = items + 1
            elseif kind == KIND.Prop then
                props = props + 1
            else
                others = others + 1
            end
        end
    end

    local text = ""
    if now.People then text = EspText.Join(text, EspText.Fill("misc.esp.showing.people", { count = people }), ", ") end
    if now.Devices then text = EspText.Join(text, EspText.Fill("misc.esp.showing.devices", { count = devices }), ", ") end
    if now.Items then text = EspText.Join(text, EspText.Fill("misc.esp.showing.items", { count = items }), ", ") end
    if now.Props then text = EspText.Join(text, EspText.Fill("misc.esp.showing.props", { count = props }), ", ") end
    if now.Cars or now.Quests then
        text = EspText.Join(text, EspText.Fill("misc.esp.showing.other", { count = others }), ", ")
    end
    return text
end

return Esp
