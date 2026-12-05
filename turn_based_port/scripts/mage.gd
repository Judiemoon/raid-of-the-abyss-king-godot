class_name Mage
extends Player
## High-damage magic user, but fragile.

func _init(n: String = "Mage") -> void:
	super(n, 110, 20, 2)
	special_cost = 50


func basic_attack(target: Character) -> int:
	var damage := attack_power + randi() % 8          # 20 to 27
	target.take_damage(damage)
	add_energy(15)
	return damage


func special_move(target: Character) -> int:
	if not consume_energy(special_cost):
		return -1
	var damage := attack_power * 3 + randi() % 10     # Arcane Blast: 60 to 69
	target.take_damage(damage)
	return damage


func get_class_name() -> String:
	return "Mage"
