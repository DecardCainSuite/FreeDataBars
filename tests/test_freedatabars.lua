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
