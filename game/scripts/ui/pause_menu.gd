## Overworld pause menu: Party, Bag, Save, Title. Emits `closed`.
extends CanvasLayer

signal closed

var _box := VBoxContainer.new()


func _ready() -> void:
	layer = 40
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	panel.position = Vector2(get_viewport().get_visible_rect().size.x - 300, 60)
	panel.custom_minimum_size = Vector2(260, 0)
	add_child(panel)
	_box.add_theme_constant_override("separation", 8)
	panel.add_child(_box)
	_main()


func _clear() -> void:
	for c in _box.get_children():
		c.queue_free()


func _button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 52)
	b.add_theme_font_size_override("font_size", 24)
	b.pressed.connect(cb)
	_box.add_child(b)
	return b


func _main() -> void:
	_clear()
	_button("Party", _party).grab_focus.call_deferred()
	_button("Bag", _bag)
	_button("Save", _save)
	_button("Title", func(): _close(); get_node("/root/Router").change_scene(get_node("/root/Router").TITLE))
	_button("Close", _close)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("menu"):
		get_viewport().set_input_as_handled()
		_close()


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


func _bag() -> void:
	var lines: Array = []
	var bag: Bag = get_node("/root/Game").state.bag
	for pocket in bag.pockets:
		var items: Array = []
		for id in bag.pockets[pocket]:
			items.append("%s x%d" % [GameData.item(id)["name"], bag.pockets[pocket][id]])
		lines.append("%s: %s" % [pocket.capitalize(), ", ".join(items)])
	_say(["\n".join(lines)] if not lines.is_empty() else ["Your bag is empty."])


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
