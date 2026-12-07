-- Hall of Legends — shared look: fonts, colors, buttons, animation, sounds and 3D models.

local _, ns = ...
local U = {}
ns.UI = U

U.TEX = ns.PATH .. "Textures\\"
U.WHITE = "Interface\\Buttons\\WHITE8x8"
U.FONT = "Fonts\\FRIZQT__.TTF"
U.TITLE = "Fonts\\MORPHEUS.TTF"
U.GOLD = { 0.91, 0.76, 0.36 }
U.CAT = { glory = { 0.95, 0.80, 0.40 }, fun = { 0.55, 0.80, 1.00 }, shame = { 1.00, 0.45, 0.40 } }

-- ------------------------------------------------------------------ building blocks
function U.Tex(parent, layer, r, g, b, a, sub)
    local t = parent:CreateTexture(nil, layer or "ARTWORK", nil, sub)
    if t.SetColorTexture then t:SetColorTexture(r or 1, g or 1, b or 1, a or 1)
    else t:SetTexture(U.WHITE); t:SetVertexColor(r or 1, g or 1, b or 1, a or 1) end
    return t
end

function U.Image(parent, layer, file, r, g, b, a, blend, sub)
    local t = parent:CreateTexture(nil, layer or "ARTWORK", nil, sub)
    t:SetTexture(file:find("\\") and file or (U.TEX .. file .. ".tga"))
    t:SetVertexColor(r or 1, g or 1, b or 1, a or 1)
    if blend then t:SetBlendMode(blend) end
    return t
end

-- Vertical ("VERTICAL": bottom color first) or horizontal gradient.
function U.Gradient(t, orient, r1, g1, b1, a1, r2, g2, b2, a2)
    t:SetTexture(U.WHITE)
    if t.SetGradient and CreateColor then
        local ok = pcall(t.SetGradient, t, orient, CreateColor(r1, g1, b1, a1), CreateColor(r2, g2, b2, a2))
        if ok then return t end
    end
    if t.SetGradientAlpha then
        local ok = pcall(t.SetGradientAlpha, t, orient, r1, g1, b1, a1, r2, g2, b2, a2)
        if ok then return t end
    end
    t:SetVertexColor((r1 + r2) / 2, (g1 + g2) / 2, (b1 + b2) / 2, (a1 + a2) / 2)
    return t
end

function U.Text(parent, size, font, flags, layer)
    local fs = parent:CreateFontString(nil, layer or "OVERLAY")
    local ok = pcall(fs.SetFont, fs, font or U.FONT, size or 12, flags or "")
    if not ok or not fs:GetFont() then
        if GameFontNormal then fs:SetFontObject(GameFontNormal) end
    end
    fs:SetShadowOffset(1, -1)
    fs:SetShadowColor(0, 0, 0, 0.9)
    fs:SetTextColor(1, 1, 1)
    return fs
end

-- Sets a line of text and shrinks its font (down to 70%) until it fits `maxW`, so long names and
-- Spanish award names never spill out of their space. maxLines > 1 lets it wrap that far first.
function U.Fit(fs, text, maxW, size, font, flags, maxLines)
    fs:SetText(text or "")
    maxLines = maxLines or 1
    fs:SetWidth(maxW)
    if fs.SetWordWrap then fs:SetWordWrap(maxLines > 1) end
    if fs.SetMaxLines and maxLines > 1 then fs:SetMaxLines(maxLines) end
    local s = size
    while s > size * 0.7 do
        pcall(fs.SetFont, fs, font or U.FONT, s, flags or "")
        local w = fs:GetStringWidth() or 0
        if w <= maxW * maxLines * 0.98 then break end
        s = s - 1
    end
    return fs
end

