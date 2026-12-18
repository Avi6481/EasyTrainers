local Ref = require("Core/Ref")
local Submenu = require("Navigation/Submenu")
local Widgets = require("Widgets/Widgets")
local Rows = require("View/Rows")
local Items = require("Features/Items/Items")
local Inventory = require("Utils/Inventory")
local ItemBrowserView = require("View/Items/ItemBrowserView")
local EssentialsView = require("View/Items/EssentialsView")
local OwnedView = require("View/Items/OwnedView")

local ItemsView = {}

local Actions = Items.Actions

local MIN_QUANTITY = 1

local Row = Rows.Prefix("items.")

local s_EddiesRef = Ref.Field(Actions, "Eddies")
local s_KitRef = Ref.Field(Actions, "KitQuantity")
local s_DropRef = Ref.Choice(Actions, "DropEddies", Actions.DROP_AMOUNTS)
local s_DropItems = nil
local s_DropShown = {}

local KITS = {
    { Key = "components", Action = Actions.GiveAllCraftingComponents },
    { Key = "upgradecomponents", Action = Actions.GiveUpgradeComponents },
    { Key = "quickhackcomponents", Action = Actions.GiveQuickhackComponents },
    { Key = "maxdocs", Action = Actions.GiveMaxDocs },
    { Key = "bouncebacks", Action = Actions.GiveBounceBacks },
    { Key = "boosters", Action = Actions.GiveBoosters }
}

local function Links()
    Row.Link("catalog", ItemBrowserView.CatalogMenu, ItemBrowserView.Badge("catalog"))
    if Row.Link("owned", ItemBrowserView.OwnedMenu, ItemBrowserView.Badge("owned")) then ItemBrowserView.OpenOwned() end
    Row.Link("mine", OwnedView.MineMenu)
    Row.Link("stash", OwnedView.StashMenu)
    Row.Link("recent", ItemBrowserView.RecentMenu, ItemBrowserView.Badge("recent"))
    Row.Link("essentials", EssentialsView.Menu)
end

local function DropItems()
    if s_DropItems then return s_DropItems end

    s_DropItems = {}
    for index, amount in ipairs(Actions.DROP_AMOUNTS) do
        s_DropShown[amount] = Inventory.Comma(amount)
        s_DropItems[index] = { Label = s_DropShown[amount], Tip = "" }
    end
    return s_DropItems
end

local function DropEddies()
    Rows.Dropdown("items.dropamount", s_DropRef, DropItems())

    local amount = Actions.DropAmount()
    if Widgets.ValueRow(L("items.dropeddies.label"), s_DropShown[amount] or "", true) then
        Items.Run(function(player) Actions.DropMoney(player, amount) end)
    end
    Widgets.Tip(L("items.dropeddies.tip"))
end

local function QuickAdd()
    Widgets.Break(L("items.quickadd"))

    if Widgets.NumberActionInt(L("items.eddies.label"), s_EddiesRef, Actions.MIN_EDDIES, Actions.MAX_EDDIES, Actions.EDDIES_STEP, "%d") then
        local amount = Actions.Eddies
        Items.Run(function() Actions.AddEddies(amount) end)
    end
    Widgets.Tip(L("items.eddies.tip"))
    DropEddies()

    Rows.SliderInt("items.kits.quantity", s_KitRef, MIN_QUANTITY, Actions.MAX_QUANTITY, 1)

    local amount = Actions.KitQuantity
    for _, entry in ipairs(KITS) do EssentialsView.Kit(entry, amount) end

    if Widgets.HoldButton(L("items.recipes.all.label")) then
        Items.Run(function() Actions.Recipes(Actions.UnlockAllRecipes) end)
    end
    Widgets.Tip(L("items.recipes.all.tip"))
end

local function Database()
    Widgets.Break(L("items.database.title"))
    Rows.Button("items.database.reload", Items.Catalog.Reload)
end

local function View()
    Items.Watch()
    if ItemBrowserView.Search() then return end

    Links()
    QuickAdd()
    Database()
end

ItemsView.Menu = Submenu.Create("items.title", View)

return ItemsView
