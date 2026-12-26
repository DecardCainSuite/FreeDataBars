local ns = NS
local pass, fail = 0, 0
local function eq(n, g, w) if g == w then pass = pass + 1 else fail = fail + 1; io.write("FAIL " .. n .. "\n   got:  " .. tostring(g) .. "\n   want: " .. tostring(w) .. "\n") end end
local function strip(s) return (tostring(s):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
MONEY = 1234567
GetInventoryItemDurability = function(s) if s == 1 then return 30, 100 elseif s == 5 then return 80, 100 end end
C_Container = { GetContainerNumSlots = function(b) return b == 0 and 16 or 10 end, GetContainerNumFreeSlots = function() return 1 end }
GetInventoryItemID = function(_, s) if s == 0 then return 2512 end end
GetInventoryItemCount = function() return 450 end
UnitClass = function() return "Hunter", "HUNTER" end
UnitLevel = function() return 30 end
MAX_PLAYER_LEVEL = 60
GetXPExhaustion = function() return 300 end
IsInGuild = function() return true end
GetNumGuildMembers = function() return 40, 7 end
C_FriendList = { GetNumOnlineFriends = function() return 2 end }
GetMinimapZoneText = function() return "Elwynn Forest" end
C_Map = { GetBestMapForUnit = function() return 1 end, GetPlayerMapPosition = function() return { GetXY = function() return 0.452, 0.61 end } end }
GetFramerate = function() return 59.7 end
GetNetStats = function() return 0, 0, 45, 60 end

FIRE("ADDON_LOADED", "FreeDataBars"); FIRE("PLAYER_LOGIN")
eq("no init error", #(FreeDataBarsDB.errors or {}), 0)
for _, e in ipairs(FreeDataBarsDB.errors or {}) do io.write("  init error: " .. e.where .. ": " .. e.msg .. "\n") end
eq("money short", strip(ns.Money(1234567, true)), "123g")
eq("money thousands", strip(ns.Money(12345678901, true)), "1 234 567g")
eq("money long", strip(ns.Money(1234567)), "123g 45s")
eq("xp", strip(ns.XPText(450, 1000, 300)), "XP 45.0%  +30% rested")
eq("coords", ns.Coords(0.452, 0.61), "45.2, 61.0")
eq("coords instance", ns.Coords(0, 0), nil)
local c = ns.Centres(1000, 4)
eq("centres", c[1] .. "," .. c[4], "125,875")
local B = ns.BLOCKS
eq("gold block", strip(B.gold.text()), "123g")
eq("durability block", strip(B.durability.text()), "30% dur")
eq("bags block", strip(B.bags.text()), "5/56 bags")
eq("ammo block", strip(B.ammo.text()), "450 ammo")
eq("xp block", strip(B.xp.text()), "XP 10.0%  +30% rested")
eq("guild block", strip(B.guild.text()), "7 guild")
eq("location block", strip(B.location.text()), "Elwynn Forest  45.2, 61.0")
eq("fps", strip(B.fps.text()), "60 fps")
eq("latency", strip(B.latency.text()), "60 ms")
ns.RefreshBar()
eq("no runtime error", #(FreeDataBarsDB.errors or {}), 0)
for _, e in ipairs(FreeDataBarsDB.errors or {}) do io.write("  error: " .. e.where .. ": " .. e.msg .. "\n") end
io.write(string.format("%d passed, %d failed\n", pass, fail))
pass, fail = 0, 0
eq("repair sum", ns.RepairTotal({ 100, 250 }), 350)
eq("repair none", ns.RepairTotal({}), nil)
io.write(string.format("0.2: %d passed, %d failed\n", pass, fail))

-- 0.4: game bars and the Menu block
pass, fail = 0, 0
local o = ns.MergeOrder({ "gold", "clock" }, { "menu", "gold", "clock", "fps" })
eq("menu first", table.concat(o, ","), "menu,gold,clock,fps")
local p2 = ns.Prepare({ order = { "gold", "durability", "bags", "ammo", "xp", "guild", "friends", "location", "fps", "latency", "clock" } })
eq("old order gets menu once", #p2.order, 12)
eq("old order menu first", p2.order[1], "menu")
eq("hide xp default", p2.hideXPBar, true)
MainStatusTrackingBarContainer = CreateFrame("Frame")
MainStatusTrackingBarContainer.SetAlpha = function(self, a) self._alpha = a end
MicroMenuContainer = CreateFrame("Frame")
ns.ApplyNatives()
eq("xp hidden", MainStatusTrackingBarContainer._alpha, 0)
eq("menu block", ns.BLOCKS.menu.label, "Menu")
io.write(string.format("0.4: %d passed, %d failed\n", pass, fail))

-- 0.3: XP bar and the Free UI layout
pass, fail = 0, 0
eq("xp mode", (ns.XPState(10, 60, 50, 100, 20, nil)), "xp")
eq("rep at max", (ns.XPState(60, 60, 0, 0, 0, { value = 5, size = 10 })), "rep")
eq("nothing", ns.XPState(60, 60, 0, 0, 0, nil), nil)
local LFL = LibStub("LibFreeLayout-1.0")
local done = LFL:ApplyLayout({ ["DB:dt"] = { point = "BOTTOM", x = 0, y = 1, w = 359, h = 20, rect = { 0, -709, 359, 20 } },
                               ["DB:xp"] = { point = "TOP", x = 0, y = -4, w = 580, h = 16 } })
eq("applier ran", done[1], "FreeDataBars")
eq("dt free", ns.P().place .. ns.P().pos.y, "FREE-709")
eq("xp pos", ns.P().xpPos.point .. ns.P().xpPos.y, "TOP-4")
local nOn = 0; for _, v in pairs(ns.P().blocks) do if v then nOn = nOn + 1 end end
eq("blocks fit", nOn, 7)
eq("menu first", ns.P().order[1], "menu")
io.write(string.format("0.3b: %d passed, %d failed\n", pass, fail))

-- 0.3.1: XP bar presets
do
    local pass, fail = 0, 0
    local function eq(n, g, w) if g == w then pass = pass + 1 else fail = fail + 1; io.write("FAIL " .. n .. "\n   got:  " .. tostring(g) .. "\n   want: " .. tostring(w) .. "\n") end end
    local ns = NS
    eq("short 12345", ns.ShortNum(12345), "12.3k")
    eq("short 999", ns.ShortNum(999), "999")
    eq("short 1.5M", ns.ShortNum(1500000), "1.5M")
    eq("duration", ns.Duration(3900), "1h 05m")
    eq("duration min", ns.Duration(720), "12m")
    eq("duration none", ns.Duration(nil), "?")
    local d = { cur = 12000, max = 40000, rested = 8000, level = 30, rate = 24000 }
    eq("pct", ns.XPFormat("{pct}", d), "30.0%")
    eq("values", ns.XPFormat(ns.XPPresetText("VALUES"), d), "12.0k / 40.0k · 30.0%")
    eq("left", ns.XPFormat(ns.XPPresetText("LEFT"), d), "30.0% · 28.0k to level 31")
    eq("rested", ns.XPFormat(ns.XPPresetText("RESTED"), d), "30.0% · rested 20%")
    eq("rate", ns.XPFormat(ns.XPPresetText("RATE"), d), "30.0% · 24.0k/h · level in 1h 10m")
    eq("no rate yet", ns.XPFormat("{rate}/h {ttl}", { cur = 1, max = 2 }), "-/h ?")
    eq("custom", ns.XPFormat(ns.XPPresetText("CUSTOM", "{level}:{left}"), d), "30:28.0k")
    eq("unknown token kept", ns.XPFormat("{zz}", d), "{zz}")
    eq("gain same level", ns.XPGain(100, 1000, 10, 250, 10), 150)
    eq("gain level up", ns.XPGain(900, 1000, 10, 50, 11), 150)
    local r = ns.XPColour("RESTED", 0.3, 100); eq("rested blue", r, 0.25)
    r = ns.XPColour("RESTED", 0.3, 0); eq("not rested purple", r, 0.58)
    local _, g = ns.XPColour("PROGRESS", 1, 0); eq("progress end green", g, 0.8)
    eq("old profile gets xpText", ns.Prepare({}).xpText, "FULL")
    io.write(string.format("0.3.1 xp: %d passed, %d failed\n", pass, fail))
end

-- 0.3.1: order, actions, side bar, display modes
do
    local pass, fail = 0, 0
    local function eq(n, g, w) if g == w then pass = pass + 1 else fail = fail + 1; io.write("FAIL " .. n .. "\n   got:  " .. tostring(g) .. "\n   want: " .. tostring(w) .. "\n") end end
    local ns = NS
    ns.DecorateBlocks()
    local B = ns.BLOCKS
    eq("icon gold", B.gold.icon, "Interface\\Icons\\INV_Misc_Coin_01")
    eq("short bags", B.bags.short(), "5")
    eq("short fps", B.fps.short(), "60")
    eq("short xp", B.xp.short(), "10%")
    eq("short gold", B.gold.short(), "123g")
    eq("shortof", ns.ShortOf("|cffeeeff332|r|cff9a9fb0/62 bags|r"), "32/62")
    -- actions
    CharacterMicroButton = CreateFrame("Button", "CharacterMicroButton"); CharacterMicroButton.Click = function() end
    eq("default secure", ns.SecureMacro(B.durability), "/click CharacterMicroButton")
    local p = ns.P()
    p.actions = { durability = "NONE", gold = "CHARACTER", clock = "RELOAD" }
    eq("none: no macro", ns.SecureMacro(B.durability), nil)
    eq("chosen secure", ns.SecureMacro(B.gold), "/click CharacterMicroButton")
    eq("reload macro", ns.SecureMacro(B.clock), "/reload")
    local hit = false
    FreeBagsAPI = { Toggle = function() hit = true; return true end }
    p.actions.fps = "BAGS"
    ns.RunClick(B.fps, "LeftButton", nil)
    eq("fn action", hit, true)
    hit = false
    ns.RunClick(B.durability, "LeftButton", nil)
    eq("none does nothing", hit, false)
    -- side bar and display modes render without error
    for _, pl in ipairs({ "LEFT", "RIGHT", "TOP", "BOTTOM" }) do
        p.place = pl
        for _, m in ipairs({ "TEXT", "ICONTEXT", "ICON" }) do p.display = m; ns.Changed(); ns.RefreshBar() end
    end
    eq("vertical", (function() p.place = "LEFT"; return ns.Vertical() end)(), true)
    p.place = "BOTTOM"; p.display = "TEXT"; p.actions = {}; ns.Changed()
    -- options page with the rows
    ns.Toggle()
    eq("no error", #(FreeDataBarsDB.errors or {}), 0)
    for _, e in ipairs(FreeDataBarsDB.errors or {}) do io.write("  error: " .. e.where .. ": " .. e.msg .. "\n") end
    io.write(string.format("0.3.1 bar: %d passed, %d failed\n", pass, fail))
end
-- 0.5: XP bar segments
do
    local pass, fail = 0, 0
    local function eq(n, g, w) if g == w then pass = pass + 1 else fail = fail + 1; io.write("FAIL " .. n .. "\n   got:  " .. tostring(g) .. "\n   want: " .. tostring(w) .. "\n") end end
    local ns = NS
    local r, q, front = ns.XPSegments(171138, 195000, 239748, 12000)
    eq("rested stops at the end", r, 195000); eq("quest end", q, 183138); eq("shorter one in front", front, true)
    r, q, front = ns.XPSegments(100, 1000, 50, 300)
    eq("short rested", r, 150); eq("long quest", q, 400); eq("rested in front", front, false)
    local d = { cur = 171138, max = 195000, rested = 239748, quests = 12000 }
    eq("texts", ns.XPFormat("{quests} {questsPct} {restedPct}", d), "12.0k 6% 123%")
    -- the scan: headers, hidden and unfinished quests, unknown and secret rewards count for nothing
    local LOG = {
        { isHeader = true, questID = 0 }, { questID = 11 }, { questID = 12 }, { questID = 13, isHidden = true },
        { questID = 14 }, { questID = 15 }, { questID = 16 },
    }
    local DONE, READY = { [11] = true, [13] = true, [14] = true, [15] = true }, { [16] = true }
    C_QuestLog = { GetNumQuestLogEntries = function() return #LOG end, GetInfo = function(i) return LOG[i] end,
        IsComplete = function(id) return DONE[id] or false end, ReadyForTurnIn = function(id) return READY[id] end }
    GetQuestLogRewardXP = nil
    eq("no reward function", (ns.ScanQuestXP()), 0)
    GetQuestLogRewardXP = function(id) if id == 14 then return SECRET elseif id == 15 then return 0 end return id * 100, id * 100 end
    local xp, n = ns.ScanQuestXP()
    eq("quest xp", xp, 2700); eq("quest count", n, 2)
    -- the former default colour moves to the segments once; a later choice stays
    local p = ns.Prepare({ xpColour = "RESTED" })
    eq("migrated", p.xpColour, "SEGMENTS")
    p.xpColour = "RESTED"; eq("kept", ns.Prepare(p).xpColour, "RESTED")
    eq("other colour kept", ns.Prepare({ xpColour = "PROGRESS" }).xpColour, "PROGRESS")
    ns.UpdateXPBar()
    eq("no error", #(FreeDataBarsDB.errors or {}), 0)
    io.write(string.format("0.5 segments: %d passed, %d failed\n", pass, fail))
end
