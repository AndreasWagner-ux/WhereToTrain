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
local prof = false -- false = the spells of your class, true = the recipes of your professions
local GREEN, GOLD, GREY = { 0.37, 0.88, 0.42 }, { 1, 0.82, 0 }, { 0.56, 0.6, 0.65 }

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
-- colour of the bar behind each profession
local BAR = {
    alchemy = { 0.20, 0.52, 0.30 }, blacksmithing = { 0.46, 0.46, 0.52 }, enchanting = { 0.50, 0.30, 0.66 },
    engineering = { 0.66, 0.46, 0.16 }, leatherworking = { 0.56, 0.36, 0.20 }, tailoring = { 0.28, 0.40, 0.70 },
    mining = { 0.62, 0.38, 0.24 }, herbalism = { 0.34, 0.56, 0.18 }, skinning = { 0.60, 0.46, 0.30 },
    cooking = { 0.70, 0.36, 0.14 }, firstaid = { 0.68, 0.22, 0.22 }, fishing = { 0.14, 0.50, 0.60 },
}
-- the recipes: profession, its trainer, then by skill like the spells by level
local function TrainerLine(l)
    local pl, d, n, of, rank = ns.Prof.Trainer(l.teacher)
    l.place, l.n, l.of, l.rank = pl, n, of, rank
    l.far = pl and ns.DistText(d) or ""
