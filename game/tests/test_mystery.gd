extends "res://tests/test_case.gd"

const StoryRunner := preload("res://scripts/overworld/story_runner.gd")
const PauseMenu := preload("res://scripts/ui/pause_menu.gd")

const GLIM := "vanishing_glimmerfin"


func _runner(picks: Array = []) -> StoryRunner:
	var r := StoryRunner.new(GameState.new_game("Ivy", Rng.new(5)), Rng.new(7))
	r.auto = true
	r.picks = picks
	return r


func _lines(r: StoryRunner) -> Array:
	return r.said.map(func(e): return e[1])


func _option(id: String, text: String) -> int:
	return GameData.mystery(id)["options"].find(text)


func test_mysteries_data_is_complete() -> void:
	GameData.load_all()
	eq(GameData.mysteries.size(), 8, "eight mysteries")
	eq(GameData.mysteries.keys()[0], GLIM, "the Glimmerfin case comes first")
	var clue_ids := {}
	for id in GameData.mysteries:
		var m := GameData.mystery(id)
		eq(m["id"], id, id + " id matches its key")
		for f in ["title", "hook", "question", "hint", "answer"]:
			check(str(m.get(f, "")) != "", "%s has %s" % [id, f])
		check(m["options"].size() >= 2, id + " has options")
		check(m["answer"] in m["options"], id + " answer is an option")
		check(not m["clues"].is_empty(), id + " has clues")
		for c in m["clues"]:
			check(not clue_ids.has(c["id"]), "clue id %s is unique" % c["id"])
			clue_ids[c["id"]] = true
			check(str(c["text"]) != "", "%s clue %s has text" % [id, c["id"]])
		for item in m["reward"]["items"]:
			check(GameData.items.has(item), "%s reward item %s exists" % [id, item])
	eq(GameData.mystery(GLIM)["title"], "The Vanishing Glimmerfin", "title from the GDD")


func test_start_mystery_and_add_clue_set_flags_once() -> void:
	var r := _runner()
	var steps := [{"do": "start_mystery", "mystery": GLIM},
		{"do": "add_clue", "mystery": GLIM, "clue": "glimmerfin_torn_net"}]
	r.run(steps)
	var f: Dictionary = r.state.story["flags"]
	check(f.get("mystery_%s_started" % GLIM, false), "started flag")
	check(f.get("clue_glimmerfin_torn_net", false), "clue flag")
	check(not f.has("clue_glimmerfin_night_boats"), "other clues untouched")
	eq(r.said.size(), 2, "announced and noted")
	check("gold-dyed netting" in _lines(r)[1], "clue text shown")
	r.run(steps)
	eq(r.said.size(), 2, "nothing repeats once found")


func test_deduce_wrong_answer_hints_then_retries_until_right() -> void:
	var m := GameData.mystery(GLIM)
	var wrong := _option(GLIM, "A storm in the bay")
	var right := _option(GLIM, m["answer"])
	var r := _runner([wrong, right])
	var coins: int = r.state.player["coins"]
	var charms := r.state.bag.count("tide_charm")
	r.run([{"do": "deduce", "mystery": GLIM}])
	var f: Dictionary = r.state.story["flags"]
	check(f.get("mystery_%s_solved" % GLIM, false), "solved")
	eq(_lines(r).filter(func(l): return l == m["question"]).size(), 2, "asked twice")
	check(m["hint"] in _lines(r), "the wrong answer showed the hint")
	eq(r.state.player["coins"], coins + int(m["reward"]["coins"]), "reward coins")
	eq(r.state.bag.count("tide_charm"), charms + int(m["reward"]["items"]["tide_charm"]), "reward items")
	var said := r.said.size()
	r.picks = [right]
	r.run([{"do": "deduce", "mystery": GLIM}])
	eq(r.said.size(), said, "a solved mystery is not asked again")
	eq(r.state.player["coins"], coins + int(m["reward"]["coins"]), "reward paid once")


func test_deduce_wrong_answers_alone_leave_it_unsolved() -> void:
	var wrong := _option(GLIM, "The harbourmaster")
	var r := _runner([wrong, wrong])
	var coins: int = r.state.player["coins"]
	r.run([{"do": "deduce", "mystery": GLIM}, {"do": "set_flag", "flag": "after"}])
	var f: Dictionary = r.state.story["flags"]
	check(not f.has("mystery_%s_solved" % GLIM), "not solved")
	eq(_lines(r).filter(func(l): return l == GameData.mystery(GLIM)["hint"]).size(), 2, "a hint per wrong answer")
	check(f.get("after", false), "the script went on once picks ran out")
	eq(r.state.player["coins"], coins, "no reward")


func test_deduce_not_yet_leaves_without_answering() -> void:
	var r := _runner([GameData.mystery(GLIM)["options"].size(), 0])
	r.run([{"do": "deduce", "mystery": GLIM}])
	eq(r.said.size(), 1, "asked once, then left")
	eq(r.picks, [0], "no further picks used")
	check(not r.state.story["flags"].has("mystery_%s_solved" % GLIM), "not solved")


func test_journal_lists_started_mysteries_clues_and_solved_state() -> void:
	var flags := {}
	eq(PauseMenu.journal_lines(flags).size(), 1, "empty journal page")
	eq(PauseMenu.journal_lines(flags)[0], "No investigations recorded yet.", "explains the investigation list is empty")
	flags["clue_ghost_lights_letters"] = true  # a clue of an unstarted mystery stays hidden
	flags["mystery_%s_started" % GLIM] = true
	var pages := PauseMenu.journal_lines(flags)
	eq(pages.size(), 1, "one started mystery")
	check(pages[0].begins_with("The Vanishing Glimmerfin (Unsolved)"), "title and state")
	check("No clues yet." in pages[0], "no clues yet")
	flags["clue_glimmerfin_night_boats"] = true
	flags["mystery_%s_solved" % GLIM] = true
	pages = PauseMenu.journal_lines(flags)
	check(pages[0].begins_with("The Vanishing Glimmerfin (Solved)"), "solved state")
	check("unlit boats" in pages[0], "found clue listed")
	check(not ("gold-dyed" in pages[0]), "unfound clue hidden")
	check(not ("No clues yet." in pages[0]), "no placeholder once a clue is found")
