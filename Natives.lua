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

local function Mouse(f, on)
    if f.EnableMouse and not (f.IsForbidden and f:IsForbidden()) then pcall(f.EnableMouse, f, on) end
    -- the buttons inside (micro buttons, bag slots, the bars' own mouse frames)
    if f.GetChildren then
        for _, c in ipairs({ f:GetChildren() }) do
            if c.EnableMouse and not (c.IsProtected and c:IsProtected()) then pcall(c.EnableMouse, c, on) end
        end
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

function ns.ApplyNatives()
    local p = ns.P()
    for key, names in pairs(ns.NATIVES) do
        for _, n in ipairs(names) do
            local f = _G[n]
            if type(f) == "table" and f.SetAlpha then
                if p[key] ~= false then Hide(f) else Show(f) end
            end
        end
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
local function OpenMenu(owner)
    local items = ns.MenuItems()
    if MenuUtil and MenuUtil.CreateContextMenu then
        MenuUtil.CreateContextMenu(owner, function(_, root)
            root:CreateTitle("Menu")
            for _, it in ipairs(items) do root:CreateButton(it.label, function() pcall(it.button.Click, it.button) end) end
        end)
    elseif items[#items] then
        pcall(items[#items].button.Click, items[#items].button)   -- no menu API: the game menu
    end
end

ns.BLOCKS.menu = {
    label = "Menu",
    text = function() return "|cffeeeff3Menu|r" end,
    tooltip = function(tt)
        tt:AddLine("Menu", 1, 0.54, 0.24)
        tt:AddLine("Character, spellbook, talents, quests, guild, group finder, game menu...", 0.8, 0.8, 0.8, true)
        tt:AddLine(" "); tt:AddLine("Click: open the list", 0.5, 0.52, 0.56)
    end,
    click = function(_, frame) OpenMenu(frame) end,
}

ns.Module("natives", function()
    ns.ApplyNatives()
    -- the game shows some of them again on its own (entering the world, leaving a vehicle, Edit Mode)
    ns.On("PLAYER_ENTERING_WORLD", function() ns.ApplyNatives() end)
    ns.On("PLAYER_REGEN_ENABLED", function() ns.ApplyNatives() end)
    ns.On("UPDATE_BONUS_ACTIONBAR", function() ns.ApplyNatives() end)
    ns.OnSetting(function() ns.ApplyNatives() end)
end)
