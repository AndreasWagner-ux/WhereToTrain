-- WhereToTrain [Forever] - the logic: what is known, what can be learned, who teaches it and where.
-- License: GPL-3.0-or-later

local ADDON, ns = ...

local DE = GetLocale() == "deDE" -- the client language, for names from the game data
ns.DE = DE
local TX = ns.TX

-- the data and the shared memory of trainer visits come from NexusDB
local DB = NexusDB_AW_API
ns.DB = DB

local CLASS = select(2, UnitClass("player"))
local RACE = select(3, UnitRace("player"))
local BANK = (Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player) or 0

------------------------------------------------------------
-- Saved data
------------------------------------------------------------
-- WhereToTrainDB: base (trainers, spells, recipes, profTrainers: visits from before NexusDB, only read once)
-- WhereToTrainCharDB: settings, pick = your own ticks (true / false), everything else is ticked by default
-- 1 Jan 2027 (Andreas: he switched something off for one character, and it was back later): every character has its own
-- settings. WhereToTrainDB.base = what was set for all before, a new character starts with it.
local function Copy(t)
    if type(t) ~= "table" then return t end
    local n = {}
    for k, v in pairs(t) do n[k] = Copy(v) end
    return n
end
local function InitDB()
    WhereToTrainDB = WhereToTrainDB or {}
    local d = WhereToTrainDB
    WhereToTrainCharDB = WhereToTrainCharDB or {}
    d.base = d.base or d.settings or {}
    WhereToTrainCharDB.settings = WhereToTrainCharDB.settings or Copy(d.base)
    d.settings = WhereToTrainCharDB.settings -- everybody reads it here, Squared Away too
    local s = d.settings
    if s.units == nil then s.units = DE and "m" or "yd" end
    if s.minimap == nil then s.minimap = true end
    WhereToTrainCharDB.pick = WhereToTrainCharDB.pick or {}
