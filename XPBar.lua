-- Free Data Bars - a thin XP bar (0.3): experience with the rested part; at the maximum level, the watched
-- reputation. It replaces the game's own XP bar (hidden by Natives.lua). Placed in its profile (xpPos), and by the
-- Free UI layout (key DB:xp). Hover: numbers in a tooltip.
-- 0.3.1: what the text says is a preset (percent, values, to level, rested, XP per hour, time to level, all of it)
-- or the player's own template with {tokens}; the colour can follow the rested state or the progress.
-- 0.5: segments. After the XP already earned, the bar shows how far the rested XP reaches and what the finished quests
-- of the log will give once handed in, each in its own colour.

local ADDON, ns = ...
local UI = LibStub("LibFreeUI-1.0")
local LFM = LibStub("LibFreeMedia-1.0", true)
local C = UI.C
local WHITE = "Interface\\Buttons\\WHITE8x8"

local bar

local function P() return ns.P() end
local function Readable(v) return v ~= nil and not ns.IsSecret(v) end
local function MaxLevel() return (GetMaxLevelForPlayerExpansion and GetMaxLevelForPlayerExpansion()) or MAX_PLAYER_LEVEL or 60 end

-- the watched faction: name, standing (1-8), value from the bottom of the standing, size of the standing
local function Watched()
    if C_Reputation and C_Reputation.GetWatchedFactionData then
        local ok, d = pcall(C_Reputation.GetWatchedFactionData)
        if ok and d and d.name then
            local lo, hi, cur = d.currentReactionThreshold or 0, d.nextReactionThreshold or 1, d.currentStanding or 0
            return d.name, d.reaction, cur - lo, math.max(1, hi - lo)
        end
    end
    if GetWatchedFactionInfo then
        local name, standing, lo, hi, cur = GetWatchedFactionInfo()
        if name then return name, standing, (cur or 0) - (lo or 0), math.max(1, (hi or 1) - (lo or 0)) end
    end
end

-- pure: what the bar shows. level, max, xp, xpMax, rested, rep = { name, standing, value, size } or nil
-- returns mode ("xp" | "rep" | nil), value, max, rested
function ns.XPState(level, maxLevel, xp, xpMax, rested, rep)
    if level and maxLevel and level < maxLevel and xpMax and xpMax > 0 then return "xp", xp or 0, xpMax, rested or 0 end
    if rep then return "rep", rep.value, rep.size, 0 end
    return nil
end

-- ------------------------------------------------------------ 0.3.1: text presets, XP per hour, colours
-- pure: 12345 -> "12.3k", 1234567 -> "1.23M"
function ns.ShortNum(v)
    v = tonumber(v) or 0
    if v >= 1e6 then return (string.format("%.2fM", v / 1e6):gsub("%.?0+M$", "M")) end
    if v >= 1e4 then return string.format("%.1fk", v / 1e3) end
    return tostring(math.floor(v + 0.5))
end
-- pure: seconds -> "1h 05m", "12m", "45s"; nil -> "?"
function ns.Duration(sec)
    if not sec or sec ~= sec or sec == math.huge or sec < 0 then return "?" end
    sec = math.floor(sec + 0.5)
    if sec >= 3600 then return string.format("%dh %02dm", math.floor(sec / 3600), math.floor(sec % 3600 / 60)) end
    if sec >= 60 then return string.format("%dm", math.floor(sec / 60)) end
    return sec .. "s"
end

ns.XP_PRESETS = {
    { key = "PCT",     label = "Percent",                         text = "{pct}" },
    { key = "VALUES",  label = "Values (12.3k / 40k · 31%)",       text = "{cur} / {max} · {pct}" },
    { key = "LEFT",    label = "To the next level",                text = "{pct} · {left} to level {next}" },
    { key = "RESTED",  label = "Rested",                           text = "{pct} · rested {restedPct}" },
    { key = "QUESTS",  label = "Quests to hand in and rested",    text = "{pct} · quests {questsPct} · rested {restedPct}" },
    { key = "RATE",    label = "XP per hour and time to level",    text = "{pct} · {rate}/h · level in {ttl}" },
    { key = "FULL",    label = "Everything",                       text = "{cur} / {max} · {pct} · {left} left · rested {restedPct} · {rate}/h · {ttl}" },
    { key = "CUSTOM",  label = "My own text (below)",              text = nil },
}
-- pure: where the segments behind the fill end, and whether the quest one goes in front (the shorter one does)
function ns.XPSegments(val, max, rested, quest)
    rested, quest = rested or 0, quest or 0
    return math.min(max, val + rested), math.min(max, val + quest), quest <= rested
