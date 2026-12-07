-- Hall of Legends — the awards stage.
-- Velvet curtains part on a great hall of heroes, spotlights come on one by one, and five
-- players stand on marble pedestals doing their award's emote: the MVP in the middle on the
-- tallest one, in front of the stairs. Big groups get honorable mentions on a dark marble band
-- below. Hover anyone for the details. (Painted art: Textures/hall, curtain, beam, marble_*,
-- medallion; the sources are in art/.)

local _, ns = ...
local U = ns.UI
local St = {}
ns.Stage = St

local W, H = 1120, 680
local FLOOR = 170     -- height of the floor line above the bottom of the hall
local BAND_H = 112    -- the dark marble band for honorable mentions (raids, battlegrounds)...
local MENTIONS_H = 52 -- ...which takes the empty floor under the plaques plus this much more
local MW, MH = 188, 46 -- one honorable mention
-- center, inner left, inner right, outer left, outer right
local SLOTS = {
    { x = 0, ped = 100, mw = 250, mh = 320, big = true, medal = 84 },
    { x = -225, ped = 74, mw = 205, mh = 265, medal = 66 },
    { x = 225, ped = 74, mw = 205, mh = 265, medal = 66 },
    { x = -430, ped = 54, mw = 190, mh = 245, medal = 52 },
    { x = 430, ped = 54, mw = 190, mh = 245, medal = 52 },
}
local CONFETTI = 46
local f

local function Pedestal(parent, hall, slot)
    local w = slot.mw * 0.78
    local p = CreateFrame("Frame", nil, parent)
    p:SetSize(w, slot.ped)
    p:SetPoint("BOTTOM", hall, "BOTTOM", slot.x, FLOOR)
    local stone = U.Image(p, "ARTWORK", "marble_light", 0.74, 0.72, 0.69, 1)
    stone:SetAllPoints()
    -- a piece of the marble at its real shape, a different piece for each pedestal
    local v = (slot.x + 450) / 900 * 0.45
    stone:SetTexCoord(0, 1, v, math.min(1, v + slot.ped / w))
    local shade = U.Tex(p, "ARTWORK", 1, 1, 1, 1, 1)
    shade:SetAllPoints()
    U.Gradient(shade, "VERTICAL", 0, 0, 0, 0.65, 0, 0, 0, 0.05)
    local cap = U.Tex(p, "OVERLAY", 0.84, 0.81, 0.76, 0.9)
    cap:SetPoint("TOPLEFT", -6, 6); cap:SetPoint("TOPRIGHT", 6, 6); cap:SetHeight(8)
    local trim = U.Tex(p, "OVERLAY", U.GOLD[1], U.GOLD[2], U.GOLD[3], 0.9)
    trim:SetPoint("TOPLEFT", cap, "BOTTOMLEFT", 6, 0); trim:SetPoint("TOPRIGHT", cap, "BOTTOMRIGHT", -6, 0); trim:SetHeight(2)
    local base = U.Tex(p, "OVERLAY", 0.2, 0.18, 0.16, 1)
    base:SetPoint("BOTTOMLEFT", -6, 0); base:SetPoint("BOTTOMRIGHT", 6, 0); base:SetHeight(6)
    -- the award's icon in the gold medallion on the front
    p.medal = U.Medallion(p, slot.medal)
    p.medal:SetPoint("CENTER", p, "CENTER", 0, -1)
    p.medal:SetFrameLevel(p:GetFrameLevel() + 2)
    return p
end