-- An award icon in the gold laurel medallion: the icon is cut round and sits inside the ring.
function U.Medallion(parent, size)
    local m = CreateFrame("Frame", nil, parent)
    m:SetSize(size, size)
    m.back = U.Tex(m, "BACKGROUND", 0.05, 0.03, 0.03, 1)
    m.icon = m:CreateTexture(nil, "ARTWORK")
    m.icon:SetPoint("CENTER", 0, size * 0.01)
    m.icon:SetSize(size * 0.6, size * 0.6)
    m.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    m.back:SetAllPoints(m.icon)
    if m.CreateMaskTexture then
        local ok = pcall(function()
            local mask = m:CreateMaskTexture()
            mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
            mask:SetAllPoints(m.icon)
            m.icon:AddMaskTexture(mask)
            m.back:AddMaskTexture(mask)
        end)
        if not ok then m.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93) end
    end
    m.ring = U.Image(m, "OVERLAY", "medallion")
    m.ring:SetAllPoints()
    function m:SetIcon(tex) self.icon:SetTexture(tex or "Interface\\Icons\\INV_Misc_QuestionMark") end
    return m
end

-- A thin border of four lines.
function U.Border(frame, r, g, b, a, size)
    size = size or 1
    local lines = {}
    for i, side in ipairs({ "TOP", "BOTTOM", "LEFT", "RIGHT" }) do
        local t = U.Tex(frame, "BORDER", r, g, b, a)
        if side == "TOP" or side == "BOTTOM" then
            t:SetPoint(side .. "LEFT"); t:SetPoint(side .. "RIGHT"); t:SetHeight(size)
        else
            t:SetPoint("TOP" .. side); t:SetPoint("BOTTOM" .. side); t:SetWidth(size)
        end
        lines[i] = t
    end
    frame.border = lines
    return lines
end

function U.SetBorderColor(frame, r, g, b, a)
    for _, t in ipairs(frame.border or {}) do
        if t.SetColorTexture then t:SetColorTexture(r, g, b, a or 1) else t:SetVertexColor(r, g, b, a or 1) end
    end
end

-- A dark button with a gold edge.
function U.Button(parent, text, w, h, onClick)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(w or 120, h or 26)
    local bg = U.Tex(b, "BACKGROUND", 0.08, 0.06, 0.05, 0.92)
    bg:SetAllPoints()
    local shine = U.Tex(b, "ARTWORK", 1, 1, 1, 0.06)
    shine:SetPoint("TOPLEFT", 1, -1); shine:SetPoint("TOPRIGHT", -1, -1); shine:SetHeight((h or 26) / 2)
    U.Border(b, U.GOLD[1], U.GOLD[2], U.GOLD[3], 0.55)
    local hl = U.Tex(b, "HIGHLIGHT", U.GOLD[1], U.GOLD[2], U.GOLD[3], 0.18)
    hl:SetAllPoints()
    b.label = U.Text(b, 12)
    b.label:SetPoint("CENTER")
    b.label:SetText(text or "")
    b.label:SetTextColor(1, 0.92, 0.7)
    b:SetScript("OnClick", function(self, ...)
        if onClick then onClick(self, ...) end
    end)
    b:SetScript("OnEnable", function(self) self.label:SetTextColor(1, 0.92, 0.7) end)
    b:SetScript("OnDisable", function(self) self.label:SetTextColor(0.5, 0.5, 0.5) end)
    function b:SetLabel(t) self.label:SetText(t) end
    return b
end

function U.CloseButton(parent, onClick)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(24, 24)
    b:SetPoint("TOPRIGHT", -8, -8)
    b.label = U.Text(b, 16, U.FONT, "OUTLINE")
    b.label:SetPoint("CENTER")
    b.label:SetText("x")
    b.label:SetTextColor(U.GOLD[1], U.GOLD[2], U.GOLD[3])
    local hl = U.Tex(b, "HIGHLIGHT", 1, 1, 1, 0.12)
    hl:SetAllPoints()
    b:SetScript("OnClick", function() if onClick then onClick() else parent:Hide() end end)
    return b
end

