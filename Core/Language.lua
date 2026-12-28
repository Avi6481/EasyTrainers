local Logger = require("Core/Logger")
local JsonHelper = require("Core/JsonHelper")

local Language = {
    DefaultCode = "en"
}

local s_CurrentCode = "en"
local s_Translations = {}
local s_Fallback = {}
local s_Cache = {}

local function IsValidCode(code)
    return type(code) == "string" and code:match("^[%w_%-]+$") ~= nil
end

local function ReadLanguage(code)
    if not IsValidCode(code) then
        return nil, "Invalid language code: " .. tostring(code)
    end

    local path = string.format("lang/%s.json", code)
    local data, err = JsonHelper.Read(path)
    if type(data) ~= "table" then
        return nil, err or ("Unexpected localization format in: " .. path)
    end

    return data
end

local function Lookup(data, key)
    if type(data) ~= "table" or type(key) ~= "string" or key == "" then return nil end

    local value = data
    for part in key:gmatch("[^%.]+") do
        if type(value) ~= "table" then return nil end
        value = value[part]
        if value == nil then return nil end
    end

    return type(value) == "string" and value or nil
end

function Language.Load(code)
    local requested = code or Language.DefaultCode
    local fallback, fallbackErr = ReadLanguage(Language.DefaultCode)
    if not fallback then
        Logger.Log("Language: failed to load fallback language (" .. tostring(fallbackErr) .. ")")
        return false
    end

    local data = fallback
    if requested ~= Language.DefaultCode then
        local requestedData, err = ReadLanguage(requested)
        if not requestedData then
            Logger.Log("Language: failed to load '" .. tostring(requested) .. "' (" .. tostring(err) .. ")")
            return false
        end
        data = requestedData
    end

    s_CurrentCode = requested
    s_Translations = data
    s_Fallback = fallback
    s_Cache = {}
    Logger.Log("Language: loaded '" .. requested .. "'")
    return true
end

function Language.GetAvailable(folder)
    local languages = {}
    local seen = {}

    for _, entry in ipairs(dir(folder or "lang") or {}) do
        local fileName = type(entry) == "table" and entry.name or entry
        local code = type(fileName) == "string" and fileName:match("^(.+)%.json$") or nil
        if code and IsValidCode(code) and not seen[code] then
            local data = ReadLanguage(code)
            if data then
                local name = Lookup(data, "_meta.name") or Lookup(data, "language.name") or code
                table.insert(languages, { code = code, name = name })
                seen[code] = true
            else
                Logger.Log("Language: ignoring invalid file " .. tostring(fileName))
            end
        end
    end

    table.sort(languages, function(a, b)
        if a.code == Language.DefaultCode then return true end
        if b.code == Language.DefaultCode then return false end
        return a.name:lower() < b.name:lower()
    end)

    return languages
end

function Language.Has(key)
    return Lookup(s_Translations, key) ~= nil or Lookup(s_Fallback, key) ~= nil
end

function Language.Get(key)
    if type(key) ~= "string" then return tostring(key or "") end

    local text = s_Cache[key]
    if text then return text end

    text = Lookup(s_Translations, key) or Lookup(s_Fallback, key) or key
    s_Cache[key] = text
    return text
end

function Language.GetCurrentCode()
    return s_CurrentCode
end

function Language.IsRTL()
    return type(s_CurrentCode) == "string" and s_CurrentCode:lower():sub(1, 2) == "ar"
end

local DISTRICT_RECORD_IDS = {
    ["Badlands"]           = "Districts.Badlands",
    ["City Center"]        = "Districts.CityCenter",
    ["Corpo Plaza"]        = "Districts.CorpoPlaza",
    ["Heywood"]            = "Districts.Heywood",
    ["Pacifica"]           = "Districts.Pacifica",
    ["Santo Domingo"]      = "Districts.SantoDomingo",
    ["Watson"]             = "Districts.Watson",
    ["Westbrook"]          = "Districts.Westbrook",
    ["Arasaka Waterfront"] = "Districts.ArasakaWaterfront",
    ["Arroyo"]             = "Districts.Arroyo",
    ["Biotechnica Flats"]  = "Districts.BiotechnicaFlats",
    ["Charter Hill"]       = "Districts.CharterHill",
    ["Coastview"]          = "Districts.Coastview",
    ["Dogtown"]            = "Districts.Dogtown",
    ["Downtown"]           = "Districts.Downtown",
    ["Jackson Plains"]     = "Districts.JacksonPlains",
    ["Japantown"]          = "Districts.Japantown",
    ["Kabuki"]             = "Districts.Kabuki",
    ["Little China"]       = "Districts.LittleChina",
    ["NCX Spaceport"]      = { "Districts.MorroRock", "Districts.Spaceport" },
    ["North Oak"]          = "Districts.NorthOak",
    ["Northside"]          = "Districts.Northside",
    ["Oil Fields"]         = "Districts.OilFields",
    ["Rancho Coronado"]    = "Districts.RanchoCoronado",
    ["Red Peaks"]          = "Districts.RedPeaks",
    ["Rocky Ridge"]        = "Districts.RockyRidge",
    ["Sierra Sonora"]      = "Districts.SierraSonora",
    ["Southern Badlands"]  = "Districts.SouthernBadlands",
    ["The Glen"]           = { "Districts.Glen", "Districts.TheGlen" },
    ["Trailer Park"]       = "Districts.TrailerPark",
    ["Vista Del Rey"]      = "Districts.VistaDelRey",
    ["Vista del Rey"]      = "Districts.VistaDelRey",
    ["Wellsprings"]        = "Districts.Wellsprings",
    ["West Wind Estate"]   = "Districts.WestWindEstate",
    ["Yucca"]              = "Districts.Yucca"
}

