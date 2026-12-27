-- WhereToTrain [Forever] - profession recipes: what your professions can still learn from a trainer and who teaches it.
-- License: GPL-3.0-or-later

local ADDON, ns = ...
local TX, DE = ns.TX, ns.DE
local DB = ns.DB

local P = {}
ns.Prof = P

local RANK_NAME = {
    [75] = TX("Apprentice"), [150] = TX("Journeyman"),
    [225] = TX("Expert"), [300] = TX("Artisan"),
}
-- these ranks come from a book and from a quest in Forever, not from a trainer
local NO_TRAINER = { cooking = true, firstaid = true }

local byId, byItem = {}, {} -- recipe spell -> entry; item it makes -> entry
local known = {}

local function Side() return UnitFactionGroup("player") == "Horde" and "H" or "A" end
local function Pick() return WhereToTrainCharDB.pick end

------------------------------------------------------------
-- Data: loaded from NexusDB when the recipes are first needed
------------------------------------------------------------
local all
local function Fill(p)
    p.all = {}
    local function Add(e)
        e.prof = p
        p.all[#p.all + 1] = e
        byId[e.id] = e
        if e.item then byItem[e.item] = e end
    end
    for _, e in ipairs(DB.ProfessionRanks(p.key)) do
        e.rank, e.skill = true, math.max(1, e.skill)
        Add(e)
    end
    for _, e in ipairs(DB.TrainerRecipes(p.key)) do Add(e) end
end
local function All()
    if not all then
        WhereToTrainCharDB.recipes = WhereToTrainCharDB.recipes or {} -- learned, as the game told us
        all = DB.Professions()
        for _, p in ipairs(all) do Fill(p) end
    end
    return all
end
-- something new was seen at a trainer
function P.Rebuild()
    if not all then return end
    wipe(byId); wipe(byItem)
    for _, p in ipairs(all) do Fill(p) end
end

function P.Has(id) return byId[id] ~= nil end
function P.Wipe() wipe(known) end

------------------------------------------------------------
-- The professions of this character
------------------------------------------------------------
local asked = {}
function P.Mine()
    local all, have = All(), {}
    if GetProfessions and GetProfessionInfo then
        for _, idx in pairs({ GetProfessions() }) do -- pairs: there may be gaps
            local ok, name, icon, rank, max, _, _, line = pcall(GetProfessionInfo, idx)
            if ok and name then
                for _, p in ipairs(all) do
                    if line == p.line or (not line and (name == p.name or name == p.de)) then
                        have[p] = { p = p, name = name, icon = icon, rank = rank or 0, max = max or 0 }
                    end
                end
            end
        end
    end
    local out = {}
    for _, second in ipairs({ false, true }) do
        for _, p in ipairs(all) do
            if have[p] and (p.second or false) == second then
                p.rank, p.max, p.icon, p.title = have[p].rank, have[p].max, have[p].icon, have[p].name
                out[#out + 1] = p
                if not asked[p] then
                    asked[p] = true
                    if C_Spell and C_Spell.RequestLoadSpellData then
                        for _, e in ipairs(p.all) do C_Spell.RequestLoadSpellData(e.id) end
                    end
                end
            end
        end
    end
    return out
end

------------------------------------------------------------
-- One recipe
------------------------------------------------------------
function P.Name(e)
    if e.rank then return (RANK_NAME[e.max] or "?") .. TX(" (up to ") .. e.max .. ")" end
    return ns.SpellName(e.id) or "..."
end
function P.Icon(e)
    if e.rank then return e.prof.icon or "Interface\\Icons\\INV_Misc_Book_09" end
    local i = e.item and C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(e.item)
    return i or ns.SpellIcon(e.id)
end

function P.Known(e)
    if e.rank then return (e.prof.max or 0) >= e.max end
    local v = known[e.id]
    if v ~= nil then return v end
    v = WhereToTrainCharDB.recipes[e.id] or false
    if not v and IsPlayerSpell then
        local ok, k = pcall(IsPlayerSpell, e.id)
        v = ok and k or false
    end
    if not v and C_TradeSkillUI and C_TradeSkillUI.GetRecipeInfo then
        local ok, i = pcall(C_TradeSkillUI.GetRecipeInfo, e.id)
        v = ok and type(i) == "table" and i.learned or false
    end
    known[e.id] = v and true or false
    return known[e.id]
end

-- "known", "now", "later" (skill too low), "level" (character level too low), "none" (no trainer on your side)
function P.State(e)
    if P.Known(e) then return "known" end
    if #P.Teachers(e) == 0 then return "none" end
    if e.skill > (e.prof.rank or 0) then return "later" end
    if (e.level or 0) > ns.Level() then return "level" end
    return "now"
end

function P.Wanted(e) return Pick()[e.id] ~= false end
function P.Toggle(e)
    local st = P.State(e)
    if st == "known" or st == "none" then return end
    if P.Wanted(e) then Pick()[e.id] = false else Pick()[e.id] = nil end
    ns.Refresh()
end

-- where a rank comes from when no trainer has it
function P.Other(e)
    if e.rank and NO_TRAINER[e.prof.key] then return e.max == 225 and TX("Book") or TX("Quest") end
    return TX("no trainer known")
end

-- planned and learnable now, for one profession or all of yours
function P.Sum(only)
    local n, cost = 0, 0
    for _, p in ipairs(only and { only } or P.Mine()) do
        for _, e in ipairs(p.all) do
            if P.Wanted(e) and P.State(e) == "now" then n, cost = n + 1, cost + e.cost end
        end
    end
    return n, cost
end

-- 27 Dec 2026 (Andreas): the minimap button blinks per profession, for each character on its own.
-- Kept are only the ones switched off.
function P.Blinks(p)
    local off = WhereToTrainCharDB.noBlink
    return not (off and off[p.key])
end
function P.SetBlinks(p, on)
    WhereToTrainCharDB.noBlink = WhereToTrainCharDB.noBlink or {}
    WhereToTrainCharDB.noBlink[p.key] = not on or nil
end
-- is there something to learn now in a profession that may blink?
function P.BlinkNow()
    for _, p in ipairs(P.Mine()) do
        if P.Blinks(p) and P.Sum(p) > 0 then return true end
    end
    return false
end

function P.Summary()
    local mine = P.Mine()
    if #mine == 0 then return TX("No profession learned yet."), false end
    local n, cost = P.Sum()
    if n > 0 then
        return n .. " " .. (n == 1 and TX("recipe") or TX("recipes")) .. TX(" planned, ") .. ns.Money(cost), true
    end
    local open = 0
    for _, p in ipairs(mine) do
        for _, e in ipairs(p.all) do if P.State(e) == "now" then open = open + 1 end end
    end
    if open > 0 then return TX("No recipe planned, %s available"):format(open), true end
    return TX("No new recipe to learn right now."), false
end

-- all recipes of a profession by skill: { { skill = 50, list = { ... } }, ... }
function P.Groups(p)
    local by, order = {}, {}
    for _, e in ipairs(p.all) do
        -- a recipe only the other side can learn is left out
        if e.rank or P.State(e) ~= "none" then
            if not by[e.skill] then by[e.skill] = {}; order[#order + 1] = e.skill end
            table.insert(by[e.skill], e)
        end
    end
    table.sort(order)
    local out = {}
    for _, sk in ipairs(order) do
        table.sort(by[sk], function(a, b)
            if (a.rank or false) ~= (b.rank or false) then return a.rank == true end
            local na, nb = P.Name(a), P.Name(b)
            if na ~= nb then return na < nb end
            return a.id < b.id
        end)
        out[#out + 1] = { skill = sk, list = by[sk] }
    end
    return out
end

------------------------------------------------------------
-- Who teaches it?
------------------------------------------------------------
-- { { npc, sure }, ... }
function P.Teachers(e)
    e.teachers = e.teachers or DB.Teachers(e.id)
    return e.teachers
end

local function Place(npc, p)
    local t = DB.Trainer(npc)
    if t then t.prof, t.icon = p, p.icon end
    return t
end

-- the trainers of one recipe, nearest first: { place, distance, sure }
function P.Places(e)
    local pc, px, py = ns.PlayerWorld()
    local out = {}
    for _, t in ipairs(P.Teachers(e)) do
        local pl = Place(t[1], e.prof)
        if pl then out[#out + 1] = { pl, ns.Dist(pl, pc, px, py), t[2] } end
    end
    table.sort(out, function(a, b)
        if a[3] ~= b[3] then return a[3] end
        if a[2] ~= b[2] then return a[2] < b[2] end
        return a[1].npc < b[1].npc
    end)
    return out
end

-- The trainer to visit for a profession: the nearest one who teaches (nearly) everything you have
-- planned now. Nothing to learn now: the one for what comes next. Second value distance, third:
-- how many of them he teaches, fourth: how many there are, fifth: the rank you go there for.
function P.Trainer(p)
    local want, open, later, all, low = {}, {}, {}, {}, nil
    for _, e in ipairs(p.all) do
        local st = P.State(e)
        if st ~= "none" then
            all[#all + 1] = e
            if st == "now" then
                open[#open + 1] = e
                if P.Wanted(e) then want[#want + 1] = e end
            elseif st ~= "known" and P.Wanted(e) and (not low or e.skill <= low) then
                if e.skill ~= low then later, low = {}, e.skill end
                later[#later + 1] = e
            end
        end
    end
    local list = #want > 0 and want or #open > 0 and open or #later > 0 and later or all
    -- close to the skill cap the next rank comes first: without it you cannot get better
    local rank
    if list ~= all and (p.rank or 0) >= (p.max or 0) - 10 then
        for _, e in ipairs(list) do
            if e.rank then list, rank = { e }, e break end
        end
    end
    local count, anySure = {}, false
    for _, e in ipairs(list) do
        for _, t in ipairs(P.Teachers(e)) do
            local c = count[t[1]] or { 0, 0 }
            count[t[1]] = c
            c[2] = c[2] + 1
            if t[2] then c[1] = c[1] + 1; anySure = true end
        end
    end
    local k, best = anySure and 1 or 2, 0
    for _, c in pairs(count) do best = math.max(best, c[k]) end
    local pts = {}
    for npc, c in pairs(count) do
        local pl = c[k] > 0 and c[k] >= best * 0.75 and Place(npc, p)
        if pl then pl.n = c[k]; pts[#pts + 1] = pl end
    end
    table.sort(pts, function(a, b) return a.npc < b.npc end)
    local pl, d = ns.Nearest(pts)
    return pl, d, pl and pl.n or 0, list == all and 0 or #list, rank
end

-- the nearest of them, first where something is planned
function P.NearestTrainer()
    local best, bestD, bestNow
    for _, p in ipairs(P.Mine()) do
        local pl, d = P.Trainer(p)
        if pl then
            local now = P.Sum(p) > 0
            if not best or (now and not bestNow) or (now == bestNow and d < bestD) then best, bestD, bestNow = pl, d, now end
        end
    end
    return best, bestD
end

------------------------------------------------------------
-- A visit at a profession trainer: place, recipes, skills, prices (list from ns.ReadTrainer)
------------------------------------------------------------
function P.Record(npc, list)
    local names = {}
    for _, p in ipairs(P.Mine()) do
        for _, e in ipairs(p.all) do
            local s = not e.rank and ns.SpellName(e.id)
            if s then names[s] = e end
        end
    end
    local full = (UnitReaction("npc", "player") or 4) < 6 -- from Honored on there is a discount
    local v, n = ns.Visit(npc), 0
    v.teach, v.shown, v.spells = {}, {}, {}
    for _, f in ipairs(list) do
        -- by number first (a recipe shows its spell or the item it makes), by name only if that fails
        local e
        if f.isItem then e = byItem[f.id] else e = f.id and byId[f.id] end
        e = e or names[f.name]
        if e then
            n = n + 1
            v.teach[e.id] = true
            if not e.rank then v.shown[e.prof.key] = true end
            v.spells[e.id] = {
                skill = not e.rank and f.skill and f.skill > 0 and f.skill or nil,
                level = f.level and f.level > 0 and f.level or nil,
                cost = full and f.cost and f.cost > 0 and f.cost or nil,
            }
            if f.kind == "used" and not e.rank then WhereToTrainCharDB.recipes[e.id] = true end
        end
    end
    if n > 0 then DB.SeeTrainer(v) end
end

function P.Learned(id)
    All()
    if id and byId[id] and not byId[id].rank then WhereToTrainCharDB.recipes[id] = true end
end
