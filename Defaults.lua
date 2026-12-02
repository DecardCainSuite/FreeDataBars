-- Free Data Bars - settings shipped with the addon (Decard's choices). Used only for a new profile.

local ADDON, ns = ...

ns.DEFAULTS = {
    -- blocks, in this order; each can be switched off
    order = { "gold", "durability", "bags", "ammo", "xp", "guild", "friends", "location", "fps", "latency", "clock" },
    blocks = { gold = true, durability = true, bags = true, ammo = true, xp = true, guild = true, friends = true,
               location = true, fps = true, latency = true, clock = true },
    ldb = {},                  -- LibDataBroker plugins shown at the end: { [name] = true }

    -- the bar
    place = "BOTTOM",          -- BOTTOM | TOP | FREE (dragged with the Unlock button)
    pos = { x = 0, y = 0 },    -- FREE: centre offset from the screen's centre
    width = 0,                 -- 0 = the whole screen width
    height = 22,
    fontSize = 12,
    bgAlpha = 0.85,
    clock24 = true,
    coords = true,             -- coordinates after the zone name
}
