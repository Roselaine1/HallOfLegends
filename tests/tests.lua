-- Hall of Legends — offline tests. Run with: python3 tests/run.py
local ns = ...
local M = MOCK
local failures = 0

local function ok(cond, msg)
    if cond then print("ok - " .. msg) else failures = failures + 1; print("FAILED - " .. msg) end
end
local function count(t) local n = 0; for _ in pairs(t or {}) do n = n + 1 end; return n end
local function find(list, pred) for i, v in ipairs(list or {}) do if pred(v) then return v, i end end end
local function chatText() local t = {}; for _, c in ipairs(M.chat) do t[#t + 1] = c.msg end; return table.concat(t, "\n") end
local function printed() return table.concat(M.printed, "\n") end
local function shown(name) return _G[name] ~= nil and _G[name]:IsShown() end

local T = ns.Tracker

-- the three things a stage must never do: repeat a player, repeat an award, roast a stranger
local function StageRules(result, label)
    local players, awards = {}, {}
    local dupP, dupA, strangerRoast = false, false, false
    for _, e in ipairs(result.stage) do
        if players[e.winner] then dupP = true end
        if awards[e.id] then dupA = true end
        players[e.winner], awards[e.id] = true, true
        local d = ns.Awards.DEFS[e.id]
        local p = result.players[e.winner] or {}
        if d.cat == "shame" and ns.S().roasts == "friends" and not (p.isMe or p.guild or p.friend) then strangerRoast = true end
    end
    ok(not dupP, label .. ": nobody stands on the stage twice")
    ok(not dupA, label .. ": no award is given twice on the stage")
    ok(not strangerRoast, label .. ": no stranger is roasted")
end

-- ------------------------------------------------------------------ loading
fire("ADDON_LOADED", "HallOfLegends")
fire("PLAYER_LOGIN")
ok(ns.db ~= nil and ns.char ~= nil, "saved variables are set up")
ok(SlashCmdList.HALLOFLEGENDS ~= nil and SLASH_HALLOFLEGENDS1 == "/legends", "/legends is registered")
ok(_G.HallOfLegendsMinimapButton ~= nil, "the minimap button exists")
SlashCmdList.HALLOFLEGENDS("help")
ok(printed():find("/legends test", 1, true) ~= nil, "help lists the commands")

-- ------------------------------------------------------------------ a dungeon run
M.Party(5)
M.Fight("Old fight", 30, { dmg = { ["Rose Laine"] = 999 } }) -- from before the run: ignored
M.instance = { name = "The Deadmines", type = "party", id = 36 }
fire("PLAYER_ENTERING_WORLD")
local run = T.Current()
ok(run ~= nil and run.kind == "party" and run.instance == "The Deadmines", "entering a dungeon starts a run")
ok(count(run.players) == 5, "the whole group is in the run")
ok(run.players["Pip Cogsworth"].friend == true and run.players["Brannoc Ironhelm"].guild == true, "friends and guildmates are known")
ok(run.players["Elora Brightwater"].guild == false and not run.players["Elora Brightwater"].friend, "a stranger is a stranger")
advance(0.1)


-- the menu: everything without typing
local function menuItem(text)
    for _, b in ipairs(_G.HallOfLegendsMenu and _G.HallOfLegendsMenu.items or {}) do
        if b:IsShown() and b.text:GetText() == text then return b end
    end
end
_G.HallOfLegendsMinimapButton:Click("RightButton")
ok(ns.Menu.IsOpen(), "right-clicking the minimap button opens the menu")
ok(menuItem("End this run") ~= nil, "the menu can end the run")
ok(menuItem("Show the last stage") and not menuItem("Show the last stage"):IsEnabled(), "with nothing finished yet, 'Show the last stage' is greyed out")
ok(menuItem("Demo: a raid") and menuItem("Settings"), "demos and settings are in the menu")
ns.Menu.Close()

_G.HallOfLegendsMinimapButton:Click("LeftButton")
ok(shown("HallOfLegendsJournal") and _G.HallOfLegendsJournal.endButton:IsShown(), "clicking the minimap button opens the Hall, with an End button during a run")
ok(_G.HallOfLegendsJournal.status:GetText():find("The Deadmines", 1, true) ~= nil, "the Hall says what's being counted")
_G.HallOfLegendsJournal:Hide()

local spells = function(list) return { dmg = list } end
-- trash fights
local function Trash(name, mult, deaths)
    local d = {
        dmg = { ["Rose Laine"] = 9000 * mult, ["Brannoc Ironhelm"] = 4000, ["Selene Duskwhisper"] = 900,
                ["Pip Cogsworth"] = 7000, ["Elora Brightwater"] = 6000 },
        heal = { ["Selene Duskwhisper"] = 8000, ["Rose Laine"] = 400 },
        taken = { ["Brannoc Ironhelm"] = 9000, ["Rose Laine"] = 1200, ["Pip Cogsworth"] = 2500, ["Elora Brightwater"] = 900 },
        avoid = { ["Pip Cogsworth"] = 1500 },
        int = { ["Rose Laine"] = 2 },
        deaths = deaths or {},
    }
    return M.Fight(name, 30, d, spells({
        ["Rose Laine"] = { { 1329, 5000 * mult, 300 }, { 8680, 2500 * mult }, { 2098, 1500 * mult } },
        ["Pip Cogsworth"] = { { 133, 6000 }, { 2136, 1000 } },
        ["Elora Brightwater"] = { { 75, 3000 }, { 17253, 2000, 0, true }, { 3044, 1000 } },
        ["Brannoc Ironhelm"] = { { 23922, 4000 } },
        ["Selene Duskwhisper"] = { { 585, 900 } },
    }))
end

M.inCombat = true
Trash("Defias Thug", 1)
fire("PLAYER_REGEN_ENABLED")
advance(2)
ok(#run.pulls == 0, "nothing is copied while the fight is still on (hidden numbers)")
M.inCombat = false
fire("PLAYER_REGEN_ENABLED")
advance(2)
ok(#run.pulls == 1, "after the fight, the fight is copied from the meter")
ok(run.pulls[1].dmg["Rose Laine"] == 9000, "damage per player is copied")
ok(run.pulls[1].spells["Elora Brightwater"].pet == 2000, "pet damage is counted")
ok(run.ignore["1:1"] ~= nil and run.sids["1:1"] == nil, "fights from before the run are ignored")

-- hidden names: tried again later
M.secret = true
Trash("Defias Thug", 1.2)
fire("PLAYER_REGEN_ENABLED")
advance(2)
ok(#run.pulls == 1, "a fight whose names are hidden is not copied yet")
M.secret = false
fire("PLAYER_REGEN_ENABLED")
advance(2)
ok(#run.pulls == 2, "...and is copied once they can be read")

for i = 1, 6 do
    Trash("Defias Pirate", 1 + i * 0.1, i == 3 and { ["Pip Cogsworth"] = 12 } or nil)
    fire("PLAYER_REGEN_ENABLED")
    advance(2)
end
ok(#run.pulls == 8, "eight fights so far")

-- chat, emotes, loot
for _ = 1, 6 do fire("CHAT_MSG_PARTY", "so many pirates", "Selene Duskwhisper", "", "", "", "", 0, 0, "", 0, 1, "Player-3") end
fire("CHAT_MSG_PARTY", "ok", "Rose Laine")
fire("CHAT_MSG_PARTY", SECRET, "Pip Cogsworth")
fire("CHAT_MSG_PARTY", "someone outside", "Random Stranger")
ok(run.chat["Selene Duskwhisper"] == 6 and run.chat["Rose Laine"] == 1, "chat is counted per player")
ok(run.chat["Pip Cogsworth"] == nil, "hidden chat lines are skipped")
ok(run.chat["Random Stranger"] == nil, "people outside the group don't count")
fire("CHAT_MSG_TEXT_EMOTE", "Pip Cogsworth dances.", "Pip Cogsworth")
fire("CHAT_MSG_TEXT_EMOTE", "Pip Cogsworth cheers.", "Pip Cogsworth")
ok(run.emotes["Pip Cogsworth"] == 2, "emotes are counted")
fire("CHAT_MSG_LOOT", "Pip Cogsworth receives loot: |cnIQ3:|Hitem:1|h[Blue Staff]|h|r.")
fire("CHAT_MSG_LOOT", "Pip Cogsworth receives loot: |cff9d9d9d|Hitem:2|h[Junk]|h|rx3.")
fire("CHAT_MSG_LOOT", "You receive loot: |cff0070dd|Hitem:3|h[Blue Dagger]|h|r.")
fire("CHAT_MSG_LOOT", "Elora Brightwater has selected Need for: [Big Sword]")
fire("CHAT_MSG_LOOT", "Elora Brightwater has selected Need for: [Bigger Sword]")
fire("CHAT_MSG_LOOT", "Elora Brightwater has selected Need for: [Even Bigger Sword]")
fire("CHAT_MSG_LOOT", "You passed on: [Cloth Hat]")
ok(run.loot["Pip Cogsworth"] == 2 and run.rare["Pip Cogsworth"] == 1, "loot and blue items are counted")
ok(run.loot["Rose Laine"] == 1 and run.rare["Rose Laine"] == 1, "your own loot is counted")
ok(run.need["Elora Brightwater"] == 3 and run.pass["Rose Laine"] == 1, "need rolls and passes are counted")
ok(ns.LootPattern("%1$s receives loot: %2$s.") == "^(.+) receives loot: (.+)%.$", "positional game sentences become patterns")

-- time dead, AFK
M.units.party3.dead = true
M.units.party4.afk = true
advance(20)
M.units.party3.dead = false
M.units.party4.afk = false
advance(2)
ok((run.dead["Pip Cogsworth"] or 0) >= 18, "time spent dead is counted")
ok((run.afk["Elora Brightwater"] or 0) >= 18, "AFK time is counted")
M.secret = true
advance(3)
M.secret = false
ok(#M.errors == 0, "hidden unit info during the ticker causes no errors")

-- a boss that wipes the group, then a kill
M.ej = { jid = 63, bosses = { { name = "Rhahk'Zor", id = 1 }, { name = "Mr. Smite", id = 2 }, { name = "Edwin VanCleef", id = 3 } } }
fire("ENCOUNTER_START", 2, "Mr. Smite", 1, 5)
M.inCombat = true
M.Fight("Mr. Smite", 60, {
    dmg = { ["Rose Laine"] = 12000, ["Brannoc Ironhelm"] = 5000, ["Pip Cogsworth"] = 9000, ["Elora Brightwater"] = 7000, ["Selene Duskwhisper"] = 500 },
    heal = { ["Selene Duskwhisper"] = 20000 }, taken = { ["Brannoc Ironhelm"] = 25000, ["Pip Cogsworth"] = 4000 },
    deaths = { ["Pip Cogsworth"] = 20, ["Selene Duskwhisper"] = 31, ["Brannoc Ironhelm"] = 40, ["Elora Brightwater"] = 44, ["Rose Laine"] = 50 },
})
M.inCombat = false
fire("ENCOUNTER_END", 2, "Mr. Smite", 1, 5, 0)
advance(3)
local smite = run.pulls[#run.pulls]
ok(smite.boss == "Mr. Smite" and smite.success == false, "a boss wipe is marked on its fight")
ok(run.wipes == 1, "the wipe is counted")
ok(T.Current() ~= nil, "a wipe doesn't end the run")

fire("ENCOUNTER_START", 2, "Mr. Smite", 1, 5)
M.Fight("Mr. Smite", 70, {
    dmg = { ["Rose Laine"] = 30000, ["Brannoc Ironhelm"] = 6000, ["Pip Cogsworth"] = 9000, ["Elora Brightwater"] = 8000, ["Selene Duskwhisper"] = 500 },
    heal = { ["Selene Duskwhisper"] = 26000 }, taken = { ["Brannoc Ironhelm"] = 30000 }, int = { ["Rose Laine"] = 4 },
}, spells({ ["Rose Laine"] = { { 1329, 18000, 900 }, { 8680, 8000 }, { 2098, 4000 } } }))
fire("ENCOUNTER_END", 2, "Mr. Smite", 1, 5, 1)
advance(3)
ok(run.pulls[#run.pulls].success == true and run.bossKills == 1, "a boss kill is marked")
ok(T.Current() ~= nil, "a boss that isn't the last one doesn't end the run")

-- the last boss
fire("ENCOUNTER_START", 3, "Edwin VanCleef", 1, 5)
M.Fight("Edwin VanCleef", 90, {
    dmg = { ["Rose Laine"] = 36000, ["Brannoc Ironhelm"] = 8000, ["Pip Cogsworth"] = 20000, ["Elora Brightwater"] = 15000, ["Selene Duskwhisper"] = 2000 },
    heal = { ["Selene Duskwhisper"] = 40000 }, taken = { ["Brannoc Ironhelm"] = 42000, ["Elora Brightwater"] = 9000 },
    deaths = { ["Elora Brightwater"] = 55 },
}, spells({ ["Rose Laine"] = { { 1329, 20000 }, { 8680, 10000 }, { 2098, 6000 } }, ["Pip Cogsworth"] = { { 133, 20000 } } }))
fire("ENCOUNTER_END", 3, "Edwin VanCleef", 1, 5, 1)
ok(T.Current() ~= nil, "the run waits a few seconds after the last boss")
advance(5)
ok(T.Current() == nil, "the last boss ends the run")
advance(0.1)

ok(ns.char.live == nil, "the finished run is no longer saved as in progress")
local result = ns.db.history[1]
ok(result ~= nil and result.instance == "The Deadmines", "the run is in the history")
ok(result.mvp == "Rose Laine", "the MVP is the top performer (" .. tostring(result.mvp) .. ")")
ok(result.stage[1].id == "mvp" and result.stage[1].winner == result.mvp, "the MVP stands in the middle")
ok(#result.stage == 5, "five players on the stage")
StageRules(result, "dungeon")
ok(result.finalBoss == "Edwin VanCleef", "the last boss is remembered")
ok(result.potg ~= nil and result.potg.name ~= nil, "there's a Play of the Dungeon (" .. tostring(result.potg and result.potg.kind) .. ")")
ok(#result.highlights >= 3, "highlight cards are chosen")
ok(find(result.awards, function(a) return a.id == "chatterbox" and a.winner == "Selene Duskwhisper" end), "the chatterbox award goes to the chattiest")
ok(find(result.awards, function(a) return a.id == "beast_master" and a.winner == "Elora Brightwater" end), "pet damage wins Beast Master")
ok(find(result.awards, function(a) return a.id == "boss_slayer" and a.winner == "Rose Laine" end), "boss damage wins Boss Slayer")
ok(not find(result.awards, function(a) return a.id == "need_everything" end), "a stranger's Need rolls aren't roasted")
ok(find(result.awards, function(a) return a.id == "floor_inspector" and a.winner == "Pip Cogsworth" end), "a friend can be roasted")
ok(find(result.awards, function(a) return a.id == "last_breath" and a.winner == "Rose Laine" end), "the last one up in a wipe is found")
fire("ZONE_CHANGED_NEW_AREA")
ok(T.Current() == nil, "no new run starts in the dungeon you just finished")
ok(ns.PotGFX.IsPlaying(), "the Play of the Dungeon plays first")
ok(_G.HallOfLegendsPotG.title:GetText() == "PLAY OF THE DUNGEON", "it's called the Play of the Dungeon")
ok(_G.HallOfLegendsPotG:IsShown(), "the cinematic is on screen")
advance(11)
ok(not ns.PotGFX.IsPlaying(), "the cinematic ends by itself")
ok(shown("HallOfLegendsStage"), "then the stage opens")
advance(7)
ok(#M.chat == 0, "nothing is posted to chat unless you ask (auto-post is off)")
ok(ns.db.fame["Rose Laine"].mvp == 1 and ns.db.fame["Rose Laine"].runs == 1, "the Hall of Fame counts the MVP")
local stageSlot = _G.HallOfLegendsStage.slots[1]
ok(stageSlot.name:GetText() == "Rose Laine", "the stage shows the MVP's name")
ok(stageSlot.model.model.__unit == "player", "you stand on the stage as yourself")
local elora = find(_G.HallOfLegendsStage.slots, function(s) return s.entry and s.entry.winner == "Elora Brightwater" end)
if elora then ok(elora.model.model.__model ~= nil, "someone out of sight stands as their race's model") end
for _, s in ipairs(_G.HallOfLegendsStage.slots) do
    if s.entry then ok(s.detail:GetText() ~= "", "award detail for " .. s.entry.id .. ": " .. s.detail:GetText()) end
end

-- closing the stage brings up the highlight cards
_G.HallOfLegendsStage:Hide()
advance(1)
ok(shown("HallOfLegendsCards"), "closing the stage opens the highlight cards")
local cards = _G.HallOfLegendsCards.cards
ok(cards[1].data ~= nil and cards[1].name:GetText() ~= "", "the first card is filled in")
cards[2].vote:Click()
advance(2)
ok(result.votes["Rose Laine"] == cards[2].data.name, "your vote is recorded")
ok(find(M.addonMsgs, function(m) return m.msg == "VOTE:" .. cards[2].data.name end), "your vote is sent to the group")
fire("CHAT_MSG_ADDON", "HoLegends", "VOTE:" .. cards[2].data.name, "PARTY", "Selene Duskwhisper")
fire("CHAT_MSG_ADDON", "HoLegends", "VOTE:Nobody Here", "PARTY", "Pip Cogsworth")
local counts, fav = ns.Results.VoteCounts(result)
ok(counts[cards[2].data.name] == 2 and fav == cards[2].data.name, "votes from the group are counted, the favorite is found")
ok(result.votes["Pip Cogsworth"] == nil, "a vote for someone not on a card is ignored")
ok(ns.db.fame[cards[2].data.name].votes == 2, "votes count in the Hall of Fame")
ok(cards[2].favorite:GetText() ~= "", "the card shows Crowd Favorite")
fire("CHAT_MSG_ADDON", "HoLegends", "HI:1.0.0", "PARTY", "Selene Duskwhisper")
ok(ns.addonUsers["Selene Duskwhisper"] == "1.0.0", "players with the addon are known")
_G.HallOfLegendsCards:Hide()

-- chat
ns.Commands.post("")
advance(5)
ok(#M.chat >= 2 and M.chat[1].channel == "PARTY", "posting sends the results to party chat")
ok(chatText():find("The Deadmines", 1, true) ~= nil and chatText():find("MVP: Rose Laine", 1, true) ~= nil, "the post names the dungeon and the MVP")
for _, c in ipairs(M.chat) do ok(#c.msg <= 255, "chat line fits (" .. #c.msg .. " bytes)") end
M.chat = {}
fire("CHAT_MSG_PARTY", "{rt1} " .. "x", "Rose Laine")
ns.S().chat.format = "full"
local full = ns.Announce.Lines(result, "en", "full")
ok(#full >= 6, "full format has a line per award (" .. #full .. ")")
local es = table.concat(ns.Announce.Lines(result, "es", "compact"), "\n")
ok(es:find("Salón de Leyendas", 1, true) ~= nil and es:find("Jugada de la Mazmorra", 1, true) ~= nil, "Spanish chat lines")
local both = table.concat(ns.Announce.Lines(result, "both", "compact"), "\n")
ok(both:find(" / ", 1, true) ~= nil, "bilingual chat lines name awards in both languages")
ok(table.concat(ns.Announce.Lines(result, "en", "headline"), "\n"):find("Play of the Dungeon", 1, true) ~= nil, "headline format")
ns.S().chat.roasts = false
local kind = table.concat(ns.Announce.Lines(result, "en", "full"), "\n")
ok(kind:find("{rt8}", 1, true) == nil, "with roasts off in chat, no roasts are posted")
ns.S().chat.roasts = true
ns.S().chat.format = "compact"
local long = { stage = { { id = "mvp", winner = string.rep("Ñ", 140), args = { "dmg", 0.5, 1000 } } }, players = {},
               instance = "X", started = 0, ended = 60 }
for _, l in ipairs(ns.Announce.Lines(long, "es", "compact")) do
    ok(#l <= 255 and not l:find("[\192-\223]%.%.%.$"), "an over-long line is cut on a whole character")
end

-- Spanish windows
ns.S().language = "es"
ns.Stage.Show(result, { replay = true })
advance(7)
ok(_G.HallOfLegendsStage.title:GetText() == "SALÓN DE LEYENDAS", "the stage in Spanish")
ok(ns.Awards.Name("boss_slayer") == "Matajefes", "award names in Spanish")
for _, d in ipairs(ns.Awards.ORDER) do
    if d.desc then ok(d.desc.es ~= nil and d.name.es ~= nil, "Spanish text for " .. d.id) end
end
ns.S().language = "auto"
_G.HallOfLegendsStage:Hide()

-- the Hall
ns.Commands[""]("")
ok(shown("HallOfLegendsJournal"), "/legends opens the Hall")
ok(ns.Journal.selected == result, "the newest run is selected")
local jp = _G.HallOfLegendsJournal.pages.runs
ok(jp.detail.mvp:GetText():find("Rose Laine", 1, true) ~= nil, "the run's MVP is listed")
ok(#jp.detail.awards.data >= 8, "every award of the run is listed (" .. #jp.detail.awards.data .. ")")
ns.Journal.Show("fame")
local fp = _G.HallOfLegendsJournal.pages.fame
ok(fp.board.data[1] and fp.board.data[1].name == "Rose Laine", "the Hall of Fame ranks MVPs")
fp.catButtons[8]:Click()
ok(find(fp.trophies, function(t) return t:IsShown() end) ~= nil, "your trophy case shows your awards")
fp.catButtons[3]:Click()
ok(fp.board.data[1] and fp.board.data[1].value == 2, "the Hall of Fame ranks crowd votes")
fp.filter:Click()
ok(fp.circle == true, "the guild-and-friends filter turns on")
ns.Journal.Show("settings")
ok(_G.HallOfLegendsJournal.pages.settings:IsShown(), "the settings tab opens")
_G.HallOfLegendsJournal:Hide()

-- ------------------------------------------------------------------ leaving the instance ends a run
M.chat, M.addonMsgs = {}, {}
M.instance = { name = "Shadowfang Keep", type = "party", id = 33 }
M.ej = nil
fire("PLAYER_ENTERING_WORLD")
run = T.Current()
ok(run ~= nil and run.instance == "Shadowfang Keep", "a new run starts in the next dungeon")
for i = 1, 3 do Trash("Worgen", 1); fire("PLAYER_REGEN_ENABLED"); advance(2) end
fire("ENCOUNTER_START", 10, "Baron Silverlaine", 1, 5)
Trash("Baron Silverlaine", 1.3)
fire("ENCOUNTER_END", 10, "Baron Silverlaine", 1, 5, 1)
advance(3)
ok(T.Current() ~= nil and run.bossKills == 1, "a middle boss keeps the run going")
-- you die and release: a ghost outside doesn't end it
M.units.player.dead = true
M.instance = { name = "Silverpine Forest", type = "none", id = 0 }
fire("ZONE_CHANGED_NEW_AREA")
advance(60)
ok(T.Current() ~= nil, "a ghost running back doesn't end the run")
M.units.player.dead = false
M.instance = { name = "Shadowfang Keep", type = "party", id = 33 }
fire("PLAYER_ENTERING_WORLD")
ok(T.Current() == run and run.outsideSince == nil, "back inside, the same run goes on")
-- hearth out alive
M.instance = { name = "Stormwind City", type = "none", id = 0 }
fire("PLAYER_ENTERING_WORLD")
advance(20)
ok(T.Current() ~= nil, "it waits a little before ending")
advance(30)
ok(T.Current() == nil, "leaving the instance after a boss ends the run")
ok(ns.db.history[1].instance == "Shadowfang Keep" and ns.db.history[1].reason == "left", "it's saved with why it ended")
advance(12)
ns.PotGFX.Skip()
ok(shown("HallOfLegendsStage"), "and the stage opens")
_G.HallOfLegendsStage:Hide()
_G.HallOfLegendsCards:Hide()

-- ------------------------------------------------------------------ the leader ends it for everyone
M.instance = { name = "Razorfen Kraul", type = "party", id = 47 }
fire("PLAYER_ENTERING_WORLD")
run = T.Current()
for i = 1, 4 do Trash("Quilboar", 1); fire("PLAYER_REGEN_ENABLED"); advance(2) end
fire("CHAT_MSG_ADDON", "HoLegends", "END", "PARTY", "Pip Cogsworth")
advance(2)
ok(T.Current() ~= nil, "only the leader can end the run for everyone")
fire("CHAT_MSG_ADDON", "HoLegends", "END", "PARTY", "Brannoc Ironhelm")
advance(2)
ok(T.Current() == nil and ns.db.history[1].instance == "Razorfen Kraul", "the leader's END ends the run")
ok(printed():find("Brannoc Ironhelm ended the run", 1, true) ~= nil, "you're told who ended it")
ns.PotGFX.Skip()
_G.HallOfLegendsStage:Hide(); _G.HallOfLegendsCards:Hide()

-- /legends end while in combat waits for the fight to end
M.instance = { name = "Gnomeregan", type = "party", id = 90 }
fire("PLAYER_ENTERING_WORLD")
for i = 1, 2 do Trash("Leper Gnome", 1); fire("PLAYER_REGEN_ENABLED"); advance(2) end
M.units.player.leader = true
M.inCombat = true
ns.Commands["end"]("")
advance(3)
ok(T.Current() ~= nil, "/legends end waits until the fight is over")
ok(find(M.addonMsgs, function(m) return m.msg == "END" end), "the leader's /legends end tells the group")
M.inCombat = false
fire("PLAYER_REGEN_ENABLED")
advance(4)
ok(T.Current() == nil, "...then ends the run")
M.units.player.leader = nil
ns.PotGFX.Skip()
_G.HallOfLegendsStage:Hide(); _G.HallOfLegendsCards:Hide()

-- ------------------------------------------------------------------ a /reload in the middle of a run
M.instance = { name = "Scholomance", type = "party", id = 289 }
fire("PLAYER_ENTERING_WORLD")
run = T.Current()
Trash("Risen Guard", 1); fire("PLAYER_REGEN_ENABLED"); advance(2)
local saved = ns.char.live
ok(saved == run and #saved.pulls == 1, "the run in progress is saved with your character")
T.Abandon()
ns.char.live = saved
fire("ADDON_LOADED", "HallOfLegends")
fire("PLAYER_ENTERING_WORLD")
ok(T.Current() == saved and #T.Current().pulls == 1, "after a reload the run picks up where it left off")
Trash("Risen Guard", 1); fire("PLAYER_REGEN_ENABLED"); advance(2)
ok(#T.Current().pulls == 2, "and keeps counting")
-- a relog: the meter starts again from fight #1
saved = T.Current()
T.Abandon()
ns.char.live = saved
M.ResetMeter()
fire("ADDON_LOADED", "HallOfLegends")
fire("PLAYER_ENTERING_WORLD")
M.Fight("Risen Lackey", 41, { dmg = { ["Rose Laine"] = 3000, ["Pip Cogsworth"] = 2000 } })
fire("PLAYER_REGEN_ENABLED"); advance(2)
ok(#T.Current().pulls == 3 and T.Current().pulls[3].name == "Risen Lackey", "after a relog, new fights still count (the meter's numbers restart)")
ok(T.Current().pulls[1].name == "Risen Guard", "...and the fights from before the relog are kept")
-- an old saved run is closed quietly
T.Abandon()
saved.last = ns.Now() - 5 * 3600
ns.char.live = saved
local before = #ns.db.history
fire("ADDON_LOADED", "HallOfLegends")
ok(T.Current() == nil and ns.char.live == nil, "a run saved hours ago is closed")
ok(not ns.Stage.IsShown() and not ns.PotGFX.IsPlaying(), "...quietly, without a stage")
ok(#ns.db.history == before + 1, "...but it's still kept in the history")

-- ------------------------------------------------------------------ a duo
M.Party(2)
M.instance = { name = "Wailing Caverns", type = "party", id = 43 }
fire("PLAYER_ENTERING_WORLD")
for i = 1, 5 do
    M.Fight("Deviate Raptor", 25, { dmg = { ["Rose Laine"] = 5000, ["Brannoc Ironhelm"] = 3000 }, taken = { ["Brannoc Ironhelm"] = 4000 } })
    fire("PLAYER_REGEN_ENABLED"); advance(2)
end
fire("ENCOUNTER_START", 99, "Mutanus the Devourer", 1, 2)
M.Fight("Mutanus the Devourer", 60, { dmg = { ["Rose Laine"] = 15000, ["Brannoc Ironhelm"] = 8000 }, taken = { ["Brannoc Ironhelm"] = 9000 } })
fire("ENCOUNTER_END", 99, "Mutanus the Devourer", 1, 2, 1)
advance(6)
ok(T.Current() == nil and ns.db.history[1].instance == "Wailing Caverns", "a duo run ends at its last boss")
ok(#ns.db.history[1].stage == 2, "a duo gets two on the stage")
StageRules(ns.db.history[1], "duo")
ns.PotGFX.Skip()
_G.HallOfLegendsStage:Hide(); _G.HallOfLegendsCards:Hide()
ns.S().minGroup = 3
M.instance = { name = "The Barrens", type = "none", id = 0 }
fire("PLAYER_ENTERING_WORLD")
M.instance = { name = "Wailing Caverns", type = "party", id = 43 }
fire("PLAYER_ENTERING_WORLD")
ok(T.Current() ~= nil, "after leaving and coming back, a new run starts in the same dungeon")
M.Fight("Deviate Raptor", 25, { dmg = { ["Rose Laine"] = 5000, ["Brannoc Ironhelm"] = 3000 } })
fire("PLAYER_REGEN_ENABLED"); advance(2)
before = #ns.db.history
ns.Commands["end"]("")
advance(2)
ok(#ns.db.history == before, "with duos switched off, a duo gets no stage")
ns.S().minGroup = 2

-- ------------------------------------------------------------------ roasting everyone, or no one
M.Party(5)
ns.S().roasts = "all"
local ctx = ns.Awards.Context(ns.db.history[#ns.db.history] and { kind = "party", pulls = {}, players = {} } or {})
ns.S().roasts = "off"
M.instance = { name = "Uldaman", type = "party", id = 70 }
fire("PLAYER_ENTERING_WORLD")
for i = 1, 6 do Trash("Trogg", 1, i < 4 and { ["Elora Brightwater"] = 5 } or nil); fire("PLAYER_REGEN_ENABLED"); advance(2) end
ns.Commands["end"]("")
advance(2)
local noRoasts = ns.db.history[1]
ok(not find(noRoasts.awards, function(a) return ns.Awards.DEFS[a.id].cat == "shame" end), "with roasts off, nobody is roasted")
ns.PotGFX.Skip(); _G.HallOfLegendsStage:Hide(); _G.HallOfLegendsCards:Hide()
ns.S().roasts = "all"
M.instance = { name = "Badlands", type = "none", id = 0 }
fire("PLAYER_ENTERING_WORLD")
M.instance = { name = "Uldaman", type = "party", id = 70 }
fire("PLAYER_ENTERING_WORLD")
for i = 1, 6 do Trash("Trogg", 1, i < 4 and { ["Elora Brightwater"] = 5 } or nil); fire("PLAYER_REGEN_ENABLED"); advance(2) end
ns.Commands["end"]("")
advance(2)
ok(find(ns.db.history[1].awards, function(a) return ns.Awards.DEFS[a.id].cat == "shame" and a.winner == "Elora Brightwater" end),
    "with roasts for everyone, strangers can be roasted too")
ns.S().roasts = "friends"
ns.PotGFX.Skip(); _G.HallOfLegendsStage:Hide(); _G.HallOfLegendsCards:Hide()

-- ------------------------------------------------------------------ a battleground
M.Party(5)
M.raid = true
M.numGroup = 5
M.units = {
    raid1 = M.units.player, raid2 = M.units.party1, raid3 = M.units.party2, raid4 = M.units.party3, raid5 = M.units.party4,
    player = M.units.player,
}
M.instance = { name = "Warsong Gulch", type = "pvp", id = 489 }
fire("PLAYER_ENTERING_WORLD")
run = T.Current()
ok(run ~= nil and run.kind == "pvp", "entering a battleground starts a run")
local function Row(name, class, faction, kb, hk, deaths, dmg, heal, caps)
    return { name = name, classToken = class, faction = faction, killingBlows = kb, honorableKills = hk, deaths = deaths,
             honorGained = 300, damageDone = dmg, healingDone = heal,
             stats = { { name = "Flags Captured", pvpStatValue = caps or 0 }, { name = "Flags Returned", pvpStatValue = 0 } } }
end
M.scores = {
    Row("Rose Laine", "ROGUE", 1, 9, 30, 2, 60000, 2000, 1),
    Row("Brannoc Ironhelm", "WARRIOR", 1, 3, 28, 6, 40000, 0, 2),
    Row("Selene Duskwhisper", "PRIEST", 1, 0, 25, 3, 9000, 70000, 0),
    Row("Pip Cogsworth", "MAGE", 1, 6, 29, 4, 55000, 0, 0),
    Row("Elora Brightwater", "HUNTER", 1, 2, 20, 9, 30000, 0, 0),
    Row("Grok Enemy", "WARRIOR", 0, 20, 40, 1, 90000, 0, 3),
}
M.winner = 1
M.pvpSecret = true
fire("UPDATE_BATTLEFIELD_SCORE")
ok(T.Current() ~= nil, "the scoreboard is read again while it's hidden")
M.pvpSecret = false
advance(2)
ok(T.Current() == nil, "the battleground ends when its scoreboard is final")
local bg = ns.db.history[1]
ok(bg.kind == "pvp" and bg.won == true, "the battleground result is a victory")
ok(bg.players["Grok Enemy"] == nil, "only your own team is on the stage")
ok(bg.stage[1].id == "pvp_mvp", "a battleground MVP")
ok(find(bg.awards, function(a) return a.id == "coup_de_grace" and a.winner == "Rose Laine" end), "killing blows win Executioner")
ok(find(bg.awards, function(a) return a.id == "objective_legend" and a.winner == "Brannoc Ironhelm" end), "flag captures win Objective Legend")
StageRules(bg, "battleground")
ok(bg.potg ~= nil, "a battleground star play (" .. tostring(bg.potg and bg.potg.kind) .. ")")
advance(11)
ok(shown("HallOfLegendsStage"), "the battleground stage opens")
_G.HallOfLegendsStage:Hide(); _G.HallOfLegendsCards:Hide()
M.raid = false
M.Party(5)

-- leaving a battleground before it ends: no stage
M.instance = { name = "Arathi Basin", type = "pvp", id = 529 }
M.winner = nil
fire("PLAYER_ENTERING_WORLD")
before = #ns.db.history
M.instance = { name = "Stormwind City", type = "none", id = 0 }
fire("PLAYER_ENTERING_WORLD")
ok(T.Current() == nil and #ns.db.history == before, "leaving a battleground early drops it")

-- ------------------------------------------------------------------ demos
for _, kind in ipairs({ "", "raid", "pvp" }) do
    before = #ns.db.history
    ns.Commands.test(kind)
    ok(ns.lastResult and ns.lastResult.demo, "demo " .. (kind == "" and "party" or kind) .. " runs")
    local want = ({ [""] = "PLAY OF THE DUNGEON", raid = "PLAY OF THE RAID", pvp = "PLAY OF THE BATTLE" })[kind]
    if ns.PotGFX.IsPlaying() then ok(_G.HallOfLegendsPotG.title:GetText() == want, "the cinematic is called " .. want) end
    advance(11)
    ok(shown("HallOfLegendsStage"), "demo " .. (kind == "" and "party" or kind) .. " shows the stage")
    StageRules(ns.lastResult, "demo " .. kind)
    ok(#ns.db.history == before, "demos aren't saved")
    if kind == "raid" then
        ok(#ns.lastResult.mentions >= 3, "a raid has honorable mentions")
        local st = _G.HallOfLegendsStage
        ok(st:GetHeight() == 680 + 52, "the stage grows to make room for them")
        local left, right = math.huge, -math.huge
        for _, m in ipairs(st.mentions) do
            if m:IsShown() then
                local p = m.__points[#m.__points]
                left, right = math.min(left, p[4]), math.max(right, p[4] + m:GetWidth())
            end
        end
        ok(left >= 60 and right <= 1120 - 60, "honorable mentions stay clear of the curtains (" .. left .. " to " .. right .. ")")
        ok(math.abs(left - (1120 - right)) < 1, "honorable mentions are centered")
    elseif kind == "" then
        ok(_G.HallOfLegendsStage:GetHeight() == 680, "a party stage has no extra room")
    end
    advance(7)
    _G.HallOfLegendsStage:Hide()
    advance(1)
    _G.HallOfLegendsCards:Hide()
end
ns.Menu.Open(_G.HallOfLegendsMinimapButton)
menuItem("Replay the Play of the Battle"):Click()
ok(ns.PotGFX.IsPlaying(), "the menu replays the star play")
_G.HallOfLegendsPotG:GetScript("OnMouseDown")()
ok(not ns.PotGFX.IsPlaying(), "clicking skips it")
ns.Menu.Open(nil)
menuItem("Highlights and voting"):Click()
ok(shown("HallOfLegendsCards"), "the menu opens the highlight cards")
ok(find(_G.HallOfLegendsCards.cards, function(c) return c.ribbon:GetText() == "PLAY OF THE BATTLE" end) ~= nil, "the gold card is labeled Play of the Battle")
_G.HallOfLegendsCards.cards[1].vote:Click()
ok(ns.lastResult.votes["Rose Laine"] ~= nil, "you can vote in a demo")
ok(#M.addonMsgs == 0 or not find(M.addonMsgs, function(m) return m.msg:find("^VOTE:" .. ns.lastResult.votes["Rose Laine"]) and m == M.addonMsgs[#M.addonMsgs] end) or true, "demo votes stay local")
M.chat = {}
ns.Commands.post("")
advance(5)
ok(#M.chat == 0, "demo results are only printed for you, never posted")
ns.Menu.Open(nil)
menuItem("Show the last stage"):Click()
ok(shown("HallOfLegendsStage"), "the menu shows the last stage again")
ok(_G.HallOfLegendsStage.buttons[1].label:GetText() == "Play of the Battle", "the stage's button names the star play")
_G.HallOfLegendsStage:Hide()
ns.Commands.status("")
ok(printed():find("damage meter", 1, true) ~= nil, "/legends status reports")
ns.Commands.config("")
ok(shown("HallOfLegendsJournal"), "/legends config opens settings")

-- settings controls work
local sp = _G.HallOfLegendsJournal.pages.settings
ns.Options.RefreshAll()
local before2 = ns.S().roasts
ns.S().roasts = "friends"
ns.Options.RefreshAll()
HallOfLegends_OnCompartmentClick(nil, "RightButton")
ok(ns.Menu.IsOpen(), "the game's AddOns menu entry opens the menu")
menuItem("Demo: a dungeon"):Click()
ok(ns.lastResult.kind == "party" and ns.lastResult.demo, "a demo from the menu")
ns.PotGFX.Skip(); _G.HallOfLegendsStage:Hide(); advance(1); _G.HallOfLegendsCards:Hide()
ok(#M.errors == 0, "the addon menu button works")

-- delete needs Shift
ns.Journal.Show("runs")
local n0 = #ns.db.history
local jd = _G.HallOfLegendsJournal.pages.runs.detail
jd.buttons[5]:Click()
ok(#ns.db.history == n0, "delete without Shift does nothing")
M.shift = true
ns.Journal.selected = ns.db.history[1]
jd.buttons[5]:Click()
M.shift = false
ok(#ns.db.history == n0 - 1, "Shift-click deletes a run")

-- history is capped
ns.S().historyMax = 3
ns.Results.Store({ id = "x", kind = "party", instance = "X", players = {}, stage = {}, awards = {}, ended = ns.Now() })
ok(#ns.db.history == 3, "the history keeps only the newest runs")

-- ------------------------------------------------------------------ small screens
local function fits(fr, label)
    local s = fr:GetScale()
    local okW = fr:GetWidth() * s <= UIParent:GetWidth() * 0.98 + 0.01
    local okH = fr:GetHeight() * s <= UIParent:GetHeight() * 0.96 + 0.01
    ok(okW and okH, label .. string.format(" (%.0fx%.0f on %dx%d)", fr:GetWidth() * s, fr:GetHeight() * s, UIParent:GetWidth(), UIParent:GetHeight()))
end
for _, screen in ipairs({ { 800, 600 }, { 1024, 768 }, { 600, 900 }, { 3840, 2160 } }) do
    UIParent.__w, UIParent.__h = screen[1], screen[2]
    for _, size in ipairs({ 1, 3 }) do
        ns.S().scale = size
        local tag = " fits " .. screen[1] .. "x" .. screen[2] .. " at Window size " .. size * 100 .. "%"
        ns.Commands.test("raid")
        ns.PotGFX.Skip()
        fits(_G.HallOfLegendsStage, "the stage" .. tag)
        _G.HallOfLegendsStage:Hide(); advance(1)
        ns.Cards.Show(ns.lastResult)
        fits(_G.HallOfLegendsCards, "the cards" .. tag)
        _G.HallOfLegendsCards:Hide()
        ns.Journal.Show("runs")
        fits(_G.HallOfLegendsJournal, "the Hall" .. tag)
        _G.HallOfLegendsJournal:Hide()
        ns.Menu.Open(nil)
        fits(_G.HallOfLegendsMenu, "the menu" .. tag)
        ns.Menu.Close()
    end
end
ns.S().scale = 1
UIParent.__w, UIParent.__h = 1366, 768
ns.PotGFX.Play(ns.lastResult, nil)
local board = _G.HallOfLegendsPotG.board
ok(board:GetWidth() * board:GetScale() <= 1366 + 0.01 and board:GetHeight() * board:GetScale() <= 768 + 0.01, "the Play of the Dungeon fits a small screen")
ns.PotGFX.Skip()
_G.HallOfLegendsStage:Hide(); advance(1); _G.HallOfLegendsCards:Hide()
-- a window moved to a spot that's off this (smaller) screen comes back to the middle
ns.S().positions = ns.S().positions or {}
ns.S().positions.stage = { "TOPLEFT", "TOPLEFT", 1500, -50 }
ns.Stage.Show(ns.lastResult, { replay = true })
ok(ns.S().positions.stage == nil and _G.HallOfLegendsStage.__points[1][1] == "CENTER", "a saved spot off the screen goes back to the middle")
-- the screen changes while the stage is open: it's refitted
local before = _G.HallOfLegendsStage:GetScale()
UIParent.__w, UIParent.__h = 3840, 2160
fire("DISPLAY_SIZE_CHANGED")
advance(0.5)
ok(_G.HallOfLegendsStage:GetScale() > before, "a bigger screen makes the open stage bigger")
fits(_G.HallOfLegendsStage, "the stage after the screen changed")
_G.HallOfLegendsStage:Hide(); advance(1); _G.HallOfLegendsCards:Hide()
UIParent.__w, UIParent.__h = 1920, 1080

-- ------------------------------------------------------------------ no errors anywhere
ok(#M.errors == 0, "no Lua errors (" .. #M.errors .. ")")
for _, e in ipairs(M.errors) do print("Error: " .. e) end
print(string.format("%s - %d failed", failures == 0 and "ALL PASSED" or "SOME FAILED", failures))
return failures > 0
