-- Free Data Bars - the blocks. Each block: label, text() -> string or nil (nil hides the block), tooltip(tt),
-- click(button), events that refresh it. APIs as read in EllesmereUI's DataBars blocks (no code copied):
-- coordinates read 0,0 inside instances (hidden there), the watched reputation has an old and a new API,
-- the ammo slot is inventory slot 0 on this kind of client.

local ADDON, ns = ...

local function Hex(r, g, b) return string.format("|cff%02x%02x%02x", math.floor(r * 255), math.floor(g * 255), math.floor(b * 255)) end
local GOOD, MID, BAD, DIM = "|cff73d97f", "|cffffd25a", "|cffff6b61", "|cff9a9fb0"

-- ------------------------------------------------------------ pure helpers (tested in the fake client)
function ns.Money(c, short)
    c = math.floor(math.abs(c or 0))
    local g, s, cu = math.floor(c / 10000), math.floor(c / 100) % 100, c % 100
    if g > 0 then
        local gs = g >= 1000 and (string.format("%d", g):reverse():gsub("(%d%d%d)", "%1 "):reverse():gsub("^ ", "")) or tostring(g)
        return short and ("|cffffd25a" .. gs .. "g|r") or string.format("|cffffd25a%sg|r |cffc7c7cf%ds|r", gs, s)
    end
    if s > 0 then return string.format("|cffc7c7cf%ds|r |cffeda55f%dc|r", s, cu) end
    return string.format("|cffeda55f%dc|r", cu)
end
function ns.PctColour(p) return (p >= 50 and GOOD) or (p >= 20 and MID) or BAD end
function ns.XPText(cur, max, rested)
    if not cur or not max or max <= 0 then return nil end
    local t = string.format("XP %.1f%%", cur / max * 100)
    if rested and rested > 0 then t = t .. DIM .. string.format("  +%d%% rested|r", math.floor(rested / max * 100)) end
    return t
end
function ns.Coords(x, y)
    if not x or not y or (x == 0 and y == 0) then return nil end
    return string.format("%.1f, %.1f", x * 100, y * 100)
end

local session = { start = nil, money = nil }

local function Secret(v) return ns.IsSecret(v) end

-- ------------------------------------------------------------ block definitions
local B = {}
ns.BLOCKS = B

