## On-screen battle. Plays BattleEngine events in order with tweens and turns
## mouse, touch and keyboard input into engine actions. Call setup(config)
## (in the tree or not; outside it nothing animates).
## With battle_animations off, or under a headless display server, nothing
## waits on a timer, so a test can drive a whole battle through the public
## handlers below.
extends Control

signal finished(result: Dictionary)
signal keeper_kin_seen(species_id: String)
signal _advanced
signal _chosen(value: int)

const KinSprite := preload("res://scripts/ui/kin_sprite.gd")
const KinCard := preload("res://scripts/ui/kin_card.gd")
const BattleFX := preload("res://scripts/ui/battle_fx.gd")
const P := BattleEngine.PLAYER
const E := BattleEngine.ENEMY
const PANEL_H := 180.0
const PLAYER_SIZE := 340.0
const ENEMY_SIZE := 230.0
## Ground patches in the background image, as fractions of its size.
const PLAYER_PATCH := Vector2(0.273, 0.60)
const ENEMY_PATCH := Vector2(0.738, 0.40)
## Optional per-background painting and platform spots (fractions of the image).
const BG_TABLE := "res://data/battle_backgrounds.json"
const TEXT_CPS := 70.0
const MAJOR_STATUSES := ["scorch", "blight", "drowse", "chill", "jolt"]
const STAT_NAMES := {"atk": "Attack", "def": "Defense", "foc": "Focus", "res": "Resolve",
	"spd": "Speed", "acc": "accuracy", "eva": "evasion"}
const WEATHER_START := {"sun": "The sunlight turned harsh!", "rain": "It started to rain!",
	"snow": "It started to snow!", "wind": "A strong wind began to blow!",
	"storm": "A thunderstorm rolled in!", "fog": "A thick fog rolled in!"}
const WEATHER_END := {"sun": "The sunlight faded.", "rain": "The rain stopped.", "snow": "The snow stopped.",
	"wind": "The wind died down.", "storm": "The storm passed.", "fog": "The fog lifted."}
## Status-move effects that play as an aura on the user, not a projectile.
## Button state -> how far the element colour is darkened for its fill.
const MOVE_BOX_DARKEN := {"normal": 0.62, "hover": 0.5, "pressed": 0.72, "disabled": 0.82}
const SELF_KINDS := ["heal", "rest", "root_heal", "guard", "weather"]
const CONFIRM_KEYS := [KEY_Z, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]
const BACK_KEYS := [KEY_X, KEY_ESCAPE, KEY_BACKSPACE]
const DIR_KEYS := {KEY_UP: SIDE_TOP, KEY_W: SIDE_TOP, KEY_DOWN: SIDE_BOTTOM, KEY_S: SIDE_BOTTOM,
	KEY_LEFT: SIDE_LEFT, KEY_A: SIDE_LEFT, KEY_RIGHT: SIDE_RIGHT, KEY_D: SIDE_RIGHT}

@export var battle_animations := true

## idle, busy, message, command, fight, bag, kin, forced_kin, target, target_move, learn, done
var state := "idle"
var engine: BattleEngine
var config := {}
var bag: Bag
var _wild := true
var _kin_on: Array = [null, null]     ## kin currently drawn on each side
var _shown := {}                       ## Kin -> {hp, max_hp, level, xp, status} as displayed
var _seen_eff := {}                    ## "MoveElement>TargetElement" -> multiplier
var _pending_item := ""
var _pending_target := -1
var _evolve_ready: Array = []
var _typing := false
var _chars := 0.0

var _bg: TextureRect
var _patches: Array = [PLAYER_PATCH, ENEMY_PATCH]
var _bg_fallback: ColorRect
var _sprites: Array = []
var _cards: Array = []
var _portrait: TextureRect
var _msg_panel: PanelContainer
var _msg: Label
var _arrow: Label
var _commands: GridContainer
var _cmd_buttons := {}
var _moves_panel: PanelContainer
var _move_buttons: Array = []
var _list_panel: PanelContainer
var _list_title: Label
var _list_box: VBoxContainer
var _list_back: Button
var _fx_layer: Control
var _flash_rect: ColorRect


func _ready() -> void:
	_ensure_built()


func _ensure_built() -> void:
	if _commands != null:
		return
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	gui_input.connect(_on_tap)
	theme = _make_theme()
	_build()
	resized.connect(_layout)


## config: player_party, enemy_party (Party), kind ("wild"|"keeper"), ai_tier,
## background, weather, keeper_name, keeper_portrait, bag, rng_seed, level_cap,
## is_night, in_cave, share_xp, seen_counts ({species_id: count}).
func setup(p_config: Dictionary) -> void:
	_ensure_built()
	config = p_config
	_wild = config.get("kind", "wild") == "wild"
	bag = config.get("bag", null)
	var player: Party = config["player_party"]
	var enemy: Party = config["enemy_party"]
	var seen: Dictionary = config.get("seen_counts", {})
	var options := {"kind": config.get("kind", "wild"), "ai_tier": int(config.get("ai_tier", 0)),
		"weather": config.get("weather", ""), "is_night": config.get("is_night", false),
		"in_cave": config.get("in_cave", false), "bag": bag,
		"seen_count": int(seen.get(enemy.members[0].species_id, 0)),
		"share_xp": bool(config.get("share_xp", true)),
		"level_cap": int(config.get("level_cap", Progression.MAX_LEVEL))}
	for k in player.members + enemy.members:
		_shown[k] = _snapshot(k)
	engine = BattleEngine.new()
	var seed_value: int = int(config.get("rng_seed", randi()))
	engine.start(player.members, enemy.members, Rng.new(seed_value), options)
	_set_background(config.get("background", ""))
	for c in _cards:
		c.animate = _anim_on()
	for s in _sprites:
		s.bob_enabled = _anim_on()
	_layout()
	_run_intro()


# --- public action handlers (buttons, keys and tests call these) ---------

func confirm() -> void:
	if state != "message":
		return
	if _typing:
		_finish_typing()
		return
	_advanced.emit()


func back() -> void:
	match state:
		"fight", "bag", "kin":
			_show_command()
		"target":
			open_bag()
		"target_move":
			_open_target(_pending_item)
		"learn":
			_chosen.emit(-1)


func open_fight() -> void:
	if state != "command":
		return
	var kin: Kin = _kin_on[P]
	if AI.usable_moves(kin).is_empty():
		_submit({"type": "move", "index": -1})
		return
	state = "fight"
	_hide_menus()
	_msg.visible = false
	_moves_panel.visible = true
	for i in 4:
		_fill_move_button(_move_buttons[i], kin, i)
	_focus(_move_buttons[0])


