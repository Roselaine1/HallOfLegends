-- A fake WoW: Forever for the offline tests. Just enough of the game's functions for Hall of
-- Legends to load, run through dungeons, raids and battlegrounds, and draw its windows.

MOCK = {
    clock = 1000, base = 1765000000, timers = {}, frames = {}, events = {}, errors = {},
    printed = {}, chat = {}, addonMsgs = {}, sounds = {}, screenshots = 0,
    units = {}, numGroup = 0, raid = false, inCombat = false, secret = false,
    instance = { name = "Stormwind City", type = "none", id = 0 },
    sessions = {}, friends = {}, guild = "Los Lobos", ej = nil, scores = nil, winner = nil,
}
local M = MOCK

-- ------------------------------------------------------------------ hidden values
SECRET = setmetatable({}, { __tostring = function() return "<secret>" end })
function issecretvalue(v) return v == SECRET end
local function Maybe(v) if M.secret then return SECRET end return v end

-- ------------------------------------------------------------------ frames
local Obj = {}
local function New(kind, name, parent)
    local o = setmetatable({ __kind = kind, __shown = true, __scripts = {}, __points = {}, __parent = parent,
                             __alpha = 1, __scale = 1, __w = 100, __h = 100, __text = "", __level = 1 }, Obj)
    if name then _G[name] = o; o.__name = name end
    M.frames[#M.frames + 1] = o
    return o
end
MOCK.New = New

local METHODS = {}
function METHODS:Show()
    local was = self.__shown
    self.__shown = true
    if not was and self.__scripts.OnShow then self.__scripts.OnShow(self) end
end
function METHODS:Hide()
    local was = self.__shown
    self.__shown = false
    if was and self.__scripts.OnHide then self.__scripts.OnHide(self) end
end
function METHODS:SetShown(v) if v then self:Show() else self:Hide() end end
function METHODS:IsShown() return self.__shown end
function METHODS:IsVisible()
    local o = self
    while o do
        if not o.__shown then return false end
        o = o.__parent
    end
    return true
end
function METHODS:SetScript(name, fn) self.__scripts[name] = fn end
function METHODS:GetScript(name) return self.__scripts[name] end
function METHODS:HookScript(name, fn)
    local old = self.__scripts[name]
    self.__scripts[name] = function(...) if old then old(...) end; fn(...) end
end
function METHODS:HasScript(name) return name ~= "OnModelLoaded" or self.__kind == "PlayerModel" end
function METHODS:RegisterEvent(e)
    M.events[e] = M.events[e] or {}
    table.insert(M.events[e], self)
end
function METHODS:UnregisterEvent() end
function METHODS:SetPoint(...) self.__points[#self.__points + 1] = { ... } end
function METHODS:ClearAllPoints() self.__points = {} end
function METHODS:SetAllPoints() end
function METHODS:GetPoint(i)
    local p = self.__points[i or 1]
    if not p then return nil end
    local point, rel, rp, x, y = p[1], p[2], p[3], p[4], p[5]
    if type(rel) == "string" then return point, nil, point, rel or 0, rp or 0 end
    return point, rel, rp or point, x or 0, y or 0
end
function METHODS:SetSize(w, h) self.__w, self.__h = w, h end
function METHODS:SetWidth(w) self.__w = w end
function METHODS:SetHeight(h) self.__h = h end
function METHODS:GetWidth() return self.__w end
function METHODS:GetHeight() return self.__h end
function METHODS:GetSize() return self.__w, self.__h end
function METHODS:SetAlpha(a)
    assert(type(a) == "number" and a == a, "SetAlpha needs a number")
    self.__alpha = a
end
function METHODS:GetAlpha() return self.__alpha end
function METHODS:SetScale(s)
    assert(type(s) == "number" and s > 0, "SetScale needs a positive number")
    self.__scale = s
end
function METHODS:GetScale() return self.__scale end
function METHODS:GetEffectiveScale()
    local p = self.__parent
    return (p and p.GetEffectiveScale and p:GetEffectiveScale() or 1) * (self.__scale or 1)
end
-- Rough geometry for frames placed on UIParent with one point (enough to test "on screen").
local ANCHOR = { CENTER = { 0.5, 0.5 }, TOP = { 0.5, 1 }, BOTTOM = { 0.5, 0 }, LEFT = { 0, 0.5 }, RIGHT = { 1, 0.5 },
                 TOPLEFT = { 0, 1 }, TOPRIGHT = { 1, 1 }, BOTTOMLEFT = { 0, 0 }, BOTTOMRIGHT = { 1, 0 } }
local function Rect(self)
    local p = self.__points[1]
    if not p or self.__parent ~= UIParent then return nil end
    local point, rel, rp, x, y = p[1], p[2], p[3], p[4], p[5]
    if type(rel) ~= "table" then point, rp, x, y = p[1], p[1], p[2], p[3] end
    rp = rp or point
    local s = self.__scale or 1
    local a, b = ANCHOR[rp] or ANCHOR.CENTER, ANCHOR[point] or ANCHOR.CENTER
    local px, py = UIParent.__w * a[1] + (x or 0) * s, UIParent.__h * a[2] + (y or 0) * s
    local w, h = self.__w * s, self.__h * s
    local left, bottom = px - w * b[1], py - h * b[2]
    return left / s, (left + w) / s, (bottom + h) / s, bottom / s
end
function METHODS:GetLeft() local l = Rect(self); return l end
function METHODS:GetRight() local _, r = Rect(self); return r end
function METHODS:GetTop() local _, _, t = Rect(self); return t end
function METHODS:GetBottom() local _, _, _, b = Rect(self); return b end
function METHODS:SetText(t) self.__text = t == nil and "" or tostring(t) end
function METHODS:GetText() return self.__text end
function METHODS:SetFont(path) self.__font = path; return true end
function METHODS:GetFont() return self.__font end
function METHODS:GetStringWidth() return #(self.__text or "") * 6 end
function METHODS:GetCenter() return 500, 400 end
function METHODS:GetFrameLevel() return self.__level end
function METHODS:SetFrameLevel(l) self.__level = l end
function METHODS:GetParent() return self.__parent end
function METHODS:GetName() return self.__name end
function METHODS:SetChecked(v) self.__checked = v end
function METHODS:GetChecked() return self.__checked end
function METHODS:SetEnabled(v)
    self.__disabled = not v
    local s = self.__scripts[v and "OnEnable" or "OnDisable"]
    if s then s(self) end
end
function METHODS:IsEnabled() return not self.__disabled end
function METHODS:Enable() self:SetEnabled(true) end
function METHODS:Disable() self:SetEnabled(false) end
function METHODS:SetVertexColor(...) self.__color = { ... } end
function METHODS:SetColorTexture(...) self.__color = { ... } end
function METHODS:SetTexture(t) self.__texture = t end
function METHODS:GetTexture() return self.__texture end
local function Loaded(self)
    if M.modelsLoad ~= false and self.__scripts.OnModelLoaded then self.__scripts.OnModelLoaded(self) end
end
function METHODS:SetUnit(unit) self.__unit = unit; self.__model = nil; Loaded(self) end
function METHODS:SetModel(id) self.__model = id; self.__unit = nil; Loaded(self) end
function METHODS:Click(button) local s = self.__scripts.OnClick; if s then s(self, button or "LeftButton") end end
function METHODS:Cancel() self.__cancelled = true end
function METHODS:SetTextColor(...) self.__textColor = { ... } end

Obj.__index = function(o, k)
    local m = METHODS[k]
    if m then return m end
    if type(k) ~= "string" then return nil end
    if k:match("^Create") then
        return function(self, ...)
            local kind = k:sub(7)
            return New(kind, nil, self)
        end
    end
    if k:match("^[A-Z]") then return function() return nil end end
    return nil
end

function CreateFrame(kind, name, parent)
    return New(kind, name, parent)
end
UIParent = New("Frame", "UIParent")
UIParent.__w, UIParent.__h = 1920, 1080
Minimap = New("Frame", "Minimap")
Minimap.__w = 140
WorldFrame = New("Frame", "WorldFrame")
GameTooltip = New("GameTooltip", "GameTooltip")
DEFAULT_CHAT_FRAME = New("Frame", "ChatFrame1")
function DEFAULT_CHAT_FRAME:AddMessage(msg) table.insert(M.printed, msg) end
UISpecialFrames = {}

-- ------------------------------------------------------------------ events and time
function fire(event, ...)
    for _, f in ipairs(M.events[event] or {}) do
        local s = f.__scripts.OnEvent
        if s then s(f, event, ...) end
    end
end

function GetTime() return M.clock end
function GetServerTime() return M.base + math.floor(M.clock) end
function time() return M.base + math.floor(M.clock) end
date = os.date

C_Timer = {}
function C_Timer.After(sec, fn) table.insert(M.timers, { t = M.clock + sec, fn = fn }) end
function C_Timer.NewTicker(sec, fn)
    local tk = New("Ticker")
    tk.__interval, tk.__next, tk.__fn = sec, M.clock + sec, fn
    M.tickers = M.tickers or {}
    table.insert(M.tickers, tk)
    return tk
end

-- Moves the clock forward in small steps, running timers, tickers and OnUpdate scripts.
function advance(sec, step)
    step = step or 0.05
    local stop = M.clock + sec
    while M.clock < stop - 1e-9 do
        M.clock = math.min(stop, M.clock + step)
        local again = true
        while again do
            again = false
            for i, t in ipairs(M.timers) do
                if t.t <= M.clock then
                    table.remove(M.timers, i)
                    t.fn()
                    again = true
                    break
                end
            end
        end
        for _, tk in ipairs(M.tickers or {}) do
            if not tk.__cancelled and tk.__next <= M.clock then
                tk.__next = tk.__next + tk.__interval
                tk.__fn()
            end
        end
        for _, f in ipairs(M.frames) do
            local s = f.__scripts.OnUpdate
            if s and f:IsVisible() then s(f, step) end
        end
    end
end

function geterrorhandler() return function(e) table.insert(M.errors, tostring(e)) end end

-- ------------------------------------------------------------------ the player and the group
local function U(unit) return M.units[unit] end
function UnitExists(unit) return U(unit) ~= nil end
function UnitName(unit) local u = U(unit); if u then return Maybe(u.name), nil end end
function UnitFullName(unit) return UnitName(unit) end
function UnitGUID(unit) local u = U(unit); return u and u.guid end
function UnitClass(unit) local u = U(unit); if u then return u.class, u.class end end
function UnitRace(unit) local u = U(unit); if u then return u.race, u.race end end
function UnitSex(unit) local u = U(unit); return u and u.sex end
function UnitLevel(unit) local u = U(unit); return u and u.level end
function UnitIsUnit(a, b) return U(a) ~= nil and U(a) == U(b) end
function UnitIsDeadOrGhost(unit) local u = U(unit); return u and Maybe(u.dead == true) end
function UnitIsAFK(unit) local u = U(unit); return u and u.afk == true end
function UnitIsConnected(unit) local u = U(unit); return u and u.connected ~= false end
function UnitIsVisible(unit) local u = U(unit); return u and u.visible ~= false end
function UnitGroupRolesAssigned(unit) local u = U(unit); return u and u.role or "NONE" end
function UnitIsGroupLeader(unit) local u = U(unit); return u and u.leader == true end
function UnitAffectingCombat(unit) return M.inCombat end
function UnitFactionGroup(unit) local u = U(unit); return u and (u.faction or "Alliance") end
function UnitIsInMyGuild(unit) local u = U(unit); return u and u.guild == M.guild end
function GetGuildInfo(unit) local u = U(unit); return u and u.guild end
function IsInGuild() return true end
function GetNumGroupMembers() return M.numGroup end
function IsInRaid() return M.raid end
function IsInGroup(cat) if cat then return false end return M.numGroup > 0 end
function InCombatLockdown() return M.inCombat end
function Ambiguate(name) return name end
function GetInstanceInfo()
    local i = M.instance
    return i.name, i.type, 1, "Normal", 5, 0, false, i.id
end
function GetLocale() return M.locale or "enUS" end
function IsShiftKeyDown() return M.shift == true end
function GetCursorPosition() return 0, 0 end
UNKNOWNOBJECT = "Unknown"
LE_PARTY_CATEGORY_INSTANCE = 2

C_FriendList = { IsFriend = function(guid) return M.friends[guid] == true end }
C_BattleNet = { GetGameAccountInfoByGUID = function() return nil end }
C_Map = { GetBestMapForUnit = function() return 100 end }
function EJ_GetInstanceForMap() return M.ej and M.ej.jid or 0 end
function EJ_GetEncounterInfoByIndex(i, jid)
    local b = M.ej and M.ej.bosses[i]
    if not b then return nil end
    return b.name, "", i, 0, "", jid, b.id, 0
end

-- ------------------------------------------------------------------ the damage meter
Enum = { DamageMeterType = { DamageDone = 0, Dps = 1, HealingDone = 2, Hps = 3, Absorbs = 4, Interrupts = 5,
                             Dispels = 6, DamageTaken = 7, AvoidableDamageTaken = 8, Deaths = 9, EnemyDamageTaken = 10 } }
local TYPEKEY = { [0] = "dmg", [2] = "heal", [4] = "abs", [5] = "int", [6] = "disp", [7] = "taken", [8] = "avoid", [9] = "deaths" }

C_DamageMeter = {}
function C_DamageMeter.IsDamageMeterAvailable() return true end
function C_DamageMeter.GetAvailableCombatSessions()
    local out = {}
    for _, s in ipairs(M.sessions) do
        out[#out + 1] = { sessionID = s.id, name = s.name, durationSeconds = s.dur }
    end
    return out
end
local function Guid(name)
    for _, u in pairs(M.units) do if u.name == name then return u.guid end end
    return "Player-" .. name
end
function C_DamageMeter.GetCombatSessionFromID(id, typ)
    if M.inCombat and M.combatSecret ~= false then return SECRET end
    for _, s in ipairs(M.sessions) do
        if s.id == id then
            local key = TYPEKEY[typ]
            local src = {}
            local total = 0
            for name, v in pairs(s[key] or {}) do
                local amt, death = v, nil
                if key == "deaths" then amt, death = 1, v end
                src[#src + 1] = { name = Maybe(name), sourceGUID = Maybe(Guid(name)), totalAmount = Maybe(amt),
                                  amountPerSecond = s.dur and amt / s.dur or 0, deathTimeSeconds = death,
                                  classFilename = "ROGUE", isLocalPlayer = false }
                total = total + amt
            end
            return { combatSources = src, totalAmount = total, durationSeconds = s.dur, maxAmount = 0 }
        end
    end
    return { combatSources = {}, totalAmount = 0 }
end
function C_DamageMeter.GetCombatSessionSourceFromID(id, typ, guid)
    if M.inCombat then return SECRET end
    for _, s in ipairs(M.sessions) do
        if s.id == id then
            local key = TYPEKEY[typ]
            for name, list in pairs(s.spells and s.spells[key] or {}) do
                if Guid(name) == guid then
                    local spells = {}
                    for _, sp in ipairs(list) do
                        spells[#spells + 1] = { spellID = sp[1], totalAmount = sp[2], overkillAmount = sp[3] or 0,
                                                combatSpellDetails = { isPet = sp[4] == true } }
                    end
                    return { combatSpells = spells, totalAmount = 0, maxAmount = 0 }
                end
            end
        end
    end
    return { combatSpells = {} }
end

-- ------------------------------------------------------------------ battlegrounds
function GetBattlefieldWinner() return M.winner end
function GetNumBattlefieldScores() return M.scores and #M.scores or 0 end
function RequestBattlefieldScoreData() end
C_PvP = { GetScoreInfo = function(i)
    local s = M.scores and M.scores[i]
    if not s then return nil end
    if M.pvpSecret then return SECRET end
    return s
end }

-- ------------------------------------------------------------------ chat, sounds, misc
function SendChatMessage(msg, channel) table.insert(M.chat, { msg = msg, channel = channel }) end
C_ChatInfo = {
    RegisterAddonMessagePrefix = function() return true end,
    SendAddonMessage = function(prefix, msg, channel) table.insert(M.addonMsgs, { prefix = prefix, msg = msg, channel = channel }) end,
}
function PlaySound(id) table.insert(M.sounds, id) end
function PlaySoundFile() return false end
function Screenshot() M.screenshots = M.screenshots + 1 end
C_Spell = {
    GetSpellName = function(id) return "Spell " .. id end,
    GetSpellTexture = function() return 134400 end,
}
C_Item = { GetItemQualityByID = function(link) local q = link:match("|cnIQ(%d+):"); return q and tonumber(q) or nil end }
C_AddOns = { GetAddOnMetadata = function() return "1.0.0" end }
C_CreatureInfo = { GetRaceInfo = function() return nil end }
SOUNDKIT = { READY_CHECK = 8960, RAID_WARNING = 8959 }
function CreateColor(r, g, b, a) return { r = r, g = g, b = b, a = a } end
RAID_CLASS_COLORS = setmetatable({}, { __index = function() return { r = 0.8, g = 0.8, b = 0.8 } end })
CLASS_ICON_TCOORDS = setmetatable({}, { __index = function() return { 0, 0.25, 0, 0.25 } end })
SlashCmdList = {}
Settings = {
    RegisterCanvasLayoutCategory = function(frame, name) return { GetID = function() return 1 end, name = name } end,
    RegisterAddOnCategory = function() end,
}

LOOT_ITEM = "%s receives loot: %s."
LOOT_ITEM_MULTIPLE = "%s receives loot: %sx%d."
LOOT_ITEM_SELF = "You receive loot: %s."
LOOT_ITEM_SELF_MULTIPLE = "You receive loot: %sx%d."
LOOT_ROLL_NEED = "%s has selected Need for: %s"
LOOT_ROLL_GREED = "%s has selected Greed for: %s"
LOOT_ROLL_PASSED = "%s passed on: %s"
LOOT_ROLL_NEED_SELF = "You have selected Need for: %s"
LOOT_ROLL_GREED_SELF = "You have selected Greed for: %s"
LOOT_ROLL_PASSED_SELF = "You passed on: %s"

-- ------------------------------------------------------------------ helpers for the tests
-- A five-player group: you (a rogue), a tank, a healer, a mage and a hunter.
function MOCK.Party(n)
    M.units = {
        player = { name = "Rose Laine", guid = "Player-1", class = "ROGUE", race = "Human", sex = 3, level = 60, guild = M.guild },
        party1 = { name = "Brannoc Ironhelm", guid = "Player-2", class = "WARRIOR", race = "Dwarf", sex = 2, level = 60, role = "TANK", guild = M.guild, leader = true },
        party2 = { name = "Selene Duskwhisper", guid = "Player-3", class = "PRIEST", race = "NightElf", sex = 3, level = 60, role = "HEALER", guild = M.guild },
        party3 = { name = "Pip Cogsworth", guid = "Player-4", class = "MAGE", race = "Gnome", sex = 3, level = 59 },
        party4 = { name = "Elora Brightwater", guid = "Player-5", class = "HUNTER", race = "Human", sex = 3, level = 60, visible = false },
    }
    M.friends = { ["Player-4"] = true }
    n = n or 5
    for i = n, 4 do M.units["party" .. i] = nil end
    M.numGroup = n
    M.raid = false
end

local nextSession = 1
function MOCK.ResetMeter() M.sessions = {}; nextSession = 1 end
-- A fight in the meter: data = { dmg = {name = amount}, heal = ..., deaths = {name = seconds} }, spells = { dmg = {name = {{id, amt, over, pet}}} }
function MOCK.Fight(name, dur, data, spells)
    local s = { id = nextSession, name = name, dur = dur, spells = spells }
    nextSession = nextSession + 1
    for k, v in pairs(data or {}) do s[k] = v end
    table.insert(M.sessions, s)
    return s
end
