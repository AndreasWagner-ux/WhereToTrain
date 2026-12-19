-- WhereToTrain [Forever] - your professions with their skill, in a bar below the zone name at the minimap.
-- It uses the frame of Blizzard's zone bar, so both look like one piece.
-- License: GPL-3.0-or-later

local ADDON, ns = ...
local TX = ns.TX

local K = {}
ns.Skills = K

local ATLAS = "ui-hud-minimap-header-button" -- the frame around the zone name
local CAP, PAD = 8, 6    -- corner of the frame, space inside left and right
local LEFT = 20          -- the magnifying glass left of the zone name
local ROOM = 4           -- air between the bar and the north arrow
local CLOSE = 10         -- so many points before the cap the number turns yellow
-- tried one after the other until everything fits: number beside the icon, then below it in
-- smaller and smaller letters; the maximum always stays (Andreas)
local LOOKS = { { icon = 13, font = 9, h = 22 }, { icon = 12, font = 8, h = 22 } }
for font = 9, 6, -0.5 do LOOKS[#LOOKS + 1] = { icon = 13, font = font, h = 31, below = true } end

local f, cells, zone = nil, {}, nil

-- Blizzard's frame in any size: corners stay as they are, the rest is stretched
local function Skin()
    local i = C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(ATLAS)
    local file = i and (i.file or i.filename)
    if not file then
        local t = f:CreateTexture(nil, "BACKGROUND")
        t:SetAllPoints()
        t:SetColorTexture(0.10, 0.06, 0.04, 0.9)
        return
    end
    local u, v = (i.rightTexCoord - i.leftTexCoord) / i.width, (i.bottomTexCoord - i.topTexCoord) / i.height
    local us = { i.leftTexCoord, i.leftTexCoord + CAP * u, i.rightTexCoord - CAP * u, i.rightTexCoord }
    local vs = { i.topTexCoord, i.topTexCoord + CAP * v, i.bottomTexCoord - CAP * v, i.bottomTexCoord }
    for x = 1, 3 do
        for y = 1, 3 do
            local t = f:CreateTexture(nil, "BACKGROUND")
            t:SetTexture(file)
            t:SetTexCoord(us[x], us[x + 1], vs[y], vs[y + 1])
            t:SetPoint("TOPLEFT", f, (y == 3 and "BOTTOM" or "TOP") .. (x == 3 and "RIGHT" or "LEFT"),
                x == 1 and 0 or x == 2 and CAP or -CAP, y == 1 and 0 or y == 2 and -CAP or CAP)
            t:SetPoint("BOTTOMRIGHT", f, (y == 1 and "TOP" or "BOTTOM") .. (x == 1 and "LEFT" or "RIGHT"),
                x == 1 and CAP or x == 2 and -CAP or 0, y == 1 and -CAP or y == 2 and CAP or 0)
        end
    end
end

local function Color(rank, max)
    if max > 0 and max < 300 then
        if rank >= max then return 1, 0.35, 0.3 end
        if max - rank <= CLOSE then return 1, 0.9, 0.1 end
    end
    return 1, 1, 1
end

local function Mine()
    local out = {}
    if not (GetProfessions and GetProfessionInfo) then return out end
    local t = { GetProfessions() }
    for i = 1, 8 do -- there may be gaps
        local ok, name, icon, rank, max, _, _, line = pcall(GetProfessionInfo, t[i])
        if t[i] and ok and name then out[#out + 1] = { name = name, icon = icon, rank = rank or 0, max = max or 0, line = line } end
    end
    return out
end
-- the same profession in the recipe list; its data is loaded when you first need it
local function Full(d)
    for _, p in ipairs(ns.Prof.Mine()) do
        if p.line == d.line or p.title == d.name then return p end
    end
end

local function Tooltip(b)
    local d, P = b.d, ns.Prof
    GameTooltip:SetOwner(b, "ANCHOR_BOTTOMLEFT")
    GameTooltip:AddDoubleLine(d.name, d.rank .. " / " .. d.max, 1, 0.82, 0, Color(d.rank, d.max))
    if d.max > 0 and d.max < 300 then
        if d.rank >= d.max then GameTooltip:AddLine(TX("Cap reached: learn the next rank.", "Limit erreicht: Lerne den nächsten Rang."), 1, 0.35, 0.3, true)
        elseif d.max - d.rank <= CLOSE then GameTooltip:AddLine(TX("Close to the cap: the next rank is due soon.", "Limit fast erreicht: Bald ist der nächste Rang fällig."), 1, 0.9, 0.1, true) end
    end
    local p = Full(d)
    if p then
        local now, nextE = {}, nil
        for _, e in ipairs(p.all) do
            local st = P.State(e)
            if st == "now" then now[#now + 1] = e
            elseif st == "later" and (not nextE or e.skill < nextE.skill) then nextE = e end
        end
        table.sort(now, function(x, y) if x.skill ~= y.skill then return x.skill > y.skill end return x.id < y.id end)
        if #now > 0 then GameTooltip:AddLine(TX("At the trainer now:", "Jetzt beim Lehrer:"), 0.37, 0.88, 0.42) end
        for i = 1, math.min(5, #now) do GameTooltip:AddDoubleLine("  " .. P.Name(now[i]), ns.Money(now[i].cost), 1, 1, 1, 0.7, 0.7, 0.7) end
        if #now > 5 then GameTooltip:AddLine("  " .. TX("and " .. #now - 5 .. " more", "und " .. #now - 5 .. " weitere"), 0.6, 0.6, 0.6) end
        if nextE then
            GameTooltip:AddLine(TX("Next:", "Als Nächstes:"), 1, 0.82, 0)
            GameTooltip:AddDoubleLine("  " .. P.Name(nextE), TX("at skill ", "ab Skill ") .. nextE.skill, 1, 1, 1, 0.7, 0.7, 0.7)
        end
    end
    GameTooltip:AddLine(TX("Click: recipes of this profession", "Klick: Rezepte dieses Berufs"), 0.5, 0.75, 1)
    if ns.S().skillsFree then GameTooltip:AddLine(TX("Shift + drag: move", "Umschalt + Ziehen: verschieben"), 0.5, 0.75, 1) end
    GameTooltip:Show()
end

-- free: the bar can be moved, with Shift or while the setup is open
local dragging
local function DragStart()
    if not ns.S().skillsFree or not (IsShiftKeyDown() or ns.SetupOpen()) then return end
    dragging = true
    GameTooltip:Hide()
    f:StartMoving()
end
local function DragStop()
    if not dragging then return end
    dragging = nil
    f:StopMovingOrSizing()
    local a, _, b, x, y = f:GetPoint()
    ns.S().skillsPos = { a, b, x, y }
end

local function Cell(i)
    local b = cells[i]
    if b then return b end
    b = CreateFrame("Button", nil, f)
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    b:RegisterForDrag("LeftButton")
    b:SetScript("OnDragStart", DragStart)
    b:SetScript("OnDragStop", DragStop)
    b:SetScript("OnClick", function(self)
        GameTooltip:Hide()
        local p = Full(self.d)
        if p then ns.List.ShowProf(p) end
    end)
    b:SetScript("OnEnter", Tooltip)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    cells[i] = b
    return b
end

-- with the header underneath the minimap (edit mode)?
local function Under()
    local _, zy = zone:GetCenter()
    local _, my = Minimap:GetCenter()
    return zy and my and zy * zone:GetEffectiveScale() < my * Minimap:GetEffectiveScale()
end

-- The map and the mail icon make room for a bar of this height, 0 = back to where Blizzard puts them.
-- The mail icon goes into the free corner below the left end of the bar; farther left the whole
-- minimap would shift, because its frame grows with its parts.
local moved, later = 0, false
local function MakeRoom(h)
    local c, m = zone and MinimapCluster.MinimapContainer, zone and MinimapCluster.IndicatorFrame
    if not c or (h == 0 and moved == 0) then return end
    if InCombatLockdown() and (c:IsProtected() or m and m:IsProtected()) then later = true return end
    local k, by = c:GetScale(), h > 0 and h - 22 + ROOM or 0
    moved = h
    if m then
        m:ClearAllPoints()
        if Under() then m:SetPoint("BOTTOMLEFT", zone, "TOPLEFT", h > 0 and -LEFT or 0, h)
        else m:SetPoint("TOPLEFT", zone, "BOTTOMLEFT", h > 0 and -LEFT or 0, -h) end
    end
    c:ClearAllPoints()
    -- the places of Blizzard's SetHeaderUnderneath
    if Under() then c:SetPoint("BOTTOM", MinimapCluster, "BOTTOM", 10 / k, (30 + by) / k)
    else c:SetPoint("TOP", MinimapCluster, "TOP", 10 / k, (-30 - by) / k) end
end

-- right below the zone bar; with the header underneath the minimap (edit mode) right above it
local function Place(h)
    local p = ns.S().skillsFree and ns.S().skillsPos
    if p then
        f:SetSize(152 + LEFT, h)
        if not dragging then f:ClearAllPoints(); f:SetPoint(p[1], UIParent, p[2], p[3], p[4]) end
        return 152 + LEFT
    end
    f:ClearAllPoints()
    if not zone then
        f:SetSize(152 + LEFT, h)
        f:SetPoint("TOP", Minimap, "BOTTOM", 0, -24)
        return 152 + LEFT
    end
    local k = zone:GetEffectiveScale() / UIParent:GetEffectiveScale()
    if k > 0 then f:SetScale(k) end
    local track = MinimapCluster.Tracking
    local x = track and track:IsShown() and -LEFT or 0
    local under = Under()
    f:SetSize(zone:GetWidth() - x, h)
    if under then f:SetPoint("BOTTOMLEFT", zone, "TOPLEFT", x, -1) else f:SetPoint("TOPLEFT", zone, "BOTTOMLEFT", x, 1) end
    return zone:GetWidth() - x
end

function K.Update()
    if not f then return end
    local mine = Mine()
    if ns.S().skills == false or #mine == 0 or (zone and not ns.S().skillsFree and not zone:IsVisible()) then
        f:Hide()
        MakeRoom(0)
        return
    end
    local n, inner, sum, look = #mine, Place(22) - 2 * PAD, 0, nil
    local font = GameFontHighlightSmall:GetFont()
    for _, l in ipairs(LOOKS) do
        look, sum = l, 0
        for i, d in ipairs(mine) do
            local b = Cell(i)
            b.text:SetFont(font, l.font, "")
            b.text:SetText(d.rank .. "/" .. d.max)
            local tw = math.ceil(b.text:GetStringWidth())
            b.w = l.below and math.max(l.icon, tw) or l.icon + 2 + tw
            sum = sum + b.w
        end
        if sum + (n - 1) * (l.below and 3 or 4) <= inner then break end
    end
    Place(look.h)
    MakeRoom(ns.S().skillsFree and 0 or look.h)
    local gap = math.max(0, (inner - sum) / n)
    local x = PAD + gap / 2
    for i, d in ipairs(mine) do
        local b = cells[i]
        b.d = d
        b:SetSize(b.w, look.h - 4)
        b:ClearAllPoints()
        b:SetPoint("LEFT", f, "LEFT", x, 0)
        x = x + b.w + gap
        b.icon:SetSize(look.icon, look.icon)
        b.icon:SetTexture(d.icon or "Interface\\Icons\\INV_Misc_Book_09")
        b.icon:ClearAllPoints(); b.text:ClearAllPoints()
        if look.below then
            b.icon:SetPoint("TOP", 0, -1)
            b.text:SetPoint("TOP", b.icon, "BOTTOM", 0, -1)
        else
            b.icon:SetPoint("LEFT")
            b.text:SetPoint("LEFT", b.icon, "RIGHT", 2, 0)
        end
        b.text:SetTextColor(Color(d.rank, d.max))
        b:Show()
    end
    for i = n + 1, #cells do cells[i]:Hide() end
    f:Show()
end

local waiting
local function Soon()
    if waiting then return end
    waiting = true
    C_Timer.After(0.1, function() waiting = nil; K.Update() end)
end

-- off the minimap: it starts where it is now; docked again: the old place is forgotten
function K.Free(on)
    local s = ns.S()
    s.skillsFree, s.skillsPos = on or nil, nil
    local x, y = nil, nil
    if f and on then x, y = f:GetCenter() end
    if x then
        local ux, uy = UIParent:GetCenter()
        local k = UIParent:GetEffectiveScale() / f:GetEffectiveScale()
        s.skillsPos = { "CENTER", "CENTER", x - ux * k, y - uy * k }
    end
    K.Update()
end

function K.Toggle()
    ns.S().skills = ns.S().skills == false
    K.Update()
    ns.Print(ns.S().skills and TX("Skill bar on.", "Skill-Leiste an.") or TX("Skill bar off.", "Skill-Leiste aus."))
end

local ev = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "SKILL_LINES_CHANGED", "UI_SCALE_CHANGED", "DISPLAY_SIZE_CHANGED", "EDIT_MODE_LAYOUTS_UPDATED", "PLAYER_REGEN_ENABLED" }) do
    pcall(ev.RegisterEvent, ev, e)
end
ev:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_REGEN_ENABLED" then
        if later then later = false; Soon() end
        return
    end
    if not f then
        zone = MinimapCluster and MinimapCluster.ZoneTextButton
        -- a child of UIParent: the minimap would grow with it, and button collectors would take it
        f = CreateFrame("Frame", "WhereToTrainSkills", UIParent)
        f:SetFrameStrata("MEDIUM")
        f:SetMovable(true)
        f:SetClampedToScreen(true)
        f:EnableMouse(true)
        f:RegisterForDrag("LeftButton")
        f:SetScript("OnDragStart", DragStart)
        f:SetScript("OnDragStop", DragStop)
        f:Hide()
        Skin()
        if zone then
            zone:HookScript("OnShow", Soon)
            zone:HookScript("OnHide", Soon)
            for _, fn in ipairs({ "SetHeaderUnderneath", "SetEditModeScale" }) do
                if MinimapCluster[fn] then hooksecurefunc(MinimapCluster, fn, Soon) end
            end
        end
    end
    Soon()
end)
