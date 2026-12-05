class_name Player
extends Character
## The playable hero in the platformer: your original movement code + the combat rules.
##
## Controls:  A / D or Left / Right arrow keys = move
##            W or Up arrow key = jump
##            J = attack        K = special (costs energy)
##            L = guard (halves the next hit)     H = drink potion

const SPEED := 130.0
const JUMP_VELOCITY := -300.0

const ATTACK_COOLDOWN := 0.5
const SPECIAL_COOLDOWN := 1.0
const GUARD_TIME := 1.0         # how long a guard stays up
const GUARD_COOLDOWN := 2.0
const INVULN_TIME := 0.4        # short "can't be hit" window after taking damage
const ENERGY_REGEN := 6.0       # energy per second (the C++ game gave energy per turn)
const POTION_HEAL := 40

@export var potions: int = 2

var facing: int = 1             # 1 = right, -1 = left
var attack_area: Area2D

var _attack_cd: float = 0.0
var _guard_left: float = 0.0
var _guard_cd: float = 0.0
var _invuln: float = 0.0
var _energy_buffer: float = 0.0


func _ready() -> void:
    super._ready()
    # Make sure we are on layer 2 (your scene already is). We do NOT add layer 3 to
    # our mask on purpose: that would make the boss a solid wall we bump into.
    set_collision_layer_value(LAYER_PLAYER, true)
    add_to_group("players")

    _setup_movement_actions()
    _ensure_action("attack", KEY_J)
    _ensure_action("special", KEY_K)
    _ensure_action("guard", KEY_L)
    _ensure_action("potion", KEY_H)
    _build_attack_area()
    died.connect(_on_player_died)


func _physics_process(delta: float) -> void:
    if not is_alive():
        return

    # ---- timers ----
    _attack_cd = maxf(_attack_cd - delta, 0.0)
    _guard_cd = maxf(_guard_cd - delta, 0.0)
    _invuln = maxf(_invuln - delta, 0.0)
    if _guard_left > 0.0:
        _guard_left -= delta
        if _guard_left <= 0.0:
            defending = false
    _energy_buffer += ENERGY_REGEN * delta
    if _energy_buffer >= 1.0:
        add_energy(int(_energy_buffer))
        _energy_buffer -= int(_energy_buffer)

    # ---- movement (your original code) ----
    if not is_on_floor():
        velocity += get_gravity() * delta

    if Input.is_action_just_pressed("jump") and is_on_floor():
        velocity.y = JUMP_VELOCITY

    var direction := Input.get_axis("move_left", "move_right")
    if direction != 0.0:
        facing = 1 if direction > 0.0 else -1
        velocity.x = direction * SPEED
        if sprite:
            sprite.flip_h = facing < 0           # assumes the art faces RIGHT
        if attack_area:
            attack_area.scale.x = facing         # swing box follows where we face
    else:
        velocity.x = move_toward(velocity.x, 0, SPEED)

    move_and_slide()

    # ---- animation (only if you made these animations) ----
    if direction != 0.0 and has_anim("run"):
        play_loop("run")
    else:
        play_loop(_idle_name())

    # ---- combat input ----
    if Input.is_action_just_pressed("attack"):
        _try_attack()
    if Input.is_action_just_pressed("special"):
        _try_special()
    if Input.is_action_just_pressed("guard"):
        _try_guard()
    if Input.is_action_just_pressed("potion"):
        _try_potion()


# ----------------------------- combat -----------------------------

func _try_attack() -> void:
    if _attack_cd > 0.0:
        return
    _attack_cd = ATTACK_COOLDOWN
    var target := _nearest_enemy()
    if target == null:
        attacked.emit("basic")          # swing and miss
    else:
        var dmg := basic_attack(target)  # each hero class runs ITS OWN version (polymorphism)
        print("%s hits %s for %d" % [character_name, target.character_name, dmg])


func _try_special() -> void:
    if _attack_cd > 0.0:
        return
    var target := _nearest_enemy()
    if target == null:
        return                          # don't waste energy on a miss
    var result := special_move(target)
    if result < 0:
        print("Not enough energy for the special.")
        return
    _attack_cd = SPECIAL_COOLDOWN
    print("%s special hits %s for %d" % [character_name, target.character_name, result])


