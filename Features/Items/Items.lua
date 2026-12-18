local Safe = require("Core/Safe")
local Group = require("Core/Group")
local Notify = require("Utils/Notify")
local Player = require("Utils/Player")

local Items = {}

Items.Catalog = require("Features/Items/Catalog")
Items.BrowserState = require("Features/Items/ItemBrowserState")
Items.Actions = require("Features/Items/ItemActions")
Items.Owned = require("Features/Items/Owned")
Items.CraftingComponents = require("Features/Items/ItemsCraftingComponents")
Items.Consumables = require("Features/Items/ItemsConsumables")
Items.Buffs = require("Features/Items/ItemBuffs")
Items.ClothingRecipes = require("Features/Items/ItemClothingRecipes")
Items.GrenadeRecipes = require("Features/Items/ItemGrenadeRecipes")
Items.ModRecipes = require("Features/Items/ItemModRecipes")
Items.QuickhackRecipes = require("Features/Items/ItemQuickhackRecipes")
Items.WeaponRecipes = require("Features/Items/ItemWeaponRecipes")

local WATCH_TIME = 1

local Try = Safe.Tracker()

local s_Queue = Group.Queue("Item action", Try)
local s_Watch = Group.Watch(WATCH_TIME)

function Items.Watch()
    s_Watch:Touch()
end

function Items.Watching()
    return s_Watch:Active()
end

function Items.Run(action)
    s_Queue:Add(action)
end

function Items.Bind(store)
    store:Bind("Items.Browser", Items.BrowserState, { "Quantity" })
    store:Bind("Items.Actions", Items.Actions, { "KitQuantity", "BulkQuantity", "Eddies", "DropEddies" })
    store:Bind("Items.Owned", Items.Owned.Mine, { "Amount", "Tier", "Sort", "HideEquipped" })
    store:Bind("Items.Stash", Items.Owned.Box, { "Amount", "Tier", "Sort" })
end

function Items.Initialize()
    Try("Owned items", Items.Owned.Initialize)
end

local function NotV(player)
    local why = Player.NotV(player)
    if not why then return false end

    if s_Queue:Size() > 0 then
        s_Queue:Clear()
        Notify.Warning(L(why))
    end
    return true
end

function Items.Update(player)
    local now = os.clock()
    if NotV(player) then
        if Items.Watching() then Try("Owned items", Items.Owned.Update, player, now) end
        return
    end

    s_Queue:Flush(player)
    if not Items.Watching() then return end

    if not Items.Catalog.Loaded then Try("Item catalog", Items.Catalog.Step) end
    Try("Item browser", Items.BrowserState.Update, player, now)
    Try("Owned items", Items.Owned.Update, player, now)
end

function Items.Reset()
    s_Queue:Clear()
    Try("Item browser", Items.BrowserState.Reset)
    Try("Owned items", Items.Owned.Reset)
end

function Items.Shutdown()
    s_Queue:Clear()
    Try("Owned items", Items.Owned.Reset)
end

return Items
