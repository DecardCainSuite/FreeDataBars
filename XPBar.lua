-- Free Data Bars - a thin XP bar (0.3): experience with the rested part; at the maximum level, the watched
-- reputation. It replaces the game's own XP bar (hidden by Natives.lua). Placed in its profile (xpPos), and by the
-- Free UI layout (key DB:xp). Hover: numbers in a tooltip.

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
    bar.rested:SetMinMaxValues(0, max); bar.rested:SetValue(math.min(max, val + (rested or 0)))
    bar.rested:SetShown(mode == "xp" and (rested or 0) > 0)
    if mode == "xp" then
        bar.fill:SetStatusBarColor(0.58, 0.40, 0.92)
        bar.text:SetText(string.format("%d%%", math.floor(val / max * 100)))
    else
        local c = FACTION_BAR_COLORS and FACTION_BAR_COLORS[standing or 4] or { r = 0.3, g = 0.75, b = 0.35 }
        bar.fill:SetStatusBarColor(c.r, c.g, c.b)
        bar.text:SetText(rep.name .. "  " .. string.format("%d%%", math.floor(val / max * 100)))
    end
    bar.mode, bar.val, bar.max, bar.restedV = mode, val, max, rested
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
    bar.rested:SetStatusBarTexture(WHITE); bar.rested:SetStatusBarColor(0.25, 0.45, 0.95, 0.45)
    bar.fill = CreateFrame("StatusBar", nil, bar); bar.fill:SetAllPoints(bar.rested)
    bar.fill:SetStatusBarTexture(WHITE); bar.fill:SetFrameLevel(bar.rested:GetFrameLevel() + 1)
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
            if (self.restedV or 0) > 0 then GameTooltip:AddDoubleLine("Rested", tostring(self.restedV), 0.45, 0.6, 1) end
        else
            GameTooltip:AddLine("Reputation", 1, 0.54, 0.24)
            GameTooltip:AddDoubleLine("Current", string.format("%d / %d", self.val, self.max), 0.8, 0.8, 0.8)
        end
        GameTooltip:Show()
    end)
    bar:SetScript("OnLeave", function() GameTooltip:Hide() end)
    Place(); Update()
    for _, e in ipairs({ "PLAYER_XP_UPDATE", "PLAYER_LEVEL_UP", "UPDATE_EXHAUSTION", "UPDATE_FACTION", "PLAYER_ENTERING_WORLD" }) do
        ns.On(e, Update)
    end
    ns.OnSetting(function() Place(); Update() end)
end)

-- Free UI layout: the data bar (DB:dt) and the XP bar (DB:xp) in their places, profile "Free UI"
local LFL = LibStub("LibFreeLayout-1.0", true)
if LFL and LFL.RegisterApplier then
    LFL:RegisterApplier(ADDON, function(layout)
        local dt, xp = layout["DB:dt"], layout["DB:xp"]
        if not (dt or xp) then return end
        if ns.profiles then ns.profiles:Set("Free UI", ns.profiles:Current()) end
        local p = P()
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
