## Test helper: can the player actually walk to everything on a map?
## Flood-fills a grid of feet positions (map source pixels) from the map's
## spawn entry. A position is standable when the player's collision circle
## (Overworld.FEET_RADIUS, at the feet, scaled into source pixels) touches no
## blocked polygon, no NPC body and no map edge. Then every entry, exit and
## trigger must contain a reached position, and every NPC, sign and shrine must
## be interactable from one: the talk probe a reached position casts in one of
## the four facings lands where Overworld.interact() would accept it.
extends RefCounted

const Overworld := preload("res://scripts/overworld/overworld.gd")
const STEP := 4.0
const FACINGS := [Vector2.DOWN, Vector2.UP, Vector2.LEFT, Vector2.RIGHT]

var map: Dictionary
var size := Vector2.ZERO
var radius := 0.0
var npc_gap := 0.0
var reach := 0.0
var _polys: Array[PackedVector2Array] = []
var _bounds: Array[Rect2] = []
var _npcs: Array[Vector2] = []
var _cols := 0
var _rows := 0
var _state := PackedByteArray()  ## 0 unknown, 1 blocked, 2 free, 3 reached


func _init(m: Dictionary) -> void:
	map = m
	var s := float(m.get("scale", 1.5))
	radius = Overworld.FEET_RADIUS / s
	# The player's circle meets an NPC's (FEET_RADIUS + 6) body.
	npc_gap = (Overworld.FEET_RADIUS * 2.0 + 6.0) / s
	reach = Overworld.TALK_REACH / s
	size = load(m["image"]).get_size()
	for flat in m.get("blocked", []):
		var p := PackedVector2Array()
		for i in range(0, flat.size() - 1, 2):
			p.append(Vector2(flat[i], flat[i + 1]))
		var r := Rect2(p[0], Vector2.ZERO)
		for v in p:
			r = r.expand(v)
		_polys.append(p)
		_bounds.append(r.grow(radius))
	for n in m.get("npcs", []):
		_npcs.append(Vector2(n["pos"][0], n["pos"][1]))
	_cols = int(size.x / STEP) + 1
	_rows = int(size.y / STEP) + 1
	_state.resize(_cols * _rows)
	_flood()


## Everything on the map the player cannot reach; empty when all is reachable.
static func problems(id: String) -> Array[String]:
	return new(Overworld.load_map(id)).unreachable()


func unreachable() -> Array[String]:
	var out: Array[String] = []
	var entries: Dictionary = map.get("entries", {})
	for key in entries:
		if not _reached_near(_v(entries[key])):
			out.append("entry %s" % key)
	for e in map.get("exits", []):
		if not _reached_in(_rect(e["rect"])):
			out.append("exit %s" % e["id"])
	for t in map.get("triggers", []):
		if not _reached_in(_rect(t["rect"])):
			out.append("trigger %s" % t.get("id", t["rect"]))
	for n in map.get("npcs", []):
		var at := _v(n["pos"])
		if not _talkable(func(probe): return probe.distance_to(at) < reach, Rect2(at, Vector2.ZERO).grow(reach * 2.0)):
			out.append("npc %s" % n["id"])
	for s in map.get("signs", []):
		var r := _rect(s["rect"])
		if not _talkable(func(probe): return r.has_point(probe), r.grow(reach)):
			out.append("sign %s" % s.get("id", s.get("text", s["rect"])))
	if map.has("shrine"):
		var r := _rect(map["shrine"]["rect"]).grow(12)
		if not _talkable(func(probe): return r.has_point(probe), r.grow(reach)):
			out.append("shrine")
	return out


func is_reached(p: Vector2) -> bool:
	var c := _cell(p)
	return c >= 0 and _state[c] == 3


## Whether the player's feet circle fits at p.
func standable(p: Vector2) -> bool:
	if p.x < radius or p.y < radius or p.x > size.x - radius or p.y > size.y - radius:
		return false
	for n in _npcs:
		if p.distance_to(n) < npc_gap:
			return false
	for i in _polys.size():
		if not _bounds[i].has_point(p):
			continue
		var poly := _polys[i]
		if Geometry2D.is_point_in_polygon(p, poly):
			return false
		for j in poly.size():
			if Geometry2D.get_closest_point_to_segment(p, poly[j], poly[(j + 1) % poly.size()]).distance_to(p) < radius:
				return false
	return true


func _flood() -> void:
	var entries: Dictionary = map.get("entries", {})
	if entries.is_empty():
		return
	var seed := _nearest_free(_v(entries.get("start", entries.values()[0])))
	if seed < 0:
		return
	_state[seed] = 3
	var queue := [seed]
	var head := 0
	while head < queue.size():
		var c: int = queue[head]
		head += 1
		var x := c % _cols
		var y := c / _cols
		for d in [[1, 0], [-1, 0], [0, 1], [0, -1]]:
			var nx: int = x + d[0]
			var ny: int = y + d[1]
			if nx < 0 or ny < 0 or nx >= _cols or ny >= _rows:
				continue
			var n := ny * _cols + nx
			if _free(n) and _state[n] != 3:
				_state[n] = 3
				queue.append(n)


func _free(c: int) -> bool:
	if _state[c] == 0:
		_state[c] = 2 if standable(_pos(c)) else 1
	return _state[c] >= 2


## The free grid cell closest to p, within a few steps; -1 if none.
func _nearest_free(p: Vector2) -> int:
	var best := -1
	var best_d := INF
	var c0 := _cell(p)
	if c0 < 0:
		return -1
	for dy in range(-3, 4):
		for dx in range(-3, 4):
			var x := c0 % _cols + dx
			var y := c0 / _cols + dy
			if x < 0 or y < 0 or x >= _cols or y >= _rows:
				continue
			var c := y * _cols + x
			if _free(c) and _pos(c).distance_to(p) < best_d:
				best = c
				best_d = _pos(c).distance_to(p)
	return best


func _reached_near(p: Vector2) -> bool:
	var c := _nearest_free(p)
	return c >= 0 and _state[c] == 3


func _reached_in(r: Rect2) -> bool:
	return _any_reached(r, func(p): return r.has_point(p))


func _talkable(accepts: Callable, area: Rect2) -> bool:
	return _any_reached(area, func(p):
		for f in FACINGS:
			if accepts.call(p + f * reach):
				return true
		return false)


func _any_reached(area: Rect2, ok: Callable) -> bool:
	for y in range(maxi(0, int(area.position.y / STEP)), mini(_rows - 1, int(area.end.y / STEP)) + 1):
		for x in range(maxi(0, int(area.position.x / STEP)), mini(_cols - 1, int(area.end.x / STEP)) + 1):
			var c := y * _cols + x
			if _state[c] == 3 and ok.call(_pos(c)):
				return true
	return false


func _cell(p: Vector2) -> int:
	var x := int(roundf(p.x / STEP))
	var y := int(roundf(p.y / STEP))
	if x < 0 or y < 0 or x >= _cols or y >= _rows:
		return -1
	return y * _cols + x


func _pos(c: int) -> Vector2:
	return Vector2(c % _cols, c / _cols) * STEP


static func _v(a: Array) -> Vector2:
	return Vector2(a[0], a[1])


static func _rect(a: Array) -> Rect2:
	return Rect2(a[0], a[1], a[2], a[3])