local s_DistrictCache = {}

local function IsValidLocText(text, rawKey)
    if type(text) ~= "string" or text == "" then return false end
    if text == "Label Not Found" or text == tostring(rawKey) then return false end
    if text:match("^LocKey#%d+$") then return false end
    return true
end

local function ResolveDistrictFromTweakDB(term)
    local entry = DISTRICT_RECORD_IDS[term]
    if not entry or (type(TweakDB) ~= "table" and type(TweakDB) ~= "userdata") then return nil end

    local candidates = type(entry) == "table" and entry or { entry }
    for _, recordId in ipairs(candidates) do
        local okRec, rec = pcall(function() return TweakDB:GetRecord(recordId) end)
        if okRec and rec then
            local okKey, locKey = pcall(function() return rec:LocalizedName() end)
            if okKey and locKey and locKey ~= "" then
                if type(locKey) == "string" then
                    local okTxt, txt = pcall(function() return Game.GetLocalizedText(locKey) end)
                    if okTxt and IsValidLocText(txt, locKey) then return txt end
                end
                local okByKey, txtByKey = pcall(function() return Game.GetLocalizedTextByKey(locKey) end)
                if okByKey and IsValidLocText(txtByKey, locKey) then return txtByKey end
            end
        end
    end
    return nil
end

function Language.TranslateTeleportTerm(term)
    if type(term) ~= "string" or term == "" then return term end
    if not Language.IsRTL() then return term end

    local cacheKey = tostring(s_CurrentCode) .. ":" .. term
    if s_DistrictCache[cacheKey] ~= nil then return s_DistrictCache[cacheKey] end

    local resolved = ResolveDistrictFromTweakDB(term)
    if not resolved and type(s_Translations.teleports_map) == "table" then
        resolved = s_Translations.teleports_map[term]
    end
    if not resolved then
        local left, right = term:match("^(.-) %- (.+)$")
        if left and right then
            local tLeft = Language.TranslateTeleportTerm(left)
            local tRight = Language.TranslateTeleportTerm(right)
            if tLeft ~= left or tRight ~= right then
                resolved = tLeft .. " - " .. tRight
            end
        else
            local base, num = term:match("^(.+) (%d+)$")
            if base and num then
                local tBase = Language.TranslateTeleportTerm(base)
                if tBase ~= base then
                    resolved = tBase .. " " .. num
                end
            else
                local area = term:match("^(.+) Apartment$")
                if area then
                    resolved = "شقة " .. Language.TranslateTeleportTerm(area)
                else
                    local desk = term:match("^(.+) Front Desk$")
                    if desk then
                        resolved = "استقبال شقة " .. Language.TranslateTeleportTerm(desk)
                    end
                end
            end
        end
    end
    resolved = resolved or term
    s_DistrictCache[cacheKey] = resolved
    return resolved
end

