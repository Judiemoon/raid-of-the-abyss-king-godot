class_name Player
extends Character
## C++ equivalent: class Player : public Character

const POTION_HEAL := 40

var potions: int
var special_cost: int = 0   # energy needed for the special move


func _init(n: String = "", hp: int = 100, atk: int = 10, pots: int = 2) -> void:
	super(n, hp, atk)
	potions = pots


func use_potion() -> bool:
	if potions <= 0:
		return false
	potions -= 1
	heal(POTION_HEAL)
	return true

func get_potions() -> int:
	return potions

func add_potion() -> void:
	potions += 1


# ---- operator overloading (GDScript can't overload, so we use named methods) ----

## C++ operator+=  : player += 20  heals the player
func add_hp(amount: int) -> Player:
	heal(amount)
	return self

## C++ operator==  : compares two players
func is_same_player(other: Player) -> bool:
	return character_name == other.character_name and get_class_name() == other.get_class_name()

## C++ operator<<  : print(player) uses this automatically
func _to_string() -> String:
	return "%s the %s [HP %d/%d, Energy %d, Potions %d]" % [
		character_name, get_class_name(), health, max_health, energy, potions]
