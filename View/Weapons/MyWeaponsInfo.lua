local Doc = require("View/Doc")
local GameText = require("Utils/GameText")
local Inventory = require("Utils/Inventory")
local MyWeapons = require("Features/Weapons/MyWeapons")

local MyWeaponsInfo = {}

local Row = Doc.Rows("weapons.myweapons.info.")

local s_Docs = setmetatable({}, { __mode = "k" })

local function Build(entry)
    local eyebrow = MyWeapons.TierMark(entry)
    if eyebrow == "" then eyebrow = L("weapons.myweapons.info.weapon") end
    local doc = Doc.New(eyebrow, entry.Name)

    Row(doc, "status", MyWeapons.Mark(entry), entry.Worn and "Strong" or "Text")
    Row(doc, "tier", MyWeapons.TierName(entry.Tier))
    if entry.Count > 1 then Row(doc, "count", "x" .. Inventory.Comma(entry.Count)) end
    if entry.Dps > 0 then Row(doc, "dps", GameText.Number(entry.Dps)) end
    if entry.Weight > 0 then Row(doc, "weight", GameText.Number(entry.Weight)) end
    Row(doc, "value", tip("weapons.myweapons.details.eddies", { value = Inventory.Comma(entry.Worth) }), entry.Worth > 0 and "Text" or "Soft")

    if entry.Story then Doc.Text(doc, L("weapons.myweapons.info.quest"), "Soft") end
    if entry.Record then Doc.Text(doc, entry.Record, "Dim") end
    Doc.Text(doc, L("weapons.myweapons.info.note"), "Dim")
    return doc
end

function MyWeaponsInfo.Get(entry)
    local doc = s_Docs[entry]
    if doc then return doc end

    doc = Build(entry)
    s_Docs[entry] = doc
    return doc
end

return MyWeaponsInfo
