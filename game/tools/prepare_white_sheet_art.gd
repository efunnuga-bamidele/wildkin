## Build transparent, three-row overworld sheets from the delivered white-backed art.
## Run with: godot --headless --path game --script res://tools/prepare_white_sheet_art.gd
extends SceneTree

const ROOT := "res://assets/animation/"
const CHARACTERS := ["rowan", "lio", "lumi"]


func _initialize() -> void:
	for who in CHARACTERS:
		var turnaround := _load(ROOT + who + "_turnaround.png")
		var walk := _load(ROOT + who + "_walk.png")
		if turnaround == null or walk == null:
			quit(1)
			return
		_clear_white(turnaround)
		_clear_white(walk)
		if who != "rowan":
			# Delivered courier sheets are down/up/left/right. The renderer uses
			# down/left/up and mirrors the left row for rightward travel.
			walk = _three_row_walk(walk)
		var a := turnaround.save_png(ProjectSettings.globalize_path(ROOT + who + "_runtime_turnaround.png"))
		var b := walk.save_png(ProjectSettings.globalize_path(ROOT + who + "_runtime_walk.png"))
		if a != OK or b != OK:
			push_error("Could not save runtime sheets for " + who)
			quit(1)
			return
		print(who, ": runtime art ready")
	quit()


func _load(path: String) -> Image:
	var image := Image.new()
	if image.load(ProjectSettings.globalize_path(path)) != OK:
		push_error("Could not load " + path)
		return null
	image.convert(Image.FORMAT_RGBA8)
	return image


func _clear_white(image: Image) -> void:
	for y in image.get_height():
		for x in image.get_width():
			var color := image.get_pixel(x, y)
			if color.a < 0.01:
				continue
			var low := minf(color.r, minf(color.g, color.b))
			var high := maxf(color.r, maxf(color.g, color.b))
			if high - low > 0.16:
				continue
			# Generated paper is subtly off-white and grainy, not a flat 255.
			# Clear that light neutral range while retaining the darker cream
			# clothing, painted shadows and skin highlights.
			var matte := clampf((0.87 - low) / 0.08, 0.0, 1.0)
			if matte >= 1.0:
				continue
			if matte <= 0.0:
				image.set_pixel(x, y, Color.TRANSPARENT)
				continue
			image.set_pixel(x, y, Color(color.r, color.g, color.b, color.a * matte))


func _three_row_walk(source: Image) -> Image:
	var height := roundi(float(source.get_height()) / 4.0)
	var output := Image.create_empty(source.get_width(), height * 3, false, Image.FORMAT_RGBA8)
	output.fill(Color.TRANSPARENT)
	for target_row in 3:
		var source_row: int = [0, 2, 1][target_row]
		var y0 := source_row * source.get_height() / 4
		var y1 := (source_row + 1) * source.get_height() / 4
		var strip := source.get_region(Rect2i(0, y0, source.get_width(), y1 - y0))
		strip.resize(source.get_width(), height, Image.INTERPOLATE_LANCZOS)
		output.blit_rect(strip, Rect2i(0, 0, strip.get_width(), height), Vector2i(0, target_row * height))
	return output
