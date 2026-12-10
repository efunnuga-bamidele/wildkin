## Voltara Arcade rules: scoring for the three mini-games and the prize
## counter. Tokens are earned only by playing; nothing is bought with money.
class_name Arcade
extends RefCounted

const MATCH_KIN := ["cindrel", "drizzlet", "sproutle", "pipwind", "buzzbit", "pebbun"]
const SPRINT_ROUNDS := 5
const STACK_GOAL := 10
## prize id -> [item, amount, token cost]
const PRIZES := {
	"swift_charm": ["swift_charm", 1, 5],
	"learning_charm": ["learning_charm", 1, 15],
	"starshard": ["starshard", 1, 25],
	"master_charm": ["master_charm", 1, 40],
}
const GAMES := ["match", "sprint", "stack"]


## Six pairs of kin, shuffled.
static func match_deck(rng: Rng) -> Array:
	var deck: Array = MATCH_KIN + MATCH_KIN
	for i in range(deck.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t: Variant = deck[i]
		deck[i] = deck[j]
		deck[j] = t
	return deck


## Moves are pairs of flips. A perfect game takes one move per pair.
static func match_won(moves: int) -> bool:
	return moves <= MATCH_KIN.size() * 2


static func match_tokens(moves: int) -> int:
	return clampi(18 - moves, 2, 12)


## Reaction times in milliseconds; a false start counts as 1000.
static func sprint_average(times: Array) -> float:
	if times.is_empty():
		return 1000.0
	var total := 0.0
	for t in times:
		total += float(t)
	return total / times.size()


static func sprint_won(times: Array) -> bool:
	return times.size() >= SPRINT_ROUNDS and sprint_average(times) < 450.0


static func sprint_tokens(times: Array) -> int:
	var avg := sprint_average(times)
	if avg < 350.0:
		return 10
	if avg < 500.0:
		return 6
	return 3


## The part of the dropped stone that rests on the one below: [x, width].
## A width of 0 means the stone missed and the tower is finished.
static func stack_overlap(below_x: float, below_w: float, x: float, w: float) -> Array:
	var left := maxf(below_x, x)
	var right := minf(below_x + below_w, x + w)
	return [left, maxf(0.0, right - left)]


static func stack_won(layers: int) -> bool:
	return layers >= 8


static func stack_tokens(layers: int) -> int:
	return clampi(layers, 1, STACK_GOAL)


static func tokens(state: GameState) -> int:
	return int(state.world.get("arcade_tokens", 0))


## Adds a game's tokens and, on a win, marks that game won.
static func record(state: GameState, game: String, won: bool, earned: int) -> void:
	state.world["arcade_tokens"] = tokens(state) + earned
	if won:
		state.story["flags"]["arcade_won_" + game] = true
		if GAMES.all(func(g): return state.story["flags"].get("arcade_won_" + g, false)):
			state.story["flags"]["arcade_all_won"] = true


static func buy(state: GameState, prize: String) -> bool:
	var p: Array = PRIZES[prize]
	if tokens(state) < int(p[2]):
		return false
	state.world["arcade_tokens"] = tokens(state) - int(p[2])
	state.bag.add(str(p[0]), int(p[1]))
	return true
