local ReadyMade = {}

ReadyMade.List = {
    { Id = "fps", Lines = { "fps", "frametime", "lowfps" } },
    { Id = "drive", Lines = { "speed", "gear", "rpm", "topspeed", "carhealth", "music" } },
    { Id = "fight", Lines = { "health", "ram", "weapon", "ammo", "enemies", "downs", "wanted" } },
    { Id = "roam", Lines = { "area", "clock", "heading", "height", "waypoint", "travelled" } },
    { Id = "quest", Lines = { "quest", "objective", "objdist" } },
    { Id = "grind", Lines = { "level", "xp", "points", "money", "earned" } },
    { Id = "coords", Lines = { "posx", "posy", "posz", "angle", "pitch", "fov" } },
    { Id = "crit", Lines = { "critchance", "critdamage", "headshot", "hitdmg", "lasthit", "besthit", "livedps" } },
    { Id = "net", Lines = { "ram", "ramregen", "os", "oscharge", "quickdamage", "quickcrit" } },
    { Id = "tank", Lines = { "health", "healthregen", "armor", "mitchance", "mitstrength", "heals", "hurt" } },
    { Id = "stunt", Lines = { "speed", "launch", "airtime", "jump", "flips" } },
    { Id = "chase", Lines = { "wanted", "stars", "police", "speed", "carhealth", "tires" } },
    { Id = "own", Lines = { "gigs", "sidejobs", "psychos", "cars", "homes", "travelpoints", "tarot" } },
    { Id = "stream", Lines = { "area", "clock", "quest", "music", "level", "playtime" } },
    { Id = "none", Lines = {} }
}

return ReadyMade
