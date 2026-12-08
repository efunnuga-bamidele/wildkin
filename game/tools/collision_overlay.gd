## Draws each map's collision and layering data over its background.
## Usage: godot --headless --path game -s tools/collision_overlay.gd -- <out_dir> [map_id ...]
extends SceneTree

var img: Image


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out_dir: String = args[0]
	var ids: Array = args.slice(1)
	if ids.is_empty():
		for f in DirAccess.get_files_at("res://data/maps/"):
			if f.ends_with(".json"):
				ids.append(f.get_basename())
	for id in ids:
		var m: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/maps/%s.json" % id))
		img = Image.load_from_file(ProjectSettings.globalize_path(m["image"]))
		img.convert(Image.FORMAT_RGBA8)
		print("%s %s" % [id, img.get_size()])
		for x in range(0, img.get_width(), 50):
			_line(Vector2(x, 0), Vector2(x, img.get_height() - 1), Color(1, 1, 1, 0.55 if x % 100 == 0 else 0.22))
		for y in range(0, img.get_height(), 50):
			_line(Vector2(0, y), Vector2(img.get_width() - 1, y), Color(1, 1, 1, 0.55 if y % 100 == 0 else 0.22))
		for poly in m.get("grass", []):
			_poly(_pts(poly), Color(0.2, 1, 0.2, 0.18), Color(0.2, 1, 0.2, 0.8))
		for poly in m.get("blocked", []):
			_poly(_pts(poly), Color(1, 0, 0, 0.38), Color(1, 0, 0, 1))
		for fg in m.get("foreground", []):
			var p := _pts(fg["shape"])
			_poly(p, Color(0, 0.4, 1, 0.22), Color(0, 0.5, 1, 1))
			var b := float(fg["baseline"])
			var r := _bounds(p)
			_line(Vector2(r.position.x, b), Vector2(r.end.x, b), Color(1, 0, 1, 1), 2)
		for e in m.get("exits", []):
			_rect(e["rect"], Color(0, 1, 0, 0.35), Color(0, 1, 0, 1))
		for s in m.get("signs", []):
			_rect(s["rect"], Color(1, 0, 1, 0.3), Color(1, 0, 1, 1))
		for t in m.get("triggers", []):
			_rect(t["rect"], Color(1, 0.6, 0, 0.15), Color(1, 0.6, 0, 1))
		if m.has("shrine"):
			_rect(m["shrine"]["rect"], Color(1, 1, 0, 0.2), Color(1, 1, 0, 1))
		for n in m.get("npcs", []):
			var c := Vector2(n["pos"][0], n["pos"][1])
			_disc(c, (16.0 + 6.0) / float(m.get("scale", 1.5)), Color(1, 1, 0, 0.9))
		for k in m.get("entries", {}):
			var c: Array = m["entries"][k]
			_disc(Vector2(c[0], c[1]), 16.0 / float(m.get("scale", 1.5)), Color(0, 1, 1, 0.9))
		img.save_png(out_dir.path_join("overlay_%s.png" % id))
	quit()


func _pts(flat: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(0, flat.size() - 1, 2):
		out.append(Vector2(flat[i], flat[i + 1]))
	return out


func _bounds(p: PackedVector2Array) -> Rect2:
	var r := Rect2(p[0], Vector2.ZERO)
	for v in p:
		r = r.expand(v)
	return r


func _blend(x: int, y: int, c: Color) -> void:
	if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
		return
	img.set_pixel(x, y, img.get_pixel(x, y).blend(c))


func _line(a: Vector2, b: Vector2, c: Color, w: int = 1) -> void:
	var n := int(maxf(absf(b.x - a.x), absf(b.y - a.y))) + 1
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		for dx in w:
			for dy in w:
				_blend(int(p.x) + dx, int(p.y) + dy, c)


func _poly(p: PackedVector2Array, fill: Color, edge: Color) -> void:
	var r := _bounds(p)
	for y in range(int(r.position.y), int(r.end.y) + 1):
		for x in range(int(r.position.x), int(r.end.x) + 1):
			if Geometry2D.is_point_in_polygon(Vector2(x, y), p):
				_blend(x, y, fill)
	for i in p.size():
		_line(p[i], p[(i + 1) % p.size()], edge, 2)


func _rect(a: Array, fill: Color, edge: Color) -> void:
	var r := Rect2(a[0], a[1], a[2], a[3])
	_poly(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), fill, edge)


func _disc(c: Vector2, radius: float, col: Color) -> void:
	for y in range(int(c.y - radius), int(c.y + radius) + 1):
		for x in range(int(c.x - radius), int(c.x + radius) + 1):
			if Vector2(x, y).distance_to(c) <= radius:
				_blend(x, y, Color(col, 0.45))
	for i in 48:
		var a := TAU * i / 48.0
		_blend(int(c.x + cos(a) * radius), int(c.y + sin(a) * radius), col)
