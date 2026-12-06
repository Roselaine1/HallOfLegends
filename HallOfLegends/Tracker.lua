-- Hall of Legends — following a run from the first pull to the last boss.
--
-- A run starts when you enter a dungeon, raid or battleground. Each fight is copied out of
-- Blizzard's damage meter once it's over. Chat, emotes, loot rolls, time spent dead, AFK and
-- disconnected are counted on the side. The run ends:
--   * right after the last boss (see Bosses.lua),
--   * when the group leader types /legends end (everyone with the addon gets the stage),
--   * when you leave the instance after at least one boss kill (not while you're a ghost
--     running back), or
--   * when a battleground's scoreboard is final.
-- The run in progress is saved with your character, so a crash or /reload loses nothing.

local _, ns = ...
local Num, Str, Plain, Call = ns.Num, ns.Str, ns.Plain, ns.Call

local T = {}
ns.Tracker = T

local run            -- the run in progress
local ticker         -- once a second while a run is going
local finishPending  -- the run should end as soon as the fight is over
local doneHere       -- the instance whose run just ended: no new run until you leave it

local OUTSIDE_GRACE = 30        -- seconds alive outside the instance before the run counts as over
local STALE = 3 * 3600          -- a saved run older than this is closed quietly

function T.Current() return run end

local function Save()
    if ns.char then ns.char.live = run end
end

local function InCombat()
    if InCombatLockdown and InCombatLockdown() then return true end
    return Call(UnitAffectingCombat, "player") == true
end

local function InstanceInfo()
    local name, itype, _, _, _, _, _, iid = Call(GetInstanceInfo)
    return Str(name), Str(itype), Num(iid)
end

local function KindFor(itype)
    if itype == "party" then return "party" end
    if itype == "raid" then return "raid" end
    if itype == "pvp" or itype == "arena" then return "pvp" end
    return nil
end

local function Enabled(kind)
    local s = ns.S()
    if not s.enabled then return false end
    if kind == "party" then return s.dungeons end
    if kind == "raid" then return s.raids end
    if kind == "pvp" then return s.pvp end
    return false
end

local function Key(id) return run.epoch .. ":" .. id end

local function Add(t, who, n)
    t[who] = (t[who] or 0) + (n or 1)
end

-- ------------------------------------------------------------------ starting
local function NewRun(kind, name, iid)
    run = {
        v = 1, id = tostring(ns.Now()) .. "-" .. tostring(math.random(1000, 9999)),
        kind = kind, instance = name or "?", instanceID = iid,
        started = ns.Now(), last = ns.Now(),
        players = {}, order = {}, pulls = {}, sids = {}, ignore = {}, epoch = 1,
        killed = {}, bosses = {}, pendingBosses = {}, bossKills = 0, wipes = 0,
        chat = {}, chars = {}, emotes = {}, loot = {}, rare = {}, need = {}, greed = {}, pass = {},
        dead = {}, afk = {}, offline = {}, deathsSeen = {},
    }
    local list = ns.Meter.Sessions()
    if list then for _, s in ipairs(list) do run.ignore[Key(s.id)] = s.name or true end end
    ns.RefreshRoster(run)
    Save()
    T.StartTicker()
    ns.Fire("HOL_RUN_STARTED", run)
end

-- ------------------------------------------------------------------ once a second
local function Tick()
    if not run or run.kind == "pvp" then return end
    local now = GetTime and GetTime() or 0
    local dt = run.lastTick and math.max(0, math.min(5, now - run.lastTick)) or 1
    run.lastTick = now
    for _, unit in ipairs(ns.GroupUnits()) do
        local name = ns.UnitFullName(unit)
        local p = name and run.players[name]
        if p then
            local dead = Call(UnitIsDeadOrGhost, unit)
            if dead == true then
                Add(run.dead, name, dt)
                if not p.down then p.down = true; Add(run.deathsSeen, name) end
            elseif dead == false then
                p.down = nil
            end
            if Call(UnitIsAFK, unit) == true then Add(run.afk, name, dt) end
            if Call(UnitIsConnected, unit) == false then Add(run.offline, name, dt) end
        end
    end
end

function T.StartTicker()
    if ticker or not (C_Timer and C_Timer.NewTicker) then return end
    if run then run.lastTick = nil end
    ticker = C_Timer.NewTicker(1, function()
        local ok, err = pcall(Tick)
        if not ok and geterrorhandler then geterrorhandler()(err) end
    end)
end

function T.StopTicker()
    if ticker then ticker:Cancel(); ticker = nil end
