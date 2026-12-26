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
    -- 0.3.1: one row per block, in the bar's order: on / off, its name, move up / down, what a click opens
    c:Section("Blocks, in the bar's order")
    c:Hint("Left to right (top to bottom on a side bar). The arrows move a block; the list on the right is what a click on it opens.", true)
    local UP, DOWN = "Interface\\ChatFrame\\UI-ChatIcon-ScrollUp-Up", "Interface\\ChatFrame\\UI-ChatIcon-ScrollDown-Up"
    local function Order()
        local p = P()
        -- every known block once, in the saved order, new ones at the end
        local out, seen = {}, {}
        for _, k in ipairs(p.order or {}) do if ns.BLOCKS[k] and not seen[k] then seen[k] = true; out[#out + 1] = k end end
        for _, k in ipairs(ns.DEFAULTS.order) do if ns.BLOCKS[k] and not seen[k] then seen[k] = true; out[#out + 1] = k end end
        p.order = out
        return out
    end
    local function Move(i, d)
        local o = Order()
        local j = i + d
        if j < 1 or j > #o then return end
        o[i], o[j] = o[j], o[i]
        ns.Changed(); kit:Refresh()
    end
    local function ArrowButton(parent, tex, onClick)
        local b = CreateFrame("Button", nil, parent); b:SetSize(22, 22)
        b:SetNormalTexture(tex); b:SetHighlightTexture(tex)
        local ht = b.GetHighlightTexture and b:GetHighlightTexture(); if ht then ht:SetAlpha(0.4) end
        b:SetScript("OnClick", onClick)
        return b
    end
    local actionItems = function()
        local out = {}
        for _, a in ipairs(ns.ACTIONS) do out[#out + 1] = { key = a.key, label = a.label } end
        return out
    end
    local nRows = #ns.DEFAULTS.order
    if c.Need then c:Need(470, true) end      -- a row: switch, icon, name, arrows, action
    for i = 1, nRows do
        c:Custom(32, function(parent, x, y, w)
            local function key() return Order()[i] end
            local sw = kit:Switch(parent, function() local k = key(); return k and P().blocks[k] end,
                function(v) local k = key(); if k then P().blocks[k] = v; ns.Changed(); kit:Refresh() end end)
            sw:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y - 7)
            local icon = parent:CreateTexture(nil, "ARTWORK"); icon:SetSize(18, 18); icon:SetPoint("LEFT", sw, "RIGHT", 10, 0)
            icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            local name = kit:Text(parent, 13, UI.C.text); name:SetPoint("LEFT", icon, "RIGHT", 8, 0); name:SetWidth(150); name:SetJustifyH("LEFT")
            local up = ArrowButton(parent, UP, function() Move(i, -1) end); up:SetPoint("LEFT", name, "RIGHT", 4, 0)
            local down = ArrowButton(parent, DOWN, function() Move(i, 1) end); down:SetPoint("LEFT", up, "RIGHT", 0, 0)
            kit.noFlow = true
            local dd = kit:Dropdown(parent, nil, 0, 0, 210, actionItems,
                function() local k = key(); return (k and P().actions and P().actions[k]) or "DEFAULT" end,
                function(v)
                    local k = key(); if not k then return end
                    P().actions = P().actions or {}
                    P().actions[k] = (v ~= "DEFAULT") and v or nil
                    ns.Changed(); kit:Refresh()
                end, 0)
            kit.noFlow = nil
            dd:ClearAllPoints(); dd:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -(c.R or 18), y - 3)
            kit:OnRefresh(function()
                local k = key(); local d = k and ns.BLOCKS[k]
                if ns.DecorateBlocks then ns.DecorateBlocks() end
                name:SetText(d and d.label or "")
                icon:SetTexture(d and d.icon or nil)
                up:SetEnabled(i > 1); up:SetAlpha(i > 1 and 1 or 0.25)
                down:SetEnabled(i < #Order()); down:SetAlpha(i < #Order() and 1 or 0.25)
            end)
        end, true)
    end
    c:Section("Details")
    c:Switch("Coordinates after the zone", Get("coords"), Set("coords"))
    c:Switch("24-hour clock", Get("clock24"), Set("clock24"))
    c:Hint("Hover a block for details; most blocks open the matching window on click (bags, character, guild, friends, map).", true)

    c = kit:Column(pages.place)
    c:Section("Place")
    c:Dropdown("Place", function()
        return { { key = "BOTTOM", label = "Bottom edge" }, { key = "TOP", label = "Top edge" }, { key = "LEFT", label = "Left edge (icons)" },
                 { key = "RIGHT", label = "Right edge (icons)" }, { key = "FREE", label = "Free (unlock to move)" } }
    end, Get("place"), Set("place"))
    c:ButtonRow("Free place", { { "Unlock to move", function() ns.ToggleUnlock() end, false, 150 } })
    c:Dropdown("Blocks show", function()
        return { { key = "TEXT", label = "Text" }, { key = "ICONTEXT", label = "Icon and text" }, { key = "ICON", label = "Icon and short value" } }
    end, Get("display"), Set("display"))
    c:Hint("On the left or right edge the bar is a column of icons, each with its short value; hover for the details.", true)
    c:Section("Side bar")
    c:Slider("Side bar width", Get("sideWidth"), Int("sideWidth"), { lo = 28, hi = 80, step = 1, min = 20, max = 160 })
    c:Slider("Block height", Get("sideCell"), Int("sideCell"), { lo = 28, hi = 70, step = 1, min = 20, max = 120 })
    c:Section("Size")
    c:Slider("Length", Get("width"), Int("width"), { lo = 0, hi = 2400, step = 20, min = 0, max = 6000 })
    c:Hint("0 = the whole edge of the screen.")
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
    c:Hint("{pct} percent · {cur} / {max} XP · {left} to level · {level} {next} · {rested} {restedPct} rested · {quests} {questsPct} quests to hand in · {rate} XP per hour · {ttl} time to level. Used when \"Shows\" is \"My own text\".", true)
    c:Section("Colour")
    c:Switch("Show the XP of finished quests (green)", Get("xpQuests"), Set("xpQuests"))
    c:Dropdown("Colour", { { key = "SEGMENTS", label = "Segments (earned, rested, quests)" }, { key = "FIXED", label = "Purple" },
        { key = "RESTED", label = "Blue when rested" }, { key = "PROGRESS", label = "Red to green" } }, Get("xpColour"), Set("xpColour"))
    c:Hint("Segments: blue = XP earned, purple = rested XP, green = finished quests to hand in.", true)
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
