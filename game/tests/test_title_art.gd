extends "res://tests/test_case.gd"


func test_title_art_retains_native_detail_and_shapes() -> void:
	var background: Texture2D = load("res://assets/ui/title_background.png")
	var logo: Texture2D = load("res://assets/ui/title_logo.png")
	eq(background.get_size(), Vector2(1536, 1024), "full title painting")
	check(logo.get_width() > 1000 and logo.get_width() >= logo.get_height() * 2,
		"the high-resolution wordmark retains its wide shape")


func test_look_picker_marks_the_chosen_look_and_crops_full_body_art() -> void:
	var Title := load("res://scripts/ui/title.gd")
	var bust: Texture2D = Title.look_icon("player_avatar")
	check(bust is AtlasTexture, "the full-body avatar is cropped for the picker")
	check(bust.get_width() == bust.get_height() and bust.get_width() < 512, "the crop is a square bust")
	check(not (Title.look_icon("player_a") is AtlasTexture), "bust portraits are used as they are")
	var b := Button.new()
	Title._style_look_button(b)
	var plain: StyleBoxFlat = b.get_theme_stylebox("normal")
	var chosen: StyleBoxFlat = b.get_theme_stylebox("pressed")
	check(chosen.border_width_top > plain.border_width_top, "the chosen look has a thicker frame")
	check(chosen.border_color != plain.border_color, "the chosen look's frame stands out")
	b.free()
