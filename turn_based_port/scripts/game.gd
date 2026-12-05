extends Control
## C++ equivalent: Game.h / the Game half of implementation.cpp.
## Everything is drawn in _draw(), exactly like the SFML version draws in draw().
## Function names mirror the C++ ones (snake_case instead of camelCase).

const W := 1000.0
const H := 650.0
const MAX_LOG_LINES := 7

# ---- game state (private members in the C++ Game class) ----
var players: Array[Player] = []
var boss: Boss
var current_player_index: int = 0     # whose turn it is
var selected_player_index: int = -1   # which card the user clicked
var game_over: bool = false
var player_won: bool = false

var action_buttons: Array = []        # each: {"text", "action", "rect"}
var battle_log: Array[String] = []
var restart_rect := Rect2(400, 372, 200, 50)
var hover_action: String = ""

# ---- pixel art (your platformer's assets) ----
var tex_tileset: Texture2D
var frames_knight: Array[Texture2D] = []
var frames_priest1: Array[Texture2D] = []
var frames_priest2: Array[Texture2D] = []
var frames_vampire: Array[Texture2D] = []
var anim_time: float = 0.0


func _ready() -> void:
	randomize()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST   # crisp pixel art
	load_art()
	build_buttons()
	reset_game()


# =====================================================================
#  SETUP
# =====================================================================

func load_art() -> void:
	tex_tileset = _load_tex("res://assets/Dungeon_Tileset.png")
	frames_knight = _load_frames("res://assets/knight_%d.png", 0, 5)
	frames_priest1 = _load_frames("res://assets/mage_%d.png", 1, 4)
	frames_priest2 = _load_frames("res://assets/healer_%d.png", 1, 4)
	frames_vampire = _load_frames("res://assets/vampire_%d.png", 1, 4)


