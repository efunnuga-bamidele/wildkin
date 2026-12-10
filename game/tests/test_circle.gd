extends "res://tests/test_case.gd"

const Overworld := preload("res://scripts/overworld/overworld.gd")
const StoryRunner := preload("res://scripts/overworld/story_runner.gd")


func _steward(r: StoryRunner) -> void:
	var m := Overworld.load_map("summit_sanctum")
	var npc: Dictionary = m["npcs"].filter(func(n): return n["id"] == "circle_steward")[0]
	check(StoryRunner.passes(r.state.story["flags"], npc), "the steward is there after the credits")
	await r.run(npc["script"])


func _runner() -> StoryRunner:
	var r := StoryRunner.new(GameState.new_game("Ivy", Rng.new(5)), Rng.new(7))
	r.auto = true
	r.state.story["flags"]["starter"] = "sproutle"
	r.state.story["flags"]["wildkin_credits_seen"] = true
	r.state.party.add(Kin.create("elderbramble", 70, Rng.new(1)))
	return r


func test_the_circle_is_four_battles_and_stops_at_a_loss() -> void:
	var r := _runner()
	r.battle_results = ["won", "lost"]
	await _steward(r)
	eq(r.battles.size(), 2, "a loss ends the run")
	check(not r.state.story["flags"].get("circle_won", false), "no win after a loss")
	r.battle_results = ["won", "won", "won", "won"]
	await _steward(r)
	eq(r.battles.size(), 6, "four more battles")
	check(r.state.story["flags"].get("circle_won", false), "four wins clear the Circle")
	eq(r.battles[5]["keeper_name"], "Champion Maren", "Maren is last")
	eq(r.state.bag.count("master_charm"), 1, "the prize is paid")


func test_the_circle_waits_a_week_and_comes_back_stronger() -> void:
	var r := _runner()
	r.battle_results = ["won", "won", "won", "won"]
	await _steward(r)
	var first_lv: int = r.battles[0]["enemy_party"].members[0].level
	r.battle_results = ["won", "won", "won", "won"]
	await _steward(r)
	eq(r.battles.size(), 4, "no rematch inside the week")
	r.state.world["game_minutes"] = int(r.state.world.get("game_minutes", 0)) + 7 * 1440
	await _steward(r)
	eq(r.battles.size(), 8, "the Circle returns after a week")
	eq(r.battles[4]["enemy_party"].members[0].level, first_lv + 5, "five levels higher after one clear")


func test_circle_levels_stop_at_ninety() -> void:
	eq(StoryRunner.circle_bonus(0, 70), 0, "first run at base levels")
	eq(StoryRunner.circle_bonus(2, 70), 10, "five per clear")
	eq(StoryRunner.circle_bonus(10, 70), 20, "never past level 90")
