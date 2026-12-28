extends SceneTree

const GameScript = preload("res://scripts/game.gd")
const SpriteBank = preload("res://scripts/sprite_bank.gd")
const TEST_SAVE_DIR := "/tmp/valombre_ch2_test"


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
	await process_frame

	game.save_manager.set_override_dir(TEST_SAVE_DIR)
	game.save_manager.delete_save("CH2")
	game.active_save_name = "CH2"

	# 1. Verify all new Chapter 2 sprites load cleanly with expected dimensions
	var check_textures := [
		SpriteBank.get_castle_floor_tex(1),
		SpriteBank.get_castle_floor_tex(8),
		SpriteBank.get_castle_wall_tex("mid"),
		SpriteBank.get_castle_wall_tex("top"),
		SpriteBank.get_castle_wall_tex("column"),
		SpriteBank.get_castle_banner_tex("red"),
		SpriteBank.get_castle_banner_tex("blue"),
		SpriteBank.get_castle_door_tex(false),
		SpriteBank.get_castle_door_tex(true),
		SpriteBank.get_castle_button_tex("blue", false),
		SpriteBank.get_castle_button_tex("red", true),
		SpriteBank.get_castle_lever_tex(false),
		SpriteBank.get_castle_lever_tex(true),
		SpriteBank.get_castle_prop_tex("skull"),
	]
	for t in check_textures:
		if t == null:
			_fail("Missing castle texture in SpriteBank")
			return
	for k_idx in [54, 63, 70, 75, 76, 77, 78, 79, 80, 82]:
		if SpriteBank.get_kenney_tile_tex(k_idx) == null:
			_fail("Missing Kenney cart/rail tile_%04d.png in SpriteBank" % k_idx)
			return
	if SpriteBank.get_castle_spike_frames().size() != 4:
		_fail("Expected 4 floor spike frames")
		return
	if SpriteBank.get_castle_fountain_frames("blue", "basin").size() != 3:
		_fail("Expected 3 blue fountain basin frames")
		return
	var v_sheet := SpriteBank.get_enemy_sheet("Maitre-Chien Varkor", true, "idle", "castle_bridge")
	var c_sheet := SpriteBank.get_enemy_sheet("Commandant d'Acier", true, "idle", "castle_throne")
	var f_sheet := SpriteBank.get_enemy_sheet("Esprit de Braise", true, "idle", "castle_throne")
	var d_sheet := SpriteBank.get_enemy_sheet("Chien de garde", false, "run", "castle_bridge")
	if v_sheet.is_empty() or int(v_sheet["fw"]) != 50:
		_fail("Expected Varkor DemonCyclop sheet fw=50")
		return
	if c_sheet.is_empty() or int(c_sheet["fw"]) != 82:
		_fail("Expected Commandant TenguRed sheet fw=82")
		return
	if f_sheet.is_empty() or int(f_sheet["fw"]) != 50:
		_fail("Expected Esprit de Braise GiantFlam sheet fw=50")
		return
	if d_sheet.is_empty() or int(d_sheet["fw"]) != 18 or int(d_sheet["fh"]) != 17:
		_fail("Expected Chien de garde DogBlack sheet 18x17")
		return

	# 2. Validate all sounds including new Chapter 2 IDs
	var sfx_errs: Array[String] = game.sfx.validate_all_sounds()
	if not sfx_errs.is_empty():
		_fail("Sound validation failed: %s" % str(sfx_errs))
		return

	# 3. Launch Chapter 2 with 2 players & verify map structure + pre-baked columns
	game.players.clear()
	game._join_player(game.KEYBOARD_DEVICE, 6) # Guerrier
	game._join_player(-101, 0) # Archer
	game.players[0]["level"] = 2
	game.players[0]["atk_upgrades"] = 1
	game.current_chapter = 2
	game.completed_chapter = 1
	game._launch_chapter(2)
	var wg = game.world_gen
	var T := 64.0

	if wg.chapter_id != 2 or wg.map_theme != "castle":
		_fail("Expected Ch2 castle map active")
		return
	if wg.walk_tiles_by_col.is_empty() or wg.cliff_tiles_by_col.is_empty():
		_fail("Expected pre-baked castle tile columns")
		return
	# Verify both horizontal & vertical corridors are walkable
	for check_pt in [
		Vector2(10.0 * T, 31.0 * T), # Vestibule horizontal
		Vector2(21.0 * T, 18.0 * T), # Galerie vertical North
		Vector2(40.0 * T, 7.5 * T),  # Salle des Sceaux
		Vector2(56.0 * T, 7.5 * T),  # Pont des Douves
		Vector2(76.0 * T, 22.0 * T), # Descente des Remparts vertical South
		Vector2(127.0 * T, 22.0 * T),# Montee Royale vertical North
		Vector2(130.0 * T, 6.5 * T), # Salle du Trone
	]:
		if not wg.is_passable_terrain(check_pt):
			_fail("Expected passable castle corridor point: %s" % str(check_pt))
			return
	# Chasm viaduct must NOT be walkable off the cart
	if wg.is_passable_terrain(Vector2(100.0 * T, 33.0 * T)):
		_fail("Chasm viaduct must NOT be walkable off the moving cart")
		return

	# 4. Opening in-game cinematic locks player movement, moves camera, and skips cleanly
	if not game.cinematic_active:
		_fail("Expected opening cinematic 'ch2_intro' to be active on Ch2 start")
		return
	var locked_start: Vector2 = game.players[0]["pos"]
	game.cinematic_lock_timer = 0.0
	game._update_game(0.25)
	if Vector2(game.players[0]["pos"]).distance_to(locked_start) > 0.1:
		_fail("Players must NOT move during in-game cinematic")
		return
	game._update_camera(0.5)
	_press_key(game, KEY_ESCAPE)
	game._update_game(0.016)
	if game.cinematic_active:
		_fail("Skipping cinematic with Escape must end cinematic_active")
		return
	if bool(game.castle_gates["entrance_gate"]["open"]):
		_fail("Skipping intro cinematic must still execute mandatory 'slam_entrance_gate' action")
		return

	# 5. Rockslide cinematic blocks East shortcut physically
	var east_shortcut := Vector2(26.0 * T, 15.0 * T)
	if not wg.is_passable_terrain(east_shortcut):
		_fail("East shortcut should start passable before rockslide cinematic")
		return
	game.players[0]["pos"] = Vector2(21.0 * T, 15.0 * T)
	game.players[1]["pos"] = Vector2(21.0 * T, 15.5 * T)
	game._update_chapter2_mechanics(0.016)
	if not game.cinematic_active:
		_fail("Entering gallery junction should trigger rockslide cinematic")
		return
	game.cinematic_lock_timer = 0.0
	_press_key(game, KEY_TAB)
	game._update_game(0.016)
	if wg.is_passable_terrain(east_shortcut):
		_fail("Rockslide must physically block East shortcut after cinematic")
		return

	# 6. Escort NPC Marin advances when party is nearby
	var marin_start: Vector2 = game.escort_npc["pos"]
	game.players[0]["pos"] = marin_start + Vector2(0.0, 40.0)
	game.players[1]["pos"] = marin_start + Vector2(24.0, 40.0)
	game._update_chapter2_mechanics(0.5)
	if Vector2(game.escort_npc["pos"]).distance_to(marin_start) < 20.0:
		_fail("Escort NPC Marin should move North when party follows closely")
		return

	# 7. Floor spikes cycle & deal damage when active
	var sp0: Dictionary = game.floor_spikes[0]
	sp0["phase"] = 3.0
	sp0["disabled"] = false
	sp0["hit_cd"].clear()
	var hp_before := float(game.players[0]["hp"])
	game.players[0]["pos"] = sp0["pos"]
	game._update_chapter2_mechanics(0.05)
	if float(game.players[0]["hp"]) >= hp_before:
		_fail("Active floor spikes must damage player standing on them")
		return

	# 8. Adaptive Coop Puzzle (2 players -> 2 plates) opens puzzle_gate; lever disables spikes
	game.players[0]["hp"] = float(game.players[0]["max_hp"])
	game.players[0]["pos"] = game.castle_levers[0]["pos"]
	game._pull_castle_lever(0)
	if not bool(game.puzzle_state["spikes_disabled"]):
		_fail("Pulling a puzzle lever must disable floor spikes in Salle des Sceaux")
		return
	if bool(game.castle_gates["puzzle_gate"]["open"]):
		_fail("puzzle_gate must stay closed before plates are held")
		return
	game.players[0]["pos"] = game.castle_plates[0]["pos"]
	game.players[1]["pos"] = game.castle_plates[1]["pos"]
	for _k in range(15):
		game._update_chapter2_mechanics(0.1)
	if not bool(game.puzzle_state["solved"]) or not bool(game.castle_gates["puzzle_gate"]["open"]):
		_fail("Holding both coop plates must solve puzzle and open puzzle_gate")
		return

	# 9. Solo Puzzle mode (1 player -> 2 levers + 1 central plate)
	game.players.resize(1)
	game.players[0]["pos"] = Vector2(40.0 * T, 7.5 * T)
	game._populate_chapter2(false)
	game._finish_cinematic(true)
	if game.castle_plates.size() != 1 or not bool(game.puzzle_state["solo_mode"]):
		_fail("Expected solo mode with 1 central plate for 1 player")
		return
	game._pull_castle_lever(0)
	game._pull_castle_lever(1)
	game.players[0]["pos"] = game.castle_plates[0]["pos"]
	for _k in range(15):
		game._update_chapter2_mechanics(0.1)
	if not bool(game.puzzle_state["solved"]) or not bool(game.castle_gates["puzzle_gate"]["open"]):
		_fail("Solo lever+plate puzzle must solve and open puzzle_gate")
		return

	# 10. Moving Armored Cart: board, cross chasm, survive ambush pause without softlock, arrive East Dock
	game.players.clear()
	game._join_player(game.KEYBOARD_DEVICE, 6)
	game._join_player(-101, 8) # All-melee team to verify zero softlock!
	var c_start: Vector2 = game.moving_cart["pos"]
	game.players[0]["pos"] = c_start + Vector2(-20, 0)
	game.players[1]["pos"] = c_start + Vector2(20, 0)
	for _k in range(8):
		game._update_moving_cart(0.1)
	if str(game.moving_cart["state"]) != "moving":
		_fail("Cart should start moving once all living heroes board (state=%s)" % str(game.moving_cart["state"]))
		return
	for _k in range(130):
		game._update_moving_cart(0.1)
		if str(game.moving_cart["state"]) == "ambush_pause":
			break
	if str(game.moving_cart["state"]) != "ambush_pause":
		_fail("Cart should pause for mid-viaduct ambush")
		return
	# Verify cart ambush monsters spawned with drop_in / fly_in animations
	var saw_drop := false
	var saw_fly := false
	var sample_drop: Dictionary = {}
	var bids: Array = game.moving_cart["boarded_enemy_ids"]
	for e_amb in game.enemies:
		if not bids.has(int(e_amb.get("id", -1))):
			continue
		var em := str(e_amb.get("entry_mode", ""))
		if em == "drop_in" and float(e_amb.get("entry_time", 0.0)) > 0.0:
			saw_drop = true
			if sample_drop.is_empty():
				sample_drop = e_amb
		elif em == "fly_in" and float(e_amb.get("entry_time", 0.0)) > 0.0:
			saw_fly = true
	if not saw_drop or not saw_fly:
		_fail("Cart ambush must spawn both drop_in and fly_in animated monsters (drop=%s fly=%s)" % [str(saw_drop), str(saw_fly)])
		return
	# Verify airborne drop_in enemy is invulnerable & untargetable until landing!
	var saved_enemies: Array = game.enemies.duplicate()
	game.enemies.clear()
	game.enemies.append(sample_drop)
	var drop_hp_before := float(sample_drop["hp"])
	game.players[0]["pos"] = Vector2(sample_drop["pos"])
	if game._nearest_enemy_index(Vector2(sample_drop["pos"]), 200.0) != -1:
		_fail("Airborne drop_in enemy must NOT be targetable")
		return
	game._damage_enemy(sample_drop, 40.0, game.players[0])
	if float(sample_drop["hp"]) != drop_hp_before:
		_fail("Airborne drop_in enemy must be invulnerable until hitting the ground")
		return
	# Verify cart_local_offset keeps landing target synced with moving cart
	var old_cart_pos: Vector2 = game.moving_cart["pos"]
	var expected_off: Vector2 = sample_drop["cart_local_offset"]
	game.moving_cart["pos"] = old_cart_pos + Vector2(24.0, 0.0)
	game._update_enemies(0.1)
	if Vector2(sample_drop["entry_target_pos"]).distance_to(Vector2(game.moving_cart["pos"]) + expected_off) > 0.5:
		_fail("drop_in enemy landing target must track moving cart offset")
		return
	game.moving_cart["pos"] = old_cart_pos
	# Finish landing -> enemy becomes targetable & attackable immediately!
	game._update_enemies(1.5)
	if float(sample_drop.get("entry_time", 0.0)) != 0.0:
		_fail("drop_in enemy must finish landing after duration")
		return
	if game._nearest_enemy_index(Vector2(sample_drop["pos"]), 200.0) != 0:
		_fail("Landed enemy must become targetable immediately")
		return
	game._damage_enemy(sample_drop, 20.0, game.players[0])
	if float(sample_drop["hp"]) >= drop_hp_before:
		_fail("Landed enemy must take damage normally")
		return
	game.enemies = saved_enemies
	game.players[0]["pos"] = old_cart_pos
	# Clear boarded enemies to resume immediately (simulating melee team clearing the cart)
	for ei in range(game.enemies.size() - 1, -1, -1):
		if bids.has(int(game.enemies[ei].get("id", -1))):
			game.enemies.remove_at(ei)
	game._update_moving_cart(0.1)
	if str(game.moving_cart["state"]) != "moving":
		_fail("Cart should resume moving once boarded ambush enemies are defeated")
		return
	for _k in range(160):
		game._update_moving_cart(0.1)
		if str(game.moving_cart["state"]) == "arrived":
			break
	if str(game.moving_cart["state"]) != "arrived":
		_fail("Cart should arrive at East Dock (pos=%s)" % str(game.moving_cart["pos"]))
		return
	if float(game.players[0]["pos"].x) < 120.0 * T:
		_fail("Players must be transported across the chasm to East Dock (x=%f)" % float(game.players[0]["pos"].x))
		return

	# 11. WoW-style Boss Rotations: Varkor & Commandant d'Acier (+ Phase 2 GiantFlam summon)
	game.enemies.clear()
	game.hazard_zones.clear()
	game.players[0]["pos"] = Vector2(76.0 * T, 9.5 * T)
	game.players[1]["pos"] = Vector2(77.0 * T, 9.5 * T)
	game._spawn_ch2_varkor()
	var varkor: Dictionary = game.enemies[0]
	for expected_move in ["fire_ring", "melee_combo", "repulse_wave", "summon_hounds"]:
		varkor["wow_cd"] = 0.0
		game._update_boss_wow_rotation(varkor, game.players[0]["pos"], 80.0, 0.016)
		if str(varkor.get("wow_cast_move", "")) != expected_move:
			_fail("Expected Varkor rotation move '%s', got '%s'" % [expected_move, str(varkor.get("wow_cast_move", ""))])
			return
		var cd_dur := float(varkor.get("wow_cast_timer", 0.5)) + 0.05
		game._update_boss_wow_rotation(varkor, game.players[0]["pos"], 80.0, cd_dur)
	# Kill Varkor -> opens kennel_exit_gate
	varkor["hp"] = 0.0
	game._update_enemies(0.016)
	if not bool(game.ch2_varkor_defeated) or not bool(game.castle_gates["kennel_exit_gate"]["open"]):
		_fail("Defeating Varkor must open kennel_exit_gate")
		return

	# Throne Boss Phase 2 (<50% HP summons Esprit de Braise)
	game.enemies.clear()
	game.players[0]["pos"] = Vector2(130.0 * T, 8.5 * T)
	game.players[1]["pos"] = Vector2(131.0 * T, 8.5 * T)
	game._spawn_ch2_throne_boss()
	var cmd: Dictionary = game.enemies[0]
	game._damage_enemy(cmd, float(cmd["max_hp"]) * 0.65, game.players[0])
	var has_flam := false
	for e_chk in game.enemies:
		if str(e_chk.get("name", "")).contains("Braise"):
			has_flam = true
			break
	if int(cmd.get("wow_phase", 1)) != 2 or not has_flam:
		_fail("Commandant d'Acier under 50% HP must enter phase 2 and summon Esprit de Braise")
		return

	# 12. Defeating Throne Boss -> Reliquary -> complete_chapter(2) -> Exit Portal -> Victory -> Map -> Replay Ch2
	for e_kill in game.enemies:
		if bool(e_kill.get("boss", false)):
			e_kill["hp"] = 0.0
	game._update_enemies(0.016)
	if not game.dungeon_drops.has("chapter2_throne"):
		_fail("Defeating Throne bosses must spawn chapter2_throne reliquary")
		return
	game.players[0]["pos"] = game.dungeon_drops["chapter2_throne"]
	game._interact(game.players[0])
	if game.completed_chapter != 2 or game.current_chapter != 3:
		_fail("Collecting chapter2_throne must call complete_chapter(2) (done=%d cur=%d)" % [game.completed_chapter, game.current_chapter])
		return
	if game.chapter_exit_portal.is_empty():
		_fail("Collecting chapter2_throne must open exit portal")
		return
	game.chapter_exit_portal["open_time"] = 0.6
	game.players[0]["pos"] = game.chapter_exit_portal["pos"]
	game._update_game(0.05)
	if game.state != "chapter_clear":
		_fail("Entering Ch2 exit portal must trigger chapter_clear")
		return
	game._update_chapter_clear(float(game.CHAPTER_CLEAR_DURATION) + 0.1)
	if game.state != "chapter_select":
		_fail("Finishing chapter_clear must open chapter_select")
		return

	# Replay Chapter 2 resets gates, rockslide, cart, and bosses while keeping stats
	game.players[0]["level"] = 4
	game._launch_chapter(2)
	if game.state != "game" or game.current_chapter != 2 or int(game.players[0]["level"]) != 4:
		_fail("Replaying Ch2 must keep player level and start Ch2")
		return
	if game.cleared_dungeons.has("chapter2_throne") or bool(game.castle_gates["puzzle_gate"]["open"]):
		_fail("Replaying Ch2 must reset puzzle_gate and erase chapter2_throne from cleared_dungeons")
		return
	if str(game.moving_cart["state"]) != "waiting":
		_fail("Replaying Ch2 must reset moving cart to 'waiting'")
		return

	game.save_manager.delete_save("CH2")
	print("All Chapter 2 castle assets, SFX, layout, cinematics, rockslide, escort NPC, spikes, adaptive coop/solo puzzle, moving cart, WoW bosses, phase 2, save, portal, and replay tests passed")
	quit(0)


func _fail(msg: String) -> void:
	printerr("CHAPTER 2 TEST FAILED: " + msg)
	quit(1)