-- Drag to move; the position is remembered.
function U.Movable(frame, key)
    frame:SetMovable(true)
    frame:SetClampedToScreen(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", function(self) self:StartMoving() end)
    frame:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local p, _, rp, x, y = self:GetPoint(1)
        local s = ns.S()
        s.positions = s.positions or {}
        s.positions[key] = { p, rp, x, y }
    end)
end

function U.Place(frame, key, default)
    local pos = ns.S().positions and ns.S().positions[key]
    frame:ClearAllPoints()
    if pos and pos[1] then
        frame:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4])
        if U.OnScreen(frame) then return end
        -- the saved spot no longer fits this screen: back to the middle
        ns.S().positions[key] = nil
        frame:ClearAllPoints()
    end
    frame:SetPoint(unpack(default or { "CENTER" }))
end

-- The screen or the UI scale changed: refit whatever is open.
local function Refit()
    for name, key in pairs({ HallOfLegendsStage = "stage", HallOfLegendsCards = "cards", HallOfLegendsJournal = "journal" }) do
        local fr = _G[name]
        if fr and fr:IsShown() then
            U.ApplyScale(fr)
            if not U.OnScreen(fr) then U.Place(fr, key, { "CENTER", UIParent, "CENTER", 0, 0 }) end
        end
    end
    if ns.PotGFX and ns.PotGFX.Fit then ns.PotGFX.Fit() end
    if ns.Menu and ns.Menu.Close then ns.Menu.Close() end
end
ns.On("DISPLAY_SIZE_CHANGED", function() ns.After(0.2, Refit) end)
ns.On("UI_SCALE_CHANGED", function() ns.After(0.2, Refit) end)
U.Refit = Refit

-- Windows are sized to the screen, not to the UI scale, so they read the same on a 4K TV at a
-- tiny UI scale and on a small laptop screen:
--   * at "Window size" 100% a window fills about `fill` of the screen's height, and no more than
--     `fillW` (94%) of its width, whichever is smaller (narrow and 4:3 screens);
--   * whatever "Window size" says, a window is never bigger than the screen.
function U.FitScale(w, h, fill, fillW)
    local sw = UIParent and UIParent:GetWidth() or 1024
    local sh = UIParent and UIParent:GetHeight() or 768
    if not (w and h and w > 0 and h > 0 and sw > 0 and sh > 0) then return 1 end
    local user = math.max(0.5, math.min(3, tonumber(ns.S().scale) or 1))
    local base = 1
    if fill then base = math.min(sh * fill / h, sw * (fillW or 0.94) / w) end
    local fit = math.min(sw * 0.98 / w, sh * 0.96 / h)
    return math.max(0.2, math.min(base * user, fit))
end

function U.ApplyScale(frame)
    frame:SetScale(U.FitScale(frame:GetWidth(), frame:GetHeight(), frame.fill, frame.fillW))
end

-- True if a frame sits wholly on screen (after a resolution change a saved spot may not).
function U.OnScreen(frame)
    local ok, l, r, t, b = pcall(function() return frame:GetLeft(), frame:GetRight(), frame:GetTop(), frame:GetBottom() end)
    if not ok or not (l and r and t and b) then return true end
    local s = frame:GetEffectiveScale() / math.max(0.01, UIParent:GetEffectiveScale())
    local sw, sh = UIParent:GetWidth(), UIParent:GetHeight()
    return l * s >= -2 and b * s >= -2 and r * s <= sw + 2 and t * s <= sh + 2
end

function U.Tooltip(frame, fn)
    frame:SetScript("OnEnter", function(self)
        if not GameTooltip then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        fn(GameTooltip, self)
        GameTooltip:Show()
    end)
    frame:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
end

