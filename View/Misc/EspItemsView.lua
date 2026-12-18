local Ref = require("Core/Ref")
local Submenu = require("Navigation/Submenu")
local Widgets = require("Widgets/Widgets")
local Rows = require("View/Rows")
local Esp = require("Features/Misc/Esp/Esp")

local EspItemsView = {}

local s_Rarity = Ref.Choice(Esp, "Rarity", Esp.Rarities)
local s_Iconic = Ref.Field(Esp, "IconicOnly")
local s_HideScanned = Ref.Field(Esp, "HideScanned")
local s_Most = Ref.Field(Esp, "LootMost")
local s_Outline = Ref.Field(Esp, "LootOutline")
local s_Labels = Ref.Field(Esp, "LootLabels")
local s_Type = Ref.Field(Esp, "LootType")
local s_Weapons = Ref.Field(Esp, "LootWeapons")
local s_Wear = Ref.Field(Esp, "LootWear")
local s_Use = Ref.Field(Esp, "LootUse")
local s_Junk = Ref.Field(Esp, "LootJunk")
local s_Craft = Ref.Field(Esp, "LootCraft")
local s_Shards = Ref.Field(Esp, "LootShards")
local s_Rarities = nil

local function Rarities()
    s_Rarities = s_Rarities or Rows.Choices(Esp.Rarities, "misc.esp.items.rarities.", { Lower = true })
    return s_Rarities
end

local function View()
    Rows.Dropdown("misc.esp.items.rarity", s_Rarity, Rarities())
    Rows.Toggle("misc.esp.items.iconic", s_Iconic)
    Rows.Toggle("misc.esp.items.hidescanned", s_HideScanned)
    Rows.SliderInt("misc.esp.items.most", s_Most, 1, 24, 1, "%d")
    Rows.Toggle("misc.esp.items.outline", s_Outline)
    Rows.Toggle("misc.esp.items.labels", s_Labels)
    Rows.Toggle("misc.esp.items.type", s_Type)

    Widgets.Break(L("misc.esp.items.kinds"))
    Rows.Toggle("misc.esp.items.weapons", s_Weapons)
    Rows.Toggle("misc.esp.items.wear", s_Wear)
    Rows.Toggle("misc.esp.items.use", s_Use)
    Rows.Toggle("misc.esp.items.junk", s_Junk)
    Rows.Toggle("misc.esp.items.craft", s_Craft)
    Rows.Toggle("misc.esp.items.shards", s_Shards)
end

EspItemsView.Menu = Submenu.Create("misc.esp.items.title", View)

return EspItemsView