end

function ns.XPPresetText(key, custom)
    for _, pr in ipairs(ns.XP_PRESETS) do if pr.key == key then return pr.text or custom or "{pct}" end end
    return "{pct}"
end

-- pure: fills a template. d = { cur, max, rested, quests, level, rate (xp per hour or nil) }
function ns.XPFormat(template, d)
    local cur, max = d.cur or 0, math.max(1, d.max or 1)
    local left = math.max(0, max - cur)
    local rate = d.rate
    local t = {
        pct = string.format("%.1f%%", cur / max * 100),
        cur = ns.ShortNum(cur), max = ns.ShortNum(max), left = ns.ShortNum(left),
        rested = ns.ShortNum(d.rested or 0),
        restedPct = string.format("%d%%", math.floor((d.rested or 0) / max * 100 + 0.5)),
        quests = ns.ShortNum(d.quests or 0),
        questsPct = string.format("%d%%", math.floor((d.quests or 0) / max * 100 + 0.5)),
        level = tostring(d.level or "?"), next = tostring((d.level or 0) + 1),
        rate = (rate and rate > 0) and ns.ShortNum(rate) or "-",
        ttl = (rate and rate > 0) and ns.Duration(left / rate * 3600) or "?",
    }
    return ((template or "{pct}"):gsub("{(%w+)}", function(k) return t[k] or ("{" .. k .. "}") end))
end

-- the segments' colours: { r, g, b, a }
local QUEST = { 0.24, 0.68, 0.30, 1 }
local RESTED_SEG = { 0.46, 0.24, 0.66, 1 }       -- SEGMENTS: purple, next to the blue fill
local RESTED_DIM = { 0.25, 0.45, 0.95, 0.45 }    -- the other colours: a dim blue

-- pure: the bar's colour. how = SEGMENTS | FIXED | RESTED | PROGRESS
function ns.XPColour(how, frac, rested)
    if how == "SEGMENTS" then return 0.25, 0.55, 1 end
    if how == "RESTED" and (rested or 0) > 0 then return 0.25, 0.55, 1 end
    if how == "PROGRESS" then
        frac = math.max(0, math.min(1, frac or 0))
        if frac < 0.5 then return 0.9, 0.25 + frac * 1.1, 0.2 end         -- red -> yellow
        return 0.9 - (frac - 0.5) * 1.2, 0.8, 0.2 + (frac - 0.5) * 0.3     -- yellow -> green
    end
    return 0.58, 0.40, 0.92
end

-- XP gained this session (level-ups included) -> XP per hour
local rate = { start = nil, gained = 0, lastXP = nil, lastMax = nil, lastLevel = nil }
-- pure: XP gained between two readings (a level-up in between: the rest of the old level + the new XP)
function ns.XPGain(oldXP, oldMax, oldLevel, newXP, newLevel)
    if not oldXP or not newXP then return 0 end
    if newLevel and oldLevel and newLevel > oldLevel then return math.max(0, (oldMax or 0) - oldXP) + newXP end
    return math.max(0, newXP - oldXP)
end
local function Track(xp, xpMax, level)
    if not xp then return end
    if rate.lastXP then
        local g = ns.XPGain(rate.lastXP, rate.lastMax, rate.lastLevel, xp, level)
        if g > 0 then rate.start = rate.start or rate.firstSeen; rate.gained = rate.gained + g end
    else rate.firstSeen = GetTime() end
    rate.lastXP, rate.lastMax, rate.lastLevel = xp, xpMax, level
end
local function PerHour()
    if not rate.start or rate.gained <= 0 then return nil end
    local el = GetTime() - rate.start
    if el < 60 then return nil end                     -- not enough to say
    return rate.gained / el * 3600
