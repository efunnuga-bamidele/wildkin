## The Voltara Arcade: a menu, three mini-games and the prize counter. Rules
## and scoring live in Arcade; this only draws and takes taps.
extends CanvasLayer

signal finished

const KinSprite := preload("res://scripts/ui/kin_sprite.gd")
const INK := Color("#2b2320")

var state: GameState
var rng := Rng.new(int(Time.get_ticks_usec()))
var _body: VBoxContainer
var _info: Label
var _mode := ""

# Kin Match
var _deck: Array = []
var _cards: Array[Button] = []
var _open: Array[int] = []
var _matched: Array[int] = []
var _moves := 0

# Spark Sprint
var _times: Array = []
var _lamp: ColorRect
var _lit_at := -1
var _light_in := 0.0

# Stack the Stones
var _stack_area: Control
var _stones: Array = []    ## [x, width] of each placed stone, bottom first
var _slider: ColorRect
var _slide_dir := 1.0
const STACK_W := 600.0
const STONE_H := 34.0


func _ready() -> void:
	layer = 60
	state = get_node("/root/Game").state
	var backdrop := TextureRect.new()
	backdrop.texture = preload("res://assets/areas/voltara_town.png")
	backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)
	var shade := ColorRect.new()
	shade.color = Color(0.08, 0.07, 0.16, 0.86)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 28)
	add_child(margin)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 14)
	margin.add_child(_body)
	_menu()


func _clear() -> void:
	_mode = ""
	for c in _body.get_children():
		c.queue_free()
	_cards.clear()


func _label(text: String, size: int = 26) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Color("#f4ead2"))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_body.add_child(l)
	return l


func _button(text: String, callback: Callable, parent: Node = null) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(300, 60)
	b.add_theme_font_size_override("font_size", 24)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.add_theme_color_override("font_color", INK)
	b.add_theme_color_override("font_hover_color", INK)
	b.add_theme_color_override("font_focus_color", INK)
	b.add_theme_color_override("font_pressed_color", INK)
	for st in [["normal", Color("#f4ead2")], ["hover", Color("#ffe9b0")], ["focus", Color("#ffe9b0")], ["pressed", Color("#e8c46c")]]:
		var box := StyleBoxFlat.new()
		box.bg_color = st[1]
		box.set_corner_radius_all(14)
		box.set_border_width_all(3)
		box.border_color = Color("#7fe3ff") if st[0] == "focus" else Color("#5b4a3a")
		b.add_theme_stylebox_override(st[0], box)
	b.pressed.connect(callback)
	(parent if parent else _body).add_child(b)
	return b


func _row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	_body.add_child(row)
	return row


func _menu() -> void:
	_clear()
	_label("Voltara Arcade", 40)
	_label("Tokens: %d" % Arcade.tokens(state), 24)
	var row := _row()
	for g in [["Kin Match", _start_match, "match"], ["Spark Sprint", _start_sprint, "sprint"], ["Stack the Stones", _start_stack, "stack"]]:
		var won: bool = state.story["flags"].get("arcade_won_" + g[2], false)
		_button(g[0] + ("  ★" if won else ""), g[1], row)
	var row2 := _row()
	_button("Prize Counter", _prizes, row2)
	_button("Leave", func(): finished.emit(), row2).grab_focus()


func _finish(game: String, won: bool, earned: int, summary: String) -> void:
	Arcade.record(state, game, won, earned)
	_clear()
	_label(summary, 30)
	_label(("You win!  " if won else "") + "+%d tokens" % earned, 28)
	_button("Back to the arcade", _menu).grab_focus()


# --- Kin Match -------------------------------------------------------------

func _start_match() -> void:
	_clear()
	_mode = "match"
	_deck = Arcade.match_deck(rng)
	_open.clear()
	_matched.clear()
	_moves = 0
	_label("Kin Match: find the six pairs", 30)
	_info = _label("Moves: 0", 22)
	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	var center := CenterContainer.new()
	center.add_child(grid)
	_body.add_child(center)
	for i in _deck.size():
		var b := Button.new()
		b.custom_minimum_size = Vector2(130, 130)
		b.expand_icon = true
		b.text = "?"
		b.add_theme_font_size_override("font_size", 40)
		b.pressed.connect(_flip.bind(i))
		grid.add_child(b)
		_cards.append(b)


func _show_card(i: int, face_up: bool) -> void:
	var b := _cards[i]
	if face_up:
		b.text = ""
		b.icon = load(KinSprite.species_art_path(str(_deck[i]), false))
	else:
		b.text = "?"
		b.icon = null


func _flip(i: int) -> void:
	if _matched.has(i) or _open.has(i) or _open.size() >= 2:
		return
	_open.append(i)
	_show_card(i, true)
	if _open.size() < 2:
		return
	_moves += 1
	_info.text = "Moves: %d" % _moves
	if _deck[_open[0]] == _deck[_open[1]]:
		_matched.append_array(_open)
		_open.clear()
		if _matched.size() == _deck.size():
			_finish("match", Arcade.match_won(_moves), Arcade.match_tokens(_moves), "All pairs found in %d moves." % _moves)
		return
	await get_tree().create_timer(0.7).timeout
	if _mode != "match":
		return
	for j in _open:
		_show_card(j, false)
	_open.clear()


