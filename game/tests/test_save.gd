extends "res://tests/test_case.gd"

const FIXTURE_V1 := "res://tests/fixtures/save_v1.json"

var dir := "user://test_saves/%d_%d" % [Time.get_ticks_usec(), randi()]


func _system(start_time: int = 1000) -> SaveSystem:
	var sys := SaveSystem.new(dir)
	var t := [start_time]
	sys.clock = func() -> int:
		t[0] += 1
		return t[0]
	return sys


## Removes this test's directory (it holds only files).
func _cleanup() -> void:
	if not DirAccess.dir_exists_absolute(dir):
		return
	for f in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir + "/" + f)
	DirAccess.remove_absolute(dir)
	DirAccess.remove_absolute(dir.get_base_dir())  # only succeeds once empty


func _populated() -> GameState:
	var s := GameState.new_game("Rowan", Rng.new(5))
	var a := Kin.create("cindrel", 23, Rng.new(1))
	a.nickname = "Ash"
	a.status = "scorch"
	a.hp -= 9
	a.moves[0]["uses"] = 2
	var b := Kin.create("emberpup", 14, Rng.new(2))
	b.status = "drowse"
	b.status_turns = 2
	b.held_item = "learning_charm"
	s.party.add(a)
	s.party.add(b)
	s.party.add(Kin.create("sproutle", 9, Rng.new(3)))
	s.party.boxes[2][5] = Kin.create("flickit", 4, Rng.new(4))
	s.bag.add("revive_leaf", 2)
	s.bag.add("rich_salve", 1)
	s.atlas = {
		"cindrel": {"seen": 4, "bonded": true, "first_seen": 1760000000},
		"flickit": {"seen": 1, "bonded": false, "first_seen": 1760000500},
	}
	s.story["flags"] = {"met_elder": true, "ferry_fixed": false, "tutorial_step": 3}
	s.story["quest_stages"] = {"main": 4}
	s.story["sigils"] = ["ember", "tide"]
	s.story["beaten_keepers"] = ["pip"]
	s.world["respawn_timers"] = {"fernway_berry_3": 1440}
	s.stats["battles_won"] = 17
	s.meta["playtime_seconds"] = 5400
	s.options_snapshot = {"text_speed": "fast", "shared_xp": true}
	return s


func _write_text(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func test_new_game_defaults() -> void:
	var s := GameState.new_game("Rowan", Rng.new(1))
	eq(s.player["coins"], 3000, "coins")
	eq(s.player["map_id"], "brookhollow_home", "map")
	eq(s.bag.count("bond_charm"), 5, "bond charms")
	eq(s.bag.count("salve"), 3, "salves")
	check(s.party.members.is_empty(), "no kin before the starter")
	check(s.can_save(), "unlocked")


func test_round_trip_populated_state() -> void:
	var sys := _system()
	var s := _populated()
	eq(sys.save(1, s), OK, "save")
	var r := sys.load(1)
	check(r["ok"], "loaded")
	check(not r["recovered_from_backup"], "main file used")
	eq(r["state"].to_dict(), s.to_dict(), "save -> load equals original")
	eq(s.meta["checksum"].length(), 64, "sha-256 hex stored")
	eq(s.meta["save_version"], SaveSystem.CURRENT_VERSION, "version stamped")
	_cleanup()


func test_atomic_write_keeps_backup_and_no_tmp() -> void:
	var sys := _system()
	var s := _populated()
	sys.save(1, s)
	check(not FileAccess.file_exists(sys.path_for(1) + ".bak"), "no .bak on first save")
	var first := FileAccess.get_file_as_string(sys.path_for(1))
	s.player["coins"] = 7
	sys.save(1, s)
	check(not FileAccess.file_exists(sys.path_for(1) + ".tmp"), "no .tmp left")
	eq(FileAccess.get_file_as_string(sys.path_for(1) + ".bak"), first, ".bak is the previous save")
	_cleanup()


func test_tampered_save_recovers_from_backup() -> void:
	var sys := _system()
	var s := _populated()
	s.player["coins"] = 100
	sys.save(1, s)
	s.player["coins"] = 200
	sys.save(1, s)
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(sys.path_for(1)))
	d["player"]["coins"] = 999999
	_write_text(sys.path_for(1), JSON.stringify(d))
	var r := sys.load(1)
	check(r["ok"], "loaded")
	check(r["recovered_from_backup"], "flagged as recovered")
	eq(r["state"].player["coins"], 100, "backup contents")
	_cleanup()


func test_corrupt_main_never_overwrites_good_backup() -> void:
	var sys := _system()
	var s := _populated()
	s.player["coins"] = 100
	sys.save(1, s)
	s.player["coins"] = 200
	sys.save(1, s)  # .bak now holds 100
	_write_text(sys.path_for(1), "{not json")
	s.player["coins"] = 300
	sys.save(1, s)  # main was corrupt: .bak must stay 100
	_write_text(sys.path_for(1), "{not json")
	var r := sys.load(1)
	check(r["ok"], "loaded from backup")
	eq(r["state"].player["coins"], 100, "good backup kept")
	_cleanup()


func test_both_files_corrupt_is_an_error() -> void:
	var sys := _system()
	var s := _populated()
	sys.save(1, s)
	sys.save(1, s)
	_write_text(sys.path_for(1), "{not json")
	_write_text(sys.path_for(1) + ".bak", "")
	var r := sys.load(1)
	check(not r["ok"], "not loaded")
	eq(r["state"], null, "no state")
	eq(r["error"], ERR_FILE_CORRUPT, "corrupt error")
	_cleanup()


