-- Free Data Bars - settings shipped with the addon (Decard's choices). Used only for a new profile.

local ADDON, ns = ...

ns.DEFAULTS = {
    -- blocks, in this order; each can be switched off
    order = { "menu", "gold", "durability", "bags", "ammo", "xp", "guild", "friends", "location", "fps", "latency", "clock" },
    blocks = { menu = true, gold = true, durability = true, bags = true, ammo = true, xp = true, guild = true, friends = true,
               location = true, fps = true, latency = true, clock = true },
    ldb = {},                  -- LibDataBroker plugins shown at the end: { [name] = true }

    -- the bar
    place = "BOTTOM",          -- BOTTOM | TOP | LEFT | RIGHT (0.3.1: a column of icons) | FREE (dragged with the Unlock button)
    display = "TEXT",          -- 0.3.1, top / bottom / free bar: TEXT | ICONTEXT (icon + text) | ICON (icon + short value)
    sideWidth = 44,            -- 0.3.1, left / right bar: its width
    sideCell = 44,             -- 0.3.1, left / right bar: height of each block
    actions = {},              -- 0.3.1: what a click on each block opens ({ [block] = action key }, see Actions.lua)
    pos = { x = 0, y = 0 },    -- FREE: centre offset from the screen's centre
    width = 0,                 -- 0 = the whole screen width
    height = 22,
    fontSize = 12,
    bgAlpha = 0.85,
    clock24 = true,
    coords = true,             -- coordinates after the zone name

    -- 0.4: the game's own bars that Free Data Bars replaces (hidden: alpha 0, no mouse)
    hideXPBar = true,          -- XP and reputation bars at the bottom of the screen
    hideMicro = true,          -- micro menu (the "Menu" block opens the same windows)
    hideBagsBar = true,        -- bag bar (the "Bags" block opens the bags)
    -- 0.3: a thin XP bar of our own (reputation at the maximum level)
    xpBar = true,
    xpPos = { point = "TOP", x = 0, y = -4 },
    xpWidth = 580, xpHeight = 16,
    -- 0.3.1: text and colour of the XP bar
    xpText = "FULL",           -- PCT | VALUES | LEFT | RESTED | RATE | FULL | CUSTOM
    xpCustom = "{pct} · {left} left · {rate}/h",
    xpQuests = true,           -- 0.5: the XP of the finished quests, as a segment
    xpColour = "SEGMENTS",     -- 0.5: SEGMENTS (blue, rested purple, quests green) | FIXED (purple) | RESTED (blue while rested XP is left) | PROGRESS (red -> green)
}
