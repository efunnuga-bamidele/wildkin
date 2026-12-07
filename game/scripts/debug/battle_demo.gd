## Debug launcher for the battle scene: a wild battle and a keeper battle.
## Run: godot --path game res://scenes/debug/battle_demo.tscn
extends Control

const BATTLE := preload("res://scenes/battle/battle.tscn")

var battle: Control
var _menu: VBoxContainer
var _result: Label


static func wild_config(seed_value: int = 7) -> Dictionary:
	var rng := Rng.new(seed_value)
	var player := Party.new()
	player.add(Kin.create("cindrel", 7, rng))
	player.add(Kin.create("drizzlet", 6, rng))
	var enemy := Party.new()
	enemy.add(Kin.create("pebbun", 5, rng))
	return {"player_party": player, "enemy_party": enemy, "kind": "wild", "ai_tier": AI.Tier.WILD,
		"background": "bg_grass_day", "weather": "", "bag": _demo_bag(), "rng_seed": seed_value,
		"level_cap": 20, "is_night": false, "in_cave": false, "seen_counts": {}}


static func keeper_config(seed_value: int = 11) -> Dictionary:
	var cfg := wild_config(seed_value)
	var rng := Rng.new(seed_value + 1)
	var enemy := Party.new()
	enemy.add(Kin.create("sproutle", 6, rng))
	enemy.add(Kin.create("flickit", 6, rng))
	cfg["enemy_party"] = enemy
	cfg["kind"] = "keeper"
	cfg["ai_tier"] = AI.Tier.KEEPER
	cfg["background"] = "arena_oren"
	cfg["keeper_name"] = "Warden Oren"
	cfg["keeper_portrait"] = "warden_oren"
	return cfg


static func _demo_bag() -> Bag:
	var bag := Bag.new()
	bag.add("bond_charm", 5)
	bag.add("great_charm", 2)
	bag.add("salve", 3)
	bag.add("revive_leaf", 1)
	return bag


func _ready() -> void:
	_menu = VBoxContainer.new()
	_menu.set_anchors_preset(Control.PRESET_CENTER)
	_menu.custom_minimum_size = Vector2(420, 0)
	_menu.position = Vector2(430, 220)
	add_child(_menu)
	_result = Label.new()
	_result.add_theme_font_size_override("font_size", 26)
	_menu.add_child(_result)
	for entry in [["Wild battle (Pebbun)", start_wild], ["Keeper battle (Warden Oren)", start_keeper]]:
		var b := Button.new()
		b.text = entry[0]
		b.custom_minimum_size = Vector2(420, 72)
		b.add_theme_font_size_override("font_size", 26)
		b.pressed.connect(entry[1])
		_menu.add_child(b)
	_menu.get_child(1).grab_focus()
	if "keeper" in OS.get_cmdline_user_args():
		start_keeper()
	elif "wild" in OS.get_cmdline_user_args():
		start_wild()


func start_wild() -> void:
	_start(wild_config(randi() % 10000))


func start_keeper() -> void:
	_start(keeper_config(randi() % 10000))


func _start(cfg: Dictionary) -> void:
	_menu.visible = false
	battle = BATTLE.instantiate()
	add_child(battle)
	battle.finished.connect(_on_finished)
	battle.setup(cfg)


func _on_finished(result: Dictionary) -> void:
	battle.queue_free()
	battle = null
	_result.text = "Result: %s" % result["result"]
	_menu.visible = true
	_menu.get_child(1).grab_focus()
