extends RefCounted

# Persistent JSON save manager with automatic Batocera / portable path resolution.

const SAVE_SUBDIR := "chroniques_de_valombre"
const SAVE_VERSION := 1
const ALLOWED_CHARS := "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"

var override_dir: String = ""


func set_override_dir(path: String) -> void:
	override_dir = path


func get_save_dir() -> String:
	# 1. Explicit runtime override (used by tests or launcher)
	if not override_dir.is_empty():
		return override_dir

	# CLI flag: --save-dir=<path>
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--save-dir="):
			var flag_path := arg.substr("--save-dir=".length()).strip_edges()
			if not flag_path.is_empty():
				return flag_path
	for arg in OS.get_cmdline_args():
		if arg.begins_with("--save-dir="):
			var flag_path := arg.substr("--save-dir=".length()).strip_edges()
			if not flag_path.is_empty():
				return flag_path

	# 2. Environment variables (Batocera port launcher or custom config)
	var direct_env := OS.get_environment("VALOMBRE_SAVE_DIR").strip_edges()
	if not direct_env.is_empty():
		return direct_env
	var batocera_env := OS.get_environment("BATOCERA_SAVE_DIR").strip_edges()
	if not batocera_env.is_empty():
		return batocera_env.path_join(SAVE_SUBDIR)

	# 3. Auto-detect Batocera Linux (/userdata/saves)
	if OS.get_name() == "Linux" and DirAccess.dir_exists_absolute("/userdata/saves"):
		return "/userdata/saves".path_join(SAVE_SUBDIR)

	# 4. Portable mode when exported (.portable marker or existing saves/ next to binary)
	if not OS.has_feature("editor"):
		var exe_dir := OS.get_executable_path().get_base_dir()
		if FileAccess.file_exists(exe_dir.path_join(".portable")) or DirAccess.dir_exists_absolute(exe_dir.path_join("saves")):
			return exe_dir.path_join("saves")

	# 5. Standard Godot user directory fallback
	return ProjectSettings.globalize_path("user://saves")


func ensure_save_dir() -> Error:
	var dir_path := get_save_dir()
	if DirAccess.dir_exists_absolute(dir_path):
		return OK
	return DirAccess.make_dir_recursive_absolute(dir_path)


func sanitize_name(raw_name: String) -> String:
	var upper := raw_name.to_upper()
	var out := ""
	for i in range(upper.length()):
		var ch := upper[i]
		if ALLOWED_CHARS.find(ch) != -1:
			out += ch
			if out.length() >= 3:
				break
	while out.length() < 3:
		out += "A"
	return out


func get_save_path(save_name: String) -> String:
	var clean := sanitize_name(save_name)
	return get_save_dir().path_join("save_%s.json" % clean)


func save_exists(save_name: String) -> bool:
	return FileAccess.file_exists(get_save_path(save_name))


func save_game(
	save_name: String,
	chapter_completed: int,
	current_chapter: int,
	players: Array,
	reliquaries: int,
	play_time: float,
	extra_state: Dictionary = {}
) -> bool:
	var err := ensure_save_dir()
	if err != OK:
		push_error("Impossible de creer le dossier de sauvegarde : %s (err=%d)" % [get_save_dir(), err])
		return false

	var clean_name := sanitize_name(save_name)
	var saved_players: Array[Dictionary] = []
	for i in range(players.size()):
		var p: Dictionary = players[i]
		saved_players.append({
			"slot": i,
			"class_id": int(p.get("class_id", 0)),
			"level": int(p.get("level", 1)),
			"xp": int(p.get("xp", 0)),
			"next_xp": int(p.get("next_xp", 50)),
			"max_hp": float(p.get("max_hp", 100.0)),
			"damage": float(p.get("damage", 15.0)),
			"magic_power": float(p.get("magic_power", 1.0)),
			"skill_power": float(p.get("skill_power", 1.0)),
			"skill_rank": int(p.get("skill_rank", 1)),
			"armor": float(p.get("armor", 0.0)),
			"atk_upgrades": int(p.get("atk_upgrades", 0)),
			"mag_upgrades": int(p.get("mag_upgrades", 0)),
			"arm_upgrades": int(p.get("arm_upgrades", 0)),
			"pos_x": float(Vector2(p.get("pos", Vector2.ZERO)).x),
			"pos_y": float(Vector2(p.get("pos", Vector2.ZERO)).y),
		})

	var payload := {
		"version": SAVE_VERSION,
		"save_name": clean_name,
		"chapter_completed": chapter_completed,
		"current_chapter": current_chapter,
		"player_count": saved_players.size(),
		"reliquaries_collected": reliquaries,
		"play_time": play_time,
		"updated_at": int(Time.get_unix_time_from_system()),
		"checkpoint_pos": extra_state.get("checkpoint_pos", {}),
		"cleared_dungeons": extra_state.get("cleared_dungeons", []),
		"triggered_beats": extra_state.get("triggered_beats", []),
		"boss_defeated": bool(extra_state.get("boss_defeated", false)),
		"boss_drop_taken": bool(extra_state.get("boss_drop_taken", false)),
		"players": saved_players,
	}

	var json_text := JSON.stringify(payload, "\t")
	var final_path := get_save_path(clean_name)
	var tmp_path := final_path + ".tmp"

	var f := FileAccess.open(tmp_path, FileAccess.WRITE)
	if f == null:
		# Fallback to direct write if tmp open fails
		var direct := FileAccess.open(final_path, FileAccess.WRITE)
		if direct == null:
			push_error("Impossible d'ecrire la sauvegarde : %s" % final_path)
			return false
		direct.store_string(json_text)
		direct.flush()
		direct.close()
		return true

	f.store_string(json_text)
	f.flush()
	f.close()

	var rename_err := DirAccess.rename_absolute(tmp_path, final_path)
	if rename_err != OK:
		# Fallback: copy directly and clean up tmp
		var direct2 := FileAccess.open(final_path, FileAccess.WRITE)
		if direct2 == null:
			push_error("Impossible de renommer/ecrire la sauvegarde : %s (err=%d)" % [final_path, rename_err])
			return false
		direct2.store_string(json_text)
		direct2.flush()
		direct2.close()
		if FileAccess.file_exists(tmp_path):
			DirAccess.remove_absolute(tmp_path)
	return true


func load_game(save_name: String) -> Dictionary:
	var path := get_save_path(save_name)
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var raw := f.get_as_text()
	f.close()
	var parsed = JSON.parse_string(raw)
	if not (parsed is Dictionary):
		return {}
	var data: Dictionary = parsed
	if not data.has("save_name") or not data.has("players"):
		return {}
	return data


func list_saves() -> Array[Dictionary]:
	var results: Array[Dictionary] = []
	var dir_path := get_save_dir()
	if not DirAccess.dir_exists_absolute(dir_path):
		return results
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return results
	dir.list_dir_begin()
	var fname := dir.get_next()
	while fname != "":
		if not dir.current_is_dir() and fname.begins_with("save_") and fname.ends_with(".json"):
			var raw_name := fname.substr(5, fname.length() - 10)
			var data := load_game(raw_name)
			if not data.is_empty():
				results.append(data)
		fname = dir.get_next()
	dir.list_dir_end()

	results.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("updated_at", 0)) > int(b.get("updated_at", 0))
	)
	return results


func delete_save(save_name: String) -> bool:
	var path := get_save_path(save_name)
	if not FileAccess.file_exists(path):
		return false
	return DirAccess.remove_absolute(path) == OK
