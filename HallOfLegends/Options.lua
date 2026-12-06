-- Hall of Legends — settings (in the Hall's Settings tab and in the game's AddOns settings),
-- and the minimap button.

local _, ns = ...
local U = ns.UI
local O = {}
ns.Options = O

local function S() return ns.S() end
local function L(k) return ns.L(k) end

local builtPanels = {}

-- A checkbox with a label.
local function Check(parent, labelKey, get, set)
    local b = CreateFrame("CheckButton", nil, parent)
    b:SetSize(22, 22)
    b:SetNormalTexture("Interface\\Buttons\\UI-CheckBox-Up")
    b:SetPushedTexture("Interface\\Buttons\\UI-CheckBox-Down")
    b:SetHighlightTexture("Interface\\Buttons\\UI-CheckBox-Highlight", "ADD")
    b:SetCheckedTexture("Interface\\Buttons\\UI-CheckBox-Check")
    b.text = U.Text(b, 12)
    b.text:SetPoint("LEFT", b, "RIGHT", 4, 0)
    b.text:SetJustifyH("LEFT")
    b.text:SetWidth(380)
    b.text:SetTextColor(0.95, 0.92, 0.85)
    b:SetScript("OnClick", function(self) set(self:GetChecked() and true or false); O.RefreshAll() end)
    function b:Refresh() self.text:SetText(L(labelKey)); self:SetChecked(get() and true or false) end
    return b
end

-- A button that cycles through choices (right-click goes back).
local function Choice(parent, labelKey, choices, get, set)
    local f = CreateFrame("Frame", nil, parent)
    f:SetSize(420, 44)
    f.label = U.Text(f, 12)
    f.label:SetPoint("TOPLEFT", 2, 0)
    f.label:SetTextColor(0.8, 0.76, 0.68)
    f.button = U.Button(f, "", 300, 22)
    f.button:SetPoint("TOPLEFT", f.label, "BOTTOMLEFT", 0, -4)
    f.button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    f.button:SetScript("OnClick", function(_, mouse)
        local cur, idx = get(), 1
        for i, c in ipairs(choices) do if c[1] == cur then idx = i end end
        idx = idx + (mouse == "RightButton" and -1 or 1)
        if idx > #choices then idx = 1 elseif idx < 1 then idx = #choices end
        set(choices[idx][1])
        O.RefreshAll()
    end)
    function f:Refresh()
        self.label:SetText(L(labelKey))
        local cur = get()
        local text = tostring(cur)
        for _, c in ipairs(choices) do if c[1] == cur then text = L(c[2]) end end
        self.button:SetLabel(text)
    end
    return f
end

-- A size stepper: - 100% +
local function Stepper(parent, labelKey, get, set, lo, hi, step)
    local f = CreateFrame("Frame", nil, parent)
    f:SetSize(420, 44)
    f.label = U.Text(f, 12)
    f.label:SetPoint("TOPLEFT", 2, 0)
    f.label:SetTextColor(0.8, 0.76, 0.68)
    local minus = U.Button(f, "-", 26, 22, function() set(math.max(lo, get() - step)); O.RefreshAll() end)
    minus:SetPoint("TOPLEFT", f.label, "BOTTOMLEFT", 0, -4)
    f.value = U.Text(f, 13)
    f.value:SetPoint("LEFT", minus, "RIGHT", 10, 0)
    f.value:SetWidth(60)
    local plus = U.Button(f, "+", 26, 22, function() set(math.min(hi, get() + step)); O.RefreshAll() end)
    plus:SetPoint("LEFT", f.value, "RIGHT", 10, 0)
    function f:Refresh()
        self.label:SetText(L(labelKey))
        self.value:SetText(string.format("%d%%", math.floor(get() * 100 + 0.5)))
    end
    return f
end

local function Header(parent, key)
    local h = U.Text(parent, 15, U.TITLE, "OUTLINE")
    h:SetTextColor(U.GOLD[1], U.GOLD[2], U.GOLD[3])
    h.key = key
    return h
end