end
ns.XPPerHour = PerHour
function ns.ResetXPRate() rate.start, rate.gained = nil, 0; rate.firstSeen = GetTime() end

-- XP the finished quests of the log give once handed in, and how many they are. The game may lack the reward function
-- or not know a reward yet: that quest counts for nothing until the next quest log update.
local quests = { xp = 0, n = 0 }
function ns.ScanQuestXP()
    local QL, reward = C_QuestLog, GetQuestLogRewardXP
    local xp, n = 0, 0
    if reward and QL and QL.GetNumQuestLogEntries and QL.GetInfo and QL.IsComplete then
        for i = 1, QL.GetNumQuestLogEntries() or 0 do
            local info = QL.GetInfo(i)
            local id = info and not info.isHeader and not info.isHidden and info.questID
            if id and Readable(id) and id > 0 then
                local done = QL.IsComplete(id)
                if Readable(done) and not done and QL.ReadyForTurnIn then done = QL.ReadyForTurnIn(id) end
                if Readable(done) and done then
                    local v = reward(id)
                    if Readable(v) and type(v) == "number" and v > 0 then xp, n = xp + v, n + 1 end
                end
            end
        end
    end
    quests.xp, quests.n = xp, n
    return xp, n
end

local function Update()
    if not bar then return end
    local p = P()
    if p.xpBar == false then bar:Hide() return end
    local rep
    local name, standing, v, size = Watched()
    if name then rep = { name = name, standing = standing, value = v, size = size } end
    local xp, xpMax = UnitXP("player"), UnitXPMax("player")
    if not Readable(xp) or not Readable(xpMax) then xp, xpMax = nil, nil end
    local mode, val, max, rested = ns.XPState(UnitLevel("player"), MaxLevel(), xp, xpMax, GetXPExhaustion and GetXPExhaustion(), rep)
    if not mode then bar:Hide() return end
    bar:Show()
    bar.fill:SetMinMaxValues(0, max); bar.fill:SetValue(val)
    local how = p.xpColour or "SEGMENTS"
    local quest = (mode == "xp" and p.xpQuests ~= false) and quests.xp or 0
    local restedEnd, questEnd, questFront = ns.XPSegments(val, max, rested, quest)
    bar.rested:SetMinMaxValues(0, max); bar.rested:SetValue(restedEnd)
    bar.rested:SetShown(mode == "xp" and (rested or 0) > 0)
    bar.rested:SetStatusBarColor(unpack(how == "SEGMENTS" and RESTED_SEG or RESTED_DIM))
    bar.quest:SetMinMaxValues(0, max); bar.quest:SetValue(questEnd)
    bar.quest:SetShown(quest > 0)
    local base = bar:GetFrameLevel()
    bar.rested:SetFrameLevel(base + (questFront and 1 or 2)); bar.quest:SetFrameLevel(base + (questFront and 2 or 1))
    if mode == "xp" then
        Track(val, max, UnitLevel("player"))
        bar.fill:SetStatusBarColor(ns.XPColour(how, val / max, rested))
        -- bar.text:SetText(string.format("%d%%", math.floor(val / max * 100)))   -- 0.3.0
        bar.text:SetText(ns.XPFormat(ns.XPPresetText(p.xpText or "PCT", p.xpCustom),
            { cur = val, max = max, rested = rested, quests = quest, level = UnitLevel("player"), rate = PerHour() }))
    else
        local c = FACTION_BAR_COLORS and FACTION_BAR_COLORS[standing or 4] or { r = 0.3, g = 0.75, b = 0.35 }
        bar.fill:SetStatusBarColor(c.r, c.g, c.b)
        bar.text:SetText(rep.name .. "  " .. string.format("%d%%", math.floor(val / max * 100)))
    end
    bar.mode, bar.val, bar.max, bar.restedV, bar.questV, bar.how = mode, val, max, rested, quest, how
end
ns.UpdateXPBar = Update

