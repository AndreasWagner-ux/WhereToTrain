-- WhereToTrain [Forever] - the spell list, the minimap button and the chat command.
-- License: GPL-3.0-or-later

local ADDON, ns = ...
local TX = ns.TX

local BG, BORDER, ACCENT = { 0.06, 0.07, 0.09, 0.97 }, { 0.22, 0.26, 0.32 }, { 0.50, 0.83, 1.00 }
local WHITE = "Interface\\Buttons\\WHITE8x8"
local W, H, ROW_H = 430, 600, 22
local TOP, BOTTOM = 124, 34 -- space above and below the rows
local ROWS = math.floor((H - TOP - BOTTOM) / ROW_H)

local M = {}
ns.List = M

local f, slider, rows
local lines, offset = {}, 0

local function FlatButton(parent, text, w, h)
    local b = CreateFrame("Button", nil, parent, "BackdropTemplate")
    b:SetSize(w, h or 24)
    b:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
    b:SetBackdropColor(0.12, 0.15, 0.19, 1)
    b:SetBackdropBorderColor(BORDER[1], BORDER[2], BORDER[3], 1)
    b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    b.text:SetPoint("CENTER")
    b.text:SetText(text)
    b:SetScript("OnEnter", function(self) self:SetBackdropBorderColor(ACCENT[1], ACCENT[2], ACCENT[3], 1) end)
    b:SetScript("OnLeave", function(self) self:SetBackdropBorderColor(BORDER[1], BORDER[2], BORDER[3], 1) end)
    return b
end
ns.FlatButton = FlatButton

local function Band(y, h)
    local t = f:CreateTexture(nil, "BACKGROUND", nil, 1)
    t:SetPoint("TOPLEFT", 1, y); t:SetPoint("TOPRIGHT", -1, y)
    t:SetHeight(h)
    t:SetColorTexture(0.10, 0.12, 0.15, 1)
    return t
end

