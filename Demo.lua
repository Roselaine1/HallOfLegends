-- Hall of Legends — /legends test: a made-up run to see the whole show without a group.
--   /legends test        a dungeon (you and four invented players)
--   /legends test raid   a 20-player raid
--   /legends test pvp    a battleground
-- Demo runs are never saved to your history or the Hall of Fame.

local _, ns = ...
local D = {}
ns.Demo = D

local FIRST = { "Brannoc", "Selene", "Pip", "Elora", "Moktar", "Vashti", "Rakaza", "Brakka", "Tamsin", "Orrin",
    "Lyra", "Galen", "Mira", "Thane", "Isolde", "Korrin", "Nessa", "Dorian", "Yara", "Bram", "Wren", "Cassia",
    "Fenwick", "Ilsa", "Joss", "Kael", "Marta", "Nym", "Osric", "Petra", "Quill", "Rhea", "Sorrel", "Tobin" }
local LAST = { "Ironhelm", "Duskwhisper", "Cogsworth", "Brightwater", "Grimfang", "Shadowmend", "Swiftspear",
    "Thunderhoof", "Ashvale", "Stormbrook", "Emberlight", "Frostmantle", "Hollowell", "Mossbeard", "Ravenholt",
    "Silverleaf", "Stonefist", "Wildmane", "Goldvein", "Nightbloom", "Copperkettle", "Deepforge" }

local SPELLS = {
    ROGUE = { 1329, 6603, 8680, 2098, 1943, 703 }, WARRIOR = { 6603, 23922, 6572, 78, 845, 6343 },
    MAGE = { 133, 116, 2136, 2948, 10, 1449 }, PRIEST = { 585, 589, 8092, 15407 },
    HUNTER = { 75, 3044, 2643, 19434, 1978, 17253 }, WARLOCK = { 686, 172, 348, 980 },
    DRUID = { 5176, 8921, 6603 }, SHAMAN = { 403, 8042, 8050, 6603 }, PALADIN = { 6603, 20271, 26573, 35395 },
}
local INTERRUPTER = { ROGUE = true, WARRIOR = true, MAGE = true, SHAMAN = true }
local ALLIANCE = { { "WARRIOR", "Dwarf", 2 }, { "PRIEST", "NightElf", 3 }, { "MAGE", "Gnome", 3 }, { "HUNTER", "Human", 2 },
    { "PALADIN", "Human", 3 }, { "ROGUE", "Human", 2 }, { "WARLOCK", "Gnome", 2 }, { "DRUID", "NightElf", 2 } }
local HORDE = { { "WARRIOR", "Tauren", 2 }, { "PRIEST", "Scourge", 3 }, { "WARLOCK", "Orc", 2 }, { "HUNTER", "Troll", 3 },
    { "SHAMAN", "Orc", 3 }, { "ROGUE", "Scourge", 2 }, { "MAGE", "Troll", 2 }, { "DRUID", "Tauren", 3 } }

local function R(a, b) return a + math.random() * (b - a) end

