-- Hall of Legends — the Hall: your past runs with every award, the Hall of Fame, and settings.

local _, ns = ...
local U = ns.UI
local J = {}
ns.Journal = J

local W, H = 980, 620
local f

-- ------------------------------------------------------------------ a simple scrolling list
local function List(parent, w, rowH, nRows, make, fill)
    local l = CreateFrame("Frame", nil, parent)
    l:SetSize(w, rowH * nRows)
    l.rows, l.offset, l.data = {}, 0, {}
    for i = 1, nRows do
        local r = make(l, i)
        r:SetPoint("TOPLEFT", l, "TOPLEFT", 0, -(i - 1) * rowH)
        l.rows[i] = r
    end
    l.track = U.Tex(l, "ARTWORK", 1, 1, 1, 0.06)
    l.track:SetPoint("TOPRIGHT", l, "TOPRIGHT", 0, 0); l.track:SetPoint("BOTTOMRIGHT", l, "BOTTOMRIGHT", 0, 0)
    l.track:SetWidth(3)
    l.thumb = U.Tex(l, "OVERLAY", U.GOLD[1], U.GOLD[2], U.GOLD[3], 0.6)
    l.thumb:SetWidth(3)
    function l:Update()
        local n = #self.data
        self.offset = math.max(0, math.min(self.offset, n - nRows))
        for i, r in ipairs(self.rows) do
            local item = self.data[i + self.offset]
            r.item = item
            if item then r:Show(); fill(r, item, i + self.offset) else r:Hide() end
        end
        if n > nRows then
            local th = math.max(16, self:GetHeight() * nRows / n)
            self.thumb:SetHeight(th)
            self.thumb:ClearAllPoints()
            self.thumb:SetPoint("TOPRIGHT", self, "TOPRIGHT", 0, -(self:GetHeight() - th) * self.offset / (n - nRows))
            self.thumb:Show(); self.track:Show()
        else
            self.thumb:Hide(); self.track:Hide()
        end
    end
    function l:SetData(d) self.data = d or {}; self:Update() end
    l:EnableMouseWheel(true)
    l:SetScript("OnMouseWheel", function(self, delta)
        self.offset = self.offset - delta * 3
        self:Update()
    end)
    return l
end

local function Panel(parent)
    local p = CreateFrame("Frame", nil, parent)
    local bg = U.Tex(p, "BACKGROUND", 0, 0, 0, 0.35)
    bg:SetAllPoints()
    U.Border(p, 0.35, 0.3, 0.25, 0.7, 1)
    return p
end

local function RunDate(r)
    return (date and r.ended) and date("%Y-%m-%d %H:%M", r.ended) or ""
end

