-- Hall of Legends — posting the results to chat.
-- Compact: a header with the MVP and the Play of the Dungeon (Raid, Battle), then the stage
-- awards on one line. Full: a line per award. Headline: just the MVP and the star play.
-- Bilingual: award names in English and Spanish, with just the numbers.
-- Raid marks make it easy to read: star for the MVP, circle for the star play, diamond
-- for glory, square for fun and skull for roasts.

local _, ns = ...
local An = {}
ns.Announce = An

local MARK = { mvp = "{rt1}", potg = "{rt2}", glory = "{rt3}", fun = "{rt6}", shame = "{rt8}" }
local MAX = 240 -- bytes per chat line (the game allows 255)

local function Lang(lang) return lang == "both" and "en" or lang end

local function AwardName(id, lang)
    if lang == "both" then
        local en, es = ns.Awards.Name(id, "en"), ns.Awards.Name(id, "es")
        return en == es and en or (en .. " / " .. es)
    end
    return ns.Awards.Name(id, lang)
end

local function Detail(id, args, lang)
    if lang == "both" then
        local v = ns.Awards.ShortValue(id, args)
        return v ~= "" and v or nil
    end
    local d = ns.Awards.Detail(id, args, lang)
    return d ~= "" and d or nil
end

local function Header(result, lang)
    local dur = ns.Duration((result.ended or 0) - (result.started or 0))
    local where = result.instance or "?"
    if result.kind == "pvp" and result.won ~= nil then
        where = where .. " - " .. (result.won and ns.L("VICTORY", Lang(lang)) or ns.L("DEFEAT", Lang(lang)))
    end
    if lang == "both" then
        return ("Hall of Legends / Salón de Leyendas - %s (%s)"):format(where, dur)
    end
    return ns.L("CHAT_HEADER", lang):format(where, dur)
end

local function MvpText(result, lang)
    local e = result.stage and result.stage[1]
    if not e then return nil end
    local d = Detail(e.id, e.args, lang)
    if lang == "both" then
        return MARK.mvp .. " " .. ns.L("CHAT_MVP", "en"):format(e.winner) .. (d and (" (" .. d .. ")") or "")
    end
    return MARK.mvp .. " " .. ns.L("CHAT_MVP", lang):format(e.winner) .. (d and (" - " .. d) or "")
end

local function PotGText(result, lang)
    local c = result.potg
    if not c then return nil end
    local l = Lang(lang)
    local name = lang == "both" and (ns.PlayName(result.kind, "en") .. " / " .. ns.PlayName(result.kind, "es"))
        or ns.PlayName(result.kind, l)
    local where = ns.PotG.Where(c, l)
    return MARK.potg .. " " .. ns.L("CHAT_POTG", l):format(name, c.name) .. " - " .. ns.PotG.Headline(c, l) .. (where ~= "" and (" " .. where) or "")
end

local function AwardText(e, lang)
    local d = ns.Awards.DEFS[e.id]
    local mark = MARK[d and d.cat or "glory"] or MARK.glory
    local det = Detail(e.id, e.args, lang)
    return mark .. " " .. AwardName(e.id, lang) .. ": " .. e.winner .. (det and (" (" .. det .. ")") or "")
end

-- Joins pieces into as few lines as fit.
local function Pack(pieces, sep)
    local lines, cur = {}, ""
    for _, p in ipairs(pieces) do
        if cur == "" then cur = p
        elseif #cur + #sep + #p <= MAX then cur = cur .. sep .. p
        else lines[#lines + 1] = cur; cur = p end
    end
    if cur ~= "" then lines[#lines + 1] = cur end
    return lines
end

function An.Lines(result, lang, format)
    lang = lang or ns.ChatLang()
    format = format or "compact"
    local roasts = ns.S().chat.roasts
    local awards = {}
    for i, e in ipairs(result.stage or {}) do
        local d = ns.Awards.DEFS[e.id]
        if i > 1 and (roasts or not d or d.cat ~= "shame") then awards[#awards + 1] = e end
    end
    local lines = {}
    local head, mvp, potg = Header(result, lang), MvpText(result, lang), PotGText(result, lang)
    if format == "full" then
        lines[#lines + 1] = head
        if mvp then lines[#lines + 1] = mvp end
        if potg then lines[#lines + 1] = potg end
        for _, e in ipairs(awards) do lines[#lines + 1] = AwardText(e, lang) end
        if #(result.mentions or {}) > 0 then
            local pieces = {}
            for _, e in ipairs(result.mentions) do
                local d = ns.Awards.DEFS[e.id]
                if roasts or not d or d.cat ~= "shame" then pieces[#pieces + 1] = AwardName(e.id, lang) .. ": " .. e.winner end
            end
            for _, l in ipairs(Pack(pieces, " · ")) do lines[#lines + 1] = l end
        end
    elseif format == "headline" then
        for _, l in ipairs(Pack({ head, mvp }, " | ")) do lines[#lines + 1] = l end
        if potg then lines[#lines + 1] = potg end
    else
        for _, l in ipairs(Pack({ head, mvp }, " | ")) do lines[#lines + 1] = l end
        if potg then lines[#lines + 1] = potg end
        local pieces = {}
        for _, e in ipairs(awards) do pieces[#pieces + 1] = AwardText(e, lang) end
        for _, l in ipairs(Pack(pieces, "  ")) do lines[#lines + 1] = l end
    end
    for i, l in ipairs(lines) do
        if #l > 255 then
            -- cut on a whole character (Spanish accents are two bytes)
            local cut = 252
            while cut > 1 and l:byte(cut + 1) and l:byte(cut + 1) >= 0x80 and l:byte(cut + 1) < 0xC0 do cut = cut - 1 end
            lines[i] = l:sub(1, cut) .. "..."
        end
    end
    return lines
end

function An.Channel(setting)
    local grouped = IsInGroup and IsInGroup()
    if setting == "self" then return nil end
    if setting == "guild" then return (IsInGuild and IsInGuild()) and "GUILD" or nil end
    if setting == "party" then return grouped and "PARTY" or nil end
    if setting == "raid" then
        if IsInRaid and IsInRaid() then return "RAID" end
        return grouped and "PARTY" or nil
    end
    if IsInGroup and LE_PARTY_CATEGORY_INSTANCE and IsInGroup(LE_PARTY_CATEGORY_INSTANCE) then return "INSTANCE_CHAT" end
    if IsInRaid and IsInRaid() then return "RAID" end
    return grouped and "PARTY" or nil
end

function An.Post(result)
    if not result then ns.Print(ns.L("CHAT_NOTHING")) return end
    local s = ns.S().chat
    local lines = An.Lines(result, ns.ChatLang(), s.format)
    local ch = An.Channel(s.channel)
    if result.demo then ch = nil end
    for i, line in ipairs(lines) do
        ns.After((i - 1) * 0.5, function()
            local send = (C_ChatInfo and C_ChatInfo.SendChatMessage) or SendChatMessage
            if ch and send then
                ns.MarkSent(line)
                local ok = pcall(send, line, ch)
                if not ok then ns.Print(line) end
            else
                ns.Print(line)
            end
        end)
    end
    if not ch then ns.After(#lines * 0.5, function() ns.Print(ns.L("CHAT_SENT_SELF")) end) end
end
