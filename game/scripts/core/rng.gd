## Seedable random source. All game randomness goes through this so a seed
## reproduces a battle exactly. Tests can queue forced values with `force()`.
class_name Rng
extends RefCounted

var _rng := RandomNumberGenerator.new()
var _forced: Array[float] = []


func _init(seed_value: int = 0) -> void:
	_rng.seed = seed_value


## Queue values in [0, 1) that the next randf() calls return, in order.
func force(values: Array) -> void:
	for v in values:
		_forced.append(float(v))


## Note: calls below use self.randf(); a bare randf() would hit the
## unseeded global function instead of this method.
func randf() -> float:
	if not _forced.is_empty():
		return _forced.pop_front()
	return _rng.randf()


## Uniform float in [from, to].
func randf_range(from: float, to: float) -> float:
	return from + (to - from) * self.randf()


## Uniform int in [from, to] inclusive.
func randi_range(from: int, to: int) -> int:
	return mini(to, from + int(floor(self.randf() * (to - from + 1))))


func chance(p: float) -> bool:
	return self.randf() < p


func pick(arr: Array) -> Variant:
	return arr[self.randi_range(0, arr.size() - 1)]


## Index chosen in proportion to the given non-negative weights.
func weighted_index(weights: Array) -> int:
	var total := 0.0
	for w in weights:
		total += w
	var r := self.randf() * total
	for i in weights.size():
		r -= weights[i]
		if r < 0.0:
			return i
	return weights.size() - 1
