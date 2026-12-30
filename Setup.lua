-- WhereToTrain [Forever] - the setup window: same look and switches as the other addons.
-- License: GPL-3.0-or-later

local ADDON, ns = ...
local TX = ns.TX

local BG, BORDER, ACCENT = { 0.06, 0.07, 0.09, 0.97 }, { 0.22, 0.26, 0.32 }, { 0.50, 0.83, 1.00 }
local WHITE = "Interface\\Buttons\\WHITE8x8"
local ROUND = "Interface\\CHARACTERFRAME\\TempPortraitAlphaMask"
local W, PAD = 490, 16

local f
local host -- what is being filled: the window, or its lower part that moves with the professions
local updates = {}

local function Version()
    local get = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
    return get and get(ADDON, "Version") or ""
end
local function Day(y, m, d)
    if ns.DE then return d .. "." .. m .. "." .. y end
    return y .. "-" .. m .. "-" .. d
end

local function Refresh()
    for _, u in ipairs(updates) do u() end
end

local function Tip(w, title, text)
    w:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(type(title) == "function" and title() or title, 1, 1, 1)
        GameTooltip:AddLine(text, 0.8, 0.8, 0.8, true)
        GameTooltip:Show()
    end)
    w:HookScript("OnLeave", function() GameTooltip:Hide() end)
end

local function Heading(text, y)
    local t = host:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    t:SetPoint("TOPLEFT", PAD, y)
    t:SetTextColor(ACCENT[1], ACCENT[2], ACCENT[3])
    t:SetText(text)
    local line = host:CreateTexture(nil, "ARTWORK")
    line:SetPoint("TOPLEFT", PAD, y - 16); line:SetPoint("TOPRIGHT", -PAD, y - 16)
    line:SetHeight(1)
    line:SetColorTexture(BORDER[1], BORDER[2], BORDER[3], 1)
end

