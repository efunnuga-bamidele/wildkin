extends "res://tests/test_case.gd"

const Overworld := preload("res://scripts/overworld/overworld.gd")
const StoryRunner := preload("res://scripts/overworld/story_runner.gd")


func test_qualities_follow_the_kins_stats() -> void:
	var k := Kin.create("pipwind", 30, Rng.new(1))
	eq(Contest.quality(k, "might"), k.stat("atk"), "Might is attack")
	eq(Contest.quality(k, "grace"), k.stat("spd"), "Grace is speed")
	eq(Contest.quality(k, "wit"), k.stat("foc"), "Wit is focus")
	k.friendship = 255
	var fond := Contest.quality(k, "charm")
	k.friendship = 0
	check(fond > Contest.quality(k, "charm"), "a fond kin has more Charm")


func test_ranks_open_in_order() -> void:
	eq(Contest.open_ranks({}), ["normal"], "only Normal at first")
	eq(Contest.open_ranks({"contest_wit_normal": true}), ["normal", "great"], "a Normal win opens Great")
	eq(Contest.open_ranks({"contest_wit_normal": true, "contest_might_great": true}), ["normal", "great", "master"], "a Great win opens Master")


func test_a_strong_kin_wins_and_is_paid_once() -> void:
	var host: Dictionary = Overworld.load_map("voltara")["npcs"].filter(func(n): return n["id"] == "contest_host_marlo")[0]
	var r := StoryRunner.new(GameState.new_game("Ivy", Rng.new(5)), Rng.new(7))
	r.auto = true
	r.state.story["flags"]["starter"] = "sproutle"
	r.state.party.add(Kin.create("tempestral", 70, Rng.new(1)))
	var coins: int = r.state.player["coins"]
	r.picks = [2, 0, 0]
	await r.run(host["script"])
	check(r.state.story["flags"].get("contest_might_normal", false), "a level 70 kin wins Normal Might")
	eq(r.state.player["coins"], coins + 1500, "the first win pays the prize")
	r.picks = [2, 0, 0]
	await r.run(host["script"])
	eq(r.state.player["coins"], coins + 1500, "a repeat win pays nothing more")
	for c in [0, 1, 2, 3]:
		r.picks = [c, 1, 0]
		await r.run(host["script"])
	check(r.state.story["flags"].get("quest_contest_star_done", false), "four Great wins make a Contest Star")


func test_a_weak_kin_loses_at_master_rank() -> void:
	var rows := Contest.judge(Kin.create("pebbun", 5, Rng.new(1)), "might", "master", Rng.new(2))
	check(not rows[0][2], "a level 5 kin does not top a Master contest")
	eq(rows.size(), 4, "three rivals and the player")