-- ------------------------------------------------------------------ animation
local anims = {}
local driver = CreateFrame("Frame")
driver:Hide()
driver:SetScript("OnUpdate", function()
    local now = GetTime()
    local i = 1
    while anims[i] do
        local a = anims[i]
        local t = a.dur > 0 and math.min(1, (now - a.start) / a.dur) or 1
        local ok, err = pcall(a.fn, t, now - a.start)
        if not ok and geterrorhandler then geterrorhandler()(err); t = 1 end
        if t >= 1 then
            table.remove(anims, i)
            if a.done then pcall(a.done) end
        else
            i = i + 1
        end
    end
    if #anims == 0 then driver:Hide() end
end)

-- Calls fn(t, elapsed) every frame for dur seconds (t goes 0 to 1), then done().
function U.Animate(owner, dur, fn, done)
    local a = { owner = owner, start = GetTime(), dur = dur, fn = fn, done = done }
    anims[#anims + 1] = a
    driver:Show()
    return a
end

-- Stops an owner's animations; with finish, jumps them to the end first.
function U.Stop(owner, finish)
    local i = 1
    while anims[i] do
        local a = anims[i]
        if a.owner == owner then
            table.remove(anims, i)
            if finish then pcall(a.fn, 1, a.dur); if a.done then pcall(a.done) end end
        else
            i = i + 1
        end
    end
end

function U.Clamp(x) return x < 0 and 0 or (x > 1 and 1 or x) end
-- 0..1 within [a, b] of a timeline in seconds
function U.Span(time, a, b) return U.Clamp((time - a) / (b - a)) end
function U.Out(t) return 1 - (1 - t) ^ 3 end
function U.Back(t) local c = 1.6; t = t - 1; return 1 + (c + 1) * t ^ 3 + c * t ^ 2 end

-- ------------------------------------------------------------------ sounds
-- Your own sounds win: put my_fanfare.ogg, my_award.ogg, my_potg.ogg, my_roast.ogg or
-- my_vote.ogg (or .mp3) in the addon's Sounds folder.
local SOUNDKITS = {
    fanfare = { "READY_CHECK", 8960 }, award = { "IG_QUEST_LIST_COMPLETE", 878 },
    potg = { "RAID_WARNING", 8959 }, roast = { "IG_MAINMENU_OPTION_CHECKBOX_OFF", 857 },
    vote = { "IG_MAINMENU_OPTION_CHECKBOX_ON", 856 }, open = { "IG_MAINMENU_OPEN", 850 },
}
function U.Sound(kind)
    if not ns.S().sounds then return end
    for _, ext in ipairs({ ".ogg", ".mp3" }) do
        local ok, willPlay = pcall(PlaySoundFile, ns.PATH .. "Sounds\\my_" .. kind .. ext, "Master")
        if ok and willPlay then return end
    end
    local k = SOUNDKITS[kind]
    if not k or not PlaySound then return end
    local id = (SOUNDKIT and SOUNDKIT[k[1]]) or k[2]
    pcall(PlaySound, id, "Master")
end

-- ------------------------------------------------------------------ 3D models
-- Someone nearby shows as themselves. Anyone else shows as their race's model (the same file
-- list StealthCombatUI's codec uses), or their class crest if even that's unknown.
local RACE_MODELS = {
    Human    = { { 1011653, 119940 }, { 1000764, 119563 } },
    Dwarf    = { { 878772, 118355 },  { 950080, 118135 } },
    NightElf = { { 974343, 120791 },  { 921844, 120590 } },
    Gnome    = { { 900914, 119159 },  { 940356, 119063 } },
    Draenei  = { { 1005887, 117721 }, { 1022598, 117437 } },
    Worgen   = { { 307454 },          { 307453 } },
    Orc      = { { 917116, 121287 },  { 949470, 121087 } },
    Scourge  = { { 959310, 121768 },  { 997378, 121608 } },
    Tauren   = { { 968705, 122055 },  { 986648, 121961 } },
    Troll    = { { 1022938, 122560 }, { 1018060, 122414 } },
    BloodElf = { { 1100087, 117170 }, { 1100258, 116921 } },
    Goblin   = { { 119376 },          { 119369 } },
}

function U.Crest(tex, class)
    if class and CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[class] then
        tex:SetTexture("Interface\\TargetingFrame\\UI-Classes-Circles")
        tex:SetTexCoord(unpack(CLASS_ICON_TCOORDS[class]))
    else
        tex:SetTexture("Interface\\CharacterFrame\\TempPortrait")
        tex:SetTexCoord(0, 1, 0, 1)
    end
end

-- A model box: the 3D model plus a crest to fall back on.
function U.ModelBox(parent, w, h)
    local box = CreateFrame("Frame", nil, parent)
    box:SetSize(w, h)
    local m = CreateFrame("PlayerModel", nil, box)
    m:SetAllPoints()
    box.model = m
    box.crest = box:CreateTexture(nil, "ARTWORK")
    box.crest:SetSize(math.min(w, h) * 0.45, math.min(w, h) * 0.45)
    box.crest:SetPoint("CENTER", 0, -h * 0.1)
    box.crest:Hide()
    pcall(m.SetScript, m, "OnModelLoaded", function(self)
        self.loaded = true
        box:Pose()
    end)
    function box:Pose()
        local mm = self.model
        if self.zoom and mm.SetPortraitZoom then pcall(mm.SetPortraitZoom, mm, self.zoom) end
        if mm.SetCamDistanceScale then pcall(mm.SetCamDistanceScale, mm, self.dist or 1) end
        if mm.SetFacing then pcall(mm.SetFacing, mm, self.facing or 0) end
        if self.anim and mm.SetAnimation then pcall(mm.SetAnimation, mm, self.anim) end
    end
    return box
end

local function RaceFile(person)
    if person.race and RACE_MODELS[person.race] then return person.race end
    if person.raceName and C_CreatureInfo and C_CreatureInfo.GetRaceInfo then
        for id = 1, 40 do
            local ok, info = pcall(C_CreatureInfo.GetRaceInfo, id)
            if ok and type(info) == "table" and info.raceName == person.raceName then return info.clientFileString end
        end
    end
    return nil
end

-- person = { name, class, race, raceName, sex }; opts = { anim, zoom, dist, facing }
function U.ShowPerson(box, person, opts)
    opts = opts or {}
    box.anim, box.zoom, box.dist, box.facing = opts.anim, opts.zoom or 0, opts.dist or 1, opts.facing or 0
    box.token = (box.token or 0) + 1
    local m = box.model
    m.loaded = false
    box.crest:Hide()
    m:Show()
    local unit = person.name and ns.FindUnit(person.name)
    if unit and ns.Call(UnitIsVisible, unit) then
        pcall(m.SetUnit, m, unit)
        box:Pose()
        return
    end
    local race = RaceFile(person)
    local ids = race and RACE_MODELS[race] and person.sex and RACE_MODELS[race][person.sex == 3 and 2 or 1]
    if ids then
        local token = box.token
        local function Try(i)
            if box.token ~= token then return end
            local id = ids[i]
            if not id then m:Hide(); U.Crest(box.crest, person.class); box.crest:Show() return end
            m.loaded = false
            pcall(m.SetModel, m, id)
            box:Pose()
            ns.After(1.5, function()
                if box.token == token and not m.loaded and m.HasScript and m:HasScript("OnModelLoaded") then Try(i + 1) end
            end)
        end
        Try(1)
        return
    end
    m:Hide()
    U.Crest(box.crest, person.class)
    box.crest:Show()
end

function U.Animation(box, anim)
    box.anim = anim
    if box.model:IsShown() and box.model.SetAnimation then pcall(box.model.SetAnimation, box.model, anim) end
end

-- The person record for someone in a result.
function U.Person(result, name)
    local p = result.players and result.players[name] or {}
    return { name = name, class = p.class, race = p.race, raceName = p.raceName, sex = p.sex }
end