func choose_move(index: int) -> void:
	if state == "fight":
		_submit({"type": "move", "index": index})


func open_bag() -> void:
	if state not in ["command", "target"]:
		return
	state = "bag"
	var entries: Array = []
	var pockets := ["charm", "care"] if _wild else ["care"]
	for pocket in pockets:
		if bag == null:
			break
		var ids: Array = bag.items_in(pocket)
		ids.sort()
		for id in ids:
			var item := GameData.item(id)
			entries.append([("%s   x%d" % [item["name"], bag.count(id)]), select_item.bind(id), true])
	if entries.is_empty():
		entries.append(["(Nothing usable)", func(): pass, false])
	_open_list("Bag", entries, true)


func select_item(id: String) -> void:
	if state != "bag":
		return
	if GameData.item(id)["pocket"] == "charm":
		_submit({"type": "item", "item": id})
	else:
		_open_target(id)


func open_kin() -> void:
	if state != "command":
		return
	state = "kin"
	_open_party_list("Choose a kin to send out", true)


## Party slot pressed in the kin menu, the forced choice or an item target.
func choose_kin(index: int) -> void:
	match state:
		"kin", "forced_kin":
			_submit({"type": "switch", "index": index})
		"target":
			_pending_target = index
			if GameData.item(_pending_item)["data"].has("restore_uses"):
				_open_target_move(index)
			else:
				_submit({"type": "item", "item": _pending_item, "target": index})


## Option pressed in a move-forget prompt (-1 = skip) or an item's move target.
func choose_option(index: int) -> void:
	match state:
		"learn":
			_chosen.emit(index)
		"target_move":
			_submit({"type": "item", "item": _pending_item, "target": _pending_target, "move_index": index})


func run_away() -> void:
	if state == "command":
		_submit({"type": "run"})


# --- turn flow ----------------------------------------------------------

func _submit(action: Dictionary) -> void:
	_hide_menus()
	state = "busy"
	var events := engine.submit_action(action)
	await _play_events(events, action)
	_after_turn()


func _after_turn() -> void:
	if engine.result != "":
		state = "done"
		_hide_menus()
		var out := {"result": engine.result, "evolve_ready": _evolve_ready}
		if engine.bonded_kin != null:
			out["bonded"] = engine.bonded_kin
		finished.emit(out)
	elif engine.awaiting_switch:
		state = "forced_kin"
		_show_text("Choose your next kin.", false)
		_open_party_list("Choose your next kin", false)
	else:
		_show_command()


func _show_command() -> void:
	state = "command"
	_hide_menus()
	_show_text("What will %s do?" % _kin_on[P].display_name(), false)
	_commands.visible = true
	_cmd_buttons["Run"].disabled = not _wild
	_focus(_cmd_buttons["Fight"])


func _run_intro() -> void:
	state = "busy"
	_hide_menus()
	for side in [P, E]:
		_kin_on[side] = engine.battlers[side].kin
		_sprites[side].visible = false
		_cards[side].visible = false
	var foe: Kin = _kin_on[E]
	_place_sprite(E)
	if _wild:
		await _slide_in(E)
		_cards[E].show_kin(foe, _shown[foe])
		await _say("A wild %s appeared!" % foe.display_name())
	else:
		var keeper: String = config.get("keeper_name", "The Keeper")
		_show_portrait(config.get("keeper_portrait", ""))
		await _say("%s wants to battle!" % keeper)
		keeper_kin_seen.emit(foe.species_id)
		await _send_out(E)
		_cards[E].show_kin(foe, _shown[foe])
		await _say("%s sent out %s!" % [keeper, foe.display_name()])
		_portrait.visible = false
	var mine: Kin = _kin_on[P]
	_place_sprite(P)
	await _send_out(P)
	_cards[P].show_kin(mine, _shown[mine])
	await _say("Go, %s!" % mine.display_name())
	var w: String = config.get("weather", "")
	if w != "":
		await _say(WEATHER_START.get(w, "The weather is %s." % w))
	_show_command()


# --- event playback -----------------------------------------------------

func _play_events(events: Array, action: Dictionary) -> void:
	for ev in events:
		match ev["type"]:
			"move": await _ev_move(ev)
			"switch": await _ev_switch(ev)
			"faint": await _ev_faint(ev)
			"bond": await _ev_bond(ev)
			"item": await _ev_item(ev, action)
			"stat": await _ev_stat(ev)
			"status": await _ev_status(ev)
			"cant_act": await _ev_cant_act(ev)
			"heal", "recoil", "status_damage": await _ev_hp_change(ev)
			"weather":
				var table: Dictionary = WEATHER_START if ev["change"] == "started" else WEATHER_END
				await _say(table.get(ev["weather"], "The weather changed."))
			"flee":
				await _say("Got away safely!" if ev["success"] else "Couldn't get away!")
			"xp": await _ev_xp(ev)
			"level_up": await _ev_level_up(ev)
			"learn":
				await _say("%s learned %s!" % [ev["kin"], _move_name(ev["move"])])
			"learn_pending": await _ev_learn_pending(ev)
			"evolve_ready":
				var k := _find_party_kin(ev["kin"])
				if k != null and not _evolve_ready.has(k):
					_evolve_ready.append(k)
				await _say("%s is ready to evolve into %s!" % [ev["kin"], GameData.species_data(ev["into"])["name"]])
			"end": await _ev_end(ev)
			"invalid": await _say(_invalid_text(ev["reason"]))
	_resync()


func _ev_move(ev: Dictionary) -> void:
	var side: int = ev["side"]
	var foe := 1 - side
	var move: Dictionary = BattleEngine.STRUGGLE if ev["move"] == "struggle" else GameData.move(ev["move"])
	_show_text("%s used %s!" % [_who(side, ev["kin"]), move["name"]])
	_sfx("cast", 1.0 + float(move.get("power", 0)) / 900.0)
	var damaging := BattleMath.is_damaging(move)
	var makes_contact := bool(ev["hit"]) and damaging and int(ev["damage"]) > 0
	await _move_anim(side, move, ev, makes_contact)
	if ev["hit"] and damaging:
		if side == P:
			_seen_eff["%s>%s" % [move["element"], _kin_on[E].element()]] = float(ev["effectiveness"])
		if makes_contact:
			await _change_hp(foe, -int(ev["damage"]))
	await _wait()
	if not ev["hit"]:
		await _say("But it missed!")
		return
	if damaging and ev["crit"]:
		await _say("A critical hit!")
	if damaging:
		var eff := float(ev["effectiveness"])
		if eff == 0.0:
			await _say("It had no effect...")
		elif eff > 1.0:
			await _say("It's super effective!")
		elif eff < 1.0:
			await _say("It's not very effective...")


