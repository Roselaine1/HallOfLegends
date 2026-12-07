-- Hall of Legends — the Play of the Dungeon cinematic ("of the Raid" in raids, "of the Battle"
-- in battlegrounds).
-- The screen darkens behind letterbox bars, the title slams in, the player's model slides in
-- mid-attack, and their moment plays back: the spells that made it, one after another, with
-- the totals counting up. About ten seconds; click anywhere (or Skip) to jump to the stage.

local _, ns = ...
local U = ns.UI
local FX = {}
ns.PotGFX = FX

local W, H, DURATION = 1280, 720, 9.6
local ROWS = 5
local f, onDone

local ATTACK = { MAGE = 32, WARLOCK = 32, PRIEST = 32, DRUID = 53, SHAMAN = 53, HUNTER = 47,
                 ROGUE = 57, WARRIOR = 57, PALADIN = 57 }

local function Build()
    f = CreateFrame("Frame", "HallOfLegendsPotG", UIParent)
    f:SetAllPoints(UIParent)
    f:SetFrameStrata("FULLSCREEN_DIALOG")
    f:EnableMouse(true)
    f:Hide()
    -- the painted backdrop (light bursting from the left, where the hero stands), over black
    f.black = U.Tex(f, "BACKGROUND", 0, 0, 0, 1, -8)
    f.black:SetAllPoints()
    f.backdrop = U.Image(f, "BACKGROUND", "potg_backdrop", 1, 1, 1, 1, nil, -7)
    f.backdrop:SetAllPoints()
    f.dim = U.Tex(f, "BACKGROUND", 0, 0, 0, 0.25, -6)
    f.dim:SetAllPoints()
    f.vig = U.Image(f, "BACKGROUND", "vignette", 1, 1, 1, 1)
    f.vig:SetAllPoints()
    f.top = U.Tex(f, "ARTWORK", 0, 0, 0, 1)
    f.top:SetPoint("TOPLEFT"); f.top:SetPoint("TOPRIGHT")
    f.bottom = U.Tex(f, "ARTWORK", 0, 0, 0, 1)
    f.bottom:SetPoint("BOTTOMLEFT"); f.bottom:SetPoint("BOTTOMRIGHT")

    -- everything else is laid out on a 1280x720 board scaled to the screen
    local c = CreateFrame("Frame", nil, f)
    c:SetSize(W, H)
    c:SetPoint("CENTER")
    f.board = c

    local th = CreateFrame("Frame", nil, c)
    th:SetSize(1000, 90)
    th:SetPoint("TOP", 0, -50)
    f.titleHolder = th
    f.streak = U.Image(th, "BACKGROUND", "streak", U.GOLD[1], U.GOLD[2], U.GOLD[3], 0, "ADD")
    f.streak:SetPoint("CENTER"); f.streak:SetSize(1100, 110)
    f.title = U.Text(th, 60, U.TITLE, "OUTLINE")
    f.title:SetPoint("CENTER")
    f.title:SetTextColor(U.GOLD[1], U.GOLD[2], U.GOLD[3])
    f.sub = U.Text(c, 18)
    f.sub:SetPoint("TOP", th, "BOTTOM", 0, -2)
    f.sub:SetTextColor(0.85, 0.8, 0.7)

    f.glow = U.Image(c, "BACKGROUND", "glow", 1, 1, 1, 0, "ADD")
    f.glow:SetSize(560, 560)
    f.glow:SetPoint("CENTER", c, "LEFT", 330, -60)
    f.ring = U.Image(c, "ARTWORK", "ring", 1, 1, 1, 0, "ADD")
    f.ring:SetPoint("CENTER", f.glow, "CENTER")
    f.smoke = U.Image(c, "BORDER", "smoke", 0.4, 0.35, 0.5, 0, "BLEND")
    f.smoke:SetSize(620, 360)
    f.smoke:SetPoint("CENTER", f.glow, "CENTER", 0, -170)
    f.modelBox = U.ModelBox(c, 440, 560)
    f.modelBox:SetPoint("CENTER", f.glow, "CENTER", 0, 0)

    local right = CreateFrame("Frame", nil, c)
    right:SetSize(600, 560)
    right:SetPoint("LEFT", c, "LEFT", 620, -80)
    f.right = right
    f.kind = U.Text(right, 20, U.FONT, "OUTLINE")
    f.kind:SetPoint("TOPLEFT", 0, 0)
    f.kind:SetTextColor(U.GOLD[1], U.GOLD[2], U.GOLD[3])
    f.name = U.Text(right, 44, U.TITLE, "OUTLINE")
    f.name:SetPoint("TOPLEFT", f.kind, "BOTTOMLEFT", 0, -6)
    f.headline = U.Text(right, 21)
    f.headline:SetPoint("TOPLEFT", f.name, "BOTTOMLEFT", 0, -8)
    f.headline:SetWidth(590); f.headline:SetJustifyH("LEFT")
    f.where = U.Text(right, 15)
    f.where:SetPoint("TOPLEFT", f.headline, "BOTTOMLEFT", 0, -6)
    f.where:SetTextColor(0.75, 0.72, 0.65)

    f.rows = {}
    for i = 1, ROWS do
        local r = CreateFrame("Frame", nil, right)
        r:SetSize(590, 40)
        r.y = -190 - (i - 1) * 46
        r:SetPoint("TOPLEFT", right, "TOPLEFT", 0, r.y)
        r.icon = r:CreateTexture(nil, "ARTWORK")
        r.icon:SetSize(36, 36); r.icon:SetPoint("LEFT")
        r.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
        r.label = U.Text(r, 15)
        r.label:SetPoint("TOPLEFT", r.icon, "TOPRIGHT", 10, -1)
        r.label:SetJustifyH("LEFT")
        r.amount = U.Text(r, 16, U.FONT, "OUTLINE")
        r.amount:SetPoint("TOPRIGHT", r, "TOPRIGHT", 0, -1)
        r.barBg = U.Tex(r, "BACKGROUND", 1, 1, 1, 0.08)
        r.barBg:SetPoint("BOTTOMLEFT", r.icon, "BOTTOMRIGHT", 10, 2)
        r.barBg:SetPoint("BOTTOMRIGHT", r, "BOTTOMRIGHT", 0, 2)
        r.barBg:SetHeight(9)
        r.bar = U.Tex(r, "ARTWORK", 1, 1, 1, 0.9)
        r.bar:SetPoint("TOPLEFT", r.barBg, "TOPLEFT"); r.bar:SetPoint("BOTTOMLEFT", r.barBg, "BOTTOMLEFT")
        r.bar:SetWidth(1)
        f.rows[i] = r
    end

    f.totalLabel = U.Text(right, 14, U.FONT, "OUTLINE")
    f.totalLabel:SetPoint("TOPLEFT", right, "TOPLEFT", 0, -190 - ROWS * 46 - 6)
    f.totalLabel:SetTextColor(0.8, 0.75, 0.6)
    f.total = U.Text(right, 40, U.TITLE, "OUTLINE")
    f.total:SetPoint("TOPLEFT", f.totalLabel, "BOTTOMLEFT", 0, -2)
    f.total:SetTextColor(U.GOLD[1], U.GOLD[2], U.GOLD[3])

    f.hint = U.Text(c, 12)
    f.hint:SetPoint("BOTTOM", c, "BOTTOM", 0, 26)
    f.hint:SetTextColor(0.6, 0.6, 0.6)
    f.skip = U.Button(c, "", 90, 24, function() FX.Skip() end)
    f.skip:SetPoint("BOTTOMRIGHT", c, "BOTTOMRIGHT", -30, 20)
    f:SetScript("OnMouseDown", function() FX.Skip() end)
    -- however it ends (the end of the show, a click, Escape), the stage comes next
    f:SetScript("OnHide", function()
        U.Stop(f)
        local cb = onDone
        onDone = nil
        if cb then cb() end
    end)
    if UISpecialFrames then table.insert(UISpecialFrames, "HallOfLegendsPotG") end
