# Where to Train? [Forever]

Shows what your class and your professions can learn, what it costs and where the nearest suitable trainer stands. For World of Warcraft: Forever, in English and German.

- **Class quests included:** for every spell you get from a quest, Where to Train? knows the whole quest chain, including the quests that send you there. Take the first quest and an arrow leads you step by step: to the quest giver, to the goal, back to hand it in, then on to the next quest.
- **Spell list** by level with prices. Tick what you want to learn and see the total.
- **Profession recipes** (button in the title bar): what your professions can still learn from a trainer, by skill, with prices and the nearest suitable trainer.
- **Skill bar** below the zone name at the minimap: the icons of your professions with your skill. It can also be moved freely or switched off.
- **Direction arrow** to the nearest class or profession trainer.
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

Download `WhereToTrain-x.y.z.zip` from the releases and copy all folders in it (`WhereToTrain`, `NexusDB` and the `NexusDB_...` folders) to `World of Warcraft\_forever_\Interface\AddOns\` and restart the game.

## Credits

The data is in NexusDB:

- Spell data from [What's Training?](https://www.curseforge.com/wow/addons/whats-training) by Sveng (MIT License, see `NexusDB_Classes/LICENSE-WhatsTraining.txt`)
- Profession recipes and their trainers: data from [ForeverDB.net](https://foreverdb.net)
- Quest data and class trainer locations from [QuestieDB](https://github.com/Questie/QuestieDB) (GPLv3)

## License

GPL-3.0-or-later, see [LICENSE](LICENSE).
