## Turns the raw art in art/source/ into the game's assets in res://assets/.
## Run: godot --headless --path game -s tools/import_art.gd -- "<abs art/source dir>"
## Transparent art (kin, portraits, items, ui) loses faint glow and isolated
## specks, is cropped to its content plus padding, squared and resized.
## Scene paintings and title art retain their source resolution and aspect ratio.
extends SceneTree

const OUT_DIR := "res://assets/"
const ALPHA_CUTOFF := 0.12
const SPECK_RADIUS := 2      ## 5x5 neighbourhood
const SPECK_MIN := 6         ## fewer opaque pixels than this in it -> speck
const PADDING := 0.04
## top-level source folder -> [kind, size]
const RULES := {
	"kin": ["sprite", 512],
	"portraits": ["sprite", 512],
	"items": ["sprite", 256],
	"ui": ["sprite", 256],
	"battle_bg": ["native", 0],
	"animation": ["native", 0],
	"areas": ["copy", 0],
}


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		push_error("usage: -s tools/import_art.gd -- <abs art/source dir>")
		quit(2)
		return
	var src_root: String = args[0].trim_suffix("/")
	if DirAccess.dir_exists_absolute(src_root + "/source"):  # given the art/ dir itself
		src_root += "/source"
	var counts := {"written": 0, "skipped": 0, "failed": 0}
	for rel: String in _pngs(src_root, ""):
		var top: String = rel.get_slice("/", 0)
		if not RULES.has(top):
			continue
		var src := src_root + "/" + rel
		var dst := ProjectSettings.globalize_path(OUT_DIR + rel)
		var rule: Array = RULES[top]
		if rel in ["ui/title_background.png", "ui/title_logo.png"]:
			rule = ["native", 0]
		if FileAccess.file_exists(dst):
			var unchanged := FileAccess.get_sha256(src) == FileAccess.get_sha256(dst) if rule[0] == "native" \
				else FileAccess.get_modified_time(dst) >= FileAccess.get_modified_time(src)
			if unchanged:
				counts["skipped"] += 1
				continue
		var err := _convert(src, dst, rule[0], rule[1])
		if err == OK:
			counts["written"] += 1
			print("  wrote %s" % rel)
		else:
			counts["failed"] += 1
			print("  FAILED %s (%s)" % [rel, error_string(err)])
	print("import_art: %d written, %d up to date, %d failed" % [counts["written"], counts["skipped"], counts["failed"]])
	quit(1 if counts["failed"] > 0 else 0)


## Relative paths of every .png under root/rel, sorted.
func _pngs(root: String, rel: String) -> Array:
	var out: Array = []
	var dir := root + ("/" + rel if rel != "" else "")
	for f in DirAccess.get_files_at(dir):
		if f.to_lower().ends_with(".png"):
			out.append((rel + "/" if rel != "" else "") + f)
	for d in DirAccess.get_directories_at(dir):
		out.append_array(_pngs(root, (rel + "/" if rel != "" else "") + d))
	out.sort()
	return out


func _convert(src: String, dst: String, kind: String, size: int) -> Error:
	var err := DirAccess.make_dir_recursive_absolute(dst.get_base_dir())
	if err != OK:
		return err
	if kind == "native":
		return DirAccess.copy_absolute(src, dst)
	var img := Image.load_from_file(src)
	if img == null or img.is_empty():
		return ERR_FILE_CANT_READ
	match kind:
		"sprite":
			img = sprite(img, size)
		"copy":
			img.convert(Image.FORMAT_RGB8)
	return img.save_png(dst)


## Cleans a transparent image and fits it, centred, into a size x size square.
static func sprite(src: Image, size: int) -> Image:
	var img := src.duplicate() as Image
	img.convert(Image.FORMAT_RGBA8)
	clean_alpha(img)
	var used := img.get_used_rect()
	if used.size.x == 0 or used.size.y == 0:
		return Image.create(size, size, false, Image.FORMAT_RGBA8)
	var side := maxi(used.size.x, used.size.y)
	side += 2 * ceili(side * PADDING)
	var square := Image.create(side, side, false, Image.FORMAT_RGBA8)
	square.blit_rect(img, used, Vector2i((side - used.size.x) / 2, (side - used.size.y) / 2))
	square.fix_alpha_edges()
	square.resize(size, size, Image.INTERPOLATE_LANCZOS)
	return square


## Zeroes faint pixels (alpha < cutoff) and opaque pixels with too few opaque
## neighbours. Uses a summed-area table so each pixel costs O(1).
static func clean_alpha(img: Image) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var data := img.get_data()
	var cutoff := int(ALPHA_CUTOFF * 255.0)
	var sat := PackedInt32Array()
	sat.resize((w + 1) * (h + 1))
	for y in h:
		var row := 0
		var base := (y + 1) * (w + 1)
		var prev := y * (w + 1)
		var p := y * w * 4 + 3
		for x in w:
			if data[p] < cutoff:
				data[p] = 0
			else:
				row += 1
			sat[base + x + 1] = sat[prev + x + 1] + row
			p += 4
	for y in h:
		var y0 := maxi(0, y - SPECK_RADIUS)
		var y1 := mini(h, y + SPECK_RADIUS + 1)
		var p := y * w * 4 + 3
		for x in w:
			if data[p] != 0:
				var x0 := maxi(0, x - SPECK_RADIUS)
				var x1 := mini(w, x + SPECK_RADIUS + 1)
				var n := sat[y1 * (w + 1) + x1] - sat[y0 * (w + 1) + x1] - sat[y1 * (w + 1) + x0] + sat[y0 * (w + 1) + x0]
				if n < SPECK_MIN:
					data[p] = 0
			p += 4
	img.set_data(w, h, false, Image.FORMAT_RGBA8, data)
