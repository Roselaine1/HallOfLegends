-- Hall of Legends — Play of the Dungeon.
--
-- Every fight of the run is searched for standout moments: carrying a pull, a damage burst far
-- above the group's usual, one huge spell, keeping everyone alive through the hardest-hitting
-- fight, tanking it without falling, a string of interrupts, or finishing a boss with allies
-- down. Boss fights count more, the last boss most of all, wipes less. The best moment is the
-- Play of the Dungeon; the best moment of three other players become the highlight cards.

local _, ns = ...
local P = {}
ns.PotG = P

local function Sum(t) return ns.Meter.Sum(t or {}) end

local function TopSpells(p, who)
    local sp = p.spells and p.spells[who]
    if not (sp and sp.list) then return nil end
    local out = {}
    for i = 1, math.min(5, #sp.list) do out[i] = { id = sp.list[i].id, amt = sp.list[i].amt } end
    return out
end

local function PvECandidates(ctx)
    local run, out = ctx.run, {}
    local Median = ns.Awards.Median
    local dpsList, topList, takenList = {}, {}, {}
    for _, p in ipairs(run.pulls) do
        local dur = p.dur or 0
        for who, d in pairs(p.dmg or {}) do
            if d > 0 and dur >= 8 then dpsList[#dpsList + 1] = (p.aps and p.aps[who]) or d / dur end
        end
        for _, sp in pairs(p.spells or {}) do
            if sp.list and sp.list[1] then topList[#topList + 1] = sp.list[1].amt end
        end
        local tt = Sum(p.taken)
        if tt > 0 then takenList[#takenList + 1] = tt end
    end
    local medianDps, medianTop = Median(dpsList), Median(topList)
    local avgTaken = 0
    for _, v in ipairs(takenList) do avgTaken = avgTaken + v end
    avgTaken = #takenList > 0 and avgTaken / #takenList or 0

    local trash = 0
    for i, p in ipairs(run.pulls) do
        if not p.boss then trash = trash + 1 end
        local where = { boss = p.boss, trash = (not p.boss) and trash or nil, final = p.final, success = p.success,
                        dur = p.dur, sid = p.sid, pull = i }
        local w = 1
        if p.boss then w = 1.5 end
        if p.final then w = 2 end
        if p.success == false or p.wipe then w = w * 0.6 end
        local td, th, tt = Sum(p.dmg), Sum(p.heal), Sum(p.taken)
        local present, n, nDead = {}, 0, 0
        for _, key in ipairs({ "dmg", "heal", "taken" }) do
            for who in pairs(p[key] or {}) do if not present[who] then present[who] = true; n = n + 1 end end
        end
        for _ in pairs(p.deaths or {}) do nDead = nDead + 1 end
        local function Add(who, kind, score, vals, spells, key)
            out[#out + 1] = { name = who, kind = kind, score = score * w, vals = vals, where = where,
                              spells = spells, spellKey = key or "dmg",
                              dmg = p.dmg[who], heal = p.heal[who], taken = p.taken[who],
                              share = td > 0 and (p.dmg[who] or 0) / td or 0, groupDmg = td }
        end
        local dur = p.dur or 0
        local tops = {}
        for _, sp in pairs(p.spells or {}) do
            if sp.list and sp.list[1] then tops[#tops + 1] = sp.list[1].amt end
        end
        local medianPullTop = #tops >= 3 and Median(tops) or 0
        for who, d in pairs(p.dmg or {}) do
            if td > 0 and n >= 3 then
                -- how many "fair shares" of the damage they did: 2+ is carrying (40% in a party of five)
                local share = d / td
                local fair = share * n
                if fair >= 2 then Add(who, "carry", (fair - 1.5) * 0.8, { share }, TopSpells(p, who)) end
            end
            local dps = (p.aps and p.aps[who]) or (dur > 0 and d / dur) or 0
            if dur >= 8 and medianDps > 0 then
                local r = dps / medianDps
                if r >= 1.8 then Add(who, "burst", (r - 1) * 0.8, { dps, r }, TopSpells(p, who)) end
            end
            local sp = p.spells and p.spells[who]
            local top = sp and sp.list and sp.list[1]
            if top and medianPullTop > 0 and medianTop > 0 then
                -- one spell far above everyone else's best spell in the same fight, and big for the run
                local r = top.amt / medianPullTop
                if r >= 2 and top.amt >= medianTop then Add(who, "heavy", (r - 1.2) * 0.5, { top.amt, top.id }, TopSpells(p, who)) end
            end
        end
        if th > 0 and avgTaken > 0 and tt >= avgTaken * 1.3 and nDead <= 1 then
            for who, h in pairs(p.heal or {}) do
                local share = h / th
                if share >= 0.5 and ctx.role[who] == "HEALER" then
                    Add(who, "lifesaver", (tt / avgTaken - 0.8) * 1.2 * share, { h }, nil, "heal")
                end
            end
        end
        if tt > 0 and avgTaken > 0 and tt >= avgTaken * 1.3 then
            for who, t in pairs(p.taken or {}) do
                if ctx.role[who] == "TANK" and t / tt >= 0.5 and not (p.deaths and p.deaths[who]) then
                    Add(who, "wall", (tt / avgTaken - 0.8) * (t / tt) * 1.5, { t }, nil, "taken")
                end
            end
        end
        for who, k in pairs(p.int or {}) do
            if k >= 3 then Add(who, "shutdown", k * 0.25, { k }, nil, "int") end
        end
        if p.success == true and n >= 2 and nDead >= math.max(1, math.floor(n / 3)) then
            for who in pairs(present) do
                if not (p.deaths and p.deaths[who]) then
                    local share = math.max(td > 0 and (p.dmg[who] or 0) / td or 0, th > 0 and (p.heal[who] or 0) / th or 0)
                    if share >= 0.25 then
                        Add(who, "clutch", (0.6 + nDead * 0.3) * share * 2, { nDead }, TopSpells(p, who))
                    end
                end
            end
        end
    end
    return out
end

local function PvPCandidates(ctx)
    local out = {}
    local team = ctx.run.pvp and ctx.run.pvp.team or {}
    local tk, th, td = ctx.total.kb or 0, ctx.total.heal or 0, ctx.total.dmg or 0
    for _, who in ipairs(ctx.names) do
        local row = team[who] or {}
        local where = { pvp = true }
        local function Add(kind, score, vals)
            out[#out + 1] = { name = who, kind = kind, score = score, vals = vals, where = where,
                              dmg = row.dmg, heal = row.heal, share = td > 0 and (row.dmg or 0) / td or 0 }
        end
        if (row.kb or 0) >= 3 then Add("pvp_kb", (row.kb / math.max(1, tk)) * 3 + row.kb * 0.05, { row.kb }) end
        local ob = ctx.objBest and ctx.objBest[who]
        if ob and (ob.value or 0) > 0 then Add("pvp_obj", 0.6 + (ob.value or 0) * 0.2, { ob.name, ob.value }) end
        if th > 0 and (row.heal or 0) / th >= 0.25 then Add("pvp_heal", (row.heal / th) * 2.5, { row.heal }) end
        if td > 0 and (row.dmg or 0) / td >= 0.2 then Add("pvp_dmg", (row.dmg / td) * 2.5, { row.dmg }) end
    end
    return out
end

-- The Play of the Dungeon and up to four highlight cards (one per player).
function P.Find(ctx)
    local list = ctx.kind == "pvp" and PvPCandidates(ctx) or PvECandidates(ctx)
    table.sort(list, function(a, b) return a.score > b.score end)
    local highlights, used, kinds = {}, {}, {}
    -- first a different kind of moment on each card, then anything
    for pass = 1, 2 do
        for _, c in ipairs(list) do
            if #highlights >= 4 then break end
            if not used[c.name] and (pass == 2 or not kinds[c.kind]) then
                used[c.name], kinds[c.kind] = true, true
                highlights[#highlights + 1] = c
            end
        end
    end
    table.sort(highlights, function(a, b) return a.score > b.score end)
    -- not enough standout moments: fill with the best of the rest
    if #highlights < math.min(4, #ctx.names) then
        local rest = {}
        for _, n in ipairs(ctx.names) do if not used[n] then rest[#rest + 1] = n end end
        local score = ctx.s.score or {}
        table.sort(rest, function(a, b) return (score[a] or 0) > (score[b] or 0) end)
        for _, n in ipairs(rest) do
            if #highlights >= 4 then break end
            highlights[#highlights + 1] = { name = n, kind = "best", score = 0, vals = ns.Awards.BestStat(ctx, n),
                                            where = { pvp = ctx.kind == "pvp" } }
        end
    end
    local potg = list[1]
    if not potg then return nil, highlights end
    -- the spells behind it, for kinds that aren't about damage (read now, while the fight is still in the meter)
    if potg.spellKey ~= "dmg" and potg.where and potg.where.sid then
        local p = ctx.run.players[potg.name]
        potg.spells = ns.Meter.PotGSpells(potg.where.sid, potg.spellKey, p and p.guid)
    end
    return potg, highlights
end

-- "Carried the pull: 48% of the group's damage"
function P.Headline(c, lang)
    if not c then return "" end
    local v = c.vals or {}
    local k = c.kind
    local L = function(key) return ns.L(key, lang) end
    if k == "carry" then return L("POTG_carry"):format(ns.Pct(v[1])) end
    if k == "burst" then return L("POTG_burst"):format(ns.Short(v[1]), string.format("%.1f", v[2] or 0)) end
    if k == "lifesaver" then return L("POTG_lifesaver"):format(ns.Short(v[1])) end
    if k == "wall" then return L("POTG_wall"):format(ns.Short(v[1])) end
    if k == "shutdown" then return L("POTG_shutdown"):format(v[1] or 0) end
    if k == "clutch" then return (v[1] == 1) and L("POTG_clutch_1") or L("POTG_clutch"):format(v[1] or 0) end
    if k == "heavy" then return L("POTG_heavy"):format(ns.Short(v[1])) .. " (" .. ns.SpellName(v[2]) .. ")" end
    if k == "pvp_kb" then return L("POTG_pvp_kb"):format(v[1] or 0) end
    if k == "pvp_obj" then return L("POTG_pvp_obj"):format(tostring(v[1] or "?"), v[2] or 0) end
    if k == "pvp_heal" then return L("POTG_pvp_heal"):format(ns.Short(v[1])) end
    if k == "pvp_dmg" then return L("POTG_pvp_dmg"):format(ns.Short(v[1])) end
    return ns.Awards.StatLine(v, lang or ns.Lang())
end

function P.KindName(c, lang)
    if not c then return "" end
    if c.kind == "best" then return lang == "es" and "Buen Papel" or "Solid Showing" end
    return ns.L("KIND_" .. tostring(c.kind), lang)
end

-- "on Edwin VanCleef" / "on trash pull #12"
function P.Where(c, lang)
    local w = c and c.where
    if not w or w.pvp then return "" end
    if w.boss then return ns.L("ON_BOSS", lang):format(w.boss) end
    if w.trash then return ns.L("ON_TRASH", lang):format(w.trash) end
    return ""
end