local function Slot(parent, hall, slot, i)
    local s = {}
    s.def = slot
    s.spot = U.Image(parent, "BORDER", "beam", 1, 0.96, 0.88, 0, "ADD")
    s.spot:SetSize(slot.mw * 1.6, H - 90 - (FLOOR - 30))
    s.spot:SetPoint("BOTTOM", hall, "BOTTOM", slot.x, FLOOR - 30)
    s.pool = U.Image(parent, "BORDER", "glow", 1, 0.9, 0.7, 0, "ADD")
    s.pool:SetSize(slot.mw * 1.4, 60)
    s.pool:SetPoint("CENTER", hall, "BOTTOM", slot.x, FLOOR + 4)
    s.ped = Pedestal(parent, hall, slot)
    s.halo = U.Image(parent, "ARTWORK", "glow", 1, 1, 1, 0, "ADD")
    s.halo:SetSize(slot.mw * 1.3, slot.mh * 1.1)
    s.halo:SetPoint("BOTTOM", s.ped, "TOP", 0, -10)
    s.model = U.ModelBox(parent, slot.mw, slot.mh)
    s.model:SetPoint("BOTTOM", s.ped, "TOP", 0, -4)
    s.model:SetFrameLevel(parent:GetFrameLevel() + 3)

    local plaque = CreateFrame("Frame", nil, parent)
    plaque:SetSize(slot.mw + 10, 110)
    plaque:SetPoint("TOP", hall, "BOTTOM", slot.x, FLOOR - 6)
    plaque:SetFrameLevel(parent:GetFrameLevel() + 4)
    s.plaque = plaque
    s.award = U.Text(plaque, slot.big and 22 or 17, U.TITLE, "OUTLINE")
    s.award:SetPoint("TOP", 0, 0)
    s.name = U.Text(plaque, slot.big and 15 or 13)
    s.name:SetPoint("TOP", s.award, "BOTTOM", 0, -3)
    s.detail = U.Text(plaque, 11)
    s.detail:SetPoint("TOP", s.name, "BOTTOM", 0, -3)
    s.detail:SetTextColor(0.85, 0.82, 0.76)
    -- hover for the details
    local hover = CreateFrame("Frame", nil, parent)
    hover:SetPoint("TOPLEFT", s.model, "TOPLEFT")
    hover:SetPoint("BOTTOMRIGHT", plaque, "BOTTOMRIGHT", 0, 30)
    hover:SetFrameLevel(parent:GetFrameLevel() + 6)
    hover:EnableMouse(true)
    U.Tooltip(hover, function(tt) St.SlotTooltip(tt, s) end)
    s.hover = hover
    return s
end

local function Curtain(parent, side)
    local c = CreateFrame("Frame", nil, parent)
    c:SetFrameLevel(parent:GetFrameLevel() + 8)
    c:SetPoint("TOP" .. side, parent, "TOP" .. side, 0, 0)
    c:SetPoint("BOTTOM" .. side, parent, "BOTTOM" .. side, 0, 0)
    local t = U.Image(c, "ARTWORK", "curtain", 1, 1, 1, 1)
    t:SetAllPoints()
    c.tex, c.side = t, side
    local edge = U.Tex(c, "OVERLAY", 1, 1, 1, 1)
    edge:SetWidth(40)
    if side == "LEFT" then
        edge:SetPoint("TOPRIGHT"); edge:SetPoint("BOTTOMRIGHT")
        U.Gradient(edge, "HORIZONTAL", 0, 0, 0, 0, 0, 0, 0, 0.55)
    else
        edge:SetPoint("TOPLEFT"); edge:SetPoint("BOTTOMLEFT")
        U.Gradient(edge, "HORIZONTAL", 0, 0, 0, 0.55, 0, 0, 0, 0)
    end
    return c
end

-- Opening the curtains shows less of the fabric instead of squashing it.
local function CurtainWidth(c, w)
    c:SetWidth(w)
    local frac = math.max(0.01, math.min(1, w / (W / 2)))
    if c.side == "LEFT" then c.tex:SetTexCoord(1 - frac, 1, 0, 1) else c.tex:SetTexCoord(0, frac, 0, 1) end
end

