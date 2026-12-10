## Closing credits over Brookhollow. The same Continue action works with touch
## and a keyboard, and returning leaves the overworld scene in place.
extends CanvasLayer

signal finished


func _ready() -> void:
	layer = 60
	var backdrop := TextureRect.new()
	backdrop.texture = preload("res://assets/areas/brookhollow_town.png")
	backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)

	var shade := ColorRect.new()
	shade.color = Color(0.05, 0.12, 0.11, 0.84)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 18)
	center.add_child(content)
	_add_line(content, "Wildkin", 64)
	_add_line(content, "The lanterns stay lit", 30)
	_add_line(content, "An original creature-bonding adventure", 23)
	_add_line(content, "Made with Godot", 20)
	var button := Button.new()
	button.text = "Return to Brookhollow"
	button.custom_minimum_size = Vector2(360, 66)
	button.add_theme_font_size_override("font_size", 26)
	button.pressed.connect(func(): finished.emit())
	content.add_child(button)
	button.grab_focus()


func _add_line(parent: Control, words: String, font_size: int) -> void:
	var line := Label.new()
	line.text = words
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.add_theme_font_size_override("font_size", font_size)
	line.add_theme_color_override("font_color", Color("#fff3cf"))
	parent.add_child(line)
