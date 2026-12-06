-- Hall of Legends — who's in the group.
-- Forever has no realms: every character is "First Surname" (for example "Rose Laine"), so
-- people are kept by their full name and never cut at a space or a hyphen.

local _, ns = ...
local Plain, Str, Num, Call = ns.Plain, ns.Str, ns.Num, ns.Call

-- The units of everyone in the group, you included.
function ns.GroupUnits()
    local units = {}
    local n = (GetNumGroupMembers and GetNumGroupMembers()) or 0
    if IsInRaid and IsInRaid() then
        for i = 1, n do units[#units + 1] = "raid" .. i end
    else
        units[1] = "player"
        for i = 1, math.max(0, math.min(4, n - 1)) do units[#units + 1] = "party" .. i end
    end
    return units
end

function ns.UnitFullName(unit)
    local name, realm = Call(UnitName, unit)
    name = Str(name)
    if not name or name == UNKNOWNOBJECT or name == "Unknown" then return nil end
    realm = Str(realm)
    if realm then name = name .. "-" .. realm end
    return name
end

local function IsFriend(guid, name)
    if guid and C_FriendList and C_FriendList.IsFriend then
        local ok, yes = pcall(C_FriendList.IsFriend, guid)
        if ok and Plain(yes) then return true end
    end
    if guid and C_BattleNet and C_BattleNet.GetGameAccountInfoByGUID then
        local ok, info = pcall(C_BattleNet.GetGameAccountInfoByGUID, guid)
        if ok and type(info) == "table" and not ns.IsSecret(info) then return true end
    end
    if name and C_FriendList and C_FriendList.GetFriendInfo then
        local ok, info = pcall(C_FriendList.GetFriendInfo, name)
        if ok and type(info) == "table" and not ns.IsSecret(info) then return true end
    end
    return false
end

local function SameGuild(unit)
    if not (IsInGuild and IsInGuild()) then return false end
    if UnitIsInMyGuild then
        local ok, yes = pcall(UnitIsInMyGuild, unit)
        if ok and Plain(yes) ~= nil then return Plain(yes) and true or false end
    end
    local mine = Call(GetGuildInfo, "player")
    local theirs = Call(GetGuildInfo, unit)
    return mine ~= nil and mine == theirs
end

-- Everything the stage needs about one group member.
function ns.UnitInfo(unit)
    local name = ns.UnitFullName(unit)
    if not name then return nil end
    local guid = Str((Call(UnitGUID, unit)))
    local _, class = Call(UnitClass, unit)
    local _, race = Call(UnitRace, unit)
    local isMe = Plain(UnitIsUnit and UnitIsUnit(unit, "player")) and true or unit == "player"
    local role = UnitGroupRolesAssigned and Str((Call(UnitGroupRolesAssigned, unit))) or nil
    if role == "NONE" then role = nil end
    return {
        name = name, guid = guid, class = Str(class), race = Str(race),
        sex = Num((Call(UnitSex, unit))), level = Num((Call(UnitLevel, unit))),
        role = role, isMe = isMe or false,
        guild = isMe or SameGuild(unit), friend = (not isMe) and IsFriend(guid, name) or false,
    }
end

-- Adds the current group to a run (people who leave stay in it).
function ns.RefreshRoster(run)
    if not run then return end
    run.players = run.players or {}
    run.order = run.order or {}
    for _, unit in ipairs(ns.GroupUnits()) do
        local ok, exists = pcall(UnitExists, unit)
        if ok and Plain(exists) then
            local info = ns.UnitInfo(unit)
            if info then
                local p = run.players[info.name]
                if not p then
                    p = {}
                    run.players[info.name] = p
                    run.order[#run.order + 1] = info.name
                end
                for k, v in pairs(info) do
                    if v ~= nil then p[k] = v end
                end
            end
        end
    end
end

-- The unit someone is right now, if they're still in the group.
function ns.FindUnit(name)
    if not name then return nil end
    if name == ns.PlayerName() then return "player" end
    for _, unit in ipairs(ns.GroupUnits()) do
        if ns.UnitFullName(unit) == name then return unit end
    end
    return nil
end

-- Finds a player in a run from a name or GUID the game gave (names from chat can carry a realm).
function ns.MatchPlayer(run, name, guid)
    if not run or not run.players then return nil end
    if guid then
        for n, p in pairs(run.players) do
            if p.guid == guid then return n end
        end
    end
    if name then
        if run.players[name] then return name end
        local short = Ambiguate and Ambiguate(name, "none") or name
        if run.players[short] then return short end
    end
    return nil
end

-- Can this player be roasted under the kindness setting?
function ns.CanRoast(p)
    local mode = ns.S().roasts
    if mode == "off" then return false end
    if mode == "all" then return true end
    return p ~= nil and (p.isMe or p.guild or p.friend) and true or false
end
