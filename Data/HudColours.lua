local HudColours = {}

HudColours.Main = {
    { Key = "red", Hsv = { 2, 70, 118 } },
    { Key = "orange", Hsv = { 20, 84, 125 } },
    { Key = "amber", Hsv = { 33, 82, 120 } },
    { Key = "gold", Hsv = { 44, 78, 114 } },
    { Key = "yellow", Hsv = { 56, 78, 122 } },
    { Key = "lime", Hsv = { 82, 72, 118 } },
    { Key = "green", Hsv = { 125, 66, 112 } },
    { Key = "emerald", Hsv = { 150, 68, 108 } },
    { Key = "teal", Hsv = { 170, 66, 102 } },
    { Key = "cyan", Hsv = { 184, 63, 104 } },
    { Key = "sky", Hsv = { 200, 66, 112 } },
    { Key = "blue", Hsv = { 215, 74, 124 } },
    { Key = "indigo", Hsv = { 238, 66, 126 } },
    { Key = "purple", Hsv = { 264, 58, 124 } },
    { Key = "violet", Hsv = { 284, 60, 122 } },
    { Key = "magenta", Hsv = { 306, 66, 120 } },
    { Key = "pink", Hsv = { 326, 60, 124 } },
    { Key = "rose", Hsv = { 345, 66, 120 } },
    { Key = "white", Hsv = { 0, 0, 108 } },
    { Key = "grey", Hsv = { 0, 0, 62 } }
}

HudColours.Accents = { "gold", "red", "green", "white", "likemain", "likesecond" }

HudColours.Slots = {
    { Main = 0, Second = 9, Accent = 0 },
    { Main = 16, Second = 9, Accent = 5 },
    { Main = 6, Second = 18, Accent = 0 }
}

HudColours.MixHue = 200

HudColours.FadeSteps = 24

HudColours.Glitch = {
    { 1, 0, 0.67 },
    { 0, 1, 1 },
    { 1, 0.16, 0.24 },
    { 1, 0.9, 0 },
    { 0.45, 1, 0.2 },
    { 0.6, 0.25, 1 },
    { 1, 1, 1 }
}

return HudColours
