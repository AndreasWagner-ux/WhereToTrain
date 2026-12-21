-- WhereToTrain [Forever] - spells from quests: which quest you are on, what the next step is and where.
-- License: GPL-3.0-or-later

local ADDON, ns = ...
local TX, DE = ns.TX, ns.DE
local DB = ns.DB
local RACE = select(3, UnitRace("player"))
local QL = C_QuestLog or {}

-- the quests on the way to this character's spells; everything else counts as unknown
local mine
local function Quest(id)
    if mine then return mine[id] end
    return DB.Quest(id)
end

-- bit of a race in the race mask; Skyborne: 95 Alliance, 96 Horde
local BIT = ({ [95] = 32, [96] = 33 })[RACE] or (RACE or 1) - 1
local function ForMyRace(q)
    return not q.race or math.floor(q.race / 2 ^ BIT) % 2 == 1
end

-- the quests for your race; if the data knows none, all of them (some race masks are too narrow)
local function Fit(ids)
    local out = {}
    for _, id in ipairs(ids or {}) do
        local q = Quest(id)
        if q and ForMyRace(q) then out[#out + 1] = id end
    end
    return #out > 0 and out or ids or {}
end

local turned = {} -- handed in since login: the game needs a moment until it says so itself

local function Try(f, ...)
    if not f then return end
    local ok, v = pcall(f, ...)
    if ok then return v end
end
-- name of a quest in the client language; nil = the game does not know it yet (it is asked for)
function ns.QuestName(id)
    local n = id and Try(QL.GetTitleForQuestID, id)
    if type(n) == "string" and n ~= "" then return n end
    if id then Try(QL.RequestLoadQuestByID, id) end
end
-- the short goal of a quest in your log, as the game writes it ("Find Bruegs Kindleborn in Dun
-- Morogh."), in the client language; nil = not in the log or no text (21 Dec 2026, Andreas)
function ns.QuestGoal(id)
    local idx = id and Try(QL.GetLogIndexForQuestID, id)
    if not idx or not GetQuestLogQuestText then return end
    local ok, _, goal = pcall(GetQuestLogQuestText, idx)
    if ok and type(goal) == "string" and goal ~= "" then return goal end
end
local function On(id) return not turned[id] and Try(QL.IsOnQuest, id) == true end
local function Done(id) return turned[id] or Try(QL.IsQuestFlaggedCompleted, id) == true end

------------------------------------------------------------
-- The quest chain of a spell
------------------------------------------------------------
-- all quests on the way to this spell, the last one first
local function Chain(s)
    if s.chain then return s.chain end
    local out, seen = {}, {}
    local function Add(ids)
        for _, id in ipairs(Fit(ids)) do
            local q = Quest(id)
            if q and not seen[id] then
                seen[id] = true
                out[#out + 1] = id
                Add(q.any); Add(q.all)
                -- quests that only send you to the giver (21 Dec 2026): followed while you have one
                Add(q.crumbs)
            end
        end
    end
    Add(s.q)
    s.chain = out
    return out
end

function ns.TrimQuests(spells)
    local keep = {}
    mine = nil
    for _, s in ipairs(spells) do
        if s.quest then
            for _, id in ipairs(Chain(s)) do keep[id] = Quest(id) end
        end
    end
    mine = keep
end

-- the quests you can take next
local function Open(ids, out, seen)
    for _, id in ipairs(Fit(ids)) do
        local q = Quest(id)
        if q and not seen[id] and not Done(id) then
            seen[id] = true
            local wait = {}
            local one, has = not q.any, false
            for _, p in ipairs(q.any or {}) do
                if Quest(p) then has = true end
                if Done(p) then one = true end
            end
            if not one and has then for _, p in ipairs(q.any) do wait[#wait + 1] = p end end
            for _, p in ipairs(q.all or {}) do
                if Quest(p) and not Done(p) then wait[#wait + 1] = p end
            end
            if #wait > 0 then Open(wait, out, seen) else out[#out + 1] = id end
        end
    end
    return out
end

local function Points(targets, first, into)
    for i = first or 1, #(targets or {}) do
        local t = targets[i]
        for k = 4, #t do
            local m = t[k]
            for n = 2, #m, 2 do
                into[#into + 1] = { npc = t[1], map = m[1], x = m[n], y = m[n + 1], name = DE and t[3] or t[2] }
            end
        end
    end
    return into
end

-- the first thing that is still to do: its text from the game, its places from the data
local function Objective(id, q)
    local list = Try(QL.GetQuestObjectives, id)
    if type(list) ~= "table" or #list == 0 then return end
    local count, open = {}, nil
    for i, o in ipairs(list) do
        local kind = o.type or "?"
        count[kind] = (count[kind] or 0) + 1
        if not o.finished then
            -- the same kind at the same place in the order; otherwise simply the same number
            local data, n = nil, 0
            for _, d in ipairs(q.obj or {}) do
                if d[1] == kind then
                    n = n + 1
                    if n == count[kind] then data = d break end
                end
            end
            data = data or (q.obj or {})[i]
            local e = { text = o.text ~= "" and o.text or nil, points = data and Points(data, 2, {}) or {} }
            if #e.points > 0 then return e end
            open = open or e
        end
    end
    return open
end

-- what is next for a spell from a quest:
-- kind = "from" (take it), "obj" (do something), "to" (hand it in); quest, text, points
function ns.Step(s)
    for _, id in ipairs(Chain(s)) do
        if On(id) then
            local q = Quest(id)
            local ready = Try(QL.IsComplete, id) == true or Try(QL.ReadyForTurnIn, id) == true
            local o = not ready and q.obj and Objective(id, q)
            if o then return { kind = "obj", quest = id, text = o.text, points = o.points } end
            return { kind = "to", quest = id, points = Points(q.to, 1, {}) }
        end
    end
    local pts, first = {}, nil
    for _, id in ipairs(Open(s.q, {}, {})) do
        first = first or id
        local from = #pts + 1
        Points(Quest(id).from, 1, pts)
        for i = from, #pts do pts[i].quest = id end
    end
    if first then return { kind = "from", quest = first, points = pts } end
end

-- the step and its nearest place
function ns.StepPlace(s)
    local step = ns.Step(s)
    if not step then return end
    local p, d = ns.Nearest(step.points)
    if p and step.kind == "from" then step.quest = p.quest end
    return step, p, d
end

function ns.StepText(s)
    local step, p = ns.StepPlace(s)
    local from = TX("Quest from level ", "Quest ab Stufe ") .. s.level
    local where = p and (p.name .. ", " .. ns.ZoneName(p.map))
    if not step or step.kind == "from" then
        if where then
            -- a later quest of the chain
            if s.level <= ns.Level() and step.quest and not ns.IsFirst(step.quest) then
                return TX("Next quest: ", "Nächste Quest: ") .. where
            end
            return from .. ": " .. where
        end
        local a = s.areas and s.areas[1] and C_Map.GetAreaInfo and C_Map.GetAreaInfo(s.areas[1])
        return a and (from .. ": " .. a) or from
    end
    if step.kind == "to" then return TX("Go to: ", "Geh zu: ") .. (where or "?") end
    local text = step.text or (p and p.name) or "?"
    return p and (text .. ", " .. ns.ZoneName(p.map)) or text
end
function ns.IsFirst(id)
    local q = Quest(id)
    return not (q.any or q.all)
end

------------------------------------------------------------
-- The arrow follows the quest
------------------------------------------------------------
-- WhereToTrainCharDB.follow = spell whose quest the arrow follows; false = you removed the arrow
local F = {}
ns.Follow = F
local last -- what the arrow shows now

local function Spell(id)
    for _, s in ipairs(ns.AllSpells()) do
        if s.id == id and s.quest then return s end
    end
end

-- again = true: show it even if nothing changed
function F.Check(again)
    local id = WhereToTrainCharDB.follow
    if not id or ns.Arrow.IsTrainer() then return end
    local s = Spell(id)
    local step, p
    if s and not ns.Known(id) then step, p = ns.StepPlace(s) end
    -- given up in the quest log
    if step and step.kind == "from" and last and last.kind ~= "from" and not Done(last.quest) then step = nil end
    if not step then
        F.Stop(nil)
        ns.Arrow.Clear()
        return
    end
    local key = step.kind .. step.quest .. (step.text or "") .. (p and (p.map .. ":" .. p.x .. ":" .. p.y) or "")
    if key == (last and last.key) and not again then return end
    last = { key = key, kind = step.kind, quest = step.quest }
    if not p then ns.Arrow.Clear() return end -- the game's text in the list has to do
    ns.Arrow.Set({ map = p.map, x = p.x, y = p.y, npc = p.npc, name = step.kind == "obj" and step.text or p.name }, false, false,
        { id = step.quest, kind = step.kind, tooEarly = s.level > ns.Level(), spell = id })
end

function F.Start(s)
    WhereToTrainCharDB.follow = s.id
    last = nil
    ns.Arrow.Clear()
    F.Check(true)
end
function F.Stop(v)
    WhereToTrainCharDB.follow = v
    last = nil
end

-- the spell that this quest leads to
local function SpellOf(quest)
    for _, s in ipairs(ns.AllSpells()) do
        if s.quest and not ns.Known(s.id) then
            for _, id in ipairs(Chain(s)) do
                if id == quest then return s end
            end
        end
    end
end

------------------------------------------------------------
-- Events
------------------------------------------------------------
local waiting
local function Later()
    if waiting then return end
    waiting = true
    C_Timer.After(0.5, function()
        waiting = false
        ns.Refresh()
    end)
end

local ev = CreateFrame("Frame")
for _, e in ipairs({ "QUEST_ACCEPTED", "QUEST_TURNED_IN", "QUEST_REMOVED", "QUEST_LOG_UPDATE", "PLAYER_ENTERING_WORLD" }) do
    pcall(ev.RegisterEvent, ev, e)
end
ev:SetScript("OnEvent", function(_, event, a, b)
    if event == "QUEST_ACCEPTED" then
        local id = type(b) == "number" and b or a -- (log index, quest) or (quest)
        turned[id] = nil
        local s = SpellOf(id)
        if s then C_Timer.After(0.5, function() F.Start(s) end) end
    elseif event == "QUEST_TURNED_IN" then
        turned[a] = true
    elseif event == "PLAYER_ENTERING_WORLD" then
        -- a quest you already had when you logged in
        C_Timer.After(3, function()
            if WhereToTrainCharDB.follow == nil then
                for _, s in ipairs(ns.AllSpells()) do
                    local step = s.quest and not ns.Known(s.id) and ns.Step(s)
                    if step and step.kind ~= "from" then WhereToTrainCharDB.follow = s.id break end
                end
            end
            ns.Refresh()
        end)
    end
    Later()
end)
