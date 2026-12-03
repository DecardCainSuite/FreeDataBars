-- Free Data Bars - the game's own XP / reputation bars, micro menu and bag bar, kept out of sight (0.4).
-- Free Data Bars already shows all of it (XP, reputation, bags, gold...), and the "Menu" block opens what the micro
-- menu opened. Same rule as Free Bars for the game's action bars: alpha 0 and no mouse, kept at 0 by a post-hook on
-- SetAlpha; never re-parented, never unregistered, no table of the game's changed. Each can be switched back on.

local ADDON, ns = ...

-- [setting] = names of the game's frames (the first that exists on this client is used, all are tried)
ns.NATIVES = {
    hideXPBar   = { "MainStatusTrackingBarContainer", "SecondaryStatusTrackingBarContainer", "StatusTrackingBarManager" },
    hideMicro   = { "MicroMenuContainer", "MicroMenu", "MicroButtonAndBagsBar" },
    hideBagsBar = { "BagsBar" },
}

local hooked = setmetatable({}, { __mode = "k" })
local hiddenNow = setmetatable({}, { __mode = "k" })

-- mouse on / off for a frame and everything inside it (bag slots sit a few levels down; a protected part is left alone)
local function Mouse(f, on, depth)
    depth = depth or 0
    if f.EnableMouse and not (f.IsForbidden and f:IsForbidden()) and not (depth > 0 and f.IsProtected and f:IsProtected()) then
        pcall(f.EnableMouse, f, on)
    end
    if depth < 4 and f.GetChildren then
        for _, c in ipairs({ f:GetChildren() }) do Mouse(c, on, depth + 1) end
    end
end

local function Hide(f)
    if not f or (f.IsForbidden and f:IsForbidden()) then return end
    hiddenNow[f] = true
    f:SetAlpha(0)
    if not InCombatLockdown() then Mouse(f, false) end
    if not hooked[f] then
        hooked[f] = true
        hooksecurefunc(f, "SetAlpha", function(self, a) if hiddenNow[self] and a ~= 0 then self:SetAlpha(0) end end)
    end
end
local function Show(f)
    if not f or not hiddenNow[f] then return end
    hiddenNow[f] = nil
    f:SetAlpha(1)
    if not InCombatLockdown() then Mouse(f, true) end
end

function ns.ApplyNatives(keepMicro)
    local p = ns.P()
    for key, names in pairs(ns.NATIVES) do
        if not (keepMicro and key == "hideMicro") then for _, n in ipairs(names) do
            local f = _G[n]
            if type(f) == "table" and f.SetAlpha then
                if p[key] ~= false then Hide(f) else Show(f) end
            end
        end end
    end
end

-- the "Menu" block: what the micro menu opened, from the data bar
local MENU = {
    { "Character", "CharacterMicroButton" }, { "Spellbook and abilities", "SpellbookMicroButton", "PlayerSpellsMicroButton" },
    { "Talents", "TalentMicroButton" }, { "Achievements", "AchievementMicroButton" }, { "Quest log", "QuestLogMicroButton" },
    { "Guild and communities", "GuildMicroButton", "SocialsMicroButton" }, { "Group finder", "LFDMicroButton", "LFGMicroButton" },
    { "Collections", "CollectionsMicroButton" }, { "Dungeon journal", "EJMicroButton" }, { "Shop", "StoreMicroButton" },
    { "Game menu", "MainMenuMicroButton" }, { "Help", "HelpMicroButton" },
}
local function MicroButton(row)
    for i = 2, #row do local b = _G[row[i]]; if b and b.Click then return b end end
end
function ns.MenuItems()
    local out = {}
    for _, row in ipairs(MENU) do
        local b = MicroButton(row)
        if b then out[#out + 1] = { label = row[1], button = b } end
    end
    return out
end
-- The "Menu" block shows the game's own micro menu above the bar for a moment, and the player clicks its real
-- buttons. (0.4 opened a list whose entries called the buttons' Click from our code: the windows they open then ran
-- tainted and failed on secret values, and some buttons had nothing to call - 03/12.)
--[[ local function OpenMenu(owner) ... MenuUtil list calling it.button.Click ... end ]]
local peekFrame, peekOwner, peekAway = nil, nil, 0
local watcher = CreateFrame("Frame")
watcher:Hide()
local function MicroFrame()
    for _, n in ipairs(ns.NATIVES.hideMicro) do
        local f = _G[n]
        if type(f) == "table" and f.SetAlpha then return f end
    end
end
local function EndPeek()
    watcher:Hide()
    local f = peekFrame
    peekFrame, peekOwner = nil, nil
    if f then ns.ApplyNatives() end        -- hidden again (if the setting hides it)
end
watcher:SetScript("OnUpdate", function(_, el)
    local f = peekFrame
    if not f then watcher:Hide() return end
    local over = (f.IsMouseOver and f:IsMouseOver()) or (peekOwner and peekOwner.IsMouseOver and peekOwner:IsMouseOver())
    peekAway = over and 0 or (peekAway + el)
    if peekAway > 3 then EndPeek() end
end)
local function PeekMenu(owner)
    if peekFrame then EndPeek() return end
    local f = MicroFrame()
    if not f then return end
    if InCombatLockdown() then ns.Print("the menu opens after this fight.") return end
    -- every hidden part of the micro menu (its container and the menu inside: only the container was shown before,
    -- so nothing appeared - 03/12), just above the bar. The bag bar may follow it: it stays hidden, mouse off.
    for _, n in ipairs(ns.NATIVES.hideMicro) do
        local m = _G[n]
        if type(m) == "table" and m.SetAlpha then hiddenNow[m] = nil; m:SetAlpha(1); Mouse(m, true) end
    end
    local top = ns.P().place == "TOP"
    pcall(function()
        f:ClearAllPoints()
        f:SetPoint(top and "TOP" or "BOTTOM", owner, top and "BOTTOM" or "TOP", 0, top and -4 or 4)
        f:SetFrameStrata("DIALOG")
    end)
    ns.ApplyNatives(true)      -- the bag bar: hidden again, mouse off, wherever it went
    peekFrame, peekOwner, peekAway = f, owner, 0
    watcher:Show()
end
ns.PeekMenu = PeekMenu
ns.On("PLAYER_REGEN_DISABLED", function() if peekFrame then EndPeek() end end)

ns.BLOCKS.menu = {
    label = "Menu",
    text = function() return "|cffeeeff3Menu|r" end,
    tooltip = function(tt)
        tt:AddLine("Menu", 1, 0.54, 0.24)
        tt:AddLine("Character, spellbook, talents, quests, guild, group finder, game menu...", 0.8, 0.8, 0.8, true)
        tt:AddLine(" "); tt:AddLine("Click: show the game's menu buttons", 0.5, 0.52, 0.56)
    end,
    click = function(_, frame) PeekMenu(frame) end,
}

ns.Module("natives", function()
    ns.ApplyNatives()
    -- the game shows some of them again on its own (entering the world, leaving a vehicle, Edit Mode)
    ns.On("PLAYER_ENTERING_WORLD", function() ns.ApplyNatives() end)
    ns.On("PLAYER_REGEN_ENABLED", function() ns.ApplyNatives() end)
    ns.On("UPDATE_BONUS_ACTIONBAR", function() ns.ApplyNatives() end)
    ns.OnSetting(function() ns.ApplyNatives() end)
end)