# --- Spark Sprint ----------------------------------------------------------

func _start_sprint() -> void:
	_clear()
	_mode = "sprint"
	_times.clear()
	_label("Spark Sprint: tap ZAP! the moment the lamp lights", 30)
	_info = _label("Round 1 of %d" % Arcade.SPRINT_ROUNDS, 22)
	var center := CenterContainer.new()
	_lamp = ColorRect.new()
	_lamp.custom_minimum_size = Vector2(220, 220)
	center.add_child(_lamp)
	_body.add_child(center)
	_button("ZAP!", _zap).grab_focus()
	_next_round()


func _next_round() -> void:
	_lamp.color = Color("#3a3550")
	_lit_at = -1
	_light_in = rng.randf_range(1.0, 2.8)


func _zap() -> void:
	if _mode != "sprint":
		return
	var t := 1000
	if _lit_at >= 0:
		t = mini(1000, Time.get_ticks_msec() - _lit_at)
	_times.append(t)
	_info.text = ("Too early!" if _lit_at < 0 else "%d ms" % t) + "   •   Round %d of %d" % [mini(_times.size() + 1, Arcade.SPRINT_ROUNDS), Arcade.SPRINT_ROUNDS]
	if _times.size() >= Arcade.SPRINT_ROUNDS:
		_finish("sprint", Arcade.sprint_won(_times), Arcade.sprint_tokens(_times),
			"Average reaction: %d ms." % int(Arcade.sprint_average(_times)))
	else:
		_next_round()


# --- Stack the Stones ------------------------------------------------------

func _start_stack() -> void:
	_clear()
	_mode = "stack"
	_label("Stack the Stones: tap DROP to stack %d" % Arcade.STACK_GOAL, 30)
	_info = _label("Height: 0", 22)
	var center := CenterContainer.new()
	_stack_area = Control.new()
	_stack_area.custom_minimum_size = Vector2(STACK_W + 200, STONE_H * 11)
	center.add_child(_stack_area)
	_body.add_child(center)
	_stones = [[100.0, STACK_W * 0.5]]
	_draw_stone(_stones[0], 0)
	_slider = ColorRect.new()
	_slider.color = Color("#e0b85a")
	_stack_area.add_child(_slider)
	_place_slider()
	_button("DROP", _drop).grab_focus()


func _draw_stone(stone: Array, height: int) -> void:
	var r := ColorRect.new()
	r.color = Color("#8d8a9a").lerp(Color("#c9a97a"), float(height) / Arcade.STACK_GOAL)
	r.position = Vector2(stone[0], _stack_area.custom_minimum_size.y - STONE_H * (height + 1))
	r.size = Vector2(stone[1], STONE_H - 3)
	_stack_area.add_child(r)


func _place_slider() -> void:
	var top: Array = _stones.back()
	_slider.size = Vector2(top[1], STONE_H - 3)
	_slider.position = Vector2(0, _stack_area.custom_minimum_size.y - STONE_H * (_stones.size() + 1))


func _drop() -> void:
	if _mode != "stack":
		return
	var top: Array = _stones.back()
	var placed := Arcade.stack_overlap(top[0], top[1], _slider.position.x, _slider.size.x)
	var layers := _stones.size() - 1
	if placed[1] <= 4.0:
		_finish("stack", Arcade.stack_won(layers), Arcade.stack_tokens(layers), "Your tower reached %d stones." % layers)
		return
	_stones.append(placed)
	_draw_stone(placed, _stones.size() - 1)
	layers += 1
	_info.text = "Height: %d" % layers
	if layers >= Arcade.STACK_GOAL:
		_finish("stack", true, Arcade.stack_tokens(layers), "A perfect tower of %d stones!" % layers)
		return
	_place_slider()


func _process(delta: float) -> void:
	if _mode == "sprint" and _lit_at < 0:
		_light_in -= delta
		if _light_in <= 0.0:
			_lamp.color = Color("#7fe3ff")
			_lit_at = Time.get_ticks_msec()
	elif _mode == "stack" and is_instance_valid(_slider):
		var speed := 260.0 + 30.0 * _stones.size()
		_slider.position.x += _slide_dir * speed * delta
		var max_x := _stack_area.custom_minimum_size.x - _slider.size.x
		if _slider.position.x <= 0.0 or _slider.position.x >= max_x:
			_slider.position.x = clampf(_slider.position.x, 0.0, max_x)
			_slide_dir = -_slide_dir


# --- Prize Counter ---------------------------------------------------------

func _prizes() -> void:
	_clear()
	_label("Prize Counter", 36)
	_info = _label("Tokens: %d" % Arcade.tokens(state), 24)
	for id in Arcade.PRIZES:
		var p: Array = Arcade.PRIZES[id]
		var name := str(GameData.items[p[0]]["name"]) if GameData.items.has(p[0]) else str(p[0])
		_button("%s  •  %d tokens" % [name, p[2]], _buy.bind(id))
	_button("Back", _menu)


func _buy(id: String) -> void:
	if Arcade.buy(state, id):
		_info.text = "Tokens: %d   •   Enjoy your prize!" % Arcade.tokens(state)
	else:
		_info.text = "Tokens: %d   •   Not enough tokens yet." % Arcade.tokens(state)
