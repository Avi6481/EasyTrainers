local Define = require("Features/Hotkeys/Define")
local Esp = require("Features/Misc/Esp/Esp")

local Toggle, Slider = Define.Toggle, Define.Slider

local METRES = "%.0f m"

local EspHotkeys = {
    Slider("EspPeople", "misc.esp.people", Esp, "PeopleRange", METRES, { Field = "People", Break = "misc.esp.title" }),
    Slider("EspDevices", "misc.esp.devices", Esp, "DeviceRange", METRES, { Field = "Devices" }),
    Slider("EspItems", "misc.esp.items", Esp, "ItemRange", METRES, { Field = "Items" }),
    Slider("EspProps", "misc.esp.props", Esp, "PropRange", METRES, { Field = "Props" }),
    Slider("EspCars", "misc.esp.cars", Esp, "CarRange", METRES, { Field = "Cars" }),
    Slider("EspQuests", "misc.esp.quests", Esp, "QuestRange", METRES, { Field = "Quests" }),
    Toggle("EspLine", "misc.esp.people.line", Esp, "Line"),
    Toggle("EspEdge", "misc.esp.people.edge", Esp, "Edge")
}

return EspHotkeys
