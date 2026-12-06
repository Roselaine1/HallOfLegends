-- Hall of Legends — the awards.
--
-- After a run, every fight copied from the damage meter is added up per player, together with
-- chat, emotes, loot, time dead, AFK and disconnects. Each award below picks its winner from
-- those totals. The stage then shows the MVP in the middle and the four most remarkable awards
-- around them (each player once, each award once). Roasts follow the kindness setting: by
-- default only guildmates, friends and you can be roasted; strangers only get glory.

local _, ns = ...

local A = {}
ns.Awards = A
local DEFS, ORDER = {}, {}
A.DEFS, A.ORDER = DEFS, ORDER

local function Def(d)
    DEFS[d.id] = d
    ORDER[#ORDER + 1] = d
    return d
end

-- ------------------------------------------------------------------ formatting
local STAT_LABEL = {
    dmg = { en = "damage", es = "de daño" }, heal = { en = "healing", es = "de sanación" },
    taken = { en = "damage taken", es = "de daño recibido" }, int = { en = "interrupts", es = "interrupciones" },
    abs = { en = "absorbed", es = "absorbido" }, disp = { en = "dispels", es = "disipaciones" },
    chat = { en = "messages", es = "mensajes" }, loot = { en = "items looted", es = "objetos saqueados" },
    kb = { en = "killing blows", es = "golpes de gracia" }, hk = { en = "honorable kills", es = "muertes con honor" },
}

function ns.SpellName(id)
    id = tonumber(id)
    if not id then return "?" end
    if C_Spell and C_Spell.GetSpellName then
        local ok, n = pcall(C_Spell.GetSpellName, id)
        if ok and ns.Str(n) then return n end
    end
    if GetSpellInfo then
        local ok, n = pcall(GetSpellInfo, id)
        if ok and ns.Str(n) then return n end
    end
    return "#" .. id
end

function ns.SpellIcon(id)
    id = tonumber(id)
    if not id then return nil end
    if C_Spell and C_Spell.GetSpellTexture then
        local ok, t = pcall(C_Spell.GetSpellTexture, id)
        if ok and ns.Plain(t) then return t end
    end
    if GetSpellTexture then
        local ok, t = pcall(GetSpellTexture, id)
        if ok and ns.Plain(t) then return t end
    end
    return "Interface\\Icons\\INV_Misc_QuestionMark"
end

local function Value(v, t, lang)
    if t == "num" then return ns.Short(v) end
    if t == "int" then return tostring(math.floor((tonumber(v) or 0) + 0.5)) end
    if t == "time" then return ns.Duration(v) end
    if t == "pct" then return ns.Pct(v) end
    if t == "x" then return string.format("%.1f", tonumber(v) or 0) end
    if t == "spell" then return ns.SpellName(v) end
    return tostring(v or "")
end
A.Value = Value

function A.Name(id, lang)
    local d = DEFS[id]
    if not d then return tostring(id) end
    return d.name[lang or ns.Lang()] or d.name.en
end

function A.Detail(id, args, lang)
    lang = lang or ns.Lang()
    local d = DEFS[id]
    if not d then return "" end
    args = args or {}
    if d.detail then return d.detail(args, lang) end
    local vals = {}
    for i, t in ipairs(d.types or {}) do vals[i] = Value(args[i], t, lang) end
    local desc = d.desc
    local n = tonumber(args[1])
    if n == 0 and d.desc0 then desc = d.desc0 elseif n == 1 and d.desc1 then desc = d.desc1 end
    local ok, s = pcall(string.format, desc[lang] or desc.en, unpack(vals))
    return ok and s or ""
end

-- Just the number, for short chat lines.
function A.ShortValue(id, args)
    local d = DEFS[id]
    if not d or not args then return "" end
    if d.short then return d.short(args) end
    local t = d.types and d.types[1]
    if not t or t == "spell" then return "" end
    return Value(args[1], t, "en")
end

local function StatLine(args, lang)
    local key, v = args[1], args[2]
    local lab = STAT_LABEL[key]
    if not lab then return ns.Short(v) end
    local n = (key == "int" or key == "disp" or key == "chat" or key == "loot" or key == "kb" or key == "hk")
        and tostring(math.floor(v or 0)) or ns.Short(v)
    return n .. " " .. (lab[lang] or lab.en)
end
A.StatLine = StatLine

-- ------------------------------------------------------------------ picking winners
-- Best value of a stat among the players a filter allows: winner, best, second best.
local function Best(ctx, stat, filter, low)
    local t = ctx.s[stat] or {}
    local w, v1, v2
    for _, n in ipairs(ctx.names) do
        if not filter or filter(ctx, n) then
            local v = t[n] or 0
            if v1 == nil or (low and v < v1) or (not low and v > v1) then
                if v1 ~= nil then v2 = v1 end
                w, v1 = n, v
            elseif v2 == nil or (low and v < v2) or (not low and v > v2) then
                v2 = v
            end
        end
    end
    return w, v1, v2
end
A.Best = Best

local function MaxAward(d, stat, o)
    o = o or {}
    d.pick = function(ctx)
        if o.need and not o.need(ctx) then return end
        local w, v1, v2 = Best(ctx, stat, o.filter, false)
        if not w then return end
        local min = o.min or 0
        if type(min) == "function" then min = min(ctx) end
        if v1 <= min then return end
        if v2 and v2 >= v1 then return end -- a tie isn't remarkable
        local n = v2 and (v1 - v2) / math.max(v1, 1e-9) or 0.4 -- alone in the running: less remarkable
        return w, n, o.args and o.args(ctx, w, v1) or { v1 }
    end
    return Def(d)
end

local function MinAward(d, stat, o)
    o = o or {}
    d.pick = function(ctx)
        if o.need and not o.need(ctx) then return end
        local w, v1, v2 = Best(ctx, stat, o.filter, true)
        if not w or (v2 == nil and not o.solo) then return end
        if v2 and v2 <= v1 then return end
        local n = v2 and (v2 - v1) / math.max(math.abs(v2), 1e-9) or 0.4
        return w, n, o.args and o.args(ctx, w, v1) or { v1 }
    end
    return Def(d)
end

local function Role(ctx, n) return ctx.role[n] end
local function Stat(ctx, stat, n) return (ctx.s[stat] and ctx.s[stat][n]) or 0 end
local function IsDps(ctx, n) return ctx.role[n] == "DAMAGER" end
local function NotTank(ctx, n) return ctx.role[n] ~= "TANK" end
local function Present(ctx, n) return Stat(ctx, "active", n) >= math.max(1, ctx.maxActive * 0.6) end

-- ------------------------------------------------------------------ the MVP
Def({ id = "mvp", cat = "glory", icon = "Interface\\Icons\\INV_Crown_02", anim = 68,
    name = { en = "MVP", es = "MVP" },
    detail = function(args, lang)
        local kind, v, amt = args[1], args[2], args[3]
        local key = kind == "heal" and "MVP_heal" or kind == "tank" and "MVP_tank" or "MVP_dmg"
        if amt then return ns.L(key .. "_amt", lang):format(ns.Short(amt), ns.Pct(v)) end
        return ns.L(key, lang):format(ns.Pct(v))
    end,
    short = function(args) return ns.Pct(args[2]) end,
})

Def({ id = "pvp_mvp", cat = "glory", icon = "Interface\\Icons\\INV_Crown_02", anim = 68, pvp = true,
    name = { en = "MVP", es = "MVP" },
    detail = function(args, lang) return ns.L("MVP_pvp", lang):format(args[1] or 0, args[2] or 0) end,
    short = function(args) return tostring(args[1] or 0) end,
})

-- ------------------------------------------------------------------ glory
MaxAward({ id = "boss_slayer", cat = "glory", icon = "Interface\\Icons\\INV_Misc_Head_Dragon_01", anim = 55,
    name = { en = "Boss Slayer", es = "Matajefes" },
    desc = { en = "%s damage to bosses", es = "%s de daño a jefes" }, types = { "num" } }, "bossDmg")

MaxAward({ id = "trash_compactor", cat = "glory", icon = "Interface\\Icons\\Ability_Warrior_Cleave", anim = 82,
    name = { en = "Trash Compactor", es = "Trituradora de Basura" },
    desc = { en = "%s damage on trash", es = "%s de daño a la basura" }, types = { "num" } }, "trashDmg")

MaxAward({ id = "big_bang", cat = "glory", icon = "Interface\\Icons\\Spell_Fire_SelfDestruct", anim = 74,
    name = { en = "Big Bang", es = "Big Bang" },
    desc = { en = "%s DPS in a single fight", es = "%s de DPS en una sola pelea" }, types = { "num" } }, "burst")

MaxAward({ id = "heavy_hitter", cat = "glory", icon = "Interface\\Icons\\Ability_Warrior_SavageBlow", anim = 82,
    name = { en = "Heavy Hitter", es = "Golpe Pesado" },
    desc = { en = "%s with %s in one fight", es = "%s con %s en una pelea" }, types = { "num", "spell" } },
    "heavy", { args = function(ctx, w, v) return { v, ctx.s.heavyId and ctx.s.heavyId[w] } end })

MaxAward({ id = "lifeline", cat = "glory", icon = "Interface\\Icons\\Spell_Holy_FlashHeal", anim = 66,
    name = { en = "Lifeline", es = "Salvavidas" },
    desc = { en = "%s healing", es = "%s de sanación" }, types = { "num" } }, "heal")

MaxAward({ id = "bubble_wrap", cat = "glory", icon = "Interface\\Icons\\Spell_Holy_PowerWordShield", anim = 66,
    name = { en = "Bubble Wrap", es = "Plástico de Burbujas" },
    desc = { en = "%s absorbed", es = "%s absorbido" }, types = { "num" } }, "abs")

MaxAward({ id = "the_wall", cat = "glory", icon = "Interface\\Icons\\INV_Shield_06", anim = 55,
    name = { en = "The Wall", es = "La Muralla" },
    desc = { en = "%s damage taken, and still standing", es = "%s de daño recibido, y sigue en pie" }, types = { "num" } },
    "taken", { filter = function(ctx, n) return Stat(ctx, "deaths", n) <= 1 end })

MaxAward({ id = "librarian", cat = "glory", icon = "Interface\\Icons\\Ability_Kick", anim = 84,
    name = { en = "The Librarian", es = "¡Silencio!" },
    desc = { en = "shushed %s casts", es = "calló %s hechizos" },
    desc1 = { en = "shushed %s cast", es = "calló %s hechizo" }, types = { "int" } }, "int")

MaxAward({ id = "cleanse", cat = "glory", icon = "Interface\\Icons\\Spell_Holy_DispelMagic", anim = 66,
    name = { en = "Cleanse Machine", es = "Máquina de Limpieza" },
    desc = { en = "%s dispels", es = "%s disipaciones" },
    desc1 = { en = "%s dispel", es = "%s disipación" }, types = { "int" } }, "disp")

MaxAward({ id = "unkillable", cat = "glory", icon = "Interface\\Icons\\Spell_Holy_DivineIntervention", anim = 82,
    name = { en = "Unkillable", es = "Inmortal" },
    desc = { en = "never died, took %s", es = "nunca murió, recibió %s" }, types = { "num" } },
    "taken", { filter = function(ctx, n) return Stat(ctx, "deaths", n) == 0 and NotTank(ctx, n) and Present(ctx, n) end,
               need = function(ctx) return ctx.anyDeaths end })

MaxAward({ id = "overkill", cat = "glory", icon = "Interface\\Icons\\Ability_Rogue_Eviscerate", anim = 70,
    name = { en = "Overkill", es = "Exceso de Fuerza" },
    desc = { en = "%s damage past dead", es = "%s de daño a enemigos ya muertos" }, types = { "num" } }, "overkill")

MaxAward({ id = "field_medic", cat = "glory", icon = "Interface\\Icons\\Spell_Holy_Heal", anim = 67,
    name = { en = "Field Medic", es = "Primeros Auxilios" },
    desc = { en = "%s healing without being the healer", es = "%s de sanación sin ser healer" }, types = { "num" } },
    "heal", { filter = function(ctx, n) return Role(ctx, n) ~= "HEALER" end,
              min = function(ctx) return math.max(200, (ctx.total.heal or 0) * 0.02) end })

MaxAward({ id = "moonlighter", cat = "glory", icon = "Interface\\Icons\\Spell_Holy_HolyBolt", anim = 82,
    name = { en = "Moonlighter", es = "Doble Turno" },
    desc = { en = "%s damage as the healer", es = "%s de daño siendo healer" }, types = { "num" } },
    "dmg", { filter = function(ctx, n) return Role(ctx, n) == "HEALER" end,
             min = function(ctx) return (ctx.avgDps or 0) * 0.25 end })

MaxAward({ id = "workhorse", cat = "glory", icon = "Interface\\Icons\\Ability_Warrior_EndlessRage", anim = 82,
    name = { en = "Workhorse", es = "Incansable" },
    desc = { en = "in on %s of %s fights", es = "presente en %s de %s peleas" }, types = { "int", "int" } },
    "active", { need = function(ctx) return ctx.nPulls >= 6 end, args = function(ctx, w, v) return { v, ctx.nPulls } end })

MinAward({ id = "metronome", cat = "glory", icon = "Interface\\Icons\\INV_Misc_PocketWatch_01", anim = 66,
    name = { en = "Metronome", es = "Metrónomo" },
    desc = { en = "the steadiest damage, fight after fight", es = "el daño más constante, pelea tras pelea" }, types = {} },
    "cv", { filter = function(ctx, n) return ctx.s.cv and ctx.s.cv[n] ~= nil end })

MaxAward({ id = "clutch", cat = "glory", icon = "Interface\\Icons\\Spell_Holy_SealOfSacrifice", anim = 74,
    name = { en = "Clutch", es = "Al Rescate" },
    desc = { en = "came through on boss kills with allies down", es = "respondió en jefes con aliados caídos" }, types = {} },
    "clutch")

MaxAward({ id = "last_breath", cat = "glory", icon = "Interface\\Icons\\Spell_Holy_Resurrection", anim = 55,
    name = { en = "Last One Standing", es = "Último Aliento" },
    desc = { en = "the last one up in %s wipes", es = "en pie hasta el final en %s wipes" },
    desc1 = { en = "the last one up in a wipe", es = "en pie hasta el final en un wipe" }, types = { "int" } },
    "lastStand")

MinAward({ id = "light_feet", cat = "glory", icon = "Interface\\Icons\\Ability_Rogue_Sprint", anim = 69,
    name = { en = "Light on Their Feet", es = "Pies Ligeros" },
    desc = { en = "the least avoidable damage taken", es = "el menor daño evitable recibido" }, types = {} },
    "avoid", { filter = Present, need = function(ctx) return (ctx.total.avoid or 0) > 0 end })

MaxAward({ id = "beast_master", cat = "glory", icon = "Interface\\Icons\\Ability_Hunter_BeastTaming", anim = 84,
    name = { en = "Beast Master", es = "Domabestias" },
    desc = { en = "%s pet damage", es = "%s de daño de mascota" }, types = { "num" } }, "pet")

MaxAward({ id = "lucky_charm", cat = "glory", icon = "Interface\\Icons\\INV_Misc_Coin_02", anim = 68,
    name = { en = "Lucky Charm", es = "Amuleto de la Suerte" },
    desc = { en = "%s blue or purple items", es = "%s objetos azules o morados" },
    desc1 = { en = "%s blue or purple item", es = "%s objeto azul o morado" }, types = { "int" } }, "rare")

MaxAward({ id = "big_heart", cat = "glory", icon = "Interface\\Icons\\INV_Misc_Ribbon_01", anim = 66,
    name = { en = "Big Heart", es = "Gran Corazón" },
    desc = { en = "passed on %s items", es = "pasó %s objetos" }, types = { "int" } }, "pass", { min = 1 })

MaxAward({ id = "swiss_army", cat = "glory", icon = "Interface\\Icons\\INV_Misc_Gear_01", anim = 84,
    name = { en = "Swiss Army Knife", es = "Navaja Suiza" },
    desc = { en = "kicks, dispels and shields: a bit of everything", es = "patadas, disipaciones y escudos: de todo un poco" },
    types = {} }, "utility", { min = 0.5 })

MaxAward({ id = "lionheart", cat = "glory", icon = "Interface\\Icons\\Ability_Warrior_BattleShout", anim = 74,
    name = { en = "Lionheart", es = "Corazón de León" },
    desc = { en = "the lowest level here, and still above-average damage", es = "el nivel más bajo, y aun así daño por encima de la media" },
    types = {} }, "underdog")

MaxAward({ id = "late_bloomer", cat = "glory", icon = "Interface\\Icons\\Spell_Fire_Fire", anim = 82,
    name = { en = "Late Bloomer", es = "Calentando Motores" },
    desc = { en = "damage up %s in the second half", es = "daño +%s en la segunda mitad" }, types = { "pct" } },
    "improve", { min = 0.25 })

-- ------------------------------------------------------------------ roasts
MaxAward({ id = "floor_inspector", cat = "shame", icon = "Interface\\Icons\\INV_Misc_Bone_HumanSkull_01", anim = 6,
    name = { en = "Floor Inspector", es = "Alfombra Humana" },
    desc = { en = "spent %s on the floor", es = "pasó %s en el suelo" }, types = { "time" } }, "dead", { min = 15 })

MaxAward({ id = "magnet", cat = "shame", icon = "Interface\\Icons\\Ability_Warrior_Charge", anim = 77,
    name = { en = "Magnet", es = "Imán" },
    desc = { en = "took %s without being the tank", es = "recibió %s sin ser el tanque" }, types = { "num" } },
    "taken", { filter = NotTank, min = function(ctx) return (ctx.total.taken or 0) * 0.15 end })

MaxAward({ id = "fire_enthusiast", cat = "shame", icon = "Interface\\Icons\\Spell_Fire_Fire", anim = 69,
    name = { en = "Fire Enthusiast", es = "Amante del Fuego" },
    desc = { en = "%s avoidable damage taken", es = "%s de daño evitable recibido" }, types = { "num" } }, "avoid")

MinAward({ id = "pacifist", cat = "shame", icon = "Interface\\Icons\\Spell_Nature_Sleep", anim = 72,
    name = { en = "Pacifist", es = "Pacifista" },
    desc = { en = "the gentlest damage dealer: %s", es = "el daño más amable: %s" }, types = { "num" } },
    "dmg", { filter = function(ctx, n) return IsDps(ctx, n) and Present(ctx, n) end,
             need = function(ctx) return ctx.nDps >= 2 end })

MaxAward({ id = "graveyard_run", cat = "shame", icon = "Interface\\Icons\\Spell_Shadow_RaiseDead", anim = 77,
    name = { en = "Graveyard Speedrun", es = "Rumbo al Cementerio" },
    desc = { en = "first to fall %s times", es = "%s veces la primera baja" },
    desc1 = { en = "the first to fall, once", es = "la primera baja, una vez" }, types = { "int" } }, "firstDeaths")

MaxAward({ id = "wipe_lord", cat = "shame", icon = "Interface\\Icons\\Spell_Shadow_DeathScream", anim = 72,
    name = { en = "Wipe Lord", es = "Coleccionista de Wipes" },
    desc = { en = "%s deaths in wipes", es = "%s muertes en wipes" },
    desc1 = { en = "%s death in a wipe", es = "%s muerte en un wipe" }, types = { "int" } }, "wipeDeaths", { min = 1 })

MaxAward({ id = "punching_bag", cat = "shame", icon = "Interface\\Icons\\Ability_Warrior_Sunder", anim = 77,
    name = { en = "Punching Bag", es = "Saco de Boxeo" },
    desc = { en = "died %s times", es = "murió %s veces" },
    desc1 = { en = "died once", es = "murió una vez" }, types = { "int" } }, "deaths", { min = 1 })

MaxAward({ id = "coffee_break", cat = "shame", icon = "Interface\\Icons\\INV_Drink_04", anim = 71,
    name = { en = "Coffee Break", es = "Pausa para el Café" },
    desc = { en = "%s away from the keyboard", es = "%s lejos del teclado" }, types = { "time" } }, "afk", { min = 60 })

MaxAward({ id = "lag_monster", cat = "shame", icon = "Interface\\Icons\\Spell_Shadow_Teleport", anim = 71,
    name = { en = "Lag Monster", es = "Monstruo del Lag" },
    desc = { en = "%s disconnected", es = "%s sin conexión" }, types = { "time" } }, "offline", { min = 30 })

MaxAward({ id = "need_everything", cat = "shame", icon = "Interface\\Icons\\INV_Misc_Bag_10", anim = 82,
    name = { en = "Need Everything", es = "¡Lo Necesito Todo!" },
    desc = { en = "rolled Need %s times", es = "tiró Need %s veces" }, types = { "int" } }, "need", { min = 2 })

MinAward({ id = "tourist", cat = "shame", icon = "Interface\\Icons\\INV_Misc_Map_01", anim = 67,
    name = { en = "Tourist", es = "Turista" },
    desc = { en = "here for the sights", es = "vino a ver el paisaje" }, types = {} },
    "score", { filter = function(ctx, n) return n ~= ctx.mvp end, need = function(ctx) return #ctx.names >= 3 end })

MaxAward({ id = "glass_cannon", cat = "shame", icon = "Interface\\Icons\\INV_Misc_Bomb_05", anim = 70,
    name = { en = "Glass Cannon", es = "Cañón de Cristal" },
    desc = { en = "top damage, and %s deaths", es = "daño de los mejores, y %s muertes" },
    desc1 = { en = "top damage, and a death", es = "daño de los mejores, y una muerte" }, types = { "int" } },
    "deaths", { filter = function(ctx, n) return ctx.dmgRank[n] and ctx.dmgRank[n] <= 2 end, min = 1 })

MinAward({ id = "peaked_early", cat = "shame", icon = "Interface\\Icons\\Spell_Nature_TimeStop", anim = 77,
    name = { en = "Peaked Early", es = "Se Desinfló" },
    desc = { en = "damage down %s in the second half", es = "daño -%s en la segunda mitad" }, types = { "pct" } },
    "improve", { filter = function(ctx, n) return ctx.s.improve and ctx.s.improve[n] and ctx.s.improve[n] <= -0.25 end,
                 solo = true, args = function(ctx, w, v) return { -v } end })

-- ------------------------------------------------------------------ just for fun
MaxAward({ id = "chatterbox", cat = "fun", icon = "Interface\\Icons\\INV_Misc_Note_01", anim = 60,
    name = { en = "Chatterbox", es = "Cotorra" },
    desc = { en = "%s messages", es = "%s mensajes" }, types = { "int" } }, "chat", { min = 4 })

MinAward({ id = "silent_type", cat = "fun", icon = "Interface\\Icons\\Ability_Stealth", anim = 83,
    name = { en = "Strong Silent Type", es = "Modo Silencio" },
    desc = { en = "%s messages all run", es = "%s mensajes en toda la partida" },
    desc1 = { en = "%s message all run", es = "%s mensaje en toda la partida" }, desc0 = { en = "not a single message all run", es = "ni un mensaje en toda la partida" }, types = { "int" } },
    "chat", { need = function(ctx) return (ctx.total.chat or 0) >= 4 end })

MaxAward({ id = "novelist", cat = "fun", icon = "Interface\\Icons\\INV_Misc_Book_09", anim = 60,
    name = { en = "Novelist", es = "Novelista" },
    desc = { en = "%s characters typed", es = "%s caracteres escritos" }, types = { "int" } }, "chars", { min = 250 })

MaxAward({ id = "drama_club", cat = "fun", icon = "Interface\\Icons\\Spell_Shadow_Charm", anim = 69,
    name = { en = "Drama Club", es = "Club de Teatro" },
    desc = { en = "%s emotes", es = "%s emotes" }, types = { "int" } }, "emotes", { min = 2 })

MaxAward({ id = "loot_goblin", cat = "fun", icon = "Interface\\Icons\\INV_Misc_Coin_01", anim = 68,
    name = { en = "Loot Goblin", es = "Goblin del Botín" },
    desc = { en = "%s items looted", es = "%s objetos saqueados" }, types = { "int" } }, "loot", { min = 3 })

MaxAward({ id = "one_trick", cat = "fun", icon = "Interface\\Icons\\Ability_Mount_RidingHorse", anim = 69,
    name = { en = "One-Trick Pony", es = "Poni de un Solo Truco" },
    desc = { en = "%s of their damage from %s", es = "%s de su daño con %s" }, types = { "pct", "spell" } },
    "topShare", { min = 0.5, args = function(ctx, w, v) return { v, ctx.s.topId and ctx.s.topId[w] } end })

MaxAward({ id = "button_masher", cat = "fun", icon = "Interface\\Icons\\INV_Gizmo_01", anim = 82,
    name = { en = "Button Masher", es = "Aporreabotones" },
    desc = { en = "%s different damage spells", es = "%s hechizos de daño distintos" }, types = { "int" } },
    "spells", { min = 5 })

-- ------------------------------------------------------------------ battlegrounds
local function PvP(d) d.pvp = true return d end
MaxAward(PvP({ id = "coup_de_grace", cat = "glory", icon = "Interface\\Icons\\Ability_Rogue_Eviscerate", anim = 74,
    name = { en = "Executioner", es = "Golpe de Gracia" },
    desc = { en = "%s killing blows", es = "%s golpes de gracia" },
    desc1 = { en = "%s killing blow", es = "%s golpe de gracia" }, types = { "int" } }), "kb")
MaxAward(PvP({ id = "bloodthirsty", cat = "glory", icon = "Interface\\Icons\\Ability_Racial_BloodRage", anim = 55,
    name = { en = "Bloodthirsty", es = "Sed de Sangre" },
    desc = { en = "%s honorable kills", es = "%s muertes con honor" },
    desc1 = { en = "%s honorable kill", es = "%s muerte con honor" }, types = { "int" } }), "hk")
MaxAward(PvP({ id = "warmonger", cat = "glory", icon = "Interface\\Icons\\Ability_Warrior_WarCry", anim = 82,
    name = { en = "Warmonger", es = "Belicista" },
    desc = { en = "%s damage", es = "%s de daño" }, types = { "num" } }), "dmg")
MaxAward(PvP({ id = "field_surgeon", cat = "glory", icon = "Interface\\Icons\\Spell_Holy_FlashHeal", anim = 66,
    name = { en = "Field Surgeon", es = "Cirugía de Campo" },
    desc = { en = "%s healing", es = "%s de sanación" }, types = { "num" } }), "heal")
MinAward(PvP({ id = "untouchable", cat = "glory", icon = "Interface\\Icons\\Spell_Holy_DivineIntervention", anim = 82,
    name = { en = "Untouchable", es = "Intocable" },
    desc = { en = "only %s deaths", es = "solo %s muertes" },
    desc1 = { en = "only %s death", es = "solo %s muerte" }, desc0 = { en = "never died", es = "nunca murió" }, types = { "int" } }), "deaths",
    { filter = function(ctx, n) return Stat(ctx, "hk", n) >= (ctx.medianHk or 0) and Stat(ctx, "hk", n) > 0 end })
MaxAward(PvP({ id = "objective_legend", cat = "glory", icon = "Interface\\Icons\\INV_BannerPVP_02", anim = 68,
    name = { en = "Objective Legend", es = "Leyenda del Objetivo" },
    detail = function(args) return string.format("%s: %s", tostring(args[2] or "?"), tostring(args[3] or 0)) end,
    short = function(args) return tostring(args[3] or 0) end }), "obj",
    { args = function(ctx, w, v) local b = ctx.objBest and ctx.objBest[w] or {}; return { v, b.name, b.value } end })
MaxAward(PvP({ id = "honor_roll", cat = "glory", icon = "Interface\\Icons\\INV_Misc_Coin_02", anim = 68,
    name = { en = "Honor Roll", es = "Cuadro de Honor" },
    desc = { en = "%s honor", es = "%s de honor" }, types = { "int" } }), "honor")
MaxAward(PvP({ id = "honor_donor", cat = "shame", icon = "Interface\\Icons\\INV_Misc_Bone_HumanSkull_01", anim = 77,
    name = { en = "Honor Donor", es = "Donante de Honor" },
    desc = { en = "died %s times", es = "murió %s veces" }, types = { "int" } }), "deaths", { min = 2 })
MinAward(PvP({ id = "sightseer", cat = "shame", icon = "Interface\\Icons\\INV_Misc_Map_01", anim = 67,
    name = { en = "Sightseer", es = "Turista" },
    desc = { en = "enjoyed the scenery", es = "disfrutó del paisaje" }, types = {} }), "score",
    { filter = function(ctx, n) return n ~= ctx.mvp end })

-- ------------------------------------------------------------------ for whoever won nothing else
local FALLBACK = {}
local function Fallback(d)
    d.fallback = true
    d.detail = StatLine
    d.short = function(args) return ns.Short(args[2]) end
    FALLBACK[#FALLBACK + 1] = Def(d)
end
Fallback({ id = "team_player", cat = "glory", icon = "Interface\\Icons\\Spell_Holy_PrayerOfHealing02", anim = 67,
    name = { en = "Team Player", es = "Espíritu de Equipo" } })
Fallback({ id = "reliable", cat = "glory", icon = "Interface\\Icons\\INV_Shield_04", anim = 66,
    name = { en = "Reliable", es = "De Fiar" } })
Fallback({ id = "good_vibes", cat = "fun", icon = "Interface\\Icons\\Spell_Holy_MindVision", anim = 69,
    name = { en = "Good Vibes", es = "Buena Vibra" } })
Fallback({ id = "along_for_the_ride", cat = "shame", icon = "Interface\\Icons\\Ability_Mount_RidingHorse", anim = 72,
    name = { en = "Along for the Ride", es = "De Paseo" } })

-- ------------------------------------------------------------------ adding it all up
local function Median(list)
    if #list == 0 then return 0 end
    table.sort(list)
    local m = math.floor((#list + 1) / 2)
    if #list % 2 == 0 then return (list[m] + list[m + 1]) / 2 end
    return list[m]
end
A.Median = Median

local PULL_KEYS = { "dmg", "heal", "abs", "int", "disp", "taken", "avoid" }
local MIN_FIGHT = 8 -- seconds: shorter fights don't count for DPS awards

local function BuildPvE(run)
    local ctx = { run = run, kind = run.kind, s = {}, role = {}, total = {}, names = {}, nPulls = #run.pulls,
                  dmgRank = {}, pulls = run.pulls }
    local s = ctx.s
    local function T(stat) local t = s[stat]; if not t then t = {}; s[stat] = t end; return t end
    local function Add(stat, who, v) local t = T(stat); t[who] = (t[who] or 0) + (v or 1) end
    local seen, anyDeathData = {}, false
    local pullDps, spellSum, spellIds = {}, {}, {}

    for _, p in ipairs(run.pulls) do
        local present = {}
        for _, key in ipairs(PULL_KEYS) do
            for who, v in pairs(p[key] or {}) do
                seen[who] = true
                present[who] = true
                Add(key, who, v)
                ctx.total[key] = (ctx.total[key] or 0) + v
            end
        end
        if p.hasDeaths then anyDeathData = true end
        for who, d in pairs(p.deaths or {}) do
            seen[who] = true
            present[who] = true
            Add("deaths", who, d.n or 1)
        end
        local bossy = p.boss ~= nil
        for who, v in pairs(p.dmg or {}) do
            Add(bossy and "bossDmg" or "trashDmg", who, v)
            if v > 0 then
                local dur = p.dur or 0
                local dps = p.aps and p.aps[who] or (dur > 0 and v / dur) or nil
                if dps and dur >= MIN_FIGHT then
                    local t = T("burst")
                    if not t[who] or dps > t[who] then t[who] = dps end
                    pullDps[who] = pullDps[who] or {}
                    table.insert(pullDps[who], dps)
                end
            end
        end
        for who in pairs(present) do
            if (p.dmg[who] or 0) > 0 or (p.heal[who] or 0) > 0 then Add("active", who) end
        end
        for who, info in pairs(p.spells or {}) do
            local top = info.list and info.list[1]
            if top then
                local t = T("heavy")
                if not t[who] or top.amt > t[who] then t[who] = top.amt; T("heavyId")[who] = top.id end
            end
            Add("overkill", who, info.over or 0)
            Add("pet", who, info.pet or 0)
            spellIds[who] = spellIds[who] or {}
            for _, id in ipairs(info.ids or {}) do spellIds[who][id] = true end
            spellSum[who] = spellSum[who] or {}
            for _, sp in ipairs(info.list or {}) do spellSum[who][sp.id] = (spellSum[who][sp.id] or 0) + sp.amt end
        end
        -- who fell first, wipes, and the last one standing
        local first, ft, nDead, nPresent = nil, nil, 0, 0
        for who in pairs(present) do
            nPresent = nPresent + 1
            local d = p.deaths and p.deaths[who]
            if d then
                nDead = nDead + 1
                if d.t and (ft == nil or d.t < ft) then first, ft = who, d.t end
            end
        end
        if first and nPresent >= 2 then Add("firstDeaths", first) end
        local wipe = p.success == false or (nPresent >= 2 and nDead == nPresent)
        if wipe and nDead > 0 then
            p.wipe = true
            local last, lt
            for who in pairs(present) do
                local d = p.deaths and p.deaths[who]
                local t = d and (d.t or 0) or math.huge
                if lt == nil or t > lt then last, lt = who, t end
                if d then Add("wipeDeaths", who, d.n or 1) end
            end
            if last and nPresent >= 2 then Add("lastStand", last) end
        end
        -- clutch: a boss kill with allies down; the survivors who carried it
        if p.success == true and nDead > 0 then
            local td, th = ns.Meter.Sum(p.dmg or {}), ns.Meter.Sum(p.heal or {})
            for who in pairs(present) do
                if not (p.deaths and p.deaths[who]) then
                    local share = math.max(td > 0 and (p.dmg[who] or 0) / td or 0, th > 0 and (p.heal[who] or 0) / th or 0)
                    Add("clutch", who, share * (1 + nDead * 0.5))
                end
            end
        end
    end

    -- counted on the side
    for _, stat in ipairs({ "chat", "chars", "emotes", "loot", "rare", "need", "greed", "pass", "dead", "afk", "offline" }) do
        for who, v in pairs(run[stat] or {}) do
            if run.players[who] then Add(stat, who, v); ctx.total[stat] = (ctx.total[stat] or 0) + v end
        end
    end
    if not anyDeathData then
        for who, v in pairs(run.deathsSeen or {}) do if run.players[who] then Add("deaths", who, v) end end
    end

    -- who took part: everyone the meter saw; without the meter, everyone in the group
    if #run.pulls == 0 then
        for who in pairs(run.players) do seen[who] = true end
    end
    for _, who in ipairs(run.order or {}) do
        if seen[who] then ctx.names[#ctx.names + 1] = who end
    end
    for who in pairs(seen) do
        local found = false
        for _, n in ipairs(ctx.names) do if n == who then found = true break end end
        if not found and run.players[who] then ctx.names[#ctx.names + 1] = who end
    end

    ctx.maxActive = 0
    for _, who in ipairs(ctx.names) do ctx.maxActive = math.max(ctx.maxActive, s.active and s.active[who] or 0) end
    ctx.anyDeaths = false
    for _, who in ipairs(ctx.names) do if (s.deaths and s.deaths[who] or 0) > 0 then ctx.anyDeaths = true end end

    -- roles: what the game says, otherwise what the numbers say
    local maxTaken, totHeal, totTaken = 0, ctx.total.heal or 0, ctx.total.taken or 0
    for _, who in ipairs(ctx.names) do maxTaken = math.max(maxTaken, Stat(ctx, "taken", who)) end
    for _, who in ipairs(ctx.names) do
        local p = run.players[who] or {}
        local role = p.role
        if not role then
            local heal, dmg, taken = Stat(ctx, "heal", who), Stat(ctx, "dmg", who), Stat(ctx, "taken", who)
            if totHeal > 0 and heal >= totHeal * 0.35 and heal > dmg * 0.8 then
                role = "HEALER"
            elseif #ctx.names >= 3 and totTaken > 0 and taken == maxTaken and taken >= totTaken * 0.3 then
                role = "TANK"
            else
                role = "DAMAGER"
            end
        end
        ctx.role[who] = role
    end

    -- damage rank, average DPS among damage dealers
    local byDmg = {}
    for _, who in ipairs(ctx.names) do byDmg[#byDmg + 1] = who end
    table.sort(byDmg, function(a, b) return Stat(ctx, "dmg", a) > Stat(ctx, "dmg", b) end)
    for i, who in ipairs(byDmg) do ctx.dmgRank[who] = i end
    local dpsSum, nDps = 0, 0
    for _, who in ipairs(ctx.names) do
        if ctx.role[who] == "DAMAGER" then nDps = nDps + 1; dpsSum = dpsSum + Stat(ctx, "dmg", who) end
    end
    ctx.nDps = nDps
    ctx.avgDps = nDps > 0 and dpsSum / nDps or 0

    -- spells: favourite spell's share, how many different ones
    for who, sums in pairs(spellSum) do
        local best, bid = 0, nil
        for id, amt in pairs(sums) do if amt > best then best, bid = amt, id end end
        local dmg = Stat(ctx, "dmg", who)
        if bid and dmg > 0 then T("topShare")[who] = best / dmg; T("topId")[who] = bid end
    end
    for who, ids in pairs(spellIds) do
        local n = 0
        for _ in pairs(ids) do n = n + 1 end
        T("spells")[who] = n
    end

    -- steadiness (coefficient of variation) and first half vs second half
    for who, list in pairs(pullDps) do
        if #list >= 5 and ctx.role[who] == "DAMAGER" then
            local sum = 0
            for _, v in ipairs(list) do sum = sum + v end
            local mean = sum / #list
            local var = 0
            for _, v in ipairs(list) do var = var + (v - mean) ^ 2 end
            if mean > 0 then T("cv")[who] = math.sqrt(var / #list) / mean end
        end
        if #list >= 6 then
            local h = math.floor(#list / 2)
            local a, b = 0, 0
            for i = 1, h do a = a + list[i] end
            for i = h + 1, #list do b = b + list[i] end
            a, b = a / h, b / (#list - h)
            if a > 0 then T("improve")[who] = (b - a) / a end
        end
    end

    -- utility: interrupts, dispels and absorbs, each as a share of the best at it
    local function MaxOf(stat)
        local m = 0
        for _, who in ipairs(ctx.names) do m = math.max(m, Stat(ctx, stat, who)) end
        return m
    end
    local mi, md, ma = MaxOf("int"), MaxOf("disp"), MaxOf("abs")
    for _, who in ipairs(ctx.names) do
        local parts, v = 0, 0
        if mi > 0 and Stat(ctx, "int", who) > 0 then parts = parts + 1; v = v + Stat(ctx, "int", who) / mi end
        if md > 0 and Stat(ctx, "disp", who) > 0 then parts = parts + 1; v = v + Stat(ctx, "disp", who) / md end
        if ma > 0 and Stat(ctx, "abs", who) > 0 then parts = parts + 1; v = v + Stat(ctx, "abs", who) / ma end
        if parts >= 2 then T("utility")[who] = v end
    end

    -- the underdog: lowest level by 3+, damage above the average damage dealer
    local minL, maxL, low = nil, 0, nil
    for _, who in ipairs(ctx.names) do
        local l = (run.players[who] or {}).level
        if l then
            maxL = math.max(maxL, l)
            if not minL or l < minL then minL, low = l, who elseif l == minL then low = nil end
        end
    end
    if low and maxL - minL >= 3 and Stat(ctx, "dmg", low) > ctx.avgDps then T("underdog")[low] = 1 end

    -- MVP score
    local md2, mh, mt = MaxOf("dmg"), MaxOf("heal"), MaxOf("taken")
    local mav = MaxOf("avoid")
    local best, bestScore = nil, -math.huge
    for _, who in ipairs(ctx.names) do
        local dS = md2 > 0 and Stat(ctx, "dmg", who) / md2 or 0
        local hS = mh > 0 and Stat(ctx, "heal", who) / mh or 0
        local tS = mt > 0 and Stat(ctx, "taken", who) / mt or 0
        local role = ctx.role[who]
        -- each role judged on its own job: a lone healer is always "top healer", so healing and
        -- tanking count a little less than topping the damage, and utility is a small bonus
        local base = dS
        if role == "HEALER" then base = math.max(hS * 0.9, dS * 0.6)
        elseif role == "TANK" then base = math.max(tS * 0.85, dS) end
        local bonus = 0.12 * (mi > 0 and Stat(ctx, "int", who) / mi or 0)
            + 0.06 * (md > 0 and Stat(ctx, "disp", who) / md or 0)
            + 0.06 * (ma > 0 and Stat(ctx, "abs", who) / ma or 0)
            + (Stat(ctx, "deaths", who) == 0 and 0.03 or 0)
        local penalty = math.min(0.3, 0.06 * Stat(ctx, "deaths", who))
            + (mav > 0 and 0.1 * Stat(ctx, "avoid", who) / mav or 0)
        local score = base + bonus - penalty
        T("score")[who] = score
        if score > bestScore then best, bestScore = who, score end
    end
    ctx.mvp = best
    if best then
        local role = ctx.role[best]
        if role == "HEALER" and (ctx.total.heal or 0) > 0 then
            ctx.mvpArgs = { "heal", Stat(ctx, "heal", best) / ctx.total.heal, Stat(ctx, "heal", best) }
        elseif role == "TANK" and (ctx.total.taken or 0) > 0 then
            ctx.mvpArgs = { "tank", Stat(ctx, "taken", best) / ctx.total.taken, Stat(ctx, "taken", best) }
        else
            ctx.mvpArgs = { "dmg", (ctx.total.dmg or 0) > 0 and Stat(ctx, "dmg", best) / ctx.total.dmg or 0, Stat(ctx, "dmg", best) }
        end
    end
    return ctx
end

local function BuildPvP(run)
    local ctx = { run = run, kind = "pvp", s = {}, role = {}, total = {}, names = {}, nPulls = 0, dmgRank = {},
                  objBest = {} }
    local team = run.pvp and run.pvp.team or {}
    local s = ctx.s
    local function T(stat) local t = s[stat]; if not t then t = {}; s[stat] = t end; return t end
    local colMax = {}
    for who, row in pairs(team) do
        for _, st in ipairs(row.stats or {}) do colMax[st.name] = math.max(colMax[st.name] or 0, st.value or 0) end
    end
    for _, who in ipairs(run.order or {}) do
        local row = team[who]
        if row then
            ctx.names[#ctx.names + 1] = who
            for _, f in ipairs({ "kb", "hk", "deaths", "honor", "dmg", "heal" }) do
                T(f)[who] = row[f] or 0
                ctx.total[f] = (ctx.total[f] or 0) + (row[f] or 0)
            end
            local obj, n, bestRel = 0, 0, -1
            for _, st in ipairs(row.stats or {}) do
                local m = colMax[st.name] or 0
                if m > 0 then
                    n = n + 1
                    local rel = (st.value or 0) / m
                    obj = obj + rel
                    if (st.value or 0) > 0 and rel > bestRel then bestRel = rel; ctx.objBest[who] = st end
                end
            end
            if ctx.objBest[who] then T("obj")[who] = obj end
            ctx.role[who] = (row.heal or 0) > (row.dmg or 0) and "HEALER" or "DAMAGER"
        end
    end
    local hks = {}
    for _, who in ipairs(ctx.names) do hks[#hks + 1] = s.hk[who] or 0 end
    ctx.medianHk = Median(hks)
    local function MaxOf(stat)
        local m = 0
        for _, who in ipairs(ctx.names) do m = math.max(m, Stat(ctx, stat, who)) end
        return m
    end
    local mk, mh, md, mhe, mo = MaxOf("kb"), MaxOf("hk"), MaxOf("dmg"), MaxOf("heal"), MaxOf("obj")
    local best, bestScore = nil, -math.huge
    for _, who in ipairs(ctx.names) do
        local function sh(stat, m) return m > 0 and Stat(ctx, stat, who) / m or 0 end
        local score = 0.35 * sh("kb", mk) + 0.2 * sh("hk", mh) + 0.2 * sh("dmg", md) + 0.2 * sh("heal", mhe)
            + 0.25 * sh("obj", mo) - math.min(0.25, 0.03 * Stat(ctx, "deaths", who))
        T("score")[who] = score
        if score > bestScore then best, bestScore = who, score end
    end
    ctx.mvp = best
    ctx.mvpArgs = best and { Stat(ctx, "kb", best), Stat(ctx, "hk", best) } or nil
    return ctx
end

function A.Context(run)
    if run.kind == "pvp" then return BuildPvP(run) end
    return BuildPvE(run)
end

-- Every award that has a winner, in the order they're listed above.
function A.Compute(ctx)
    local out = {}
    local pvp = ctx.kind == "pvp"
    for _, d in ipairs(ORDER) do
        if d.pick and not d.fallback and (d.pvp or false) == pvp then
            local ok, w, n, args = pcall(d.pick, ctx)
            if ok and w and (d.cat ~= "shame" or ns.CanRoast(ctx.run.players[w])) then
                out[#out + 1] = { id = d.id, winner = w, n = n or 0, args = args or {}, cat = d.cat }
            elseif not ok and geterrorhandler then
                geterrorhandler()(w)
            end
        end
    end
    return out
end

-- A short line about what someone did best (for the fallback awards and the journal).
function A.BestStat(ctx, who)
    local best, key = 0, "dmg"
    local keys = ctx.kind == "pvp" and { "kb", "hk", "dmg", "heal" } or { "dmg", "heal", "taken", "abs", "int" }
    for _, k in ipairs(keys) do
        local tot = ctx.total[k] or 0
        local share = tot > 0 and Stat(ctx, k, who) / tot or 0
        if share > best then best, key = share, k end
    end
    return { key, Stat(ctx, key, who) }
end

-- The stage: MVP in the middle, four around them, then honorable mentions in big groups.
function A.Assign(ctx, results)
    local stage, mentions = {}, {}
    if not ctx.mvp then return stage, mentions end
    local mvpID = ctx.kind == "pvp" and "pvp_mvp" or "mvp"
    stage[1] = { id = mvpID, winner = ctx.mvp, args = ctx.mvpArgs or {} }
    local usedP, usedA = { [ctx.mvp] = true }, { [mvpID] = true }
    local slots = math.min(4, #ctx.names - 1)
    local sorted = {}
    for _, r in ipairs(results) do
        if r.id ~= mvpID then
            local bias = r.cat == "shame" and 0.15 or r.cat == "fun" and 0.05 or 0
            sorted[#sorted + 1] = { r = r, sort = r.n + bias + math.random() * 0.15 }
        end
    end
    table.sort(sorted, function(a, b) return a.sort > b.sort end)
    local roasts = 0
    local function Take(list, limit)
        for _, e in ipairs(sorted) do
            if #list >= limit then return end
            local r = e.r
            if not usedP[r.winner] and not usedA[r.id] and not (r.cat == "shame" and roasts >= 2) then
                usedP[r.winner], usedA[r.id] = true, true
                if r.cat == "shame" then roasts = roasts + 1 end
                list[#list + 1] = { id = r.id, winner = r.winner, args = r.args }
            end
        end
    end
    local around = {}
    Take(around, slots)
    -- small groups: everyone gets on stage, with a fallback award if they won nothing else
    if #ctx.names <= 5 and #around < slots then
        local byScore = {}
        for _, n in ipairs(ctx.names) do if not usedP[n] then byScore[#byScore + 1] = n end end
        table.sort(byScore, function(a, b) return Stat(ctx, "score", a) > Stat(ctx, "score", b) end)
        for _, n in ipairs(byScore) do
            if #around >= slots then break end
            for _, d in ipairs(FALLBACK) do
                if not usedA[d.id] and (d.cat ~= "shame" or ns.CanRoast(ctx.run.players[n])) then
                    usedA[d.id], usedP[n] = true, true
                    around[#around + 1] = { id = d.id, winner = n, args = A.BestStat(ctx, n) }
                    break
                end
            end
        end
    end
    for _, e in ipairs(around) do stage[#stage + 1] = e end
    if #ctx.names > 5 then Take(mentions, 5) end
    return stage, mentions
end