local function Place()
    local p = P()
    local pos = p.xpPos or { point = "TOP", x = 0, y = -4 }
    bar:ClearAllPoints()
    bar:SetPoint(pos.point or "TOP", UIParent, pos.point or "TOP", pos.x or 0, pos.y or 0)
    bar:SetSize(tonumber(p.xpWidth) or 580, tonumber(p.xpHeight) or 16)
    if LFM then LFM:SetFont(bar.text, "ARIALN", math.max(9, math.min(13, (tonumber(p.xpHeight) or 16) - 3)), "OUTLINE") end
end

ns.Module("xpbar", function()
    bar = CreateFrame("Frame", "FreeDataBarsXP", UIParent)
    bar:SetFrameStrata("LOW")
    local bg = bar:CreateTexture(nil, "BACKGROUND"); bg:SetAllPoints(); bg:SetColorTexture(C.bg[1], C.bg[2], C.bg[3], 0.85)
    local edges = {}
    for i = 1, 4 do edges[i] = bar:CreateTexture(nil, "OVERLAY", nil, 2); edges[i]:SetColorTexture(0, 0, 0, 1) end
    edges[1]:SetPoint("TOPLEFT"); edges[1]:SetPoint("TOPRIGHT"); edges[1]:SetHeight(1)
    edges[2]:SetPoint("BOTTOMLEFT"); edges[2]:SetPoint("BOTTOMRIGHT"); edges[2]:SetHeight(1)
    edges[3]:SetPoint("TOPLEFT"); edges[3]:SetPoint("BOTTOMLEFT"); edges[3]:SetWidth(1)
    edges[4]:SetPoint("TOPRIGHT"); edges[4]:SetPoint("BOTTOMRIGHT"); edges[4]:SetWidth(1)
    bar.rested = CreateFrame("StatusBar", nil, bar); bar.rested:SetPoint("TOPLEFT", 1, -1); bar.rested:SetPoint("BOTTOMRIGHT", -1, 1)
    bar.rested:SetStatusBarTexture(WHITE)
    bar.quest = CreateFrame("StatusBar", nil, bar); bar.quest:SetAllPoints(bar.rested)
    bar.quest:SetStatusBarTexture(WHITE); bar.quest:SetStatusBarColor(unpack(QUEST)); bar.quest:Hide()
    bar.fill = CreateFrame("StatusBar", nil, bar); bar.fill:SetAllPoints(bar.rested)
    bar.fill:SetStatusBarTexture(WHITE); bar.fill:SetFrameLevel(bar:GetFrameLevel() + 3)
    local tf = CreateFrame("Frame", nil, bar); tf:SetAllPoints(); tf:SetFrameLevel(bar.fill:GetFrameLevel() + 1)
    bar.text = tf:CreateFontString(nil, "OVERLAY"); UI.SetFont(bar.text, 11, "OUTLINE"); bar.text:SetPoint("CENTER")
    bar:EnableMouse(true)
    bar:SetScript("OnEnter", function(self)
        if not self.mode then return end
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        if self.mode == "xp" then
            GameTooltip:AddLine("Experience", 1, 0.54, 0.24)
            GameTooltip:AddDoubleLine("Current", string.format("%d / %d (%d%%)", self.val, self.max, math.floor(self.val / self.max * 100)), 0.8, 0.8, 0.8)
            GameTooltip:AddDoubleLine("To level", tostring(self.max - self.val), 0.8, 0.8, 0.8)
            if (self.questV or 0) > 0 then
                GameTooltip:AddDoubleLine(quests.n == 1 and "1 quest to hand in" or (quests.n .. " quests to hand in"),
                    string.format("%d (%d%% of a level)", self.questV, math.floor(self.questV / self.max * 100 + 0.5)), 0.4, 0.85, 0.45)
            end
            if (self.restedV or 0) > 0 then
                local r, g, b = 0.45, 0.6, 1
                if self.how == "SEGMENTS" then r, g, b = 0.74, 0.52, 0.95 end
                GameTooltip:AddDoubleLine("Rested", string.format("%d (%d%% of a level)", self.restedV, math.floor(self.restedV / self.max * 100 + 0.5)), r, g, b)
            end
            local r = PerHour()
            GameTooltip:AddDoubleLine("This session", ns.ShortNum(rate.gained) .. " XP", 0.8, 0.8, 0.8)
            GameTooltip:AddDoubleLine("Per hour", r and ns.ShortNum(r) or "after a minute of play", 0.8, 0.8, 0.8)
            if r then GameTooltip:AddDoubleLine("Next level in", ns.Duration((self.max - self.val) / r * 3600), 0.8, 0.8, 0.8) end
            GameTooltip:AddLine(" "); GameTooltip:AddLine("Right-click: start the per-hour count again", 0.5, 0.52, 0.56)
        else
            GameTooltip:AddLine("Reputation", 1, 0.54, 0.24)
            GameTooltip:AddDoubleLine("Current", string.format("%d / %d", self.val, self.max), 0.8, 0.8, 0.8)
        end
        GameTooltip:Show()
    end)
    bar:SetScript("OnLeave", function() GameTooltip:Hide() end)
    bar:SetScript("OnMouseUp", function(_, button) if button == "RightButton" then ns.ResetXPRate(); Update(); ns.Print("XP per hour: counting again.") end end)
    -- the per-hour figure and the time to level move with time, not only with XP
    if C_Timer and C_Timer.NewTicker then C_Timer.NewTicker(5, function() if bar:IsShown() and bar.mode == "xp" then Update() end end) end
    -- finished quests: the quest log speaks in bursts, one scan answers a whole burst (a level up can change the rewards)
    local waiting
    local function ScanSoon()
        if waiting then return end
        waiting = true
        C_Timer.After(0.3, function() waiting = nil; ns.Safe("quest xp", ns.ScanQuestXP); Update() end)
    end
    for _, e in ipairs({ "QUEST_LOG_UPDATE", "QUEST_TURNED_IN", "PLAYER_LEVEL_UP", "PLAYER_ENTERING_WORLD" }) do ns.On(e, ScanSoon) end
    Place(); Update()
    for _, e in ipairs({ "PLAYER_XP_UPDATE", "PLAYER_LEVEL_UP", "UPDATE_EXHAUSTION", "UPDATE_FACTION", "PLAYER_ENTERING_WORLD" }) do
        -- on a level up the game can still hold the old XP values for this frame: read them on the next one
        if e == "PLAYER_LEVEL_UP" then ns.On(e, function() C_Timer.After(0, Update) end) else ns.On(e, Update) end
    end
    ns.OnSetting(function() Place(); Update() end)
end)

