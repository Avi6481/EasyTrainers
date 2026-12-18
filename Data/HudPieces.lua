local HudPieces = {}

HudPieces.Groups = { "bars", "map", "gear", "messages" }

HudPieces.List = {
    { Key = "health", Group = "bars", Images = { "player_health_bar" }, Box = { 80, 110, 1250, 104 } },
    { Key = "stamina", Group = "bars", Images = { "staminabar" }, Box = { 70, 200, 800, 100 } },
    { Key = "oxygen", Group = "bars", Images = { "oxygenbar" }, Box = { 1502, 1590, 800, 100 } },
    { Key = "boss", Group = "bars", Images = { "boss_healthbar" }, Box = { 1340, 130, 1160, 150 } },
    { Key = "cooldown", Group = "bars", Images = { "cooldown" }, Box = { 80, 220, 600, 200 } },
    { Key = "minimap", Group = "map", Images = { "minimap" }, Box = { 3260, 80, 450, 450 } },
    { Key = "wanted", Group = "map", Images = { "wanted_bar" }, Box = { 3710, 80, 100, 570 } },
    { Key = "quest", Group = "map", Images = { "quest_list" }, Box = { 3120, 680, 680, 420 } },
    { Key = "summon", Group = "map", Images = { "vehicle_summon_notification" }, Box = { 2800, 80, 450, 80 } },
    { Key = "courier", Group = "map", Images = { "hud_courier_bar" }, Box = { 1520, 110, 800, 100 } },
    { Key = "ammo", Group = "gear", Images = { "ammo_counter" }, Box = { 3300, 1880, 300, 180 } },
    { Key = "crouch", Group = "gear", Images = { "crouch_indicator" }, Box = { 3607, 1886, 154, 174 } },
    { Key = "hotkeys", Group = "gear", Images = { "dpad_hint" }, Box = { 76, 1788, 930, 300 } },
    { Key = "consumables", Group = "gear", Images = { "dpad_hint_consumables" }, Box = { 76, 1518, 700, 570 } },
    { Key = "speedometer", Group = "gear", Images = { "car hud" }, Box = { 187, 1890, 420, 120 } },
    { Key = "phoneicon", Group = "gear", Images = { "phone_icon_slot", "contact_list_marker" }, Box = { 47, 1676, 225, 110 } },
    { Key = "phone", Group = "gear", Images = { "incomming_call_slot", "holoaudio_call_slot", "holoaudio_call_marker", "songbird_phone" }, Box = { 80, 284, 525, 550 } },
    { Key = "phonemsg", Group = "gear", Images = { "phone_notifications_slot", "phone_notifications_marker" }, Box = { 68, 1080, 1100, 450 } },
    { Key = "inputhints", Group = "messages", Images = { "input_hint" }, Box = { 3300, 1560, 460, 290 } },
    { Key = "warning", Group = "messages", Images = { "warning" }, Box = { 1420, 290, 1000, 400 } },
    { Key = "militech", Group = "messages", Images = { "militech warning" }, Box = { 1320, 300, 1200, 400 } },
    { Key = "progress", Group = "messages", Images = { "hud_progress_bar" }, Box = { 1220, 1330, 1400, 260 } },
    { Key = "activity", Group = "messages", Images = { "activity_log" }, Box = { 150, 830, 700, 300 } },
    { Key = "zone", Group = "messages", Images = { "zone alert notification" }, Box = { 1220, 270, 1400, 146 } },
    { Key = "scan", Group = "messages", Images = { "vehicle scan widget" }, Box = { 1120, 400, 1600, 600 } }
}

return HudPieces
