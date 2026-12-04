-- Free Data Bars - what each block shows as an icon, its short value, and what a click opens (0.3.1).
--   * every block has an icon and a short value: the bar on a side of the screen shows icon + short value, the
--     horizontal bar can show text, icon + text, or icon + short value;
--   * the player picks, per block, what a click opens (ns.ACTIONS): the block's own default, nothing, or one of the
--     game's windows. Windows of the game are opened by clicking the game's own micro button through a secure macro
--     (Bar.lua): opened from addon code they ran tainted and failed on secret values (03/12).

local ADDON, ns = ...
local B = ns.BLOCKS
local I = "Interface\\Icons\\"

-- ------------------------------------------------------------ icons and short values
local function Plain(s) return s and (s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) or nil end
local LOOK = {
    gold       = { icon = I .. "INV_Misc_Coin_01" },
    durability = { icon = I .. "Trade_BlackSmithing" },
    bags       = { icon = I .. "INV_Misc_Bag_08" },
    ammo       = { icon = I .. "INV_Ammo_Arrow_02" },
    xp         = { icon = I .. "INV_Misc_Book_09" },
    guild      = { icon = I .. "INV_Shirt_GuildTabard_01" },
    friends    = { icon = I .. "INV_Misc_GroupNeedMore" },
    location   = { icon = I .. "INV_Misc_Map_01", short = function() return "" end },
    fps        = { icon = I .. "INV_Gizmo_02" },
    latency    = { icon = I .. "Spell_Nature_WispSplode" },
    clock      = { icon = I .. "INV_Misc_PocketWatch_01" },
    menu       = { icon = I .. "INV_Misc_Book_11", short = function() return "" end },
}
-- pure: the short value of a block from its text: the first word without colours ("32/62 bags" -> "32/62")
ns.ShortOf = function(text) local t = Plain(text); return t and t:match("^(%S+)") or "" end
local function Short(d)
    return function() local ok, t = pcall(d.text); return ok and ns.ShortOf(t) or "" end
end
function ns.DecorateBlocks()
    for key, d in pairs(B) do
        d.key = key
        local l = LOOK[key] or {}
        d.icon = d.icon or l.icon or (I .. "INV_Misc_QuestionMark")
        d.short = d.short or l.short or Short(d)
    end
end
-- bags: "32/62 bags" -> free slots only, shorter on a side bar
LOOK.bags.short = function() local t = ns.ShortOf(B.bags and B.bags.text and B.bags.text()); return t:match("^(%d+)") or t end
LOOK.xp.short = function()
    local ok, t = pcall(B.xp.text); t = ok and Plain(t) or ""
    return t:match("(%d+)%.?%d*%%") and (t:match("(%d+)%.?%d*%%") .. "%") or ""
end

-- ------------------------------------------------------------ what a click opens
-- key, label, secure = the game's buttons (first that exists is clicked through a secure macro), macro = a secure
-- macro text, fn(frame) = addon code (only for addon windows and harmless calls)
ns.ACTIONS = {
    { key = "DEFAULT", label = "Its usual window" },
    { key = "NONE", label = "Nothing" },
    { key = "BAGS", label = "Bags", fn = function()
        if FreeBagsAPI and FreeBagsAPI.Toggle and FreeBagsAPI.Toggle() then return end
        if ToggleAllBags then ToggleAllBags() end
    end },
    { key = "CHARACTER", label = "Character", secure = { "CharacterMicroButton" } },
    { key = "SPELLBOOK", label = "Spellbook", secure = { "SpellbookMicroButton", "PlayerSpellsMicroButton" } },
    { key = "TALENTS", label = "Talents", secure = { "TalentMicroButton", "PlayerSpellsMicroButton" } },
    { key = "QUESTS", label = "Quest log", secure = { "QuestLogMicroButton" } },
    { key = "MAP", label = "World map", secure = { "WorldMapMicroButton" }, fn = function() if ToggleWorldMap then pcall(ToggleWorldMap) end end },
    { key = "GUILD", label = "Guild", secure = { "GuildMicroButton", "SocialsMicroButton" } },
    { key = "FREEGUILD", label = "Free Guild", fn = function() if FreeGuild_Toggle then FreeGuild_Toggle() end end },
    { key = "FRIENDS", label = "Friends", secure = { "FriendsMicroButton", "SocialsMicroButton", "QuickJoinToastButton" } },
    { key = "LFG", label = "Group finder", secure = { "LFDMicroButton", "LFGMicroButton" } },
    { key = "COLLECTIONS", label = "Collections", secure = { "CollectionsMicroButton" } },
    { key = "ACHIEVEMENTS", label = "Achievements", secure = { "AchievementMicroButton" } },
    { key = "SHOP", label = "Shop", secure = { "StoreMicroButton" } },
    { key = "GAMEMENU", label = "Game menu", secure = { "MainMenuMicroButton" } },
    { key = "MICROMENU", label = "The game's menu buttons", fn = function(frame) if ns.PeekMenu then ns.PeekMenu(frame) end end },
    { key = "CLOCK", label = "Stopwatch and alarm", fn = function() if ToggleTimeManager then pcall(ToggleTimeManager) elseif TimeManager_Toggle then pcall(TimeManager_Toggle) end end },
    { key = "FREEHUB", label = "Free Hub", fn = function() if FreeHub and FreeHub.Toggle then pcall(FreeHub.Toggle, FreeHub) end end },
    { key = "RELOAD", label = "Reload the interface", macro = "/reload" },
}
ns.ACTION_BY = {}
for _, a in ipairs(ns.ACTIONS) do ns.ACTION_BY[a.key] = a end

-- the action chosen for a block, or nil for its own default
function ns.ActionOf(d)
    local p = ns.P()
    local k = d and d.key and p.actions and p.actions[d.key]
    if not k or k == "DEFAULT" then return nil end
    return ns.ACTION_BY[k]
end
local function FirstButton(list)
    for _, name in ipairs(list or {}) do
        local f = _G[name]
        if type(f) == "table" and f.Click then return name end
    end
end
-- pure-ish: the secure macro a block's click runs, or nil when the click is addon code
function ns.SecureMacro(d)
    if not d then return nil end
    local a = ns.ActionOf(d)
    if a then
        if a.macro then return a.macro end
        local b = FirstButton(a.secure)
        return b and ("/click " .. b) or nil
    end
    local b = FirstButton(d.secureClick)
    return b and ("/click " .. b) or nil
end
-- the addon-code click of a block (when no secure macro covers it)
function ns.RunClick(d, button, frame)
    local a = ns.ActionOf(d)
    if a then
        if a.fn then a.fn(frame) end
        return
    end
    if d.click then d.click(button, frame) end
end
