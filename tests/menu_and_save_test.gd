extends SceneTree

const GameScript = preload("res://scripts/game.gd")
const SpriteBank = preload("res://scripts/sprite_bank.gd")
const TEST_SAVE_DIR := "/tmp/valombre_save_test"


func _initialize() -> void:
	call_deferred("_run")


func _clear_inputs(game: Node) -> void:
	game.just_keys.clear()
	game.joy_just.clear()
	game.joy_stick_just.clear()


func _press_key(game: Node, key: int) -> void:
	_clear_inputs(game)
	game.just_keys.append(key)


func _run() -> void:
	var game = GameScript.new()
	root.add_child(game)
	game.save_manager.set_override_dir(TEST_SAVE_DIR)
	game.save_manager.delete_save("MAX")
	game.saved_games_cache = game.save_manager.list_saves()

	# 1. Start on title screen
	if game.state != "title":
		_fail("Expected initial state 'title', got '%s'" % game.state)
		return

	# 2. Title -> New Game (new_name)
	_press_key(game, KEY_SPACE)
	game._update_title()
	if game.state != "new_name":
		_fail("Expected 'new_name', got '%s'" % game.state)
		return

	# Back from new_name slot 0 -> title
	_press_key(game, KEY_ESCAPE)
	game._update_new_name(0.016)
	if game.state != "title":
		_fail("Back from new_name slot 0 should return to 'title', got '%s'" % game.state)
		return

	# Re-enter new_name and type "MAX"
	_press_key(game, KEY_ENTER)
	game._update_title()
	_press_key(game, KEY_M)
	game._update_new_name(0.016)
	_press_key(game, KEY_A)
	game._update_new_name(0.016)
	_press_key(game, KEY_X)
	game._update_new_name(0.016)
	if game.active_save_name != "MAX":
		_fail("Expected save name 'MAX', got '%s'" % game.active_save_name)
		return

	# Confirm on slot 2 -> player_count
	_press_key(game, KEY_ENTER)
	game._update_new_name(0.016)
	if game.state != "player_count":
		_fail("Expected 'player_count', got '%s'" % game.state)
		return

	# Back from player_count -> new_name
	_press_key(game, KEY_ESCAPE)
	game._update_player_count()
	if game.state != "new_name":
		_fail("Back from player_count should return to 'new_name', got '%s'" % game.state)
		return

	# Return to player_count and select 2 players
	_press_key(game, KEY_ENTER)
	game._update_new_name(0.016)
	_press_key(game, KEY_RIGHT)
	game._update_player_count()
	if game.selected_player_count != 2:
		_fail("Expected 2 players selected, got %d" % game.selected_player_count)
		return

	# Confirm -> hero_select
	_press_key(game, KEY_SPACE)
	game._update_player_count()
	if game.state != "hero_select":
		_fail("Expected 'hero_select', got '%s'" % game.state)
		return

	# Back from hero_select with nothing locked -> player_count
	_press_key(game, KEY_ESCAPE)
	game._update_hero_select(0.016)
	if game.state != "player_count":
		_fail("Back from empty hero_select should return to 'player_count', got '%s'" % game.state)
		return

	# Re-enter hero_select; verify spell description fields, difficulty column layout & hold-to-view toggle
	_press_key(game, KEY_SPACE)
	game._update_player_count()
	for cdata in game.CLASSES:
		if str(cdata.get("attack_desc", "")).is_empty() or str(cdata.get("special_desc", "")).is_empty() or str(cdata.get("ulti_desc", "")).is_empty():
			_fail("Class %s must define attack_desc, special_desc, ulti_desc" % str(cdata.get("name", "?")))
			return
	for gidx in range(game.HERO_SELECT_GRID.size()):
		var gcol := gidx % 3
		var expected_diff := gcol + 1
		var gcid: int = game.HERO_SELECT_GRID[gidx]
		if int(game.CLASSES[gcid]["difficulty"]) != expected_diff:
			_fail("HERO_SELECT_GRID col %d must have difficulty %d (got class %s with %s)" % [gcol, expected_diff, str(game.CLASSES[gcid]["name"]), str(game.CLASSES[gcid]["difficulty"])])
			return
	_clear_inputs(game)
	game.test_info_held[game.KEYBOARD_DEVICE] = true
	game._update_hero_select(0.016)
	if not bool(game.hero_info_held[0]):
		_fail("Holding info button should set hero_info_held[0] to true")
		return
	# Move cursor while holding info: overlay stays open on new class (Mage 1 -> Archer 0)
	_press_key(game, KEY_RIGHT)
	game._update_hero_select(0.016)
	if int(game.hero_cursors[0]) != 0 or not bool(game.hero_info_held[0]):
		_fail("Moving cursor while holding info should keep overlay open on Archer (0)")
		return
	# Release info: overlay disappears immediately; return cursor to Mage (1)
	game.test_info_held.clear()
	_press_key(game, KEY_LEFT)
	game._update_hero_select(0.016)
	if bool(game.hero_info_held[0]) or int(game.hero_cursors[0]) != 1:
		_fail("Releasing info button should immediately clear hero_info_held[0]")
		return

	# J1 locks Mage (class 1, col 0 row 0)
	_press_key(game, KEY_SPACE)
	game._update_hero_select(0.016)
	if not game.hero_locked[0] or game.hero_cursors[0] != 1:
		_fail("J1 should have locked Mage (1)")
		return

	# Try to move J2 onto Mage (1) from Archer (0) and lock -> must be blocked!
	_press_key(game, KEY_LEFT)
	game._update_hero_select(0.016)
	if game.hero_cursors[1] != 1:
		_fail("Expected J2 cursor on 1 to test lock blocking, got %d" % game.hero_cursors[1])
		return
	_press_key(game, KEY_SPACE)
	game._update_hero_select(0.016)
	if game.hero_locked[1]:
		_fail("J2 must NOT be able to lock already taken class 1 (Mage)")
		return
	if float(game.hero_feedback_timers[1]) <= 0.0:
		_fail("Expected feedback shake timer when attempting locked class")
		return

	# Move J2 to Paladin (7, col 0 row 2) via Down*2 and lock -> auto ready_confirm!
	_press_key(game, KEY_DOWN)
	game._update_hero_select(0.016)
	_press_key(game, KEY_DOWN)
	game._update_hero_select(0.016)
	if game.hero_cursors[1] != 7:
		_fail("Expected J2 cursor on Paladin (7), got %d" % game.hero_cursors[1])
		return
	_press_key(game, KEY_SPACE)
	game._update_hero_select(0.016)
	if game.state != "ready_confirm":
		_fail("Expected auto transition to 'ready_confirm', got '%s'" % game.state)
		return

	# Back from ready_confirm unlocks J2 and returns to hero_select
	_press_key(game, KEY_ESCAPE)
	game._update_ready_confirm()
	if game.state != "hero_select" or game.hero_locked[1]:
		_fail("Back from ready_confirm should unlock J2 and return to 'hero_select'")
		return

	# Move J2 to Archer (0) and lock -> ready_confirm
	game.hero_cursors[1] = 0
	_press_key(game, KEY_SPACE)
	game._update_hero_select(0.016)
	if game.state != "ready_confirm":
		_fail("Expected 'ready_confirm' after J2 locks Archer")
		return

	# Confirm ready -> intro_story
	_press_key(game, KEY_SPACE)
	game._update_ready_confirm()
	if game.state != "intro_story":
		_fail("Expected 'intro_story', got '%s'" % game.state)
		return
	if game.players.size() != 2 or int(game.players[0]["class_id"]) != 1 or int(game.players[1]["class_id"]) != 0:
		_fail("Expected party [Mage(1), Archer(0)]")
		return

	# Advance through all 4 intro slides (testing back on slide 1 too)
	game.intro_chars = 999.0
	_press_key(game, KEY_SPACE)
	game._update_intro_story(0.016)
	if game.intro_slide != 1:
		_fail("Expected slide 1, got %d" % game.intro_slide)
		return
	_press_key(game, KEY_ESCAPE)
	game._update_intro_story(0.016)
	if game.intro_slide != 0:
		_fail("Expected back to slide 0, got %d" % game.intro_slide)
		return
	for _i in range(4):
		game.intro_chars = 999.0
		_press_key(game, KEY_SPACE)
		game._update_intro_story(0.016)
	if game.state != "game":
		_fail("Expected 'game' after finishing intro slides, got '%s'" % game.state)
		return

	# 3. Move to Chapter 1 end checkpoint, modify progress & complete Chapter 1 (auto-save!)
	var boss_point: Vector2 = game.world_gen.dungeon_data["boss_point"]
	game.players[0]["pos"] = boss_point
	game.players[1]["pos"] = boss_point + Vector2(36.0, 0.0)
	game.players[0]["level"] = 3
	game.players[0]["damage"] = 32.5
	game.players[0]["atk_upgrades"] = 2
	game.reliquaries_collected = 1
	game.cleared_dungeons["chapter1_castle"] = true
	game.boss_defeated = true
	game.boss_drop_taken = true
	game.game_time = 123.5
	if not game.complete_chapter(1):
		_fail("complete_chapter(1) failed to save")
		return
	if not game.save_manager.save_exists("MAX"):
		_fail("Expected save_MAX.json to exist")
		return
	if game.save_toast_timer <= 0.0:
		_fail("Expected save toast timer to activate")
		return

	# 4. Return to title -> Load Game -> Verify restored data & end-of-chapter resume
	game._return_to_title()
	if game.state != "title":
		_fail("Expected 'title' after _return_to_title")
		return
	_press_key(game, KEY_DOWN)
	game._update_title()
	_press_key(game, KEY_SPACE)
	game._update_title()
	if game.state != "load_game" or game.saved_games_cache.is_empty():
		_fail("Expected 'load_game' with saved MAX entry")
		return
	_press_key(game, KEY_SPACE)
	game._update_load_game()
	if game.state != "game":
		_fail("Expected 'game' after loading save")
		return
	if game.active_save_name != "MAX" or game.players.size() != 2:
		_fail("Loaded save mismatch: name=%s players=%d" % [game.active_save_name, game.players.size()])
		return
	if int(game.players[0]["level"]) != 3 or int(game.players[0]["atk_upgrades"]) != 2 or game.reliquaries_collected != 1:
		_fail("Loaded player stats mismatch: lvl=%d atk_upg=%d rel=%d" % [int(game.players[0]["level"]), int(game.players[0]["atk_upgrades"]), game.reliquaries_collected])
		return
	if game.completed_chapter != 1 or game.current_chapter != 2:
		_fail("Loaded chapter mismatch: done=%d cur=%d" % [game.completed_chapter, game.current_chapter])
		return
	if game.world_gen.map_theme != "castle" or game.world_gen.chapter_id != 2:
		_fail("Loading post-Ch1 save should launch Chapter 2 castle map (got theme=%s ch=%d)" % [game.world_gen.map_theme, game.world_gen.chapter_id])
		return
	if Vector2(game.players[0]["pos"]).distance_to(game.world_gen.start_pos) >= 120.0:
		_fail("Expected resumed player near Ch2 start_pos %s, got %s" % [str(game.world_gen.start_pos), str(game.players[0]["pos"])])
		return
	if not game.cleared_dungeons.has("chapter1_castle"):
		_fail("Expected chapter1_castle kept in cleared_dungeons when launching Ch2")
		return
	if game.game_time < 120.0:
		_fail("Expected game_time restored (>=120.0), got %f" % game.game_time)
		return

	# 4a. 7-chapter world map, Exit Portal + Victory Animation, and Boss Respawn on Replay
	var expected_shorts := ["Foret", "Chateau", "Donjon", "Jungle", "Desert", "Enfer / Lave", "Plaines / Village"]
	if game.CHAPTERS.size() != expected_shorts.size():
		_fail("Expected 7 chapters on world map, got %d" % game.CHAPTERS.size())
		return
	for ci in range(expected_shorts.size()):
		if str(game.CHAPTERS[ci].get("short", "")) != expected_shorts[ci]:
			_fail("Chapter %d short name mismatch: expected '%s', got '%s'" % [ci + 1, expected_shorts[ci], str(game.CHAPTERS[ci].get("short", ""))])
			return

	# Check Exit Portal opened after picking up chapter1_castle reliquary -> Victory -> Chapter Map
	game._finish_cinematic(true)
	game.state = "game"
	game.chapter_exit_portal = {}
	game.enemies.clear()
	game.dungeon_drops["chapter1_castle"] = game.players[0]["pos"]
	game._interact(game.players[0])
	if game.chapter_exit_portal.is_empty():
		_fail("Picking up chapter1_castle reliquary must open chapter_exit_portal")
		return
	game.chapter_exit_portal["open_time"] = 0.6
	game.players[0]["pos"] = game.chapter_exit_portal["pos"]
	game._update_game(0.05)
	if game.state != "chapter_clear":
		_fail("Stepping into Exit Portal must trigger 'chapter_clear' victory animation (got '%s')" % game.state)
		return
	game._update_chapter_clear(float(game.CHAPTER_CLEAR_DURATION) + 0.1)
	if game.state != "chapter_select":
		_fail("Finishing victory animation must transition to 'chapter_select' (got '%s')" % game.state)
		return
	if float(game.map_party_t) != 0.0 or int(game.chapter_select_index) != 1:
		_fail("After clearing Ch1, map party should start at 0.0 and target index 1 (got t=%s idx=%d)" % [str(game.map_party_t), int(game.chapter_select_index)])
		return
	_clear_inputs(game)
	game._update_chapter_select(0.25)
	if float(game.map_party_t) <= 0.0 or float(game.map_party_t) >= 1.0:
		_fail("Map party should animate smoothly along trail toward Ch2 (got t=%s)" % str(game.map_party_t))
		return

	# Ch2 is unlocked AND playable -> launches Chapter 2 while preserving stats!
	game.chapter_select_from_pause = false
	game.chapter_select_index = 1
	_press_key(game, KEY_SPACE)
	game._update_chapter_select(0.016)
	if game.state != "game" or game.current_chapter != 2 or game.world_gen.map_theme != "castle":
		_fail("Selecting playable Ch2 should launch Chapter 2 castle (got state=%s ch=%d theme=%s)" % [game.state, game.current_chapter, game.world_gen.map_theme])
		return
	if int(game.players[0]["level"]) != 3 or int(game.players[0]["atk_upgrades"]) != 2:
		_fail("Launching Ch2 must preserve level and upgrades")
		return

	# Ch3 is locked (unplayable) -> stays on chapter_select with toast
	game.state = "chapter_select"
	game.chapter_select_index = 2
	game.notification_time = 0.0
	_press_key(game, KEY_SPACE)
	game._update_chapter_select(0.016)
	if game.state != "chapter_select" or game.notification_time <= 0.0:
		_fail("Selecting locked Ch3 should remain on 'chapter_select' and show notification toast")
		return

	# Ch1 replay keeps level/upgrades, resets to PARTY_START, and RESPawns end bosses!
	game.chapter_select_index = 0
	_press_key(game, KEY_SPACE)
	game._update_chapter_select(0.016)
	if game.state != "game" or game.current_chapter != 1:
		_fail("Selecting playable Ch1 from chapter_select should launch game at chapter 1 (got state=%s ch=%d)" % [game.state, game.current_chapter])
		return
	if int(game.players[0]["level"]) != 3 or int(game.players[0]["atk_upgrades"]) != 2:
		_fail("Replaying Ch1 must preserve level and upgrades")
		return
	if Vector2(game.players[0]["pos"]).distance_to(game.PARTY_START) >= 120.0:
		_fail("Replaying Ch1 must place players near PARTY_START")
		return
	if game.cleared_dungeons.has("chapter1_castle"):
		_fail("Replaying Ch1 must erase 'chapter1_castle' from cleared_dungeons so bosses respawn")
		return
	var boss_trig: Vector2 = game.world_gen.dungeon_data["boss_trigger"]
	game.enemies.clear()
	for p_bt in game.players:
		p_bt["pos"] = boss_trig
	game._check_chapter1_story(boss_trig.x)
	var has_boss := false
	for e_chk in game.enemies:
		if bool(e_chk.get("boss", false)):
			has_boss = true
			break
	if not game.boss_spawned or not has_boss:
		_fail("Replaying Ch1 and reaching boss_trigger must spawn bosses (boss_spawned=%s enemies=%d)" % [str(game.boss_spawned), game.enemies.size()])
		return

	# 4b. Backward compatibility: legacy save dict lacking checkpoint_pos / cleared_dungeons / triggered_beats
	var legacy_save := {
		"version": 1,
		"save_name": "OLD",
		"chapter_completed": 1,
		"current_chapter": 2,
		"reliquaries_collected": 1,
		"play_time": 90.0,
		"players": [
			{"slot": 0, "class_id": 6, "level": 2, "xp": 10, "next_xp": 80, "max_hp": 211.0, "damage": 22.0, "magic_power": 1.0, "skill_power": 1.0, "skill_rank": 1, "armor": 0.30, "atk_upgrades": 1, "mag_upgrades": 0, "arm_upgrades": 0},
		],
	}
	game._start_from_save(legacy_save)
	if game.current_chapter != 2 or game.world_gen.map_theme != "castle":
		_fail("Legacy post-Ch1 save should launch Chapter 2 castle (got ch=%d theme=%s)" % [game.current_chapter, game.world_gen.map_theme])
		return
	if Vector2(game.players[0]["pos"]).distance_to(game.world_gen.start_pos) >= 120.0:
		_fail("Legacy post-Ch1 save should place player at Ch2 start_pos %s, got %s" % [str(game.world_gen.start_pos), str(game.players[0]["pos"])])
		return
	if int(game.players[0]["level"]) != 2 or int(game.players[0]["atk_upgrades"]) != 1:
		_fail("Legacy save should preserve player level and upgrades when entering Ch2")
		return

	# 5. Delete save with confirmation
	game._return_to_title()
	game.title_index = 1
	_press_key(game, KEY_SPACE)
	game._update_title()
	_press_key(game, KEY_DELETE)
	game._update_load_game()
	if not game.load_delete_confirm:
		_fail("Expected load_delete_confirm to be true")
		return
	_press_key(game, KEY_ESCAPE)
	game._update_load_game()
	if game.load_delete_confirm or not game.save_manager.save_exists("MAX"):
		_fail("Cancelling delete must keep save_MAX.json")
		return
	_press_key(game, KEY_DELETE)
	game._update_load_game()
	_press_key(game, KEY_SPACE)
	game._update_load_game()
	if game.save_manager.save_exists("MAX"):
		_fail("Confirming delete must remove save_MAX.json")
		return

	# 6. Batocera P1-P4 controller ordering from SDL_GAMECONTROLLERCONFIG
	var sdl_cfg := (
		"030000005e0400008e02000014010000,Microsoft X-Box 360 pad,platform:Linux,a:b0,b:b1,\n"
		+ "030000005e0400008e02000014010000,Microsoft X-Box 360 pad,platform:Linux,a:b0,b:b1,\n"
		+ "03000000550900001072000011010000,NVIDIA Corporation NVIDIA Controller v01.03,platform:Linux,a:b6,b:b7,\n"
		+ "030000005e0400008e02000014010000,Microsoft X-Box 360 pad,platform:Linux,a:b0,b:b1,"
	)
	game._load_batocera_controller_order(sdl_cfg)
	var ordered: Array[int] = game._get_ordered_joypads(
		[0, 1, 2, 3],
		{
			0: "03000000550900001072000011010000",
			1: "030000005e0400008e02000014010000",
			2: "030000005e0400008e02000014010000",
			3: "030000005e0400008e02000014010000",
		},
		{
			0: "NVIDIA Corporation NVIDIA Controller v01.03",
			1: "Microsoft X-Box 360 pad",
			2: "Microsoft X-Box 360 pad",
			3: "Microsoft X-Box 360 pad",
		}
	)
	if ordered != [1, 2, 0, 3]:
		_fail("Expected Batocera pad order [1, 2, 0, 3], got %s" % str(ordered))
		return

	# 7. Pre-baked tile render columns populated by WorldGen
	if game.world_gen.walk_tiles_by_col.is_empty() or game.world_gen.cliff_tiles_by_col.is_empty():
		_fail("Expected walk_tiles_by_col and cliff_tiles_by_col to be pre-baked after configure()")
		return

	# 8. Pixel-exact horizontal flip caching in SpriteBank (no negative Rect2 widths for gl_compatibility)
	var warrior_sheet: Dictionary = SpriteBank.get_hero_sheet(6, "run")
	if warrior_sheet.is_empty():
		_fail("Expected Warrior run sheet to load for flip test")
		return
	var w_tex: Texture2D = warrior_sheet["tex"]
	var w_ftex: Texture2D = SpriteBank._get_flipped_tex(w_tex)
	if w_ftex == null or w_ftex != SpriteBank._get_flipped_tex(w_tex):
		_fail("Expected flipped Warrior texture to be created and cached")
		return
	var w_sw: int = int(w_tex.get_width())
	var w_sh: int = int(w_tex.get_height())
	var w_fw: int = int(warrior_sheet["fw"])
	var w_cols: int = int(warrior_sheet["cols"])
	if int(w_ftex.get_width()) != w_sw or int(w_ftex.get_height()) != w_sh:
		_fail("Flipped Warrior texture size mismatch")
		return
	var w_orig_img: Image = w_tex.get_image()
	var w_flip_img: Image = w_ftex.get_image()
	if w_orig_img.is_compressed():
		w_orig_img = w_orig_img.duplicate()
		w_orig_img.decompress()
	var w_opaque_checked := 0
	for col_check in [0, w_cols - 1]:
		var src_fx: int = w_sw - (col_check + 1) * w_fw
		for sy in range(0, w_sh, 4):
			for sx in range(0, w_fw, 4):
				var p_orig: Color = w_orig_img.get_pixel(col_check * w_fw + (w_fw - 1 - sx), sy)
				var p_flip: Color = w_flip_img.get_pixel(src_fx + sx, sy)
				if p_orig != p_flip:
					_fail("Warrior flipped pixel mismatch at col=%d (%d,%d)" % [col_check, sx, sy])
					return
				if p_orig.a > 0.5:
					w_opaque_checked += 1
	if w_opaque_checked == 0:
		_fail("Expected opaque pixels checked in Warrior flip test")
		return

	var goblin_frames: Array[Texture2D] = SpriteBank.get_0x72_frames("goblin", "run")
	if goblin_frames.is_empty():
		_fail("Expected Goblin run frame to load for flip test")
		return
	var g_tex: Texture2D = goblin_frames[0]
	var g_ftex: Texture2D = SpriteBank._get_flipped_tex(g_tex)
	if g_ftex == null or g_ftex != SpriteBank._get_flipped_tex(g_tex):
		_fail("Expected flipped Goblin texture to be created and cached")
		return
	var g_w: int = int(g_tex.get_width())
	var g_h: int = int(g_tex.get_height())
	var g_orig_img: Image = g_tex.get_image()
	var g_flip_img: Image = g_ftex.get_image()
	if g_orig_img.is_compressed():
		g_orig_img = g_orig_img.duplicate()
		g_orig_img.decompress()
	var g_opaque_checked := 0
	for gy in range(g_h):
		for gx in range(g_w):
			var gp_orig: Color = g_orig_img.get_pixel(g_w - 1 - gx, gy)
			var gp_flip: Color = g_flip_img.get_pixel(gx, gy)
			if gp_orig != gp_flip:
				_fail("Goblin flipped pixel mismatch at (%d,%d)" % [gx, gy])
				return
			if gp_orig.a > 0.5:
				g_opaque_checked += 1
	if g_opaque_checked == 0:
		_fail("Expected opaque pixels checked in Goblin flip test")
		return

	# 9. FX spritesheet frame widths match actual PNG strip dimensions
	var rs_fx: Dictionary = SpriteBank.get_ninja_fx_sheet("rock_spike")
	var sm_fx: Dictionary = SpriteBank.get_ninja_fx_sheet("smoke_ring")
	if int(rs_fx.get("fw", 0)) != 54 or int(rs_fx.get("cols", 0)) != 10:
		_fail("Expected rock_spike fw=54 cols=10 (got fw=%s cols=%s)" % [str(rs_fx.get("fw", 0)), str(rs_fx.get("cols", 0))])
		return
	if int(sm_fx.get("fw", 0)) != 30 or int(sm_fx.get("cols", 0)) != 8:
		_fail("Expected smoke_ring fw=30 cols=8 (got fw=%s cols=%s)" % [str(sm_fx.get("fw", 0)), str(sm_fx.get("cols", 0))])
		return

	# 10. AI floating island world map asset & varied decorative monster sheets load cleanly
	var island_tex: Texture2D = SpriteBank.get_world_map_tex()
	if island_tex == null or int(island_tex.get_width()) != 1280 or int(island_tex.get_height()) != 720:
		_fail("Expected 1280x720 floating island world map texture")
		return
	for mname in ["Butterfly", "Dragon", "BlueBat", "SpiderRed", "Flam"]:
		var msh: Dictionary = SpriteBank.get_ninja_monster_sheet(mname)
		if msh.is_empty():
			_fail("Expected non-empty ninja monster sheet for '%s'" % mname)
			return

	# 11. All 9 classes expose valid pixel-art skill icons (enabled & Disabled) + dash/potion
	for cid in range(game.CLASSES.size()):
		for sk in ["attack", "special", "ulti", "dash", "potion"]:
			var tex_on: Texture2D = SpriteBank.get_class_skill_icon(cid, sk, false)
			if tex_on == null:
				_fail("Missing enabled skill icon for class %d slot '%s'" % [cid, sk])
				return
			if sk != "attack":
				var tex_off: Texture2D = SpriteBank.get_class_skill_icon(cid, sk, true)
				if tex_off == null:
					_fail("Missing disabled skill icon for class %d slot '%s'" % [cid, sk])
					return

	print("All menu flow, multi-player lock/gray, intro, save/load, portal/victory/map, boss replay, Batocera pad order, tile bake, sprite flip, FX slice, and skill icon tests passed")
	quit(0)


func _fail(message: String) -> void:
	push_error(message)
	quit(1)