local function Names(n, me)
    local out, used = {}, { [me] = true }
    while #out < n do
        local name = FIRST[math.random(#FIRST)] .. " " .. LAST[math.random(#LAST)]
        if not used[name] then used[name] = true; out[#out + 1] = name end
    end
    return out
end

local function Me()
    local name = ns.PlayerName()
    local _, class = ns.Call(UnitClass, "player")
    local _, race = ns.Call(UnitRace, "player")
    local faction = ns.Call(UnitFactionGroup, "player")
    return { name = name, class = class or "ROGUE", race = race or "Human", sex = ns.Call(UnitSex, "player") or 2,
             level = ns.Call(UnitLevel, "player") or 60, isMe = true, guild = true, faction = faction or "Alliance" }
end

local function Roster(size)
    local me = Me()
    local pool = me.faction == "Horde" and HORDE or ALLIANCE
    local names = Names(size - 1, me.name)
    local players, order = { [me.name] = me }, { me.name }
    for i, name in ipairs(names) do
        local t = pool[((i - 1) % #pool) + 1]
        local p = { name = name, class = t[1], race = t[2], sex = t[3], level = math.random(57, 60),
                    guild = math.random() < 0.6, friend = math.random() < 0.3 }
        if i == 1 then p.role = "TANK" elseif i == 2 then p.role = "HEALER" end
        if size > 5 and i <= 3 then p.role = "TANK" elseif size > 5 and i <= 7 then p.role = "HEALER" end
        players[name] = p
        order[#order + 1] = name
    end
    if size <= 5 then players[order[#order]].level = 54 end -- a lower-level friend along for the ride
    return players, order
end

local function Pull(run, i, boss, success, final)
    local p = { sid = i, dmg = {}, aps = {}, heal = {}, abs = {}, int = {}, disp = {}, taken = {}, avoid = {},
                deaths = {}, spells = {}, hasDeaths = true }
    p.dur = boss and R(80, 200) or R(18, 75)
    p.boss, p.success, p.final = boss, success, final
    local takenTotal = 0
    for name, pl in pairs(run.players) do
        local role = pl.role or "DAMAGER"
        local base = role == "TANK" and 280 or role == "HEALER" and 60 or 420
        if pl.isMe then base = base * 1.12 end
        if pl.level and pl.level < 56 then base = base * 0.85 end
        local dps = base * R(0.7, 1.35) * (boss and 1.1 or 1)
        local dmg = dps * p.dur
        p.dmg[name], p.aps[name] = dmg, dps
        local spells = SPELLS[pl.class] or { 6603 }
        local left, list, ids = dmg, {}, {}
        for k, id in ipairs(spells) do
            local share = (k == #spells) and 1 or R(0.25, 0.55)
            local amt = left * share
            left = left - amt
            list[#list + 1] = { id = id, amt = amt }
            ids[#ids + 1] = id
        end
        table.sort(list, function(a, b) return a.amt > b.amt end)
        local pet = pl.class == "HUNTER" and dmg * 0.22 or (pl.class == "WARLOCK" and dmg * 0.15 or 0)
        p.spells[name] = { list = list, n = #list, ids = ids, over = dmg * R(0.01, 0.06), pet = pet }
        local taken = (role == "TANK" and 900 or 140) * R(0.7, 1.4) * p.dur / 10
        p.taken[name] = taken
        takenTotal = takenTotal + taken
        if math.random() < 0.35 then p.avoid[name] = taken * R(0.05, 0.3) end
        if INTERRUPTER[pl.class] and math.random() < 0.6 then p.int[name] = math.random(1, boss and 5 or 3) end
    end
    for name, pl in pairs(run.players) do
        if pl.role == "HEALER" then
            p.heal[name] = takenTotal * R(0.25, 0.4)
            if pl.class == "PRIEST" then p.abs[name] = takenTotal * R(0.04, 0.1) end
            if math.random() < 0.5 then p.disp[name] = math.random(1, 4) end
        elseif pl.class == "ROGUE" or pl.class == "WARRIOR" then
            if math.random() < 0.3 then p.heal[name] = R(300, 1500) end -- bandages
        end
    end
    return p
end

local function Deaths(p, who, t)
    p.deaths[who] = { n = 1, t = t }
end

function D.Party()
    local players, order = Roster(5)
    local run = { v = 1, id = "demo-" .. tostring(ns.Now()), kind = "party", demo = true,
                  instance = "Blackrock Depths", started = ns.Now() - 52 * 60, ended = ns.Now(),
                  players = players, order = order, pulls = {}, bossKills = 0, wipes = 0,
                  chat = {}, chars = {}, emotes = {}, loot = {}, rare = {}, need = {}, greed = {}, pass = {},
                  dead = {}, afk = {}, offline = {}, deathsSeen = {} }
    local plan = { false, false, "Lord Roccor", false, false, "General Angerforge", "General Angerforge", false,
                   false, false, "Ambassador Flamelash", false, false, false, "Emperor Dagran Thaurissan" }
    local tank, healer, low = order[2], order[3], order[5]
    for i, boss in ipairs(plan) do
        local wipe = (i == 6)
        local final = (i == #plan)
        local success = nil
        if boss then success = not wipe end
        local p = Pull(run, i, boss or nil, success, final or nil)
        if wipe then
            run.wipes = run.wipes + 1
            for k, name in ipairs(order) do if name ~= order[1] then Deaths(p, name, 40 + k * 9) end end
        elseif boss then
            run.bossKills = run.bossKills + 1
        end
        if i == 4 then Deaths(p, low, 30) end
        if final then Deaths(p, low, 61); Deaths(p, order[4], 90) end
        if i == 9 then Deaths(p, low, 22) end
        run.pulls[#run.pulls + 1] = p
    end
    run.chat = { [order[1]] = 6, [healer] = 14, [tank] = 3, [order[4]] = 0, [low] = 8 }
    run.chars = { [order[1]] = 190, [healer] = 720, [tank] = 60, [low] = 260 }
    run.emotes = { [low] = 5, [healer] = 1 }
    run.loot = { [order[1]] = 7, [tank] = 4, [healer] = 3, [order[4]] = 9, [low] = 5 }
    run.rare = { [order[4]] = 2, [tank] = 1 }
    run.need = { [order[4]] = 5, [tank] = 1 }
    run.pass = { [healer] = 6, [order[1]] = 2 }
    run.dead = { [low] = 210, [order[4]] = 70, [tank] = 40, [healer] = 45 }
    run.afk = { [order[4]] = 140 }
    return run
end

function D.Raid()
    local players, order = Roster(20)
    local run = { v = 1, id = "demo-" .. tostring(ns.Now()), kind = "raid", demo = true,
                  instance = "Molten Core", started = ns.Now() - 150 * 60, ended = ns.Now(),
                  players = players, order = order, pulls = {}, bossKills = 0, wipes = 0,
                  chat = {}, chars = {}, emotes = {}, loot = {}, rare = {}, need = {}, greed = {}, pass = {},
                  dead = {}, afk = {}, offline = {}, deathsSeen = {} }
    local bosses = { "Lucifron", "Magmadar", "Gehennas", "Garr", "Baron Geddon", "Shazzrah", "Sulfuron Harbinger",
                     "Golemagg the Incinerator", "Majordomo Executus", "Ragnaros" }
    local i = 0
    for b, boss in ipairs(bosses) do
        for _ = 1, 2 do
            i = i + 1
            run.pulls[#run.pulls + 1] = Pull(run, i, nil)
        end
        i = i + 1
        local p = Pull(run, i, boss, true, b == #bosses or nil)
        run.bossKills = run.bossKills + 1
        if b == #bosses or b == 5 then
            for k = 1, (b == #bosses) and 6 or 2 do Deaths(p, order[(k * 3) % #order + 1], 20 + k * 11) end
        end
        run.pulls[#run.pulls + 1] = p
    end
    for k, name in ipairs(order) do
        run.chat[name] = math.random(0, 25)
        run.loot[name] = math.random(0, 6)
        if k % 4 == 0 then run.dead[name] = math.random(30, 400) end
        if k % 7 == 0 then run.afk[name] = math.random(60, 500) end
        if k % 5 == 0 then run.emotes[name] = math.random(1, 6) end
    end
    return run
end

function D.PvP()
    local players, order = Roster(15)
    local me = players[order[1]]
    local faction = me.faction == "Horde" and 0 or 1
    local team = {}
    local stats = { "Flags Captured", "Flags Returned" }
    for k, name in ipairs(order) do
        local pl = players[name]
        local healer = pl.role == "HEALER"
        team[name] = {
            name = name, class = pl.class, faction = faction,
            kb = healer and math.random(0, 2) or math.random(0, 12), hk = math.random(8, 40),
            deaths = math.random(0, 9), honor = math.random(400, 900),
            dmg = healer and math.random(8000, 20000) or math.random(20000, 90000),
            heal = healer and math.random(40000, 110000) or math.random(0, 6000),
            stats = { { name = stats[1], value = (k == 4) and 3 or (k == 6 and 1 or 0) },
                      { name = stats[2], value = math.random(0, 2) } },
        }
    end
    return { v = 1, id = "demo-" .. tostring(ns.Now()), kind = "pvp", demo = true,
             instance = "Warsong Gulch", started = ns.Now() - 19 * 60, ended = ns.Now(),
             players = players, order = order, pulls = {}, bossKills = 0, wipes = 0,
             pvp = { winner = faction, faction = faction, team = team } }
end

ns.Commands.test = function(rest)
    rest = (rest or ""):lower()
    local run = rest == "raid" and D.Raid() or rest == "pvp" and D.PvP() or D.Party()
    local result = ns.Results.Analyze(run)
    if not result then ns.Print("demo: nothing to show") return end
    result.demo = true
    ns.Results.Present(result)
end
ns.Commands.demo = ns.Commands.test