B.gold = {
    label = "Gold",
    events = { "PLAYER_MONEY" },
    text = function() return ns.Money(GetMoney(), true) end,
    tooltip = function(tt)
        tt:AddLine("Gold", 1, 0.54, 0.24)
        tt:AddDoubleLine("This character", ns.Money(GetMoney()), 0.8, 0.8, 0.8)
        local db = ns.GetDB()
        local total, list = 0, {}
        for name, c in pairs(db.account.gold or {}) do total = total + c; list[#list + 1] = { name, c } end
        table.sort(list, function(a, b) return a[2] > b[2] end)
        if #list > 1 then
            tt:AddLine(" ")
            for i = 1, math.min(#list, 10) do tt:AddDoubleLine(list[i][1], ns.Money(list[i][2]), 0.7, 0.71, 0.75) end
            tt:AddDoubleLine("All characters", ns.Money(total), 1, 1, 1)
        end
        local money = GetMoney()
        if session.money and not ns.IsSecret(money) and not ns.IsSecret(session.money) then
            local d = money - session.money
            local hours = math.max(60, time() - session.start) / 3600
            tt:AddLine(" ")
            tt:AddDoubleLine("This session", (d >= 0 and "+" or "-") .. ns.Money(d), 0.8, 0.8, 0.8)
            if d > 0 then tt:AddDoubleLine("Per hour", ns.Money(d / hours), 0.8, 0.8, 0.8) end
        end
        tt:AddLine(" "); tt:AddLine("Click: bags", 0.5, 0.52, 0.56)
    end,
    click = function() if ToggleAllBags then ToggleAllBags() end end,
}

local DUR_SLOTS = { 1, 3, 5, 6, 7, 8, 9, 10, 16, 17, 18 }
local SLOT_NAMES = { [1] = "Head", [3] = "Shoulder", [5] = "Chest", [6] = "Waist", [7] = "Legs", [8] = "Feet", [9] = "Wrist",
                     [10] = "Hands", [16] = "Main hand", [17] = "Off hand", [18] = "Ranged" }
local function Durability()
    local low, list = 100, {}
    for _, s in ipairs(DUR_SLOTS) do
        local cur, max = GetInventoryItemDurability(s)
        if cur and max and max > 0 and not Secret(cur) and not Secret(max) then
            local p = cur / max * 100
            list[#list + 1] = { s, p }
            if p < low then low = p end
        end
    end
    return low, list
end
-- repair cost of one slot, read from the item's tooltip data (nil when the client does not give it)
local function SlotRepair(slot)
    if not (C_TooltipInfo and C_TooltipInfo.GetInventoryItem) then return nil end
    local ok, data = pcall(C_TooltipInfo.GetInventoryItem, "player", slot)
    local c = ok and data and data.repairCost
    if c and not Secret(c) and type(c) == "number" then return c end
end
-- pure: total of the known costs; nil when none is known
function ns.RepairTotal(costs)
    local total, known = 0, false
    for _, c in pairs(costs) do if type(c) == "number" then total = total + c; known = true end end
    return known and total or nil
end
B.durability = {
    label = "Durability",
    events = { "UPDATE_INVENTORY_DURABILITY", "PLAYER_EQUIPMENT_CHANGED", "UPDATE_INVENTORY_ALERTS" },
    text = function() local low = Durability(); return ns.PctColour(low) .. math.floor(low) .. "%|r " .. DIM .. "dur|r" end,
    tooltip = function(tt)
        tt:AddLine("Durability", 1, 0.54, 0.24)
        local _, list = Durability()
        local costs = {}
        for _, e in ipairs(list) do
            tt:AddDoubleLine(SLOT_NAMES[e[1]] or e[1], ns.PctColour(e[2]) .. math.floor(e[2]) .. "%|r", 0.8, 0.8, 0.8)
            if e[2] < 100 then costs[#costs + 1] = SlotRepair(e[1]) end
        end
        local total = ns.RepairTotal(costs)
        if total and total > 0 then tt:AddLine(" "); tt:AddDoubleLine("Repair cost", ns.Money(total), 0.8, 0.8, 0.8) end
        tt:AddLine(" "); tt:AddLine("Click: character", 0.5, 0.52, 0.56)
    end,
    secureClick = { "CharacterMicroButton" },     -- the game's button, through a secure macro (see Bar.lua)
    click = function() end,
    -- click = function() if ToggleCharacter then pcall(ToggleCharacter, "PaperDollFrame") end end,   -- ran the character window tainted
}

local function BagSpace()
    local free, total = 0, 0
    if not C_Container then return 0, 0 end
    for bag = 0, (NUM_BAG_SLOTS or 4) do
        local n = C_Container.GetContainerNumSlots(bag) or 0
        total = total + n
        if n > 0 then free = free + (C_Container.GetContainerNumFreeSlots(bag) or 0) end
    end
    return free, total
end
B.bags = {
    label = "Bags",
    -- BAG_UPDATE_DELAYED: once per burst of bag changes, not once per bag
    events = { "BAG_UPDATE_DELAYED" },
    text = function()
        local free, total = BagSpace()
        local col = (free <= 2 and BAD) or (free <= 6 and MID) or "|cffeeeff3"
        return col .. free .. "|r" .. DIM .. "/" .. total .. " bags|r"
    end,
    tooltip = function(tt) local f, t = BagSpace(); tt:AddLine("Bags", 1, 0.54, 0.24); tt:AddDoubleLine("Free slots", f .. " / " .. t, 0.8, 0.8, 0.8); tt:AddLine("Click: bags", 0.5, 0.52, 0.56) end,
    -- 0.3.1: Free Bags opened directly when it handles the bags (through the game's ToggleAllBags it could open and
    -- close in the same click: nothing showed)
    click = function()
        if FreeBagsAPI and FreeBagsAPI.Toggle and FreeBagsAPI.Toggle() then return end
        if ToggleAllBags then ToggleAllBags() end
    end,
}

-- ammo (slot 0) and soul shards
local SHARD = 6265
B.ammo = {
    label = "Ammo",
    events = { "UNIT_INVENTORY_CHANGED", "BAG_UPDATE_DELAYED" },
    text = function()
        local id = GetInventoryItemID and GetInventoryItemID("player", 0)
        if id then
            local n = GetInventoryItemCount("player", 0) or 0
            local col = (n < 200 and BAD) or (n < 600 and MID) or "|cffeeeff3"
            return col .. n .. "|r " .. DIM .. "ammo|r"
        end
        local _, class = UnitClass("player")
        if class == "WARLOCK" and C_Item and C_Item.GetItemCount then
            return C_Item.GetItemCount(SHARD) .. " " .. DIM .. "shards|r"
        end
        return nil
    end,
    tooltip = function(tt)
        local id = GetInventoryItemID and GetInventoryItemID("player", 0)
        tt:AddLine(id and "Ammunition" or "Soul shards", 1, 0.54, 0.24)
        if id and C_Item then tt:AddLine((C_Item.GetItemNameByID and C_Item.GetItemNameByID(id)) or "", 0.8, 0.8, 0.8) end
    end,
}

local function Watched()
    local f = rawget(_G, "GetWatchedFactionInfo")
    if f then
        local name, reaction, minV, maxV, curV = f()
        if name then return name, reaction, curV - minV, maxV - minV end
    elseif C_Reputation and C_Reputation.GetWatchedFactionData then
        local d = C_Reputation.GetWatchedFactionData()
        if d and d.name then
            return d.name, d.reaction, (d.currentStanding or 0) - (d.currentReactionThreshold or 0),
                (d.nextReactionThreshold or 1) - (d.currentReactionThreshold or 0)
        end
    end
end
local function MaxLevel() return (GetMaxLevelForPlayerExpansion and GetMaxLevelForPlayerExpansion()) or MAX_PLAYER_LEVEL or 60 end
B.xp = {
    label = "XP / Reputation",
    events = { "PLAYER_XP_UPDATE", "UPDATE_EXHAUSTION", "UPDATE_FACTION", "PLAYER_LEVEL_UP" },
    text = function()
        if UnitLevel("player") < MaxLevel() then
            local cur, max = UnitXP("player"), UnitXPMax("player")
            if Secret(cur) or Secret(max) then return nil end
            return ns.XPText(cur, max, GetXPExhaustion and GetXPExhaustion())
        end
        local name, _, cur, max = Watched()
        if name and max and max > 0 then return name .. " " .. DIM .. string.format("%.0f%%", cur / max * 100) .. "|r" end
    end,
    tooltip = function(tt)
        if UnitLevel("player") < MaxLevel() then
            local cur, max = UnitXP("player"), UnitXPMax("player")
            tt:AddLine("Experience", 1, 0.54, 0.24)
            tt:AddDoubleLine("Level " .. UnitLevel("player"), cur .. " / " .. max, 0.8, 0.8, 0.8)
            tt:AddDoubleLine("To level", max - cur, 0.8, 0.8, 0.8)
            local r = GetXPExhaustion and GetXPExhaustion()
            if r then tt:AddDoubleLine("Rested", r, 0.8, 0.8, 0.8) end
        end
        local name, reaction, cur, max = Watched()
        if name then
            tt:AddLine(" "); tt:AddLine(name, 0.44, 0.72, 1)
            tt:AddDoubleLine(_G["FACTION_STANDING_LABEL" .. (reaction or 4)] or "", cur .. " / " .. max, 0.8, 0.8, 0.8)
        end
    end,
}

local function GuildOnline()
    if not (IsInGuild and IsInGuild() and GetNumGuildMembers) then return nil end
    local _, online = GetNumGuildMembers()
    return online or 0
end
B.guild = {
    label = "Guild online",
    events = { "GUILD_ROSTER_UPDATE", "PLAYER_GUILD_UPDATE" },
    text = function() local n = GuildOnline(); return n and (n .. " " .. DIM .. "guild|r") or nil end,
    tooltip = function(tt)
        tt:AddLine((GetGuildInfo and GetGuildInfo("player")) or "Guild", 0.25, 1, 0.25)
        local shown = 0
        for i = 1, (GetNumGuildMembers() or 0) do
            local name, rank, _, level, _, zone, _, _, online, _, class = GetGuildRosterInfo(i)
            if online and shown < 30 and not Secret(name) then
                local c = class and RAID_CLASS_COLORS[class]
                tt:AddDoubleLine((c and Hex(c.r, c.g, c.b) or "") .. (name:match("^([^%-]+)") or name) .. "|r " .. DIM .. level .. "|r", zone or "", 1, 1, 1, 0.6, 0.62, 0.66)
                shown = shown + 1
            end
        end
        tt:AddLine(" "); tt:AddLine("Click: guild", 0.5, 0.52, 0.56)
    end,
    click = function()
        if FreeGuild_Toggle then FreeGuild_Toggle() elseif ToggleGuildFrame then pcall(ToggleGuildFrame) end
    end,
}

B.friends = {
    label = "Friends online",
    events = { "FRIENDLIST_UPDATE" },
    text = function()
        local n = C_FriendList and C_FriendList.GetNumOnlineFriends and C_FriendList.GetNumOnlineFriends() or 0
        return n .. " " .. DIM .. "friends|r"
    end,
    tooltip = function(tt)
        tt:AddLine("Friends", 1, 0.54, 0.24)
        if C_FriendList then
            for i = 1, (C_FriendList.GetNumFriends() or 0) do
                local okF, f = pcall(C_FriendList.GetFriendInfoByIndex, i); if not okF then f = nil end
                if f and f.connected and not Secret(f.name) then tt:AddDoubleLine(f.name .. " " .. DIM .. (f.level or "") .. "|r", f.area or "", 1, 1, 1, 0.6, 0.62, 0.66) end
            end
        end
        tt:AddLine(" "); tt:AddLine("Click: friends", 0.5, 0.52, 0.56)
    end,
    secureClick = { "FriendsMicroButton", "SocialsMicroButton", "QuickJoinToastButton" },
    click = function() if ToggleFriendsFrame then pcall(ToggleFriendsFrame, 1) end end,   -- only when none of them exists
}

local function PlayerXY()
    if not (C_Map and C_Map.GetBestMapForUnit) then return nil end
    local map = C_Map.GetBestMapForUnit("player")
    local pos = map and C_Map.GetPlayerMapPosition(map, "player")
    if not pos then return nil end
    return pos:GetXY()
end
B.location = {
    label = "Location",
    events = { "ZONE_CHANGED", "ZONE_CHANGED_INDOORS", "ZONE_CHANGED_NEW_AREA" },
    interval = 0.5,
    text = function()
        local zone = GetMinimapZoneText and GetMinimapZoneText() or ""
        if not ns.P().coords then return zone end
        local c = ns.Coords(PlayerXY())
        return zone .. (c and ("  " .. DIM .. c .. "|r") or "")
    end,
    tooltip = function(tt)
        tt:AddLine(GetZoneText and GetZoneText() or "", 1, 0.54, 0.24)
        local sub = GetSubZoneText and GetSubZoneText()
        if sub and sub ~= "" then tt:AddLine(sub, 0.8, 0.8, 0.8) end
        tt:AddLine(" "); tt:AddLine("Click: map", 0.5, 0.52, 0.56)
    end,
    click = function() if ToggleWorldMap then pcall(ToggleWorldMap) end end,
}

B.fps = {
    label = "FPS",
    text = function() local f = math.floor(GetFramerate() + 0.5); return ((f < 25 and BAD) or (f < 45 and MID) or "|cffeeeff3") .. f .. "|r " .. DIM .. "fps|r" end,
}
B.latency = {
    label = "Latency",
    text = function()
        local _, _, home, world = GetNetStats()
        local ms = math.max(home or 0, world or 0)
        return ((ms > 300 and BAD) or (ms > 150 and MID) or "|cffeeeff3") .. ms .. "|r " .. DIM .. "ms|r"
    end,
    tooltip = function(tt)
        local _, _, home, world = GetNetStats()
        tt:AddLine("Latency", 1, 0.54, 0.24)
        tt:AddDoubleLine("Home", (home or 0) .. " ms", 0.8, 0.8, 0.8); tt:AddDoubleLine("World", (world or 0) .. " ms", 0.8, 0.8, 0.8)
    end,
}
B.clock = {
    label = "Clock",
    text = function() return date(ns.P().clock24 and "%H:%M" or "%I:%M %p") end,
    tooltip = function(tt)
        tt:AddLine("Time", 1, 0.54, 0.24)
        tt:AddDoubleLine("Local", date("%H:%M"), 0.8, 0.8, 0.8)
        if GetGameTime then local h, m = GetGameTime(); tt:AddDoubleLine("Realm", string.format("%02d:%02d", h, m), 0.8, 0.8, 0.8) end
        tt:AddLine(" "); tt:AddLine("Click: stopwatch and alarm", 0.5, 0.52, 0.56)
    end,
    click = function() if ToggleTimeManager then pcall(ToggleTimeManager) elseif TimeManager_Toggle then pcall(TimeManager_Toggle) end end,
}

-- a LibDataBroker plugin as a block
function ns.LDBBlock(name)
    local LDB = LibStub("LibDataBroker-1.1", true)
    local obj = LDB and LDB:GetDataObjectByName(name)
    if not obj then return nil end
    return {
        label = name, ldb = true,
        text = function()
            local t = obj.text or (obj.value and (tostring(obj.value) .. (obj.suffix or ""))) or obj.label or name
            if obj.icon then t = "|T" .. obj.icon .. ":14:14:0:0:64:64:4:60:4:60|t " .. t end
            return t
        end,
        tooltip = obj.OnTooltipShow and function(tt) obj.OnTooltipShow(tt) end or nil,
        onEnter = obj.OnEnter, onLeave = obj.OnLeave,
        click = obj.OnClick and function(button, frame) obj.OnClick(frame, button) end or nil,
    }
end

-- session and per-character gold (account-wide record for the tooltip)
ns.Module("blocks", function()
    session.start, session.money = time(), GetMoney()
    local db = ns.GetDB()
    db.account.gold = db.account.gold or {}
    -- 05/12: kept under the full name ("Decard Exe"): the first name alone mixed two characters' gold
    local LFP = LibStub and LibStub("LibFreeProfiles-1.0", true)
    local first = UnitName("player") or "?"
    local me = (LFP and LFP.FullName and LFP.FullName()) or first
    if me ~= first then db.account.gold[first] = nil end
    local function Save() db.account.gold[me] = GetMoney() end
    Save()
    ns.On("PLAYER_MONEY", Save)
end)