func _ev_switch(ev: Dictionary) -> void:
	var side: int = ev["side"]
	var old: Kin = _kin_on[side]
	if old != null and not old.is_fainted() and _sprites[side].visible:
		if side == P:
			_show_text("Come back, %s!" % old.display_name())
		await _slide_out(side)
		if side == P:
			await _wait()
	var kin: Kin = engine.parties[side][int(ev["slot"])]
	_kin_on[side] = kin
	_place_sprite(side)
	await _send_out(side)
	_cards[side].show_kin(kin, _shown[kin])
	if side == P:
		await _say("Go, %s!" % kin.display_name())
	else:
		if not _wild:
			keeper_kin_seen.emit(kin.species_id)
		await _say("%s sent out %s!" % [config.get("keeper_name", "The foe"), kin.display_name()])


func _ev_faint(ev: Dictionary) -> void:
	var side: int = ev["side"]
	var body: Control = _sprites[side].body
	var t := _tween()
	if t != null:
		t.tween_method(_sprites[side].set_flash.bind(Color(0.15, 0.15, 0.2)), 0.0, 0.6, 0.25)
		t.parallel().tween_property(body, "scale", Vector2(1.08, 0.9), 0.25)
		t.chain().set_parallel(true)
		t.tween_property(body, "position:y", body.position.y + 90.0, 0.45).set_ease(Tween.EASE_IN)
		t.tween_property(body, "modulate:a", 0.0, 0.45)
		t.tween_property(_cards[side], "modulate:a", 0.0, 0.45)
		await t.finished
	_sprites[side].visible = false
	_cards[side].visible = false
	await _say("%s fainted!" % _who(side, ev["kin"]))


func _ev_bond(ev: Dictionary) -> void:
	var foe: Kin = _kin_on[E]
	var sprite = _sprites[E]
	await _say("You threw a %s!" % GameData.item(ev["item"])["name"])
	var charm := _make_charm()
	var start: Vector2 = _sprites[P].center()
	var target: Vector2 = sprite.center()
	var t := _tween()
	if t != null:
		t.tween_method(_charm_arc.bind(charm, start, target), 0.0, 1.0, 0.6)
		t.tween_property(sprite.body, "scale", Vector2(0.05, 0.05), 0.3)
		t.parallel().tween_property(sprite.body, "modulate", Color(1.6, 1.6, 2.0, 0.0), 0.3)
		t.tween_property(charm, "position:y", sprite.position.y - charm.size.y, 0.35) \
			.set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BOUNCE)
		await t.finished
		for i in int(ev["shakes"]):
			var s := _tween()
			s.tween_interval(0.35)
			s.tween_property(charm, "rotation", 0.45, 0.12)
			s.tween_property(charm, "rotation", -0.45, 0.16)
			s.tween_property(charm, "rotation", 0.0, 0.12)
			await s.finished
	if ev["success"]:
		_sfx("success")
		_cards[E].visible = false
		await _say("You bonded with %s!" % foe.display_name())
	else:
		charm.visible = false
		var b := _tween()
		if b != null:
			b.set_parallel(true)
			b.tween_property(sprite.body, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK)
			b.tween_property(sprite.body, "modulate", Color.WHITE, 0.25)
			await b.finished
		await _say("Oh no! %s broke free!" % foe.display_name())
	charm.queue_free()


func _ev_item(ev: Dictionary, action: Dictionary) -> void:
	_sfx("heal")
	var name: String = GameData.item(ev["item"])["name"]
	await _say("You used a %s on %s." % [name, ev["kin"]])
	var healed := int(ev.get("healed", 0))
	if healed > 0 and int(ev["side"]) == P:
		var kin: Kin = engine.parties[P][int(action.get("target", engine.active[P]))]
		if kin == _kin_on[P]:
			await _change_hp(P, healed)
		else:
			_shown[kin]["hp"] = mini(kin.max_hp(), int(_shown[kin]["hp"]) + healed)
		await _say("%s recovered %d HP." % [ev["kin"], healed])


func _ev_stat(ev: Dictionary) -> void:
	var side: int = ev["side"]
	var who := _who(side, ev.get("kin", _kin_on[side].display_name()))
	var stat: String = STAT_NAMES.get(ev["stat"], ev["stat"])
	var c := int(ev["change"])
	var text := ""
	if c == 0:
		text = "%s's %s won't change any further!" % [who, stat]
	elif c > 0:
		text = "%s's %s rose%s!" % [who, stat, " sharply" if c > 1 else ""]
	else:
		text = "%s's %s fell%s!" % [who, stat, " harshly" if c < -1 else ""]
	await _say(text)


func _ev_status(ev: Dictionary) -> void:
	var side: int = ev["side"]
	var who := _who(side, ev["kin"])
	var s: String = ev["status"]
	var change: String = ev["change"]
	if s in MAJOR_STATUSES and _kin_on[side] != null:
		_shown[_kin_on[side]]["status"] = s if change == "inflicted" else ""
		_cards[side].set_status(_shown[_kin_on[side]]["status"])
	var inflicted := {"scorch": "%s was scorched!", "blight": "%s was blighted!", "drowse": "%s grew drowsy!",
		"chill": "%s was chilled!", "jolt": "%s was jolted!", "daze": "%s became dazed!",
		"rooted": "%s is rooted in place!", "guarded": "%s braced itself!"}
	var ended := {"drowse": "%s woke up!", "chill": "%s thawed out!", "daze": "%s is no longer dazed."}
	var text := ""
	if change == "inflicted":
		text = inflicted.get(s, "%s is affected!")
	elif change == "thawed":
		text = "%s was thawed out!"
	else:
		text = ended.get(s, "%s recovered.")
	await _say(text % who)


func _ev_cant_act(ev: Dictionary) -> void:
	var lines := {"drowse": "%s is drowsing.", "frozen": "%s is frozen solid!",
		"jolt": "%s is jolted and can't move!", "daze": "%s is too dazed to act!"}
	await _say(lines.get(ev["reason"], "%s can't move!") % _who(ev["side"], ev["kin"]))