func test_v1_fixture_migrates_and_loads() -> void:
	var sys := _system()
	DirAccess.make_dir_recursive_absolute(dir)
	eq(DirAccess.copy_absolute(FIXTURE_V1, sys.path_for(2)), OK, "fixture copied")
	var r := sys.load(2)
	check(r["ok"], "v1 save loads")
	check(not r["recovered_from_backup"], "checksum of v1 file accepted")
	var st: GameState = r["state"]
	eq(st.meta["save_version"], 2, "migrated to v2")
	eq(st.player["coins"], 1234, "money renamed to coins")
	check(not st.player.has("money"), "money removed")
	eq(st.stats, {"battles_won": 0, "kin_bonded": 0, "steps": 0, "longest_streak": 0}, "stats added")
	eq(st.party.members[0].nickname, "Old Ember", "party kept")
	eq(sys.save(2, st), OK, "re-saves as current version")
	eq(sys.load(2)["state"].to_dict(), st.to_dict(), "migrated save round trips")
	eq(Migrations.migrate({"meta": {"save_version": 99}}), {}, "future version rejected")
	_cleanup()


func test_list_slots_and_most_recent() -> void:
	var sys := _system()
	eq(sys.most_recent(), -1, "nothing saved")
	var s := _populated()
	sys.save(2, s)
	sys.autosave(s)
	s.player["name"] = "Slot1"
	sys.save(1, s)
	var slots := sys.list_slots()
	eq(slots.map(func(e): return e["slot"]), [1, 2, 3, SaveSystem.AUTOSAVE], "slot order")
	eq(slots[2]["exists"], false, "slot 3 empty")
	eq(slots[0]["ok"], true, "slot 1 readable")
	eq(slots[0]["player_name"], "Slot1", "name")
	eq(slots[1]["party"], ["cindrel", "emberpup", "sproutle"], "party species")
	eq(slots[1]["sigils"], 2, "sigils")
	eq(slots[1]["bonded"], 1, "atlas bonded")
	eq(slots[1]["map_id"], "brookhollow_home", "map")
	eq(slots[1]["playtime_seconds"], 5400, "playtime")
	eq(sys.most_recent(), 1, "slot 1 newest")
	sys.autosave(s)
	eq(sys.most_recent(), SaveSystem.AUTOSAVE, "autosave newest")
	_cleanup()


func test_refuses_save_while_locked() -> void:
	var sys := _system()
	var s := _populated()
	s.lock_reason = "battle"
	check(not s.can_save(), "can_save false")
	eq(sys.save(1, s), ERR_BUSY, "refused")
	eq(sys.autosave(s), ERR_BUSY, "autosave refused")
	check(not FileAccess.file_exists(sys.path_for(1)), "nothing written")
	s.lock_reason = ""
	eq(sys.save(1, s), OK, "saves once unlocked")
	_cleanup()


func test_delete_slot() -> void:
	var sys := _system()
	var s := _populated()
	sys.save(3, s)
	sys.save(3, s)
	sys.delete(3)
	check(not FileAccess.file_exists(sys.path_for(3)), "main gone")
	check(not FileAccess.file_exists(sys.path_for(3) + ".bak"), "bak gone")
	eq(sys.load(3)["error"], ERR_FILE_NOT_FOUND, "load reports missing")
	_cleanup()


func test_export_and_import() -> void:
	var sys := _system()
	var s := _populated()
	sys.save(1, s)
	var backup := ProjectSettings.globalize_path(dir + "/backup.json")
	eq(sys.export_to(1, backup), OK, "export")
	eq(sys.import_from(backup, 3), OK, "import")
	var st: GameState = sys.load(3)["state"]
	eq(st.meta["slot"], 3, "slot rewritten")
	st.meta["slot"] = 1
	st.meta["checksum"] = s.meta["checksum"]
	eq(st.to_dict(), s.to_dict(), "imported save matches")
	_write_text(backup, FileAccess.get_file_as_string(backup).replace("Rowan", "Hacker"))
	eq(sys.import_from(backup, 2), ERR_FILE_CORRUPT, "tampered import refused")
	check(not FileAccess.file_exists(sys.path_for(2)), "nothing imported")
	_cleanup()


func test_settings_defaults_and_persistence() -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	var path := dir + "/settings.cfg"
	var st := SettingsStore.new(path)
	eq(st.load(), ERR_FILE_NOT_FOUND, "first run has no file")
	eq(st.get_value("music_volume"), 0.8, "default volume")
	eq(st.get_value("text_speed"), "fast", "default text speed")
	eq(st.get_value("one_handed"), false, "default one-handed")
	st.set_value("music_volume", 0.25)
	st.set_value("colourblind_icons", true)
	st.set_value("text_size", "large")
	eq(st.save(), OK, "save")
	var again := SettingsStore.new(path)
	eq(again.load(), OK, "load")
	eq(again.get_value("music_volume"), 0.25, "volume persisted")
	eq(again.get_value("colourblind_icons"), true, "colourblind persisted")
	eq(again.get_value("text_size"), "large", "text size persisted")
	eq(again.get_value("shared_xp"), true, "untouched default")
	var cfg := ConfigFile.new()
	cfg.load(path)
	cfg.set_value("audio", "sfx_volume", "loud")
	cfg.save(path)
	again.load()
	eq(again.get_value("sfx_volume"), 0.8, "wrong-typed value ignored")
	_cleanup()
