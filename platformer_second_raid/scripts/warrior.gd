class_name Warrior
extends Player
## The knight. Same numbers as the C++ Warrior.


func _init() -> void:
	character_name = "Brakus"
	max_health = 160
	attack_power = 24
	potions = 2


func basic_attack(target: Character) -> int:
	var damage := attack_power + randi() % 6           # 24 to 29
	attacked.emit("basic")
	target.take_damage(damage)
	add_energy(15)
	return damage


func special_move(target: Character) -> int:
	if not consume_energy(40):                          # pay FIRST, so a failed move does nothing
		return -1
	var damage := attack_power * 2 + randi() % 8        # 48 to 55
	attacked.emit("special")
	target.take_damage(damage)
	return damage


func get_class_name() -> String:
	return "Warrior"