end

-- What fills the rows: the spells behind the moment, or the player's numbers.
local function RowData(result, c)
    local rows = {}
    if c.spells and #c.spells > 0 then
        for i = 1, math.min(ROWS, #c.spells) do
            local s = c.spells[i]
            rows[i] = { icon = ns.SpellIcon(s.id), label = ns.SpellName(s.id), amt = s.amt }
        end
        return rows
    end
    local p = result.players[c.name] or {}
    local lang = ns.Lang()
    local function add(icon, label, v, short)
        if v and v > 0 then rows[#rows + 1] = { icon = icon, label = label, amt = v, short = short } end
    end
    if result.kind == "pvp" then
        add("Interface\\Icons\\Ability_Rogue_Eviscerate", ns.Awards.StatLine({ "kb", 0 }, lang):gsub("^0 ", ""), p.kb, true)
        add("Interface\\Icons\\Ability_Racial_BloodRage", ns.Awards.StatLine({ "hk", 0 }, lang):gsub("^0 ", ""), p.hk, true)
    end
    add("Interface\\Icons\\INV_Sword_04", ns.L("DAMAGE", lang), c.dmg or p.dmg)
    add("Interface\\Icons\\Spell_Holy_FlashHeal", ns.L("HEALING", lang), c.heal or p.heal)
    add("Interface\\Icons\\INV_Shield_06", ns.L("TAKEN", lang), c.taken or (result.kind ~= "pvp" and p.taken) or nil)
    return rows
end

local function Total(c, result)
    local k, v = c.kind, c.vals or {}
    local p = result.players[c.name] or {}
    if k == "lifesaver" or k == "pvp_heal" then return c.heal or p.heal or 0, ns.L("HEALING") end
    if k == "wall" then return c.taken or p.taken or 0, ns.L("TAKEN") end
    if k == "shutdown" then return v[1] or 0, ns.L("INTERRUPTS"), true end
    if k == "pvp_kb" then return v[1] or 0, ns.Awards.StatLine({ "kb", 0 }):gsub("^0 ", ""), true end
    if k == "pvp_obj" then return v[2] or 0, tostring(v[1] or ""), true end
    return c.dmg or p.dmg or 0, ns.L("DAMAGE")
end

local function Finish()
    if f and f:IsShown() then f:Hide() end
end

-- Fits the show to the screen: the board is scaled to fit whole (any shape of screen), and the
-- backdrop covers the screen (cropping its top and bottom, or its sides while keeping the left).
function FX.Fit()
    if not f then return end
    local sw, sh = UIParent:GetWidth() or 1024, UIParent:GetHeight() or 768
    f.board:SetScale(math.max(0.1, math.min(sw / W, sh / H)))
    f.barH = sh * 0.11
    local img, scr = 1376 / 768, sw / math.max(1, sh)
    if scr > img then
        local v = (1 - img / scr) / 2
        f.backdrop:SetTexCoord(0, 1, v, 1 - v)
    else
        local u = 1 - scr / img
        f.backdrop:SetTexCoord(u * 0.25, 1 - u * 0.75, 0, 1)
    end
end

function FX.Skip()
    Finish()
end

function FX.IsPlaying() return f ~= nil and f:IsShown() end

function FX.Play(result, done)
    local c = result and result.potg
    if not c then if done then done() end return end
    if not f then Build() end
    if f:IsShown() then
        onDone = nil
        f:Hide()
    end
    onDone = done
    local lang = ns.Lang()
    local p = result.players[c.name] or {}
    local r, g, b = ns.ClassRGB(p.class)

    FX.Fit()
    local barH = f.barH or 80

    f.title:SetText(ns.Upper(ns.PlayName(result.kind, lang)))
    local where = ns.PotG.Where(c, lang)
    f.sub:SetText((result.instance or "") .. (where ~= "" and ("  ·  " .. where) or ""))
    f.kind:SetText(ns.Upper(ns.PotG.KindName(c, lang)))
    f.name:SetText(c.name)
    f.name:SetTextColor(r, g, b)
    f.headline:SetText(ns.PotG.Headline(c, lang))
    local dur = c.where and c.where.dur
    f.where:SetText(dur and ns.L("IN_TIME", lang):format(ns.Duration(dur)) or "")
    f.glow:SetVertexColor(r, g, b, 0)
    f.ring:SetVertexColor(r, g, b, 0)
    f.hint:SetText(lang == "es" and "Haz clic para saltar" or "Click anywhere to skip")
    f.skip:SetLabel(ns.L("BTN_SKIP", lang))

    local rows = RowData(result, c)
    local maxAmt = 0
    for _, row in ipairs(rows) do maxAmt = math.max(maxAmt, row.amt) end
    for i, rf in ipairs(f.rows) do
        local row = rows[i]
        rf:SetAlpha(0)
        rf.data = row
        if row then
            rf:Show()
            rf.icon:SetTexture(row.icon)
            rf.label:SetText(row.label)
            rf.amount:SetText("")
            rf.bar:SetColorTexture(r, g, b, 0.9)
            rf.bar:SetWidth(1)
            rf.frac = maxAmt > 0 and row.amt / maxAmt or 0
        else
            rf:Hide()
        end
    end
    local total, totalLabel, whole = Total(c, result)
    f.totalLabel:SetText(ns.Upper(totalLabel or ""))
    f.total:SetText("")
    f.totalLabel:SetAlpha(0)

    U.ShowPerson(f.modelBox, U.Person(result, c.name), { anim = ATTACK[p.class or ""] or 57, dist = 1.05, facing = 0.35 })
    f.modelBox:SetAlpha(0)
    for _, w in ipairs({ f.titleHolder, f.sub, f.kind, f.name, f.headline, f.where }) do w:SetAlpha(0) end
    f.top:SetHeight(1); f.bottom:SetHeight(1)
    f:SetAlpha(1)
    f:Show()
    U.Sound("potg")

    local swapped = false
    local Span, Out = U.Span, U.Out
    U.Animate(f, DURATION, function(_, time)
        local a = Out(Span(time, 0, 0.35))
        f.black:SetAlpha(a); f.dim:SetAlpha(0.25 * a); f.vig:SetAlpha(a)
        f.backdrop:SetAlpha(Out(Span(time, 0.1, 0.9)))
        f.top:SetHeight(math.max(1, barH * a)); f.bottom:SetHeight(math.max(1, barH * a))
        -- title slam
        local ts = Span(time, 0.25, 0.85)
        f.titleHolder:SetAlpha(ts)
        f.titleHolder:SetScale(1 + 1.4 * (1 - Out(ts)))
        local st = Span(time, 0.6, 0.9)
        f.streak:SetAlpha(st > 0 and (0.9 - 0.55 * Span(time, 0.9, 1.6)) or 0)
        f.sub:SetAlpha(Span(time, 1.0, 1.5))
        -- the player
        local ms = Out(Span(time, 0.9, 1.5))
        f.modelBox:SetAlpha(ms)
        f.modelBox:SetPoint("CENTER", f.glow, "CENTER", -160 * (1 - ms), 0)
        f.glow:SetVertexColor(r, g, b, 0.55 * ms + 0.1 * math.sin(time * 2.4) * ms)
        f.smoke:SetAlpha(0.2 * ms)
        local rs = Span(time, 0.95, 1.7)
        f.ring:SetSize(80 + 700 * Out(rs), 80 + 700 * Out(rs))
        f.ring:SetVertexColor(r, g, b, rs > 0 and 0.9 * (1 - rs) or 0)
        for i, w in ipairs({ f.kind, f.name, f.headline, f.where }) do
            local s = Out(Span(time, 1.3 + i * 0.08, 1.8 + i * 0.08))
            w:SetAlpha(s)
        end
        -- the replay: one spell after another
        for i, rf in ipairs(f.rows) do
            if rf.data then
                local t0 = 2.0 + (i - 1) * 0.7
                local s = Span(time, t0, t0 + 0.3)
                rf:SetAlpha(s)
                rf:SetPoint("TOPLEFT", f.right, "TOPLEFT", 60 * (1 - Out(s)), rf.y)
                local g2 = Out(Span(time, t0 + 0.1, t0 + 0.8))
                rf.bar:SetWidth(math.max(1, (rf.barBg:GetWidth() or 300) * rf.frac * g2))
                local v = rf.data.amt * g2
                rf.amount:SetText(rf.data.short and tostring(math.floor(v + 0.5)) or ns.Short(v))
            end
        end
        local tt = Out(Span(time, 2.0, 6.4))
        f.totalLabel:SetAlpha(Span(time, 2.0, 2.4))
        f.total:SetText(whole and tostring(math.floor(total * tt + 0.5)) or ns.Short(total * tt))
        if time > 6.6 and not swapped then
            swapped = true
            U.Animation(f.modelBox, 82)
        end
        -- fade out
        f:SetAlpha(1 - Span(time, 8.8, DURATION))
    end, Finish)
end

-- A fight starting mid-show: get out of the way (the stage still opens; it doesn't block anything).
ns.On("PLAYER_REGEN_DISABLED", function() if FX.IsPlaying() then FX.Skip() end end)
