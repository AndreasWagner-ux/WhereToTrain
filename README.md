# Where to Train? [Forever]

Shows what your class and your professions can learn, what it costs and where the nearest suitable trainer stands. For World of Warcraft: Forever, in English and German.

- **Spell list** by level with prices. Tick what you want to learn and see the total.
- **Profession recipes** (button in the title bar): what your professions can still learn from a trainer, by skill, with prices and the nearest suitable trainer.
- **Skill bar** below the zone name at the minimap: the icons of your professions with your skill. It can also be moved freely or switched off.
- **Direction arrow** to the nearest class or profession trainer.
- **Spells from quests:** who gives the quest and, once you have it, where the next step is. An arrow leads you there as soon as you take the quest.
- Every visit to a trainer keeps places, levels and prices right.

Needs [NexusDB](https://github.com/AndreasWagner-ux/NexusDB), the shared database. It is already in the zip.

## Commands

| Command | What it does |
|---|---|
| `/wtt` or the minimap button | opens the spell list |
| `/wtt prof`, `/wtt berufe` | opens the profession recipes |
| `/wtt setup` or right-click on the minimap button | opens the setup |
| `/wtt skill` | shows or hides the skill bar at the minimap |
| `/wtt m`, `/wtt yd` | distances in metres or yards |

Arrow: right-click removes it, Shift + drag moves it.

## Installation

Download `WhereToTrain-x.y.z.zip` from the releases and copy all four folders (`WhereToTrain`, `NexusDB`, `NexusDB_Classes`, `NexusDB_Professions`) to `World of Warcraft\_forever_\Interface\AddOns\` and restart the game.

## Credits

The data is in NexusDB:

- Spell data from [What's Training?](https://www.curseforge.com/wow/addons/whats-training) by Sveng (MIT License, see `NexusDB_Classes/LICENSE-WhatsTraining.txt`)
- Profession recipes and their trainers: data from [ForeverDB.net](https://foreverdb.net)
- Quest data and class trainer locations from [QuestieDB](https://github.com/Questie/QuestieDB) (GPLv3)

## License

GPL-3.0-or-later, see [LICENSE](LICENSE).
