class_name Character
extends RefCounted
## C++ equivalent: Character.h (abstract base class).
## basic_attack(), special_move() and get_class_name() are "pure virtual":
## every child class MUST override them.

const MAX_ENERGY := 100

var character_name: String
var health: int
var max_health: int
var energy: int
var attack_power: int
var defending: bool = false


# C++: Character(const std::string& n, int hp, int atk, int en = 100)
func _init(n: String = "", hp: int = 100, atk: int = 10, en: int = 100) -> void:
	character_name = n
	health = hp
	max_health = hp
	attack_power = atk
	energy = en


# ---- pure virtual (children override these) ----
func basic_attack(_target: Character) -> int:
	push_error("basic_attack() must be overridden")
	return 0

func special_move(_target: Character) -> int:
	push_error("special_move() must be overridden")
	return 0

func get_class_name() -> String:
	push_error("get_class_name() must be overridden")
	return "Character"


# ---- virtual with a default body ----
func take_damage(amount: int) -> void:
	if amount < 0:
		amount = 0
	if defending:
		amount = int(amount / 2.0)   # Defend halves the next hit
		defending = false            # ...and then wears off
	health = maxi(0, health - amount)

func heal(amount: int) -> void:
	if amount < 0:
		amount = 0
	health = mini(max_health, health + amount)


# ---- shared helpers ----
func is_alive() -> bool:
	return health > 0

func set_defending(value: bool) -> void:
	defending = value

func is_defending() -> bool:
	return defending

func add_energy(amount: int) -> void:
	energy = clampi(energy + amount, 0, MAX_ENERGY)

## C++ throws an exception when there isn't enough energy.
## GDScript has no try/catch, so we return false instead.
func consume_energy(amount: int) -> bool:
	if energy < amount:
		return false
	energy -= amount
	return true