------------------------------------------------------------
-- Lines
------------------------------------------------------------
local function BuildLines()
    wipe(lines)
    local level = ns.Level()
    for _, g in ipairs(ns.Groups()) do
        local block, now, open = {}, false, false
        for _, s in ipairs(g.spells) do
            local st, miss = ns.State(s)
            if st ~= "known" then open = true end
            if st == "now" then now = true end
            if not (ns.S().hideKnown and st == "known") then
                block[#block + 1] = { spell = s, state = st, miss = miss }
                if s.quest and st ~= "known" then
                    local step = ns.Step(s)
                    block[#block].step = step
                    block[#block + 1] = { quest = s, step = step }
                end
            end
        end
        if #block > 0 then
            local head = { level = g.level }
            if not open then
                head.note, head.c = TX("learned", "gelernt"), { 0.56, 0.6, 0.65 }
            elseif g.level > level then
                local n = g.level - level
                head.note = n == 1 and TX("1 more level", "noch 1 Stufe") or TX(n .. " more levels", "noch " .. n .. " Stufen")
                head.c = ACCENT
            elseif now then
                head.note, head.c = TX("available now", "jetzt lernbar"), { 0.37, 0.88, 0.42 }
            else
                head.note, head.c = TX("open", "offen"), { 1, 0.82, 0 }
            end
            lines[#lines + 1] = head
            for _, l in ipairs(block) do lines[#lines + 1] = l end
        end
    end
end

-- first line of your level, or the first open level below it
local function CurrentLine()
    local level, best = ns.Level(), 1
    for i, l in ipairs(lines) do
        if l.level then
            if l.level <= level and l.note ~= TX("learned", "gelernt") then return i end
            if l.level <= level then best = i end
            if l.level > level then return best > 1 and best or i end
        end
    end
    return best
end

------------------------------------------------------------
-- Rows
------------------------------------------------------------
local function MakeRow(i)
    local r = CreateFrame("Button", nil, f)
    r:SetHeight(ROW_H)
    r:SetPoint("TOPLEFT", 8, -TOP - (i - 1) * ROW_H)
    r:SetPoint("RIGHT", -20, 0)
    r.hl = r:CreateTexture(nil, "HIGHLIGHT")
    r.hl:SetAllPoints()
    r.hl:SetColorTexture(1, 1, 1, 0.06)
    r.box = r:CreateTexture(nil, "ARTWORK", nil, 1)
    r.box:SetSize(14, 14)
    r.box:SetPoint("LEFT", 4, 0)
    r.hole = r:CreateTexture(nil, "ARTWORK", nil, 2)
    r.hole:SetPoint("TOPLEFT", r.box, 1, -1); r.hole:SetPoint("BOTTOMRIGHT", r.box, -1, 1)
    r.hole:SetColorTexture(0.06, 0.07, 0.09, 1)
    r.check = r:CreateTexture(nil, "ARTWORK", nil, 3)
    r.check:SetSize(18, 18)
    r.check:SetPoint("CENTER", r.box)
    r.check:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
    r.icon = r:CreateTexture(nil, "ARTWORK")
    r.icon:SetSize(18, 18)
    r.icon:SetPoint("LEFT", 26, 0)
    r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    r.right = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    r.right:SetPoint("RIGHT", -4, 0)
    -- the exclamation mark of a quest giver: this spell comes from a quest
    r.bang = r:CreateTexture(nil, "ARTWORK", nil, 3)
    r.bang:SetSize(18, 18)
    local ok = pcall(r.bang.SetAtlas, r.bang, "SmallQuestBang", false)
    if not ok or not r.bang:GetAtlas() then r.bang:SetTexture("Interface\\GossipFrame\\AvailableQuestIcon") end
    r.left = r:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    r.left:SetJustifyH("LEFT")
    r.left:SetWordWrap(false)
    r:SetScript("OnClick", function(self)
        local l = self.line
        if not l then return end
        if l.quest then
            ns.Follow.Start(l.quest)
        elseif l.spell then
            ns.Toggle(l.spell)
        end
    end)
    r:SetScript("OnEnter", function(self)
        local l = self.line
        if not l or l.level then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        if l.quest then
            GameTooltip:AddLine(ns.SpellName(l.quest.id) or "?", 1, 1, 1)
            GameTooltip:AddLine(ns.StepText(l.quest), 1, 0.82, 0, true)
            GameTooltip:AddLine(TX("Click: direction arrow to the next step.", "Klick: Richtungspfeil zum nächsten Schritt."), 0.5, 0.75, 1, true)
        else
            GameTooltip:SetSpellByID(l.spell.id)
            if l.state == "blocked" or l.state == "talent" then
                local n = l.miss and ns.SpellName(l.miss)
                local what = l.state == "talent" and TX("needs the talent ", "braucht das Talent ") or TX("needs first: ", "braucht zuerst: ")
                GameTooltip:AddLine("Where to Train?: " .. (n and (what .. n) or TX("a requirement is missing", "eine Voraussetzung fehlt")), 1, 0.5, 0.25, true)
            end
        end
        GameTooltip:Show()
    end)
    r:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return r
end

local function Fill(r, l)
    r.line = l
    if not l then r:Hide() return end
    r:Show()
    local spell = l.spell
    -- a learned quest spell gets the same grey tick as every learned spell
    local box = spell ~= nil and (l.state == "known" or not spell.quest) and l.state ~= "talent"
    r.box:SetShown(box)
    r.hole:SetShown(box)
    r.check:SetShown(false)
    r.icon:SetShown(spell ~= nil)
    r.left:ClearAllPoints()
    r.left:SetPoint("RIGHT", r.right, "LEFT", -6, 0)
    -- open: where the tick of the other spells is; learned: grey, in front of "Quest done"
    local bang = spell ~= nil and spell.quest == true
    r.bang:SetShown(bang)
    if bang then
        local done = l.state == "known"
        r.bang:ClearAllPoints()
        if done then
            r.bang:SetPoint("RIGHT", r.right, "LEFT", -2, 0)
            r.left:SetPoint("RIGHT", r.right, "LEFT", -24, 0)
        else
            r.bang:SetPoint("CENTER", r, "LEFT", 11, 0)
        end
        r.bang:SetDesaturated(done)
        r.bang:SetAlpha(done and 0.6 or 1)
    end
    if l.level then
        r.left:SetPoint("LEFT", 4, 0)
        r.left:SetText(TX("Level ", "Stufe ") .. l.level)
        r.right:SetText(l.note)
        r.left:SetTextColor(unpack(l.c))
        r.right:SetTextColor(unpack(l.c))
        return
    end
    r.left:SetPoint("LEFT", 50, 0)
    if l.quest then
        local on = l.step and l.step.kind ~= "from"
        r.left:SetText(ns.StepText(l.quest))
        if on then r.left:SetTextColor(0.37, 0.88, 0.42) else r.left:SetTextColor(1, 0.82, 0) end
        r.right:SetText("")
        return
    end
    local known = l.state == "known"
    local rank = ns.SpellRank(spell.id)
    r.icon:SetTexture(ns.SpellIcon(spell.id))
    r.icon:SetDesaturated(known)
    r.left:SetText((ns.SpellName(spell.id) or "...") .. (rank and ("  |cff8f99a6" .. rank .. "|r") or ""))
    local c = known and 0.56 or (l.state == "blocked" or l.state == "talent") and 0.7 or 1
    r.left:SetTextColor(c, c, c)
    if known then
        r.right:SetText(spell.quest and TX("Quest done, learned", "Quest erledigt, gelernt") or "")
        r.right:SetTextColor(0.56, 0.6, 0.65)
    elseif spell.quest then
        local on = l.step and l.step.kind ~= "from"
        r.right:SetText(on and TX("Quest accepted", "Quest angenommen") or "Quest")
        if on then r.right:SetTextColor(0.37, 0.88, 0.42) else r.right:SetTextColor(1, 0.82, 0) end
    elseif l.state == "talent" then
        r.right:SetText(TX("talent", "Talent"))
        r.right:SetTextColor(0.7, 0.7, 0.7)
    else
        r.right:SetText(ns.Money(spell.cost))
        r.right:SetTextColor(c, c, c)
    end
    if box then
        local on = known or ns.Wanted(spell)
        r.check:SetShown(on)
        r.check:SetDesaturated(known)
        if known then r.box:SetColorTexture(0.36, 0.4, 0.45, 1) else r.box:SetColorTexture(ACCENT[1], ACCENT[2], ACCENT[3], on and 1 or 0.6) end
    end
end

local function Draw()
    local max = math.max(0, #lines - ROWS)
    offset = math.max(0, math.min(offset, max))
    slider.quiet = true
    slider:SetMinMaxValues(0, max)
    slider:SetValue(offset)
    slider.quiet = false
    slider:SetShown(max > 0)
    for i = 1, ROWS do Fill(rows[i], lines[i + offset]) end
end

local function UpdateTrainer()
    local t, d = ns.NearestTrainer()
    f.trainer = t
    if not t then
        f.tName:SetText(TX("No trainer known", "Kein Lehrer bekannt"))
        f.tZone:SetText("")
    else
        f.tName:SetText(t.name)
        local far = ns.DistText(d)
        f.tZone:SetText(ns.ZoneName(t.map) .. (far and (", " .. far) or ""))
    end
end

function M.Update()
    if not (f and f:IsShown()) then return end
    local cls, token = UnitClass("player")
    local c = RAID_CLASS_COLORS and RAID_CLASS_COLORS[token]
    f.who:SetText((c and c.WrapTextInColorCode and c:WrapTextInColorCode(UnitName("player")) or UnitName("player"))
        .. "  |cffa3adba" .. cls .. ", " .. TX("level ", "Stufe ") .. ns.Level() .. "|r")
    f.known.text:SetText(ns.S().hideKnown and TX("Show all spells", "Alle Zauber anzeigen") or TX("Hide learned spells", "Gelernte Zauber ausblenden"))
    local _, cost = ns.Sum()
    local text, pay = ns.Summary()
    f.sum:SetText(text)
    f.gold:SetShown(pay)
    local have = GetMoney() or 0
    f.gold:SetText(TX("You have ", "Du hast ") .. ns.Money(have))
    if have < cost then f.gold:SetTextColor(1, 0.62, 0.5) else f.gold:SetTextColor(0.64, 0.68, 0.73) end
    BuildLines()
    UpdateTrainer()
    Draw()
end

------------------------------------------------------------
-- Window
------------------------------------------------------------
local function Make()
    f = CreateFrame("Frame", "WhereToTrainList", UIParent, "BackdropTemplate")
    f:SetSize(W, H)
    local p = ns.S().listPos
    if p then f:SetPoint(p[1], UIParent, p[2], p[3], p[4]) else f:SetPoint("CENTER") end
    f:SetFrameStrata("HIGH")
    f:SetToplevel(true)
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:EnableMouseWheel(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local a, _, b, x, y = self:GetPoint()
        ns.S().listPos = { a, b, x, y }
    end)
    f:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
    f:SetBackdropColor(unpack(BG))
    f:SetBackdropBorderColor(BORDER[1], BORDER[2], BORDER[3], 1)
    f:Hide()
    tinsert(UISpecialFrames, "WhereToTrainList")

    Band(-1, 26)
    local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("TOPLEFT", 12, -8)
    title:SetTextColor(unpack(ACCENT))
    title:SetText("Where to Train?")
    local x = CreateFrame("Button", nil, f)
    x:SetSize(22, 22)
    x:SetPoint("TOPRIGHT", -3, -3)
    x.t = x:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    x.t:SetPoint("CENTER"); x.t:SetText("x")
    x:SetScript("OnEnter", function(self) self.t:SetTextColor(1, 0.4, 0.4) end)
    x:SetScript("OnLeave", function(self) self.t:SetTextColor(1, 1, 1) end)
    x:SetScript("OnClick", function() f:Hide() end)

    f.who = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    f.known = FlatButton(f, "", 180)
    f.known:SetPoint("TOPRIGHT", -12, -34)
    f.who:SetPoint("LEFT", f, "TOPLEFT", 12, -46)
    f.who:SetPoint("RIGHT", f.known, "LEFT", -6, 0)
    f.who:SetJustifyH("LEFT")
    f.who:SetWordWrap(false)
    f.known:SetScript("OnClick", function()
        ns.S().hideKnown = not ns.S().hideKnown -- saved for all characters
        M.Update()
        M.Jump()
    end)

    Band(-66, 50)
    local small = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    small:SetPoint("TOPLEFT", 12, -71)
    small:SetText(TX("Nearest trainer for your level", "Nächster Lehrer für deine Stufe"))
    f.tName = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    f.tName:SetPoint("TOPLEFT", 12, -84)
    f.tName:SetTextColor(1, 1, 1)
    f.tZone = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    f.tZone:SetPoint("TOPLEFT", 12, -99)
    f.tZone:SetTextColor(0.64, 0.68, 0.73)
    local go = FlatButton(f, TX("Direction arrow", "Richtungspfeil"), 140, 28)
    go:SetPoint("TOPRIGHT", -12, -77)
    go.text:SetTextColor(1, 0.82, 0)
    go:SetScript("OnClick", function()
        -- always, also with nothing to learn: you may just want to know where the trainer is
        UpdateTrainer()
        ns.Arrow.Set(f.trainer, true, ns.Sum() > 0)
    end)

    rows = {}
    for i = 1, ROWS do rows[i] = MakeRow(i) end
    slider = CreateFrame("Slider", nil, f)
    slider:SetOrientation("VERTICAL")
    slider:SetPoint("TOPRIGHT", -6, -TOP)
    slider:SetPoint("BOTTOMRIGHT", -6, BOTTOM + 4)
    slider:SetWidth(8)
    slider:SetValueStep(1)
    slider:SetObeyStepOnDrag(true)
    local track = slider:CreateTexture(nil, "BACKGROUND")
    track:SetAllPoints(); track:SetColorTexture(0, 0, 0, 0.5)
    slider:SetThumbTexture(WHITE)
    slider:GetThumbTexture():SetSize(8, 40)
    slider:GetThumbTexture():SetVertexColor(ACCENT[1], ACCENT[2], ACCENT[3], 0.8)
    slider:SetScript("OnValueChanged", function(self, v)
        if self.quiet then return end
        offset = math.floor(v + 0.5)
        Draw()
    end)
    f:SetScript("OnMouseWheel", function(_, d) offset = offset - d * 3; Draw() end)

    local foot = f:CreateTexture(nil, "BACKGROUND", nil, 1)
    foot:SetPoint("BOTTOMLEFT", 1, 1); foot:SetPoint("BOTTOMRIGHT", -1, 1)
    foot:SetHeight(28)
    foot:SetColorTexture(0.10, 0.12, 0.15, 1)
    f.sum = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    f.sum:SetPoint("BOTTOMLEFT", 12, 10)
    f.sum:SetTextColor(1, 1, 1)
    f.gold = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    f.gold:SetPoint("BOTTOMRIGHT", -12, 10)

    -- the distance follows you while the window is open
    local acc = 0
    f:SetScript("OnUpdate", function(_, el)
        acc = acc + el
        if acc < 1 then return end
        acc = 0
        UpdateTrainer()
    end)
end

function M.Jump()
    offset = CurrentLine() - 1
    Draw()
end

function M.Toggle()
    if not f then Make() end
    if f:IsShown() then f:Hide() return end
    f:Show()
    M.Update()
    M.Jump()
end

------------------------------------------------------------
-- Minimap button
------------------------------------------------------------
local mm
local function PlaceMM()
    local a = math.rad(ns.S().mmAngle or 225)
    local r = Minimap:GetWidth() / 2 + 10
    mm:ClearAllPoints()
    mm:SetPoint("CENTER", Minimap, "CENTER", math.cos(a) * r, math.sin(a) * r)
end
function ns.Minimap()
    if not mm then
        mm = CreateFrame("Button", "WhereToTrainMinimapButton", Minimap)
        mm:SetSize(31, 31)
        mm:SetFrameStrata("MEDIUM")
        mm:SetFrameLevel(8)
        mm:RegisterForClicks("LeftButtonUp")
        mm:RegisterForDrag("LeftButton")
        mm:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
        local icon = mm:CreateTexture(nil, "ARTWORK")
        icon:SetSize(19, 19)
        icon:SetPoint("TOPLEFT", 7, -6)
        icon:SetTexture("Interface\\Icons\\INV_Misc_Book_09")
        icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        local m = mm:CreateMaskTexture()
        m:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
        m:SetAllPoints(icon)
        icon:AddMaskTexture(m)
        local border = mm:CreateTexture(nil, "OVERLAY")
        border:SetSize(53, 53)
        border:SetPoint("TOPLEFT")
        border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
        mm:SetScript("OnClick", M.Toggle)
        mm:SetScript("OnDragStart", function(self)
            self:SetScript("OnUpdate", function()
                local mx, my = Minimap:GetCenter()
                local cx, cy = GetCursorPosition()
                local s = Minimap:GetEffectiveScale()
                ns.S().mmAngle = math.deg(math.atan2(cy / s - my, cx / s - mx))
                PlaceMM()
            end)
        end)
        mm:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
        mm:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_LEFT")
            GameTooltip:AddLine("Where to Train?", unpack(ACCENT))
            GameTooltip:AddLine((ns.Summary()), 1, 1, 1)
            GameTooltip:AddLine(TX("Click: spell list", "Klick: Zauberliste"), 0.7, 0.7, 0.7)
            GameTooltip:Show()
        end)
        mm:SetScript("OnLeave", function() GameTooltip:Hide() end)
    end
    PlaceMM()
    mm:SetShown(ns.S().minimap)
end

------------------------------------------------------------
-- /wtt
------------------------------------------------------------
SLASH_WHERETOTRAIN1 = "/wtt"
SLASH_WHERETOTRAIN2 = "/wheretotrain"
SlashCmdList.WHERETOTRAIN = function(msg)
    msg = (msg or ""):lower():match("^%s*(.-)%s*$")
    if msg == "m" or msg == "yd" then
        ns.S().units = msg
        M.Update()
    else
        M.Toggle()
    end
end
