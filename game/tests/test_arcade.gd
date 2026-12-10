extends "res://tests/test_case.gd"

const Overworld := preload("res://scripts/overworld/overworld.gd")
const StoryRunner := preload("res://scripts/overworld/story_runner.gd")


func test_match_deck_has_six_shuffled_pairs() -> void:
	var deck := Arcade.match_deck(Rng.new(3))
	eq(deck.size(), 12, "twelve cards")
	for k in Arcade.MATCH_KIN:
		eq(deck.count(k), 2, "%s appears twice" % k)
	check(deck != Arcade.MATCH_KIN + Arcade.MATCH_KIN, "the deck is shuffled")


func test_scoring_rewards_better_play() -> void:
	check(Arcade.match_won(6) and not Arcade.match_won(13), "few moves win Kin Match")
	check(Arcade.match_tokens(6) > Arcade.match_tokens(14), "fewer moves earn more tokens")
	check(Arcade.sprint_won([300, 320, 310, 290, 330]), "fast reactions win Spark Sprint")
	check(not Arcade.sprint_won([300, 1000, 1000, 300, 300]), "false starts lose it")
	check(Arcade.sprint_tokens([300, 300, 300, 300, 300]) > Arcade.sprint_tokens([600, 600, 600, 600, 600]), "faster earns more")
	eq(Arcade.stack_overlap(100.0, 200.0, 150.0, 200.0), [150.0, 150.0], "a partly off stone is trimmed")
	eq(Arcade.stack_overlap(100.0, 200.0, 400.0, 200.0)[1], 0.0, "a stone off the edge misses")
	check(Arcade.stack_won(8) and not Arcade.stack_won(7), "eight stones win")


func test_tokens_buy_prizes_and_three_wins_make_a_champion() -> void:
	var st := GameState.new_game("Ivy", Rng.new(1))
	check(not Arcade.buy(st, "swift_charm"), "no tokens, no prize")
	Arcade.record(st, "match", true, 10)
	Arcade.record(st, "sprint", false, 3)
	eq(Arcade.tokens(st), 13, "tokens add up")
	check(not st.story["flags"].get("arcade_all_won", false), "one win is not all three")
	check(Arcade.buy(st, "swift_charm"), "five tokens buy a Swift Charm")
	eq(Arcade.tokens(st), 8, "the price is paid")
	eq(st.bag.count("swift_charm"), 1, "the prize is in the bag")
	Arcade.record(st, "sprint", true, 6)
	Arcade.record(st, "stack", true, 9)
	check(st.story["flags"].get("arcade_all_won", false), "three wins make a champion")
	var host: Dictionary = Overworld.load_map("voltara")["npcs"].filter(func(n): return n["id"] == "arcade_host_zia")[0]
	var r := StoryRunner.new(st, Rng.new(2))
	r.auto = true
	st.story["flags"]["starter"] = "sproutle"
	r.picks = [1]
	await r.run(host["script"])
	check(st.story["flags"].get("quest_arcade_champion_done", false), "Zia completes Arcade Champion")