func _ev_hp_change(ev: Dictionary) -> void:
	var side: int = ev["side"]
	var who := _who(side, ev["kin"])
	match ev["type"]:
		"heal":
			if int(ev["amount"]) <= 0:
				return
			await _change_hp(side, int(ev["amount"]))
			await _say("%s recovered health." % who)
		"recoil":
			await _change_hp(side, -int(ev["damage"]))
			await _say("%s is hurt by recoil!" % who)
		"status_damage":
			await _hit(side)
			await _change_hp(side, -int(ev["damage"]))
			await _say("%s is hurt by its %s!" % [who, ev["status"]])


func _ev_xp(ev: Dictionary) -> void:
	var kin := _find_party_kin(ev["kin"])
	if ev["capped"]:
		await _say("%s can't grow any stronger for now." % ev["kin"])
		return
	if int(ev["amount"]) <= 0 or kin == null:
		return
	_shown[kin]["xp"] = int(_shown[kin]["xp"]) + int(ev["amount"])
	if kin == _kin_on[P]:
		var t: Tween = _cards[P].set_xp(kin, _shown[kin]["xp"], _shown[kin]["level"], true)
		if t != null:
			await t.finished
	await _say("%s gained %d XP!" % [ev["kin"], int(ev["amount"])])


func _ev_level_up(ev: Dictionary) -> void:
	_sfx("success")
	var kin := _find_party_kin(ev["kin"])
	if kin != null:
		var sh: Dictionary = _shown[kin]
		var new_max := int(Stats.calc_all(kin.species()["base"], int(ev["level"]), kin.temperament, kin.tp)["hp"])
		sh["hp"] = maxi(0, int(sh["hp"]) + new_max - int(sh["max_hp"]))
		sh["max_hp"] = new_max
		sh["level"] = int(ev["level"])
		if kin == _kin_on[P]:
			_cards[P].set_level(sh["level"])
			_cards[P].set_hp(sh["hp"], new_max)
			_cards[P].set_xp(kin, sh["xp"], sh["level"], false)
	await _say("%s grew to level %d!" % [ev["kin"], int(ev["level"])])


func _ev_learn_pending(ev: Dictionary) -> void:
	var kin := _find_party_kin(ev["kin"], ev["move"])
	var new_name := _move_name(ev["move"])
	if kin == null:
		return
	await _say("%s wants to learn %s, but it already knows %d moves." % [ev["kin"], new_name, kin.moves.size()])
	state = "learn"
	_show_text("Choose a move to forget, or skip %s." % new_name, false)
	var entries: Array = []
	for i in kin.moves.size():
		entries.append([_move_name(kin.moves[i]["id"]), choose_option.bind(i), true])
	entries.append(["Don't learn %s" % new_name, choose_option.bind(-1), true])
	_open_list("Forget which move?", entries, false)
	var pick: int = await _chosen
	_hide_menus()
	state = "busy"
	if pick >= 0 and pick < kin.moves.size():
		var old := _move_name(kin.moves[pick]["id"])
		Progression.replace_move(kin, pick, ev["move"])
		await _say("%s forgot %s and learned %s!" % [ev["kin"], old, new_name])
	else:
		await _say("%s did not learn %s." % [ev["kin"], new_name])


func _ev_end(ev: Dictionary) -> void:
	match ev["result"]:
		"won":
			if not _wild:
				await _say("You defeated %s!" % config.get("keeper_name", "the Keeper"))
		"lost":
			await _say("All your kin are worn out...")
			await _say("You hurried back to safety.")


# --- animation helpers ---------------------------------------------------

## Animations play only in a real window, in the tree, with the setting on.
func _anim_on() -> bool:
	return battle_animations and is_inside_tree() and DisplayServer.get_name() != "headless"


## A tween bound to this node, or null when animations are off.
func _tween() -> Tween:
	if not _anim_on():
		return null
	return create_tween()


## A move's whole animation: strike = lunge, focus = rear up, glow and fire a
## projectile, status = glow plus an aura (self) or a projectile (foe). When
## `contact` the target is hit: burst, flash, knockback, crit shake, popup.
func _move_anim(side: int, move: Dictionary, ev: Dictionary, contact: bool) -> void:
	if not _anim_on():
		return
	var foe := 1 - side
	var element: String = move["element"]
	var on_hit := Callable()
	if contact:
		on_hit = _impact.bind(foe, side, element, bool(ev["crit"]), float(ev["effectiveness"]))
	match move["category"]:
		"strike":
			await _lunge(side, on_hit)
		"focus":
			await _cast(side, element, on_hit)
		_:
			var effect: Dictionary = move.get("effect", {})
			if effect.get("target", "foe") == "self" or effect.get("kind", "") in SELF_KINDS:
				await _aura(side, element)
			else:
				await _cast(side, element, _burst.bind(foe, side, element, 0.7) if ev["hit"] else Callable())


