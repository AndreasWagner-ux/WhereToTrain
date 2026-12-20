-- WhereToTrain [Forever] - the setup window: same look and switches as the other addons.
-- License: GPL-3.0-or-later

local ADDON, ns = ...
local TX = ns.TX

local BG, BORDER, ACCENT = { 0.06, 0.07, 0.09, 0.97 }, { 0.22, 0.26, 0.32 }, { 0.50, 0.83, 1.00 }
local WHITE = "Interface\\Buttons\\WHITE8x8"
local ROUND = "Interface\\CHARACTERFRAME\\TempPortraitAlphaMask"
local W, PAD = 490, 16

local f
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
        GameTooltip:AddLine(title, 1, 1, 1)
        GameTooltip:AddLine(text, 0.8, 0.8, 0.8, true)
        GameTooltip:Show()
    end)
    w:HookScript("OnLeave", function() GameTooltip:Hide() end)
end

local function Heading(text, y)
    local t = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    t:SetPoint("TOPLEFT", PAD, y)
    t:SetTextColor(ACCENT[1], ACCENT[2], ACCENT[3])
    t:SetText(text)
    local line = f:CreateTexture(nil, "ARTWORK")
    line:SetPoint("TOPLEFT", PAD, y - 16); line:SetPoint("TOPRIGHT", -PAD, y - 16)
    line:SetHeight(1)
    line:SetColorTexture(BORDER[1], BORDER[2], BORDER[3], 1)
end

-- the toggle switch: a rounded track, grey when off, blue when on, with a white knob.
-- need: without it the switch is greyed out
local function Switch(label, x, y, get, set, tip, need)
    local b = CreateFrame("Button", nil, f)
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
    Tip(b, label, tip)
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
end

local function Info(label, y, text)
    local l = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    l:SetPoint("TOPLEFT", PAD, y)
    l:SetTextColor(0.64, 0.68, 0.73)
    l:SetText(label)
    local r = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    r:SetPoint("TOPLEFT", PAD + 130, y)
    r:SetPoint("RIGHT", f, "RIGHT", -PAD, 0)
    r:SetJustifyH("LEFT")
    updates[#updates + 1] = function() r:SetText(text()) end
end

local function Make()
    f = CreateFrame("Frame", "WhereToTrainSetup", UIParent, "BackdropTemplate")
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
    Heading(TX("General", "Allgemein"), y)
    y = y - 26
    Switch(TX("Minimap button", "Minimap-Button"), left, y, function() return S().minimap end,
        function(v) S().minimap = v; ns.Minimap() end,
        TX("The round button at the minimap. Without it: /wtt", "Der runde Button an der Minimap. Ohne ihn: /wtt"))
    Switch(TX("Hide learned", "Gelerntes ausblenden"), right, y, function() return S().hideKnown end,
        function(v) S().hideKnown = v; ns.List.Update() end,
        TX("The list leaves out spells and recipes you already know.", "Die Liste lässt Zauber und Rezepte weg, die du schon kannst."))
    y = y - 26
    Switch(TX("Sounds of the direction arrow", "Töne des Richtungspfeils"), left, y, function() return S().arrowSound ~= false end,
        function(v) S().arrowSound = v end,
        TX("A sound when the direction arrow starts and when you are there.", "Ein Ton, wenn der Richtungspfeil startet und wenn du da bist."))
    Switch(TX("Distance in metres, not yards", "Entfernung in Metern statt Yards"), right, y, function() return S().units == "m" end,
        function(v) S().units = v and "m" or "yd"; ns.List.Update() end,
        TX("The unit of all distances. Yards are the game's own unit.", "Die Einheit aller Entfernungen. Yards sind die Einheit des Spiels."))

    y = y - 38
    Heading(TX("Skill bar", "Skill-Leiste"), y)
    y = y - 26
    Switch(TX("Show the skill bar", "Skill-Leiste anzeigen"), left, y, function() return S().skills ~= false end,
        function(v) S().skills = v; ns.Skills.Update() end,
        TX("Your professions with their skill, below the zone name at the minimap. Without the bar the minimap goes back to its usual place.",
            "Deine Berufe mit ihrem Skill, unter dem Zonennamen an der Minimap. Ohne die Leiste geht die Minimap an ihren normalen Platz zurück."))
    Switch(TX("Move freely", "Frei verschieben"), right, y, function() return S().skillsFree end,
        function(v) ns.Skills.Free(v) end,
        TX("The bar leaves the minimap. Drag it while this window is open, later with Shift + drag. Switched off it docks at the minimap again.",
            "Die Leiste löst sich von der Minimap. Solange dieses Fenster offen ist, ziehst du sie einfach, später mit Umschalt + Ziehen. Ausgeschaltet dockt sie wieder an der Minimap an."),
        function() return S().skills ~= false end)

    y = y - 38
    Heading(TX("Database", "Datenbank"), y)
    y = y - 26
    local function I() return ns.DB.Info and ns.DB.Info() or {} end
    Info("NexusDB", y, function()
        local i = I()
        local a, b, c = (i.date or ""):match("(%d+)%-(%d+)%-(%d+)")
        return TX("version ", "Version ") .. (i.version or "?") .. (a and (TX(", data of ", ", Daten vom ") .. Day(a, b, c)) or "")
    end)
    Info(TX("Game version", "Spielversion"), y - 18, function() return I().game or "?" end)
    Info(TX("Your visits", "Deine Besuche"), y - 36, function()
        local i = I()
        if (i.trainers or 0) == 0 then return TX("none yet", "noch keine") end
        return (i.trainers == 1 and TX("1 trainer", "1 Lehrer") or TX(i.trainers .. " trainers", i.trainers .. " Lehrer"))
            .. (i.last and (TX(", last on ", ", zuletzt am ") .. Day(date("%Y", i.last), date("%m", i.last), date("%d", i.last))) or "")
    end)

    y = y - 66
    local reset = ns.FlatButton(f, TX("Reset windows", "Fenster zurücksetzen"), 150, 22)
    reset:SetPoint("TOPLEFT", PAD, y)
    reset:SetScript("OnClick", function()
        ns.List.Reset()
        ns.Skills.Free(false)
        Refresh()
    end)
    Tip(reset, TX("Reset windows", "Fenster zurücksetzen"), TX("The list goes back beside the minimap, the skill bar docks again.", "Die Liste geht zurück neben die Minimap, die Skill-Leiste dockt wieder an."))
    f:SetSize(W, -y + 22 + PAD)
    f:SetScript("OnShow", function(self)
        self:ClearAllPoints()
        self:SetPoint("CENTER")
        self:Raise()
        Refresh()
    end)
end

function ns.ToggleSetup()
    if not f then Make() end
    GameTooltip:Hide()
    f:SetShown(not f:IsShown())
end
function ns.SetupOpen() return f ~= nil and f:IsShown() end
