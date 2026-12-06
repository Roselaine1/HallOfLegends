-- Hall of Legends — the awards stage.
-- Velvet curtains part, spotlights come on one by one, and five players stand on marble
-- pedestals doing their award's emote: the MVP in the middle on the tallest one. Big groups
-- get honorable mentions along the bottom. Hover anyone for the details.

local _, ns = ...
local U = ns.UI
local St = {}
ns.Stage = St

local W, H = 1120, 680
local FLOOR = 170 -- height of the floor line from the bottom
-- center, inner left, inner right, outer left, outer right
local SLOTS = {
    { x = 0, ped = 96, mw = 250, mh = 330, big = true },
    { x = -225, ped = 64, mw = 205, mh = 275 },
    { x = 225, ped = 64, mw = 205, mh = 275 },
    { x = -430, ped = 40, mw = 190, mh = 255 },
    { x = 430, ped = 40, mw = 190, mh = 255 },
}
local CONFETTI = 46
local f

local function Pedestal(parent, slot)
    local w = slot.mw * 0.78
    local p = CreateFrame("Frame", nil, parent)
    p:SetSize(w, slot.ped)
    p:SetPoint("BOTTOM", parent, "BOTTOM", slot.x, FLOOR)
    local stone = U.Image(p, "ARTWORK", "marble", 0.78, 0.74, 0.70, 1)
    stone:SetAllPoints()
    local shade = U.Tex(p, "ARTWORK", 1, 1, 1, 1, 1)
    shade:SetAllPoints()
    U.Gradient(shade, "VERTICAL", 0, 0, 0, 0.65, 0, 0, 0, 0.05)
    local cap = U.Tex(p, "OVERLAY", 0.95, 0.92, 0.88, 0.9)
    cap:SetPoint("TOPLEFT", -6, 6); cap:SetPoint("TOPRIGHT", 6, 6); cap:SetHeight(8)
    local trim = U.Tex(p, "OVERLAY", U.GOLD[1], U.GOLD[2], U.GOLD[3], 0.9)
    trim:SetPoint("TOPLEFT", cap, "BOTTOMLEFT", 6, 0); trim:SetPoint("TOPRIGHT", cap, "BOTTOMRIGHT", -6, 0); trim:SetHeight(2)
    local base = U.Tex(p, "OVERLAY", 0.2, 0.18, 0.16, 1)
    base:SetPoint("BOTTOMLEFT", -6, 0); base:SetPoint("BOTTOMRIGHT", 6, 0); base:SetHeight(6)
    -- the award's icon on the front
    local frame = CreateFrame("Frame", nil, p)
    local size = slot.big and 44 or 34
    frame:SetSize(size + 4, size + 4)
    frame:SetPoint("CENTER", p, "CENTER", 0, -2)
    local edge = U.Tex(frame, "BACKGROUND", U.GOLD[1], U.GOLD[2], U.GOLD[3], 1)
    edge:SetAllPoints()
    p.icon = frame:CreateTexture(nil, "ARTWORK")
    p.icon:SetPoint("TOPLEFT", 2, -2); p.icon:SetPoint("BOTTOMRIGHT", -2, 2)
    p.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    return p
end

local function Slot(parent, slot, i)
    local s = {}
    s.def = slot
    s.spot = U.Image(parent, "BORDER", "spot", 1, 0.95, 0.8, 0, "ADD")
    s.spot:SetSize(slot.mw * 1.6, H - 90 - (FLOOR - 30))
    s.spot:SetPoint("BOTTOM", parent, "BOTTOM", slot.x, FLOOR - 30)
    s.pool = U.Image(parent, "BORDER", "glow", 1, 0.9, 0.7, 0, "ADD")
    s.pool:SetSize(slot.mw * 1.4, 60)
    s.pool:SetPoint("CENTER", parent, "BOTTOM", slot.x, FLOOR + 4)
    s.ped = Pedestal(parent, slot)
    s.halo = U.Image(parent, "ARTWORK", "glow", 1, 1, 1, 0, "ADD")
    s.halo:SetSize(slot.mw * 1.3, slot.mh * 1.1)
    s.halo:SetPoint("BOTTOM", s.ped, "TOP", 0, -10)
    s.model = U.ModelBox(parent, slot.mw, slot.mh)
    s.model:SetPoint("BOTTOM", s.ped, "TOP", 0, -4)
    s.model:SetFrameLevel(parent:GetFrameLevel() + 3)

    local plaque = CreateFrame("Frame", nil, parent)
    plaque:SetSize(slot.mw + 10, 110)
    plaque:SetPoint("TOP", parent, "BOTTOM", slot.x, FLOOR - 6)
    plaque:SetFrameLevel(parent:GetFrameLevel() + 4)
    s.plaque = plaque
    s.award = U.Text(plaque, slot.big and 22 or 17, U.TITLE, "OUTLINE")
    s.award:SetPoint("TOP", 0, 0)
    s.award:SetWidth(slot.mw + 10)
    s.name = U.Text(plaque, slot.big and 15 or 13)
    s.name:SetPoint("TOP", s.award, "BOTTOM", 0, -3)
    s.name:SetWidth(slot.mw + 10)
    s.detail = U.Text(plaque, 11)
    s.detail:SetPoint("TOP", s.name, "BOTTOM", 0, -3)
    s.detail:SetWidth(slot.mw)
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
    c:SetHeight(H)
    c:SetPoint("TOP" .. side, parent, "TOP" .. side, 0, 0)
    local t = U.Image(c, "ARTWORK", "curtain", 0.55, 0.06, 0.09, 1)
    t:SetAllPoints()
    local edge = U.Tex(c, "OVERLAY", 1, 1, 1, 1)
    edge:SetWidth(40)
    if side == "LEFT" then
        edge:SetPoint("TOPRIGHT"); edge:SetPoint("BOTTOMRIGHT")
        U.Gradient(edge, "HORIZONTAL", 0, 0, 0, 0, 0, 0, 0, 0.55)
    else
        edge:SetPoint("TOPLEFT"); edge:SetPoint("BOTTOMLEFT")
        U.Gradient(edge, "HORIZONTAL", 0, 0, 0, 0.55, 0, 0, 0, 0)
    end
    local fringe = U.Tex(c, "OVERLAY", U.GOLD[1], U.GOLD[2], U.GOLD[3], 0.85)
    fringe:SetPoint("BOTTOMLEFT"); fringe:SetPoint("BOTTOMRIGHT"); fringe:SetHeight(4)
    return c
