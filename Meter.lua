-- Hall of Legends — reading Blizzard's built-in damage meter (C_DamageMeter).
--
-- Forever closes the combat log to addons, so every number here comes from the game's own
-- meter, one "session" per fight. During a fight its numbers are hidden from addons; after
-- the fight they can be read. Anything still hidden is simply tried again later.

local _, ns = ...
local Num, Str, IsSecret = ns.Num, ns.Str, ns.IsSecret

local M = {}
ns.Meter = M

local TYPE_NAMES = {
    dmg = "DamageDone", heal = "HealingDone", abs = "Absorbs", int = "Interrupts",
    disp = "Dispels", taken = "DamageTaken", avoid = "AvoidableDamageTaken", deaths = "Deaths",
}
local TYPE_FALLBACK = {
    DamageDone = 0, HealingDone = 2, Absorbs = 4, Interrupts = 5, Dispels = 6,
    DamageTaken = 7, AvoidableDamageTaken = 8, Deaths = 9,
}
M.KEYS = { "dmg", "heal", "abs", "int", "disp", "taken", "avoid", "deaths" }

function M.TypeID(key)
    local n = TYPE_NAMES[key]
    if not n then return nil end
    local e = Enum and Enum.DamageMeterType
    local v = e and e[n]
    if v == nil then v = TYPE_FALLBACK[n] end
    return v
end

function M.Available()
    local C = C_DamageMeter
    if not (C and C.GetAvailableCombatSessions and C.GetCombatSessionFromID) then return false end
    if C.IsDamageMeterAvailable then
        local ok, yes = pcall(C.IsDamageMeterAvailable)
        if ok and yes == false then return false end
    end
    return true
end

-- The meter's fights, oldest first: { {id=, name=, dur=}, ... }, or nil if they can't be read now.
function M.Sessions()
    if not M.Available() then return nil end
    local ok, list = pcall(C_DamageMeter.GetAvailableCombatSessions)
    if not ok or type(list) ~= "table" or IsSecret(list) then return nil end
    local out = {}
    for _, s in ipairs(list) do
        if type(s) == "table" then
            local id = Num(s.sessionID)
            if id then out[#out + 1] = { id = id, name = Str(s.name), dur = Num(s.durationSeconds) } end
        end
    end
    table.sort(out, function(a, b) return a.id < b.id end)
    return out
end

-- One kind of number for one fight: { [player] = {amt, aps, death, guid} }, total, duration.
-- Returns nil, "secret" while it's hidden, nil, "error" if this kind isn't supported.
function M.ReadType(sid, key, run)
    local t = M.TypeID(key)
    if t == nil then return nil, "error" end
    local ok, session = pcall(C_DamageMeter.GetCombatSessionFromID, sid, t)
    if not ok then return nil, "error" end
    if IsSecret(session) then return nil, "secret" end
    if type(session) ~= "table" then return nil, "error" end
    local sources = session.combatSources
    if IsSecret(sources) then return nil, "secret" end
    if type(sources) ~= "table" then return {}, Num(session.totalAmount), Num(session.durationSeconds) end
    local out = {}
    for _, src in ipairs(sources) do
        if type(src) == "table" then
            local name, guid = Str(src.name), Str(src.sourceGUID)
            if not name and not guid then return nil, "secret" end
            local who = ns.MatchPlayer(run, name, guid)
            if who then
                local amt = src.totalAmount
                if IsSecret(amt) then return nil, "secret" end
                amt = Num(amt) or 0
                local cur = out[who]
                if cur then
                    cur.amt = cur.amt + amt
                else
                    out[who] = { amt = amt, aps = Num(src.amountPerSecond), death = Num(src.deathTimeSeconds), guid = guid }
                end
            end
        end
    end
    return out, Num(session.totalAmount), Num(session.durationSeconds)
end

-- One player's spells in one fight, biggest first: { {id=, amt=, over=, pet=, avoid=}, ... }.
function M.Spells(sid, key, guid)
    local t = M.TypeID(key)
    if t == nil or not guid or not C_DamageMeter.GetCombatSessionSourceFromID then return nil end
    local ok, src = pcall(C_DamageMeter.GetCombatSessionSourceFromID, sid, t, guid)
    if not ok or IsSecret(src) or type(src) ~= "table" then return nil end
    local spells = src.combatSpells
    if IsSecret(spells) or type(spells) ~= "table" then return nil end
    local out = {}
    for _, s in ipairs(spells) do
        if type(s) == "table" then
            local id, amt = Num(s.spellID), Num(s.totalAmount)
            if id and amt and amt > 0 then
                local d = s.combatSpellDetails
                local pet = type(d) == "table" and not IsSecret(d) and d.isPet == true
                out[#out + 1] = { id = id, amt = amt, over = Num(s.overkillAmount) or 0, pet = pet or nil,
                                  avoid = (s.isAvoidable == true) or nil }
            end
        end
    end
    table.sort(out, function(a, b) return a.amt > b.amt end)
    return out
end

local function Sum(t)
    local s = 0
    for _, v in pairs(t) do s = s + v end
    return s
end
M.Sum = Sum

-- Everything about one fight, or nil + why (usually "secret": still in combat).
function M.Snapshot(sid, run)
    local pull = { sid = sid, dmg = {}, aps = {}, heal = {}, abs = {}, int = {}, disp = {},
                   taken = {}, avoid = {}, deaths = {}, spells = {} }
    local dmg, total, dur = M.ReadType(sid, "dmg", run)
    if not dmg then return nil, total end
    pull.dur = dur
    for who, v in pairs(dmg) do
        pull.dmg[who] = v.amt
        if v.aps then pull.aps[who] = v.aps end
    end
    for _, key in ipairs({ "heal", "abs", "int", "disp", "taken", "avoid" }) do
        local t, why = M.ReadType(sid, key, run)
        if not t and why == "secret" then return nil, "secret" end
        if t then for who, v in pairs(t) do if v.amt > 0 then pull[key][who] = v.amt end end end
    end
    local deaths, why = M.ReadType(sid, "deaths", run)
    if not deaths and why == "secret" then return nil, "secret" end
    if deaths then
        pull.hasDeaths = true
        for who, v in pairs(deaths) do
            if (v.amt or 0) > 0 or v.death then
                pull.deaths[who] = { n = math.max(1, math.floor(v.amt or 1)), t = v.death }
            end
        end
    end
    -- each damage dealer's spells: the top few, how many different ones, overkill and pet damage
    for who, amt in pairs(pull.dmg) do
        local p = run.players and run.players[who]
        local guid = (dmg[who] and dmg[who].guid) or (p and p.guid)
        if amt > 0 and guid then
            local list = M.Spells(sid, "dmg", guid)
            if list then
                local info = { list = {}, n = #list, over = 0, pet = 0, ids = {} }
                for i, s in ipairs(list) do
                    if i <= 6 then info.list[i] = { id = s.id, amt = s.amt } end
                    info.ids[i] = s.id
                    info.over = info.over + s.over
                    if s.pet then info.pet = info.pet + s.amt end
                end
                pull.spells[who] = info
            end
        end
    end
    pull.total = total or Sum(pull.dmg)
    return pull
end

-- The spells behind a Play of the Dungeon, read again for its own kind of number if the fight is
-- still in the meter (healing for a lifesaver, hits taken for the wall...).
function M.PotGSpells(sid, key, guid)
    if not (M.Available() and sid and guid) then return nil end
    local list = M.Spells(sid, key, guid)
    if not list then return nil end
    local out = {}
    for i = 1, math.min(5, #list) do out[i] = { id = list[i].id, amt = list[i].amt } end
    return out
end
