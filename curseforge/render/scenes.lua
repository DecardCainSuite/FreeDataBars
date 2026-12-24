-- Free Data Bars: what the game answers to its blocks (made-up character, guild and gold), then the gallery's scenes.

local XP, MONEY, EQUIP = 14820, 384215, { [1] = 92, [3] = 88, [5] = 74, [6] = 81, [7] = 69, [8] = 41, [9] = 86, [10] = 77, [16] = 63, [18] = 55 }
SlashCmdList, UISpecialFrames = SlashCmdList or {}, UISpecialFrames or {}
MAX_PLAYER_LEVEL = 60
function GetMoney() return MONEY end
function UnitXP() return XP end
function UnitXPMax() return 24400 end
function GetXPExhaustion() return 9150 end
function GetInventoryItemDurability(s) return EQUIP[s], EQUIP[s] and 100 end
function GetInventoryItemID(_, s) return s == 0 and 2515 or nil end
function GetInventoryItemCount() return 1546 end
C_TooltipInfo = { GetInventoryItem = function(_, s) return { repairCost = EQUIP[s] and (100 - EQUIP[s]) * 7 } end }
C_Item = { GetItemNameByID = function() return "Razor Arrow" end, GetItemCount = function() return 0 end }
C_Container = { GetContainerNumSlots = function(b) return b == 0 and 16 or 12 end, GetContainerNumFreeSlots = function(b) return ({ [0] = 3, 1, 4, 7, 6 })[b] end }
function GetMinimapZoneText() return "The Crossroads" end
function GetZoneText() return "The Barrens" end
function GetSubZoneText() return "The Crossroads" end
C_Map = { GetBestMapForUnit = function() return 10 end, GetPlayerMapPosition = function() return { GetXY = function() return 0.517, 0.302 end } end }
function GetFramerate() return 118 end
function GetNetStats() return 0, 0, 34, 41 end
function GetGameTime() return 18, 0 end
C_FriendList = { GetNumOnlineFriends = function() return 3 end, GetNumFriends = function() return 0 end }
C_GuildInfo = { GuildRoster = function() end }
local GUILD = {      -- name, level, class, zone
    { "Decard", 24, "HUNTER", "The Barrens" }, { "Brannok", 31, "WARRIOR", "Thousand Needles" }, { "Elowen", 28, "PRIEST", "Ashenvale" },
    { "Sylwen", 22, "DRUID", "Thunder Bluff" }, { "Tarvek", 35, "ROGUE", "Stranglethorn Vale" }, { "Orimar", 29, "SHAMAN", "Hillsbrad Foothills" },
    { "Velisse", 26, "MAGE", "Orgrimmar" }, { "Morgrun", 33, "WARLOCK", "Desolace" },
}
function GetNumGuildMembers() return #GUILD, #GUILD end
function GetGuildInfo() return "Emberwatch" end
function GetGuildRosterInfo(i) local g = GUILD[i]; return g[1] .. "-Forever", "Member", 2, g[2], g[3], g[4], "", "", true, 0, g[3] end
FreeDataBarsDB = { account = { gold = { Brannok = 1274300, Elowen = 95120, Sylwen = 41875 } } }

local function Block(label)
    return FindAll(FreeDataBar, function(f) return f.def and f.def.label == label and f:IsShown() end)[1]
end
local function Hover(label) RunScript(Block(label), "OnEnter") end
local function Leave() for _, b in ipairs(FindAll(FreeDataBar, function(f) return f.def end)) do RunScript(b, "OnLeave") end end
local function Set(t) for k, v in pairs(t) do ns.P()[k] = v end ns.Changed(); Advance(0.2); Settle(); ns.RefreshBar() end

SCENES = {
    -- the first scene lets twenty minutes of play go by, so that gold and XP per hour have something to say
    { "bar", function()
        XP = XP + 40; Fire("PLAYER_XP_UPDATE")
        Advance(1200, 5); XP, MONEY = 17460, MONEY + 21830
        Fire("PLAYER_XP_UPDATE"); Fire("PLAYER_MONEY"); Advance(0.2)
        Set({ width = 1060 })
        Hover("Guild online")
        return FreeDataBar, GameTooltip
    end },
    { "gold", function() Leave(); Hover("Gold"); return GameTooltip end },
    { "guild", function() Leave(); Hover("Guild online"); return GameTooltip end },
    { "durability", function() Leave(); Hover("Durability"); return GameTooltip end },
    { "xp", function() Leave(); RunScript(FreeDataBarsXP, "OnEnter"); return FreeDataBarsXP, GameTooltip end },
    { "side", function() GameTooltip:Hide(); Set({ place = "LEFT", width = 540 }); Hover("Guild online"); return FreeDataBar, GameTooltip end },
    { "options", function() Set({ display = "TEXT", width = 0, height = 22 }); ns.Toggle(); Advance(0.2); return FreeDataBarsOptions end },
}
