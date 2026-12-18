local Ref = require("Core/Ref")
local Submenu = require("Navigation/Submenu")
local Widgets = require("Widgets/Widgets")
local Rows = require("View/Rows")
local Inventory = require("Utils/Inventory")
local Weapons = require("Features/Weapons/Weapons")
local MyWeapons = require("Features/Weapons/MyWeapons")
local MyWeaponsInfo = require("View/Weapons/MyWeaponsInfo")

local MyWeaponsView = {}

local KEY = "weapons.myweapons."
local MAX_MENUS = 256

local Row = Rows.Prefix(KEY)

local s_ShowRef = Ref.Choice(MyWeapons, "Show", MyWeapons.SHOWS)
local s_SortRef = Ref.Choice(MyWeapons, "Sort", MyWeapons.SORTS)
local s_NewTier = 1
local s_NewTierRef = Ref.New(function() return s_NewTier end, function(index) s_NewTier = index end)
local s_Items = {}
local s_Menus = {}
local s_MenuCount = 0
local s_SlotLabels = nil
local s_Count = nil
local s_CountText = nil

local function TierIndex(tier)
    return math.max(1, math.min(MyWeapons.MAX_TIER + 1, MyWeapons.MAX_TIER + 1 - (tier or 0)))
end

local function IndexTier(index)
    return MyWeapons.MAX_TIER + 1 - index
end

local function ShowItems()
    if s_Items.Show then return s_Items.Show end

    s_Items.Show = Rows.Choices(MyWeapons.SHOWS, KEY .. "show.", { Lower = true })
    return s_Items.Show
end

local function SortItems()
    if s_Items.Sort then return s_Items.Sort end

    s_Items.Sort = Rows.Choices(MyWeapons.SORTS, KEY .. "sort.", { Lower = true })
    return s_Items.Sort
end

local function TierItems()
    if s_Items.Tier then return s_Items.Tier end

    local items = {}
    for tier = MyWeapons.MAX_TIER, 0, -1 do
        table.insert(items, { Label = L("weapons.tiers.t" .. tier), Tip = "" })
    end
    s_Items.Tier = items
    return items
end

local function SlotLabel(slot)
    if not s_SlotLabels then
        s_SlotLabels = {}
        for index = 1, MyWeapons.SLOTS do s_SlotLabels[index] = tip(KEY .. "equip.label", { slot = index }) end
    end
    return s_SlotLabels[slot]
end

local function SlotValue(entry, slot)
    local there = MyWeapons.Slots[slot]
    if not there then return L(KEY .. "equip.empty") end
    if there.Key == entry.Key then return L(KEY .. "equip.here") end
    return there.Name
end

local function Run(action, key, value)
    Weapons.Run(function(player) action(player, key, value) end)
end

local function Note(text)
    Widgets.ValueRow(text, "")
    Widgets.Tip(text)
end

local function Info(entry)
    Widgets.Info(MyWeaponsInfo.Get, entry)
end

local function Equip(entry)
    for slot = 1, MyWeapons.SLOTS do
        if Widgets.ValueRow(SlotLabel(slot), SlotValue(entry, slot), true) then Run(MyWeapons.Equip, entry.Key, slot) end
        Widgets.Tip(L(KEY .. "equip.tip"))
        Info(entry)
    end
    if Row.Button("unequip") then Run(MyWeapons.Unequip, entry.Key) end
    Info(entry)
end

local function SellTip(entry)
    if entry.SellTip then return entry.SellTip end

    if entry.Worth > 0 then
        entry.SellTip = tip(KEY .. "sell.tip", { value = Inventory.Comma(entry.Worth) })
    else
        entry.SellTip = L(KEY .. "sell.nothing")
    end
    return entry.SellTip
end

