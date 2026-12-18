local Draw = require("Core/Draw")

local RGBA = Draw.RGBA

local Themes = {
    {
        Id = "default",
        Colors = {
            Background = RGBA(26, 26, 26, 245),
            BackgroundLight = RGBA(34, 34, 34, 245),
            Accent = RGBA(58, 110, 165),
            Text = RGBA(255, 255, 255),
            TextSoft = RGBA(255, 255, 255, 175),
            TextDisabled = RGBA(120, 140, 160),
            Border = RGBA(80, 90, 110),
            Overlay = RGBA(255, 255, 255)
        }
    },
    {
        Id = "nightcity",
        Colors = {
            Background = RGBA(12, 16, 26, 245),
            BackgroundLight = RGBA(20, 27, 42, 245),
            Accent = RGBA(0, 190, 255),
            Text = RGBA(232, 244, 255),
            TextSoft = RGBA(232, 244, 255, 175),
            TextDisabled = RGBA(105, 130, 160),
            Border = RGBA(40, 58, 86),
            Overlay = RGBA(190, 225, 255)
        }
    },
    {
        Id = "arasaka",
        Colors = {
            Background = RGBA(18, 12, 13, 245),
            BackgroundLight = RGBA(30, 19, 21, 245),
            Accent = RGBA(214, 38, 52),
            Text = RGBA(255, 238, 236),
            TextSoft = RGBA(255, 238, 236, 175),
            TextDisabled = RGBA(150, 108, 110),
            Border = RGBA(86, 46, 50),
            Overlay = RGBA(255, 220, 218)
        }
    },
    {
        Id = "militech",
        Colors = {
            Background = RGBA(21, 22, 19, 245),
            BackgroundLight = RGBA(31, 33, 28, 245),
            Accent = RGBA(228, 158, 42),
            Text = RGBA(242, 238, 226),
            TextSoft = RGBA(242, 238, 226, 175),
            TextDisabled = RGBA(140, 138, 116),
            Border = RGBA(74, 76, 62),
            Overlay = RGBA(245, 236, 212)
        }
    },
    {
        Id = "kangtao",
        Colors = {
            Background = RGBA(13, 21, 20, 245),
            BackgroundLight = RGBA(20, 32, 30, 245),
            Accent = RGBA(38, 204, 164),
            Text = RGBA(230, 250, 245),
            TextSoft = RGBA(230, 250, 245, 175),
            TextDisabled = RGBA(98, 146, 136),
            Border = RGBA(38, 78, 70),
            Overlay = RGBA(200, 255, 238)
        }
    },
    {
        Id = "afterlife",
        Colors = {
            Background = RGBA(19, 13, 25, 245),
            BackgroundLight = RGBA(30, 20, 39, 245),
            Accent = RGBA(226, 62, 196),
            Text = RGBA(250, 240, 255),
            TextSoft = RGBA(250, 240, 255, 175),
            TextDisabled = RGBA(146, 116, 166),
            Border = RGBA(74, 50, 92),
            Overlay = RGBA(240, 218, 255)
        }
    },
    {
        Id = "netrunner",
        Colors = {
            Background = RGBA(9, 13, 10, 245),
            BackgroundLight = RGBA(15, 22, 16, 245),
            Accent = RGBA(118, 250, 96),
            Text = RGBA(222, 255, 216),
            TextSoft = RGBA(222, 255, 216, 175),
            TextDisabled = RGBA(98, 148, 100),
            Border = RGBA(38, 72, 42),
            Overlay = RGBA(200, 255, 190)
        }
    },
    {
        Id = "badlands",
        Colors = {
            Background = RGBA(25, 19, 15, 245),
            BackgroundLight = RGBA(37, 28, 21, 245),
            Accent = RGBA(238, 116, 46),
            Text = RGBA(255, 242, 228),
            TextSoft = RGBA(255, 242, 228, 175),
            TextDisabled = RGBA(166, 134, 108),
            Border = RGBA(94, 68, 50),
            Overlay = RGBA(255, 232, 210)
        }
    },
    {
        Id = "corpo",
        Colors = {
            Background = RGBA(17, 19, 25, 245),
            BackgroundLight = RGBA(26, 29, 38, 245),
            Accent = RGBA(212, 172, 82),
            Text = RGBA(244, 242, 234),
            TextSoft = RGBA(244, 242, 234, 175),
            TextDisabled = RGBA(128, 134, 150),
            Border = RGBA(64, 70, 86),
            Overlay = RGBA(238, 232, 216)
        }
    },
    {
        Id = "neon",
        Colors = {
            Background = RGBA(20, 14, 34, 245),
            BackgroundLight = RGBA(31, 22, 50, 245),
            Accent = RGBA(255, 84, 156),
            Text = RGBA(250, 240, 255),
            TextSoft = RGBA(250, 240, 255, 175),
            TextDisabled = RGBA(148, 124, 184),
            Border = RGBA(76, 58, 108),
            Overlay = RGBA(235, 214, 255)
        }
    },
    {
        Id = "monochrome",
        Colors = {
            Background = RGBA(16, 16, 16, 245),
            BackgroundLight = RGBA(27, 27, 27, 245),
            Accent = RGBA(232, 232, 232),
            Text = RGBA(255, 255, 255),
            TextSoft = RGBA(255, 255, 255, 170),
            TextDisabled = RGBA(128, 128, 128),
            Border = RGBA(66, 66, 66),
            Overlay = RGBA(255, 255, 255)
        }
    },
    {
        Id = "vanilla",
        Group = "nightcity",
        Colors = {
            Background = RGBA(26, 16, 16, 245),
            BackgroundLight = RGBA(43, 28, 27, 245),
            Accent = RGBA(255, 82, 77),
            Text = RGBA(224, 253, 255),
            TextSoft = RGBA(224, 253, 255, 175),
            TextDisabled = RGBA(158, 121, 120),
            Border = RGBA(87, 54, 53),
            Overlay = RGBA(175, 250, 255)
        }
    },
    {
        Id = "netwatch",
        Group = "nightcity",
        Colors = {
            Background = RGBA(14, 20, 26, 245),
            BackgroundLight = RGBA(24, 34, 43, 245),
            Accent = RGBA(38, 147, 255),
            Text = RGBA(224, 240, 255),
            TextSoft = RGBA(224, 240, 255, 175),
            TextDisabled = RGBA(112, 135, 158),
            Border = RGBA(46, 66, 87),
            Overlay = RGBA(175, 215, 255)
        }
    },
    {
        Id = "traumateam",
        Group = "nightcity",
        Colors = {
            Background = RGBA(26, 26, 26, 245),
            BackgroundLight = RGBA(43, 43, 43, 245),
            Accent = RGBA(255, 255, 255),
            Text = RGBA(224, 242, 255),
            TextSoft = RGBA(224, 242, 255, 175),
            TextDisabled = RGBA(158, 158, 158),
            Border = RGBA(87, 87, 87),
            Overlay = RGBA(175, 222, 255)
        }
    },
    {
        Id = "biotechnica",
        Group = "nightcity",
        Colors = {
            Background = RGBA(16, 26, 16, 245),
            BackgroundLight = RGBA(29, 43, 29, 245),
            Accent = RGBA(89, 255, 89),
            Text = RGBA(224, 255, 245),
            TextSoft = RGBA(224, 255, 245, 175),
            TextDisabled = RGBA(122, 158, 122),
            Border = RGBA(56, 87, 56),
            Overlay = RGBA(175, 255, 228)
        }
    },
    {
        Id = "zetatech",
        Group = "nightcity",
        Colors = {
            Background = RGBA(26, 19, 14, 245),
            BackgroundLight = RGBA(43, 33, 24, 245),
            Accent = RGBA(255, 139, 38),
            Text = RGBA(255, 255, 255),
            TextSoft = RGBA(255, 255, 255, 175),
            TextDisabled = RGBA(158, 133, 112),
            Border = RGBA(87, 65, 46),
            Overlay = RGBA(255, 255, 255)
        }
    },
    {
        Id = "petrochem",
        Group = "nightcity",
        Colors = {
            Background = RGBA(26, 21, 13, 245),
            BackgroundLight = RGBA(43, 37, 23, 245),
            Accent = RGBA(255, 178, 25),
            Text = RGBA(224, 255, 255),
            TextSoft = RGBA(224, 255, 255, 175),
            TextDisabled = RGBA(158, 142, 109),
            Border = RGBA(87, 72, 44),
            Overlay = RGBA(175, 255, 255)
        }
    },
    {
        Id = "nightcorp",
        Group = "nightcity",
        Colors = {
            Background = RGBA(21, 18, 26, 245),
            BackgroundLight = RGBA(36, 31, 43, 245),
            Accent = RGBA(173, 115, 255),
            Text = RGBA(235, 235, 255),
            TextSoft = RGBA(235, 235, 255, 175),
            TextDisabled = RGBA(141, 128, 158),
            Border = RGBA(71, 60, 87),
            Overlay = RGBA(202, 202, 255)
        }
    },
    {
        Id = "david",
        Group = "season1",
        Colors = {
            Background = RGBA(16, 16, 18, 245),
            BackgroundLight = RGBA(27, 27, 30, 245),
            Accent = RGBA(255, 206, 46),
            Text = RGBA(255, 250, 235),
            TextSoft = RGBA(255, 250, 235, 175),
            TextDisabled = RGBA(96, 176, 166),
            Border = RGBA(52, 92, 88),
            Overlay = RGBA(255, 244, 210)
        }
    },
    {
        Id = "lucy",
        Group = "season1",
        Colors = {
            Background = RGBA(17, 14, 30, 245),
            BackgroundLight = RGBA(28, 24, 48, 245),
            Accent = RGBA(122, 236, 226),
            Text = RGBA(240, 240, 255),
            TextSoft = RGBA(240, 240, 255, 175),
            TextDisabled = RGBA(156, 136, 192),
            Border = RGBA(66, 56, 104),
            Overlay = RGBA(226, 220, 255)
        }
    },
    {
        Id = "rebecca",
        Group = "season1",
        Colors = {
            Background = RGBA(15, 14, 17, 245),
            BackgroundLight = RGBA(26, 23, 29, 245),
            Accent = RGBA(84, 236, 172),
            Text = RGBA(240, 255, 248),
            TextSoft = RGBA(240, 255, 248, 175),
            TextDisabled = RGBA(214, 112, 156),
            Border = RGBA(86, 48, 72),
            Overlay = RGBA(214, 255, 236)
        }
    },
    {
        Id = "kiwi",
        Group = "season1",
        Colors = {
            Background = RGBA(26, 14, 17, 245),
            BackgroundLight = RGBA(43, 25, 30, 245),
            Accent = RGBA(255, 51, 102),
            Text = RGBA(255, 249, 224),
            TextSoft = RGBA(255, 249, 224, 175),
            TextDisabled = RGBA(158, 114, 125),
            Border = RGBA(87, 49, 58),
            Overlay = RGBA(255, 239, 175)
        }
    },
    {
        Id = "talia",
        Group = "season2",
        Colors = {
            Background = RGBA(21, 23, 27, 245),
            BackgroundLight = RGBA(33, 36, 42, 245),
            Accent = RGBA(255, 118, 186),
            Text = RGBA(244, 246, 250),
            TextSoft = RGBA(244, 246, 250, 175),
            TextDisabled = RGBA(150, 156, 170),
            Border = RGBA(82, 88, 100),
            Overlay = RGBA(255, 228, 242)
        }
    },
    {
        Id = "d",
        Group = "season2",
        Colors = {
            Background = RGBA(11, 15, 28, 245),
            BackgroundLight = RGBA(19, 25, 44, 245),
            Accent = RGBA(226, 50, 62),
            Text = RGBA(232, 238, 255),
            TextSoft = RGBA(232, 238, 255, 175),
            TextDisabled = RGBA(108, 124, 164),
            Border = RGBA(40, 52, 88),
            Overlay = RGBA(205, 218, 255)
        }
    },
    {
        Id = "kingsley",
        Group = "season2",
        Colors = {
            Background = RGBA(25, 21, 19, 245),
            BackgroundLight = RGBA(37, 31, 27, 245),
            Accent = RGBA(244, 206, 118),
            Text = RGBA(255, 247, 234),
            TextSoft = RGBA(255, 247, 234, 175),
            TextDisabled = RGBA(170, 148, 122),
            Border = RGBA(98, 82, 64),
            Overlay = RGBA(255, 238, 212)
        }
    },
    {
        Id = "roman",
        Group = "season2",
        Colors = {
            Background = RGBA(20, 19, 17, 245),
            BackgroundLight = RGBA(32, 30, 27, 245),
            Accent = RGBA(140, 206, 96),
            Text = RGBA(248, 246, 236),
            TextSoft = RGBA(248, 246, 236, 175),
            TextDisabled = RGBA(196, 176, 120),
            Border = RGBA(78, 74, 60),
            Overlay = RGBA(240, 248, 220)
        }
    },
    {
        Id = "dracula",
        Group = "schemes",
        Colors = {
            Background = RGBA(22, 19, 26, 245),
            BackgroundLight = RGBA(37, 33, 43, 245),
            Accent = RGBA(188, 140, 255),
            Text = RGBA(224, 249, 255),
            TextSoft = RGBA(224, 249, 255, 175),
            TextDisabled = RGBA(144, 133, 158),
            Border = RGBA(74, 65, 87),
            Overlay = RGBA(175, 240, 255)
        }
    },
    {
        Id = "nord",
        Group = "schemes",
        Colors = {
            Background = RGBA(21, 24, 26, 245),
            BackgroundLight = RGBA(35, 42, 43, 245),
            Accent = RGBA(166, 236, 255),
            Text = RGBA(237, 244, 255),
            TextSoft = RGBA(237, 244, 255, 175),
            TextDisabled = RGBA(139, 154, 158),
            Border = RGBA(70, 83, 87),
            Overlay = RGBA(209, 226, 255)
        }
    },
    {
        Id = "gruvbox",
        Group = "schemes",
        Colors = {
            Background = RGBA(26, 19, 13, 245),
            BackgroundLight = RGBA(43, 32, 23, 245),
            Accent = RGBA(255, 129, 25),
            Text = RGBA(233, 255, 224),
            TextSoft = RGBA(233, 255, 224, 175),
            TextDisabled = RGBA(158, 131, 109),
            Border = RGBA(87, 63, 44),
            Overlay = RGBA(197, 255, 175)
        }
    },
    {
        Id = "solarized",
        Group = "schemes",
        Colors = {
            Background = RGBA(14, 21, 26, 245),
            BackgroundLight = RGBA(25, 36, 43, 245),
            Accent = RGBA(46, 168, 255),
            Text = RGBA(224, 255, 252),
            TextSoft = RGBA(224, 255, 252, 175),
            TextDisabled = RGBA(113, 139, 158),
            Border = RGBA(48, 70, 87),
            Overlay = RGBA(175, 255, 248)
        }
    },
    {
        Id = "monokai",
        Group = "schemes",
        Colors = {
            Background = RGBA(26, 14, 18, 245),
            BackgroundLight = RGBA(43, 24, 31, 245),
            Accent = RGBA(255, 38, 118),
            Text = RGBA(245, 255, 224),
            TextSoft = RGBA(245, 255, 224, 175),
            TextDisabled = RGBA(158, 112, 129),
            Border = RGBA(87, 46, 61),
            Overlay = RGBA(228, 255, 175)
        }
    },
    {
        Id = "tokyonight",
        Group = "schemes",
        Colors = {
            Background = RGBA(18, 21, 26, 245),
            BackgroundLight = RGBA(32, 35, 43, 245),
            Accent = RGBA(125, 166, 255),
            Text = RGBA(235, 224, 255),
            TextSoft = RGBA(235, 224, 255, 175),
            TextDisabled = RGBA(130, 139, 158),
            Border = RGBA(62, 70, 87),
            Overlay = RGBA(203, 175, 255)
        }
    },
    {
        Id = "catppuccin",
        Group = "schemes",
        Colors = {
            Background = RGBA(23, 21, 26, 245),
            BackgroundLight = RGBA(39, 36, 43, 245),
            Accent = RGBA(209, 171, 255),
            Text = RGBA(224, 255, 250),
            TextSoft = RGBA(224, 255, 250, 175),
            TextDisabled = RGBA(148, 140, 158),
            Border = RGBA(78, 71, 87),
            Overlay = RGBA(175, 255, 242)
        }
    },
    {
        Id = "synthwave",
        Group = "schemes",
        Colors = {
            Background = RGBA(26, 18, 23, 245),
            BackgroundLight = RGBA(43, 31, 40, 245),
            Accent = RGBA(255, 115, 215),
            Text = RGBA(224, 255, 254),
            TextSoft = RGBA(224, 255, 254, 175),
            TextDisabled = RGBA(158, 128, 150),
            Border = RGBA(87, 60, 79),
            Overlay = RGBA(175, 255, 254)
        }
    },
    {
        Id = "onedark",
        Group = "schemes",
        Colors = {
            Background = RGBA(17, 22, 26, 245),
            BackgroundLight = RGBA(29, 37, 43, 245),
            Accent = RGBA(97, 184, 255),
            Text = RGBA(248, 224, 255),
            TextSoft = RGBA(248, 224, 255, 175),
            TextDisabled = RGBA(124, 143, 158),
            Border = RGBA(57, 73, 87),
            Overlay = RGBA(236, 175, 255)
        }
    },
    {
        Id = "rosepine",
        Group = "schemes",
        Colors = {
            Background = RGBA(26, 21, 21, 245),
            BackgroundLight = RGBA(43, 36, 35, 245),
            Accent = RGBA(255, 169, 166),
            Text = RGBA(238, 224, 255),
            TextSoft = RGBA(238, 224, 255, 175),
            TextDisabled = RGBA(158, 140, 139),
            Border = RGBA(87, 71, 70),
            Overlay = RGBA(211, 175, 255)
        }
    },
    {
        Id = "everforest",
        Group = "schemes",
        Colors = {
            Background = RGBA(24, 26, 21, 245),
            BackgroundLight = RGBA(41, 43, 37, 245),
            Accent = RGBA(226, 255, 178),
            Text = RGBA(224, 255, 240),
            TextSoft = RGBA(224, 255, 240, 175),
            TextDisabled = RGBA(152, 158, 142),
            Border = RGBA(81, 87, 72),
            Overlay = RGBA(175, 255, 215)
        }
    },
    {
        Id = "kanagawa",
        Group = "schemes",
        Colors = {
            Background = RGBA(21, 22, 26, 245),
            BackgroundLight = RGBA(35, 38, 43, 245),
            Accent = RGBA(166, 195, 255),
            Text = RGBA(255, 245, 224),
            TextSoft = RGBA(255, 245, 224, 175),
            TextDisabled = RGBA(139, 145, 158),
            Border = RGBA(70, 76, 87),
            Overlay = RGBA(255, 228, 175)
        }
    },
    {
        Id = "nightowl",
        Group = "schemes",
        Colors = {
            Background = RGBA(17, 21, 26, 245),
            BackgroundLight = RGBA(30, 35, 43, 245),
            Accent = RGBA(102, 166, 255),
            Text = RGBA(224, 255, 250),
            TextSoft = RGBA(224, 255, 250, 175),
            TextDisabled = RGBA(125, 139, 158),
            Border = RGBA(58, 70, 87),
            Overlay = RGBA(175, 255, 242)
        }
    },
    {
        Id = "cobalt2",
        Group = "schemes",
        Colors = {
            Background = RGBA(13, 18, 26, 245),
            BackgroundLight = RGBA(23, 31, 43, 245),
            Accent = RGBA(25, 121, 255),
            Text = RGBA(255, 250, 224),
            TextSoft = RGBA(255, 250, 224, 175),
            TextDisabled = RGBA(109, 129, 158),
            Border = RGBA(44, 62, 87),
            Overlay = RGBA(255, 242, 175)
        }
    },
    {
        Id = "palenight",
        Group = "schemes",
        Colors = {
            Background = RGBA(22, 19, 26, 245),
            BackgroundLight = RGBA(37, 33, 43, 245),
            Accent = RGBA(182, 140, 255),
            Text = RGBA(224, 250, 255),
            TextSoft = RGBA(224, 250, 255, 175),
            TextDisabled = RGBA(142, 133, 158),
            Border = RGBA(73, 65, 87),
            Overlay = RGBA(175, 242, 255)
        }
    },
    {
        Id = "ayu",
        Group = "schemes",
        Colors = {
            Background = RGBA(26, 21, 15, 245),
            BackgroundLight = RGBA(43, 35, 26, 245),
            Accent = RGBA(255, 166, 64),
            Text = RGBA(224, 245, 255),
            TextSoft = RGBA(224, 245, 255, 175),
            TextDisabled = RGBA(158, 139, 117),
            Border = RGBA(87, 70, 51),
            Overlay = RGBA(175, 228, 255)
        }
    },
    {
        Id = "outrun",
        Group = "schemes",
        Colors = {
            Background = RGBA(26, 14, 22, 245),
            BackgroundLight = RGBA(43, 25, 37, 245),
            Accent = RGBA(255, 51, 187),
            Text = RGBA(224, 235, 255),
            TextSoft = RGBA(224, 235, 255, 175),
            TextDisabled = RGBA(158, 114, 143),
            Border = RGBA(87, 49, 74),
            Overlay = RGBA(175, 202, 255)
        }
    },
    {
        Id = "vaporwave",
        Group = "schemes",
        Colors = {
            Background = RGBA(26, 19, 24, 245),
            BackgroundLight = RGBA(43, 33, 42, 245),
            Accent = RGBA(255, 140, 236),
            Text = RGBA(224, 255, 255),
            TextSoft = RGBA(224, 255, 255, 175),
            TextDisabled = RGBA(158, 133, 154),
            Border = RGBA(87, 65, 83),
            Overlay = RGBA(175, 255, 255)
        }
    },
    {
        Id = "miamivice",
        Group = "schemes",
        Colors = {
            Background = RGBA(16, 26, 25, 245),
            BackgroundLight = RGBA(29, 43, 42, 245),
            Accent = RGBA(89, 255, 241),
            Text = RGBA(255, 224, 240),
            TextSoft = RGBA(255, 224, 240, 175),
            TextDisabled = RGBA(122, 158, 155),
            Border = RGBA(56, 87, 84),
            Overlay = RGBA(255, 175, 215)
        }
    },
    {
        Id = "material",
        Group = "schemes",
        Colors = {
            Background = RGBA(15, 26, 24, 245),
            BackgroundLight = RGBA(26, 43, 42, 245),
            Accent = RGBA(64, 255, 236),
            Text = RGBA(224, 229, 255),
            TextSoft = RGBA(224, 229, 255, 175),
            TextDisabled = RGBA(117, 158, 154),
            Border = RGBA(51, 87, 83),
            Overlay = RGBA(175, 187, 255)
        }
    },
    {
        Id = "githubdark",
        Group = "schemes",
        Colors = {
            Background = RGBA(15, 20, 26, 245),
            BackgroundLight = RGBA(26, 34, 43, 245),
            Accent = RGBA(64, 153, 255),
            Text = RGBA(230, 242, 255),
            TextSoft = RGBA(230, 242, 255, 175),
            TextDisabled = RGBA(117, 136, 158),
            Border = RGBA(51, 68, 87),
            Overlay = RGBA(189, 222, 255)
        }
    },
    {
        Id = "oceanicnext",
        Group = "schemes",
        Colors = {
            Background = RGBA(18, 23, 26, 245),
            BackgroundLight = RGBA(32, 39, 43, 245),
            Accent = RGBA(128, 202, 255),
            Text = RGBA(224, 255, 255),
            TextSoft = RGBA(224, 255, 255, 175),
            TextDisabled = RGBA(131, 147, 158),
            Border = RGBA(63, 77, 87),
            Overlay = RGBA(175, 255, 255)
        }
    },
    {
        Id = "tomorrownight",
        Group = "schemes",
        Colors = {
            Background = RGBA(20, 23, 26, 245),
            BackgroundLight = RGBA(34, 39, 43, 245),
            Accent = RGBA(153, 204, 255),
            Text = RGBA(245, 224, 255),
            TextSoft = RGBA(245, 224, 255, 175),
            TextDisabled = RGBA(136, 147, 158),
            Border = RGBA(68, 77, 87),
            Overlay = RGBA(228, 175, 255)
        }
    },
    {
        Id = "shadesofpurple",
        Group = "schemes",
        Colors = {
            Background = RGBA(18, 16, 26, 245),
            BackgroundLight = RGBA(31, 27, 43, 245),
            Accent = RGBA(121, 77, 255),
            Text = RGBA(247, 224, 255),
            TextSoft = RGBA(247, 224, 255, 175),
            TextDisabled = RGBA(129, 120, 158),
            Border = RGBA(62, 53, 87),
            Overlay = RGBA(235, 175, 255)
        }
    },
    {
        Id = "horizon",
        Group = "schemes",
        Colors = {
            Background = RGBA(26, 18, 19, 245),
            BackgroundLight = RGBA(43, 31, 33, 245),
            Accent = RGBA(255, 115, 138),
            Text = RGBA(255, 235, 224),
            TextSoft = RGBA(255, 235, 224, 175),
            TextDisabled = RGBA(158, 128, 133),
            Border = RGBA(87, 60, 65),
            Overlay = RGBA(255, 202, 175)
        }
    },
    {
        Id = "iceberg",
        Group = "schemes",
        Colors = {
            Background = RGBA(22, 23, 26, 245),
            BackgroundLight = RGBA(38, 40, 43, 245),
            Accent = RGBA(191, 212, 255),
            Text = RGBA(224, 245, 255),
            TextSoft = RGBA(224, 245, 255, 175),
            TextDisabled = RGBA(144, 149, 158),
            Border = RGBA(75, 79, 87),
            Overlay = RGBA(175, 228, 255)
        }
    },
    {
        Id = "zenburn",
        Group = "schemes",
        Colors = {
            Background = RGBA(26, 26, 23, 245),
            BackgroundLight = RGBA(43, 43, 39, 245),
            Accent = RGBA(255, 255, 204),
            Text = RGBA(224, 255, 255),
            TextSoft = RGBA(224, 255, 255, 175),
            TextDisabled = RGBA(158, 158, 147),
            Border = RGBA(87, 87, 77),
            Overlay = RGBA(175, 255, 255)
        }
    },
    {
        Id = "ruby",
        Group = "gems",
        Colors = {
            Background = RGBA(26, 14, 16, 245),
            BackgroundLight = RGBA(43, 24, 27, 245),
            Accent = RGBA(255, 38, 74),
            Text = RGBA(255, 224, 235),
            TextSoft = RGBA(255, 224, 235, 175),
            TextDisabled = RGBA(158, 112, 119),
            Border = RGBA(87, 46, 53),
            Overlay = RGBA(255, 175, 202)
        }
    },
    {
        Id = "emerald",
        Group = "gems",
        Colors = {
            Background = RGBA(14, 26, 19, 245),
            BackgroundLight = RGBA(25, 43, 33, 245),
            Accent = RGBA(51, 255, 136),
            Text = RGBA(224, 255, 240),
            TextSoft = RGBA(224, 255, 240, 175),
            TextDisabled = RGBA(114, 158, 133),
            Border = RGBA(49, 87, 64),
            Overlay = RGBA(175, 255, 215)
        }
    },
    {
        Id = "sapphire",
        Group = "gems",
        Colors = {
            Background = RGBA(14, 18, 26, 245),
            BackgroundLight = RGBA(24, 31, 43, 245),
            Accent = RGBA(38, 110, 255),
            Text = RGBA(224, 237, 255),
            TextSoft = RGBA(224, 237, 255, 175),
            TextDisabled = RGBA(112, 127, 158),
            Border = RGBA(46, 60, 87),
            Overlay = RGBA(175, 209, 255)
        }
    },
    {
        Id = "amethyst",
        Group = "gems",
        Colors = {
            Background = RGBA(22, 16, 26, 245),
            BackgroundLight = RGBA(37, 29, 43, 245),
            Accent = RGBA(186, 89, 255),
            Text = RGBA(245, 224, 255),
            TextSoft = RGBA(245, 224, 255, 175),
            TextDisabled = RGBA(143, 122, 158),
            Border = RGBA(74, 56, 87),
            Overlay = RGBA(228, 175, 255)
        }
    },
    {
        Id = "gold",
        Group = "gems",
        Colors = {
            Background = RGBA(26, 23, 14, 245),
            BackgroundLight = RGBA(43, 39, 24, 245),
            Accent = RGBA(255, 201, 38),
            Text = RGBA(255, 245, 224),
            TextSoft = RGBA(255, 245, 224, 175),
            TextDisabled = RGBA(158, 146, 112),
            Border = RGBA(87, 77, 46),
            Overlay = RGBA(255, 228, 175)
        }
    },
    {
        Id = "silver",
        Group = "gems",
        Colors = {
            Background = RGBA(24, 25, 26, 245),
            BackgroundLight = RGBA(42, 42, 43, 245),
            Accent = RGBA(235, 245, 255),
            Text = RGBA(224, 240, 255),
            TextSoft = RGBA(224, 240, 255, 175),
            TextDisabled = RGBA(154, 156, 158),
            Border = RGBA(83, 85, 87),
            Overlay = RGBA(175, 215, 255)
        }
    },
    {
        Id = "copper",
        Group = "gems",
        Colors = {
            Background = RGBA(26, 19, 16, 245),
            BackgroundLight = RGBA(43, 33, 27, 245),
            Accent = RGBA(255, 142, 77),
            Text = RGBA(255, 237, 224),
            TextSoft = RGBA(255, 237, 224, 175),
            TextDisabled = RGBA(158, 134, 120),
            Border = RGBA(87, 66, 53),
            Overlay = RGBA(255, 209, 175)
        }
    },
    {
        Id = "rosegold",
        Group = "gems",
        Colors = {
            Background = RGBA(26, 21, 20, 245),
            BackgroundLight = RGBA(43, 36, 34, 245),
            Accent = RGBA(255, 170, 153),
            Text = RGBA(255, 240, 224),
            TextSoft = RGBA(255, 240, 224, 175),
            TextDisabled = RGBA(158, 140, 136),
            Border = RGBA(87, 71, 68),
            Overlay = RGBA(255, 215, 175)
        }
    },
    {
        Id = "jade",
        Group = "gems",
        Colors = {
            Background = RGBA(18, 26, 22, 245),
            BackgroundLight = RGBA(32, 43, 38, 245),
            Accent = RGBA(128, 255, 191),
            Text = RGBA(224, 255, 235),
            TextSoft = RGBA(224, 255, 235, 175),
            TextDisabled = RGBA(131, 158, 144),
            Border = RGBA(63, 87, 75),
            Overlay = RGBA(175, 255, 202)
        }
    },
    {
        Id = "turquoise",
        Group = "gems",
        Colors = {
            Background = RGBA(16, 26, 25, 245),
            BackgroundLight = RGBA(27, 43, 42, 245),
            Accent = RGBA(77, 255, 240),
            Text = RGBA(224, 255, 255),
            TextSoft = RGBA(224, 255, 255, 175),
            TextDisabled = RGBA(120, 158, 155),
            Border = RGBA(53, 87, 84),
            Overlay = RGBA(175, 255, 255)
        }
    },
    {
        Id = "pearl",
        Group = "gems",
        Colors = {
            Background = RGBA(26, 25, 24, 245),
            BackgroundLight = RGBA(43, 43, 42, 245),
            Accent = RGBA(255, 248, 235),
            Text = RGBA(255, 230, 242),
            TextSoft = RGBA(255, 230, 242, 175),
            TextDisabled = RGBA(158, 157, 154),
            Border = RGBA(87, 85, 83),
            Overlay = RGBA(255, 189, 222)
        }
    },
    {
        Id = "onyx",
        Group = "gems",
        Colors = {
            Background = RGBA(24, 25, 26, 245),
            BackgroundLight = RGBA(41, 42, 43, 245),
            Accent = RGBA(172, 178, 191),
            Text = RGBA(230, 238, 255),
            TextSoft = RGBA(230, 238, 255, 175),
            TextDisabled = RGBA(153, 154, 158),
            Border = RGBA(82, 84, 87),
            Overlay = RGBA(189, 211, 255)
        }
    },
    {
        Id = "topaz",
        Group = "gems",
        Colors = {
            Background = RGBA(26, 21, 14, 245),
            BackgroundLight = RGBA(43, 36, 25, 245),
            Accent = RGBA(255, 170, 51),
            Text = RGBA(255, 245, 224),
            TextSoft = RGBA(255, 245, 224, 175),
            TextDisabled = RGBA(158, 140, 114),
            Border = RGBA(87, 71, 49),
            Overlay = RGBA(255, 228, 175)
        }
    },
    {
        Id = "garnet",
        Group = "gems",
        Colors = {
            Background = RGBA(26, 15, 16, 245),
            BackgroundLight = RGBA(43, 26, 28, 245),
            Accent = RGBA(255, 64, 80),
            Text = RGBA(255, 224, 230),
            TextSoft = RGBA(255, 224, 230, 175),
            TextDisabled = RGBA(158, 117, 120),
            Border = RGBA(87, 51, 54),
            Overlay = RGBA(255, 175, 189)
        }
    },
    {
        Id = "opal",
        Group = "gems",
        Colors = {
            Background = RGBA(22, 25, 26, 245),
            BackgroundLight = RGBA(38, 42, 43, 245),
            Accent = RGBA(191, 244, 255),
            Text = RGBA(255, 224, 255),
            TextSoft = RGBA(255, 224, 255, 175),
            TextDisabled = RGBA(144, 156, 158),
            Border = RGBA(75, 85, 87),
            Overlay = RGBA(255, 175, 255)
        }
    },
    {
        Id = "obsidian",
        Group = "gems",
        Colors = {
            Background = RGBA(23, 21, 26, 245),
            BackgroundLight = RGBA(39, 37, 43, 245),
            Accent = RGBA(153, 134, 191),
            Text = RGBA(229, 224, 255),
            TextSoft = RGBA(229, 224, 255, 175),
            TextDisabled = RGBA(147, 142, 158),
            Border = RGBA(77, 72, 87),
            Overlay = RGBA(189, 175, 255)
        }
    },
    {
        Id = "sunset",
        Group = "nature",
        Colors = {
            Background = RGBA(26, 18, 14, 245),
            BackgroundLight = RGBA(43, 31, 24, 245),
            Accent = RGBA(255, 110, 38),
            Text = RGBA(255, 224, 255),
            TextSoft = RGBA(255, 224, 255, 175),
            TextDisabled = RGBA(158, 127, 112),
            Border = RGBA(87, 60, 46),
            Overlay = RGBA(255, 175, 255)
        }
    },
    {
        Id = "ocean",
        Group = "nature",
        Colors = {
            Background = RGBA(14, 23, 26, 245),
            BackgroundLight = RGBA(25, 39, 43, 245),
            Accent = RGBA(51, 204, 255),
            Text = RGBA(224, 255, 255),
            TextSoft = RGBA(224, 255, 255, 175),
            TextDisabled = RGBA(114, 147, 158),
            Border = RGBA(49, 77, 87),
            Overlay = RGBA(175, 255, 255)
        }
    },
    {
        Id = "forest",
        Group = "nature",
        Colors = {
            Background = RGBA(18, 26, 18, 245),
            BackgroundLight = RGBA(31, 43, 31, 245),
            Accent = RGBA(115, 255, 115),
            Text = RGBA(240, 255, 224),
            TextSoft = RGBA(240, 255, 224, 175),
            TextDisabled = RGBA(128, 158, 128),
            Border = RGBA(60, 87, 60),
            Overlay = RGBA(215, 255, 175)
        }
    },
    {
        Id = "lava",
        Group = "nature",
        Colors = {
            Background = RGBA(26, 15, 13, 245),
            BackgroundLight = RGBA(43, 27, 23, 245),
            Accent = RGBA(255, 61, 13),
            Text = RGBA(255, 224, 224),
            TextSoft = RGBA(255, 224, 224, 175),
            TextDisabled = RGBA(158, 119, 109),
            Border = RGBA(87, 52, 44),
            Overlay = RGBA(255, 175, 175)
        }
    },
    {
        Id = "arctic",
        Group = "nature",
        Colors = {
            Background = RGBA(22, 25, 26, 245),
            BackgroundLight = RGBA(38, 42, 43, 245),
            Accent = RGBA(191, 239, 255),
            Text = RGBA(230, 246, 255),
            TextSoft = RGBA(230, 246, 255, 175),
            TextDisabled = RGBA(144, 155, 158),
            Border = RGBA(75, 84, 87),
            Overlay = RGBA(189, 233, 255)
        }
    },
    {
        Id = "sakura",
        Group = "nature",
        Colors = {
            Background = RGBA(26, 21, 22, 245),
            BackgroundLight = RGBA(43, 35, 38, 245),
            Accent = RGBA(255, 166, 196),
            Text = RGBA(255, 224, 245),
            TextSoft = RGBA(255, 224, 245, 175),
            TextDisabled = RGBA(158, 139, 145),
            Border = RGBA(87, 70, 76),
            Overlay = RGBA(255, 175, 228)
        }
    },
    {
        Id = "toxic",
        Group = "nature",
        Colors = {
            Background = RGBA(18, 26, 13, 245),
            BackgroundLight = RGBA(31, 43, 23, 245),
            Accent = RGBA(121, 255, 25),
            Text = RGBA(224, 255, 224),
            TextSoft = RGBA(224, 255, 224, 175),
            TextDisabled = RGBA(129, 158, 109),
            Border = RGBA(62, 87, 44),
            Overlay = RGBA(175, 255, 175)
        }
    },
    {
        Id = "royal",
        Group = "nature",
        Colors = {
            Background = RGBA(20, 16, 26, 245),
            BackgroundLight = RGBA(34, 27, 43, 245),
            Accent = RGBA(151, 77, 255),
            Text = RGBA(240, 224, 255),
            TextSoft = RGBA(240, 224, 255, 175),
            TextDisabled = RGBA(136, 120, 158),
            Border = RGBA(67, 53, 87),
            Overlay = RGBA(215, 175, 255)
        }
    },
    {
        Id = "bloodmoon",
        Group = "nature",
        Colors = {
            Background = RGBA(26, 13, 14, 245),
            BackgroundLight = RGBA(43, 23, 25, 245),
            Accent = RGBA(255, 25, 45),
            Text = RGBA(255, 230, 224),
            TextSoft = RGBA(255, 230, 224, 175),
            TextDisabled = RGBA(158, 109, 113),
            Border = RGBA(87, 44, 47),
            Overlay = RGBA(255, 189, 175)
        }
    },
    {
        Id = "midnight",
        Group = "nature",
        Colors = {
            Background = RGBA(17, 18, 26, 245),
            BackgroundLight = RGBA(30, 32, 43, 245),
            Accent = RGBA(102, 128, 255),
            Text = RGBA(224, 224, 255),
            TextSoft = RGBA(224, 224, 255, 175),
            TextDisabled = RGBA(125, 131, 158),
            Border = RGBA(58, 63, 87),
            Overlay = RGBA(175, 175, 255)
        }
    },
    {
        Id = "halloween",
        Group = "nature",
        Colors = {
            Background = RGBA(26, 19, 13, 245),
            BackgroundLight = RGBA(43, 32, 23, 245),
            Accent = RGBA(255, 126, 13),
            Text = RGBA(242, 224, 255),
            TextSoft = RGBA(242, 224, 255, 175),
            TextDisabled = RGBA(158, 132, 109),
            Border = RGBA(87, 64, 44),
            Overlay = RGBA(222, 175, 255)
        }
    },
    {
        Id = "holiday",
        Group = "nature",
        Colors = {
            Background = RGBA(26, 14, 14, 245),
            BackgroundLight = RGBA(43, 25, 25, 245),
            Accent = RGBA(255, 51, 51),
            Text = RGBA(224, 255, 232),
            TextSoft = RGBA(224, 255, 232, 175),
            TextDisabled = RGBA(158, 114, 114),
            Border = RGBA(87, 49, 49),
            Overlay = RGBA(175, 255, 195)
        }
    },
    {
        Id = "mint",
        Group = "nature",
        Colors = {
            Background = RGBA(19, 26, 23, 245),
            BackgroundLight = RGBA(33, 43, 39, 245),
            Accent = RGBA(140, 255, 207),
            Text = RGBA(224, 255, 247),
            TextSoft = RGBA(224, 255, 247, 175),
            TextDisabled = RGBA(133, 158, 148),
            Border = RGBA(65, 87, 78),
            Overlay = RGBA(175, 255, 235)
        }
    },
    {
        Id = "peach",
        Group = "nature",
        Colors = {
            Background = RGBA(26, 21, 19, 245),
            BackgroundLight = RGBA(43, 37, 33, 245),
            Accent = RGBA(255, 178, 140),
            Text = RGBA(255, 242, 224),
            TextSoft = RGBA(255, 242, 224, 175),
            TextDisabled = RGBA(158, 142, 133),
            Border = RGBA(87, 72, 65),
            Overlay = RGBA(255, 222, 175)
        }
    },
    {
        Id = "lavender",
        Group = "nature",
        Colors = {
            Background = RGBA(23, 21, 26, 245),
            BackgroundLight = RGBA(39, 35, 43, 245),
            Accent = RGBA(203, 166, 255),
            Text = RGBA(229, 224, 255),
            TextSoft = RGBA(229, 224, 255, 175),
            TextDisabled = RGBA(147, 139, 158),
            Border = RGBA(77, 70, 87),
            Overlay = RGBA(189, 175, 255)
        }
    },
    {
        Id = "neongreen",
        Group = "nature",
        Colors = {
            Background = RGBA(15, 26, 13, 245),
            BackgroundLight = RGBA(26, 43, 23, 245),
            Accent = RGBA(53, 255, 13),
            Text = RGBA(235, 255, 224),
            TextSoft = RGBA(235, 255, 224, 175),
            TextDisabled = RGBA(117, 158, 109),
            Border = RGBA(51, 87, 44),
            Overlay = RGBA(202, 255, 175)
        }
    },
    {
        Id = "cherry",
        Group = "nature",
        Colors = {
            Background = RGBA(26, 14, 17, 245),
            BackgroundLight = RGBA(43, 25, 29, 245),
            Accent = RGBA(255, 51, 92),
            Text = RGBA(255, 224, 224),
            TextSoft = RGBA(255, 224, 224, 175),
            TextDisabled = RGBA(158, 114, 123),
            Border = RGBA(87, 49, 56),
            Overlay = RGBA(255, 175, 175)
        }
    },
    {
        Id = "deepsea",
        Group = "nature",
        Colors = {
            Background = RGBA(13, 20, 26, 245),
            BackgroundLight = RGBA(23, 35, 43, 245),
            Accent = RGBA(25, 159, 255),
            Text = RGBA(224, 250, 255),
            TextSoft = RGBA(224, 250, 255, 175),
            TextDisabled = RGBA(109, 138, 158),
            Border = RGBA(44, 69, 87),
            Overlay = RGBA(175, 242, 255)
        }
    },
    {
        Id = "electric",
        Group = "nature",
        Colors = {
            Background = RGBA(26, 26, 14, 245),
            BackgroundLight = RGBA(43, 43, 24, 245),
            Accent = RGBA(255, 255, 38),
            Text = RGBA(224, 245, 255),
            TextSoft = RGBA(224, 245, 255, 175),
            TextDisabled = RGBA(158, 158, 112),
            Border = RGBA(87, 87, 46),
            Overlay = RGBA(175, 228, 255)
        }
    },
    {
        Id = "hacker",
        Group = "nature",
        Colors = {
            Background = RGBA(13, 26, 15, 245),
            BackgroundLight = RGBA(23, 43, 26, 245),
            Accent = RGBA(0, 255, 42),
            Text = RGBA(224, 255, 230),
            TextSoft = RGBA(224, 255, 230, 175),
            TextDisabled = RGBA(109, 158, 117),
            Border = RGBA(44, 87, 51),
            Overlay = RGBA(175, 255, 189)
        }
    },
    {
        Id = "autumn",
        Group = "nature",
        Colors = {
            Background = RGBA(26, 19, 14, 245),
            BackgroundLight = RGBA(43, 33, 25, 245),
            Accent = RGBA(255, 136, 51),
            Text = RGBA(255, 245, 224),
            TextSoft = RGBA(255, 245, 224, 175),
            TextDisabled = RGBA(158, 133, 114),
            Border = RGBA(87, 64, 49),
            Overlay = RGBA(255, 228, 175)
        }
    },
    {
        Id = "spring",
        Group = "nature",
        Colors = {
            Background = RGBA(21, 26, 19, 245),
            BackgroundLight = RGBA(37, 43, 33, 245),
            Accent = RGBA(178, 255, 140),
            Text = RGBA(255, 224, 240),
            TextSoft = RGBA(255, 224, 240, 175),
            TextDisabled = RGBA(142, 158, 133),
            Border = RGBA(72, 87, 65),
            Overlay = RGBA(255, 175, 215)
        }
    },
    {
        Id = "summer",
        Group = "nature",
        Colors = {
            Background = RGBA(16, 23, 26, 245),
            BackgroundLight = RGBA(27, 39, 43, 245),
            Accent = RGBA(77, 210, 255),
            Text = RGBA(255, 250, 224),
            TextSoft = RGBA(255, 250, 224, 175),
            TextDisabled = RGBA(120, 149, 158),
            Border = RGBA(53, 78, 87),
            Overlay = RGBA(255, 242, 175)
        }
    },
    {
        Id = "winter",
        Group = "nature",
        Colors = {
            Background = RGBA(22, 24, 26, 245),
            BackgroundLight = RGBA(38, 41, 43, 245),
            Accent = RGBA(191, 228, 255),
            Text = RGBA(255, 255, 255),
            TextSoft = RGBA(255, 255, 255, 175),
            TextDisabled = RGBA(144, 152, 158),
            Border = RGBA(75, 82, 87),
            Overlay = RGBA(255, 255, 255)
        }
    },
    {
        Id = "aurora",
        Group = "nature",
        Colors = {
            Background = RGBA(15, 26, 20, 245),
            BackgroundLight = RGBA(26, 43, 35, 245),
            Accent = RGBA(64, 255, 159),
            Text = RGBA(242, 224, 255),
            TextSoft = RGBA(242, 224, 255, 175),
            TextDisabled = RGBA(117, 158, 138),
            Border = RGBA(51, 87, 69),
            Overlay = RGBA(222, 175, 255)
        }
    },
    {
        Id = "storm",
        Group = "nature",
        Colors = {
            Background = RGBA(21, 23, 26, 245),
            BackgroundLight = RGBA(37, 39, 43, 245),
            Accent = RGBA(178, 210, 255),
            Text = RGBA(230, 238, 255),
            TextSoft = RGBA(230, 238, 255, 175),
            TextDisabled = RGBA(142, 149, 158),
            Border = RGBA(72, 78, 87),
            Overlay = RGBA(189, 211, 255)
        }
    },
    {
        Id = "rain",
        Group = "nature",
        Colors = {
            Background = RGBA(21, 23, 26, 245),
            BackgroundLight = RGBA(35, 40, 43, 245),
            Accent = RGBA(166, 218, 255),
            Text = RGBA(224, 247, 255),
            TextSoft = RGBA(224, 247, 255, 175),
            TextDisabled = RGBA(139, 150, 158),
            Border = RGBA(70, 80, 87),
            Overlay = RGBA(175, 235, 255)
        }
    },
    {
        Id = "desert",
        Group = "nature",
        Colors = {
            Background = RGBA(26, 22, 18, 245),
            BackgroundLight = RGBA(43, 38, 31, 245),
            Accent = RGBA(255, 197, 115),
            Text = RGBA(255, 235, 224),
            TextSoft = RGBA(255, 235, 224, 175),
            TextDisabled = RGBA(158, 146, 128),
            Border = RGBA(87, 76, 60),
            Overlay = RGBA(255, 202, 175)
        }
    },
    {
        Id = "canyon",
        Group = "nature",
        Colors = {
            Background = RGBA(26, 18, 16, 245),
            BackgroundLight = RGBA(43, 31, 27, 245),
            Accent = RGBA(255, 121, 77),
            Text = RGBA(255, 240, 224),
            TextSoft = RGBA(255, 240, 224, 175),
            TextDisabled = RGBA(158, 129, 120),
            Border = RGBA(87, 62, 53),
            Overlay = RGBA(255, 215, 175)
        }
    },
    {
        Id = "jungle",
        Group = "nature",
        Colors = {
            Background = RGBA(16, 26, 17, 245),
            BackgroundLight = RGBA(27, 43, 30, 245),
            Accent = RGBA(77, 255, 106),
            Text = RGBA(237, 255, 224),
            TextSoft = RGBA(237, 255, 224, 175),
            TextDisabled = RGBA(120, 158, 126),
            Border = RGBA(53, 87, 59),
            Overlay = RGBA(209, 255, 175)
        }
    },
    {
        Id = "tropical",
        Group = "nature",
        Colors = {
            Background = RGBA(15, 26, 24, 245),
            BackgroundLight = RGBA(26, 43, 41, 245),
            Accent = RGBA(64, 255, 223),
            Text = RGBA(255, 224, 240),
            TextSoft = RGBA(255, 224, 240, 175),
            TextDisabled = RGBA(117, 158, 151),
            Border = RGBA(51, 87, 81),
            Overlay = RGBA(255, 175, 215)
        }
    },
    {
        Id = "coralreef",
        Group = "nature",
        Colors = {
            Background = RGBA(26, 18, 17, 245),
            BackgroundLight = RGBA(43, 32, 30, 245),
            Accent = RGBA(255, 128, 102),
            Text = RGBA(224, 255, 255),
            TextSoft = RGBA(224, 255, 255, 175),
            TextDisabled = RGBA(158, 131, 125),
            Border = RGBA(87, 63, 58),
            Overlay = RGBA(175, 255, 255)
        }
    },
    {
        Id = "moonlight",
        Group = "nature",
        Colors = {
            Background = RGBA(23, 23, 26, 245),
            BackgroundLight = RGBA(39, 40, 43, 245),
            Accent = RGBA(204, 217, 255),
            Text = RGBA(224, 224, 255),
            TextSoft = RGBA(224, 224, 255, 175),
            TextDisabled = RGBA(147, 150, 158),
            Border = RGBA(77, 80, 87),
            Overlay = RGBA(175, 175, 255)
        }
    },
    {
        Id = "dawn",
        Group = "nature",
        Colors = {
            Background = RGBA(26, 22, 19, 245),
            BackgroundLight = RGBA(43, 37, 33, 245),
            Accent = RGBA(255, 188, 140),
            Text = RGBA(255, 224, 240),
            TextSoft = RGBA(255, 224, 240, 175),
            TextDisabled = RGBA(158, 144, 133),
            Border = RGBA(87, 74, 65),
            Overlay = RGBA(255, 175, 215)
        }
    },
    {
        Id = "twilight",
        Group = "nature",
        Colors = {
            Background = RGBA(21, 19, 26, 245),
            BackgroundLight = RGBA(37, 33, 43, 245),
            Accent = RGBA(178, 140, 255),
            Text = RGBA(224, 235, 255),
            TextSoft = RGBA(224, 235, 255, 175),
            TextDisabled = RGBA(142, 133, 158),
            Border = RGBA(72, 65, 87),
            Overlay = RGBA(175, 202, 255)
        }
    },
    {
        Id = "starlight",
        Group = "nature",
        Colors = {
            Background = RGBA(21, 23, 26, 245),
            BackgroundLight = RGBA(37, 39, 43, 245),
            Accent = RGBA(178, 204, 255),
            Text = RGBA(224, 224, 255),
            TextSoft = RGBA(224, 224, 255, 175),
            TextDisabled = RGBA(142, 147, 158),
            Border = RGBA(72, 77, 87),
            Overlay = RGBA(175, 175, 255)
        }
    },
    {
        Id = "coffee",
        Group = "food",
        Colors = {
            Background = RGBA(26, 21, 18, 245),
            BackgroundLight = RGBA(43, 36, 31, 245),
            Accent = RGBA(255, 173, 115),
            Text = RGBA(255, 240, 224),
            TextSoft = RGBA(255, 240, 224, 175),
            TextDisabled = RGBA(158, 141, 128),
            Border = RGBA(87, 71, 60),
            Overlay = RGBA(255, 215, 175)
        }
    },
    {
        Id = "matcha",
        Group = "food",
        Colors = {
            Background = RGBA(23, 26, 18, 245),
            BackgroundLight = RGBA(39, 43, 32, 245),
            Accent = RGBA(202, 255, 128),
            Text = RGBA(247, 255, 224),
            TextSoft = RGBA(247, 255, 224, 175),
            TextDisabled = RGBA(147, 158, 131),
            Border = RGBA(77, 87, 63),
            Overlay = RGBA(235, 255, 175)
        }
    },
    {
        Id = "chocolate",
        Group = "food",
        Colors = {
            Background = RGBA(26, 19, 16, 245),
            BackgroundLight = RGBA(43, 34, 29, 245),
            Accent = RGBA(242, 137, 85),
            Text = RGBA(255, 237, 224),
            TextSoft = RGBA(255, 237, 224, 175),
            TextDisabled = RGBA(158, 134, 122),
            Border = RGBA(87, 66, 56),
            Overlay = RGBA(255, 209, 175)
        }
    },
    {
        Id = "wine",
        Group = "food",
        Colors = {
            Background = RGBA(26, 16, 18, 245),
            BackgroundLight = RGBA(43, 27, 31, 245),
            Accent = RGBA(255, 77, 121),
            Text = RGBA(255, 224, 224),
            TextSoft = RGBA(255, 224, 224, 175),
            TextDisabled = RGBA(158, 120, 129),
            Border = RGBA(87, 53, 62),
            Overlay = RGBA(255, 175, 175)
        }
    },
    {
        Id = "lemon",
        Group = "food",
        Colors = {
            Background = RGBA(26, 25, 14, 245),
            BackgroundLight = RGBA(43, 42, 25, 245),
            Accent = RGBA(255, 238, 51),
            Text = RGBA(255, 255, 224),
            TextSoft = RGBA(255, 255, 224, 175),
            TextDisabled = RGBA(158, 154, 114),
            Border = RGBA(87, 84, 49),
            Overlay = RGBA(255, 255, 175)
        }
    },
    {
        Id = "berry",
        Group = "food",
        Colors = {
            Background = RGBA(26, 16, 22, 245),
            BackgroundLight = RGBA(43, 29, 38, 245),
            Accent = RGBA(255, 89, 200),
            Text = RGBA(245, 224, 255),
            TextSoft = RGBA(245, 224, 255, 175),
            TextDisabled = RGBA(158, 122, 146),
            Border = RGBA(87, 56, 76),
            Overlay = RGBA(228, 175, 255)
        }
    },
    {
        Id = "grape",
        Group = "food",
        Colors = {
            Background = RGBA(23, 17, 26, 245),
            BackgroundLight = RGBA(39, 30, 43, 245),
            Accent = RGBA(204, 102, 255),
            Text = RGBA(250, 224, 255),
            TextSoft = RGBA(250, 224, 255, 175),
            TextDisabled = RGBA(147, 125, 158),
            Border = RGBA(77, 58, 87),
            Overlay = RGBA(242, 175, 255)
        }
    },
    {
        Id = "honey",
        Group = "food",
        Colors = {
            Background = RGBA(26, 22, 14, 245),
            BackgroundLight = RGBA(43, 38, 24, 245),
            Accent = RGBA(255, 190, 38),
            Text = RGBA(255, 242, 224),
            TextSoft = RGBA(255, 242, 224, 175),
            TextDisabled = RGBA(158, 144, 112),
            Border = RGBA(87, 75, 46),
            Overlay = RGBA(255, 222, 175)
        }
    },
    {
        Id = "bubblegum",
        Group = "food",
        Colors = {
            Background = RGBA(26, 19, 23, 245),
            BackgroundLight = RGBA(43, 33, 39, 245),
            Accent = RGBA(255, 140, 207),
            Text = RGBA(224, 250, 255),
            TextSoft = RGBA(224, 250, 255, 175),
            TextDisabled = RGBA(158, 133, 148),
            Border = RGBA(87, 65, 78),
            Overlay = RGBA(175, 242, 255)
        }
    },
    {
        Id = "cottoncandy",
        Group = "food",
        Colors = {
            Background = RGBA(26, 21, 24, 245),
            BackgroundLight = RGBA(43, 37, 41, 245),
            Accent = RGBA(255, 178, 230),
            Text = RGBA(224, 245, 255),
            TextSoft = RGBA(224, 245, 255, 175),
            TextDisabled = RGBA(158, 142, 153),
            Border = RGBA(87, 72, 82),
            Overlay = RGBA(175, 228, 255)
        }
    },
    {
        Id = "whiteout",
        Group = "plain",
        Colors = {
            Background = RGBA(26, 26, 26, 245),
            BackgroundLight = RGBA(43, 43, 43, 245),
            Accent = RGBA(255, 255, 255),
            Text = RGBA(255, 255, 255),
            TextSoft = RGBA(255, 255, 255, 175),
            TextDisabled = RGBA(158, 158, 158),
            Border = RGBA(87, 87, 87),
            Overlay = RGBA(255, 255, 255)
        }
    },
    {
        Id = "blackout",
        Group = "plain",
        Colors = {
            Background = RGBA(26, 26, 26, 245),
            BackgroundLight = RGBA(43, 43, 43, 245),
            Accent = RGBA(158, 158, 158),
            Text = RGBA(255, 255, 255),
            TextSoft = RGBA(255, 255, 255, 175),
            TextDisabled = RGBA(158, 158, 158),
            Border = RGBA(87, 87, 87),
            Overlay = RGBA(255, 255, 255)
        }
    },
    {
        Id = "amber",
        Group = "plain",
        Colors = {
            Background = RGBA(26, 21, 13, 245),
            BackgroundLight = RGBA(43, 36, 23, 245),
            Accent = RGBA(255, 166, 13),
            Text = RGBA(255, 240, 224),
            TextSoft = RGBA(255, 240, 224, 175),
            TextDisabled = RGBA(158, 140, 109),
            Border = RGBA(87, 71, 44),
            Overlay = RGBA(255, 215, 175)
        }
    },
    {
        Id = "matrix",
        Group = "plain",
        Colors = {
            Background = RGBA(13, 26, 14, 245),
            BackgroundLight = RGBA(23, 43, 25, 245),
            Accent = RGBA(25, 255, 45),
            Text = RGBA(224, 255, 235),
            TextSoft = RGBA(224, 255, 235, 175),
            TextDisabled = RGBA(109, 158, 113),
            Border = RGBA(44, 87, 47),
            Overlay = RGBA(175, 255, 202)
        }
    },
    {
        Id = "ice",
        Group = "plain",
        Colors = {
            Background = RGBA(17, 22, 26, 245),
            BackgroundLight = RGBA(30, 38, 43, 245),
            Accent = RGBA(102, 191, 255),
            Text = RGBA(224, 237, 255),
            TextSoft = RGBA(224, 237, 255, 175),
            TextDisabled = RGBA(125, 144, 158),
            Border = RGBA(58, 75, 87),
            Overlay = RGBA(175, 209, 255)
        }
    }
}

return Themes