-- the toggle switch: a rounded track, grey when off, blue when on, with a white knob.
-- need: without it the switch is greyed out
local function Switch(label, x, y, get, set, tip, need)
    local b = CreateFrame("Button", nil, host)
    b:SetSize(W / 2 - PAD - 4, 22)
    b:SetPoint("TOPLEFT", x, y)
    local H, B = 14, 28
    local parts = {}
    for i, p in ipairs({ { 0, H, ROUND }, { H / 2, B - H, WHITE }, { B - H, H, ROUND } }) do
        local t = b:CreateTexture(nil, "ARTWORK")
        t:SetTexture(p[3])
        t:SetSize(p[2], H)
        t:SetPoint("LEFT", b, "LEFT", p[1], 0)
        parts[i] = t
    end
    local knob = b:CreateTexture(nil, "OVERLAY")
    knob:SetTexture(ROUND)
    knob:SetSize(H - 4, H - 4)
    b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    b.text:SetPoint("LEFT", b, "LEFT", B + 8, 0)
    b.text:SetPoint("RIGHT")
    b.text:SetJustifyH("LEFT")
    b.text:SetWordWrap(false)
    b.text:SetText(label)
    b:SetScript("OnClick", function()
        if need and not need() then return end
        set(not get())
        Refresh()
    end)
    Tip(b, function() return b.text:GetText() end, tip)
    updates[#updates + 1] = function()
        local on = get() and true or false
        for _, t in ipairs(parts) do
            if on then t:SetVertexColor(ACCENT[1] * 0.75, ACCENT[2] * 0.75, ACCENT[3] * 0.9) else t:SetVertexColor(0.30, 0.32, 0.36) end
        end
        knob:ClearAllPoints()
        knob:SetPoint("CENTER", b, "LEFT", on and B - H / 2 or H / 2, 0)
        local c = on and 1 or 0.65
        b.text:SetTextColor(c, c, c)
        b:SetAlpha((not need or need()) and 1 or 0.4)
    end
    return b
end

-- one switch for each of your professions; which ones these are can change, so the window
-- grows and shrinks with them
local function ProfSwitches(y, left, right, need)
    local head = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    head:SetPoint("TOPLEFT", PAD, y - 5)
    head:SetTextColor(0.64, 0.68, 0.73)
    head:SetText(TX("Blinks for these professions (this character only):"))
    local mine, made = {}, {}
    local function One(i)
        return Switch("", i % 2 == 1 and left or right, y - 22 - math.floor((i - 1) / 2) * 24,
            function() return mine[i] and ns.Prof.Blinks(mine[i]) end,
            function(v) if mine[i] then ns.Prof.SetBlinks(mine[i], v); ns.Blink() end end,
            TX("Off: the minimap button no longer blinks for recipes of this profession. They stay in the list."),
            need)
    end
    for i = 1, 6 do made[i] = One(i) end
    -- first of all, so the switches know their profession
    table.insert(updates, 1, function()
        mine = ns.Prof.Mine()
        for i, b in ipairs(made) do
            b:SetShown(mine[i] ~= nil)
            if mine[i] then b.text:SetText(mine[i].title) end
        end
        head:SetShown(#mine > 0)
        head:SetAlpha(need() and 1 or 0.4)
        local used = #mine > 0 and 24 + math.ceil(math.min(#mine, #made) / 2) * 24 or 0
        f.lower:SetPoint("TOPLEFT", 0, y - used)
        f:SetHeight(used - y + f.lower:GetHeight())
    end)
end

local function Info(label, y, text)
    local l = host:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    l:SetPoint("TOPLEFT", PAD, y)
    l:SetTextColor(0.64, 0.68, 0.73)
    l:SetText(label)
    local r = host:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    r:SetPoint("TOPLEFT", PAD + 130, y)
    r:SetPoint("RIGHT", f, "RIGHT", -PAD, 0)
    r:SetJustifyH("LEFT")
    updates[#updates + 1] = function() r:SetText(text()) end
end

-- 29 Dec 2026 (Andreas): the setup always lies on top and is modal: a dark sheet over the whole
-- screen takes every click beside it. In a fight the sheet goes away, so nothing is blocked.
local function MakeModal(w)
    local sheet = CreateFrame("Frame", nil, UIParent)
    sheet:SetAllPoints(UIParent)
    sheet:SetFrameStrata("FULLSCREEN")
    sheet:EnableMouse(true)
    sheet:EnableMouseWheel(true)
    sheet:SetScript("OnMouseWheel", function() end)
    local dark = sheet:CreateTexture(nil, "BACKGROUND")
    dark:SetAllPoints()
    dark:SetColorTexture(0, 0, 0, 0.35)
    sheet:Hide()
    local function Put()
        w:SetFrameStrata("FULLSCREEN")
        w:SetFrameLevel(50)
        w:SetToplevel(true)
        w:Raise()
        sheet:SetFrameLevel(math.max(1, w:GetFrameLevel() - 2))
        sheet:SetShown(not InCombatLockdown())
    end
    w:HookScript("OnShow", Put)
    w:HookScript("OnHide", function() sheet:Hide() end)
    local ev = CreateFrame("Frame")
    ev:RegisterEvent("PLAYER_REGEN_DISABLED")
    ev:RegisterEvent("PLAYER_REGEN_ENABLED")
    ev:SetScript("OnEvent", function(_, e)
        if e == "PLAYER_REGEN_DISABLED" then sheet:Hide() elseif w:IsShown() then Put() end
    end)
end
-- the skill bar can be dragged while the setup is open: then it has to lie above the sheet
local function BarOnTop(on)
    local bar = _G.WhereToTrainSkills
    if bar then bar:SetFrameStrata(on and ns.S().skillsFree and "FULLSCREEN_DIALOG" or "MEDIUM") end
end

local function Make()
    f = CreateFrame("Frame", "WhereToTrainSetup", UIParent, "BackdropTemplate")
    host = f
    f:SetFrameStrata("DIALOG")
    f:SetToplevel(true)
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    f:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
    f:SetBackdropColor(unpack(BG))
    f:SetBackdropBorderColor(BORDER[1], BORDER[2], BORDER[3], 1)
    f:Hide()
    tinsert(UISpecialFrames, "WhereToTrainSetup")
    local bar = f:CreateTexture(nil, "ARTWORK")
    bar:SetPoint("TOPLEFT", 1, -1); bar:SetPoint("TOPRIGHT", -1, -1)
    bar:SetHeight(26)
    bar:SetColorTexture(0.10, 0.12, 0.15, 1)
    local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("TOPLEFT", 12, -8)
    title:SetTextColor(unpack(ACCENT))
    title:SetText("Where to Train? " .. Version())
    local x = CreateFrame("Button", nil, f)
    x:SetSize(22, 22)
    x:SetPoint("TOPRIGHT", -3, -3)
    x.t = x:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    x.t:SetPoint("CENTER"); x.t:SetText("x")
    x:SetScript("OnEnter", function(self) self.t:SetTextColor(1, 0.4, 0.4) end)
    x:SetScript("OnLeave", function(self) self.t:SetTextColor(1, 1, 1) end)
    x:SetScript("OnClick", function() f:Hide() end)

    local S, left, right = ns.S, PAD, W / 2 + 4
    local y = -42
    Heading(TX("General"), y)
    y = y - 26
    Switch(TX("Minimap button"), left, y, function() return S().minimap end,
        function(v) S().minimap = v; ns.Minimap(); ns.Blink() end,
        TX("The round button at the minimap. Without it: /wtt"))
    Switch(TX("Hide learned"), right, y, function() return S().hideKnown end,
        function(v) S().hideKnown = v; ns.List.Update() end,
        TX("The list leaves out spells and recipes you already know."))
    y = y - 26
    Switch(TX("Sounds of the direction arrow"), left, y, function() return S().arrowSound ~= false end,
        function(v) S().arrowSound = v end,
        TX("A sound when the direction arrow starts and when you are there."))
    Switch(TX("Distance in metres, not yards"), right, y, function() return S().units == "m" end,
        function(v) S().units = v and "m" or "yd"; ns.List.Update() end,
        TX("The unit of all distances. Yards are the game's own unit."))
    y = y - 26
    Switch(TX("Weapon masters"), left, y, ns.Weapon.On,
        function(v)
            S().weapons = v
            if not v and ns.List.GetMode() == "arms" then ns.List.Mode(false) else ns.List.Update() end
        end,
        TX("An icon in the list: which weapons your class can still learn, and the way to the weapon master."))
    Switch(TX("Minimap button blinks"), right, y, function() return S().blink ~= false end,
        function(v) S().blink = v; ns.Blink() end,
        TX("The button at the minimap blinks as long as your class trainer has a spell for you that is ticked in the list. If MinimapButtonBag has put the button away, its icon blinks instead."),
        function() return S().minimap end)
    y = y - 26
    Switch(TX("Show the target on the map"), left, y, function() return S().mapPin ~= false end,
        function(v) S().mapPin = v; ns.Arrow.MapPin() end,
        TX("While the direction arrow is on, a round icon with a gold rim stands on the world map where it leads. It goes away with the arrow."))
    Switch(TX("Blinks for recipes too"), right, y, function() return S().blinkProf end,
        function(v) S().blinkProf = v or nil; ns.Blink() end,
        TX("Green when a trainer has a recipe for your professions that is ticked in the list, golden for spells. With both it is golden. All recipes are ticked until you untick them."),
        function() return S().minimap and S().blink ~= false end)
    f:SetWidth(W)
    f.lower = CreateFrame("Frame", nil, f)
    f.lower:SetSize(W, 1)
    ProfSwitches(y - 26, left, right,
        function() return S().minimap and S().blink ~= false and S().blinkProf and true or false end)

    -- everything below moves with the number of professions
    host = f.lower
    y = -12
    Heading(TX("Skill bar"), y)
    y = y - 26
    Switch(TX("Show the skill bar"), left, y, function() return S().skills ~= false end,
        function(v) S().skills = v; ns.Skills.Update() end,
        TX("Your professions with their skill, below the zone name at the minimap. Without the bar the minimap goes back to its usual place."))
    Switch(TX("Move freely"), right, y, function() return S().skillsFree end,
        function(v) ns.Skills.Free(v); BarOnTop(true) end,
        TX("The bar leaves the minimap. Drag it while this window is open, later with Shift + drag. Switched off it docks at the minimap again."),
        function() return S().skills ~= false end)

    y = y - 38
    Heading(TX("Database"), y)
    y = y - 26
    local function I() return ns.DB.Info and ns.DB.Info() or {} end
    Info("NexusDB", y, function()
        local i = I()
        local a, b, c = (i.date or ""):match("(%d+)%-(%d+)%-(%d+)")
        return TX("version ") .. (i.version or "?") .. (a and (TX(", data of ") .. Day(a, b, c)) or "")
    end)
    Info(TX("Game version"), y - 18, function() return I().game or "?" end)
    Info(TX("Your visits"), y - 36, function()
        local i = I()
        if (i.trainers or 0) == 0 then return TX("none yet") end
        return (i.trainers == 1 and TX("1 trainer") or TX("%s trainers"):format(i.trainers))
            .. (i.last and (TX(", last on ") .. Day(date("%Y", i.last), date("%m", i.last), date("%d", i.last))) or "")
    end)

    y = y - 66
    local reset = ns.FlatButton(host, TX("Reset windows"), 150, 22)
    reset:SetPoint("TOPLEFT", PAD, y)
    reset:SetScript("OnClick", function()
        ns.List.Reset()
        ns.Skills.Free(false)
        BarOnTop(true)
        Refresh()
    end)
    Tip(reset, TX("Reset windows"), TX("The list goes back beside the minimap, the skill bar docks again."))
    f.lower:SetHeight(-y + 22 + PAD)
    f:SetScript("OnShow", function(self)
        self:ClearAllPoints()
        self:SetPoint("CENTER")
        BarOnTop(true)
        Refresh()
    end)
    f:SetScript("OnHide", function() BarOnTop(false) end)
    MakeModal(f)
end

function ns.ToggleSetup()
    if not f then Make() end
    GameTooltip:Hide()
    f:SetShown(not f:IsShown())
end
function ns.SetupOpen() return f ~= nil and f:IsShown() end