end

local function Build()
    f = CreateFrame("Frame", "HallOfLegendsStage", UIParent)
    f:SetSize(W, H)
    f.fill = 0.72
    f:SetFrameStrata("DIALOG")
    f:SetToplevel(true)
    f:EnableMouse(true)
    f:Hide()
    U.Movable(f, "stage")
    if UISpecialFrames then table.insert(UISpecialFrames, "HallOfLegendsStage") end

    -- the hall: dark back wall, columns, a gold rail, the floor
    local bg = U.Tex(f, "BACKGROUND", 1, 1, 1, 1)
    bg:SetAllPoints()
    U.Gradient(bg, "VERTICAL", 0.02, 0.015, 0.025, 1, 0.09, 0.05, 0.11, 1)
    for _, x in ipairs({ -330, -110, 110, 330 }) do
        local col = U.Image(f, "BACKGROUND", "marble", 0.35, 0.3, 0.38, 0.22)
        col:SetSize(54, H - FLOOR - 70)
        col:SetPoint("BOTTOM", f, "BOTTOM", x, FLOOR)
    end
    local floor = U.Image(f, "BORDER", "marble", 0.32, 0.27, 0.24, 1)
    floor:SetPoint("BOTTOMLEFT"); floor:SetPoint("BOTTOMRIGHT"); floor:SetHeight(FLOOR)
    local floorShade = U.Tex(f, "BORDER", 1, 1, 1, 1, 1)
    floorShade:SetAllPoints(floor)
    U.Gradient(floorShade, "VERTICAL", 0, 0, 0, 0.85, 0, 0, 0, 0.35)
    local rail = U.Tex(f, "BORDER", U.GOLD[1], U.GOLD[2], U.GOLD[3], 0.75, 2)
    rail:SetPoint("BOTTOMLEFT", 0, FLOOR); rail:SetPoint("BOTTOMRIGHT", 0, FLOOR); rail:SetHeight(2)
    f.floorGlow = U.Image(f, "BORDER", "glow", 1, 0.85, 0.6, 0.18, "ADD")
    f.floorGlow:SetSize(W * 0.9, 110)
    f.floorGlow:SetPoint("CENTER", f, "BOTTOM", 0, FLOOR)
    local vig = U.Image(f, "OVERLAY", "vignette", 1, 1, 1, 0.75)
    vig:SetAllPoints()
    U.Border(f, U.GOLD[1], U.GOLD[2], U.GOLD[3], 0.6, 2)

    f.slots = {}
    for i, slot in ipairs(SLOTS) do f.slots[i] = Slot(f, slot, i) end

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

    -- honorable mentions (raids and battlegrounds)
    f.mentions = {}
    for i = 1, 5 do
        local m = CreateFrame("Frame", nil, f)
        m:SetSize(206, 26)
        m:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 22 + (i - 1) * 216, 50)
        m:SetFrameLevel(f:GetFrameLevel() + 5)
        local bgm = U.Tex(m, "BACKGROUND", 0, 0, 0, 0.45)
        bgm:SetAllPoints()
        m.crest = m:CreateTexture(nil, "ARTWORK")
        m.crest:SetSize(20, 20); m.crest:SetPoint("LEFT", 3, 0)
        m.text = U.Text(m, 11)
        m.text:SetPoint("LEFT", m.crest, "RIGHT", 5, 0)
        m.text:SetPoint("RIGHT", m, "RIGHT", -3, 0)
        m.text:SetJustifyH("LEFT")
        m:EnableMouse(true)
        U.Tooltip(m, function(tt, self)
            if not self.entry then return end
            local e = self.entry
            tt:AddLine(ns.Awards.Name(e.id), U.GOLD[1], U.GOLD[2], U.GOLD[3])
            tt:AddLine(e.winner, ns.ClassRGB(self.class))
            tt:AddLine(ns.Awards.Detail(e.id, e.args), 1, 1, 1, true)
        end)
        m:Hide()
        f.mentions[i] = m
    end
    f.mentionsLabel = U.Text(f, 11, U.FONT, "OUTLINE")
    f.mentionsLabel:SetPoint("BOTTOMLEFT", f.mentions[1], "TOPLEFT", 0, 3)
    f.mentionsLabel:SetTextColor(U.GOLD[1], U.GOLD[2], U.GOLD[3])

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
    local vt = U.Image(valance, "ARTWORK", "curtain", 0.45, 0.05, 0.08, 1)
    vt:SetAllPoints()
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
    U.ApplyScale(f)
    U.Place(f, "stage", { "CENTER", UIParent, "CENTER", 0, 40 })
    f.title:SetText(ns.Upper(ns.L("TITLE", lang)))
    f.sub:SetText(Subtitle(result, lang))
    for i, b in ipairs(f.buttons) do b:SetLabel(b.key == "PLAY" and ns.PlayName(result.kind, lang) or ns.L(b.key, lang)) end
    f.buttons[1]:SetEnabled(result.potg ~= nil)
    f.buttons[2]:SetEnabled(#(result.highlights or {}) > 0)

    local stage = result.stage or {}
    local n = #stage
    for i, s in ipairs(f.slots) do
        local e = stage[ORDER[i]]
        -- a duo stands side by side
        local x = s.def.x
        if n == 2 then x = (i == 1) and -110 or 110 end
        s.ped:SetPoint("BOTTOM", f, "BOTTOM", x, FLOOR)
        s.spot:SetPoint("BOTTOM", f, "BOTTOM", x, FLOOR - 30)
        s.pool:SetPoint("CENTER", f, "BOTTOM", x, FLOOR + 4)
        s.plaque:SetPoint("TOP", f, "BOTTOM", x, FLOOR - 6)
        s.entry = e
        local parts = { s.spot, s.pool, s.ped, s.halo, s.model, s.plaque, s.hover }
        if e then
            for _, w in ipairs(parts) do w:Show() end
            local d = ns.Awards.DEFS[e.id] or {}
            local col = U.CAT[d.cat or "glory"] or U.GOLD
            s.award:SetText(ns.Awards.Name(e.id, lang))
            s.award:SetTextColor(col[1], col[2], col[3])
            local p = result.players[e.winner] or {}
            s.name:SetText(e.winner)
            s.name:SetTextColor(ns.ClassRGB(p.class))
            s.detail:SetText(ns.Awards.Detail(e.id, e.args, lang))
            s.ped.icon:SetTexture(d.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
            local cr, cg, cb = ns.ClassRGB(p.class)
            s.halo:SetVertexColor(cr, cg, cb, 0)
            U.ShowPerson(s.model, U.Person(result, e.winner), { anim = d.anim or 0, dist = 1.1, facing = (s.def.x or 0) / -1400 })
        else
            for _, w in ipairs(parts) do w:Hide() end
        end
    end
    St.Stars()

    local ments = result.mentions or {}
    for i, m in ipairs(f.mentions) do
        local e = ments[i]
        m.entry = e
        if e then
            local p = result.players[e.winner] or {}
            m.class = p.class
            U.Crest(m.crest, p.class)
            m.text:SetText(ns.ColorName(e.winner, p.class) .. "  " .. ns.GOLD .. ns.Awards.Name(e.id, lang) .. "|r")
            m:Show()
        else
            m:Hide()
        end
    end
    f.mentionsLabel:SetText(#ments > 0 and ns.Upper(ns.L("HONORABLE", lang)) or "")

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
    f.curtainL:SetWidth(half); f.curtainR:SetWidth(half)
    f.playing = true
    local sounded = {}
    local Span, Out = U.Span, U.Out
    U.Animate(f, 6.5, function(_, time)
        local c = Out(Span(time, 0.25, 1.25))
        local w = half - (half - 50) * c
        f.curtainL:SetWidth(w); f.curtainR:SetWidth(w)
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
        for _, m in ipairs(f.mentions) do m:SetAlpha(Span(time, 2.6, 3.2)) end
        -- confetti over the MVP
        local ct = time - reveal[1]
        if ct > 0 then
            for _, p in ipairs(f.confetti) do
                local tt = ct - p.delay
                if tt > 0 and tt < 4.5 then
                    p:Show()
                    local y = H - 40 - p.speed * tt
                    p:ClearAllPoints()
                    p:SetPoint("CENTER", f, "BOTTOM", p.x0 + math.sin(p.phase + tt * 3) * p.sway, y)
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