func _load_tex(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	return null


func _load_frames(pattern: String, first: int, last: int) -> Array[Texture2D]:
	var out: Array[Texture2D] = []
	for i in range(first, last + 1):
		var t := _load_tex(pattern % i)
		if t:
			out.append(t)
	return out


func _process(delta: float) -> void:
	anim_time += delta
	queue_redraw()      # keeps the idle animations moving


## C++: buildButtons()
func build_buttons() -> void:
	action_buttons.clear()
	var defs := [["Attack", "attack"], ["Special", "special"],
				 ["Defend", "defend"], ["Use Item", "item"]]
	for i in defs.size():
		action_buttons.append({
			"text": defs[i][0],
			"action": defs[i][1],
			"rect": Rect2(60 + i * 170, 372, 160, 50),
		})


## C++: resetGame()
func reset_game() -> void:
	players.clear()
	players.append(Warrior.new("Brakus"))
	players.append(Mage.new("Elyra"))
	players.append(Healer.new("Seraphine"))
	boss = Boss.new("Abyss King")
	battle_log.clear()
	game_over = false
	player_won = false
	selected_player_index = -1
	current_player_index = find_next_alive_player(0)
	add_log("The raid begins! Click %s to start." % players[current_player_index].character_name)


## C++: addLog() - keeps only the newest MAX_LOG_LINES messages (TODO 27)
func add_log(line: String) -> void:
	battle_log.append(line)
	while battle_log.size() > MAX_LOG_LINES:
		battle_log.pop_front()
	queue_redraw()


# =====================================================================
#  INPUT   (C++: processEvents / handleLeftClick)
# =====================================================================

func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var old := hover_action
		hover_action = ""
		for b in action_buttons:
			if point_in_rect(event.position, b["rect"]):
				hover_action = b["action"]
		if game_over and point_in_rect(event.position, restart_rect):
			hover_action = "restart"
		if old != hover_action:
			queue_redraw()
	elif event is InputEventMouseButton and event.pressed \
			and event.button_index == MOUSE_BUTTON_LEFT:
		handle_left_click(event.position)


func handle_left_click(mouse_pos: Vector2) -> void:
	if game_over:
		if point_in_rect(mouse_pos, restart_rect):
			reset_game()
		return

	# 1) did we click a hero card?
	for i in players.size():
		if point_in_rect(mouse_pos, card_rect(i)):
			if not players[i].is_alive():
				add_log("%s has fallen and cannot be selected." % players[i].character_name)
				return
			selected_player_index = i
			if i == current_player_index:
				add_log("%s is ready. Choose an action." % players[i].character_name)
			else:
				add_log("It is not %s's turn. Waiting for %s." % [
					players[i].character_name, players[current_player_index].character_name])
			return

	# 2) did we click an action button?
	for b in action_buttons:
		if point_in_rect(mouse_pos, b["rect"]):
			perform_action(b["action"])
			return


# =====================================================================
#  GAME LOGIC
# =====================================================================

## C++: performAction(action)
func perform_action(action: String) -> void:
	# --- turn validation ---
	if selected_player_index == -1:
		add_log("Click a living hero card first.")
		return
	if selected_player_index != current_player_index:
		add_log("Wrong hero! It is %s's turn." % players[current_player_index].character_name)
		return

	var p: Player = players[current_player_index]
	var boss_hp_before := boss.health
	var my_hp_before := p.health
	var turn_used := false

	match action:
		"attack":
			p.basic_attack(boss)
			add_log("%s attacks the %s for %d damage!" % [
				p.character_name, boss.character_name, boss_hp_before - boss.health])
			turn_used = true

		"special":
			if p.special_move(boss) == -1:
				add_log("%s needs %d energy for the special (has %d)." % [
					p.character_name, p.special_cost, p.energy])
			else:
				if p is Healer:
					add_log("%s uses Holy Light and restores %d HP!" % [
						p.character_name, p.health - my_hp_before])
				else:
					add_log("%s uses a SPECIAL on the %s for %d damage!" % [
						p.character_name, boss.character_name, boss_hp_before - boss.health])
				turn_used = true

		"defend":
			p.set_defending(true)
			p.add_energy(10)
			add_log("%s defends and will take half damage. (+10 energy)" % p.character_name)
			turn_used = true

		"item":
			if p.use_potion():
				add_log("%s drinks a potion and heals %d HP. (%d left)" % [
					p.character_name, p.health - my_hp_before, p.get_potions()])
				turn_used = true
			else:
				add_log("%s has no potions left!" % p.character_name)

	# victory check happens right after the hero acts
	if not boss.is_alive():
		game_over = true
		player_won = true
		add_log("The Abyss King has fallen. VICTORY!")
		queue_redraw()
		return

	if turn_used:
		end_turn_if_needed()
	queue_redraw()


## C++: endTurnIfNeeded()
func end_turn_if_needed() -> void:
	selected_player_index = -1
	var next_index := find_next_alive_player(current_player_index + 1)
	if next_index != -1:
		current_player_index = next_index
		add_log("%s's turn." % players[next_index].character_name)
		return

	# everyone has acted -> boss attacks, then a new round starts
	boss_turn()
	if all_players_defeated():
		game_over = true
		player_won = false
		add_log("All heroes have fallen. DEFEAT.")
		return
	current_player_index = find_next_alive_player(0)
	add_log("--- New round: %s's turn ---" % players[current_player_index].character_name)


## C++: bossTurn() - target selection + rage-based attack
func boss_turn() -> void:
	var alive: Array[Player] = []
	for p in players:
		if p.is_alive():
			alive.append(p)
	if alive.is_empty():
		return

	# Calm boss picks randomly; an angry boss goes for the weakest hero.
	var target: Player = alive[randi() % alive.size()]
	if boss.get_rage() >= Boss.RAGE_THRESHOLD:
		for p in alive:
			if p.health < target.health:
				target = p

	var attack_name := boss.choose_attack_name()   # read BEFORE attacking
	var hp_before := target.health
	if boss.get_rage() >= Boss.RAGE_THRESHOLD:
		boss.special_move(target)
	else:
		boss.basic_attack(target)

	add_log("%s uses %s on %s for %d damage!" % [
		boss.character_name, attack_name, target.character_name, hp_before - target.health])
	if not target.is_alive():
		add_log("%s has been defeated!" % target.character_name)


## C++: findNextAlivePlayer(startIndex) - returns -1 if none
func find_next_alive_player(start_index: int) -> int:
	for i in range(start_index, players.size()):
		if players[i].is_alive():
			return i
	return -1


## C++: allPlayersDefeated()
func all_players_defeated() -> bool:
	for p in players:
		if p.is_alive():
			return false
	return true


## C++: pointInRect(point, rect)  (TODO 31)
func point_in_rect(point: Vector2, rect: Rect2) -> bool:
	return point.x >= rect.position.x and point.x <= rect.position.x + rect.size.x \
		and point.y >= rect.position.y and point.y <= rect.position.y + rect.size.y


# =====================================================================
#  DRAWING   (C++: draw, drawBackground, drawTitle, ...)
# =====================================================================

func card_rect(i: int) -> Rect2:
	return Rect2(60 + i * 300, 198, 280, 150)


func _draw() -> void:
	draw_background()
	draw_title()
	draw_boss()
	draw_players()
	draw_buttons()
	draw_log()
	draw_status_bar()


func draw_background() -> void:
	draw_rect(Rect2(0, 0, W, H), Color(0.08, 0.06, 0.12))
	if tex_tileset == null:
		return
	# tile the dungeon brick wall over the whole window (same tileset as the platformer)
	var wall := Rect2(112, 16, 16, 16)
	for ty in range(0, int(H / 48.0) + 1):
		for tx in range(0, int(W / 48.0) + 1):
			draw_texture_rect_region(tex_tileset, Rect2(tx * 48, ty * 48, 48, 48), wall)
	# wooden floor strip under the heroes
	var floor_tile := Rect2(16, 80, 16, 16)
	for tx in range(0, int(W / 48.0) + 1):
		draw_texture_rect_region(tex_tileset, Rect2(tx * 48, 352, 48, 48), floor_tile)
	# animated torches either side of the boss
	var tf := int(anim_time * 6.0) % 2
	var torch := Rect2(tf * 16, 144, 16, 16)
	draw_texture_rect_region(tex_tileset, Rect2(250, 70, 48, 48), torch)
	draw_texture_rect_region(tex_tileset, Rect2(702, 70, 48, 48), torch)
	# dark veil so the text stays readable
	draw_rect(Rect2(0, 0, W, H), Color(0, 0, 0, 0.35))


func draw_title() -> void:
	draw_centered_text("RAID OF THE ABYSS KING", 30, Vector2(500, 28), Color(0.95, 0.82, 0.45))


func pick_frame(frames: Array[Texture2D]) -> Texture2D:
	if frames.is_empty():
		return null
	return frames[int(anim_time * 8.0) % frames.size()]


func draw_sprite(frames: Array[Texture2D], rect: Rect2, tint: Color = Color.WHITE) -> void:
	var t := pick_frame(frames)
	if t:
		draw_texture_rect(t, rect, false, tint)


func hero_frames(p: Player) -> Array[Texture2D]:
	if p is Warrior:
		return frames_knight
	if p is Mage:
		return frames_priest1
	return frames_priest2


func draw_boss() -> void:
	var r := Rect2(330, 50, 340, 135)
	draw_rect(r, Color(0.22, 0.06, 0.10, 0.88))
	draw_rect(r, Color(0.85, 0.25, 0.35), false, 3.0)
	var tint := Color.WHITE
	if boss.get_rage() >= Boss.RAGE_THRESHOLD:
		tint = Color(1.0, 0.55, 0.55)            # angry boss glows red
	if not boss.is_alive():
		tint = Color(0.3, 0.3, 0.3)
	draw_sprite(frames_vampire, Rect2(340, 70, 96, 96), tint)
	var cx := 555.0
	draw_centered_text(boss.character_name.to_upper(), 20, Vector2(cx, 70), Color.WHITE)
	draw_bar(Rect2(450, 88, 205, 18), float(boss.health) / boss.max_health, Color(0.8, 0.15, 0.15))
	draw_centered_text("HP %d / %d" % [boss.health, boss.max_health], 14, Vector2(cx, 97), Color.WHITE)
	draw_bar(Rect2(450, 114, 205, 14), float(boss.get_rage()) / Boss.MAX_RAGE, Color(0.7, 0.3, 0.9))
	draw_centered_text("Rage %d / %d" % [boss.get_rage(), Boss.MAX_RAGE], 12, Vector2(cx, 121), Color.WHITE)
	var mood := "ENRAGED!" if boss.get_rage() >= Boss.RAGE_THRESHOLD else "Calm"
	draw_centered_text("Next: %s (%s)" % [boss.choose_attack_name(), mood], 13,
		Vector2(cx, 152), Color(1, 0.85, 0.6))


func draw_players() -> void:
	for i in players.size():
		var p := players[i]
		var r := card_rect(i)
		var fill := Color(0.08, 0.08, 0.20, 0.88) if p.is_alive() else Color(0.12, 0.12, 0.12, 0.9)
		draw_rect(r, fill)

		# outline: gold = whose turn, grey = fallen (TODO 29), selected gets an inner cyan frame
		if not game_over and i == current_player_index:
			draw_rect(r, Color(1.0, 0.84, 0.0), false, 5.0)
		elif p.is_alive():
			draw_rect(r, Color.WHITE, false, 2.0)
		else:
			draw_rect(r, Color(0.47, 0.47, 0.47), false, 2.0)
		if i == selected_player_index and p.is_alive():
			draw_rect(r.grow(-6), Color(0.4, 0.8, 1.0), false, 2.0)

		var cx := r.position.x + r.size.x / 2.0
		draw_centered_text(p.character_name, 20, Vector2(cx, r.position.y + 18), Color.WHITE)
		draw_centered_text(p.get_class_name() + (" (DEFENDING)" if p.is_defending() else ""),
			14, Vector2(cx, r.position.y + 38), Color(0.75, 0.85, 1.0))

		# the hero sprite hops up and down when it is their turn
		var hop := 0.0
		if not game_over and i == current_player_index and p.is_alive():
			hop = absf(sin(anim_time * 4.0)) * 6.0
		var tint := Color.WHITE if p.is_alive() else Color(0.35, 0.35, 0.35)
		draw_sprite(hero_frames(p), Rect2(r.position.x + 12, r.position.y + 54 - hop, 64, 64), tint)

		var bx := r.position.x + 90
		draw_bar(Rect2(bx, r.position.y + 58, 178, 16), float(p.health) / p.max_health, Color(0.2, 0.75, 0.3))
		draw_centered_text("HP %d / %d" % [p.health, p.max_health], 13, Vector2(bx + 89, r.position.y + 66), Color.WHITE)
		draw_bar(Rect2(bx, r.position.y + 82, 178, 12), float(p.energy) / Character.MAX_ENERGY, Color(0.25, 0.5, 0.95))
		draw_centered_text("Energy %d" % p.energy, 12, Vector2(bx + 89, r.position.y + 88), Color.WHITE)
		draw_centered_text("Potions %d   Special %d" % [p.get_potions(), p.special_cost],
			12, Vector2(bx + 89, r.position.y + 112), Color(0.9, 0.9, 0.7))
		if not p.is_alive():
			draw_centered_text("DEFEATED", 22, Vector2(cx, r.position.y + 135), Color(0.9, 0.3, 0.3))


func draw_buttons() -> void:
	if game_over:
		var col := Color(0.2, 0.6, 0.3) if hover_action != "restart" else Color(0.3, 0.8, 0.4)
		draw_rect(restart_rect, col)
		draw_rect(restart_rect, Color.WHITE, false, 2.0)
		draw_centered_text("Restart", 20, restart_rect.get_center(), Color.WHITE)
		return
	for b in action_buttons:
		var r: Rect2 = b["rect"]
		var col := Color(0.25, 0.25, 0.4) if hover_action != b["action"] else Color(0.4, 0.4, 0.65)
		draw_rect(r, col)
		draw_rect(r, Color.WHITE, false, 2.0)
		draw_centered_text(b["text"], 18, r.get_center(), Color.WHITE)


func draw_log() -> void:
	var panel := Rect2(60, 440, 880, 150)
	draw_rect(panel, Color(0.05, 0.05, 0.08))
	draw_rect(panel, Color(0.5, 0.5, 0.6), false, 2.0)
	for i in battle_log.size():
		draw_string(ThemeDB.fallback_font, Vector2(72, 462 + i * 20), battle_log[i],
			HORIZONTAL_ALIGNMENT_LEFT, 856, 15, Color(0.9, 0.9, 0.9))


## TODO 28: show whose turn it is, or Victory / Defeat
func draw_status_bar() -> void:
	draw_rect(Rect2(0, 605, W, 45), Color(0.1, 0.1, 0.16))
	if game_over:
		if player_won:
			draw_centered_text("VICTORY!", 26, Vector2(500, 628), Color(0.35, 0.9, 0.47))
		else:
			draw_centered_text("DEFEAT", 26, Vector2(500, 628), Color(0.94, 0.31, 0.31))
	else:
		var cur := players[current_player_index]
		draw_centered_text("Turn: %s (%s)" % [cur.character_name, cur.get_class_name()],
			22, Vector2(500, 628), Color(1.0, 0.84, 0.0))


## C++: drawCenteredText(text, size, center, color)  (TODO 30)
func draw_centered_text(text: String, size: int, center: Vector2, color: Color) -> void:
	var font := ThemeDB.fallback_font
	var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size)
	var baseline := center.y + (font.get_ascent(size) - font.get_descent(size)) / 2.0
	draw_string(font, Vector2(center.x - text_size.x / 2.0, baseline), text,
		HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


## helper: a filled bar with a dark background
func draw_bar(r: Rect2, fraction: float, color: Color) -> void:
	draw_rect(r, Color(0.0, 0.0, 0.0, 0.6))
	draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(fraction, 0.0, 1.0), r.size.y)), color)
	draw_rect(r, Color(1, 1, 1, 0.5), false, 1.0)
