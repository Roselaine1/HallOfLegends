-- Hall of Legends — buttons instead of slash commands.
--   The menu: right-click the minimap button (or the game's AddOns menu entry) for everything:
--   the Hall, the last stage, the Play of the Dungeon, the highlight cards, posting to chat,
--   ending a run, demos and settings. The Hall's bottom row has "End this run" and "Menu" too.

local _, ns = ...
local U = ns.UI
local Mn = {}
ns.Menu = Mn

local ITEM_W, ITEM_H = 250, 24
local menu, catcher

-- Readable at any UI scale (about the same size on screen at 100% "Window size"), and never
-- taller or wider than the screen.
function U.ScreenScale(w, h)
    local sh = UIParent and UIParent:GetHeight() or 768
    local sw = UIParent and UIParent:GetWidth() or 1024
    local user = math.max(0.5, math.min(3, tonumber(ns.S().scale) or 1))
    local s = math.max(0.6, math.min(4, sh / 800)) * user
    if w and h and w > 0 and h > 0 then s = math.min(s, sw * 0.98 / w, sh * 0.96 / h) end
    return math.max(0.2, s)
end

local function L(k) return ns.L(k) end

-- ------------------------------------------------------------------ the menu
local function Build()
    catcher = CreateFrame("Button", nil, UIParent)
    catcher:SetAllPoints(UIParent)
    catcher:SetFrameStrata("FULLSCREEN")
    catcher:RegisterForClicks("AnyUp")
    catcher:SetScript("OnClick", function() Mn.Close() end)
    catcher:Hide()

    menu = CreateFrame("Frame", "HallOfLegendsMenu", UIParent)
    menu:SetFrameStrata("FULLSCREEN_DIALOG")
    menu:SetClampedToScreen(true)
    menu:EnableMouse(true)
    menu:Hide()
    local bg = U.Tex(menu, "BACKGROUND", 1, 1, 1, 1)
    bg:SetAllPoints()
    U.Gradient(bg, "VERTICAL", 0.03, 0.02, 0.03, 0.97, 0.1, 0.07, 0.11, 0.97)
    U.Border(menu, U.GOLD[1], U.GOLD[2], U.GOLD[3], 0.7, 1)
    menu.title = U.Text(menu, 15, U.TITLE, "OUTLINE")
    menu.title:SetPoint("TOPLEFT", 10, -8)
    menu.title:SetTextColor(U.GOLD[1], U.GOLD[2], U.GOLD[3])
    menu.items = {}
    menu:SetScript("OnHide", function() catcher:Hide() end)
    if UISpecialFrames then table.insert(UISpecialFrames, "HallOfLegendsMenu") end
end

local function Item(i)
    local b = menu.items[i]
    if b then return b end
    b = CreateFrame("Button", nil, menu)
    b:SetSize(ITEM_W - 12, ITEM_H)
    local hl = U.Tex(b, "HIGHLIGHT", U.GOLD[1], U.GOLD[2], U.GOLD[3], 0.16)
    hl:SetAllPoints()
    b.text = U.Text(b, 12)
    b.text:SetPoint("LEFT", 8, 0)
    b.text:SetJustifyH("LEFT")
    b.line = U.Tex(b, "ARTWORK", U.GOLD[1], U.GOLD[2], U.GOLD[3], 0.35)
    b.line:SetPoint("LEFT", 4, 0); b.line:SetPoint("RIGHT", -4, 0); b.line:SetHeight(1)
    b:SetScript("OnClick", function(self)
        Mn.Close()
        if self.fn then self.fn() end
    end)
    menu.items[i] = b
    return b
end

-- What's in the menu right now.
local function Entries()
    local last = ns.Results.Last()
    local run = ns.Tracker.Current()
    local list = {
        { text = L("MENU_HALL"), fn = function() ns.Journal.Show("runs") end },
        { sep = true },
        { text = L("MENU_STAGE"), fn = function() ns.Stage.Show(last, { replay = true }) end, off = not last },
        { text = L("MENU_PLAY"):format(ns.PlayName(last and last.kind)), fn = function() ns.PotGFX.Play(last, nil) end,
          off = not (last and last.potg) },
        { text = L("MENU_CARDS"), fn = function() ns.Cards.Show(last) end, off = not last },
        { text = L("MENU_POST"), fn = function() ns.Announce.Post(last) end, off = not last },
    }
    if run then
        local leader = not (IsInGroup and IsInGroup()) or ns.Call(UnitIsGroupLeader, "player") == true
        list[#list + 1] = { sep = true }
        list[#list + 1] = { text = L(leader and "MENU_END_GROUP" or "MENU_END_ME"), fn = function() ns.Tracker.EndCommand() end,
                            gold = true }
    end
    list[#list + 1] = { sep = true }
    list[#list + 1] = { text = L("MENU_DEMO_PARTY"), fn = function() ns.Commands.test("") end }
    list[#list + 1] = { text = L("MENU_DEMO_RAID"), fn = function() ns.Commands.test("raid") end }
    list[#list + 1] = { text = L("MENU_DEMO_PVP"), fn = function() ns.Commands.test("pvp") end }
    list[#list + 1] = { sep = true }
    list[#list + 1] = { text = L("TAB_FAME"), fn = function() ns.Journal.Show("fame") end }
    list[#list + 1] = { text = L("TAB_SETTINGS"), fn = function() ns.Journal.Show("settings") end }
    return list
end

function Mn.Open(anchor)
    if not menu then Build() end
    if menu:IsShown() then Mn.Close() return end
    menu.title:SetText(ns.L("TITLE"))
    local y = -30
    local n = 0
    for i, e in ipairs(Entries()) do
        local b = Item(i)
        n = i
        b.fn = e.fn
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", menu, "TOPLEFT", 6, y)
        if e.sep then
            b:SetHeight(9); b.text:SetText(""); b.line:Show(); b:EnableMouse(false); b:Disable()
            y = y - 9
        else
            b:SetHeight(ITEM_H); b.line:Hide(); b:EnableMouse(true)
            b.text:SetText(e.text)
            b:SetEnabled(not e.off)
            if e.off then b.text:SetTextColor(0.45, 0.45, 0.45)
            elseif e.gold then b.text:SetTextColor(U.GOLD[1], U.GOLD[2], U.GOLD[3])
            else b.text:SetTextColor(1, 0.95, 0.85) end
            y = y - ITEM_H
        end
        b:Show()
    end
    for i = n + 1, #menu.items do menu.items[i]:Hide() end
    menu:SetSize(ITEM_W, -y + 8)
    menu:SetScale(U.ScreenScale(ITEM_W, -y + 8))
    menu:ClearAllPoints()
    local x, y = nil, nil
    if anchor and anchor.GetCenter and anchor ~= UIParent then x, y = anchor:GetCenter() end
    if x and y then
        -- open toward the middle of the screen from wherever the button is
        local sw, sh = UIParent:GetWidth() or 1024, UIParent:GetHeight() or 768
        local v = y > sh / 2 and "TOP" or "BOTTOM"
        local h = x > sw * 0.66 and "RIGHT" or (x < sw * 0.33 and "LEFT" or "")
        local av = v == "TOP" and "BOTTOM" or "TOP"
        menu:SetPoint(v .. h, anchor, av .. h, 0, 0)
    else
        menu:SetPoint("CENTER", UIParent, "CENTER")
    end
    catcher:Show()
    menu:Show()
    U.Sound("open")
end

function Mn.Close()
    if menu then menu:Hide() end
    if catcher then catcher:Hide() end
end

function Mn.IsOpen() return menu ~= nil and menu:IsShown() end

-- ------------------------------------------------------------------ status lines (tooltips)
function Mn.StatusLines(tt)
    local run = ns.Tracker.Current()
    local lang = ns.Lang()
    if run then
        local n = 0
        for _ in pairs(run.players) do n = n + 1 end
        tt:AddLine(ns.L("STATUS_RUN", lang):format(run.instance or "?", #run.pulls, run.bossKills or 0, run.wipes or 0, n,
            ns.Duration(ns.Now() - (run.started or ns.Now()))), 1, 1, 1, true)
    else
        tt:AddLine(ns.L("STATUS_NONE", lang), 0.8, 0.8, 0.8, true)
    end
    if not ns.Meter.Available() then tt:AddLine(ns.L("STATUS_METER", lang):format(ns.L("METER_OFF", lang)), 1, 0.5, 0.4, true) end
end
