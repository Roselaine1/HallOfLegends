-- Hall of Legends — turning a finished run into results, keeping them, and putting on the show.
--
-- History: the last runs (60 by default) with every award, the MVP, the Play of the Dungeon and
-- the votes. Hall of Fame: running totals per player across all your runs.

local _, ns = ...
local R = {}
ns.Results = R

local function Stat(ctx, stat, n) return (ctx.s[stat] and ctx.s[stat][n]) or 0 end

function R.Analyze(run)
    -- without the damage meter there's nothing fair to judge a dungeon or raid by
    if run.kind ~= "pvp" and #(run.pulls or {}) == 0 then return nil end
    local ctx = ns.Awards.Context(run)
    local need = math.max(2, ns.S().minGroup or 2)
    if not ctx.mvp or #ctx.names < need then return nil, ctx end
    local results = ns.Awards.Compute(ctx)
    local stage, mentions = ns.Awards.Assign(ctx, results)
    local potg, highlights = ns.PotG.Find(ctx)
    local players = {}
    for _, n in ipairs(ctx.names) do
        local p = run.players[n] or {}
        players[n] = {
            class = p.class, race = p.race, raceName = p.raceName, sex = p.sex, level = p.level,
            role = ctx.role[n], isMe = p.isMe or nil, guild = p.guild or nil, friend = p.friend or nil,
            dmg = Stat(ctx, "dmg", n), heal = Stat(ctx, "heal", n), taken = Stat(ctx, "taken", n),
            deaths = Stat(ctx, "deaths", n), score = Stat(ctx, "score", n),
            kb = ctx.kind == "pvp" and Stat(ctx, "kb", n) or nil, hk = ctx.kind == "pvp" and Stat(ctx, "hk", n) or nil,
        }
    end
    local names = {}
    for _, n in ipairs(ctx.names) do names[#names + 1] = n end
    table.sort(names, function(a, b) return players[a].score > players[b].score end)
    local awards = {}
    for _, r in ipairs(results) do awards[#awards + 1] = { id = r.id, winner = r.winner, args = r.args } end
    local finalBoss
    for _, p in ipairs(run.pulls or {}) do if p.final then finalBoss = p.boss end end
    local result = {
        id = run.id, kind = run.kind, instance = run.instance, started = run.started, ended = run.ended or ns.Now(),
        bossKills = run.bossKills or 0, wipes = run.wipes or 0, pulls = #(run.pulls or {}),
        players = players, names = names, mvp = ctx.mvp, stage = stage, mentions = mentions,
        awards = awards, potg = potg, highlights = highlights, votes = {}, demo = run.demo,
        finalBoss = finalBoss, reason = run.reason,
    }
    if run.kind == "pvp" and run.pvp then
        result.won = run.pvp.winner ~= nil and run.pvp.winner == run.pvp.faction
    end
    return result, ctx
end

-- ------------------------------------------------------------------ Hall of Fame
local function FameEntry(result, name)
    local fame = ns.db.fame
    local p = result.players[name] or {}
    local f = fame[name]
    if not f then
        f = { awards = {}, runs = 0, mvp = 0, potg = 0, votes = 0, glory = 0, shame = 0 }
        fame[name] = f
    end
    f.class = p.class or f.class
    f.race, f.sex = p.race or f.race, p.sex or f.sex
    if p.guild then f.guild = true end
    if p.friend then f.friend = true end
    if p.isMe then f.isMe = true end
    f.last = result.ended
    return f
end

local function CountAward(result, id, winner)
    local d = ns.Awards.DEFS[id]
    if not d then return end
    local f = FameEntry(result, winner)
    f.awards[id] = (f.awards[id] or 0) + 1
    if d.cat == "shame" then f.shame = f.shame + 1 else f.glory = f.glory + 1 end
end

function R.AddFame(result)
    for name in pairs(result.players) do
        local f = FameEntry(result, name)
        f.runs = f.runs + 1
    end
    if result.mvp then
        local f = FameEntry(result, result.mvp)
        f.mvp = f.mvp + 1
        CountAward(result, result.kind == "pvp" and "pvp_mvp" or "mvp", result.mvp)
    end
    if result.potg then
        local f = FameEntry(result, result.potg.name)
        f.potg = f.potg + 1
    end
    for _, a in ipairs(result.awards or {}) do CountAward(result, a.id, a.winner) end
    for _, e in ipairs(result.stage or {}) do
        local d = ns.Awards.DEFS[e.id]
        if d and d.fallback then CountAward(result, e.id, e.winner) end
    end
end

function R.Store(result)
    if result.demo then return end
    local h = ns.db.history
    table.insert(h, 1, result)
    while #h > (ns.S().historyMax or 60) do table.remove(h) end
    R.AddFame(result)
    ns.Fire("HOL_HISTORY_CHANGED")
end

function R.Delete(id)
    local h = ns.db.history
    for i = #h, 1, -1 do
        if h[i].id == id then table.remove(h, i) end
    end
    if ns.lastResult and ns.lastResult.id == id then ns.lastResult = nil end
    ns.Fire("HOL_HISTORY_CHANGED")
end

function R.Last()
    return ns.lastResult or (ns.db and ns.db.history[1])
end

-- ------------------------------------------------------------------ votes
-- Counts: { [name] = votes }, and the crowd favorite (most votes, at least one).
function R.VoteCounts(result)
    local counts, fav, best = {}, nil, 0
    for _, target in pairs(result and result.votes or {}) do
        counts[target] = (counts[target] or 0) + 1
        if counts[target] > best then best, fav = counts[target], target end
    end
    return counts, fav
end

-- A vote from someone in the group for one of the highlight cards of the run that just ended.
function R.AddVote(voter, target)
    local r = ns.lastResult
    if not r or not voter or not target then return end
    if ns.Now() - (r.ended or 0) > 20 * 60 then return end
    if not r.players[target] then return end
    local ok = false
    for _, h in ipairs(r.highlights or {}) do if h.name == target then ok = true break end end
    if not ok then return end
    local prev = r.votes[voter]
    if prev == target then return end
    r.votes[voter] = target
    if not r.demo and ns.db then
        local fame = ns.db.fame
        if prev and fame[prev] then fame[prev].votes = math.max(0, (fame[prev].votes or 0) - 1) end
        local f = FameEntry(r, target)
        f.votes = (f.votes or 0) + 1
    end
    ns.Fire("HOL_VOTES", r)
end

-- ------------------------------------------------------------------ the show
-- Play of the Dungeon first (if on), then the stage; the highlight cards open when the stage closes.
function R.Present(result, opts)
    opts = opts or {}
    if not result then ns.Print(ns.L("NOTHING_YET")) return end
    if not opts.replay then ns.lastResult = result end
    local s = ns.S()
    local function Stage()
        if ns.Stage then ns.Stage.Show(result, opts) end
        if not opts.replay and not result.demo and s.chat.auto and ns.Announce then ns.Announce.Post(result) end
    end
    if s.potg and result.potg and ns.PotGFX and not opts.skipPotG then
        ns.PotGFX.Play(result, Stage)
    else
        Stage()
    end
end

ns.On("HOL_RUN_FINISHED", function(run, quiet)
    local result = R.Analyze(run)
    if not result then
        if not quiet and #(run.pulls or {}) > 0 then ns.Print(ns.L("TOO_SMALL"):format(math.max(2, ns.S().minGroup or 2))) end
        return
    end
    R.Store(result)
    ns.lastResult = result
    if ns.Comm then ns.Comm.Hello() end
    if quiet then ns.Print(ns.L("RUN_SAVED")) return end
    R.Present(result)
end)

-- ------------------------------------------------------------------ commands
ns.Commands[""] = function()
    if ns.Journal then ns.Journal.Toggle() end
end
ns.Commands.stage = function()
    local r = R.Last()
    if not r then ns.Print(ns.L("NOTHING_YET")) return end
    if ns.Stage then ns.Stage.Show(r, { replay = true }) end
end
ns.Commands.potg = function()
    local r = R.Last()
    if not (r and r.potg) then ns.Print(ns.L("NOTHING_YET")) return end
    ns.PotGFX.Play(r, nil)
end
ns.Commands.cards = function()
    local r = R.Last()
    if not r then ns.Print(ns.L("NOTHING_YET")) return end
    ns.Cards.Show(r)
end
ns.Commands.post = function() ns.Announce.Post(R.Last()) end
ns.Commands.runs = function() if ns.Journal then ns.Journal.Show("runs") end end
ns.Commands.history = ns.Commands.runs
ns.Commands.fame = function() if ns.Journal then ns.Journal.Show("fame") end end
ns.Commands.config = function() if ns.Journal then ns.Journal.Show("settings") end end
ns.Commands.options = ns.Commands.config
ns.Commands.settings = ns.Commands.config
