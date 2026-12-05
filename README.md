# Raid of the Abyss King (Godot)

Godot 4 (GDScript) versions of the COP 3330 turn-based game. The graded C++/SFML version lives in the class repo.

- `turn_based_port/` - full turn-based port with the same classes, rules and numbers as the C++ code. Open its `project.godot` in Godot 4 and press F5.
- `platformer_second_raid/` - "2nd Raid of the Abyss King": a platformer where walking into the vampire (or pressing B) starts a turn-based battle (`scripts/battle.gd`). Beat the Abyss King and the exit door (`scripts/door.gd`) opens. Open its `project.godot` in Godot 4 and press F5.

| C++ | GDScript |
|---|---|
| Character.h | character.gd |
| Player.h (Player, Warrior, Mage, Healer) | player.gd, warrior.gd, mage.gd, healer.gd |
| Boss.h | boss.gd |
| Game.h | game.gd / battle.gd |

Art: Dungeon tileset and character sprites from a free 2D pixel dungeon asset pack; check the pack's license before reusing.
