-- Hall of Legends — highlight cards and voting.
-- Four players' best moments of the run, side by side, with the Play of the Dungeon in gold.
-- Everyone in the group with Hall of Legends gets one vote; the card with the most votes is
-- the Crowd Favorite, and votes count toward the Hall of Fame.

local _, ns = ...
local U = ns.UI
local Cd = {}
ns.Cards = Cd

local W, H = 1100, 520
local CW, CH = 252, 380 -- the painted card frame's shape (2:3)
local GAP, TOP = 16, -88
-- the frame's empty window and its banner, as offsets from the card's corners
local WIN_L, WIN_R, WIN_T, WIN_B = 31, 32, 38, 62
local f

local function Card(parent, i)
    local c = CreateFrame("Frame", nil, parent)
    c:SetSize(CW, CH)
    c:SetPoint("TOPLEFT", parent, "TOPLEFT", 22 + (i - 1) * (CW + GAP), TOP)
    -- a gold glow behind the Play of the Dungeon's card
    c.halo = U.Image(c, "BACKGROUND", "glow", U.GOLD[1], U.GOLD[2], U.GOLD[3], 0, "ADD", -8)
    c.halo:SetSize(CW * 1.7, CH * 1.35)
    c.halo:SetPoint("CENTER")
    -- inside the window: a dark backdrop with the player's class color glowing behind the model
    c.bg = U.Tex(c, "BACKGROUND", 1, 1, 1, 1)
    c.bg:SetPoint("TOPLEFT", WIN_L, -WIN_T); c.bg:SetPoint("BOTTOMRIGHT", -WIN_R, WIN_B)
    U.Gradient(c.bg, "VERTICAL", 0.02, 0.015, 0.02, 1, 0.12, 0.09, 0.12, 1)
    c.glow = U.Image(c, "BORDER", "glow", 1, 1, 1, 0.25, "ADD")
    c.glow:SetSize(CW * 1.05, 190)
    c.glow:SetPoint("TOP", c, "TOP", 0, -WIN_T)
    c.frame = U.Image(c, "ARTWORK", "card_frame")
    c.frame:SetAllPoints()
    c.model = U.ModelBox(c, CW - WIN_L - WIN_R - 6, 146)
    c.model:SetPoint("TOP", c, "TOP", 0, -WIN_T - 4)
    c.ribbon = U.Text(c, 12, U.FONT, "OUTLINE")
    c.ribbon:SetPoint("BOTTOM", c, "TOP", 0, 2)
    c.ribbon:SetTextColor(U.GOLD[1], U.GOLD[2], U.GOLD[3])
    c.kind = U.Text(c, 13, U.FONT, "OUTLINE")
    c.kind:SetPoint("TOP", c.model, "BOTTOM", 0, -2)
    c.kind:SetTextColor(U.GOLD[1], U.GOLD[2], U.GOLD[3])
    c.name = U.Text(c, 17, U.TITLE, "OUTLINE")
    c.name:SetPoint("TOP", c.kind, "BOTTOM", 0, -3)
    c.headline = U.Text(c, 12)
    c.headline:SetPoint("TOP", c.name, "BOTTOM", 0, -4)
    c.where = U.Text(c, 11)
    c.where:SetPoint("TOP", c.headline, "BOTTOM", 0, -3)
    c.where:SetTextColor(0.7, 0.68, 0.62)
    c.favorite = U.Text(c, 14, U.TITLE, "OUTLINE")
    c.favorite:SetPoint("BOTTOM", c, "BOTTOM", 0, WIN_B + 6)
    c.favorite:SetTextColor(1, 0.85, 0.4)
    -- the vote button is the frame's banner
    local v = CreateFrame("Button", nil, c)
    v:SetSize(150, 28)
    v:SetPoint("BOTTOM", c, "BOTTOM", 0, 33)
    local hl = U.Image(v, "HIGHLIGHT", "glow", U.GOLD[1], U.GOLD[2], U.GOLD[3], 0.35, "ADD")
    hl:SetAllPoints()
    v.label = U.Text(v, 13, U.FONT, "OUTLINE")
    v.label:SetPoint("CENTER", 0, 1)
    v.label:SetTextColor(1, 0.9, 0.62)
    v:SetScript("OnClick", function(self) Cd.Vote(self:GetParent()) end)
    v:SetScript("OnEnable", function(self) self.label:SetTextColor(1, 0.9, 0.62) end)
    v:SetScript("OnDisable", function(self) self.label:SetTextColor(0.75, 0.72, 0.66) end)
    function v:SetLabel(t) self.label:SetText(t) end
    c.vote = v
    c:EnableMouse(true)
    c:SetScript("OnEnter", function(self) if self.model.model:IsShown() then U.Animation(self.model, 68) end end)
    c:SetScript("OnLeave", function(self) U.Animation(self.model, 0) end)
    return c
