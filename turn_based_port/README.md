# Raid of the Abyss King (Godot version)

GDScript port of the C++/SFML turn-based game. Same rules, same numbers.

## Run it
1. Open Godot 4.x, click **Import**, choose this folder's `project.godot`.
2. Press **F5**.

## How to play
Click a hero card whose turn it is (gold border), then click Attack, Special, Defend or Use Item. After every hero acts, the boss attacks. Win by bringing the boss to 0 HP; lose if all heroes fall. Click Restart at the end.

## C++ to GDScript map
| C++ | GDScript |
|---|---|
| Character.h | scripts/character.gd |
| Player.h (Player, Warrior, Mage, Healer) | player.gd, warrior.gd, mage.gd, healer.gd |
| Boss.h | boss.gd |
| Game.h + Game half of implementation.cpp | game.gd |
| operator+=, ==, << | add_hp(), is_same_player(), _to_string() |
| exception on too little energy | consume_energy() returns false; special_move() returns -1 |
