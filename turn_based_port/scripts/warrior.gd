class_name Warrior
extends Player
## Strong physical attacker: tanky, hits hard.

func _init(n: String = "Warrior") -> void:
	super(n, 160, 24, 2)
	special_cost = 40


func basic_attack(target: Character) -> int:
	var damage := attack_power + randi() % 6          # 24 to 29
	target.take_damage(damage)
	add_energy(15)
	return damage


func special_move(target: Character) -> int:
	if not consume_energy(special_cost):
		return -1                                      # -1 means "failed"
	var damage := attack_power * 2 + randi() % 8      # Mighty Slash: 48 to 55
	target.take_damage(damage)
	return damage


func get_class_name() -> String:
	return "Warrior"
