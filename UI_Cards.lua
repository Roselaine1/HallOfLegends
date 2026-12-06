-- Hall of Legends — highlight cards and voting.
-- Four players' best moments of the run, side by side, with the Play of the Dungeon in gold.
-- Everyone in the group with Hall of Legends gets one vote; the card with the most votes is
-- the Crowd Favorite, and votes count toward the Hall of Fame.

local _, ns = ...
local U = ns.UI
local Cd = {}
ns.Cards = Cd

local W, H = 1010, 500
local CW, CH = 232, 400
local f

local function Card(parent, i)
    local c = CreateFrame("Frame", nil, parent)
    c:SetSize(CW, CH)
    c:SetPoint("TOPLEFT", parent, "TOPLEFT", 22 + (i - 1) * (CW + 14), -72)
    c.bg = U.Tex(c, "BACKGROUND", 1, 1, 1, 1)
    c.bg:SetAllPoints()
    U.Gradient(c.bg, "VERTICAL", 0.03, 0.025, 0.03, 0.97, 0.14, 0.11, 0.14, 0.97)
    c.stripe = U.Tex(c, "ARTWORK", 1, 1, 1, 1)
    c.stripe:SetPoint("TOPLEFT"); c.stripe:SetPoint("TOPRIGHT"); c.stripe:SetHeight(5)
    U.Border(c, 0.4, 0.35, 0.3, 0.8, 1)
    c.glow = U.Image(c, "BORDER", "glow", 1, 1, 1, 0.25, "ADD")
    c.glow:SetSize(CW * 1.2, 200)
    c.glow:SetPoint("TOP", c, "TOP", 0, -10)
    c.model = U.ModelBox(c, CW - 20, 190)
    c.model:SetPoint("TOP", c, "TOP", 0, -12)
    c.ribbon = U.Text(c, 12, U.FONT, "OUTLINE")
    c.ribbon:SetPoint("TOP", c, "TOP", 0, -10)
    c.ribbon:SetTextColor(U.GOLD[1], U.GOLD[2], U.GOLD[3])
    c.kind = U.Text(c, 13, U.FONT, "OUTLINE")
    c.kind:SetPoint("TOP", c.model, "BOTTOM", 0, -6)
    c.kind:SetTextColor(U.GOLD[1], U.GOLD[2], U.GOLD[3])
    c.name = U.Text(c, 17, U.TITLE, "OUTLINE")
    c.name:SetPoint("TOP", c.kind, "BOTTOM", 0, -4)
    c.name:SetWidth(CW - 16)
    c.headline = U.Text(c, 12)
    c.headline:SetPoint("TOP", c.name, "BOTTOM", 0, -6)
    c.headline:SetWidth(CW - 22)
    c.where = U.Text(c, 11)
    c.where:SetPoint("TOP", c.headline, "BOTTOM", 0, -4)
    c.where:SetWidth(CW - 22)
    c.where:SetTextColor(0.7, 0.68, 0.62)
    c.votes = U.Text(c, 13, U.FONT, "OUTLINE")
    c.votes:SetPoint("BOTTOM", c, "BOTTOM", 0, 46)
    c.vote = U.Button(c, "", CW - 40, 26, function(self) Cd.Vote(self:GetParent()) end)
    c.vote:SetPoint("BOTTOM", c, "BOTTOM", 0, 12)
    c.favorite = U.Text(c, 14, U.TITLE, "OUTLINE")
    c.favorite:SetPoint("BOTTOM", c.votes, "TOP", 0, 4)
    c.favorite:SetTextColor(1, 0.85, 0.4)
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
    local bg = U.Tex(f, "BACKGROUND", 1, 1, 1, 1)
    bg:SetAllPoints()
    U.Gradient(bg, "VERTICAL", 0.02, 0.015, 0.02, 0.97, 0.08, 0.05, 0.09, 0.97)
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
            c.votes:SetText(n == 1 and ns.L("VOTE_1", lang) or ns.L("VOTES", lang):format(n))
            c.favorite:SetText(fav == c.data.name and ns.L("CROWD_FAVORITE", lang) or "")
            if mine then
                c.vote:SetLabel(mine == c.data.name and ns.L("VOTED", lang) or ns.L("BTN_VOTE", lang))
                c.vote:SetEnabled(false)
            else
                c.vote:SetLabel(ns.L("BTN_VOTE", lang))
                c.vote:SetEnabled(not r.old)
            end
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
            c.stripe:SetColorTexture(r, g, b, 1)
            c.glow:SetVertexColor(r, g, b, 0.22)
            U.SetBorderColor(c, potg and U.GOLD[1] or 0.4, potg and U.GOLD[2] or 0.35, potg and U.GOLD[3] or 0.3, potg and 1 or 0.8)
            U.Fit(c.ribbon, potg and ns.Upper(ns.PlayName(result.kind, lang)) or "", CW - 16, 12, U.FONT, "OUTLINE")
            U.Fit(c.kind, ns.Upper(ns.PotG.KindName(h, lang)) .. "  " .. Value(h), CW - 16, 13, U.FONT, "OUTLINE")
            U.Fit(c.name, h.name, CW - 16, 17, U.TITLE, "OUTLINE")
            c.name:SetTextColor(r, g, b)
            c.headline:SetText(ns.PotG.Headline(h, lang))
            c.where:SetText(ns.PotG.Where(h, lang))
            U.ShowPerson(c.model, U.Person(result, h.name), { anim = 0, zoom = 0.55, dist = 1, facing = 0.15 })
            c.x0 = (W - (n * CW + (n - 1) * 14)) / 2 + (i - 1) * (CW + 14)
            c:SetPoint("TOPLEFT", f, "TOPLEFT", c.x0, -72)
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
                c:SetPoint("TOPLEFT", f, "TOPLEFT", c.x0, -72 - 24 * (1 - a))
            end
        end
    end)
end

function Cd.Hide() if f then f:Hide() end end