local function Build()
    f = CreateFrame("Frame", "HallOfLegendsStage", UIParent)
    f:SetSize(W, H)
    f.fill = 0.68
    f:SetFrameStrata("DIALOG")
    f:SetToplevel(true)
    f:EnableMouse(true)
    f:Hide()
    U.Movable(f, "stage")
    if UISpecialFrames then table.insert(UISpecialFrames, "HallOfLegendsStage") end
    -- the hall itself (W x H) sits at the top; in raids and battlegrounds the window grows
    -- below it to make room for the honorable mentions
    local hall = CreateFrame("Frame", nil, f)
    hall:SetPoint("TOPLEFT"); hall:SetPoint("TOPRIGHT"); hall:SetHeight(H)
    f.hall = hall

    -- the hall: dark back wall, columns, a gold rail, the floor
    local bg = U.Tex(f, "BACKGROUND", 0, 0, 0, 1, -8)
    bg:SetAllPoints()
    local backdrop = U.Image(f, "BACKGROUND", "hall", 0.78, 0.76, 0.8, 1, nil, -6)
    backdrop:SetAllPoints(hall)
    -- darker at the top (so the title reads over the rose window) and at the bottom (the plaques)
    local top = U.Tex(f, "BACKGROUND", 1, 1, 1, 1, -4)
    top:SetPoint("TOPLEFT", hall, "TOPLEFT"); top:SetPoint("TOPRIGHT", hall, "TOPRIGHT"); top:SetHeight(H * 0.3)
    U.Gradient(top, "VERTICAL", 0, 0, 0, 0, 0, 0, 0, 0.82)
    local low = U.Tex(f, "BACKGROUND", 1, 1, 1, 1, -4)
    low:SetPoint("BOTTOMLEFT", hall, "BOTTOMLEFT"); low:SetPoint("BOTTOMRIGHT", hall, "BOTTOMRIGHT"); low:SetHeight(FLOOR + 30)
    U.Gradient(low, "VERTICAL", 0, 0, 0, 0.88, 0, 0, 0, 0)
    -- the dark marble band under the hall (only there when there are honorable mentions)
    local band = U.Image(f, "BACKGROUND", "marble_dark", 0.55, 0.52, 0.55, 1, nil, -3)
    band:SetPoint("BOTTOMLEFT"); band:SetPoint("BOTTOMRIGHT"); band:SetHeight(BAND_H)
    band:SetTexCoord(0, 1, 0, BAND_H / W)
    f.band = band
    f.bandLine = U.Tex(f, "BORDER", U.GOLD[1], U.GOLD[2], U.GOLD[3], 0.8)
    f.bandLine:SetPoint("BOTTOMLEFT", 0, BAND_H); f.bandLine:SetPoint("BOTTOMRIGHT", 0, BAND_H)
    f.bandLine:SetHeight(2)
    f.floorGlow = U.Image(f, "BORDER", "glow", 1, 0.85, 0.6, 0.18, "ADD")
    f.floorGlow:SetSize(W * 0.9, 110)
    f.floorGlow:SetPoint("CENTER", hall, "BOTTOM", 0, FLOOR)
    local vig = U.Image(f, "OVERLAY", "vignette", 1, 1, 1, 0.75)
    vig:SetAllPoints()
    U.Border(f, U.GOLD[1], U.GOLD[2], U.GOLD[3], 0.6, 2)

    f.slots = {}
    for i, slot in ipairs(SLOTS) do f.slots[i] = Slot(f, hall, slot, i) end

    -- title
    f.title = U.Text(f, 36, U.TITLE, "OUTLINE")
    f.title:SetPoint("TOP", 0, -16)
    f.title:SetTextColor(U.GOLD[1], U.GOLD[2], U.GOLD[3])
    f.titleStreak = U.Image(f, "ARTWORK", "streak", U.GOLD[1], U.GOLD[2], U.GOLD[3], 0.35, "ADD")
    f.titleStreak:SetSize(700, 70)
    f.titleStreak:SetPoint("CENTER", f.title, "CENTER")
    f.sub = U.Text(f, 13)
    f.sub:SetPoint("TOP", f.title, "BOTTOM", 0, -4)
    f.sub:SetTextColor(0.85, 0.8, 0.7)

    -- honorable mentions (raids and battlegrounds): small plaques in a centered row
    f.mentions = {}
    for i = 1, 5 do
        local m = CreateFrame("Frame", nil, f)
        m:SetSize(MW, MH)
        m:SetFrameLevel(f:GetFrameLevel() + 5)
        local bgm = U.Tex(m, "BACKGROUND", 1, 1, 1, 1)
        bgm:SetAllPoints()
        U.Gradient(bgm, "VERTICAL", 0.02, 0.015, 0.02, 0.85, 0.12, 0.09, 0.1, 0.85)
        U.Border(m, U.GOLD[1], U.GOLD[2], U.GOLD[3], 0.45, 1)
        local edge = U.Medallion(m, 46)
        edge:SetPoint("LEFT", 0, 0)
        m.medal = edge
        m.award = U.Text(m, 13, U.TITLE, "OUTLINE")
        m.award:SetPoint("TOPLEFT", edge, "TOPRIGHT", 8, -2)
        m.award:SetJustifyH("LEFT")
        m.name = U.Text(m, 11)
        m.name:SetPoint("BOTTOMLEFT", edge, "BOTTOMRIGHT", 8, 2)
        m.name:SetJustifyH("LEFT")
        m:EnableMouse(true)
        U.Tooltip(m, function(tt, self)
            if not self.entry then return end
            local e = self.entry
            local d = ns.Awards.DEFS[e.id]
            local col = U.CAT[d and d.cat or "glory"] or U.GOLD
            tt:AddLine(ns.Awards.Name(e.id), col[1], col[2], col[3])
            tt:AddLine(e.winner, ns.ClassRGB(self.class))
            tt:AddLine(ns.Awards.Detail(e.id, e.args), 1, 1, 1, true)
        end)
        m:Hide()
        f.mentions[i] = m
    end
    f.mentionsLabel = U.Text(f, 12, U.FONT, "OUTLINE")
    f.mentionsLabel:SetPoint("BOTTOM", f, "BOTTOM", 0, 44 + MH + 6)
    f.mentionsLabel:SetTextColor(U.GOLD[1], U.GOLD[2], U.GOLD[3])
    f.mentionsLineL = U.Tex(f, "OVERLAY", U.GOLD[1], U.GOLD[2], U.GOLD[3], 0.6)
    f.mentionsLineL:SetSize(140, 1); f.mentionsLineL:SetPoint("RIGHT", f.mentionsLabel, "LEFT", -10, 0)
    f.mentionsLineR = U.Tex(f, "OVERLAY", U.GOLD[1], U.GOLD[2], U.GOLD[3], 0.6)
    f.mentionsLineR:SetSize(140, 1); f.mentionsLineR:SetPoint("LEFT", f.mentionsLabel, "RIGHT", 10, 0)

    -- confetti for the MVP
    f.confetti = {}
    local palette = { { 0.95, 0.8, 0.35 }, { 0.9, 0.3, 0.35 }, { 0.4, 0.75, 1 }, { 0.6, 1, 0.6 }, { 1, 1, 1 } }
    for i = 1, CONFETTI do
        local c = f:CreateTexture(nil, "OVERLAY", nil, 7)
        c:SetTexture(U.TEX .. "confetti.tga")
        local col = palette[(i % #palette) + 1]
        c:SetVertexColor(col[1], col[2], col[3], 1)
        c:SetSize(7, 11)
        c:Hide()
        c.x0 = (math.random() - 0.5) * 520
        c.speed = 120 + math.random() * 160
        c.sway = 10 + math.random() * 30
        c.phase = math.random() * 6.28
        c.delay = math.random() * 0.9
        f.confetti[i] = c
    end

    -- curtains in front of it all
    f.curtainL = Curtain(f, "LEFT")
    f.curtainR = Curtain(f, "RIGHT")
    local valance = CreateFrame("Frame", nil, f)
    valance:SetFrameLevel(f:GetFrameLevel() + 9)
    valance:SetPoint("TOPLEFT"); valance:SetPoint("TOPRIGHT"); valance:SetHeight(18)
    local vt = U.Image(valance, "ARTWORK", "curtain", 0.8, 0.8, 0.8, 1)
    vt:SetAllPoints()
    vt:SetTexCoord(0, 1, 0.02, 0.08)
    local vf = U.Tex(valance, "OVERLAY", U.GOLD[1], U.GOLD[2], U.GOLD[3], 0.9)
    vf:SetPoint("BOTTOMLEFT"); vf:SetPoint("BOTTOMRIGHT"); vf:SetHeight(3)

    -- buttons
    local bar = CreateFrame("Frame", nil, f)
    bar:SetSize(W, 30)
    bar:SetPoint("BOTTOM", 0, 12)
    bar:SetFrameLevel(f:GetFrameLevel() + 10)
    f.buttons = {}
    local defs = {
        { key = "PLAY", fn = function() if f.result then ns.PotGFX.Play(f.result, nil) end end },
        { key = "BTN_CARDS", fn = function() if f.result then ns.Cards.Show(f.result) end end },
        { key = "BTN_POST", fn = function() if f.result then ns.Announce.Post(f.result) end end },
        { key = "BTN_RESULTS", fn = function() if f.result and ns.Journal then ns.Journal.ShowRun(f.result.id, f.result) end end },
        { key = "BTN_CLOSE", fn = function() f:Hide() end },
    }
    local bw, gap = 150, 10
    local x0 = -((#defs * bw + (#defs - 1) * gap) / 2) + bw / 2
    for i, d in ipairs(defs) do
        local b = U.Button(bar, "", bw, 26, d.fn)
        b:SetPoint("CENTER", bar, "CENTER", x0 + (i - 1) * (bw + gap), 0)
        b.key = d.key
        f.buttons[i] = b
    end
    local close = U.CloseButton(f)
    close:SetFrameLevel(f:GetFrameLevel() + 12)

    f:SetScript("OnMouseDown", function(self, button)
        if button == "LeftButton" and U and self.playing then U.Stop(self, true) end
    end)
    f:SetScript("OnHide", function(self)
        U.Stop(self, true)
        for _, c in ipairs(self.confetti) do c:Hide() end
        local r = self.result
        if r and ns.S().cards and not r.cardsShown and not self.replay and #(r.highlights or {}) >= 2 then
            r.cardsShown = true
            ns.After(0.2, function() ns.Cards.Show(r) end)
        end
    end)
    ns.On("HOL_ADDON_USERS", function() if f:IsShown() then St.Stars() end end)
end

function St.SlotTooltip(tt, s)
    local e, r = s.entry, f and f.result
    if not e or not r then return end
    local lang = ns.Lang()
    local d = ns.Awards.DEFS[e.id]
    local col = U.CAT[d and d.cat or "glory"] or U.GOLD
    tt:AddLine(ns.Awards.Name(e.id, lang), col[1], col[2], col[3])
    local p = r.players[e.winner] or {}
    tt:AddLine(e.winner, ns.ClassRGB(p.class))
    tt:AddLine(ns.Awards.Detail(e.id, e.args, lang), 1, 1, 1, true)
    local other = lang == "es" and "en" or "es"
    tt:AddLine(ns.Awards.Name(e.id, other), 0.6, 0.6, 0.6)
    if p.dmg or p.heal then
        tt:AddLine(" ")
        if (p.dmg or 0) > 0 then tt:AddDoubleLine(ns.L("DAMAGE", lang), ns.Short(p.dmg), 0.8, 0.8, 0.8, 1, 1, 1) end
        if (p.heal or 0) > 0 then tt:AddDoubleLine(ns.L("HEALING", lang), ns.Short(p.heal), 0.8, 0.8, 0.8, 1, 1, 1) end
        if (p.taken or 0) > 0 and r.kind ~= "pvp" then tt:AddDoubleLine(ns.L("TAKEN", lang), ns.Short(p.taken), 0.8, 0.8, 0.8, 1, 1, 1) end
    end
    if ns.addonUsers[e.winner] then tt:AddLine(ns.L("HAS_ADDON", lang), U.GOLD[1], U.GOLD[2], U.GOLD[3]) end
end

-- A little gold star before the names of players who have the addon.
local STAR = "|T" .. ns.PATH .. "Textures\\spark.tga:14:14:0:0:32:32:0:32:0:32:232:194:92|t "
function St.Stars()
    for _, s in ipairs(f.slots) do
        if s.entry then
            s.name:SetText((ns.addonUsers[s.entry.winner] and STAR or "") .. s.entry.winner)
        end
    end
end

local function Subtitle(r, lang)
    local parts = { r.instance or "?" }
    parts[#parts + 1] = ns.Duration((r.ended or 0) - (r.started or 0))
    if r.kind == "pvp" then
        if r.won ~= nil then parts[#parts + 1] = r.won and ns.L("VICTORY", lang) or ns.L("DEFEAT", lang) end
    else
        parts[#parts + 1] = ns.L("BOSSES_WIPES", lang):format(r.bossKills or 0, r.wipes or 0)
    end
    if date and r.ended then parts[#parts + 1] = date("%Y-%m-%d %H:%M", r.ended) end
    if r.demo then parts[#parts + 1] = ns.L("DEMO", lang) end
    return table.concat(parts, "  ·  ")
end

-- Which slot each stage entry stands in: 1 center, then inner left/right, then outer.
local ORDER = { 1, 2, 3, 4, 5 }

function St.Show(result, opts)
    opts = opts or {}
    if not result then return end
    if not f then Build() end
    f.result = result
    f.replay = opts.replay
    local lang = ns.Lang()
    local ments = result.mentions or {}
    f:SetHeight(H + (#ments > 0 and MENTIONS_H or 0))
    U.ApplyScale(f)
    U.Place(f, "stage", { "CENTER", UIParent, "CENTER", 0, 40 })
    f.title:SetText(ns.Upper(ns.L("TITLE", lang)))
    U.Fit(f.sub, Subtitle(result, lang), W - 160, 13)
    for i, b in ipairs(f.buttons) do
        b:SetLabel(b.key == "PLAY" and ns.PlayName(result.kind, lang) or ns.L(b.key, lang))
        U.Fit(b.label, b.label:GetText(), b:GetWidth() - 12, 12)
    end
    f.buttons[1]:SetEnabled(result.potg ~= nil)
    f.buttons[2]:SetEnabled(#(result.highlights or {}) > 0)

    local stage = result.stage or {}
    local n = #stage
    for i, s in ipairs(f.slots) do
        local e = stage[ORDER[i]]
        -- a duo stands side by side
        local x = s.def.x
        if n == 2 then x = (i == 1) and -110 or 110 end
        s.ped:SetPoint("BOTTOM", f.hall, "BOTTOM", x, FLOOR)
        s.spot:SetPoint("BOTTOM", f.hall, "BOTTOM", x, FLOOR - 30)
        s.pool:SetPoint("CENTER", f.hall, "BOTTOM", x, FLOOR + 4)
        s.plaque:SetPoint("TOP", f.hall, "BOTTOM", x, FLOOR - 6)
        s.entry = e
        local parts = { s.spot, s.pool, s.ped, s.halo, s.model, s.plaque, s.hover }
        if e then
            for _, w in ipairs(parts) do w:Show() end
            local d = ns.Awards.DEFS[e.id] or {}
            local col = U.CAT[d.cat or "glory"] or U.GOLD
            local big = s.def.big
            U.Fit(s.award, ns.Awards.Name(e.id, lang), s.def.mw + 10, big and 22 or 17, U.TITLE, "OUTLINE")
            s.award:SetTextColor(col[1], col[2], col[3])
            local p = result.players[e.winner] or {}
            U.Fit(s.name, e.winner, s.def.mw + 10, big and 15 or 13)
            s.name:SetTextColor(ns.ClassRGB(p.class))
            U.Fit(s.detail, ns.Awards.Detail(e.id, e.args, lang), s.def.mw, 11, nil, nil, 2)
            s.ped.medal:SetIcon(d.icon)
            local cr, cg, cb = ns.ClassRGB(p.class)
            s.halo:SetVertexColor(cr, cg, cb, 0)
            U.ShowPerson(s.model, U.Person(result, e.winner), { anim = d.anim or 0, dist = 1.1, facing = (s.def.x or 0) / -1400 })
        else
            for _, w in ipairs(parts) do w:Hide() end
        end
    end
    St.Stars()

    local nm = math.min(#ments, #f.mentions)
    local x0 = (W - (nm * MW + (nm - 1) * 10)) / 2
    for i, m in ipairs(f.mentions) do
        local e = ments[i]
        m.entry = e
        if e then
            local p = result.players[e.winner] or {}
            local d = ns.Awards.DEFS[e.id] or {}
            local col = U.CAT[d.cat or "glory"] or U.GOLD
            m.class = p.class
            m.medal:SetIcon(d.icon)
            U.Fit(m.award, ns.Awards.Name(e.id, lang), MW - 58, 13, U.TITLE, "OUTLINE")
            m.award:SetTextColor(col[1], col[2], col[3])
            U.Fit(m.name, e.winner, MW - 58, 11)
            m.name:SetTextColor(ns.ClassRGB(p.class))
            m:ClearAllPoints()
            m:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", x0 + (i - 1) * (MW + 10), 44)
            m:Show()
        else
            m:Hide()
        end
    end
    f.mentionsLabel:SetText(nm > 0 and ns.Upper(ns.L("HONORABLE", lang)) or "")
    f.band:SetShown(nm > 0); f.bandLine:SetShown(nm > 0)
    f.mentionsLineL:SetShown(nm > 0); f.mentionsLineR:SetShown(nm > 0)

    St.Play()
    f:Show()
    U.Sound("open")
    if ns.S().screenshot and not opts.replay and not result.demo and Screenshot then
        ns.After(4, function() if f:IsShown() then pcall(Screenshot) end end)
    end
end

-- The reveal: curtains part, outer slots light up first, the MVP last with confetti.
function St.Play()
    U.Stop(f)
    local half = W / 2
    local order = { 5, 4, 3, 2, 1 }
    local reveal = {}
    for k, i in ipairs(order) do reveal[i] = 1.0 + (k - 1) * 0.35 end
    for _, s in ipairs(f.slots) do
        s.model:SetAlpha(0); s.plaque:SetAlpha(0); s.spot:SetAlpha(0); s.pool:SetAlpha(0)
    end
    for _, c in ipairs(f.confetti) do c:Hide() end
    for _, m in ipairs(f.mentions) do m:SetAlpha(0) end
    f.mentionsLabel:SetAlpha(0); f.mentionsLineL:SetAlpha(0); f.mentionsLineR:SetAlpha(0)
    CurtainWidth(f.curtainL, half); CurtainWidth(f.curtainR, half)
    f.playing = true
    local sounded = {}
    local Span, Out = U.Span, U.Out
    U.Animate(f, 6.5, function(_, time)
        local c = Out(Span(time, 0.25, 1.25))
        local w = half - (half - 50) * c
        CurtainWidth(f.curtainL, w); CurtainWidth(f.curtainR, w)
        for i, s in ipairs(f.slots) do
            if s.entry then
                local t0 = reveal[i]
                local a = Span(time, t0, t0 + 0.35)
                local big = i == 1
                s.spot:SetAlpha((big and 0.5 or 0.38) * a + 0.04 * math.sin(time * 3 + i) * a)
                s.pool:SetAlpha(0.45 * a)
                s.model:SetAlpha(Out(a))
                s.plaque:SetAlpha(Out(Span(time, t0 + 0.15, t0 + 0.55)))
                local cr, cg, cb = ns.ClassRGB((f.result.players[s.entry.winner] or {}).class)
                s.halo:SetVertexColor(cr, cg, cb, (big and 0.35 or 0.18) * a)
                if a > 0 and not sounded[i] then
                    sounded[i] = true
                    local d = ns.Awards.DEFS[s.entry.id]
                    U.Sound(big and "fanfare" or (d and d.cat == "shame" and "roast" or "award"))
                end
            end
        end
        local ma = Span(time, 2.6, 3.2)
        for k, m in ipairs(f.mentions) do m:SetAlpha(Span(time, 2.6 + k * 0.08, 3.1 + k * 0.08)) end
        f.mentionsLabel:SetAlpha(ma); f.mentionsLineL:SetAlpha(ma); f.mentionsLineR:SetAlpha(ma)
        -- confetti over the MVP
        local ct = time - reveal[1]
        if ct > 0 then
            for _, p in ipairs(f.confetti) do
                local tt = ct - p.delay
                if tt > 0 and tt < 4.5 then
                    p:Show()
                    local y = H - 40 - p.speed * tt
                    p:ClearAllPoints()
                    p:SetPoint("CENTER", f.hall, "BOTTOM", p.x0 + math.sin(p.phase + tt * 3) * p.sway, y)
                    p:SetAlpha(1 - U.Span(tt, 3.2, 4.5))
                    if p.SetRotation then pcall(p.SetRotation, p, p.phase + tt * 4) end
                else
                    p:Hide()
                end
            end
        end
    end, function()
        f.playing = false
        for _, p in ipairs(f.confetti) do p:Hide() end
    end)
end

function St.Hide() if f then f:Hide() end end
function St.IsShown() return f ~= nil and f:IsShown() end
