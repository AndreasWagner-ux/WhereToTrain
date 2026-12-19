#!/usr/bin/env python3
"""WhereToTrain: build Recipes.lua, what the profession trainers teach, for how much and where.

Usage: python3 build_recipes.py <folder with <slug>.json> <Recipes.lua> [seen.json]

<slug>.json: all pages of ForeverDB /api/v1/professions/<slug>?limit=100 (recipes joined, "ranks", "meta").
seen.json:   { "spellId": skill }, learn skills a trainer really showed in the game; they win over ForeverDB.
The API key never goes into the addon. Data from ForeverDB.net (https://foreverdb.net), credit required.
"""
import json, os, re, sys

src, out = sys.argv[1], sys.argv[2]
seen = {int(k): v for k, v in json.load(open(sys.argv[3])).items()} if len(sys.argv) > 3 else {}
# slug: key, skill line, English and German name, kind
PROFS = [
    ("alchemy", "alchemy", 171, "Alchemy", "Alchemie"), ("blacksmithing", "blacksmithing", 164, "Blacksmithing", "Schmiedekunst"),
    ("enchanting", "enchanting", 333, "Enchanting", "Verzauberkunst"), ("engineering", "engineering", 202, "Engineering", "Ingenieurskunst"),
    ("leatherworking", "leatherworking", 165, "Leatherworking", "Lederverarbeitung"), ("tailoring", "tailoring", 197, "Tailoring", "Schneiderei"),
    ("mining", "mining", 186, "Mining", "Bergbau"), ("herbalism", "herbalism", 182, "Herbalism", "Kräuterkunde"),
    ("skinning", "skinning", 393, "Skinning", "Kürschnerei"), ("cooking", "cooking", 185, "Cooking", "Kochkunst"),
    ("first-aid", "firstaid", 129, "First Aid", "Erste Hilfe"), ("fishing", "fishing", 356, "Fishing", "Angeln")]
SECOND = {"cooking", "firstaid", "fishing"}
GATHER = {"mining", "herbalism", "skinning", "fishing"}
# skill needed for a rank, character level for crafting and for gathering professions
RANK = {"Apprentice": (0, 5, 0), "Journeyman": (50, 10, 0), "Expert": (125, 20, 10), "Artisan": (200, 35, 25)}
# ForeverDB has the same base price with and without a reputation discount (450, 500, 556 ...)
RANK_COST = {"Apprentice": 10, "Journeyman": 500, "Expert": 5000, "Artisan": 50000}
NAMES = {253004: "Iaadaria Bitterwind"}


def clean(s):
    # ForeverDB marks its texts with invisible characters: keep them out of the addon
    return re.sub("[\u200b-\u200f\u2060-\u206f\ufeff]", "", s or "").strip()


def q(s):
    return '"' + s.replace("\\", "\\\\").replace('"', '\\"') + '"'


def num(v):
    return ("%.1f" % v).rstrip("0").rstrip(".")


npcs, sets, order, body, stats = {}, {}, [], [], {}


def team(trainers, fac):
    """number of the list of trainers (negative id = not seen teaching this in Forever yet), 0 = none"""
    ids = []
    for t in (trainers or {}).get(fac) or []:
        n = t["npcId"]
        name = NAMES.get(n) or clean(t.get("name"))
        if not t.get("mapId") or t.get("x") is None or not name:
            continue
        side = {"Alliance": "A", "Horde": "H"}.get(t.get("faction"), "B")
        old = npcs.get(n)
        npcs[n] = (t["mapId"], t["x"], t["y"], side if not old or old[3] == side else "B", name)
        ids.append(-n if t.get("inferred") or not t.get("seenInForever") else n)
    if not ids:
        return 0
    k = tuple(sorted(set(ids), key=abs))
    if k not in sets:
        sets[k] = len(sets) + 1
        order.append(k)
    return sets[k]


build = "?"
for slug, key, line, en, de in PROFS:
    d = json.load(open(os.path.join(src, slug + ".json"), encoding="utf-8"))
    build = d["meta"]["build"]
    b = ["    { key = %s, line = %d, name = %s, de = %s%s," % (q(key), line, q(en), q(de), ", second = true" if key in SECOND else ""),
         "        ranks = {"]
    for r in d["ranks"]:
        s = r["learnedFrom"].get("sources") or {}
        skill, craft, gather = RANK[r["rank"]]
        cost = s.get("trainerCost") or 0
        if cost and key not in SECOND:
            cost = RANK_COST[r["rank"]]
        b.append("            { %d, %d, %d, %d, %d, %d, %d }," % (
            r["spellId"], skill, cost, r["maxSkill"], gather if key in GATHER else 0 if key in SECOND else craft,
            team(s.get("trainers"), "alliance"), team(s.get("trainers"), "horde")))
    b += ["        },", "        recipes = {"]
    recs = []
    for r in d["recipes"]:
        s = r["learnedFrom"].get("sources") or {}
        if "trainer" not in (s.get("ways") or []):
            continue
        sk, est = r.get("skill") or {}, False
        learn = seen.get(r["spellId"]) or s.get("learnAtSkill") or sk.get("orange")
        if not learn:
            learn, est = max(1, sk.get("yellow") or 1), True  # in the game these were learned at the yellow value
        a, h = team(s.get("trainers"), "alliance"), team(s.get("trainers"), "horde")
        if a or h:
            recs.append((learn, r["spellId"], ((r["learnedFrom"].get("trainer") or {}).get("cost")) or 0,
                         (r.get("makes") or {}).get("itemId") or 0, a, h, est))
    for learn, sid, cost, item, a, h, est in sorted(recs):
        b.append("            { %d, %d, %d, %d, %d, %d%s }," % (sid, learn, cost, item, a, h, ", true" if est else ""))
    b += ["        },", "    },"]
    body += b
    stats[key] = len(recs)

L = ["-- WhereToTrain [Forever] - what the profession trainers teach, for how much and where they stand.",
     "-- Generated by build_recipes.py. Do not edit by hand.",
     "-- Data from ForeverDB.net (https://foreverdb.net), game build %s; partly Classic trainer data" % build,
     "-- (CMaNGOS, GPL-3.0) where Forever's is not known yet.",
     "-- License: GPL-3.0-or-later", "", "local ADDON, ns = ...", "",
     "-- npcId = { uiMapId, x, y, side (A, H, B = both), name }", "ns.ProfTrainers = {"]
for n in sorted(npcs):
    m, x, y, side, name = npcs[n]
    L.append("    [%d] = { %d, %s, %s, %s, %s }," % (n, m, num(x), num(y), q(side), q(name)))
L += ["}", "", "-- lists of trainers who teach the same; negative = not seen teaching it in Forever yet", "ns.ProfTeams = {"]
L += ["    { %s }," % ", ".join(map(str, k)) for k in order]
L += ["}", "",
      "-- line = skill line; second = secondary profession",
      "-- ranks:   { spellId, skill needed, cost in copper, new highest skill, level needed, Alliance team, Horde team } (team 0 = no trainer)",
      "-- recipes: { spellId, skill needed, cost in copper, itemId made (0 = none), Alliance team, Horde team, true = skill is estimated }",
      "ns.Professions = {"] + body + ["}", ""]
open(out, "w", encoding="utf-8", newline="\n").write("\n".join(L))
print(build, stats, sum(stats.values()), "trainers", len(npcs), "teams", len(order), os.path.getsize(out), "bytes",
      [n for n in npcs.values() if n[4].startswith("NPC")])