end

-- ------------------------------------------------------------------ copying fights out of the meter
local function Empty(pull)
    local S = ns.Meter.Sum
    return S(pull.dmg) + S(pull.heal) + S(pull.taken) + S(pull.abs) == 0 and next(pull.deaths) == nil
end

-- Marks the fight each boss happened in: the one the meter named after the boss, otherwise
-- the newest fight once the boss is over.
local function TagBosses()
    local pending = run.pendingBosses
    local i = 1
    while pending[i] do
        local pb = pending[i]
        local idx
        if pb.name then
            local lname = pb.name:lower()
            for j = #run.pulls, 1, -1 do
                local p = run.pulls[j]
                if not p.boss and p.name and p.name:lower() == lname then idx = j break end
            end
        end
        if not idx and #run.pulls >= pb.after then
            local p = run.pulls[#run.pulls]
            if not p.boss then idx = #run.pulls end
        end
        if idx then
            local p = run.pulls[idx]
            p.boss, p.encounterID, p.success, p.final = pb.name or "?", pb.id, pb.success, pb.final or nil
            table.remove(pending, i)
        else
            i = i + 1
        end
    end
end

function T.Collect(refreshAll)
    if not run or run.kind == "pvp" or InCombat() then return end
    local list = ns.Meter.Sessions()
    if not list then return end
    local newest = list[#list] and list[#list].id
    local changed = false
    for _, s in ipairs(list) do
        local key = Key(s.id)
        local idx = run.sids[key]
        local old = idx and idx > 0 and run.pulls[idx] or nil
        local ign = run.ignore[key]
        -- the meter numbers its fights afresh after a relog: a known number with a different
        -- fight behind it means start new keys (and never overwrite what was copied)
        if (type(ign) == "string" and s.name and s.name ~= ign)
            or (old and not old.open and ((s.name and old.name and s.name ~= old.name)
                or (s.dur and old.dur and math.abs(s.dur - old.dur) > 1))) then
            run.epoch = run.epoch + 1
            return T.Collect(refreshAll)
        end
        if not ign and idx ~= 0 and (not old or old.open or refreshAll) then
            local pull = ns.Meter.Snapshot(s.id, run)
            if pull then
                pull.key, pull.name = key, s.name
                pull.dur = pull.dur or s.dur
                pull.t = old and old.t or ns.Now()
                pull.open = (s.id == newest and not refreshAll) or nil
                if old then
                    pull.boss, pull.encounterID, pull.success, pull.final = old.boss, old.encounterID, old.success, old.final
                    run.pulls[idx] = pull
                elseif Empty(pull) then
                    if not pull.open then run.sids[key] = 0 end
                else
                    run.pulls[#run.pulls + 1] = pull
                    run.sids[key] = #run.pulls
                end
                changed = true
            end
        end
    end
    TagBosses()
    if changed then run.last = ns.Now() end
    Save()
end

-- ------------------------------------------------------------------ ending
function T.Finish(reason, quiet)
    local r = run
    if not r then return end
    if r.kind ~= "pvp" then
        if InCombat() then
            finishPending = reason
            return
        end
        T.Collect(true)
    end
    run = nil
    finishPending = nil
    Save()
    T.StopTicker()
    if r.kind ~= "pvp" and r.reason ~= "left" and reason ~= "left" and reason ~= "switched" and reason ~= "stale" then
        doneHere = r.instanceID
    end
    r.ended = ns.Now()
    r.reason = reason
    r.ticking = nil
    ns.Fire("HOL_RUN_FINISHED", r, quiet)
end

-- Ends the run as soon as the fight is over (a few seconds after, to let loot and the meter settle).
function T.RequestFinish(reason)
    if not run then return false end
    if run.kind ~= "pvp" and InCombat() then
        finishPending = reason
        return true
    end
    local id = run.id
    ns.After(reason == "final" and 4 or 0.5, function()
        if run and run.id == id then T.Finish(reason) end
    end)
    return true
end

-- Throws away a run without a stage (for example leaving a battleground before it ends).
function T.Abandon()
    run = nil
    finishPending = nil
    Save()
    T.StopTicker()
    ns.Fire("HOL_RUN_ABANDONED")
end

local function HasContent(r)
    return (r.bossKills or 0) > 0 or #r.pulls >= 5 or r.pvp ~= nil
end

-- Outside the instance: wait (a ghost on a corpse run keeps the run going), then end it.
local function WatchOutside()
    if not run or not run.outsideSince then return end
    local now = ns.Now()
    if now - (run.last or now) > STALE then T.Finish("stale", true) return end
    local ghost = Call(UnitIsDeadOrGhost, "player") == true
    if ghost then
        run.aliveOutside = nil
    else
        run.aliveOutside = run.aliveOutside or now
        if now - run.aliveOutside >= OUTSIDE_GRACE then
            if HasContent(run) and ns.S().onLeave then
                T.RequestFinish("left")
            else
                T.Finish("left", true)
            end
            return
        end
    end
    local id = run.id
    ns.After(5, function() if run and run.id == id then WatchOutside() end end)
end

function T.CheckZone()
    local name, itype, iid = InstanceInfo()
    local kind = KindFor(itype)
    if run then
        if kind and run.kind == kind and (iid == nil or run.instanceID == nil or run.instanceID == iid) then
            run.outsideSince, run.aliveOutside = nil, nil
            if run.kind ~= "pvp" then T.StartTicker() end
            return
        end
        if kind then
            T.Finish("switched", true)
        elseif run.kind == "pvp" then
            if run.pvp then T.Finish("pvp") else T.Abandon() end
            return
        else
            if not run.outsideSince then
                run.outsideSince = ns.Now()
                WatchOutside()
            end
            return
        end
    end
    if not kind then doneHere = nil end
    if kind and kind ~= "pvp" and iid and iid == doneHere then return end -- still in the dungeon you just finished
    if kind and Enabled(kind) then NewRun(kind, name, iid) end
end

-- ------------------------------------------------------------------ battlegrounds
local function ScoreRow(i)
    if C_PvP and C_PvP.GetScoreInfo then
        local ok, info = pcall(C_PvP.GetScoreInfo, i)
        if not ok or ns.IsSecret(info) then return nil, true end
        if type(info) ~= "table" then return nil end
        local row = {
            name = Str(info.name), class = Str(info.classToken), raceName = Str(info.raceName),
            faction = Num(info.faction), kb = info.killingBlows, hk = info.honorableKills,
            deaths = info.deaths, honor = info.honorGained, dmg = info.damageDone, heal = info.healingDone,
            stats = {},
        }
        for _, f in ipairs({ "kb", "hk", "deaths", "honor", "dmg", "heal" }) do
            if ns.IsSecret(row[f]) then return nil, true end
            row[f] = Num(row[f]) or 0
        end
        if type(info.stats) == "table" then
            for _, st in ipairs(info.stats) do
                local v = st.pvpStatValue
                if ns.IsSecret(v) then return nil, true end
                if Str(st.name) then
                    row.stats[#row.stats + 1] = { name = Str(st.name), value = Num(v) or 0, icon = Str(st.iconName) }
                end
            end
        end
        return row
    end
    if GetBattlefieldScore then
        local ok, name, kb, hk, deaths, honor, faction, race, _, classToken, dmg, heal = pcall(GetBattlefieldScore, i)
        if not ok then return nil end
        for _, v in ipairs({ name, kb, hk, deaths, faction }) do if ns.IsSecret(v) then return nil, true end end
        return { name = Str(name), class = Str(classToken), raceName = Str(race), faction = Num(faction),
                 kb = Num(kb) or 0, hk = Num(hk) or 0, deaths = Num(deaths) or 0, honor = Num(honor) or 0,
                 dmg = Num(dmg) or 0, heal = Num(heal) or 0, stats = {} }
    end
    return nil
end

function T.TryScores()
    if not run then return false end
    local n = Num((Call(GetNumBattlefieldScores))) or 0
    if n == 0 then return false end
    local me = ns.PlayerName()
    local rows, mine = {}, nil
    for i = 1, n do
        local row, hidden = ScoreRow(i)
        if hidden then return false end
        if row and row.name then
            rows[#rows + 1] = row
            if row.name == me or (Ambiguate and Ambiguate(row.name, "none") == me) then mine = row end
        end
    end
    if not mine then return false end
    ns.RefreshRoster(run)
    local team = {}
    for _, row in ipairs(rows) do
        if row.faction == mine.faction then
            local who = ns.MatchPlayer(run, row.name) or row.name
            team[who] = row
            if not run.players[who] then
                run.players[who] = { name = who, class = row.class, raceName = row.raceName }
                run.order[#run.order + 1] = who
            end
            run.players[who].isMe = (row == mine) or run.players[who].isMe
        end
    end
    run.pvp = { winner = Num((Call(GetBattlefieldWinner))), faction = mine.faction, team = team }
    return true
end

function T.ReadScores(tries)
    if not run then return end
    if RequestBattlefieldScoreData then pcall(RequestBattlefieldScoreData) end
    local id = run.id
    ns.After(1.5, function()
        if not run or run.id ~= id then return end
        if T.TryScores() then
            T.Finish("pvp")
        elseif tries > 0 then
            T.ReadScores(tries - 1)
        else
            T.Finish("pvp", true)
        end
    end)
end

local function MatchOver()
    if not run or run.kind ~= "pvp" or run.pvpDone then return end
    local winner = Call(GetBattlefieldWinner)
    if winner == nil then return end
    run.pvpDone = true
    -- read the scoreboard straight away: many people leave the moment a battleground ends
    if T.TryScores() then T.Finish("pvp") else T.ReadScores(10) end
end

-- ------------------------------------------------------------------ chat, emotes and loot
local sent = {} -- lines this addon posted (not counted as chatter)
function ns.MarkSent(text) sent[text] = (GetTime and GetTime() or 0) end

local function OnChat(text, sender, _, _, _, _, _, _, _, _, _, guid)
    if not run then return end
    text, sender = Str(text), Str(sender)
    if not text or not sender or sent[text] then return end
    local who = ns.MatchPlayer(run, sender, Str(guid))
    if not who then return end
    Add(run.chat, who)
    Add(run.chars, who, #text)
end

local function OnEmote(text, sender)
    if not run then return end
    sender = Str(sender)
    local who = sender and ns.MatchPlayer(run, sender)
    if who then Add(run.emotes, who) end
end

-- Turns a game sentence like "%s receives loot: %s." into a pattern.
local function Pattern(fmt)
    if type(fmt) ~= "string" then return nil end
    local p = fmt:gsub("([%(%)%.%%%+%-%*%?%[%]%^%$])", "%%%1")
    p = p:gsub("%%%%%d%%%$s", "(.+)"):gsub("%%%%%d%%%$d", "(%%d+)")
    p = p:gsub("%%%%s", "(.+)"):gsub("%%%%d", "(%%d+)")
    return "^" .. p .. "$"
end
ns.LootPattern = Pattern

local LOOT -- built on first use (the game's sentences, in its language)
local function LootPatterns()
    if LOOT then return LOOT end
    LOOT = {}
    local function add(global, what, self)
        local p = Pattern(_G[global])
        if p then LOOT[#LOOT + 1] = { p = p, what = what, self = self } end
    end
    add("LOOT_ITEM_SELF_MULTIPLE", "loot", true)
    add("LOOT_ITEM_SELF", "loot", true)
    add("LOOT_ITEM_MULTIPLE", "loot")
    add("LOOT_ITEM", "loot")
    add("LOOT_ROLL_NEED_SELF", "need", true)
    add("LOOT_ROLL_GREED_SELF", "greed", true)
    add("LOOT_ROLL_PASSED_SELF", "pass", true)
    add("LOOT_ROLL_NEED", "need")
    add("LOOT_ROLL_GREED", "greed")
    add("LOOT_ROLL_PASSED", "pass")
    return LOOT
end

local HEX_QUALITY = { a335ee = 4, ["0070dd"] = 3, ff8000 = 5, e6cc80 = 6 }
local function Quality(link)
    if type(link) ~= "string" then return 0 end
    if C_Item and C_Item.GetItemQualityByID then
        local ok, q = pcall(C_Item.GetItemQualityByID, link)
        if ok and Num(q) then return q end
    end
    local q = link:match("|cnIQ(%d+):")
    if q then return tonumber(q) end
    local hex = link:match("|c%x%x(%x%x%x%x%x%x)")
    return hex and HEX_QUALITY[hex:lower()] or 0
end
ns.ItemQuality = Quality

local function OnLoot(text)
    if not run then return end
    text = Str(text)
    if not text then return end
    for _, e in ipairs(LootPatterns()) do
        local a, b = text:match(e.p)
        if a then
            local who, link
            if e.self then who, link = ns.PlayerName(), a else who, link = a, b end
            who = ns.MatchPlayer(run, who)
            if who then
                Add(run[e.what], who)
                if e.what == "loot" and Quality(link) >= 3 then Add(run.rare, who) end
            end
            return
        end
    end
end

-- ------------------------------------------------------------------ commands
function T.EndCommand()
    if not run then ns.Print(ns.L("NO_RUN")) return end
    local leader = not (IsInGroup and IsInGroup()) or Call(UnitIsGroupLeader, "player") == true
    if leader then
        if ns.Comm then ns.Comm.Send("END") end
    else
        ns.Print(ns.L("NOT_LEADER"))
    end
    if not T.RequestFinish("manual") then ns.Print(ns.L("NO_RUN")) end
    if InCombat() then ns.Print(ns.L("WAITING_COMBAT")) end
end

function T.Status()
    if not run then ns.Print(ns.L("STATUS_NONE")) else
        local n = 0
        for _ in pairs(run.players) do n = n + 1 end
        ns.Print(ns.L("STATUS_RUN"):format(run.instance, #run.pulls, run.bossKills, run.wipes, n,
            ns.Duration(ns.Now() - run.started)))
    end
    ns.Print(ns.L("STATUS_METER"):format(ns.Meter.Available() and ns.L("METER_OK") or ns.L("METER_OFF")))
end

-- ------------------------------------------------------------------ events
ns.On("HOL_LOADED", function()
    local live = ns.char.live
    if type(live) == "table" and live.v == 1 then
        if ns.Now() - (live.last or 0) > STALE then
            run = live
            T.Finish("stale", true)
        else
            run = live
        end
    end
end)

ns.On("PLAYER_ENTERING_WORLD", function() T.CheckZone() end)
ns.On("ZONE_CHANGED_NEW_AREA", function() T.CheckZone() end)

local roster = ns.Throttle(1, function() if run then ns.RefreshRoster(run) end end)
ns.On("GROUP_ROSTER_UPDATE", roster)

ns.On("PLAYER_REGEN_ENABLED", function()
    if not run then return end
    run.last = ns.Now()
    ns.After(1.5, function()
        T.Collect()
        if finishPending and run and not InCombat() then
            local why = finishPending
            finishPending = nil
            T.RequestFinish(why)
        end
    end)
end)

local meterUpdated = ns.Throttle(2, function() if run and not InCombat() then T.Collect() end end)
ns.On("DAMAGE_METER_COMBAT_SESSION_UPDATED", meterUpdated)
ns.On("DAMAGE_METER_RESET", function()
    if run then run.epoch = run.epoch + 1; Save() end
end)

ns.On("ENCOUNTER_START", function()
    if run and run.kind ~= "pvp" then run.encStart = ns.Now() end
end)

ns.On("ENCOUNTER_END", function(id, name, _, _, success)
    if not run or run.kind == "pvp" then return end
    id, name = Num(id), Str(name)
    local won = Plain(success) == 1 or Plain(success) == true
    if won then
        run.bossKills = run.bossKills + 1
        if id then run.killed[id] = true end
        if name then run.killed[name:lower()] = true end
    else
        run.wipes = run.wipes + 1
    end
    local final = won and ns.IsFinalBoss(id, name, run.killed) or false
    -- the boss fight is the next fight copied, unless it was already copied while it was going on
    -- (you died and dropped out of combat): then it's the newest one
    local last = run.pulls[#run.pulls]
    local after = #run.pulls + 1
    if last and last.open and not last.boss and run.encStart and (last.t or 0) >= run.encStart then after = #run.pulls end
    table.insert(run.pendingBosses, { id = id, name = name, success = won, final = final, after = after })
    run.bosses[#run.bosses + 1] = { id = id, name = name, success = won, t = ns.Now() }
    run.last = ns.Now()
    Save()
    ns.After(2, function() T.Collect() end)
    if final and ns.S().finalBoss then T.RequestFinish("final") end
end)

for _, e in ipairs({ "CHAT_MSG_PARTY", "CHAT_MSG_PARTY_LEADER", "CHAT_MSG_RAID", "CHAT_MSG_RAID_LEADER",
    "CHAT_MSG_RAID_WARNING", "CHAT_MSG_INSTANCE_CHAT", "CHAT_MSG_INSTANCE_CHAT_LEADER",
    "CHAT_MSG_SAY", "CHAT_MSG_YELL" }) do
    ns.On(e, OnChat)
end
ns.On("CHAT_MSG_TEXT_EMOTE", OnEmote)
ns.On("CHAT_MSG_EMOTE", OnEmote)
ns.On("CHAT_MSG_LOOT", OnLoot)

ns.On("UPDATE_BATTLEFIELD_SCORE", MatchOver)
ns.On("PVP_MATCH_COMPLETE", MatchOver)

ns.On("PLAYER_LOGOUT", Save)

ns.Commands["end"] = function() T.EndCommand() end
ns.Commands.status = function() T.Status() end
