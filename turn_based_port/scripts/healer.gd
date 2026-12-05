class_name Healer
extends Player
## Support hero: weak attack, but the special move heals.

func _init(n: String = "Healer") -> void:
	super(n, 125, 16, 2)
	special_cost = 35


func basic_attack(target: Character) -> int:
	var damage := attack_power + randi() % 5          # 16 to 20
	target.take_damage(damage)
	add_energy(15)
	return damage


## Holy Light: heals the Healer (the target argument is unused, like in the C++ version).
func special_move(_target: Character) -> int:
	if not consume_energy(special_cost):
		return -1
	var before := health
	heal(45)
	return health - before                             # how much HP was restored


func get_class_name() -> String:
	return "Healer"
