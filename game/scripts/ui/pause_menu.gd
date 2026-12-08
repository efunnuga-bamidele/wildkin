## Overworld pause menu: Party, Bag, Save, Options, Title. Emits `closed`.
extends CanvasLayer

const OptionsPanel := preload("res://scripts/ui/options_panel.gd")
const KinAtlas := preload("res://scripts/ui/kin_atlas.gd")

signal closed

var _box := VBoxContainer.new()
var _panel := PanelContainer.new()
var _atlas: Control


func _ready() -> void:
	layer = 40
	var panel := _panel
	# Pinned 40 px from the top-right corner; grows leftwards for Options.
	panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	panel.offset_right = -40
	panel.offset_top = 60
	panel.custom_minimum_size = Vector2(260, 0)
	add_child(panel)
	_box.add_theme_constant_override("separation", 8)
	panel.add_child(_box)
	_main()


func _clear() -> void:
	for c in _box.get_children():
		_box.remove_child(c)
		c.queue_free()
	_fit.call_deferred()


## Shrinks the panel to its new contents, keeping its top-right corner.
func _fit() -> void:
	_panel.offset_left = _panel.offset_right
	_panel.offset_bottom = _panel.offset_top


func _button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 52)
	b.add_theme_font_size_override("font_size", 24)
	b.pressed.connect(func(): get_node("/root/Sfx").play("menu"))
	b.pressed.connect(cb)
	_box.add_child(b)
	return b


func _main() -> void:
	_clear()
	_button("Party", _party).grab_focus.call_deferred()
	_button("Bag", _bag)
	if get_node("/root/Game").state.story["flags"].get("got_atlas", false):
		_button("Kin Atlas", _open_atlas)
	_button("Journal", _journal)
	_button("Save", _save)
	_button("Options", _options)
	_button("Title", func(): _close(); get_node("/root/Router").change_scene(get_node("/root/Router").TITLE))
	_button("Close", _close)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("menu"):
		get_viewport().set_input_as_handled()
		if is_instance_valid(_atlas):
			_close_atlas()
		else:
			_close()


func _options() -> void:
	_clear()
	var panel := OptionsPanel.new(get_node("/root/Game").settings)
	panel.done.connect(_main)
	_box.add_child(panel)


func _close() -> void:
	closed.emit()


func _say(lines: Array) -> void:
	visible = false
	await get_node("/root/Router").say(lines)
	visible = true


func _party() -> void:
	var lines: Array = []
	for k in get_node("/root/Game").state.party.members:
		lines.append("%s  Lv %d  %s  HP %d/%d" % [k.display_name(), k.level, k.element(), k.hp, k.max_hp()])
	_say(["\n".join(lines)] if not lines.is_empty() else ["You have no kin yet."])


func _open_atlas() -> void:
	_panel.hide()
	_atlas = KinAtlas.new(get_node("/root/Game").state)
	_atlas.closed.connect(_close_atlas)
	add_child(_atlas)


func _close_atlas() -> void:
	_atlas.queue_free()
	_atlas = null
	_panel.show()
	_main()


func _bag() -> void:
	var lines: Array = []
	var bag: Bag = get_node("/root/Game").state.bag
	for pocket in bag.pockets:
		var items: Array = []
		for id in bag.pockets[pocket]:
			items.append("%s x%d" % [GameData.item(id)["name"], bag.pockets[pocket][id]])
		lines.append("%s: %s" % [pocket.capitalize(), ", ".join(items)])
	_say(["\n".join(lines)] if not lines.is_empty() else ["Your bag is empty."])


func _journal() -> void:
	_say(journal_lines(get_node("/root/Game").state.story["flags"]))


## One page per started mystery: its title, whether it is solved and the
## clues found so far.
static func journal_lines(flags: Dictionary) -> Array:
	GameData.load_all()
	var pages: Array = []
	for id in GameData.mysteries:
		if not flags.get("mystery_%s_started" % id, false):
			continue
		var m := GameData.mystery(id)
		var solved: bool = flags.get("mystery_%s_solved" % id, false)
		var lines := ["%s (%s)" % [m["title"], "Solved" if solved else "Unsolved"]]
		for c in m["clues"]:
			if flags.get("clue_" + str(c["id"]), false):
				lines.append("- " + str(c["text"]))
		if lines.size() == 1:
			lines.append(str(m["hook"]))
			lines.append("No clues yet.")
		pages.append("\n".join(lines))
	return pages if not pages.is_empty() else ["Your Journal is empty. Keep an eye out for mysteries."]


func _save() -> void:
	_clear()
	var game := get_node("/root/Game")
	for s in game.saves.list_slots():
		if s["slot"] == SaveSystem.AUTOSAVE:
			continue
		var label := "Slot %d: %s" % [s["slot"], s.get("player_name", "Empty") if s["ok"] else "Empty"]
		var slot: int = s["slot"]
		var exists: bool = s["exists"]
		_button(label, func():
			if exists and not await _confirm("Overwrite slot %d?" % slot):
				return
			# The menu itself sets lock_reason; saving is allowed from here.
			var reason: String = game.state.lock_reason
			game.state.lock_reason = ""
			var err: Error = game.save_slot(slot)
			game.state.lock_reason = reason
			await _say(["Saved to slot %d." % slot] if err == OK else ["Could not save (%s)." % error_string(err)])
			_main())
	_button("Back", _main)


func _confirm(question: String) -> bool:
	var dlg := ConfirmationDialog.new()
	dlg.dialog_text = question
	add_child(dlg)
	dlg.popup_centered()
	var answer := [false]
	dlg.confirmed.connect(func(): answer[0] = true)
	await dlg.visibility_changed
	dlg.queue_free()
	return answer[0]
