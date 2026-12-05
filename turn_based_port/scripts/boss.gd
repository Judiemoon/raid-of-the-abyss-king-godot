class_name Boss
extends Character
## C++ equivalent: Boss.h. Adds a private "rage" attribute.

const RAGE_THRESHOLD := 60
const MAX_RAGE := 100

var rage: int = 0


func _init(n: String = "Abyss King") -> void:
	super(n, 420, 28)


func basic_attack(target: Character) -> int:
	var damage := attack_power + randi() % 8          # Shadow Strike: 28 to 35
	target.take_damage(damage)
	add_rage(20)                                       # 3 basic hits -> rage 60
	return damage


func special_move(target: Character) -> int:
	var damage := attack_power * 2 + randi() % 10     # Abyssal Fury: 56 to 65
	target.take_damage(damage)
	rage = 0                                           # the rage attack burns all rage
	return damage


func get_class_name() -> String:
	return "Boss"


func get_rage() -> int:
	return rage


func add_rage(amount: int) -> void:
	rage = clampi(rage + amount, 0, MAX_RAGE)


## Call this BEFORE attacking, because attacking changes the rage.
func choose_attack_name() -> String:
	if rage >= RAGE_THRESHOLD:
		return "Abyssal Fury"
	return "Shadow Strike"