-- Free UI layout: the data bar (DB:dt) and the XP bar (DB:xp) in their places, profile "Free UI"
local LFL = LibStub("LibFreeLayout-1.0", true)
if LFL and LFL.RegisterApplier then
    LFL:RegisterApplier(ADDON, function(layout)
        local dt, xp = layout["DB:dt"], layout["DB:xp"]
        if not (dt or xp) then return end
        local new = ns.profiles and not ns.profiles.store.profiles["Free UI"]
        if ns.profiles then ns.profiles:Set("Free UI", ns.profiles:Current()) end
        local p = P()
        -- 0.6.0: a new profile starts with the Free Hub button in the bar; a later run keeps the player's choice
        if new then p.ldb = p.ldb or {}; p.ldb.FreeHub = true end
        if dt then
            p.place = "FREE"
            p.pos = { x = math.floor(dt.rect[1] + 0.5), y = math.floor(dt.rect[2] + 0.5) }
            p.width, p.height = dt.w, dt.h
            -- what fits in the bar's width under the action bars
            local keep = { "menu", "durability", "bags", "gold", "fps", "latency", "clock" }
            local order, on = {}, {}
            for _, k in ipairs(keep) do order[#order + 1] = k; on[k] = true end
            for _, k in ipairs(p.order or {}) do if not on[k] then order[#order + 1] = k end end
            p.order = order
            for k in pairs(p.blocks) do p.blocks[k] = on[k] or false end
        end
        if xp then
            p.xpBar = true
            p.xpPos = { point = xp.point, x = xp.x, y = xp.y }
            p.xpWidth, p.xpHeight = xp.w, xp.h
        end
        p.hideXPBar, p.hideMicro, p.hideBagsBar = true, true, true
        ns.Changed()
    end)
end
