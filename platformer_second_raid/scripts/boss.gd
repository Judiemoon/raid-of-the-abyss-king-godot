class_name Boss
extends Character
## The vampire mage. Patrols like your old script, but now it has HP and rage,
## and it fights any Player it can see on collision layer 2.

const BattleScript := preload("res://scripts/battle.gd")
const RAGE_THRESHOLD := 60
const MAX_RAGE := 100
const PATROL_SPEED := 60.0

## Seconds between boss attacks while a player is in range.
@export var attack_interval: float = 2.5
## Size and position of the "I can see you" box (mask = layer 2).
@export var detect_size: Vector2 = Vector2(72, 40)
@export var detect_offset: Vector2 = Vector2(0, -12)

var rage: int = 0
var direction: int = 1
var target_area: Area2D

var in_battle: bool = false

@onready var ray_right: RayCast2D = get_node_or_null("RayCastRight")
@onready var ray_left: RayCast2D = get_node_or_null("RayCastLeft")


func _init() -> void:
	character_name = "Abyss King"
	max_health = 420
	attack_power = 28


func _ready() -> void:
	super._ready()
	# Our own body lives ONLY on layer 3 (so the player doesn't bump into us),
	# and it collides with layer 1 (the tilemap ground) so we can stand on floors.
	collision_layer = 0
	collision_mask = 0
	set_collision_layer_value(LAYER_ENEMY, true)
	set_collision_mask_value(1, true)
	add_to_group("enemies")

	_ensure_body_shape()
	_build_target_area()
	died.connect(_on_boss_died)


func _physics_process(delta: float) -> void:
	if not is_alive() or in_battle:
		return

	# gravity, so the vampire stands on the ground instead of floating
	if not is_on_floor():
		velocity += get_gravity() * delta

	var target := choose_target()

	if target == null:
		_patrol()
		play_loop("movement" if has_anim("movement") else _idle_name())
	else:
		# the knight is close: stop walking, face him, and start the turn-based battle
		velocity.x = 0.0
		if sprite:
			sprite.flip_h = target.global_position.x < global_position.x
		play_loop(_idle_name())
		_start_battle()

	move_and_slide()


## Demo shortcut: press B to jump straight into the turn-based battle.
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo \
			and event.keycode == KEY_B and is_alive() and not in_battle:
		_start_battle()


## Opens the turn-based battle screen on top of the (paused) level.
func _start_battle() -> void:
	in_battle = true
	var layer := CanvasLayer.new()
	layer.layer = 100
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	var screen := Control.new()
	screen.set_script(BattleScript)
	layer.add_child(screen)
	screen.finished.connect(_on_battle_finished.bind(layer))
	get_tree().current_scene.add_child(layer)
	get_tree().paused = true


func _on_battle_finished(player_won: bool, layer: CanvasLayer) -> void:
	layer.queue_free()
	get_tree().paused = false
	if player_won:
		take_damage(max_health * 4)      # the Abyss King falls (even through a Defend)
	else:
		get_tree().reload_current_scene()


# ---------------------------- movement (your old script) ----------------------------

func _patrol() -> void:
	velocity.x = direction * PATROL_SPEED
	if ray_right and ray_right.is_colliding():
		direction = -1
		if sprite:
			sprite.flip_h = true
	if ray_left and ray_left.is_colliding():
		direction = 1
		if sprite:
			sprite.flip_h = false


# ---------------------------- targeting (layer 2) ----------------------------

## Every living Player the TargetArea currently overlaps (it only sees layer 2).
func get_players_in_range() -> Array[Player]:
	var found: Array[Player] = []
	if target_area == null:
		return found
	for body in target_area.get_overlapping_bodies():
		if body is Player and body.is_alive() and not found.has(body):
			found.append(body)
	return found


## The closest living player in range, or null.
func choose_target() -> Player:
	var best: Player = null
	var best_dist := INF
	for p in get_players_in_range():
		var d := global_position.distance_to(p.global_position)
		if d < best_dist:
			best_dist = d
			best = p
	return best


# ---------------------------- attacks ----------------------------
# The real fighting happens in battle.gd (turn-based). These stay so Character's
# abstract functions are still overridden, like the C++ version.

func basic_attack(target: Character) -> int:
	var damage := attack_power + randi() % 8           # 28 to 35
	target.take_damage(damage)
	add_rage(20)
	return damage


func special_move(target: Character) -> int:
	var damage := attack_power * 2 + randi() % 10      # 56 to 65
	target.take_damage(damage)
	rage = 0
	return damage


func add_rage(amount: int) -> void:
	rage = clampi(rage + amount, 0, MAX_RAGE)


func choose_attack_name() -> String:
	if rage >= RAGE_THRESHOLD:
		return "Abyssal Fury"
	return "Shadow Strike"


func get_class_name() -> String:
	return "Boss"


# ---------------------------- setup helpers ----------------------------

## The player's swing box can only hit bodies, so the boss needs a body shape.
## If you already added a CollisionShape2D in the editor, this does nothing.
func _ensure_body_shape() -> void:
	if not find_children("*", "CollisionShape2D", false, false).is_empty():
		return
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(10, 16)
	shape.shape = rect
	shape.position = Vector2(-1, -9)       # matches where your old killzone box sat
	add_child(shape)


## The "I can see you" box. Its MASK is layer 2 (the player layer).
func _build_target_area() -> void:
	target_area = get_node_or_null("TargetArea")
	if target_area == null:
		target_area = Area2D.new()
		target_area.name = "TargetArea"
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = detect_size
		shape.shape = rect
		shape.position = detect_offset
		target_area.add_child(shape)
		add_child(target_area)
	target_area.collision_layer = 0
	target_area.collision_mask = 0
	target_area.set_collision_mask_value(LAYER_PLAYER, true)
	target_area.monitoring = true


func _on_boss_died() -> void:
	remove_from_group("enemies")
	await get_tree().create_timer(1.5).timeout   # time for your death animation
	queue_free()