end

local function Build()
    f = CreateFrame("Frame", "HallOfLegendsCards", UIParent)
    f:SetSize(W, H)
    f.fill = 0.55
    f:SetFrameStrata("DIALOG")
    f:SetToplevel(true)
    f:EnableMouse(true)
    f:Hide()
    U.Movable(f, "cards")
    if UISpecialFrames then table.insert(UISpecialFrames, "HallOfLegendsCards") end
    local bg = U.Image(f, "BACKGROUND", "marble_dark", 0.42, 0.4, 0.44, 0.98, nil, -8)
    bg:SetAllPoints()
    bg:SetTexCoord(0, 1, 0, H / W)
    local shade = U.Tex(f, "BACKGROUND", 1, 1, 1, 1, -6)
    shade:SetAllPoints()
    U.Gradient(shade, "VERTICAL", 0, 0, 0, 0.55, 0, 0, 0, 0.15)
    U.Border(f, U.GOLD[1], U.GOLD[2], U.GOLD[3], 0.6, 2)
    f.title = U.Text(f, 28, U.TITLE, "OUTLINE")
    f.title:SetPoint("TOP", 0, -14)
    f.title:SetTextColor(U.GOLD[1], U.GOLD[2], U.GOLD[3])
    f.sub = U.Text(f, 12)
    f.sub:SetPoint("TOP", f.title, "BOTTOM", 0, -4)
    f.sub:SetTextColor(0.8, 0.76, 0.68)
    U.CloseButton(f)
    f.cards = {}
    for i = 1, 4 do f.cards[i] = Card(f, i) end
    ns.On("HOL_VOTES", function(r) if f:IsShown() and f.result == r then Cd.Refresh() end end)
end

local function Value(c)
    local k, v = c.kind, c.vals or {}
    if k == "carry" then return ns.Pct(v[1]) end
    if k == "burst" or k == "lifesaver" or k == "wall" or k == "heavy" or k == "pvp_heal" or k == "pvp_dmg" then return ns.Short(v[1]) end
    if k == "shutdown" or k == "clutch" or k == "pvp_kb" then return tostring(v[1] or 0) end
    if k == "pvp_obj" then return tostring(v[2] or 0) end
    if k == "best" then return ns.Short(v[2]) end
    return ""
end

function Cd.Refresh()
    local r = f.result
    local lang = ns.Lang()
    local counts, fav = ns.Results.VoteCounts(r)
    local mine = r.votes and r.votes[ns.PlayerName()]
    for _, c in ipairs(f.cards) do
        if c.data then
            local n = counts[c.data.name] or 0
            local tally = n == 1 and ns.L("VOTE_1", lang) or ns.L("VOTES", lang):format(n)
            c.favorite:SetText(fav == c.data.name and ns.L("CROWD_FAVORITE", lang) or "")
            local word
            if mine then
                word = mine == c.data.name and ns.L("VOTED", lang) or nil
                c.vote:SetEnabled(false)
            else
                word = not r.old and ns.L("BTN_VOTE", lang) or nil
                c.vote:SetEnabled(not r.old)
            end
            U.Fit(c.vote.label, word and (word .. "  ·  " .. tally) or tally, 140, 13, U.FONT, "OUTLINE")
        end
    end
