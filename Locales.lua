-- Where to Train? [Forever]: texts in the client language.
-- English is the default: a missing entry shows the English text.
-- To add a language, copy the German block, change "deDE" to the client language
-- (frFR, esES, ...) and translate the right side. %s is a number filled in by the addon.
-- /wtt english shows the English texts on any client (for screenshots); it takes a /reload.
-- License: GPL-3.0-or-later

local ADDON, ns = ...

local T = {} -- the client language: English text = translation
local locale = GetLocale and GetLocale() or "enUS"

-- the text in the client language, or English when there is none or /wtt english is on
function ns.TX(en)
    local db = WhereToTrainDB
    if db and db.settings and db.settings.english then return en end
    return T[en] or en
end

-- the same as a table, like the other addons: L["English text"]
ns.L = setmetatable({}, { __index = function(_, en) return ns.TX(en) end })

if locale == "deDE" then
    -- Core.lua
    T["spell"] = "Zauber"
    T["spells"] = "Zauber"
    T[" planned, "] = " vorgemerkt, "
    T["No spell planned, %s available"] = "Kein Zauber vorgemerkt, %s lernbar"
    T["Nothing new to learn."] = "Nichts Neues zu lernen."
    T[" Next spells at level "] = " Nächste Zauber ab Stufe "
    T["gold"] = "Gold"
    T["silver"] = "Silber"
    T["copper"] = "Kupfer"
    T["other continent"] = "anderer Kontinent"
    T["NexusDB is too old, please update it."] = "NexusDB ist zu alt, bitte aktualisieren."

    -- Quest.lua
    T["Quest from level "] = "Quest ab Stufe "
    T["Next quest: "] = "Nächste Quest: "
    T["Go to: "] = "Geh zu: "

    -- Prof.lua
    T["Apprentice"] = "Lehrling"
    T["Journeyman"] = "Geselle"
    T["Expert"] = "Experte"
    T["Artisan"] = "Fachmann"
    T[" (up to "] = " (bis "
    T["Book"] = "Buch"
    T["Quest"] = "Quest"
    T["no trainer known"] = "kein Lehrer bekannt"
    T["No profession learned yet."] = "Noch kein Beruf gelernt."
    T["recipe"] = "Rezept"
    T["recipes"] = "Rezepte"
    T["No recipe planned, %s available"] = "Kein Rezept vorgemerkt, %s lernbar"
    T["No new recipe to learn right now."] = "Gerade kein neues Rezept zu lernen."

    -- Weapon.lua
    T["No new weapon to learn right now."] = "Gerade keine neue Waffe zu lernen."
    T["1 weapon to learn"] = "1 Waffe lernbar"
    T["%s weapons to learn"] = "%s Waffen lernbar"

    -- Arrow.lua
    T["other region"] = "andere Region"
    T["Here"] = "Hier"
    T["Class quest: "] = "Klassenquest: "
    T["Class quest"] = "Klassenquest"
    T["At the end you learn: "] = "Am Ende lernst du: "
    T["Right-click: remove."] = "Rechtsklick: entfernen."
    T["Shift + drag: move."] = "Umschalt + Ziehen: verschieben."
    T["Take the quest"] = "Quest annehmen"
    T["Task"] = "Aufgabe"
    T["Hand in the quest"] = "Quest abgeben"

    -- List.lua
    T["This character has not learned a profession yet."] = "Dieser Charakter hat noch keinen Beruf gelernt."
    T["learned"] = "gelernt"
    T["1 more skill point"] = "noch 1 Skillpunkt"
    T["%s more skill points"] = "noch %s Skillpunkte"
    T["available now"] = "jetzt lernbar"
    T["open"] = "offen"
    T["1 more level"] = "noch 1 Stufe"
    T["%s more levels"] = "noch %s Stufen"
    T["Click: open"] = "Klick: aufklappen"
    T["Click: close"] = "Klick: zuklappen"
    T["Teaches the next rank: "] = "Lehrt den nächsten Rang: "
    T["Teaches %s of the %s recipes you need next."] = "Lehrt %s von %s Rezepten, die als Nächstes dran sind."
    T["Click: direction arrow to this trainer."] = "Klick: Richtungspfeil zu diesem Lehrer."
    T["Learn at skill"] = "Lernbar ab Skill"
    T["Character level"] = "Stufe des Charakters"
    T["Trainers"] = "Lehrer"
    T[" (not confirmed)"] = " (nicht bestätigt)"
    T["Click: plan it or not."] = "Klick: vormerken oder nicht."
    T["Right-click: direction arrow to the nearest trainer."] = "Rechtsklick: Richtungspfeil zum nächsten Lehrer."
    T["Click: direction arrow to the next step."] = "Klick: Richtungspfeil zum nächsten Schritt."
    T["needs the talent "] = "braucht das Talent "
    T["needs first: "] = "braucht zuerst: "
    T["a requirement is missing"] = "eine Voraussetzung fehlt"
    T[" available"] = " lernbar"
    T["Trainer: "] = "Lehrer: "
    T["No trainer known"] = "Kein Lehrer bekannt"
    T["from level "] = "ab Stufe "
    T["Level "] = "Stufe "
    T["Quest done, learned"] = "Quest erledigt, gelernt"
    T["Quest accepted"] = "Quest angenommen"
    T["talent"] = "Talent"
    T["level "] = "Stufe "
    T["Class spells"] = "Klassenzauber"
    T["Profession recipes"] = "Berufsrezepte"
    T["Nearest trainer for your professions"] = "Nächster Lehrer für deine Berufe"
    T["Nearest trainer for your level"] = "Nächster Lehrer für deine Stufe"
    T["Show all recipes"] = "Alle Rezepte anzeigen"
    T["Hide learned recipes"] = "Gelernte Rezepte ausblenden"
    T["Show all spells"] = "Alle Zauber anzeigen"
    T["Hide learned spells"] = "Gelernte Zauber ausblenden"
    T["You have "] = "Du hast "
    T["What your class can learn from its trainer."] = "Was deine Klasse beim Lehrer lernen kann."
    T["What your professions can learn from a trainer."] = "Was deine Berufe beim Lehrer lernen können."
    T["Recipe data: ForeverDB.net (https://foreverdb.net)"] = "Rezeptdaten: ForeverDB.net (https://foreverdb.net)"
    T["Also /wtt setup"] = "Auch /wtt setup"
    T["Direction arrow"] = "Richtungspfeil"
    T["Weapon masters"] = "Waffenmeister"
    T["Weapon master"] = "Waffenmeister"
    T["No weapon master known."] = "Kein Waffenmeister bekannt."
    T["Price"] = "Preis"
    T["A new weapon skill starts at 1. Practice on easy enemies first, you will miss a lot."] = "Eine neue Waffenfertigkeit beginnt bei 1. Übe zuerst an leichten Gegnern, du triffst am Anfang oft daneben."
    T["Nearest weapon master for you"] = "Nächster Waffenmeister für dich"
    T["Show all weapons"] = "Alle Waffen anzeigen"
    T["Hide learned weapons"] = "Gelernte Waffen ausblenden"
    T["Which weapons your class can still learn, and where."] = "Welche Waffen deine Klasse noch lernen kann und wo."
    T["Click: spell list"] = "Klick: Zauberliste"
    T["Click: profession recipes"] = "Klick: Berufsrezepte"
    T["Right-click: setup"] = "Rechtsklick: Setup"

    -- Skills.lua
    T["Cap reached: learn the next rank."] = "Limit erreicht: Lerne den nächsten Rang."
    T["Close to the cap: the next rank is due soon."] = "Limit fast erreicht: Bald ist der nächste Rang fällig."
    T["At the trainer now:"] = "Jetzt beim Lehrer:"
    T["and %s more"] = "und %s weitere"
    T["Next:"] = "Als Nächstes:"
    T["at skill "] = "ab Skill "
    T["Click: recipes of this profession"] = "Klick: Rezepte dieses Berufs"
    T["Shift + drag: move"] = "Umschalt + Ziehen: verschieben"
    T["Skill bar on."] = "Skill-Leiste an."
    T["Skill bar off."] = "Skill-Leiste aus."

    -- Setup.lua
    T["General"] = "Allgemein"
    T["Minimap button"] = "Minimap-Button"
    T["Blinks for recipes too"] = "Blinkt auch für Berufsrezepte"
    T["Green when a trainer has a recipe for your professions that is ticked in the list, golden for spells. With both it is golden. All recipes are ticked until you untick them."] = "Grün, wenn ein Lehrer ein Rezept für deine Berufe hat, das in der Liste angehakt ist, golden für Zauber. Bei beidem golden. Alle Rezepte sind angehakt, bis du sie abhakst."
    T["Blinks for these professions (this character only):"] = "Blinkt für diese Berufe (nur dieser Charakter):"
    T["Off: the minimap button no longer blinks for recipes of this profession. They stay in the list."] = "Aus: Der Minimap-Button blinkt nicht mehr für Rezepte dieses Berufs. In der Liste bleiben sie."
    T["Minimap button blinks"] = "Minimap-Button blinkt"
    T["The button at the minimap blinks as long as your class trainer has a spell for you that is ticked in the list. If MinimapButtonBag has put the button away, its icon blinks instead."] = "Der Button an der Minimap blinkt, solange dein Klassenlehrer einen Zauber für dich hat, der in der Liste angehakt ist. Hat MinimapButtonBag den Button eingesammelt, blinkt stattdessen dessen Icon."
    T["The round button at the minimap. Without it: /wtt"] = "Der runde Button an der Minimap. Ohne ihn: /wtt"
    T["Hide learned"] = "Gelerntes ausblenden"
    T["The list leaves out spells and recipes you already know."] = "Die Liste lässt Zauber und Rezepte weg, die du schon kannst."
    T["Sounds of the direction arrow"] = "Töne des Richtungspfeils"
    T["A sound when the direction arrow starts and when you are there."] = "Ein Ton, wenn der Richtungspfeil startet und wenn du da bist."
    T["Show the target on the map"] = "Ziel auf der Karte zeigen"
    T["While the direction arrow is on, a round icon with a gold rim stands on the world map where it leads. It goes away with the arrow."] = "Solange der Richtungspfeil an ist, steht an seinem Ziel auf der Weltkarte ein rundes Icon mit Goldrand. Es verschwindet mit dem Richtungspfeil."
    T["Distance in metres, not yards"] = "Entfernung in Metern statt Yards"
    T["The unit of all distances. Yards are the game's own unit."] = "Die Einheit aller Entfernungen. Yards sind die Einheit des Spiels."
    T["An icon in the list: which weapons your class can still learn, and the way to the weapon master."] = "Ein Icon in der Liste: welche Waffen deine Klasse noch lernen kann und der Weg zum Waffenmeister."
    T["Skill bar"] = "Skill-Leiste"
    T["Show the skill bar"] = "Skill-Leiste anzeigen"
    T["Your professions with their skill, below the zone name at the minimap. Without the bar the minimap goes back to its usual place."] = "Deine Berufe mit ihrem Skill, unter dem Zonennamen an der Minimap. Ohne die Leiste geht die Minimap an ihren normalen Platz zurück."
    T["Move freely"] = "Frei verschieben"
    T["The bar leaves the minimap. Drag it while this window is open, later with Shift + drag. Switched off it docks at the minimap again."] = "Die Leiste löst sich von der Minimap. Solange dieses Fenster offen ist, ziehst du sie einfach, später mit Umschalt + Ziehen. Ausgeschaltet dockt sie wieder an der Minimap an."
    T["Database"] = "Datenbank"
    T["version "] = "Version "
    T[", data of "] = ", Daten vom "
    T["Game version"] = "Spielversion"
    T["Your visits"] = "Deine Besuche"
    T["none yet"] = "noch keine"
    T["1 trainer"] = "1 Lehrer"
    T["%s trainers"] = "%s Lehrer"
    T[", last on "] = ", zuletzt am "
    T["Reset windows"] = "Fenster zurücksetzen"
    T["The list goes back beside the minimap, the skill bar docks again."] = "Die Liste geht zurück neben die Minimap, die Skill-Leiste dockt wieder an."

    -- /wtt english (List.lua)
    T["English texts are off. Type /reload to see your language everywhere."] = "Englische Texte sind aus. Mit /reload ist überall wieder Deutsch."

    -- Photo.lua
    T["Pictures done. They are in the folder _forever_\\Screenshots."] = "Fotos fertig. Sie liegen im Ordner _forever_\\Screenshots."
    T["Pictures stopped: you are in combat."] = "Fotos abgebrochen: du bist im Kampf."
    T["A picture failed: "] = "Ein Foto ging nicht: "
    T["Not in combat."] = "Nicht im Kampf."
    T["spell list"] = "Zauberliste"
    T["profession recipes"] = "Berufsrezepte"
    T["weapon masters"] = "Waffenmeister"
    T["setup"] = "Setup"
    T["Taking %s pictures, please wait a moment."] = "Mache %s Fotos, bitte kurz warten."
end