-- ------------------------------------------------------------------ runs
local function BuildRuns(page)
    local left = Panel(page)
    left:SetPoint("TOPLEFT", 0, 0); left:SetSize(320, H - 110)
    local right = Panel(page)
    right:SetPoint("TOPLEFT", left, "TOPRIGHT", 12, 0); right:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT", 0, 0)
    page.empty = U.Text(right, 13)
    page.empty:SetPoint("CENTER"); page.empty:SetWidth(520)

    page.list = List(left, 312, 42, 12, function(l, i)
        local r = CreateFrame("Button", nil, l)
        r:SetSize(306, 40)
        local hl = U.Tex(r, "HIGHLIGHT", U.GOLD[1], U.GOLD[2], U.GOLD[3], 0.12)
        hl:SetAllPoints()
        r.sel = U.Tex(r, "BACKGROUND", U.GOLD[1], U.GOLD[2], U.GOLD[3], 0.18)
        r.sel:SetAllPoints(); r.sel:Hide()
        r.title = U.Text(r, 13)
        r.title:SetPoint("TOPLEFT", 8, -5); r.title:SetPoint("RIGHT", r, "RIGHT", -8, 0)
        r.title:SetJustifyH("LEFT")
        r.title:SetTextColor(U.GOLD[1], U.GOLD[2], U.GOLD[3])
        r.line = U.Text(r, 11)
        r.line:SetPoint("BOTTOMLEFT", 8, 5); r.line:SetPoint("RIGHT", r, "RIGHT", -8, 0)
        r.line:SetJustifyH("LEFT")
        r:SetScript("OnClick", function(self) J.Select(self.item) end)
        return r
    end, function(r, run)
        r.title:SetText(run.instance or "?")
        local mvp = run.mvp and run.players[run.mvp]
        r.line:SetText(RunDate(run) .. "  ·  " .. ns.Duration((run.ended or 0) - (run.started or 0)) ..
            (run.mvp and ("  ·  " .. ns.ColorName(run.mvp, mvp and mvp.class)) or ""))
        r.sel:SetShown(J.selected == run)
    end)
    page.list:SetPoint("TOPLEFT", left, "TOPLEFT", 4, -4)

    -- the selected run
    local d = CreateFrame("Frame", nil, right)
    d:SetPoint("TOPLEFT", 14, -12); d:SetPoint("BOTTOMRIGHT", -14, 12)
    page.detail = d
    d.title = U.Text(d, 24, U.TITLE, "OUTLINE")
    d.title:SetPoint("TOPLEFT")
    d.title:SetTextColor(U.GOLD[1], U.GOLD[2], U.GOLD[3])
    d.sub = U.Text(d, 12)
    d.sub:SetPoint("TOPLEFT", d.title, "BOTTOMLEFT", 0, -4)
    d.sub:SetTextColor(0.8, 0.76, 0.68)
    d.mvp = U.Text(d, 13)
    d.mvp:SetPoint("TOPLEFT", d.sub, "BOTTOMLEFT", 0, -12); d.mvp:SetWidth(580); d.mvp:SetJustifyH("LEFT")
    d.potg = U.Text(d, 13)
    d.potg:SetPoint("TOPLEFT", d.mvp, "BOTTOMLEFT", 0, -6); d.potg:SetWidth(580); d.potg:SetJustifyH("LEFT")
    d.fav = U.Text(d, 13)
    d.fav:SetPoint("TOPLEFT", d.potg, "BOTTOMLEFT", 0, -6); d.fav:SetWidth(580); d.fav:SetJustifyH("LEFT")
    d.allLabel = U.Text(d, 14, U.TITLE, "OUTLINE")
    d.allLabel:SetPoint("TOPLEFT", d.fav, "BOTTOMLEFT", 0, -14)
    d.allLabel:SetTextColor(U.GOLD[1], U.GOLD[2], U.GOLD[3])
    d.awards = List(d, 590, 26, 11, function(l, i)
        local r = CreateFrame("Frame", nil, l)
        r:SetSize(584, 24)
        r.icon = r:CreateTexture(nil, "ARTWORK")
        r.icon:SetSize(20, 20); r.icon:SetPoint("LEFT", 2, 0)
        r.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
        r.name = U.Text(r, 12)
        r.name:SetPoint("LEFT", r.icon, "RIGHT", 6, 0); r.name:SetWidth(160); r.name:SetJustifyH("LEFT")
        r.who = U.Text(r, 12)
        r.who:SetPoint("LEFT", r.name, "RIGHT", 6, 0); r.who:SetWidth(150); r.who:SetJustifyH("LEFT")
        r.detail = U.Text(r, 11)
        r.detail:SetPoint("LEFT", r.who, "RIGHT", 6, 0); r.detail:SetWidth(250); r.detail:SetJustifyH("LEFT")
        r.detail:SetTextColor(0.8, 0.8, 0.8)
        return r
    end, function(r, e)
        local def = ns.Awards.DEFS[e.id] or {}
        local col = U.CAT[def.cat or "glory"] or U.GOLD
        local run = J.selected
        local p = run and run.players[e.winner] or {}
        r.icon:SetTexture(def.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
        r.name:SetText(ns.Awards.Name(e.id))
        r.name:SetTextColor(col[1], col[2], col[3])
        r.who:SetText(ns.ColorName(e.winner, p.class))
        r.detail:SetText(ns.Awards.Detail(e.id, e.args))
    end)
    d.awards:SetPoint("TOPLEFT", d.allLabel, "BOTTOMLEFT", 0, -6)

    local defs = {
        { key = "BTN_STAGE", fn = function() if J.selected then ns.Stage.Show(J.selected, { replay = true }) end end },
        { key = "PLAY", fn = function() if J.selected and J.selected.potg then ns.PotGFX.Play(J.selected, nil) end end },
        { key = "BTN_CARDS", fn = function() if J.selected then ns.Cards.Show(J.selected) end end },
        { key = "BTN_POST", fn = function() if J.selected then ns.Announce.Post(J.selected) end end },
        { key = "BTN_DELETE", fn = function()
            if J.selected and IsShiftKeyDown and IsShiftKeyDown() then
                ns.Results.Delete(J.selected.id); J.selected = nil; J.Refresh()
            else
                ns.Print(ns.Lang() == "es" and "Mantén Mayús y haz clic para borrar." or "Hold Shift and click to delete.")
            end
        end },
    }
    d.buttons = {}
    for i, def in ipairs(defs) do
        local b = U.Button(d, "", 112, 24, def.fn)
        b:SetPoint("BOTTOMLEFT", d, "BOTTOMLEFT", (i - 1) * 118, 0)
        b.key = def.key
        d.buttons[i] = b
    end
end

local function FillDetail(page)
    local d, r, lang = page.detail, J.selected, ns.Lang()
    if not r then d:Hide(); return end
    d:Show()
    d.title:SetText(r.instance or "?")
    local parts = { RunDate(r), ns.Duration((r.ended or 0) - (r.started or 0)) }
    if r.kind == "pvp" then
        if r.won ~= nil then parts[#parts + 1] = r.won and ns.L("VICTORY") or ns.L("DEFEAT") end
    else
        parts[#parts + 1] = ns.L("BOSSES_WIPES"):format(r.bossKills or 0, r.wipes or 0)
        parts[#parts + 1] = (r.pulls or 0) .. " pulls"
    end
    d.sub:SetText(table.concat(parts, "  ·  "))
    local m = r.stage and r.stage[1]
    if m then
        local p = r.players[m.winner] or {}
        d.mvp:SetText(ns.GOLD .. ns.L("MVP") .. ":|r " .. ns.ColorName(m.winner, p.class) .. "  " .. ns.Awards.Detail(m.id, m.args))
    else d.mvp:SetText("") end
    if r.potg then
        local p = r.players[r.potg.name] or {}
        local w = ns.PotG.Where(r.potg, lang)
        d.potg:SetText(ns.GOLD .. ns.PlayName(r.kind) .. ":|r " .. ns.ColorName(r.potg.name, p.class) .. "  " ..
            ns.PotG.Headline(r.potg, lang) .. (w ~= "" and (" " .. w) or ""))
    else d.potg:SetText("") end
    local counts, fav = ns.Results.VoteCounts(r)
    if fav then
        local p = r.players[fav] or {}
        d.fav:SetText(ns.GOLD .. ns.L("CROWD_FAVORITE") .. ":|r " .. ns.ColorName(fav, p.class) ..
            "  (" .. (counts[fav] == 1 and ns.L("VOTE_1") or ns.L("VOTES"):format(counts[fav])) .. ")")
    else d.fav:SetText("") end
    d.allLabel:SetText(ns.Upper(ns.L("ALL_AWARDS")))
    local all = {}
    for _, e in ipairs(r.stage or {}) do all[#all + 1] = e end
    local seen = {}
    for _, e in ipairs(all) do seen[e.id] = true end
    for _, e in ipairs(r.awards or {}) do if not seen[e.id] then all[#all + 1] = e end end
    d.awards.offset = 0
    d.awards:SetData(all)
    for _, b in ipairs(d.buttons) do b:SetLabel(b.key == "PLAY" and ns.PlayName(r.kind) or ns.L(b.key)) end
    d.buttons[2]:SetEnabled(r.potg ~= nil)
end

-- ------------------------------------------------------------------ Hall of Fame
local CATEGORIES = {
    { key = "FAME_MVP", value = function(e) return e.mvp or 0 end },
    { key = "FAME_POTG", value = function(e) return e.potg or 0 end },
    { key = "FAME_VOTES", value = function(e) return e.votes or 0 end },
    { key = "FAME_AWARDS", value = function(e) return (e.glory or 0) + (e.shame or 0) end },
    { key = "FAME_GLORY", value = function(e) return e.glory or 0 end },
    { key = "FAME_SHAME", value = function(e) return e.shame or 0 end },
    { key = "FAME_RUNS", value = function(e) return e.runs or 0 end },
    { key = "FAME_TROPHIES", trophies = true },
}

local function BuildFame(page)
    local left = Panel(page)
    left:SetPoint("TOPLEFT", 0, 0); left:SetSize(220, H - 110)
    local right = Panel(page)
    right:SetPoint("TOPLEFT", left, "TOPRIGHT", 12, 0); right:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT", 0, 0)
    page.cat = page.cat or 1
    page.circle = page.circle or false
    page.catButtons = {}
    for i, c in ipairs(CATEGORIES) do
        local b = U.Button(left, "", 196, 26, function() page.cat = i; J.Refresh() end)
        b:SetPoint("TOP", left, "TOP", 0, -12 - (i - 1) * 32)
        b.key = c.key
        page.catButtons[i] = b
    end
    page.filter = U.Button(left, "", 196, 26, function() page.circle = not page.circle; J.Refresh() end)
    page.filter:SetPoint("BOTTOM", left, "BOTTOM", 0, 12)
    page.heading = U.Text(right, 20, U.TITLE, "OUTLINE")
    page.heading:SetPoint("TOPLEFT", 16, -12)
    page.heading:SetTextColor(U.GOLD[1], U.GOLD[2], U.GOLD[3])
    page.none = U.Text(right, 13)
    page.none:SetPoint("CENTER")
    page.board = List(right, 680, 22, 20, function(l, i)
        local r = CreateFrame("Frame", nil, l)
        r:SetSize(670, 22)
        r.rank = U.Text(r, 13, U.TITLE, "OUTLINE")
        r.rank:SetPoint("LEFT", 4, 0); r.rank:SetWidth(36); r.rank:SetJustifyH("RIGHT")
        r.rank:SetTextColor(U.GOLD[1], U.GOLD[2], U.GOLD[3])
        r.crest = r:CreateTexture(nil, "ARTWORK")
        r.crest:SetSize(18, 18); r.crest:SetPoint("LEFT", r.rank, "RIGHT", 8, 0)
        r.name = U.Text(r, 13)
        r.name:SetPoint("LEFT", r.crest, "RIGHT", 6, 0); r.name:SetWidth(320); r.name:SetJustifyH("LEFT")
        r.value = U.Text(r, 13)
        r.value:SetPoint("RIGHT", r, "RIGHT", -16, 0)
        r:EnableMouse(true)
        U.Tooltip(r, function(tt, self)
            local it = self.item
            if not it then return end
            tt:AddLine(it.name, ns.ClassRGB(it.e.class))
            local top = {}
            for id, n in pairs(it.e.awards or {}) do top[#top + 1] = { id = id, n = n } end
            table.sort(top, function(a, b) return a.n > b.n end)
            for k = 1, math.min(6, #top) do
                local def = ns.Awards.DEFS[top[k].id] or {}
                local col = U.CAT[def.cat or "glory"] or U.GOLD
                tt:AddDoubleLine(ns.Awards.Name(top[k].id), "x" .. top[k].n, col[1], col[2], col[3], 1, 1, 1)
            end
        end)
        return r
    end, function(r, it, idx)
        r.rank:SetText(idx .. ".")
        U.Crest(r.crest, it.e.class)
        r.name:SetText(ns.ColorName(it.name, it.e.class))
        r.value:SetText(tostring(it.value))
    end)
    page.board:SetPoint("TOPLEFT", right, "TOPLEFT", 12, -50)
    -- trophy case: your awards as icons
    page.trophies = {}
    for i = 1, 60 do
        local t = CreateFrame("Frame", nil, right)
        t:SetSize(46, 46)
        t:SetPoint("TOPLEFT", right, "TOPLEFT", 16 + ((i - 1) % 12) * 56, -54 - math.floor((i - 1) / 12) * 70)
        t.icon = t:CreateTexture(nil, "ARTWORK")
        t.icon:SetAllPoints()
        t.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
        U.Border(t, U.GOLD[1], U.GOLD[2], U.GOLD[3], 0.7, 1)
        t.count = U.Text(t, 13, U.FONT, "OUTLINE")
        t.count:SetPoint("BOTTOMRIGHT", -2, 2)
        t.label = U.Text(t, 9)
        t.label:SetPoint("TOP", t, "BOTTOM", 0, -2); t.label:SetWidth(54)
        t:EnableMouse(true)
        U.Tooltip(t, function(tt, self)
            if not self.id then return end
            tt:AddLine(ns.Awards.Name(self.id), U.GOLD[1], U.GOLD[2], U.GOLD[3])
            local other = ns.Lang() == "es" and "en" or "es"
            tt:AddLine(ns.Awards.Name(self.id, other), 0.7, 0.7, 0.7)
            tt:AddLine("x" .. (self.n or 0), 1, 1, 1)
        end)
        t:Hide()
        page.trophies[i] = t
    end
end

local function FillFame(page)
    local lang = ns.Lang()
    local cat = CATEGORIES[page.cat]
    for i, b in ipairs(page.catButtons) do
        b:SetLabel(ns.L(b.key))
        U.SetBorderColor(b, U.GOLD[1], U.GOLD[2], U.GOLD[3], i == page.cat and 1 or 0.35)
    end
    page.filter:SetLabel(page.circle and ns.L("FAME_CIRCLE") or ns.L("FAME_EVERYONE"))
    page.heading:SetText(ns.L(cat.key))
    local fame = ns.db.fame
    if cat.trophies then
        page.board:Hide(); page.filter:Hide()
        local me = fame[ns.PlayerName()]
        local list = {}
        for _, d in ipairs(ns.Awards.ORDER) do
            local n = me and me.awards[d.id]
            if n and n > 0 then list[#list + 1] = { id = d.id, n = n, icon = d.icon } end
        end
        for i, t in ipairs(page.trophies) do
            local it = list[i]
            t.id, t.n = it and it.id, it and it.n
            if it then
                t.icon:SetTexture(it.icon)
                t.count:SetText(it.n)
                t.label:SetText(ns.Awards.Name(it.id, lang))
                t:Show()
            else
                t:Hide()
            end
        end
        page.none:SetText(#list == 0 and ns.L("FAME_EMPTY") or "")
        return
    end
    for _, t in ipairs(page.trophies) do t:Hide() end
    page.board:Show(); page.filter:Show()
    local rows = {}
    for name, e in pairs(fame) do
        if not page.circle or e.guild or e.friend or e.isMe then
            local v = cat.value(e)
            if v > 0 then rows[#rows + 1] = { name = name, e = e, value = v } end
        end
    end
    table.sort(rows, function(a, b) if a.value ~= b.value then return a.value > b.value end return a.name < b.name end)
    page.board.offset = 0
    page.board:SetData(rows)
    page.none:SetText(#rows == 0 and ns.L("FAME_EMPTY") or "")
end

-- ------------------------------------------------------------------ the window
local function Build()
    f = CreateFrame("Frame", "HallOfLegendsJournal", UIParent)
    f:SetSize(W, H)
    f.fill = 0.62
    f:SetFrameStrata("HIGH")
    f:SetToplevel(true)
    f:EnableMouse(true)
    f:Hide()
    U.Movable(f, "journal")
    if UISpecialFrames then table.insert(UISpecialFrames, "HallOfLegendsJournal") end
    local bg = U.Tex(f, "BACKGROUND", 1, 1, 1, 1)
    bg:SetAllPoints()
    U.Gradient(bg, "VERTICAL", 0.02, 0.015, 0.02, 0.97, 0.09, 0.06, 0.1, 0.97)
    U.Border(f, U.GOLD[1], U.GOLD[2], U.GOLD[3], 0.6, 2)
    f.title = U.Text(f, 26, U.TITLE, "OUTLINE")
    f.title:SetPoint("TOPLEFT", 20, -16)
    f.title:SetTextColor(U.GOLD[1], U.GOLD[2], U.GOLD[3])
    U.CloseButton(f)

    f.pages, f.tabs = {}, {}
    local tabs = { { id = "runs", key = "TAB_RUNS" }, { id = "fame", key = "TAB_FAME" }, { id = "settings", key = "TAB_SETTINGS" } }
    for i, t in ipairs(tabs) do
        local b = U.Button(f, "", 150, 26, function() J.Show(t.id) end)
        b:SetPoint("TOPRIGHT", f, "TOPRIGHT", -44 - (#tabs - i) * 158, -16)
        b.key, b.id = t.key, t.id
        f.tabs[i] = b
        local page = CreateFrame("Frame", nil, f)
        page:SetPoint("TOPLEFT", 20, -62)
        page:SetPoint("BOTTOMRIGHT", -20, 42)
        page:Hide()
        f.pages[t.id] = page
    end
    -- footer: what's being counted right now, and buttons for everything else
    f.status = U.Text(f, 11)
    f.status:SetPoint("BOTTOMLEFT", 22, 16)
    f.status:SetPoint("RIGHT", f, "RIGHT", -360, 0)
    f.status:SetJustifyH("LEFT")
    f.status:SetTextColor(0.8, 0.76, 0.68)
    f.menuButton = U.Button(f, "", 150, 24, function(self) ns.Menu.Open(self) end)
    f.menuButton:SetPoint("BOTTOMRIGHT", -20, 10)
    f.endButton = U.Button(f, "", 170, 24, function() ns.Tracker.EndCommand(); ns.After(1, J.Refresh) end)
    f.endButton:SetPoint("RIGHT", f.menuButton, "LEFT", -8, 0)
    local acc = 0
    f:SetScript("OnUpdate", function(_, dt)
        acc = acc + (dt or 0)
        if acc >= 1 then acc = 0; J.Footer() end
    end)
    BuildRuns(f.pages.runs)
    BuildFame(f.pages.fame)
    ns.Options.Build(f.pages.settings)
    ns.On("HOL_HISTORY_CHANGED", function() if f:IsShown() then J.Refresh() end end)
    ns.On("HOL_VOTES", function() if f:IsShown() then J.Refresh() end end)
    ns.On("HOL_LANGUAGE", function() if f:IsShown() then J.Refresh() end end)
end

function J.Footer()
    if not f then return end
    local run = ns.Tracker.Current()
    local lang = ns.Lang()
    if run then
        f.status:SetText(ns.L("BAR_LINE", lang):format(run.instance or "?", #run.pulls, run.bossKills or 0,
            ns.Duration(ns.Now() - (run.started or ns.Now()))))
    else
        f.status:SetText(ns.L("STATUS_NONE", lang))
    end
    f.endButton:SetShown(run ~= nil)
    f.endButton:SetLabel(ns.L("BTN_END", lang))
    f.menuButton:SetLabel(ns.L("BTN_MENU", lang))
end

function J.Refresh()
    if not f then return end
    J.Footer()
    f.title:SetText(ns.L("TITLE"))
    for _, b in ipairs(f.tabs) do
        b:SetLabel(ns.L(b.key))
        U.SetBorderColor(b, U.GOLD[1], U.GOLD[2], U.GOLD[3], b.id == f.current and 1 or 0.35)
    end
    if f.current == "runs" then
        local page = f.pages.runs
        local data = {}
        if ns.lastResult and ns.lastResult.demo then data[1] = ns.lastResult end
        for _, r in ipairs(ns.db.history) do data[#data + 1] = r end
        if J.selected then
            local still = false
            for _, r in ipairs(data) do if r == J.selected then still = true end end
            if not still then J.selected = nil end
        end
        J.selected = J.selected or data[1]
        page.list:SetData(data)
        page.empty:SetText(#data == 0 and ns.L("NO_RUNS") or "")
        FillDetail(page)
    elseif f.current == "fame" then
        FillFame(f.pages.fame)
    end
end

function J.Select(run)
    J.selected = run
    J.Refresh()
end

function J.Show(tab)
    if not f then Build() end
    f.current = tab or f.current or "runs"
    for id, page in pairs(f.pages) do page:SetShown(id == f.current) end
    U.ApplyScale(f)
    if not f:IsShown() then U.Place(f, "journal", { "CENTER", UIParent, "CENTER", 0, 0 }) end
    f:Show()
    J.Refresh()
end

function J.ShowRun(id, result)
    if not f then Build() end
    J.selected = nil
    for _, r in ipairs(ns.db.history) do if r.id == id then J.selected = r end end
    if not J.selected and result then J.selected = result end
    J.Show("runs")
    if J.selected then J.Refresh() end
end

function J.Toggle()
    if f and f:IsShown() then f:Hide() else J.Show() end
end
