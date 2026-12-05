extends Area2D
## The exit door at the end of the level.
## It stays sealed until the Abyss King is defeated. Then walking into it ends the game.

const SEALED_TEXT := "The door is sealed. Defeat the Abyss King first!"

var _toast: Label
var _toast_time: float = 0.0
var _end_screen: ColorRect
var _finished: bool = false


func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS          # keeps working while the game is paused
    collision_layer = 0
    collision_mask = 0
    set_collision_mask_value(2, true)                # layer 2 = the player
    monitoring = true

    # a box around the door (skipped if you drew your own CollisionShape2D)
    if find_children("*", "CollisionShape2D", false, false).is_empty():
        var shape := CollisionShape2D.new()
        var rect := RectangleShape2D.new()
        rect.size = Vector2(28, 22)
        shape.shape = rect
        add_child(shape)

    body_entered.connect(_on_body_entered)
    _build_ui()


func _process(delta: float) -> void:
    if _toast_time > 0.0:
        _toast_time -= delta
        _toast.visible = _toast_time > 0.0


func _unhandled_input(event: InputEvent) -> void:
    if _finished and event is InputEventKey and event.pressed and event.keycode == KEY_R:
        get_tree().paused = false
        get_tree().reload_current_scene()            # play again


func _on_body_entered(body: Node2D) -> void:
    if _finished or not body is CharacterBody2D:
        return
    if _boss_alive():
        _toast.text = SEALED_TEXT
        _toast.visible = true
        _toast_time = 2.5
    else:
        _escape()


func _boss_alive() -> bool:
    # the Abyss King leaves the "enemies" group when he dies
    return not get_tree().get_nodes_in_group("enemies").is_empty()


func _escape() -> void:
    _finished = true
    _toast.visible = false
    _end_screen.visible = true
    get_tree().paused = true


func _build_ui() -> void:
    var layer := CanvasLayer.new()
    layer.layer = 150
    layer.process_mode = Node.PROCESS_MODE_ALWAYS
    add_child(layer)

    _toast = Label.new()
    _toast.text = SEALED_TEXT
    _toast.visible = false
    _toast.add_theme_font_size_override("font_size", 18)
    _toast.add_theme_color_override("font_color", Color(1.0, 0.85, 0.4))
    _toast.add_theme_color_override("font_outline_color", Color.BLACK)
    _toast.add_theme_constant_override("outline_size", 6)
    _toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    layer.add_child(_toast)
    _toast.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
    _toast.position.y = 90

    _end_screen = ColorRect.new()
    _end_screen.color = Color(0, 0, 0, 0.8)
    _end_screen.visible = false
    layer.add_child(_end_screen)
    _end_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

    var text := Label.new()
    text.text = "YOU ESCAPED THE ABYSS!\n\nThe Abyss King is defeated.\n\nPress R to play again"
    text.add_theme_font_size_override("font_size", 28)
    text.add_theme_color_override("font_color", Color(1.0, 0.85, 0.4))
    text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    _end_screen.add_child(text)
    text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