## Rear up and glow in the move's colour, then send a projectile at the foe.
func _cast(side: int, element: String, on_arrive: Callable) -> void:
	var t := _tween()
	if t == null:
		return
	var sprite = _sprites[side]
	var body: Control = sprite.body
	var base := body.position
	var home_scale := body.scale
	var glow := KinSprite.element_color(element).lightened(0.25)
	t.set_parallel(true)
	t.tween_property(body, "position:y", base.y - 28.0, 0.24).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_property(body, "scale", home_scale * Vector2(0.94, 1.08), 0.24)
	t.tween_method(sprite.set_flash.bind(glow), 0.0, 0.6, 0.24)
	await t.finished
	var orb := BattleFX.make_projectile(element)
	_spawn(orb, sprite.center())
	var fly := _tween()
	fly.tween_property(orb, "position", _sprites[1 - side].center(), 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	var settle := _tween()
	settle.set_parallel(true)
	settle.tween_property(body, "position:y", base.y, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	settle.tween_property(body, "scale", home_scale, 0.3)
	settle.tween_method(sprite.set_flash.bind(glow), 0.6, 0.0, 0.3)
	await fly.finished
	orb.stop()
	if on_arrive.is_valid():
		await on_arrive.call()
	if settle.is_running():
		await settle.finished


## Self-targeted move: glow and an aura rising from the kin's feet.
func _aura(side: int, element: String) -> void:
	var t := _tween()
	if t == null:
		return
	var sprite = _sprites[side]
	var glow := KinSprite.element_color(element).lightened(0.3)
	_spawn(BattleFX.make_aura(element, sprite.side_size / 300.0), sprite.position)
	t.tween_method(sprite.set_flash.bind(glow), 0.0, 0.65, 0.25)
	t.parallel().tween_property(sprite.body, "scale", Vector2(1.06, 1.06), 0.25)
	t.tween_method(sprite.set_flash.bind(glow), 0.65, 0.0, 0.35)
	t.parallel().tween_property(sprite.body, "scale", Vector2.ONE, 0.35)
	await t.finished


## The move lands on `side`: element burst, white flash, knockback; a crit
## shakes and flashes the screen; effectiveness pops up over the target.
func _impact(side: int, from_side: int, element: String, crit: bool, eff: float) -> void:
	_sfx("hit", 0.83 if crit else 1.0)
	_burst(side, from_side, element, 1.0)
	var lift := 0.0
	if crit:
		_screen_flash(0.7)
		_shake(16.0, 0.3)
		_popup(side, "Critical!", Color("#FFE27A"), 0.0)
		lift = 44.0
	if eff > 1.0:
		_popup(side, "Super effective!", Color("#FF8A5C"), lift)
	elif eff < 1.0:
		_popup(side, "Not very effective", Color("#B8C4D6"), lift)
	await _hit(side)


func _burst(side: int, from_side: int, element: String, scale_f: float) -> void:
	var at: Vector2 = _sprites[side].center()
	var size_f: float = _sprites[side].side_size / 260.0
	_spawn(BattleFX.make_burst(element, scale_f * size_f, _sprites[from_side].center() - at), at)


func _spawn(fx: Node2D, at: Vector2) -> void:
	fx.position = at
	_fx_layer.add_child(fx)


func _shake(amount: float, time: float) -> void:
	var t := _tween()
	if t == null:
		return
	var steps := 6
	for i in steps:
		var f := 1.0 - float(i) / steps
		t.tween_property(self, "position", Vector2(randf_range(-1, 1), randf_range(-1, 1)) * amount * f, time / steps)
	t.tween_property(self, "position", Vector2.ZERO, time / steps)


func _screen_flash(alpha: float) -> void:
	var t := _tween()
	if t == null:
		return
	_flash_rect.modulate.a = alpha
	t.tween_property(_flash_rect, "modulate:a", 0.0, 0.3)


## Floating text over a kin that rises and fades.
func _popup(side: int, text: String, color: Color, lift: float) -> void:
	var t := _tween()
	if t == null:
		return
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", 34)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", 8)
	_fx_layer.add_child(l)
	l.size = l.get_minimum_size()
	l.position = _sprites[side].center() - Vector2(l.size.x / 2.0, 90.0 + lift)
	t.tween_property(l, "position:y", l.position.y - 60.0, 0.9).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	t.parallel().tween_property(l, "modulate:a", 0.0, 0.35).set_delay(0.55)
	t.tween_callback(l.queue_free)


func _lunge(side: int, on_contact: Callable) -> void:
	var t := _tween()
	if t == null:
		return
	var body: Control = _sprites[side].body
	var base := body.position
	var scale_home := body.scale
	var dir := Vector2(60, -30) if side == P else Vector2(-50, 25)
	t.tween_property(body, "position", base - dir * 0.22, 0.082).set_trans(Tween.TRANS_SINE)
	t.parallel().tween_property(body, "scale", scale_home * Vector2(1.04, 0.94), 0.082)
	t.tween_property(body, "position", base + dir, 0.115).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(body, "scale", scale_home * Vector2(0.98, 1.04), 0.115)
	await t.finished
	var recovery := _tween()
	if recovery == null:
		return
	recovery.tween_property(body, "position", base, 0.21).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	recovery.parallel().tween_property(body, "scale", scale_home, 0.21)
	if on_contact.is_valid():
		await on_contact.call()
	if recovery.is_running():
		await recovery.finished


## Flash white and get knocked back away from the attacker, then recover.
func _hit(side: int) -> void:
	var t := _tween()
	if t == null:
		return
	var sprite = _sprites[side]
	var body: Control = sprite.body
	var base := body.position
	var push := Vector2(-34, 14) if side == P else Vector2(30, -12)
	t.tween_property(body, "position", base + push, 0.07).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(body, "rotation", -0.08 if side == P else 0.08, 0.07)
	t.parallel().tween_method(sprite.set_flash.bind(Color.WHITE), 1.0, 0.0, 0.34)
	t.tween_property(body, "position", base, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(body, "rotation", 0.0, 0.26)
	await t.finished


func _change_hp(side: int, delta: int) -> void:
	var kin: Kin = _kin_on[side]
	var sh: Dictionary = _shown[kin]
	sh["hp"] = clampi(int(sh["hp"]) + delta, 0, int(sh["max_hp"]))
	var t: Tween = _cards[side].set_hp(sh["hp"], sh["max_hp"])
	if t != null:
		await t.finished


func _slide_in(side: int) -> void:
	var sprite = _sprites[side]
	sprite.visible = true
	var body: Control = sprite.body
	var home := body.position
	var t := _tween()
	if t == null:
		return
	body.position.x += -500.0 if side == P else 500.0
	body.modulate.a = 0.0
	t.set_parallel(true)
	t.tween_property(body, "position", home, 0.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	t.tween_property(body, "modulate:a", 1.0, 0.25)
	await t.finished


## Sending a kin out: a charm pops open with a flash and the kin grows out
## of it as a bright silhouette that settles into its colours.
func _send_out(side: int) -> void:
	var sprite = _sprites[side]
	sprite.visible = true
	var t := _tween()
	if t == null:
		return
	var body: Control = sprite.body
	body.modulate.a = 0.0
	var charm := _make_charm()
	charm.position = sprite.center() - charm.size / 2.0
	charm.scale = Vector2(0.2, 0.2)
	t.tween_property(charm, "scale", Vector2(1.3, 1.3), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(charm, "rotation", 0.5, 0.08)
	t.tween_property(charm, "rotation", -0.5, 0.1)
	await t.finished
	charm.queue_free()
	_spawn(BattleFX.make_send_out(_kin_on[side].element(), sprite.side_size / 260.0), sprite.center())
	body.modulate.a = 1.0
	body.scale = Vector2(0.15, 0.15)
	sprite.set_flash(1.0)
	var grow := _tween()
	grow.tween_property(body, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	grow.parallel().tween_method(sprite.set_flash.bind(Color.WHITE), 1.0, 0.0, 0.45)
	await grow.finished


func _slide_out(side: int) -> void:
	var sprite = _sprites[side]
	var t := _tween()
	if t != null:
		t.set_parallel(true)
		t.tween_property(sprite.body, "position:x", sprite.body.position.x + (-500.0 if side == P else 500.0), 0.35)
		t.tween_property(sprite.body, "modulate:a", 0.0, 0.3)
		t.tween_property(_cards[side], "modulate:a", 0.0, 0.3)
		await t.finished
	sprite.visible = false
	_cards[side].visible = false


func _charm_arc(f: float, charm: Control, start: Vector2, target: Vector2) -> void:
	var mid := (start + target) / 2.0 + Vector2(0, -260)
	charm.position = start.lerp(mid, f).lerp(mid.lerp(target, f), f) - charm.size / 2.0


func _make_charm() -> Control:
	var c := Panel.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.size = Vector2(34, 34)
	c.pivot_offset = c.size / 2.0
	c.add_theme_stylebox_override("panel", KinCard._box(Color("#F2C230"), 17, Color("#7A4B12")))
	add_child(c)
	move_child(c, _sprites[P].get_index() + 1)
	c.position = _sprites[P].center()
	return c


# --- messages -----------------------------------------------------------

func _show_text(text: String, typewriter: bool = true) -> void:
	_msg.text = text
	_msg.visible = true
	_typing = typewriter and _anim_on()
	_chars = 0.0
	_msg.visible_characters = 0 if _typing else -1
	_arrow.visible = false


func _wait() -> void:
	state = "message"
	_arrow.visible = not _typing
	await _advanced
	_arrow.visible = false
	state = "busy"


func _say(text: String) -> void:
	_hide_menus()
	_show_text(text)
	await _wait()


func _finish_typing() -> void:
	_typing = false
	_msg.visible_characters = -1
	_arrow.visible = state == "message"


func _process(delta: float) -> void:
	if not _typing:
		return
	_chars += delta * TEXT_CPS
	_msg.visible_characters = int(_chars)
	if _chars >= _msg.get_total_character_count():
		_finish_typing()


# --- input --------------------------------------------------------------

func _on_tap(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		confirm()


func _input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed:
		return
	var key: int = event.physical_keycode if event.keycode == 0 else event.keycode
	if key in CONFIRM_KEYS and not event.echo:
		if state == "message":
			confirm()
		else:
			var f := get_viewport().gui_get_focus_owner()
			if f is BaseButton and not f.disabled and f.is_visible_in_tree():
				f.pressed.emit()
	elif key in BACK_KEYS and not event.echo:
		back()
	elif DIR_KEYS.has(key):
		var f := get_viewport().gui_get_focus_owner()
		if f == null:
			return
		var n := f.find_valid_focus_neighbor(DIR_KEYS[key])
		if n != null:
			_focus(n)
	else:
		return
	get_viewport().set_input_as_handled()


# --- menus --------------------------------------------------------------

func _focus(c: Control) -> void:
	if c.is_inside_tree():
		c.grab_focus()


func _hide_menus() -> void:
	_commands.visible = false
	_moves_panel.visible = false
	_list_panel.visible = false


func _fill_move_button(b: Button, kin: Kin, i: int) -> void:
	var name_l: Label = b.get_node("V/Top/Name")
	var chip: PanelContainer = b.get_node("V/Top/Chip")
	var hint: Label = b.get_node("V/Bottom/Hint")
	var uses_l: Label = b.get_node("V/Bottom/Uses")
	var power_l: Label = b.get_node("V/Bottom/Power")
	for st in MOVE_BOX_DARKEN:
		b.remove_theme_stylebox_override(st)
	if i >= kin.moves.size():
		b.disabled = true
		name_l.text = "-"
		chip.visible = false
		hint.text = ""
		power_l.text = ""
		uses_l.text = ""
		return
	var m: Dictionary = kin.moves[i]
	var data := GameData.move(m["id"])
	b.disabled = int(m["uses"]) <= 0
	name_l.text = data["name"]
	var col := KinSprite.element_color(data["element"])
	for st in MOVE_BOX_DARKEN:
		b.add_theme_stylebox_override(st, _move_box(col, MOVE_BOX_DARKEN[st]))
	power_l.text = ("Pow %d" % int(data["power"])) if BattleMath.is_damaging(data) else "Status"
	chip.visible = true
	chip.add_theme_stylebox_override("panel", KinCard._box(KinSprite.element_color(data["element"]), 6))
	chip.get_node("L").text = " %s " % data["element"]
	uses_l.text = "%d/%d" % [int(m["uses"]), int(data["uses"])]
	var key := "%s>%s" % [data["element"], _kin_on[E].element()]
	hint.text = ""
	if BattleMath.is_damaging(data) and _seen_eff.has(key):
		var eff: float = _seen_eff[key]
		hint.text = "No effect" if eff == 0.0 else ("Super effective" if eff > 1.0 else ("Not very effective" if eff < 1.0 else "Normal"))


func _open_target(id: String) -> void:
	_pending_item = id
	state = "target"
	_open_party_list("Use %s on which kin?" % GameData.item(id)["name"], true)


func _open_target_move(kin_index: int) -> void:
	state = "target_move"
	var kin: Kin = engine.parties[P][kin_index]
	var entries: Array = []
	for i in kin.moves.size():
		var m: Dictionary = kin.moves[i]
		entries.append(["%s   %d/%d" % [_move_name(m["id"]), int(m["uses"]), int(GameData.move(m["id"])["uses"])],
			choose_option.bind(i), true])
	_open_list("Restore which move?", entries, true)


func _open_party_list(title: String, can_back: bool) -> void:
	var entries: Array = []
	var party: Array = engine.parties[P]
	for i in party.size():
		var k: Kin = party[i]
		var ok := true
		if state in ["kin", "forced_kin"]:
			ok = not k.is_fainted() and k != _kin_on[P]
		var tag := "  (in battle)" if k == _kin_on[P] else ""
		var status := ("  [%s]" % k.status.to_upper()) if k.status != "" else ""
		entries.append(["%s   Lv %d   HP %d/%d%s%s" % [k.display_name(), k.level, k.hp, k.max_hp(), status, tag],
			choose_kin.bind(i), ok])
	_open_list(title, entries, can_back)


## entries: [[text, callable, enabled], ...]
func _open_list(title: String, entries: Array, can_back: bool) -> void:
	_commands.visible = false
	_moves_panel.visible = false
	_msg.visible = false
	_list_title.text = title
	for c in _list_box.get_children():
		_list_box.remove_child(c)
		c.queue_free()
	var first: Button = null
	for e in entries:
		var b := _button(e[0], 22)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.disabled = not e[2]
		b.pressed.connect(e[1])
		_list_box.add_child(b)
		if first == null and e[2]:
			first = b
	_list_back.visible = can_back
	_list_panel.visible = true
	if first != null:
		_focus(first)
	elif can_back:
		_focus(_list_back)


# --- building -----------------------------------------------------------

func _build() -> void:
	_bg_fallback = ColorRect.new()
	_bg_fallback.color = Color("#5D9E4A")
	_bg_fallback.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bg_fallback.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_bg_fallback)
	_bg = TextureRect.new()
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg.stretch_mode = TextureRect.STRETCH_SCALE
	add_child(_bg)
	for side in [P, E]:
		var s := KinSprite.new()
		s.bob_phase = 1.3 * side
		_sprites.append(s)
	_sprites[P].idle_speed = 0.87
	add_child(_sprites[E])   # enemy is further away: drawn first
	add_child(_sprites[P])
	_fx_layer = Control.new()
	_fx_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_fx_layer)
	_flash_rect = ColorRect.new()
	_flash_rect.color = Color.WHITE
	_flash_rect.modulate.a = 0.0
	_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_flash_rect)
	for side in [P, E]:
		var c := KinCard.new(side == P)
		c.visible = false
		_cards.append(c)
		add_child(c)
	_portrait = TextureRect.new()
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.size = Vector2(300, 300)
	_portrait.visible = false
	add_child(_portrait)

	var bottom := Control.new()
	bottom.name = "Bottom"
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.anchor_left = 0.0
	bottom.anchor_right = 1.0
	bottom.anchor_top = 1.0
	bottom.anchor_bottom = 1.0
	bottom.offset_top = -PANEL_H
	add_child(bottom)
	_msg_panel = PanelContainer.new()
	_msg_panel.add_theme_stylebox_override("panel", KinCard._box(Color(0.07, 0.09, 0.13, 0.94), 16, Color(1, 1, 1, 0.35)))
	_msg_panel.anchor_right = 1.0
	_msg_panel.anchor_bottom = 1.0
	_msg_panel.offset_left = 12
	_msg_panel.offset_right = -12
	_msg_panel.offset_bottom = -12
	_msg_panel.gui_input.connect(_on_tap)
	bottom.add_child(_msg_panel)
	_msg = Label.new()
	_msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_msg.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_msg.add_theme_font_size_override("font_size", 30)
	_msg.custom_minimum_size = Vector2(600, 0)
	_msg_panel.add_child(_msg)
	_arrow = Label.new()
	_arrow.text = "v"
	_arrow.add_theme_font_size_override("font_size", 26)
	_arrow.size_flags_horizontal = Control.SIZE_SHRINK_END
	_arrow.size_flags_vertical = Control.SIZE_SHRINK_END
	_arrow.visible = false
	_msg_panel.add_child(_arrow)

	_commands = GridContainer.new()
	_commands.columns = 2
	_commands.add_theme_constant_override("h_separation", 10)
	_commands.add_theme_constant_override("v_separation", 10)
	_commands.anchor_left = 1.0
	_commands.anchor_right = 1.0
	_commands.anchor_bottom = 1.0
	_commands.offset_left = -500
	_commands.offset_right = -30
	_commands.offset_top = 26
	_commands.offset_bottom = -36
	bottom.add_child(_commands)
	for entry in [["Fight", open_fight], ["Bag", open_bag], ["Kin", open_kin], ["Run", run_away]]:
		var b := _button(entry[0], 30)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.size_flags_vertical = Control.SIZE_EXPAND_FILL
		b.pressed.connect(entry[1])
		_cmd_buttons[entry[0]] = b
		_commands.add_child(b)

	_moves_panel = PanelContainer.new()
	_moves_panel.add_theme_stylebox_override("panel", KinCard._box(Color(0.07, 0.09, 0.13, 0.97), 16, Color(1, 1, 1, 0.35)))
	_moves_panel.anchor_right = 1.0
	_moves_panel.anchor_bottom = 1.0
	_moves_panel.offset_left = 12
	_moves_panel.offset_right = -12
	_moves_panel.offset_bottom = -12
	bottom.add_child(_moves_panel)
	var mrow := HBoxContainer.new()
	mrow.add_theme_constant_override("separation", 10)
	_moves_panel.add_child(mrow)
	var mgrid := GridContainer.new()
	mgrid.columns = 2
	mgrid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mgrid.add_theme_constant_override("h_separation", 10)
	mgrid.add_theme_constant_override("v_separation", 8)
	mrow.add_child(mgrid)
	for i in 4:
		var b := _move_button()
		b.pressed.connect(choose_move.bind(i))
		_move_buttons.append(b)
		mgrid.add_child(b)
	var mback := _button("Back", 26)
	mback.custom_minimum_size = Vector2(150, 64)
	mback.pressed.connect(back)
	mrow.add_child(mback)

	_list_panel = PanelContainer.new()
	_list_panel.add_theme_stylebox_override("panel", KinCard._box(Color(0.07, 0.09, 0.13, 0.96), 16, Color(1, 1, 1, 0.35)))
	_list_panel.anchor_left = 0.5
	_list_panel.anchor_right = 0.5
	_list_panel.offset_left = -330
	_list_panel.offset_right = 330
	_list_panel.offset_top = 40
	_list_panel.offset_bottom = 680 - PANEL_H + 160
	_list_panel.visible = false
	add_child(_list_panel)
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 8)
	_list_panel.add_child(lv)
	_list_title = Label.new()
	_list_title.add_theme_font_size_override("font_size", 28)
	lv.add_child(_list_title)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	lv.add_child(scroll)
	_list_box = VBoxContainer.new()
	_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_box.add_theme_constant_override("separation", 6)
	scroll.add_child(_list_box)
	_list_back = _button("Back", 26)
	_list_back.pressed.connect(back)
	lv.add_child(_list_back)
	_hide_menus()


func _move_button() -> Button:
	var b := _button("", 22)
	b.custom_minimum_size = Vector2(0, 68)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := VBoxContainer.new()
	v.name = "V"
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 14
	v.offset_right = -14
	v.offset_top = 4
	v.offset_bottom = -4
	v.add_theme_constant_override("separation", 0)
	b.add_child(v)
	for row_name in ["Top", "Bottom"]:
		var row := HBoxContainer.new()
		row.name = row_name
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.size_flags_vertical = Control.SIZE_EXPAND_FILL
		v.add_child(row)
	var name_l := _plain_label("Name", 24)
	name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.get_node("Top").add_child(name_l)
	var chip := PanelContainer.new()
	chip.name = "Chip"
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var chip_l := _plain_label("L", 15)
	chip_l.add_theme_color_override("font_color", Color(0.05, 0.05, 0.08))
	chip.add_child(chip_l)
	v.get_node("Top").add_child(chip)
	var hint := _plain_label("Hint", 16)
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.add_theme_color_override("font_color", Color("#F2D27A"))
	v.get_node("Bottom").add_child(hint)
	var power := _plain_label("Power", 18)
	power.add_theme_color_override("font_color", Color(1, 1, 1, 0.8))
	v.get_node("Bottom").add_child(power)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(16, 0)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.get_node("Bottom").add_child(gap)
	v.get_node("Bottom").add_child(_plain_label("Uses", 18))
	return b


## Move button tinted with its element colour: dark fill, bright left edge.
func _move_box(col: Color, darken: float) -> StyleBoxFlat:
	var sb := KinCard._box(col.darkened(darken), 12, Color(col, 0.7))
	sb.border_width_left = 10
	sb.border_color = col
	return sb


func _plain_label(node_name: String, font_size: int) -> Label:
	var l := Label.new()
	l.name = node_name
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", font_size)
	return l


func _button(text: String, font_size: int) -> Button:
	var b := Button.new()
	b.text = text
	b.pressed.connect(func(): _sfx("menu"))
	b.focus_mode = Control.FOCUS_ALL
	b.custom_minimum_size = Vector2(0, 64)
	b.add_theme_font_size_override("font_size", font_size)
	return b


func _sfx(name: String, pitch: float = 1.0) -> void:
	var sound := get_node_or_null("/root/Sfx")
	if sound != null:
		sound.play(name, pitch)


func _make_theme() -> Theme:
	var th := Theme.new()
	th.set_color("font_color", "Label", Color.WHITE)
	var states := {"normal": Color("#2A3A52"), "hover": Color("#36507A"), "pressed": Color("#1E2B3D"),
		"disabled": Color(0.2, 0.22, 0.26, 0.7)}
	for st in states:
		th.set_stylebox(st, "Button", KinCard._box(states[st], 12, Color(1, 1, 1, 0.2)))
	th.set_stylebox("focus", "Button", _focus_box())
	th.set_color("font_disabled_color", "Button", Color(1, 1, 1, 0.4))
	return th


func _focus_box() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.draw_center = false
	sb.set_corner_radius_all(12)
	sb.set_border_width_all(4)
	sb.border_color = Color("#F2C230")
	return sb


func _set_background(bg_name: String) -> void:
	var entry: Dictionary = background_entry(bg_name)
	var path: String = entry.get("image", "res://assets/battle_bg/%s.png" % bg_name)
	_bg.texture = load(path) if bg_name != "" and ResourceLoader.exists(path) else null
	_patches = [PLAYER_PATCH, ENEMY_PATCH]
	if entry.has("player") and entry.has("enemy"):
		_patches = [Vector2(entry["player"][0], entry["player"][1]), Vector2(entry["enemy"][0], entry["enemy"][1])]


## The painted-background entry for a battle background name, or {}.
static func background_entry(bg_name: String) -> Dictionary:
	if bg_name == "" or not FileAccess.file_exists(BG_TABLE):
		return {}
	var table: Variant = JSON.parse_string(FileAccess.get_file_as_string(BG_TABLE))
	return table.get(bg_name, {}) if table is Dictionary else {}


## Where the background is drawn: it covers the screen, centred across, and
## is shifted (and zoomed in if it must be) so the player's platform always
## sits the same height above the message panel.
static func background_rect(view: Vector2, tex_size: Vector2, player_patch: Vector2) -> Rect2:
	var target_y := view.y - PANEL_H - 95.0
	var scale_f := maxf(view.x / tex_size.x, view.y / tex_size.y)
	scale_f = maxf(scale_f, (view.y - target_y) / ((1.0 - player_patch.y) * tex_size.y))
	scale_f = maxf(scale_f, target_y / (player_patch.y * tex_size.y))
	var drawn := tex_size * scale_f
	return Rect2(Vector2((view.x - drawn.x) / 2.0, target_y - player_patch.y * drawn.y), drawn)


func _show_portrait(portrait: String) -> void:
	var path := "res://assets/portraits/%s.png" % portrait
	if portrait == "" or not ResourceLoader.exists(path):
		return
	_portrait.texture = load(path)
	_portrait.position = Vector2(size.x - 330, size.y - PANEL_H - 310)
	_portrait.visible = true


## Maps a point given as a fraction of the background image to the screen,
## following the cover-fill of the background.
func _bg_point(frac: Vector2) -> Vector2:
	var tex_size := Vector2(1280, 853)
	if _bg.texture != null:
		tex_size = _bg.texture.get_size()
	var rect := background_rect(size, tex_size, _patches[P])
	return rect.position + frac * rect.size


func _layout() -> void:
	if _sprites.is_empty():
		return
	if _bg.texture != null:
		var rect := background_rect(size, _bg.texture.get_size(), _patches[P])
		_bg.position = rect.position
		_bg.size = rect.size
	_sprites[P].position = _bg_point(_patches[P]) + Vector2(0, 62)
	_sprites[E].position = _bg_point(_patches[E]) + Vector2(0, 20)
	_cards[E].position = Vector2(30, 28)
	_cards[P].position = Vector2(size.x - 430, size.y - PANEL_H - 140)


func _place_sprite(side: int) -> void:
	_sprites[side].show_kin(_kin_on[side], side == P, PLAYER_SIZE if side == P else ENEMY_SIZE)
	_layout()


# --- small helpers ------------------------------------------------------

func _snapshot(k: Kin) -> Dictionary:
	return {"hp": k.hp, "max_hp": k.max_hp(), "level": k.level, "xp": k.xp, "status": k.status}


## After a batch of events, the display matches the model exactly.
func _resync() -> void:
	for k in _shown:
		_shown[k] = _snapshot(k)
	for side in [P, E]:
		var k: Kin = _kin_on[side]
		if k != null and _cards[side].visible:
			_cards[side].set_status(k.status)


func _who(side: int, kin_name: String) -> String:
	if side == P:
		return kin_name
	return ("Wild " if _wild else "Foe ") + kin_name


func _move_name(id: String) -> String:
	return "Struggle" if id == "struggle" else GameData.move(id)["name"]


## The player's kin an XP/level event names (events carry display names).
func _find_party_kin(kin_name: String, learning: String = "") -> Kin:
	var active: Kin = _kin_on[P]
	if active != null and active.display_name() == kin_name and (learning == "" or not active.knows(learning)):
		return active
	for k in engine.parties[P]:
		if k.display_name() == kin_name and (learning == "" or not k.knows(learning)):
			return k
	return null


func _invalid_text(reason: String) -> String:
	match reason:
		"cannot flee from a Keeper":
			return "There's no running from a Keeper battle!"
		"rooted":
			return "%s is rooted and can't switch out!" % _kin_on[P].display_name()
	return reason.capitalize() + "."
