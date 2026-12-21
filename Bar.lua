-- Free Data Bars - the bar: blocks side by side, each as wide as its text, centred in equal shares of the bar.
-- Placed at the bottom or top edge of the screen (full width or a set width), or anywhere (/fdb unlock, then drag).
-- One shared timer refreshes every block each second (the location block twice a second); the game's events refresh
-- the blocks they concern on the next frame. Our own frames only; nothing of the game's is moved or hidden.
-- 0.3.1: also on the left or right edge of the screen (a column of icons with their short value), the horizontal
-- bar can show text, icon + text or icon + short value, and each block's click is the player's choice (Actions.lua).

local ADDON, ns = ...
local UI = LibStub("LibFreeUI-1.0")
local C = UI.C

local bar, buttons = nil, {}
local list = {}          -- visible block definitions, in order
local dirty = false
local unlocked = false

-- pure: shares of the bar width for n blocks -> x offsets of each block's centre
function ns.Centres(width, n)
    local out = {}
    if n <= 0 then return out end
    local share = width / n
    for i = 1, n do out[i] = math.floor((i - 0.5) * share + 0.5) end
    return out
end

local function Vertical() local pl = ns.P().place; return pl == "LEFT" or pl == "RIGHT" end
ns.Vertical = Vertical

local function Defs()
    if ns.DecorateBlocks then ns.DecorateBlocks() end
    local P = ns.P()
    local defs = {}
    for _, key in ipairs(P.order or {}) do
        if P.blocks[key] and ns.BLOCKS[key] then defs[#defs + 1] = ns.BLOCKS[key] end
    end
    for name, on in pairs(P.ldb or {}) do
        if on then local b = ns.LDBBlock(name); if b then defs[#defs + 1] = b end end
    end
    return defs
end

local function Button(i)
    local b = buttons[i]
    if b then return b end
    b = CreateFrame("Button", nil, bar)
    b:SetHeight(bar:GetHeight())
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b.hl = b:CreateTexture(nil, "BACKGROUND"); b.hl:SetAllPoints(); b.hl:SetColorTexture(1, 1, 1, 0.06); b.hl:Hide()
    b.text = b:CreateFontString(nil, "OVERLAY"); b.text:SetPoint("CENTER")
    b.icon = b:CreateTexture(nil, "ARTWORK"); b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92); b.icon:Hide()
    b:SetScript("OnEnter", function(self)
        self.hl:Show()
        local d = self.def
        if not d then return end
        if d.onEnter then pcall(d.onEnter, self) return end
        if d.tooltip then
            local pl = ns.P().place
            GameTooltip:SetOwner(self, (pl == "TOP" and "ANCHOR_BOTTOM") or (pl == "LEFT" and "ANCHOR_RIGHT") or (pl == "RIGHT" and "ANCHOR_LEFT") or "ANCHOR_TOP")
            ns.Safe("tooltip " .. (d.label or "?"), d.tooltip, GameTooltip)
            local a = ns.ActionOf and ns.ActionOf(d)
            if a then GameTooltip:AddLine("Your click: " .. a.label, 1, 0.54, 0.24) end
            GameTooltip:Show()
        elseif d.label then
            local pl = ns.P().place
            GameTooltip:SetOwner(self, (pl == "TOP" and "ANCHOR_BOTTOM") or (pl == "LEFT" and "ANCHOR_RIGHT") or (pl == "RIGHT" and "ANCHOR_LEFT") or "ANCHOR_TOP")
            GameTooltip:AddLine(d.label, 1, 0.54, 0.24)
            local ok, t = pcall(d.text); if ok and t then GameTooltip:AddLine(t, 0.8, 0.8, 0.8) end
            local a = ns.ActionOf and ns.ActionOf(d)
            if a then GameTooltip:AddLine("Your click: " .. a.label, 1, 0.54, 0.24) end
            GameTooltip:Show()
        end
    end)
    b:SetScript("OnLeave", function(self)
        self.hl:Hide()
        if self.def and self.def.onLeave then pcall(self.def.onLeave, self) else GameTooltip:Hide() end
    end)
    b:SetScript("OnClick", function(self, button)
        if unlocked then return end
        -- if self.def and self.def.click then ns.Safe("click " .. (self.def.label or "?"), self.def.click, button, self) end   -- 0.3.0
        if self.def then ns.Safe("click " .. (self.def.label or "?"), ns.RunClick, self.def, button, self) end
    end)
    -- A block that opens one of the game's windows (character...) clicks the game's own micro button through a
    -- secure macro: opened from addon code, the window's code ran tainted and failed on secret values (03/12).
    local sec = CreateFrame("Button", nil, b, "SecureActionButtonTemplate")
    sec:SetAllPoints(b)
    -- sec:RegisterForClicks("AnyUp", "AnyDown")   -- (before 06/12: could act on press and release, toggling twice)
    -- 06/12: release only, and the secure click told so (otherwise it follows "cast on key down")
    sec:RegisterForClicks("AnyUp")
    sec:SetAttribute("useOnKeyDown", false)
    sec:SetAttribute("type", "macro")
    sec:SetScript("OnEnter", function() local f = b:GetScript("OnEnter"); if f then f(b) end end)
    sec:SetScript("OnLeave", function() local f = b:GetScript("OnLeave"); if f then f(b) end end)
    sec:Hide()
    b.sec = sec
    buttons[i] = b
    return b
end

-- the game's button a block clicks, if this client has one of them
local function SecureTarget(d)
    if not (d and d.secureClick) then return nil end
    for _, name in ipairs(d.secureClick) do
        local f = _G[name]
        if type(f) == "table" and f.Click then return name end
    end
end
local secPending = false
local function SetSecure(b, d)
    if InCombatLockdown() then secPending = true; return end
    -- local target = not unlocked and SecureTarget(d) or nil   -- 0.3.0: the block's own game button only
    local target = not unlocked and ns.SecureMacro(d) or nil   -- 0.3.1: or the one the player chose, or /reload
    if b.secTarget == target then return end
    b.secTarget = target
    if target then
        b.sec:SetAttribute("macrotext", target)
        b.sec:Show()
    else
        b.sec:Hide()
    end
end
ns.SecurePending = function() return secPending end

local layoutPending = false
local function Refresh()
    if not bar then return end
    local P = ns.P()
    local shown = {}
    for _, d in ipairs(list) do
        local ok, t = pcall(d.text)
        if ok and t and t ~= "" then shown[#shown + 1] = { def = d, text = t } end
    end
    -- During a fight the blocks (parents of secure buttons) cannot be moved, sized, shown or hidden: only their
    -- texts change, and the layout is redone after the fight. ("Interface action failed because of an AddOn", 03/12)
    if InCombatLockdown() then
        local same = true
        for i, s in ipairs(shown) do if not buttons[i] or buttons[i].def ~= s.def or not buttons[i]:IsShown() then same = false end end
        for i = #shown + 1, #buttons do if buttons[i]:IsShown() then same = false end end
        if same then
            local m = Vertical() and "SIDE" or (P.display or "TEXT")
            for i, s in ipairs(shown) do
                if m == "SIDE" or m == "ICON" then
                    local ok, t = pcall(s.def.short or function() return "" end)
                    buttons[i].text:SetText(ok and t or "")
                else buttons[i].text:SetText(s.text) end
            end
        end
        layoutPending = true
        return
    end
    layoutPending = false
    local w = bar:GetWidth()
    local vertical = Vertical()
    local mode = vertical and "SIDE" or (P.display or "TEXT")
    local xs = ns.Centres(w, #shown)
    local cell = tonumber(P.sideCell) or 44
    local h = bar:GetHeight()
    for i, s in ipairs(shown) do
        local b = Button(i)
        b.def = s.def
        b.text:ClearAllPoints(); b.icon:ClearAllPoints()
        local short = (mode == "SIDE" or mode == "ICON") and (s.def.short and select(2, pcall(s.def.short)) or "") or nil
        if type(short) ~= "string" then short = "" end
        if mode == "SIDE" then
            UI.SetFont(b.text, math.max(8, (tonumber(P.fontSize) or 12) - 2))
            b.text:SetText(short)
            local isz = math.max(14, math.min(w - 10, cell - (short ~= "" and 18 or 8)))
            b.icon:SetTexture(s.def.icon); b.icon:SetSize(isz, isz); b.icon:Show()
            b.icon:SetPoint("TOP", b, "TOP", 0, short ~= "" and -3 or -(cell - isz) / 2)
            b.text:SetPoint("BOTTOM", b, "BOTTOM", 0, 3)
            b:SetSize(w, cell)
            b:ClearAllPoints(); b:SetPoint("CENTER", bar, "CENTER", 0, (#shown * cell) / 2 - (i - 0.5) * cell)
        else
            UI.SetFont(b.text, tonumber(P.fontSize) or 12)
            local isz = h - 6
            local withIcon = mode ~= "TEXT"
            b.icon:SetShown(withIcon)
            if withIcon then b.icon:SetTexture(s.def.icon); b.icon:SetSize(isz, isz) end
            b.text:SetText(mode == "ICON" and short or s.text)
            local textW = (b.text:GetText() or "") ~= "" and b.text:GetStringWidth() or 0
            local tw = (withIcon and (isz + (textW > 0 and 4 or 0)) or 0) + textW + 16
            tw = math.min(tw, w / math.max(1, #shown))
            if withIcon then
                b.icon:SetPoint("LEFT", b, "CENTER", -(tw - 16) / 2, 0)
                b.text:SetPoint("LEFT", b.icon, "RIGHT", 4, 0)
            else b.text:SetPoint("CENTER") end
            b:SetSize(tw, h)
            b:ClearAllPoints(); b:SetPoint("CENTER", bar, "LEFT", xs[i], 0)
        end
        b:Show()
        SetSecure(b, s.def)
    end
    for i = #shown + 1, #buttons do buttons[i]:Hide(); buttons[i].def = nil; SetSecure(buttons[i], nil) end
    if not InCombatLockdown() then secPending = false end
end
ns.RefreshBar = Refresh

local placePending = false
local function Place()
    -- the bar holds secure buttons (Bar.lua, Button): it cannot be moved or sized during a fight
    if InCombatLockdown() then placePending = true; return end
    placePending = false
    local P = ns.P()
    bar:ClearAllPoints()
    local w = tonumber(P.width) or 0
    bar:SetHeight(tonumber(P.height) or 22)
    if Vertical() then
        -- a column against the left or right edge; "width" is then its length (0 = the whole edge)
        local edge = P.place
        bar:SetWidth(tonumber(P.sideWidth) or 44)
        if w > 0 then bar:SetHeight(w); bar:SetPoint(edge, UIParent, edge, 0, 0)
        else bar:SetPoint("TOP" .. edge, UIParent, "TOP" .. edge, 0, 0); bar:SetPoint("BOTTOM" .. edge, UIParent, "BOTTOM" .. edge, 0, 0) end
    elseif P.place == "FREE" then
        bar:SetWidth(w > 0 and w or 800)
        bar:SetPoint("CENTER", UIParent, "CENTER", P.pos.x or 0, P.pos.y or 0)
    else
        local edge = P.place == "TOP" and "TOP" or "BOTTOM"
        if w > 0 then bar:SetWidth(w); bar:SetPoint(edge, UIParent, edge, 0, 0)
        else bar:SetPoint(edge .. "LEFT", UIParent, edge .. "LEFT", 0, 0); bar:SetPoint(edge .. "RIGHT", UIParent, edge .. "RIGHT", 0, 0) end
    end
    bar.bg:SetColorTexture(C.bg[1], C.bg[2], C.bg[3], tonumber(P.bgAlpha) or 0.85)
    bar.line:ClearAllPoints()
    if P.place == "LEFT" then bar.line:SetWidth(1); bar.line:SetPoint("TOPRIGHT"); bar.line:SetPoint("BOTTOMRIGHT")
    elseif P.place == "RIGHT" then bar.line:SetWidth(1); bar.line:SetPoint("TOPLEFT"); bar.line:SetPoint("BOTTOMLEFT")
    elseif P.place == "TOP" then bar.line:SetHeight(1); bar.line:SetPoint("BOTTOMLEFT"); bar.line:SetPoint("BOTTOMRIGHT")
    else bar.line:SetHeight(1); bar.line:SetPoint("TOPLEFT"); bar.line:SetPoint("TOPRIGHT") end
    if not Vertical() then for _, b in ipairs(buttons) do b:SetHeight(bar:GetHeight()) end end
end

local function Rebuild()
    list = Defs()
    Place()
    Refresh()
end
ns.RebuildBar = Rebuild

function ns.ToggleUnlock()
    unlocked = not unlocked
    local P = ns.P()
    if unlocked and P.place ~= "FREE" then
        -- start from where the bar is now
        local cx, cy = bar:GetCenter()
        local ux, uy = UIParent:GetCenter()
        P.pos = { x = math.floor(cx - ux), y = math.floor(cy - uy) }
        P.place = "FREE"
        Place()
    end
    bar.mover:SetShown(unlocked)
    Refresh()
    ns.Print(unlocked and "drag the bar, then /fdb unlock again to lock it." or "bar locked.")
end

ns.Module("bar", function()
    bar = CreateFrame("Frame", "FreeDataBar", UIParent)
    bar:SetFrameStrata("LOW"); bar:SetClampedToScreen(true); bar:SetMovable(true)
    bar.bg = bar:CreateTexture(nil, "BACKGROUND"); bar.bg:SetAllPoints()
    bar.line = bar:CreateTexture(nil, "BORDER"); bar.line:SetHeight(1)
    bar.line:SetColorTexture(C.accent[1], C.accent[2], C.accent[3], 0.45)
    local mover = CreateFrame("Frame", nil, bar)
    mover:SetAllPoints(); mover:SetFrameLevel(bar:GetFrameLevel() + 20); mover:EnableMouse(true); mover:RegisterForDrag("LeftButton")
    local mbg = mover:CreateTexture(nil, "OVERLAY"); mbg:SetAllPoints(); mbg:SetColorTexture(C.accent[1], C.accent[2], C.accent[3], 0.25)
    mover:SetScript("OnDragStart", function() bar:StartMoving() end)
    mover:SetScript("OnDragStop", function()
        bar:StopMovingOrSizing()
        local cx, cy = bar:GetCenter(); local ux, uy = UIParent:GetCenter()
        ns.P().pos = { x = math.floor(cx - ux + 0.5), y = math.floor(cy - uy + 0.5) }
        Place()
    end)
    mover:Hide()
    bar.mover = mover
    bar:SetScript("OnSizeChanged", function() Refresh() end)

    -- events: refresh on the next frame
    -- a burst of events makes one repaint, on the next frame; no per-frame OnUpdate runs while the bar idles
    local flushQueued = false
    local function MarkDirty()
        dirty = true
        if flushQueued then return end
        flushQueued = true
        C_Timer.After(0, function() flushQueued = false; if dirty then dirty = false; Refresh() end end)
    end
    --{ durability can settle a moment after the event (the game reads the items later): one more pass a second later }--
    local DUR = { UPDATE_INVENTORY_DURABILITY = true, PLAYER_EQUIPMENT_CHANGED = true, UPDATE_INVENTORY_ALERTS = true }
    local retryQueued = false
    local function DurabilityRetry()
        MarkDirty()
        if retryQueued then return end
        retryQueued = true
        C_Timer.After(1, function() retryQueued = false; MarkDirty() end)
    end
    local seen = {}
    for _, d in pairs(ns.BLOCKS) do
        for _, e in ipairs(d.events or {}) do
            if not seen[e] then seen[e] = true; ns.On(e, DUR[e] and DurabilityRetry or MarkDirty) end
        end
    end
    ns.On("PLAYER_REGEN_ENABLED", function()
        if placePending then Place() end
        if secPending or layoutPending then MarkDirty() end
    end)
    -- regular refresh: 1 s for every block, 0.5 s more only when the coordinates block is on
    C_Timer.NewTicker(1, function() Refresh() end)
    C_Timer.NewTicker(0.5, function() if ns.P().coords and ns.P().blocks.location then Refresh() end end)
    if C_GuildInfo and C_GuildInfo.GuildRoster then pcall(C_GuildInfo.GuildRoster) end
    Rebuild()
    ns.OnSetting(Rebuild)
    -- LibDataBroker plugins created after us
    local LDB = LibStub("LibDataBroker-1.1", true)
    if LDB and LDB.RegisterCallback then
        LDB.RegisterCallback(ns, "LibDataBroker_DataObjectCreated", function() if ns.P().ldb and next(ns.P().ldb) then Rebuild() end end)
        -- Repaint at once only for a plugin shown in the bar and an attribute a block reads; the 1 s tick catches the rest.
        local SHOWN_ATTR = { text = true, value = true, suffix = true, icon = true, label = true }
        LDB.RegisterCallback(ns, "LibDataBroker_AttributeChanged", function(_, name, key)
            if ns.P().ldb and ns.P().ldb[name] and SHOWN_ATTR[key] then MarkDirty() end
        end)
    end
end)

-- LibFreeLayout 3: this addon's move mode joins the global unlock (Free Hub › Unlock all, /fhub unlock)
function ns.IsUnlocked() return unlocked end
do local LFL = LibStub and LibStub("LibFreeLayout-1.0", true)
    if LFL and LFL.RegisterUnlock then LFL:RegisterUnlock("FreeDataBars", function(on) if (unlocked and true or false) ~= (on and true or false) then ns.ToggleUnlock() end end, function() return unlocked end) end end
