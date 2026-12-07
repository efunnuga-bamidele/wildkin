## Save slots on disk (design doc §15.3): 3 manual slots plus the autosave,
## atomic writes with a .bak of the previous file, SHA-256 checksum and
## versioned migrations on load.
class_name SaveSystem
extends RefCounted

const CURRENT_VERSION := Migrations.CURRENT_VERSION
const AUTOSAVE := 0
const MANUAL_SLOTS := [1, 2, 3]
const DEFAULT_DIR := "user://saves"

var base_dir: String
## Returns the unix time used to stamp meta.updated_at. Tests replace it.
var clock: Callable = func() -> int: return int(Time.get_unix_time_from_system())


func _init(dir: String = DEFAULT_DIR) -> void:
	base_dir = dir.trim_suffix("/")


func path_for(slot: int) -> String:
	if slot == AUTOSAVE:
		return base_dir + "/autosave.json"
	return base_dir + "/slot_%d.json" % slot


## Stamps meta (version, slot, updated time, checksum) on `state` and writes it.
func save(slot: int, state: GameState) -> Error:
	if slot != AUTOSAVE and slot not in MANUAL_SLOTS:
		return ERR_PARAMETER_RANGE_ERROR
	if not state.can_save():
		return ERR_BUSY
	state.meta["save_version"] = CURRENT_VERSION
	state.meta["game_version"] = GameState.GAME_VERSION
	state.meta["slot"] = slot
	state.meta["updated_at"] = clock.call()
	var d := state.to_dict()
	var err := _write(path_for(slot), d)
	if err == OK:
		state.meta["checksum"] = d["meta"]["checksum"]
	return err


func autosave(state: GameState) -> Error:
	return save(AUTOSAVE, state)


## Returns {ok, state, recovered_from_backup, error}. Falls back to the .bak
## when the main file is missing, unreadable or fails its checksum.
func load(slot: int) -> Dictionary:
	var result := {"ok": false, "state": null, "recovered_from_backup": false, "error": OK}
	var path := path_for(slot)
	var r := _read(path)
	if r["error"] != OK:
		var bak := _read(path + ".bak")
		if bak["error"] != OK:
			result["error"] = r["error"]
			return result
		r = bak
		result["recovered_from_backup"] = true
	result["ok"] = true
	result["state"] = GameState.from_dict(r["data"])
	return result


func delete(slot: int) -> void:
	var path := path_for(slot)
	for p in [path, path + ".bak", path + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


## One summary per manual slot, then the autosave, for the title screen.
func list_slots() -> Array:
	var out: Array = []
	for slot in MANUAL_SLOTS + [AUTOSAVE]:
		var s := {"slot": slot, "exists": FileAccess.file_exists(path_for(slot))
			or FileAccess.file_exists(path_for(slot) + ".bak"), "ok": false}
		if s["exists"]:
			var r := self.load(slot)  # bare load() is the global resource loader
			if r["ok"]:
				var st: GameState = r["state"]
				s.merge({
					"ok": true,
					"player_name": st.player["name"],
					"playtime_seconds": st.meta["playtime_seconds"],
					"sigils": st.story["sigils"].size(),
					"bonded": st.bonded_count(),
					"map_id": st.player["map_id"],
					"updated_at": st.meta["updated_at"],
					"party": st.party.members.map(func(k): return k.species_id),
				}, true)
		out.append(s)
	return out


## The loadable slot (manual or autosave) saved most recently, or -1.
func most_recent() -> int:
	var best := -1
	var best_time := -1
	for s in list_slots():
		if s["ok"] and int(s["updated_at"]) > best_time:
			best = s["slot"]
			best_time = int(s["updated_at"])
	return best


## Copies a slot's file to an absolute path (desktop backups).
func export_to(slot: int, abs_path: String) -> Error:
	var r := _read(path_for(slot))
	if r["error"] != OK:
		return r["error"]
	return DirAccess.copy_absolute(path_for(slot), abs_path)


## Validates (checksum, version) and writes a backup file into `slot`.
func import_from(abs_path: String, slot: int) -> Error:
	if slot != AUTOSAVE and slot not in MANUAL_SLOTS:
		return ERR_PARAMETER_RANGE_ERROR
	var r := _read(abs_path)
	if r["error"] != OK:
		return r["error"]
	var d: Dictionary = GameState.from_dict(r["data"]).to_dict()
	d["meta"]["slot"] = slot
	return _write(path_for(slot), d)


## SHA-256 hex of the canonical JSON of `d` with meta.checksum blanked. The
## parse round trip makes a fresh dict and one read from disk hash the same.
static func checksum(d: Dictionary) -> String:
	var copy: Dictionary = JSON.parse_string(JSON.stringify(d))
	copy["meta"]["checksum"] = ""
	return JSON.stringify(copy, "", true).sha256_text()


## Sets d.meta.checksum and writes atomically: .tmp, then the old file to
## .bak, then rename the .tmp over the main file.
func _write(path: String, d: Dictionary) -> Error:
	var err := DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	if err != OK:
		return err
	d["meta"]["checksum"] = checksum(d)
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	var stored := f.store_string(JSON.stringify(d, "\t", true))
	f.flush()
	f.close()
	if not stored:
		DirAccess.remove_absolute(tmp)
		return ERR_FILE_CANT_WRITE
	# Only a save that verifies becomes the backup, so a corrupt main file can
	# never overwrite a good .bak.
	if FileAccess.file_exists(path) and _read(path)["error"] == OK:
		err = DirAccess.copy_absolute(path, path + ".bak")
		if err != OK:
			return err
	err = DirAccess.rename_absolute(tmp, path)
	if err != OK and FileAccess.file_exists(path):
		# Some platforms (Windows, some Android storage) refuse to rename onto an
		# existing file. The old file is either backed up above or corrupt.
		DirAccess.remove_absolute(path)
		err = DirAccess.rename_absolute(tmp, path)
	return err


## Returns {error, data}: data is the checksum-verified, migrated save dict.
func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"error": ERR_FILE_NOT_FOUND}
	var json := JSON.new()  # instance parse: bad files fail quietly, no engine error
	if json.parse(FileAccess.get_file_as_string(path)) != OK:
		return {"error": ERR_FILE_CORRUPT}
	var parsed: Variant = json.data
	if typeof(parsed) != TYPE_DICTIONARY or typeof(parsed.get("meta")) != TYPE_DICTIONARY:
		return {"error": ERR_FILE_CORRUPT}
	if str(parsed["meta"].get("checksum", "")) != checksum(parsed):
		return {"error": ERR_FILE_CORRUPT}
	var migrated := Migrations.migrate(parsed)
	if migrated.is_empty():
		return {"error": ERR_FILE_UNRECOGNIZED}
	return {"error": OK, "data": migrated}
