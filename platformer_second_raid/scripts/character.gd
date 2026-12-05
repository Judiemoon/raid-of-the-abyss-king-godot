class_name Character
extends CharacterBody2D
## Base class (the abstract Character from the C++ project).
## Shared stats + rules (damage, heal, energy, defend) + animation helpers.
##
## Physics layers used by the whole game:
##   Layer 2 = the player      (your player.tscn is already on layer 2)
##   Layer 3 = enemies / boss

# Signals: your animation or sound code can listen to these.
signal health_changed(current: int, maximum: int)
signal damaged(amount: int)
signal healed(amount: int)
signal attacked(attack_kind: String)   # "basic" or "special"
signal died

const LAYER_PLAYER := 2
const LAYER_ENEMY := 3
const MAX_ENERGY := 100

@export var character_name: String = "Character"
@export var max_health: int = 100
@export var attack_power: int = 10

var health: int
var energy: int = MAX_ENERGY
var defending: bool = false

var _action_playing: bool = false   # true while attack / hurt / death is playing

@onready var sprite: AnimatedSprite2D = get_node_or_null("AnimatedSprite2D")


func _ready() -> void:
    health = max_health                    # children set max_health in _init(), so it is final here
    health_changed.emit(health, max_health)

    # Animations play themselves when the matching signal fires.
    damaged.connect(_on_damaged)
    attacked.connect(_on_attacked)
    died.connect(_on_died_animation)
    if sprite:
        sprite.animation_finished.connect(_on_animation_finished)
        play_loop(_idle_name())


# ----------------------------- rules -----------------------------

func is_alive() -> bool:
    return health > 0


## Returns the damage actually taken (after defending, and after the hp floor).
func take_damage(amount: int) -> int:
    amount = maxi(amount, 0)
    if defending:
        amount = int(amount * 0.5)         # defend halves the hit
    var before := health
    health = maxi(health - amount, 0)      # never below zero
    defending = false                      # defend only blocks ONE hit

    var lost := before - health
    damaged.emit(lost)
    health_changed.emit(health, max_health)
    if before > 0 and health == 0:
        died.emit()
    return lost


## Returns the amount actually healed (after the maxHealth cap).
func heal(amount: int) -> int:
    amount = maxi(amount, 0)
    var before := health
    health = mini(health + amount, max_health)
    var gained := health - before
    healed.emit(gained)
    health_changed.emit(health, max_health)
    return gained


func add_energy(amount: int) -> void:
    energy = mini(energy + amount, MAX_ENERGY)


## GDScript has no try/throw like C++, so this returns false if we can't pay.
func consume_energy(amount: int) -> bool:
    if energy < amount:
        return false
    energy -= amount
    return true


## "Pure virtual" in C++. GDScript has no abstract keyword, so children override these.
func basic_attack(_target: Character) -> int:
    push_error("basic_attack() must be overridden by the child class")
    return 0


## Returns -1 when the move failed (for example: not enough energy).
func special_move(_target: Character) -> int:
    push_error("special_move() must be overridden by the child class")
    return -1


func get_class_name() -> String:
    return "Character"


# ----------------------------- animation helpers -----------------------------
# Animation names the scripts look for (all optional; missing ones are skipped):
#   idle (or "default"), run / movement, attack, special, take_damage, death

func has_anim(anim_name: String) -> bool:
    return sprite != null and sprite.sprite_frames != null and sprite.sprite_frames.has_animation(anim_name)


func _idle_name() -> String:
    return "idle" if has_anim("idle") else "default"


## One-shot animation (attack, hurt, death). Make sure Loop is OFF for these in SpriteFrames.
func play_action(anim_name: String) -> void:
    if not has_anim(anim_name):
        return
    if sprite.sprite_frames.get_animation_loop(anim_name):
        push_warning("Animation '%s' is set to Loop. Turn Loop off so it can finish." % anim_name)
    else:
        _action_playing = true
    sprite.play(anim_name)


## Looping animation (idle, run). Ignored while an action animation is playing.
func play_loop(anim_name: String) -> void:
    if _action_playing or not has_anim(anim_name):
        return
    if sprite.animation != anim_name or not sprite.is_playing():
        sprite.play(anim_name)


func _on_animation_finished() -> void:
    if sprite.animation == "death":
        return                                  # stay on the last frame
    _action_playing = false
    play_loop(_idle_name())


func _on_damaged(amount: int) -> void:
    if amount > 0 and is_alive():
        play_action("take_damage")


func _on_attacked(kind: String) -> void:
    if kind == "special" and has_anim("special"):
        play_action("special")
    else:
        play_action("attack")


func _on_died_animation() -> void:
    play_action("death")