func _try_guard() -> void:
    if _guard_cd > 0.0:
        return
    defending = true
    _guard_left = GUARD_TIME
    _guard_cd = GUARD_COOLDOWN
    add_energy(10)


func _try_potion() -> void:
    var healed_amount := use_potion()
    if healed_amount < 0:
        print("No potions left.")
    else:
        print("%s drinks a potion (+%d HP)" % [character_name, healed_amount])


## Closest living enemy inside the swing box (the box only sees layer 3).
func _nearest_enemy() -> Character:
    if attack_area == null:
        return null
    var best: Character = null
    var best_dist := INF
    for body in attack_area.get_overlapping_bodies():
        if body is Character and body != self and body.is_alive():
            var d := global_position.distance_to(body.global_position)
            if d < best_dist:
                best_dist = d
                best = body
    return best


## Brief invulnerability, so one overlap can't drain all the health in a few frames.
func take_damage(amount: int) -> int:
    if _invuln > 0.0:
        return 0
    var lost := super.take_damage(amount)
    _invuln = INVULN_TIME
    return lost


## Returns the HP actually healed, or -1 if there are no potions.
func use_potion() -> int:
    if potions <= 0:
        return -1
    potions -= 1
    return heal(POTION_HEAL)


func add_potion(amount: int = 1) -> void:
    potions += amount


# GDScript can't overload operators like C++ (+=, ==, <<), so normal functions do the same jobs:

## C++ operator+=  ->  add_hp(10)
func add_hp(amount: int) -> Player:
    heal(amount)
    return self


## C++ operator==  ->  a.is_same_player(b)
func is_same_player(other: Player) -> bool:
    return character_name == other.character_name and get_class_name() == other.get_class_name()


## C++ operator<<  ->  print(player) calls this automatically
func _to_string() -> String:
    return "%s(%s) HP: %d" % [get_class_name(), character_name, health]


# ----------------------------- setup helpers -----------------------------

## Movement keys: WASD + arrow keys (keyboard only). Our own action names are used,
## so Space and Enter no longer move or jump the character.
func _setup_movement_actions() -> void:
    _bind_movement("move_left", [KEY_A, KEY_LEFT])
    _bind_movement("move_right", [KEY_D, KEY_RIGHT])
    _bind_movement("jump", [KEY_W, KEY_UP])


func _bind_movement(action_name: String, keys: Array) -> void:
    if InputMap.has_action(action_name):
        InputMap.erase_action(action_name)      # start clean so old bindings can't linger
    InputMap.add_action(action_name)
    for k in keys:
        var ev := InputEventKey.new()
        ev.physical_keycode = k
        InputMap.action_add_event(action_name, ev)


## Creates the keys in code, so you don't have to open Project Settings > Input Map.
func _ensure_action(action_name: String, key: Key) -> void:
    if InputMap.has_action(action_name):
        return
    InputMap.add_action(action_name)
    var ev := InputEventKey.new()
    ev.physical_keycode = key
    InputMap.action_add_event(action_name, ev)


## The invisible swing box in front of the hero. Its MASK is layer 3 (enemies).
func _build_attack_area() -> void:
    attack_area = Area2D.new()
    attack_area.name = "AttackArea"
    attack_area.collision_layer = 0
    attack_area.collision_mask = 0
    attack_area.set_collision_mask_value(LAYER_ENEMY, true)

    var shape := CollisionShape2D.new()
    var rect := RectangleShape2D.new()
    rect.size = Vector2(26, 16)
    shape.shape = rect
    shape.position = Vector2(17, -6)     # in front of the knight; tweak if it looks off
    attack_area.add_child(shape)
    add_child(attack_area)


func _on_player_died() -> void:
    # same idea as your killzone: slow motion, short wait, restart the level
    Engine.time_scale = 0.5
    await get_tree().create_timer(0.6).timeout
    Engine.time_scale = 1.0
    get_tree().reload_current_scene()
