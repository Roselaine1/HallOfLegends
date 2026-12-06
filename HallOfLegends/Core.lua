-- Hall of Legends — core: saved settings, events, small helpers and the slash command.
--
-- WoW: Forever hides many values from addons during fights ("secret values"). Anything read
-- from the game goes through ns.Plain / ns.Num / ns.Str first: a hidden value comes back as nil,
-- and the addon tries again later, when the fight is over.

local ADDON, ns = ...
ns.ADDON = ADDON
ns.PATH = "Interface\\AddOns\\" .. ADDON .. "\\"

-- ---------------------------------------------------------------- hidden ("secret") values
function ns.IsSecret(v)
    return issecretvalue ~= nil and issecretvalue(v) == true
end
function ns.Plain(v)
    if ns.IsSecret(v) then return nil end
    return v
end
function ns.Num(v)
    if ns.IsSecret(v) or type(v) ~= "number" then return nil end
    return v
end
function ns.Str(v)
    if ns.IsSecret(v) or type(v) ~= "string" or v == "" then return nil end
    return v
end
function ns.Bool(v)
    if ns.IsSecret(v) then return nil end
    return v and true or false
end
-- Calls a game function safely; hidden results come back as nil.
function ns.Call(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a, b, c, d, e, f, g, h = pcall(fn, ...)
    if not ok then return nil end
    return ns.Plain(a), ns.Plain(b), ns.Plain(c), ns.Plain(d), ns.Plain(e), ns.Plain(f), ns.Plain(g), ns.Plain(h)
end

-- ---------------------------------------------------------------- settings
ns.DEFAULTS = {
    settings = {
        enabled = true,
        dungeons = true, raids = true, pvp = true,
        finalBoss = true,       -- show the stage right after the last boss
        onLeave = true,         -- or when you leave the instance after a boss kill
        minGroup = 2,           -- 2 = duos get a stage too
        potg = true,            -- Play of the Dungeon before the stage
        cards = true,           -- highlight cards and voting after the stage
        roasts = "friends",     -- "all", "friends" (guild, friends and you) or "off"
        language = "auto",      -- "auto", "en" or "es"
        sounds = true,
        screenshot = false,     -- save a screenshot of the stage
        scale = 1.0,
        minimap = true,
        minimapAngle = 200,
        runBar = true,          -- a small bar during runs (click it for the menu, which can end the run)
        historyMax = 60,
        chat = {
            auto = false,        -- post to chat by itself when the stage opens
            channel = "auto",    -- "auto", "party", "raid", "guild", "self"
            format = "compact",  -- "compact", "full" or "headline"
            language = "auto",   -- "auto" (same as the window), "en", "es", "both"
            roasts = true,       -- include roasts (only the ones the kindness setting allows anyway)
        },
    },
    history = {},
    fame = {},
}

local function Merge(dst, src)
    for k, v in pairs(src) do
        if type(v) == "table" then
            if type(dst[k]) ~= "table" then dst[k] = {} end
            if next(v) ~= nil then Merge(dst[k], v) end
        elseif dst[k] == nil then
            dst[k] = v
        end
    end
end
ns.Merge = Merge

function ns.S() return ns.db and ns.db.settings or ns.DEFAULTS.settings end

-- ---------------------------------------------------------------- events
local frame = CreateFrame("Frame")
local handlers = {}
ns.eventFrame = frame

local function Report(err)
    local h = geterrorhandler and geterrorhandler()
    if h then h(err) end
end

function ns.On(event, fn)
    if not handlers[event] then
        handlers[event] = {}
        if not event:find("^HOL_") then pcall(frame.RegisterEvent, frame, event) end
    end
    table.insert(handlers[event], fn)
end

function ns.Fire(event, ...)
    local list = handlers[event]
    if not list then return end
    for i = 1, #list do
        local ok, err = pcall(list[i], ...)
        if not ok then Report(err) end
    end
end

frame:SetScript("OnEvent", function(_, event, ...) ns.Fire(event, ...) end)

-- ---------------------------------------------------------------- timers
function ns.After(sec, fn)
    if C_Timer and C_Timer.After then
        C_Timer.After(sec, function()
            local ok, err = pcall(fn)
            if not ok then Report(err) end
        end)
    end
end

-- Runs fn at most once per `sec` seconds (the last call wins).
function ns.Throttle(sec, fn)
    local pending = false
    return function()
        if pending then return end
        pending = true
        ns.After(sec, function() pending = false; fn() end)
    end
end

-- ---------------------------------------------------------------- formatting
function ns.Short(n)
    n = tonumber(n) or 0
    local a = math.abs(n)
    if a >= 1e6 then return string.format("%.2fM", n / 1e6) end
    if a >= 1e5 then return string.format("%dk", math.floor(n / 1e3 + 0.5)) end
    if a >= 1e4 then return string.format("%.1fk", n / 1e3) end
    if a >= 1e3 then return string.format("%.1fk", n / 1e3) end
    return tostring(math.floor(n + 0.5))
end

function ns.Duration(sec)
    sec = math.max(0, math.floor(tonumber(sec) or 0))
    local h, m, s = math.floor(sec / 3600), math.floor(sec % 3600 / 60), sec % 60
    if h > 0 then return string.format("%dh %02dm", h, m) end
    if m > 0 then return string.format("%dm %02ds", m, s) end
    return string.format("%ds", s)
end

-- Upper case that also handles Spanish accents (the game's string.upper only knows A-Z).
local ACCENTS = { ["á"] = "Á", ["é"] = "É", ["í"] = "Í", ["ó"] = "Ó", ["ú"] = "Ú", ["ñ"] = "Ñ", ["ü"] = "Ü" }
function ns.Upper(s)
    s = string.upper(tostring(s or ""))
    for lo, up in pairs(ACCENTS) do s = s:gsub(lo, up) end
    return s
end

function ns.Pct(x) return string.format("%d%%", math.floor((tonumber(x) or 0) * 100 + 0.5)) end

local GOLD = "|cffe8c25c"
ns.GOLD = GOLD

function ns.ClassRGB(class)
    local c
    if C_ClassColor and C_ClassColor.GetClassColor and class then
        local ok, col = pcall(C_ClassColor.GetClassColor, class)
        if ok and col then c = col end
    end
    if not c and RAID_CLASS_COLORS and class then c = RAID_CLASS_COLORS[class] end
    if c then return c.r, c.g, c.b end
    return 0.85, 0.85, 0.85
end

function ns.ClassHex(class)
    local r, g, b = ns.ClassRGB(class)
    return string.format("ff%02x%02x%02x", math.floor(r * 255), math.floor(g * 255), math.floor(b * 255))
end

function ns.ColorName(name, class)
    return "|c" .. ns.ClassHex(class) .. tostring(name) .. "|r"
end

function ns.Print(msg)
    local f = DEFAULT_CHAT_FRAME
    if f then f:AddMessage(GOLD .. "Hall of Legends|r: " .. tostring(msg)) end
end

function ns.Now() return (GetServerTime and GetServerTime()) or time() end

function ns.PlayerName()
    local n = ns.Call(UnitName, "player")
    return n or "?"
end

-- ---------------------------------------------------------------- slash command
ns.Commands = {}

local function Slash(msg)
    msg = (msg or ""):gsub("^%s+", ""):gsub("%s+$", "")
    local cmd, rest = msg:match("^(%S*)%s*(.-)$")
    cmd = (cmd or ""):lower()
    local fn = ns.Commands[cmd]
    if fn then fn(rest) return end
    if cmd ~= "" and cmd ~= "help" then ns.Print(ns.L("UNKNOWN_CMD"):format(cmd)) end
    for _, line in ipairs(ns.L("HELP_LINES")) do ns.Print(line) end
end

-- ---------------------------------------------------------------- start up
ns.On("ADDON_LOADED", function(name)
    if name ~= ADDON then return end
    HallOfLegendsDB = HallOfLegendsDB or {}
    HallOfLegendsCharDB = HallOfLegendsCharDB or {}
    Merge(HallOfLegendsDB, ns.DEFAULTS)
    ns.db = HallOfLegendsDB
    ns.char = HallOfLegendsCharDB
    ns.Fire("HOL_LOADED")
end)

ns.On("PLAYER_LOGIN", function()
    SLASH_HALLOFLEGENDS1 = "/legends"
    SLASH_HALLOFLEGENDS2 = "/hol"
    SlashCmdList["HALLOFLEGENDS"] = Slash
    ns.Fire("HOL_READY")
end)

-- The AddOns menu button (Forever's addon compartment, if it has one).
function HallOfLegends_OnCompartmentClick(_, button)
    if button == "RightButton" then
        if ns.Menu then ns.Menu.Open(nil) end
    elseif ns.Journal then
        ns.Journal.Toggle()
    end
end
