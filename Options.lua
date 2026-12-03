-- Free Data Bars - options window (LibFreeUI): free-standing (/fdb) or inside Free Hub.

local ADDON, ns = ...
local UI = LibStub("LibFreeUI-1.0")
local MEDIA = "Interface\\AddOns\\" .. ADDON .. "\\Media\\"

local kit = UI:New({ name = "FreeDataBarsOptions", title = "Free Data Bars", sub = "Data bar", addon = ADDON,
                     icon = MEDIA .. "icon", circle = MEDIA .. "circle", shadow = MEDIA .. "shadow", w = 860, h = 640 })
kit.o.tabs = { { "main", "Bar" }, { "game", "Game bars" }, { "ldb", "Plugins" }, { "profiles", "Profiles" } }

local function P() return ns.P() end
local function Get(k) return function() return P()[k] end end
local function Set(k) return function(v) P()[k] = v; ns.Changed(); kit:Refresh() end end

local function Build()
    local pages = kit:Build()
    local LX, RX, COLW = kit.LX, kit.RX, kit.COLW
    local p = pages.main
    kit:Caption(p, "Blocks", LX, 0)
    for i, key in ipairs(ns.DEFAULTS.order) do
        local b = ns.BLOCKS[key]
        kit:SwitchRow(p, b.label, LX, kit:Y(i), COLW, function() return P().blocks[key] end,
            function(v) P().blocks[key] = v; ns.Changed(); kit:Refresh() end)
    end
    kit:SwitchRow(p, "Coordinates after the zone", LX, kit:Y(#ns.DEFAULTS.order + 1), COLW, Get("coords"), Set("coords"))

    kit:Caption(p, "Place", RX, 0)
    kit:Segmented(p, { { "BOTTOM", "Bottom" }, { "TOP", "Top" }, { "FREE", "Free" } }, RX, kit:Y(1), COLW, Get("place"), Set("place"))
    kit:SliderRow(p, "Width (0 = whole screen)", RX, kit:Y(2), COLW, Get("width"), function(v) P().width = math.floor(v); ns.Changed() end,
        { lo = 0, hi = 2400, step = 20, min = 0, max = 6000 })
    kit:SliderRow(p, "Height", RX, kit:Y(3), COLW, Get("height"), function(v) P().height = math.floor(v); ns.Changed() end,
        { lo = 14, hi = 40, step = 1, min = 10, max = 60 })
    kit:SliderRow(p, "Font size", RX, kit:Y(4), COLW, Get("fontSize"), function(v) P().fontSize = math.floor(v); ns.Changed() end,
        { lo = 8, hi = 20, step = 1, min = 6, max = 30 })
    kit:SliderRow(p, "Background opacity", RX, kit:Y(5), COLW, Get("bgAlpha"), function(v) P().bgAlpha = v; ns.Changed() end,
        { lo = 0, hi = 1, step = 0.05, min = 0, max = 1 })
    kit:SwitchRow(p, "24-hour clock", RX, kit:Y(6), COLW, Get("clock24"), Set("clock24"))
    local bUnlock = kit:Button(p, "Unlock to move", 150, false, function() ns.ToggleUnlock() end)
    bUnlock:SetPoint("TOPLEFT", RX, kit:Y(7)); kit:Flow(bUnlock, "TOPLEFT", RX, kit:Y(7))
    kit:Hint(p, "Hover a block for details; most blocks open the matching window on click (bags, character, guild, friends, map).", RX, kit:Y(8) + 4, COLW)

    -- LibDataBroker plugins
    local l = pages.ldb
    local gp = pages.game
    kit:Caption(gp, "The game's own bars", LX, 0)
    kit:SwitchRow(gp, "Hide the XP and reputation bars", LX, kit:Y(1), COLW, Get("hideXPBar"), Set("hideXPBar"))
    kit:SwitchRow(gp, "Hide the micro menu", LX, kit:Y(2), COLW, Get("hideMicro"), Set("hideMicro"))
    kit:SwitchRow(gp, "Hide the bag bar", LX, kit:Y(3), COLW, Get("hideBagsBar"), Set("hideBagsBar"))
    kit:Caption(gp, "XP bar", LX, kit:Y(4) - 6)
    kit:SwitchRow(gp, "Thin XP bar (reputation at the top level)", LX, kit:Y(5), COLW, Get("xpBar"), Set("xpBar"))
    kit:SliderRow(gp, "Width", LX, kit:Y(6), COLW, Get("xpWidth"), function(v) P().xpWidth = math.floor(v); ns.Changed() end,
        { lo = 200, hi = 1000, step = 10, min = 100, max = 3000 })
    kit:SliderRow(gp, "Height", LX, kit:Y(7), COLW, Get("xpHeight"), function(v) P().xpHeight = math.floor(v); ns.Changed() end,
        { lo = 6, hi = 30, step = 1, min = 2, max = 60 })
    kit:Hint(gp, "Free Data Bars shows the same things: XP and reputation, the bags, and a \"Menu\" block that opens the character, spellbook, talents, quests, guild, group finder and game menu windows.", RX, kit:Y(1) + 4, COLW)

    kit:Caption(l, "LibDataBroker plugins", LX, 0)
    kit:Hint(l, "Other addons can show their data here (their LibDataBroker objects). Tick the ones you want at the end of the bar.", LX, kit:Y(1) + 8, kit.W - 2 * LX)
    local rows = {}
    kit:OnRefresh(function()
        local LDB = LibStub("LibDataBroker-1.1", true)
        local names = {}
        if LDB then for name in LDB:DataObjectIterator() do names[#names + 1] = name end end
        table.sort(names)
        for i, name in ipairs(names) do
            if not rows[i] and i <= 24 then
                local col, row = (i - 1) % 2, math.floor((i - 1) / 2)
                rows[i] = kit:SwitchRow(l, "", col == 0 and LX or RX, kit:Y(row + 3), COLW,
                    function() return rows[i].name and P().ldb[rows[i].name] end,
                    function(v) if rows[i].name then P().ldb[rows[i].name] = v or nil; ns.Changed(); kit:Refresh() end end)
            end
            if rows[i] then rows[i].name = name; rows[i].labelFS:SetText(name); rows[i]:Show(); rows[i].labelFS:Show() end
        end
        for i = #names + 1, #rows do rows[i]:Hide(); rows[i].labelFS:Hide() end
    end)

    local pp = pages.profiles
    local PM = function() return ns.profiles end
    local function items(except)
        local out, m = {}, PM()
        if not m then return out end
        for _, name in ipairs(m:List()) do if not (except and name == m:Current()) then out[#out + 1] = { key = name, label = name } end end
        return out
    end
    kit:Caption(pp, "Profile", LX, 0)
    kit:Dropdown(pp, "This character", LX, kit:Y(1), COLW, function() return items(false) end,
        function() return PM() and PM():Current() end, function(v) if PM() then PM():Set(v); ns.Changed(); kit:Refresh() end end)
    kit:Dropdown(pp, "Copy settings", LX, kit:Y(2), COLW, function() return items(true) end,
        function() return "from another profile..." end, function(v) if PM() then PM():CopyFrom(v); ns.Changed(); kit:Refresh() end end)
    kit:Dropdown(pp, "Delete", LX, kit:Y(3), COLW, function() return items(true) end,
        function() return "choose a profile..." end, function(v) if PM() then PM():Delete(v); kit:Refresh() end end)
end

local function DoBuild() if not kit.frame then Build() end end
kit:RegisterHub("FreeDataBars", DoBuild, function(show) if ns.ApplyMinimapVisibility then ns.ApplyMinimapVisibility(show) end end)
function ns.Toggle()
    if not ns.GetDB() then return end
    kit:Toggle("FreeDataBars", DoBuild)
    kit:Refresh()
end