-- Builds every setting into a frame (used twice: the Hall's tab and the game's settings).
function O.Build(parent)
    local controls, headers = {}, {}
    local col, y = nil, 0
    local function Column(x)
        col = CreateFrame("Frame", nil, parent)
        col:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -8)
        col:SetSize(430, 520)
        y = 0
    end
    local function Add(w, h)
        w:SetPoint("TOPLEFT", col, "TOPLEFT", 0, -y)
        y = y + h
        controls[#controls + 1] = w
    end
    local function Head(key)
        local h = Header(col, key)
        h:SetPoint("TOPLEFT", col, "TOPLEFT", 0, -y - (y > 0 and 8 or 0))
        y = y + (y > 0 and 30 or 24)
        headers[#headers + 1] = h
    end
    Column(10)
    Head("SET_GENERAL")
    Add(Check(col, "SET_DUNGEONS", function() return S().dungeons end, function(v) S().dungeons = v end), 26)
    Add(Check(col, "SET_RAIDS", function() return S().raids end, function(v) S().raids = v end), 26)
    Add(Check(col, "SET_PVP", function() return S().pvp end, function(v) S().pvp = v end), 26)
    Add(Check(col, "SET_FINAL", function() return S().finalBoss end, function(v) S().finalBoss = v end), 26)
    Add(Check(col, "SET_LEAVE", function() return S().onLeave end, function(v) S().onLeave = v end), 26)
    Add(Check(col, "SET_DUOS", function() return (S().minGroup or 2) <= 2 end, function(v) S().minGroup = v and 2 or 3 end), 26)
    Head("SET_SHOW")
    Add(Check(col, "SET_POTG", function() return S().potg end, function(v) S().potg = v end), 26)
    Add(Check(col, "SET_CARDS", function() return S().cards end, function(v) S().cards = v end), 26)
    Add(Check(col, "SET_SOUNDS", function() return S().sounds end, function(v) S().sounds = v end), 26)
    Add(Check(col, "SET_SCREENSHOT", function() return S().screenshot end, function(v) S().screenshot = v end), 26)
    Add(Check(col, "SET_MINIMAP", function() return S().minimap end, function(v) S().minimap = v; O.Minimap() end), 26)
    Add(Check(col, "SET_RUNBAR", function() return S().runBar ~= false end, function(v) S().runBar = v; ns.Menu.RefreshBar() end), 26)
    Add(Stepper(col, "SET_SCALE", function() return tonumber(S().scale) or 1 end,
        function(v) S().scale = math.floor(v * 100 + 0.5) / 100; O.Rescale() end, 0.5, 3, 0.1), 50)

    Column(460)
    Head("SET_STYLE")
    Add(Choice(col, "SET_ROASTS", { { "friends", "ROASTS_friends" }, { "all", "ROASTS_all" }, { "off", "ROASTS_off" } },
        function() return S().roasts end, function(v) S().roasts = v end), 50)
    Add(Choice(col, "SET_LANGUAGE", { { "auto", "LANG_auto" }, { "en", "LANG_en" }, { "es", "LANG_es" } },
        function() return S().language end, function(v) S().language = v; ns.Fire("HOL_LANGUAGE") end), 50)
    Head("SET_CHAT")
    Add(Check(col, "SET_CHAT_AUTO", function() return S().chat.auto end, function(v) S().chat.auto = v end), 26)
    Add(Check(col, "SET_CHAT_ROASTS", function() return S().chat.roasts end, function(v) S().chat.roasts = v end), 26)
    Add(Choice(col, "SET_CHANNEL", { { "auto", "CHANNEL_auto" }, { "party", "CHANNEL_party" }, { "raid", "CHANNEL_raid" },
        { "guild", "CHANNEL_guild" }, { "self", "CHANNEL_self" } },
        function() return S().chat.channel end, function(v) S().chat.channel = v end), 50)
    Add(Choice(col, "SET_FORMAT", { { "compact", "FORMAT_compact" }, { "full", "FORMAT_full" }, { "headline", "FORMAT_headline" } },
        function() return S().chat.format end, function(v) S().chat.format = v end), 50)
    Add(Choice(col, "SET_CHAT_LANG", { { "auto", "LANG_auto" }, { "en", "LANG_en" }, { "es", "LANG_es" }, { "both", "LANG_both" } },
        function() return S().chat.language end, function(v) S().chat.language = v end), 50)
    local demo = U.Button(col, "Demo", 140, 24, function() if ns.Commands.test then ns.Commands.test("") end end)
    demo:SetPoint("TOPLEFT", col, "TOPLEFT", 0, -y - 10)

    local panel = { controls = controls, headers = headers }
    function panel:Refresh()
        for _, c in ipairs(self.controls) do c:Refresh() end
        for _, h in ipairs(self.headers) do h:SetText(L(h.key)) end
    end
    builtPanels[#builtPanels + 1] = panel
    panel:Refresh()
    parent:HookScript("OnShow", function() panel:Refresh() end)
    return panel
end

function O.RefreshAll()
    for _, p in ipairs(builtPanels) do p:Refresh() end
end

function O.Rescale()
    for _, name in ipairs({ "HallOfLegendsStage", "HallOfLegendsCards", "HallOfLegendsJournal" }) do
        local fr = _G[name]
        if fr then U.ApplyScale(fr) end
    end
end

-- ------------------------------------------------------------------ the game's AddOns settings
local function RegisterSettings()
    if not (Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory) then return end
    local page = CreateFrame("Frame")
    page:SetSize(900, 600)
    local title = U.Text(page, 22, U.TITLE, "OUTLINE")
    title:SetPoint("TOPLEFT", 16, -12)
    title:SetText("Hall of Legends")
    title:SetTextColor(U.GOLD[1], U.GOLD[2], U.GOLD[3])
    local text = U.Text(page, 13)
    text:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -12)
    text:SetWidth(560); text:SetJustifyH("LEFT")
    local open = U.Button(page, "", 220, 26, function()
        if SettingsPanel and SettingsPanel.IsShown and SettingsPanel:IsShown() and HideUIPanel then pcall(HideUIPanel, SettingsPanel) end
        if ns.Journal then ns.Journal.Show("settings") end
    end)
    open:SetPoint("TOPLEFT", text, "BOTTOMLEFT", 0, -14)
    local demo = U.Button(page, "Demo", 220, 26, function() if ns.Commands.test then ns.Commands.test("") end end)
    demo:SetPoint("TOPLEFT", open, "BOTTOMLEFT", 0, -8)
    page:SetScript("OnShow", function()
        local es = ns.Lang() == "es"
        text:SetText(es and "Todos los ajustes están en el Salón: cuándo sale el escenario, burlas, idioma, chat, sonidos y tamaño."
            or "Every setting is in the Hall: when the stage appears, roasts, language, chat, sounds and size.")
        open:SetLabel(es and "Abrir los ajustes" or "Open the settings")
    end)
    local ok, category = pcall(Settings.RegisterCanvasLayoutCategory, page, "Hall of Legends")
    if ok and category then
        pcall(Settings.RegisterAddOnCategory, category)
        O.category = category
    end
end

-- ------------------------------------------------------------------ minimap button
local mini
function O.Minimap()
    if not Minimap then return end
    if not mini then
        mini = CreateFrame("Button", "HallOfLegendsMinimapButton", Minimap)
        mini:SetSize(31, 31)
        mini:SetFrameStrata("MEDIUM")
        mini:SetFrameLevel(8)
        mini:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        mini:RegisterForDrag("LeftButton")
        local icon = mini:CreateTexture(nil, "BACKGROUND")
        icon:SetTexture("Interface\\Icons\\INV_Crown_02")
        icon:SetSize(20, 20)
        icon:SetPoint("CENTER", 0, 1)
        icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        local border = mini:CreateTexture(nil, "OVERLAY")
        border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
        border:SetSize(53, 53)
        border:SetPoint("TOPLEFT")
        mini:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
        mini:SetScript("OnClick", function(self, button)
            if GameTooltip then GameTooltip:Hide() end
            if button == "RightButton" then ns.Menu.Open(self) else ns.Journal.Toggle() end
        end)
        mini:SetScript("OnDragStart", function(self)
            self:SetScript("OnUpdate", function()
                local mx, my = Minimap:GetCenter()
                local cx, cy = GetCursorPosition()
                local sc = Minimap:GetEffectiveScale()
                local a = math.deg(math.atan2(cy / sc - my, cx / sc - mx))
                S().minimapAngle = a
                O.PlaceMinimap()
            end)
        end)
        mini:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
        U.Tooltip(mini, function(tt)
            tt:AddLine(ns.L("TITLE"), U.GOLD[1], U.GOLD[2], U.GOLD[3])
            ns.Menu.StatusLines(tt)
            tt:AddLine(ns.L("MINI_HINT"), 0.7, 0.7, 0.7)
        end)
    end
    O.PlaceMinimap()
    mini:SetShown(S().minimap and true or false)
end

-- Around the minimap's real edge (Forever's minimap was redesigned; no fixed radius).
function O.PlaceMinimap()
    if not mini then return end
    local a = math.rad(S().minimapAngle or 200)
    local r = (Minimap:GetWidth() or 140) / 2 + 8
    mini:ClearAllPoints()
    mini:SetPoint("CENTER", Minimap, "CENTER", math.cos(a) * r, math.sin(a) * r)
end

ns.On("HOL_READY", function() O.Minimap() end)
ns.On("HOL_READY", function() RegisterSettings() end)
ns.On("HOL_LANGUAGE", function() O.RefreshAll() end)
