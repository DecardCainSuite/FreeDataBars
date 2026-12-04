-- Free Data Bars - options window (LibFreeUI): free-standing (/fdb) or inside Free Hub.

local ADDON, ns = ...
local UI = LibStub("LibFreeUI-1.0")
local MEDIA = "Interface\\AddOns\\" .. ADDON .. "\\Media\\"

local kit = UI:New({ name = "FreeDataBarsOptions", title = "Free Data Bars", sub = "Data bar", addon = ADDON,
                     icon = MEDIA .. "icon", circle = MEDIA .. "circle", shadow = MEDIA .. "shadow", w = 780, h = 640,
                     nav = {
                         { "Data bar", { { "blocks", "Blocks" }, { "place", "Place and size" }, { "ldb", "Plugins" } } },
                         { "Game", { { "game", "Game bars" }, { "xp", "XP bar" } } },
                         { false, { { "profiles", "Profiles" } } },
                     } })
-- kit.o.tabs = { { "main", "Bar" }, { "game", "Game bars" }, { "ldb", "Plugins" }, { "profiles", "Profiles" } }   -- 0.3: tabs; 0.4: side list

local function P() return ns.P() end
local function Get(k) return function() return P()[k] end end
local function Set(k) return function(v) P()[k] = v; ns.Changed(); kit:Refresh() end end
local function Int(k) return function(v) P()[k] = math.floor(v); ns.Changed() end end

local function Build()
    local pages = kit:Build()
    local c = kit:Column(pages.blocks)
    c:Section("Blocks")
    for _, key in ipairs(ns.DEFAULTS.order) do
        local b = ns.BLOCKS[key]
        c:Switch(b.label, function() return P().blocks[key] end, function(v) P().blocks[key] = v; ns.Changed(); kit:Refresh() end)
    end
    c:Section("Details")
    c:Switch("Coordinates after the zone", Get("coords"), Set("coords"))
    c:Switch("24-hour clock", Get("clock24"), Set("clock24"))
    c:Hint("Hover a block for details; most blocks open the matching window on click (bags, character, guild, friends, map).", true)

    c = kit:Column(pages.place)
    c:Section("Place")
    c:Choice("Place", { { "BOTTOM", "Bottom" }, { "TOP", "Top" }, { "FREE", "Free" } }, Get("place"), Set("place"))
    c:ButtonRow("Free place", { { "Unlock to move", function() ns.ToggleUnlock() end, false, 150 } })
    c:Section("Size")
    c:Slider("Width", Get("width"), Int("width"), { lo = 0, hi = 2400, step = 20, min = 0, max = 6000 })
    c:Hint("0 = the whole screen.")
    c:Slider("Height", Get("height"), Int("height"), { lo = 14, hi = 40, step = 1, min = 10, max = 60 })
    c:Slider("Font size", Get("fontSize"), Int("fontSize"), { lo = 8, hi = 20, step = 1, min = 6, max = 30 })
    c:Slider("Background opacity", Get("bgAlpha"), function(v) P().bgAlpha = v; ns.Changed() end, { lo = 0, hi = 1, step = 0.05, min = 0, max = 1 })

    c = kit:Column(pages.game)
    c:Section("The game's own bars")
    c:Switch("Hide the XP and reputation bars", Get("hideXPBar"), Set("hideXPBar"))
    c:Switch("Hide the micro menu", Get("hideMicro"), Set("hideMicro"))
    c:Switch("Hide the bag bar", Get("hideBagsBar"), Set("hideBagsBar"))
    c:Hint("Free Data Bars shows the same things: XP and reputation, the bags, and a \"Menu\" block that opens the character, spellbook, talents, quests, guild, group finder and game menu windows.", true)

    c = kit:Column(pages.xp)
    c:Section("XP bar")
    c:Switch("Thin XP bar (reputation at the top level)", Get("xpBar"), Set("xpBar"))
    c:Slider("Width", Get("xpWidth"), Int("xpWidth"), { lo = 200, hi = 1000, step = 10, min = 100, max = 3000 })
    c:Slider("Height", Get("xpHeight"), Int("xpHeight"), { lo = 6, hi = 30, step = 1, min = 2, max = 60 })
    c:Section("Text")
    c:Dropdown("Shows", function()
        local out = {}
        for _, pr in ipairs(ns.XP_PRESETS) do out[#out + 1] = { key = pr.key, label = pr.label } end
        return out
    end, Get("xpText"), Set("xpText"))
    c:Input("My own text", Get("xpCustom"), function(v) P().xpCustom = v; ns.Changed() end)
    c:Hint("{pct} percent · {cur} / {max} XP · {left} to level · {level} {next} · {rested} {restedPct} rested · {rate} XP per hour · {ttl} time to level. Used when \"Shows\" is \"My own text\".", true)
    c:Section("Colour")
    c:Choice("Colour", { { "FIXED", "Purple" }, { "RESTED", "Blue when rested" }, { "PROGRESS", "Red to green" } }, Get("xpColour"), Set("xpColour"))
    c:Hint("XP per hour counts from your first XP of the session (shown after a minute). Right-click the bar to start it again.", true)

    -- LibDataBroker plugins: one switch per plugin found (24 at most)
    c = kit:Column(pages.ldb)
    c:Section("LibDataBroker plugins")
    c:Hint("Other addons can show their data here (their LibDataBroker objects). Tick the ones you want at the end of the bar.", true)
    local top = c.y
    local rows = {}
    for i = 1, 24 do
        rows[i] = c:Switch("", function() return rows[i].name and P().ldb[rows[i].name] end,
            function(v) if rows[i].name then P().ldb[rows[i].name] = v or nil; ns.Changed(); kit:Refresh() end end)
    end
    local none = c:Status(nil, function() return "" end)
    kit:OnRefresh(function()
        local LDB = LibStub("LibDataBroker-1.1", true)
        local names = {}
        if LDB then for name in LDB:DataObjectIterator() do names[#names + 1] = name end end
        table.sort(names)
        for i = 1, 24 do
            local name = names[i]
            rows[i].name = name
            rows[i].labelFS:SetText(name or ""); rows[i]:SetShown(name ~= nil); rows[i].labelFS:SetShown(name ~= nil)
        end
        none:ClearAllPoints(); none:SetPoint("TOPLEFT", pages.ldb, "TOPLEFT", 22, top - 9)
        none:SetText(#names == 0 and "No plugin found." or "")
        pages.ldb:SetHeight(-top + math.max(1, math.min(24, #names)) * 32 + 16)
    end)

    kit:ProfilesPage(pages.profiles, { mgr = function() return ns.profiles end, title = "Free Data Bars", switched = function() ns.Changed() end })
end

local function DoBuild() if not kit.frame then Build() end end
kit:RegisterHub("FreeDataBars", DoBuild, function(show) if ns.ApplyMinimapVisibility then ns.ApplyMinimapVisibility(show) end end)
function ns.Toggle()
    if not ns.GetDB() then return end
    kit:Toggle("FreeDataBars", DoBuild)
    kit:Refresh()
end