end
-- visits kept before there was NexusDB move over once
local function TakeOver()
    local d, visits = WhereToTrainDB, {}
    for npc, t in pairs(d.trainers or {}) do
        visits[#visits + 1] = { npc = npc, name = t.name, side = t.side, map = t.map, x = t.x, y = t.y, time = t.time, class = t.class, top = t.top }
    end
    for npc, t in pairs(d.profTrainers or {}) do
        visits[#visits + 1] = { npc = npc, name = t.name, side = t.side, map = t.map, x = t.x, y = t.y, time = t.time, teach = t.teach, shown = t.shown }
    end
    visits[#visits + 1] = { spells = d.spells or {} }
    visits[#visits + 1] = { spells = d.recipes or {} }
    DB.TakeOver(ADDON, visits)
end
function ns.S() return WhereToTrainDB.settings end
local function Pick() return WhereToTrainCharDB.pick end

function ns.Print(text) print("|cff80d4ffWhere to Train?|r " .. text) end

function ns.Level()
    return ns.newLevel or UnitLevel("player") or 1
end

------------------------------------------------------------
-- The spells of this character
------------------------------------------------------------
local byId, needs = {}, {} -- id -> entry; id -> entries that need it
local list = {}

local function Build()
    wipe(byId); wipe(needs); wipe(list)
    local fac = UnitFactionGroup("player")
    for _, e in ipairs(DB.ClassSpells(CLASS)) do
        -- pet and portal trainers come with the settings window
        if (not e.race or e.race == RACE) and (not e.faction or e.faction == fac) and not e.pet and not e.portal then
            list[#list + 1] = e
            byId[e.id] = e
        end
    end
    for _, e in ipairs(DB.QuestSpells(CLASS)) do
        for _, r in ipairs(e.races) do
            if r == RACE and not byId[e.id] then
                local s = { id = e.id, level = e.level, cost = 0, quest = true, q = e.quests, areas = e.areas }
                list[#list + 1] = s
                byId[s.id] = s
            end
        end
    end
    for _, s in ipairs(list) do
        for _, id in ipairs(s.req or {}) do
            needs[id] = needs[id] or {}
            table.insert(needs[id], s)
        end
    end
end

function ns.AllSpells() return list end

function ns.SpellName(id)
    local n = C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(id)
    return n and n ~= "" and n or nil
end
function ns.SpellRank(id)
    local r = C_Spell and C_Spell.GetSpellSubtext and C_Spell.GetSpellSubtext(id)
    return r and r ~= "" and r or nil
end
function ns.SpellIcon(id)
    return (C_Spell and C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(id)) or "Interface\\Icons\\INV_Misc_QuestionMark"
end

------------------------------------------------------------
-- Known?
------------------------------------------------------------
local replaced -- id -> { group, position }
local knownCache = {}

local function Direct(id)
    local B = C_SpellBook
    if B then
        if B.IsSpellKnown and B.IsSpellKnown(id, BANK) then return true end
        if B.IsSpellInSpellBook and B.IsSpellInSpellBook(id, BANK, false) then return true end
        return false
    end
    return IsSpellKnown and IsSpellKnown(id) or false
end

function ns.Known(id)
    local v = knownCache[id]
    if v ~= nil then return v end
    knownCache[id] = false -- against loops
    v = Direct(id)
    if not v then
        if not replaced then
            replaced = {}
            for _, g in ipairs(DB.ReplacedSpells(CLASS)) do
                for i, sid in ipairs(g) do replaced[sid] = { g, i } end
            end
        end
        local r = replaced[id]
        if r then
            for i = r[2] + 1, #r[1] do
                if Direct(r[1][i]) then v = true break end
            end
        end
    end
    -- a known higher rank means this one was learned
    if not v then
        local name = ns.SpellName(id)
        for _, s in ipairs(needs[id] or {}) do
            if name and ns.SpellName(s.id) == name and ns.Known(s.id) then v = true break end
        end
    end
    knownCache[id] = v and true or false
    return knownCache[id]
end

local function SkillRank(line)
    local f = C_SkillInfo and C_SkillInfo.GetSkillLineInfoByID
    local ok, i = pcall(f or function() end, line)
    return ok and i and i.rank or 0
end

-- "known", "now", "later" (level too low), "talent", "blocked" (a needed spell is missing); second value: what is missing
function ns.State(s)
    if ns.Known(s.id) then return "known" end
    if s.talent and not ns.Known(s.talent) then return "talent", s.talent end
    if s.level > ns.Level() then return "later" end
    if s.quest then return "quest" end
    for _, id in ipairs(s.req or {}) do
        if not ns.Known(id) then
            local n = byId[id]
            -- a lower rank that the trainer teaches now is bought on the same visit
            if not n or ns.State(n) ~= "now" then return "blocked", id end
        end
    end
    for _, k in ipairs(s.skills or {}) do
        if SkillRank(k[1]) < k[2] then return "blocked" end
    end
    return "now"
end

------------------------------------------------------------
-- Ticks: new spells are ticked; a spell you do not want stays off, its higher ranks too
------------------------------------------------------------
function ns.Wanted(s)
    if s.quest then return false end
    local p = Pick()[s.id]
    if p ~= nil then return p end
    for _, id in ipairs(s.req or {}) do
        local n = byId[id]
        if n and not n.quest and not ns.Known(id) and not ns.Wanted(n) then return false end
        -- known rank, but you switched this spell off before
        if Pick()[id] == false then return false end
    end
    return true
end

local function TickNeeded(s)
    for _, id in ipairs(s.req or {}) do
        local n = byId[id]
        if n and not n.quest and not ns.Known(id) then
            if not ns.Wanted(n) then Pick()[id] = true end
            TickNeeded(n)
        end
    end
end
local function ForgetHigher(id)
    for _, s in ipairs(needs[id] or {}) do
        if Pick()[s.id] then Pick()[s.id] = nil end
        ForgetHigher(s.id)
    end
end

function ns.Toggle(s)
    if s.quest or ns.Known(s.id) then return end
    if ns.Wanted(s) then
        Pick()[s.id] = false
        ForgetHigher(s.id)
    else
        Pick()[s.id] = true
        TickNeeded(s)
    end
    ns.Refresh()
end

-- the spells by level: { { level = 8, spells = { ... } }, ... }
function ns.Groups()
    local by, levels = {}, {}
    for _, s in ipairs(list) do
        if not by[s.level] then by[s.level] = {}; levels[#levels + 1] = s.level end
        table.insert(by[s.level], s)
    end
    table.sort(levels)
    local out = {}
    for _, lv in ipairs(levels) do
        table.sort(by[lv], function(a, b)
            if (a.quest or false) ~= (b.quest or false) then return not a.quest end
            local na, nb = ns.SpellName(a.id) or "", ns.SpellName(b.id) or ""
            if na ~= nb then return na < nb end
            return a.id < b.id
        end)
        out[#out + 1] = { level = lv, spells = by[lv] }
    end
    return out
end

-- ticked and learnable now: number, copper, highest level among them
function ns.Sum()
    local n, cost, top = 0, 0, 0
    for _, s in ipairs(list) do
        if ns.State(s) == "now" and ns.Wanted(s) then
            n, cost = n + 1, cost + s.cost
            if s.level > top then top = s.level end
        end
    end
    return n, cost, top
end

-- one line that says what is to do now; second value: is there something to pay?
function ns.Summary()
    local n, cost = ns.Sum()
    if n > 0 then
        return n .. " " .. (n == 1 and TX("spell") or TX("spells")) .. TX(" planned, ") .. ns.Money(cost), true
    end
    local open, nextLevel = 0, nil
    for _, s in ipairs(list) do
        local st = ns.State(s)
        if st == "now" then open = open + 1 end
        if st == "later" and not s.quest and (not nextLevel or s.level < nextLevel) then nextLevel = s.level end
    end
    if open > 0 then
        return TX("No spell planned, %s available"):format(open), true
    end
    return TX("Nothing new to learn.")
        .. (nextLevel and (TX(" Next spells at level ") .. nextLevel) or ""), false
end

function ns.Money(c)
    c = math.floor((c or 0) + 0.5)
    local g, s, k = math.floor(c / 10000), math.floor(c / 100) % 100, c % 100
    local t = {}
    if g > 0 then t[#t + 1] = g .. " " .. TX("gold") end
    if s > 0 then t[#t + 1] = s .. " " .. TX("silver") end
    if k > 0 or #t == 0 then t[#t + 1] = k .. " " .. TX("copper") end
    return table.concat(t, " ")
end

------------------------------------------------------------
-- Places and distances
------------------------------------------------------------
local worldCache = {}
function ns.World(map, x, y)
    if not (map and x and y and C_Map and C_Map.GetWorldPosFromMapPos and CreateVector2D) then return end
    local ok, cont, pos = pcall(C_Map.GetWorldPosFromMapPos, map, CreateVector2D(x / 100, y / 100))
    if not ok or not cont or not pos then return end
    local wx, wy = pos.x, pos.y
    if pos.GetXY then wx, wy = pos:GetXY() end
    if type(wx) ~= "number" then return end
    return cont, wx, wy
end

function ns.PlayerPos()
    if not (C_Map and C_Map.GetBestMapForUnit) then return end
    local ok, map = pcall(C_Map.GetBestMapForUnit, "player")
    if not ok or type(map) ~= "number" then return end
    local ok2, pos = pcall(C_Map.GetPlayerMapPosition, map, "player")
    if not ok2 or not pos or not pos.GetXY then return map end
    local x, y = pos:GetXY()
    if type(x) ~= "number" then return map end
    return map, x * 100, y * 100
end
function ns.PlayerWorld()
    local map, x, y = ns.PlayerPos()
    if x then return ns.World(map, x, y) end
end

-- yards; 1e6 = other continent, 1e7 = unknown
function ns.Dist(p, pc, px, py)
    if not pc then return 1e7 end
    local key = p.map .. ":" .. p.x .. ":" .. p.y
    local w = worldCache[key]
    if not w then
        w = { ns.World(p.map, p.x, p.y) }
        if w[1] then worldCache[key] = w end
    end
    if not w[1] then return 1e7 end
    if w[1] ~= pc then return 1e6 end
    return math.sqrt((w[2] - px) ^ 2 + (w[3] - py) ^ 2)
end

function ns.DistText(d)
    if not d or d >= 1e7 then return nil end
    if d >= 1e6 then return TX("other continent") end
    if ns.S().units == "m" then
        local m = d * 0.9144
        if m >= 1000 then
            local t = string.format("%.1f km", m / 1000)
            return DE and (t:gsub("%.", ",")) or t
        end
        return math.floor(m + 0.5) .. " m"
    end
    return math.floor(d + 0.5) .. " yd"
end

function ns.ZoneName(map)
    local ok, info = pcall(C_Map.GetMapInfo, map)
    return ok and info and info.name or "?"
end

function ns.Nearest(points)
    local pc, px, py = ns.PlayerWorld()
    local best, bestD
    for _, p in ipairs(points) do
        local d = ns.Dist(p, pc, px, py)
        if not bestD or d < bestD then best, bestD = p, d end
    end
    return best, bestD
end

-- the nearest class trainer of your side who teaches spells of your level
function ns.NearestTrainer()
    local _, _, need = ns.Sum()
    if need == 0 then need = ns.Level() end
    local pts = {}
    for _, t in ipairs(DB.ClassTrainers(CLASS)) do
        if not t.top or need <= t.top then pts[#pts + 1] = t end
    end
    return ns.Nearest(pts)
end

------------------------------------------------------------
-- A visit at a class trainer keeps the database right: place, spells, levels, prices
------------------------------------------------------------
local function TrainerNpc()
    local guid = UnitGUID("npc")
    -- in dungeons the game locks this, using it would be an error
    if issecretvalue and issecretvalue(guid) then return nil end
    return guid and tonumber(guid:match("^%a+%-%d+%-%d+%-%d+%-%d+%-(%d+)%-"))
end

-- everything the trainer offers: { name, kind, id, isItem, level, cost, skill }
local function ReadTrainer()
    -- the window hides what you cannot learn yet: show everything for a moment, then put it back
    local off = {}
    if GetTrainerServiceTypeFilter and SetTrainerServiceTypeFilter then
        for _, kind in ipairs({ "available", "unavailable", "used" }) do
            local ok, on = pcall(GetTrainerServiceTypeFilter, kind)
            if ok and not on then
                off[#off + 1] = kind
                pcall(SetTrainerServiceTypeFilter, kind, true)
            end
        end
    end
    local out = {}
    for i = 1, GetNumTrainerServices() or 0 do
        local name, kind, third = GetTrainerServiceInfo(i)
        -- some clients say the rank first and the kind after it
        if third == "available" or third == "unavailable" or third == "used" or third == "header" then kind = third end
        local ok, data = pcall(C_TooltipInfo.GetTrainerService, i)
        if name and kind ~= "header" then
            data = ok and data or {}
            local _, level = pcall(GetTrainerServiceLevelReq, i)
            local _, cost = pcall(GetTrainerServiceCost, i)
            local _, _, skill = pcall(GetTrainerServiceSkillReq or function() end, i)
            out[#out + 1] = { name = name, kind = kind, id = data.id, level = tonumber(level), cost = tonumber(cost), skill = tonumber(skill),
                isItem = data.type ~= nil and Enum and Enum.TooltipDataType and data.type == Enum.TooltipDataType.Item }
        end
    end
    for _, kind in ipairs(off) do pcall(SetTrainerServiceTypeFilter, kind, false) end
    return out
end

local function Record()
    if not (GetNumTrainerServices and GetTrainerServiceInfo and C_TooltipInfo and C_TooltipInfo.GetTrainerService) then return end
    local npc = TrainerNpc()
    if not npc then return end
    local offers = ReadTrainer()
    if IsTradeskillTrainer and IsTradeskillTrainer() then ns.Prof.Record(npc, offers) return end
    local mine, top, teach, spells = 0, 0, {}, {}
    -- from Honored on the trainer gives a discount: then the price is not the base price
    local full = (UnitReaction("npc", "player") or 4) < 6
    for _, o in ipairs(offers) do
        if o.id then
            if byId[o.id] then
                mine = mine + 1
                teach[o.id] = true
                spells[o.id] = { level = o.level and o.level > 0 and o.level or nil, cost = full and o.cost and o.cost > 0 and o.cost or nil }
            end
            if o.level and o.level > top then top = o.level end
        end
    end
    if mine == 0 then ns.Prof.Record(npc, offers) return end -- a profession, another class, a weapon master ...
    local v = ns.Visit(npc)
    v.class, v.top, v.teach, v.spells = CLASS, top, teach, spells
    DB.SeeTrainer(v)
end

-- who and where, for the shared memory of NexusDB
function ns.Visit(npc)
    local map, x, y = ns.PlayerPos()
    return {
        npc = npc, name = UnitName("npc"), side = UnitFactionGroup("player") == "Horde" and "H" or "A", time = time(),
        map = x and map or nil, x = x and math.floor(x * 10 + 0.5) / 10, y = y and math.floor(y * 10 + 0.5) / 10,
    }
end

------------------------------------------------------------
-- Events
------------------------------------------------------------
local queued
function ns.Refresh()
    if queued then return end
    queued = true
    C_Timer.After(0.05, function()
        queued = false
        wipe(knownCache)
        ns.Prof.Wipe()
        if ns.List then ns.List.Update() end
        if ns.Blink then ns.Blink() end
        -- everything learned: the arrow to the trainer is done
        local prof = ns.Arrow.Prof()
        local master = ns.Arrow.WeaponMaster()
        local learned = ns.Arrow.ToLearn()
            and (master and ns.Weapon.Sum(master) or not master and (prof and ns.Prof.Sum(prof) or ns.Sum())) == 0
        if learned then ns.Arrow.Clear() end
        ns.Follow.Check(learned)
    end)
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("ADDON_LOADED")
ev:SetScript("OnEvent", function(_, event, a)
    if event == "ADDON_LOADED" then
        if a ~= ADDON then return end
        ev:UnregisterEvent("ADDON_LOADED")
        InitDB()
        if (DB.VERSION or 0) < 1 then ns.Print(TX("NexusDB is too old, please update it.")) end
        TakeOver()
        Build()
        ns.TrimQuests(list)
        DB.OnChange(function()
            Build()
            ns.Prof.Rebuild()
            ns.Refresh()
        end)
        for _, e in ipairs({ "PLAYER_LEVEL_UP", "PLAYER_LEVEL_CHANGED", "SPELLS_CHANGED", "LEARNED_SPELL_IN_SKILL_LINE", "PLAYER_MONEY",
            "SPELL_DATA_LOAD_RESULT", "TRAINER_SHOW", "PLAYER_ENTERING_WORLD", "SKILL_LINES_CHANGED",
            "NEW_RECIPE_LEARNED", "TRADE_SKILL_LIST_UPDATE" }) do
            pcall(ev.RegisterEvent, ev, e)
        end
        if C_Spell and C_Spell.RequestLoadSpellData then
            for _, s in ipairs(list) do C_Spell.RequestLoadSpellData(s.id) end
        end
        if ns.Minimap then ns.Minimap() end
    elseif event == "TRAINER_SHOW" then
        if ns.Arrow then ns.Arrow.Talked(TrainerNpc()) end
        C_Timer.After(0.3, function()
            local ok, err = pcall(Record)
            if not ok then ns.Print("trainer: " .. tostring(err)) end
        end)
    elseif event == "SPELL_DATA_LOAD_RESULT" then
        if byId[a] or ns.Prof.Has(a) then ns.Refresh() end
    else
        -- UnitLevel still says the old level for a moment
        if event == "PLAYER_LEVEL_UP" then
            ns.newLevel = a
            C_Timer.After(2, function() ns.newLevel = nil; ns.Refresh() end)
        end
        if event == "NEW_RECIPE_LEARNED" then ns.Prof.Learned(a) end
        ns.Refresh()
    end
end)
