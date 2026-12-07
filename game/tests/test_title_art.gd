extends "res://tests/test_case.gd"


func test_title_art_retains_native_detail_and_shapes() -> void:
	var background: Texture2D = load("res://assets/ui/title_background.png")
	var logo: Texture2D = load("res://assets/ui/title_logo.png")
	eq(background.get_size(), Vector2(1536, 1024), "full title painting")
	check(logo.get_width() > 1000 and logo.get_width() >= logo.get_height() * 2,
		"the high-resolution wordmark retains its wide shape")