end
local function BuildProf()
    local P = ns.Prof
    local mine = P.Mine()
    if #mine == 0 then
        lines[1] = { text = TX("This character has not learned a profession yet.", "Dieser Charakter hat noch keinen Beruf gelernt.") }
        return
    end
    WhereToTrainCharDB.closed = WhereToTrainCharDB.closed or {}
    for _, p in ipairs(mine) do
        local head = { prof = p, now = 0, closed = WhereToTrainCharDB.closed[p.key] }
        if #lines > 0 then lines[#lines + 1] = { gap = true } end -- some air between two professions
        lines[#lines + 1] = head
        lines[#lines + 1] = { teacher = p }
        TrainerLine(lines[#lines])
        for _, g in ipairs(P.Groups(p)) do
            local block, now, open = {}, false, false
            for _, e in ipairs(g.list) do
                local st = P.State(e)
                if st ~= "known" then open = true end
                if st == "now" then now = true; head.now = head.now + 1 end
                if not (ns.S().hideKnown and st == "known") then block[#block + 1] = { recipe = e, state = st } end
            end
            if #block > 0 and not head.closed then
                local h = { level = g.skill, skill = true }
                if not open then
                    h.note, h.c = TX("learned", "gelernt"), GREY
                elseif g.skill > p.rank then
                    local n = g.skill - p.rank
                    h.note = n == 1 and TX("1 more skill point", "noch 1 Skillpunkt") or TX(n .. " more skill points", "noch " .. n .. " Skillpunkte")
                    h.c = ACCENT
                elseif now then
                    h.note, h.c = TX("available now", "jetzt lernbar"), GREEN
                else
                    h.note, h.c = TX("open", "offen"), GOLD
                end
                lines[#lines + 1] = h
                for _, l in ipairs(block) do lines[#lines + 1] = l end
            end
        end
    end
end

local function BuildLines()
    wipe(lines)
    if prof then BuildProf() return end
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
    if prof then return 1 end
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
function M.ProfTip(row, l)
    local P = ns.Prof
    GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
    if l.prof then
        GameTooltip:AddLine(l.prof.title, 1, 1, 1)
        GameTooltip:AddLine(l.closed and TX("Click: open", "Klick: aufklappen") or TX("Click: close", "Klick: zuklappen"), 0.5, 0.75, 1)
    elseif l.teacher then
        if not l.place then return end
        GameTooltip:AddLine(l.place.name, 1, 1, 1)
        GameTooltip:AddLine(ns.ZoneName(l.place.map) .. (l.far ~= "" and (", " .. l.far) or ""), 1, 0.82, 0)
        if l.rank then
            GameTooltip:AddLine(TX("Teaches the next rank: ", "Lehrt den nächsten Rang: ") .. P.Name(l.rank), 0.85, 0.85, 0.85, true)
        elseif l.of > 1 then
            GameTooltip:AddLine(TX("Teaches " .. l.n .. " of the " .. l.of .. " recipes you need next.", "Lehrt " .. l.n .. " von " .. l.of .. " Rezepten, die als Nächstes dran sind."), 0.85, 0.85, 0.85, true)
        end
        GameTooltip:AddLine(TX("Click: direction arrow to this trainer.", "Klick: Richtungspfeil zu diesem Lehrer."), 0.5, 0.75, 1, true)
    else
        local e = l.recipe
        local ok = e.item and not e.rank and pcall(GameTooltip.SetItemByID, GameTooltip, e.item)
        if e.rank then GameTooltip:AddLine(e.prof.title .. ": " .. P.Name(e), 1, 1, 1)
        elseif not ok then GameTooltip:SetSpellByID(e.id) end
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("Where to Train?", ACCENT[1], ACCENT[2], ACCENT[3])
        if e.skill > 1 then
            GameTooltip:AddDoubleLine(TX("Learn at skill", "Lernbar ab Skill"), (e.est and "~" or "") .. e.skill, 1, 0.82, 0, 1, 1, 1)
        end
        if (e.level or 0) > 1 then
            local low = e.level > ns.Level()
            GameTooltip:AddDoubleLine(TX("Character level", "Stufe des Charakters"), tostring(e.level), 1, 0.82, 0, 1, low and 0.4 or 1, low and 0.4 or 1)
        end
        local places = P.Places(e)
        for i = 1, math.min(3, #places) do
            local pl, d, sure = places[i][1], places[i][2], places[i][3]
            local far = ns.DistText(d)
            GameTooltip:AddDoubleLine(i == 1 and TX("Trainers", "Lehrer") or " ", pl.name .. ", " .. ns.ZoneName(pl.map) .. (far and (", " .. far) or "")
                .. (sure and "" or TX(" (not confirmed)", " (nicht bestätigt)")), 1, 0.82, 0, 1, 1, 1)
        end
        if #places == 0 then
            if l.state ~= "known" then GameTooltip:AddLine(P.Other(e), 0.7, 0.7, 0.7) end
        else
            if l.state ~= "known" then GameTooltip:AddLine(TX("Click: plan it or not.", "Klick: vormerken oder nicht."), 0.5, 0.75, 1) end
            GameTooltip:AddLine(TX("Right-click: direction arrow to the nearest trainer.", "Rechtsklick: Richtungspfeil zum nächsten Lehrer."), 0.5, 0.75, 1, true)
        end
    end
    GameTooltip:Show()
end

local function MakeRow(i)
    local r = CreateFrame("Button", nil, f)
    r:SetHeight(ROW_H)
    r:SetPoint("TOPLEFT", 8, -TOP - (i - 1) * ROW_H)
    r:SetPoint("RIGHT", -20, 0)
    -- profession: a bar, filled as far as your skill goes
    r.bar = r:CreateTexture(nil, "BACKGROUND", nil, 1)
    r.bar:SetPoint("TOPLEFT", 0, -1); r.bar:SetPoint("BOTTOMRIGHT", 0, 1)
    r.fill = r:CreateTexture(nil, "BACKGROUND", nil, 2)
    r.fill:SetPoint("TOPLEFT", r.bar); r.fill:SetPoint("BOTTOMLEFT", r.bar)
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
    r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    r:SetScript("OnClick", function(self, button)
        local l = self.line
        if not l then return end
        if l.prof then
            WhereToTrainCharDB.closed[l.prof.key] = not l.closed or nil
            M.Update()
            return
        elseif l.teacher then
            if l.place then ns.Arrow.Set(l.place, true, ns.Prof.Sum(l.teacher) > 0) end
            return
        elseif l.recipe then
            if button == "RightButton" then
                local t = ns.Prof.Places(l.recipe)[1]
                if t then ns.Arrow.Set(t[1], true, false) end
            else
                ns.Prof.Toggle(l.recipe)
            end
            return
        end
        if button == "RightButton" then return end
        if l.quest then
            ns.Follow.Start(l.quest)
        elseif l.spell then
            ns.Toggle(l.spell)
        end
    end)
    r:SetScript("OnEnter", function(self)
        local l = self.line
        if not l or l.level or l.text or l.gap then return end
        if l.prof or l.teacher or l.recipe then M.ProfTip(self, l) return end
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

-- rows of the recipe list
local function FillProf(r, l)
    local e = l.recipe
    local known = l.state == "known"
    local box = e ~= nil and l.state ~= "none"
    local on = box and (known or ns.Prof.Wanted(e))
    r.box:SetShown(box); r.hole:SetShown(box); r.bang:Hide()
    r.check:SetShown(on)
    r.check:SetDesaturated(known)
    r.icon:SetShown(e ~= nil or l.prof ~= nil)
    r.icon:SetDesaturated(known)
    r.hl:SetAlpha(l.gap and 0 or 1)
    r.left:ClearAllPoints()
    r.left:SetPoint("RIGHT", r.right, "LEFT", -6, 0)
    r.left:SetPoint("LEFT", (e or l.prof) and 50 or l.teacher and 26 or 4, 0)
    if l.gap then
        r.left:SetText(""); r.right:SetText("")
    elseif l.text then
        r.left:SetText(l.text); r.left:SetTextColor(1, 1, 1); r.right:SetText("")
    elseif l.prof then
        local p = l.prof
        r.icon:SetTexture(p.icon or "Interface\\Icons\\INV_Misc_Book_09")
        local c = BAR[p.key] or ACCENT
        local part = p.max > 0 and math.min(1, p.rank / p.max) or 0
        r.bar:SetColorTexture(c[1] * 0.35, c[2] * 0.35, c[3] * 0.35, 1)
        r.bar:Show()
        r.fill:SetColorTexture(c[1], c[2], c[3], 1)
        r.fill:SetWidth(math.max(1, (W - 28) * part))
        r.fill:SetShown(part > 0)
        r.left:SetText((l.closed and "+ " or "- ") .. p.title)
        r.left:SetTextColor(1, 1, 1)
        r.right:SetText((l.now > 0 and ("|cff8cff8c" .. l.now .. TX(" available", " lernbar") .. "|r     ") or "") .. p.rank .. " / " .. p.max)
        r.right:SetTextColor(1, 1, 1)
    elseif l.teacher then
        local pl = l.place
        r.left:SetText(pl and (TX("Trainer: ", "Lehrer: ") .. pl.name .. ", " .. ns.ZoneName(pl.map)) or TX("No trainer known", "Kein Lehrer bekannt"))
        r.left:SetTextColor(unpack(pl and GOLD or GREY))
        r.right:SetText(l.far or "")
        r.right:SetTextColor(0.64, 0.68, 0.73)
    else
        local c = known and 0.56 or (l.state == "none" or l.state == "level") and 0.7 or 1
        r.icon:SetTexture(ns.Prof.Icon(e))
        r.left:SetText(ns.Prof.Name(e))
        r.left:SetTextColor(c, c, c)
        r.right:SetTextColor(c, c, c)
        if known then r.right:SetText("")
        elseif l.state == "none" then r.right:SetText(ns.Prof.Other(e))
        elseif l.state == "level" then r.right:SetText(TX("from level ", "ab Stufe ") .. e.level)
        else r.right:SetText(e.cost > 0 and ns.Money(e.cost) or "") end
        if known then r.box:SetColorTexture(0.36, 0.4, 0.45, 1) else r.box:SetColorTexture(ACCENT[1], ACCENT[2], ACCENT[3], on and 1 or 0.6) end
    end
end

local function Fill(r, l)
    r.line = l
    if not l then r:Hide() return end
    r:Show()
    r.bar:Hide(); r.fill:Hide(); r.hl:SetAlpha(1)
    if l.prof or l.teacher or l.recipe or l.text or l.gap then FillProf(r, l) return end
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
        r.left:SetText((l.skill and "Skill " or TX("Level ", "Stufe ")) .. l.level)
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
    local t, d
    if prof then t, d = ns.Prof.NearestTrainer() else t, d = ns.NearestTrainer() end
    f.trainer = t
    if not t then
        f.tName:SetText(TX("No trainer known", "Kein Lehrer bekannt"))
        f.tZone:SetText("")
    else
        f.tName:SetText(t.name .. (prof and ("  |cffffd100" .. t.prof.title .. "|r") or ""))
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
    f.mode.text:SetText(prof and TX("Class spells", "Klassenzauber") or TX("Profession recipes", "Berufsrezepte"))
    f.small:SetText(prof and TX("Nearest trainer for your professions", "Nächster Lehrer für deine Berufe") or TX("Nearest trainer for your level", "Nächster Lehrer für deine Stufe"))
    f.known.text:SetText(prof and (ns.S().hideKnown and TX("Show all recipes", "Alle Rezepte anzeigen") or TX("Hide learned recipes", "Gelernte Rezepte ausblenden"))
        or ns.S().hideKnown and TX("Show all spells", "Alle Zauber anzeigen") or TX("Hide learned spells", "Gelernte Zauber ausblenden"))
    local from = prof and ns.Prof or ns
    local _, cost = from.Sum()
    local text, pay = from.Summary()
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
-- where the window opens until you move it: beside the minimap, near the skill bar (Andreas)
local function Home()
    f:ClearAllPoints()
    local p = ns.S().listPos
    if p then f:SetPoint(p[1], UIParent, p[2], p[3], p[4]) return end
    local zone = MinimapCluster and MinimapCluster.ZoneTextButton
    local x = zone and zone:IsVisible() and zone:GetCenter()
    if not x then f:SetPoint("CENTER")
    elseif x * zone:GetEffectiveScale() > UIParent:GetWidth() * UIParent:GetEffectiveScale() / 2 then f:SetPoint("TOPRIGHT", zone, "TOPLEFT", -41, -59)
    else f:SetPoint("TOPLEFT", zone, "TOPRIGHT", 41, -59) end
end
function M.Reset()
    ns.S().listPos = nil
    if f then Home() end
end

local function Make()
    f = CreateFrame("Frame", "WhereToTrainList", UIParent, "BackdropTemplate")
    f:SetSize(W, H)
    Home()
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
    f.mode = FlatButton(f, "", 130, 20)
    f.mode:SetPoint("TOPRIGHT", -54, -4)
    f.mode.text:SetTextColor(1, 0.82, 0)
    f.mode:SetScript("OnClick", function() M.Mode(not prof) end)
    f.mode:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        if prof then
            GameTooltip:AddLine(TX("Back to the spells of your class.", "Zurück zu den Zaubern deiner Klasse."), 1, 1, 1)
        else
            GameTooltip:AddLine(TX("What your professions can learn from a trainer.", "Was deine Berufe beim Lehrer lernen können."), 1, 1, 1)
        end
        GameTooltip:AddLine(TX("Recipe data: ForeverDB.net (https://foreverdb.net)", "Rezeptdaten: ForeverDB.net (https://foreverdb.net)"), 0.6, 0.6, 0.6)
        GameTooltip:Show()
    end)
    f.mode:HookScript("OnLeave", function() GameTooltip:Hide() end)
    local x = CreateFrame("Button", nil, f)
    x:SetSize(22, 22)
    x:SetPoint("TOPRIGHT", -3, -3)
    x.t = x:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    x.t:SetPoint("CENTER"); x.t:SetText("x")
    x:SetScript("OnEnter", function(self) self.t:SetTextColor(1, 0.4, 0.4) end)
    x:SetScript("OnLeave", function(self) self.t:SetTextColor(1, 1, 1) end)
    x:SetScript("OnClick", function() f:Hide() end)

    local gear = CreateFrame("Button", nil, f)
    gear:SetSize(18, 18)
    gear:SetPoint("RIGHT", x, "LEFT", -4, 0)
    gear:SetNormalTexture("Interface\\Buttons\\UI-OptionsButton")
    gear:SetHighlightTexture("Interface\\Buttons\\UI-OptionsButton", "ADD")
    gear:SetScript("OnClick", function() ns.ToggleSetup() end)
    gear:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:AddLine("Setup", 1, 1, 1)
        GameTooltip:AddLine(TX("Also /wtt setup", "Auch /wtt setup"), 0.7, 0.7, 0.7)
        GameTooltip:Show()
    end)
    gear:SetScript("OnLeave", function() GameTooltip:Hide() end)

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
    f.small = small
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
        if prof then
            if f.trainer then ns.Arrow.Set(f.trainer, true, ns.Prof.Sum(f.trainer.prof) > 0) end
        else
            ns.Arrow.Set(f.trainer, true, ns.Sum() > 0)
        end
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
        if prof then
            for _, l in ipairs(lines) do if l.teacher then TrainerLine(l) end end
            Draw()
        end
    end)
end

function M.Jump()
    offset = CurrentLine() - 1
    Draw()
end

-- recipes of your professions or spells of your class
function M.Mode(on)
    prof = on
    GameTooltip:Hide()
    M.Update()
    M.Jump()
end

function M.Toggle()
    if not f then Make() end
    if f:IsShown() then f:Hide() return end
    f:Show()
    M.Update()
    M.Jump()
end

-- the recipes, scrolled to one profession (click in the skill bar at the minimap)
function M.ShowProf(p)
    if not f then Make() end
    f:Show()
    prof = true
    if WhereToTrainCharDB.closed then WhereToTrainCharDB.closed[p.key] = nil end
    M.Update()
    offset = 0
    for i, l in ipairs(lines) do if l.prof == p then offset = i - 1 end end
    Draw()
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
        mm:RegisterForClicks("LeftButtonUp", "RightButtonUp")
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
        mm:SetScript("OnClick", function(_, button) if button == "RightButton" then ns.ToggleSetup() else M.Toggle() end end)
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
            GameTooltip:AddLine(TX("Right-click: setup", "Rechtsklick: Setup"), 0.7, 0.7, 0.7)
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
    elseif msg == "berufe" or msg == "prof" then
        if not (f and f:IsShown()) then M.Toggle() end
        M.Mode(true)
    elseif msg == "skill" or msg == "skills" then
        ns.Skills.Toggle()
    elseif msg == "setup" or msg == "config" then
        ns.ToggleSetup()
    else
        M.Toggle()
    end
end