end

function Cd.Vote(card)
    if not (card and card.data and f.result) then return end
    if f.result.votes and f.result.votes[ns.PlayerName()] then return end
    U.Sound("vote")
    if f.result.demo or f.result ~= ns.lastResult then
        f.result.votes = f.result.votes or {}
        f.result.votes[ns.PlayerName()] = card.data.name
        Cd.Refresh()
        return
    end
    ns.Comm.Vote(card.data.name)
    Cd.Refresh()
end

function Cd.Show(result)
    if not result then return end
    if not f then Build() end
    f.result = result
    result.old = result ~= ns.lastResult and not result.demo
    local lang = ns.Lang()
    U.ApplyScale(f)
    U.Place(f, "cards", { "CENTER", UIParent, "CENTER", 0, 40 })
    f.title:SetText(ns.Upper(ns.L("HIGHLIGHTS", lang)))
    f.sub:SetText(lang == "es" and "Vota por tu jugada favorita: todos en el grupo con Salón de Leyendas pueden votar"
        or "Vote for your favorite: everyone in the group with Hall of Legends can vote")
    local list = result.highlights or {}
    local n = math.min(4, #list)
    for i, c in ipairs(f.cards) do
        local h = list[i]
        c.data = h
        if h then
            c:Show()
            local p = result.players[h.name] or {}
            local r, g, b = ns.ClassRGB(p.class)
            local potg = result.potg and result.potg.name == h.name and result.potg.kind == h.kind
            c.glow:SetVertexColor(r, g, b, 0.28)
            if potg then c.frame:SetVertexColor(1, 0.9, 0.62, 1) else c.frame:SetVertexColor(0.86, 0.86, 0.86, 1) end
            c.halo:SetVertexColor(U.GOLD[1], U.GOLD[2], U.GOLD[3], potg and 0.4 or 0)
            U.Fit(c.ribbon, potg and ns.Upper(ns.PlayName(result.kind, lang)) or "", CW + GAP - 4, 12, U.FONT, "OUTLINE")
            U.Fit(c.kind, ns.Upper(ns.PotG.KindName(h, lang)) .. "  " .. Value(h), CW - WIN_L - WIN_R - 8, 13, U.FONT, "OUTLINE")
            U.Fit(c.name, h.name, CW - WIN_L - WIN_R - 8, 17, U.TITLE, "OUTLINE")
            c.name:SetTextColor(r, g, b)
            local inner = CW - WIN_L - WIN_R - 10
            U.Fit(c.headline, ns.PotG.Headline(h, lang), inner, 12, nil, nil, 3)
            U.Fit(c.where, ns.PotG.Where(h, lang), inner, 11)
            U.ShowPerson(c.model, U.Person(result, h.name), { anim = 0, zoom = 0.55, dist = 1, facing = 0.15 })
            c.x0 = (W - (n * CW + (n - 1) * GAP)) / 2 + (i - 1) * (CW + GAP)
            c:SetPoint("TOPLEFT", f, "TOPLEFT", c.x0, TOP)
            c:SetAlpha(0)
        else
            c:Hide()
        end
    end
    Cd.Refresh()
    f:Show()
    U.Stop(f)
    U.Animate(f, 0.4 + n * 0.15, function(_, time)
        for i, c in ipairs(f.cards) do
            if c.data then
                local a = U.Out(U.Span(time, (i - 1) * 0.15, (i - 1) * 0.15 + 0.4))
                c:SetAlpha(a)
                c:SetPoint("TOPLEFT", f, "TOPLEFT", c.x0, TOP - 24 * (1 - a))
            end
        end
    end)
end

function Cd.Hide() if f then f:Hide() end end
