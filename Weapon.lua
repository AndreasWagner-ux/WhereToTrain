-- WhereToTrain [Forever] - weapon masters: which weapons your class can still learn, who teaches them
-- and the way there (23 Dec 2026, Andreas).
-- Places and names come from NexusDB (class "WEAPON"). Who teaches what: What's Training? by Sveng (MIT
-- License, see LICENSE-WhatsTraining.txt), checked against several Forever guides on 23 Dec 2026.
-- License: GPL-3.0-or-later

local ADDON, ns = ...
local TX, DB = ns.TX, ns.DB
local CLASS = select(2, UnitClass("player"))

local W = {}
ns.Weapon = W

W.ICON = "Interface\\Icons\\INV_Sword_04"
local SILVER = 100

-- spell that lets you use the weapon = { skill line, classes, level, price }
local SKILLS = {
    [196]   = { 44, "WARRIOR PALADIN HUNTER ROGUE SHAMAN" },               -- one-handed axes
    [197]   = { 172, "WARRIOR PALADIN HUNTER SHAMAN" },                    -- two-handed axes
    [198]   = { 54, "WARRIOR PALADIN ROGUE PRIEST SHAMAN DRUID" },         -- one-handed maces
    [199]   = { 160, "WARRIOR PALADIN SHAMAN DRUID" },                     -- two-handed maces
    [201]   = { 43, "WARRIOR PALADIN HUNTER ROGUE MAGE WARLOCK" },         -- one-handed swords
    [202]   = { 55, "WARRIOR PALADIN HUNTER" },                            -- two-handed swords
    [1180]  = { 173, "WARRIOR HUNTER ROGUE PRIEST SHAMAN DRUID WARLOCK MAGE" }, -- daggers
    [15590] = { 473, "WARRIOR HUNTER ROGUE SHAMAN DRUID" },                -- fist weapons
    [227]   = { 136, "WARRIOR HUNTER PRIEST SHAMAN DRUID WARLOCK MAGE" },  -- staves
    [200]   = { 229, "WARRIOR PALADIN HUNTER DRUID", 20, 100 * SILVER },   -- polearms
    [264]   = { 45, "WARRIOR HUNTER ROGUE" },                              -- bows
    [266]   = { 46, "WARRIOR HUNTER ROGUE" },                              -- guns
    [5011]  = { 226, "WARRIOR HUNTER ROGUE" },                             -- crossbows
    [2567]  = { 176, "WARRIOR HUNTER ROGUE" },                             -- thrown
}
-- weapon master (NPC) = what he teaches
local TEACHES = {
    [11865] = { 196, 197, 198, 199, 15590, 266 },          -- Buliwyf Stonehand, Ironforge
    [13084] = { 1180, 5011, 2567 },                        -- Bixi Wobblebonk, Ironforge
    [11867] = { 201, 202, 1180, 227, 200, 5011 },          -- Woo Ping, Stormwind
    [11866] = { 1180, 15590, 227, 264, 2567 },             -- Ilyenia Moonfire, Darnassus
    [2704]  = { 196, 197, 227, 264, 2567 },                -- Hanashi, Orgrimmar
    [11868] = { 196, 197, 1180, 15590, 227, 264, 2567 },   -- Sayoc, Orgrimmar
    [11869] = { 198, 199, 227, 266 },                      -- Ansekhwa, Thunder Bluff
    [11870] = { 201, 202, 1180, 200, 5011 },               -- Archibald, Undercity
}

function W.On() return ns.S().weapons ~= false end

local mine -- id -> { id, line, level, cost }, only the weapons of your class
local function Mine()
    if not mine then
        mine = {}
        for id, s in pairs(SKILLS) do
            if (" " .. s[2] .. " "):find(" " .. CLASS .. " ", 1, true) then
                mine[id] = { id = id, line = s[1], level = s[3] or 1, cost = s[4] or 10 * SILVER }
                if C_Spell and C_Spell.RequestLoadSpellData then C_Spell.RequestLoadSpellData(id) end
            end
        end
    end
    return mine
end

function W.Known(s)
    if IsPlayerSpell and IsPlayerSpell(s.id) then return true end
    local f = C_SkillInfo and C_SkillInfo.GetSkillLineInfoByID
    local ok, i = pcall(f or function() end, s.line)
    return ok and type(i) == "table" and (tonumber(i.rank or i.skillRank) or 0) > 0 or false
end
-- "known", "now", "later" (your level is too low)
function W.State(s)
    if W.Known(s) then return "known" end
    return s.level > ns.Level() and "later" or "now"
end

-- weapons you can learn right now, and the price of the cheapest one; with npc: only from him
function W.Sum(npc)
    local n, low = 0, nil
    for _, s in pairs(Mine()) do
        local here = not npc
        for _, id in ipairs(npc and TEACHES[npc] or {}) do here = here or id == s.id end
        if here and W.State(s) == "now" then
            n = n + 1
            if not low or s.cost < low then low = s.cost end
        end
    end
    return n, low or 0
end

function W.Summary()
    local n = W.Sum()
    if n == 0 then return TX("No new weapon to learn right now."), false end
    return n == 1 and TX("1 weapon to learn") or TX("%s weapons to learn"):format(n), true
end

-- The weapon masters of your side who teach something for your class: first those with something to
-- learn now, the nearest at the top. { npc, name, map, x, y, dist, open, list = { { skill, state }, ... } }
function W.Masters()
    local pc, px, py = ns.PlayerWorld()
    local out = {}
    for _, m in ipairs(DB.ClassTrainers("WEAPON")) do
        m.list, m.open, m.weapon, m.icon = {}, 0, true, W.ICON
        for _, id in ipairs(TEACHES[m.npc] or {}) do
            local s = Mine()[id]
            if s then
                local st = W.State(s)
                if st == "now" then m.open = m.open + 1 end
                m.list[#m.list + 1] = { s, st }
            end
        end
        if #m.list > 0 then
            table.sort(m.list, function(a, b)
                if (a[2] == "known") ~= (b[2] == "known") then return b[2] == "known" end
                local na, nb = ns.SpellName(a[1].id) or "", ns.SpellName(b[1].id) or ""
                if na ~= nb then return na < nb end
                return a[1].id < b[1].id
            end)
            m.dist = ns.Dist(m, pc, px, py)
            out[#out + 1] = m
        end
    end
    table.sort(out, function(a, b)
        if (a.open > 0) ~= (b.open > 0) then return a.open > 0 end
        if a.dist ~= b.dist then return a.dist < b.dist end
        return a.npc < b.npc
    end)
    return out
end
function W.Nearest()
    local m = W.Masters()[1]
    if m then return m, m.dist end
end

-- the arrow to one weapon master (nil = the nearest, and it looks again after a hearthstone)
function W.Go(m)
    local renew = not m and function() return (W.Nearest()) end or nil
    m = m or W.Nearest()
    if m then ns.Arrow.Set(m, true, m.open > 0, nil, renew) end
end
