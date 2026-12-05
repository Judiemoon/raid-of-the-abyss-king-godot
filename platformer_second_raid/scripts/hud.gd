extends CanvasLayer
## Tiny on-screen display. Add a CanvasLayer to game.tscn and attach this script.
## It builds its own Label, so there is nothing else to set up.

var label: Label


func _ready() -> void:
	label = Label.new()
	label.position = Vector2(10, 8)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 4)
	add_child(label)


func _process(_delta: float) -> void:
	var player := get_tree().get_first_node_in_group("players") as Player
	var boss := get_tree().get_first_node_in_group("enemies") as Boss

	var text := ""
	if player:
		text += "HP %d/%d   Energy %d   Potions %d\n" % [
			player.health, player.max_health, player.energy, player.potions]
	if boss:
		text += "%s  HP %d/%d   Rage %d (next: %s)\n" % [
			boss.character_name, boss.health, boss.max_health, boss.rage, boss.choose_attack_name()]
	elif get_tree().get_nodes_in_group("enemies").is_empty():
		text += "The Abyss King has fallen!\n"
	text += "J attack   K special   L guard   H potion"
	label.text = text