local CATEGORY_AR = {
    -- Weapon types
    ["Assault Rifle"]     = "بندقية هجومية",
    ["Precision Rifle"]   = "بندقية دقيقة",
    ["Handgun"]           = "مسدس",
    ["Revolver"]          = "مسدس دوار",
    ["SMG"]               = "رشاش خفيف (SMG)",
    ["Sniper"]            = "بندقية قنص",
    ["Shotgun"]           = "شوزن",
    ["LMG"]               = "رشاش خفيف (LMG)",
    ["Heavy Machine Gun"] = "رشاش ثقيل",
    ["Katana"]            = "كاتانا",
    ["Machete"]           = "ساطور",
    ["Knife"]             = "سكين",
    ["Blade"]             = "نصال",
    ["Blunt"]             = "أسلحة غير حادة",
    ["Chainsword"]        = "سيف سلسلة",
    ["Cyberware Melee"]   = "سايبروير اشتباك",
    ["Melee"]             = "اشتباك",
    ["Ranged"]            = "أسلحة نارية",
    ["Standard"]          = "قياسي",
    ["Unlisted"]          = "غير مدرج",
    ["Miscellaneous"]     = "متنوعة",

    -- Weapon tiers
    ["Legendary++"]       = "أسطوري++",
    ["Legendary+"]        = "أسطوري+",
    ["Legendary"]         = "أسطوري",
    ["Epic"]              = "ملحمي",
    ["Rare"]              = "نادر",
    ["Uncommon"]          = "غير شائع",
    ["Common"]            = "شائع",
    ["Base"]              = "أساسي",

    -- Vehicle classes
    ["Hypercars"]          = "سيارات خارقة",
    ["Sports"]             = "سيارات رياضية",
    ["Motorcycles"]        = "دراجات نارية",
    ["Executive"]          = "سيارات فاخرة",
    ["Economy"]            = "سيارات اقتصادية",
    ["SUV & Off-Road"]     = "دفع رباعي وطرق وعرة",
    ["Utility & Pickups"]  = "شاحنات وخدمات",
    ["Police & Emergency"] = "شرطة وطوارئ",
    ["Heavy & Special"]    = "مركبات ثقيلة وخاصة",
    ["Other"]              = "أخرى",

    -- Vehicle factions
    ["Maxtac"]             = "ماكس تاك",
    ["Tyger Claws"]        = "تايغر كلوز",
    ["Maelstrom"]          = "ميلستروم",
    ["Voodoo Boys"]        = "فودو بويز",
    ["NetWatch"]           = "نت ووتش",
    ["Militech"]           = "ميليتيك",
    ["Barghest"]           = "بارغيست",
    ["Valentinos"]         = "فالنتينوس",
    ["Scavs"]              = "الناهبون (Scavs)",
    ["Sixth Street"]       = "الشارع السادس",
    ["Arasaka"]            = "أراساكا",
    ["Animals"]            = "الأنيمالز",
    ["Nomads"]             = "البدو (Nomads)",
    ["Police"]             = "الشرطة",
    ["Moxes"]              = "الموكس",
    ["Player"]             = "اللاعب",
    ["No Affiliation"]     = "بدون انتماء",

    -- World Editor prop categories
    ["Accessories"]        = "إكسسوارات",
    ["Advertising"]        = "إعلانات",
    ["Apparel"]            = "ملابس",
    ["Construction"]       = "إنشاءات",
    ["Containers"]         = "حاويات وصناديق",
    ["Devices"]            = "أجهزة",
    ["Dining"]             = "أدوات طعام",
    ["Doors"]              = "أبواب",
    ["Droids"]             = "روبوتات",
    ["Electronics"]        = "إلكترونيات",
    ["Exhibition"]         = "معروضات",
    ["Food"]               = "طعام",
    ["Furniture"]          = "أثاث",
    ["Garbage"]            = "نفايات",
    ["Hand Items"]         = "أدوات يدوية",
    ["Industrial"]         = "صناعي",
    ["Kitbash"]            = "قطع تركيب",
    ["Lighting"]           = "إضاءة",
    ["Logos"]              = "شعارات",
    ["Lootable"]           = "قابل للنهب",
    ["Medical"]            = "طبي",
    ["Public Utility"]     = "مرافق عامة",
    ["Recreation"]         = "ترفيه",
    ["Sanitation"]         = "صرف صحي",
    ["Showroom"]           = "صالة عرض",
    ["Small Shops"]        = "متاجر صغيرة",
    ["Textiles"]           = "منسوجات",
    ["Tools"]              = "أدوات",
    ["Toys"]               = "ألعاب",
    ["Vehicles"]           = "مركبات",
    ["Weapons"]            = "أسلحة",
    ["Windows"]            = "نوافذ",
}

function Language.TranslateCategory(term)
    if type(term) ~= "string" or term == "" then return term end
    if not Language.IsRTL() then return term end
    return CATEGORY_AR[term] or term
end

function Language.GetCurrentName()
    return Lookup(s_Translations, "_meta.name") or Lookup(s_Translations, "language.name") or s_CurrentCode
end

function Language.Tip(key, placeholders)
    local text = Language.Get(key)
    if type(placeholders) ~= "table" then return text end

    for placeholder, value in pairs(placeholders) do
        local resolved = type(value) == "string" and Language.Get(value) or tostring(value)
        text = text:gsub("{" .. placeholder .. "}", function() return resolved end)
    end

    return text
end

L = Language.Get
tip = Language.Tip

return Language
