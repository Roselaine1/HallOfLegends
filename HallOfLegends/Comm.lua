-- Hall of Legends — talking to other players who have the addon (invisible addon messages).
--   HI:<version>   "I have Hall of Legends" (a small star shows next to their name)
--   END            the group leader ended the run: everyone gets the stage
--   VOTE:<name>    a vote on the highlight cards
-- Forever throttles addon messages, so they're sent one per second at most, and only a handful
-- per run.

local _, ns = ...
local Str = ns.Str

local C = {}
ns.Comm = C
local PREFIX = "HoLegends"
ns.addonUsers = {}

local queue, pumping = {}, false
local lastHello = -1000

local function Channel()
    if IsInGroup and LE_PARTY_CATEGORY_INSTANCE and IsInGroup(LE_PARTY_CATEGORY_INSTANCE) then return "INSTANCE_CHAT" end
    if IsInRaid and IsInRaid() then return "RAID" end
    if IsInGroup and IsInGroup() then return "PARTY" end
    return nil
end

local function Pump()
    local e = table.remove(queue, 1)
    if not e then pumping = false return end
    pumping = true
    if C_ChatInfo and C_ChatInfo.SendAddonMessage then
        pcall(C_ChatInfo.SendAddonMessage, PREFIX, e.msg, e.channel)
    end
    ns.After(1, Pump)
end

function C.Send(msg)
    local ch = Channel()
    if not ch then return end
    queue[#queue + 1] = { msg = msg, channel = ch }
    if not pumping then Pump() end
end

function C.Version()
    local v
    if C_AddOns and C_AddOns.GetAddOnMetadata then v = ns.Call(C_AddOns.GetAddOnMetadata, ns.ADDON, "Version")
    elseif GetAddOnMetadata then v = ns.Call(GetAddOnMetadata, ns.ADDON, "Version") end
    return v or "?"
end

function C.Hello()
    local now = GetTime and GetTime() or 0
    if now - lastHello < 30 then return end
    lastHello = now
    C.Send("HI:" .. C.Version())
end

function C.Vote(target)
    if not target then return end
    ns.Results.AddVote(ns.PlayerName(), target)
    C.Send("VOTE:" .. target)
end

local function IsLeader(name)
    local unit = ns.FindUnit(name)
    return unit ~= nil and ns.Call(UnitIsGroupLeader, unit) == true
end

ns.On("HOL_READY", function()
    if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then
        pcall(C_ChatInfo.RegisterAddonMessagePrefix, PREFIX)
    end
end)

ns.On("CHAT_MSG_ADDON", function(prefix, msg, _, sender)
    if Str(prefix) ~= PREFIX then return end
    msg, sender = Str(msg), Str(sender)
    if not msg or not sender then return end
    local who = Ambiguate and Ambiguate(sender, "none") or sender
    if who == ns.PlayerName() then return end
    local cmd, arg = msg:match("^(%u+):?(.*)$")
    if cmd == "HI" then
        local known = ns.addonUsers[who] ~= nil
        ns.addonUsers[who] = arg ~= "" and arg or "?"
        if not known then C.Hello() end
        ns.Fire("HOL_ADDON_USERS")
    elseif cmd == "END" then
        if IsLeader(who) and ns.Tracker.Current() then
            ns.Print(ns.L("ENDED_BY"):format(who))
            ns.Tracker.RequestFinish("leader")
        end
    elseif cmd == "VOTE" then
        ns.addonUsers[who] = ns.addonUsers[who] or "?"
        ns.Results.AddVote(who, arg)
    end
end)

ns.On("HOL_RUN_STARTED", function()
    ns.After(8, C.Hello)
end)