local function Manage(entry)
    Widgets.Break(L(KEY .. "manage"))
    if Row.Button("drop") then Run(MyWeapons.Drop, entry.Key) end
    Info(entry)
    if Row.Button("stash") then Run(MyWeapons.Stash, entry.Key) end
    Info(entry)

    if entry.Story then
        if Widgets.HoldButton(L(KEY .. "duplicate.label")) then Run(MyWeapons.Duplicate, entry.Key, true) end
        Widgets.Tip(L(KEY .. "duplicate.questtip"))
    else
        if Widgets.Button(L(KEY .. "duplicate.label")) then Run(MyWeapons.Duplicate, entry.Key, false) end
        Widgets.Tip(L(KEY .. "duplicate.tip"))
    end
    Info(entry)

    if Widgets.HoldButton(L(KEY .. "sell.label")) then Run(MyWeapons.Sell, entry.Key) end
    Widgets.Tip(SellTip(entry))
    Info(entry)
    Row.Button("remove", function() Run(MyWeapons.Remove, entry.Key) end, true)
    Info(entry)
end

local function Tier(entry)
    Widgets.Break(L(KEY .. "tier"))
    Row.Dropdown("newtier", s_NewTierRef, TierItems())
    Info(entry)
    if Widgets.ValueRow(L(KEY .. "settier.label"), MyWeapons.TierName(entry.Tier), true) then
        Run(MyWeapons.SetTier, entry.Key, IndexTier(s_NewTier))
    end
    Widgets.Tip(L(KEY .. "settier.tip"))
    Info(entry)
end

local function Parts(entry)
    Widgets.Break(L(KEY .. "parts"))
    if MyWeapons.PartsFor ~= entry.Key then return end

    for index, part in ipairs(MyWeapons.Parts) do
        if Widgets.ValueRow(part.Name, L(KEY .. "part.takeoff"), true) then Run(MyWeapons.TakePart, entry.Key, index) end
        Widgets.Tip(L(KEY .. "part.tip"))
        Info(entry)
    end
    if #MyWeapons.Parts == 0 then
        Row.Empty("noparts")
        Info(entry)
    end
end

local function Details(entry)
    if MyWeapons.PartsFor ~= entry.Key or #MyWeapons.Details == 0 then return end

    Widgets.Break(L(KEY .. "details.title"))
    for _, detail in ipairs(MyWeapons.Details) do
        Widgets.ValueRow(L(KEY .. "details." .. detail.Key), detail.Value)
        Widgets.Tip(L(KEY .. "details.tip"))
        Info(entry)
    end
end

local function WeaponView(key)
    MyWeapons.Watch()
    MyWeapons.Pick(key)
    if MyWeapons.Closed == key then
        MyWeapons.Closed = nil
        Submenu.Close()
        return
    end

    local entry = MyWeapons.Get(key)
    if not entry then
        Row.Empty("gone")
        return
    end

    Equip(entry)
    Manage(entry)
    Tier(entry)
    Parts(entry)
    Details(entry)
end

local function Menu(entry)
    local menu = s_Menus[entry.Key]
    if menu and menu.Title == entry.Name then return menu end

    if s_MenuCount >= MAX_MENUS then
        s_Menus = {}
        s_MenuCount = 0
    end
    local key = entry.Key
    menu = Submenu.Create(entry.Name, function() WeaponView(key) end)
    s_Menus[key] = menu
    s_MenuCount = s_MenuCount + 1
    return menu
end

local function CountText(count)
    if count == s_Count then return s_CountText end

    s_Count = count
    s_CountText = count == 1 and L(KEY .. "countone") or tip(KEY .. "count", { count = count })
    return s_CountText
end

local function ListView()
    MyWeapons.Watch()
    MyWeapons.Pick(nil)
    Row.Dropdown("show", s_ShowRef, ShowItems())
    Row.Dropdown("sort", s_SortRef, SortItems())

    if not MyWeapons.Ready then
        Row.Empty("loading")
        return
    end
    if MyWeapons.Why then
        Note(L(MyWeapons.Why))
        return
    end

    local list = MyWeapons.Visible()
    if #list == 0 then
        Row.Empty("none")
        return
    end

    Widgets.Break(CountText(#list))
    for _, entry in ipairs(list) do
        if Widgets.SubmenuButton(entry.Name, Menu(entry), entry.Value) then
            s_NewTier = TierIndex(entry.Tier)
            MyWeapons.Pick(entry.Key)
        end
        Widgets.Tip(L(KEY .. "row.tip"))
        Info(entry)
    end
end

MyWeaponsView.Menu = Submenu.Create(KEY .. "label", ListView)

return MyWeaponsView
