extends SceneTree

const GameScript = preload("res://scripts/game.gd")
const TEST_SAVE_DIR := "/tmp/valombre_audio_test"


func _initialize() -> void:
	call_deferred("_run")


func _press_key(game: Node, key: int) -> void:
	game.just_keys.clear()
	game.joy_just.clear()
	game.joy_stick_just.clear()
	game.just_keys.append(key)


func _expect_count(sfx: Node, sound_id: String, min_count: int = 1) -> bool:
	var c := int(sfx.play_counts.get(sound_id, 0))
	if c < min_count:
		_fail("Expected SFX '%s' count >= %d, got %d" % [sound_id, min_count, c])
		return false
	return true


func _run() -> void:
	var game = GameScript.new()
	root.add_child(game)
	await process_frame

	if game.sfx == null:
		_fail("game.sfx must be initialized in _ready()")
		return
	var sfx: Node = game.sfx
	game.save_manager.set_override_dir(TEST_SAVE_DIR)
	game.save_manager.delete_save("SFX")

	# 1. Validate every sound path & stream in SoundManager
	var errs: Array[String] = sfx.validate_all_sounds()
	if not errs.is_empty():
		_fail("Missing/invalid sounds: %s" % str(errs))
		return

	# 2. Verify cooldown anti-spam blocks immediate duplicate while allowing parallel distinct sound
	sfx.reset_stats()
	var first_ok: bool = sfx.play("enemy_hit")
	var second_ok: bool = sfx.play("enemy_hit")
	var other_ok: bool = sfx.play("dash")
	if not first_ok or second_ok or not other_ok:
		_fail("Cooldown anti-spam failed: first=%s second=%s other=%s" % [str(first_ok), str(second_ok), str(other_ok)])
		return

	# 3. Verify menu SFX
	sfx.reset_stats()
	game.state = "title"
	_press_key(game, KEY_DOWN)
	game._update_title()
	_press_key(game, KEY_UP)
	game._update_title()
	_press_key(game, KEY_ENTER)
	game._update_title()
	_press_key(game, KEY_ESCAPE)
	game._update_new_name(0.016)
	if not _expect_count(sfx, "ui_move") or not _expect_count(sfx, "ui_confirm") or not _expect_count(sfx, "ui_back"):
		return

	game.selected_player_count = 1
	game._enter_hero_select(true)
	_press_key(game, KEY_SPACE)
	game._update_hero_select(0.016)
	if not _expect_count(sfx, "hero_lock"):
		return

	# 4. Verify all 9 classes basic attacks, specials, and ultis
	var attack_ids := [
		"attack_bow", "attack_magic", "attack_dagger", "attack_holy", "attack_engineer",
		"attack_nature", "attack_sword", "attack_paladin", "attack_axe",
	]
	var special_ids := [
		"skill_pierce_arrow", "skill_fireball_cast", "skill_bleed_slash", "skill_heal", "skill_mine_drop",
		"skill_vines", "skill_shield_bash", "skill_judgement", "skill_whirlwind",
	]
	var ulti_ids := [
		"ulti_arrow_cone", "ulti_arcane_nova", "ulti_stealth", "ulti_sanctuary", "ulti_turret_deploy",
		"ulti_forest_fury", "ulti_bastion", "ulti_aegis", "ulti_berserk",
	]
	for cid in range(9):
		sfx.reset_stats()
		game.players.clear()
		game.enemies.clear()
		game.traps.clear()
		game.turrets.clear()
		game.player_projectiles.clear()
		game._join_player(game.KEYBOARD_DEVICE, cid)
		var p: Dictionary = game.players[0]
		p["pos"] = game.PARTY_START
		p["resource"] = 100.0
		p["attack_cd"] = 0.0
		p["special_cd"] = 0.0
		p["ulti_cd"] = 0.0
		game._player_attack(p)
		if not _expect_count(sfx, attack_ids[cid]):
			return
		game._use_special(p)
		if not _expect_count(sfx, special_ids[cid]):
			return
		p["resource"] = 100.0
		game._use_ulti(p)
		if not _expect_count(sfx, ulti_ids[cid]):
			return

	# 5. Verify movement, footsteps, dash, potion, crates
	sfx.reset_stats()
	game.players.clear()
	game._join_player(game.KEYBOARD_DEVICE, 6)
	var hero: Dictionary = game.players[0]
	hero["hp"] = 50.0
	game._dash(hero, Vector2.RIGHT, Vector2(hero["pos"]))
	game._play_footstep_sfx(Vector2(10.0 * 64.0, 22.0 * 64.0)) # plains -> grass
	game._play_footstep_sfx(Vector2(300.0 * 64.0, 22.0 * 64.0)) # cave -> stone
	game._use_potion(hero)
	if not _expect_count(sfx, "dash") or not _expect_count(sfx, "footstep_grass") or not _expect_count(sfx, "footstep_stone") or not _expect_count(sfx, "potion_drink"):
		return

	game.destructibles.clear()
	game.destructibles.append({"pos": game.PARTY_START + Vector2(30, 0), "hp": 30.0, "max_hp": 30.0, "radius": 26.0, "hurt_flash": 0.0})
	game._damage_destructible(0, 10.0, hero)
	game._damage_destructible(0, 30.0, hero)
	if not _expect_count(sfx, "crate_hit") or not _expect_count(sfx, "crate_break"):
		return

	# 6. Verify combat hits, deaths, hazards, chain lightning, poison pool
	sfx.reset_stats()
	game.enemies.clear()
	game.players.clear()
	game._join_player(game.KEYBOARD_DEVICE, 6)
	game._join_player(0, 3)
	var p0: Dictionary = game.players[0]
	var p1: Dictionary = game.players[1]
	p0["pos"] = game.PARTY_START
	p1["pos"] = game.PARTY_START + Vector2(60, 0)
	var goblin: Dictionary = game._spawn_enemy_type("gobelin", game.PARTY_START + Vector2(40, 0), "plains")
	game._damage_enemy(goblin, 5.0, p0)
	goblin["hp"] = 0.0
	game._update_enemies(0.016)
	if not _expect_count(sfx, "enemy_hit") or not _expect_count(sfx, "enemy_death"):
		return

	# Fireball explosion
	game._detonate_fireball({"pos": game.PARTY_START, "damage": 20.0, "splash_radius": 90.0, "owner_device": p0["device"], "dir": Vector2.RIGHT, "power": 1.0}, p0)
	if not _expect_count(sfx, "explosion_fireball"):
		return

	# Mine explosion
	game.traps.clear()
	game._spawn_enemy_type("gobelin", game.PARTY_START + Vector2(10, 0), "plains")
	game.traps.append({"pos": game.PARTY_START, "owner": p0["device"], "life": 10.0, "power": 1.0, "detect_radius": 80.0, "blast_radius": 120.0})
	game._update_traps(0.016)
	if not _expect_count(sfx, "explosion_mine"):
		return

	# Hazards, chain lightning, poison pool
	game._trigger_rock_slam(game.PARTY_START + Vector2(400, 0), 80.0, 10.0)
	game._trigger_frost_nova(game.PARTY_START + Vector2(400, 0), 80.0, 10.0)
	game._propagate_chain_lightning(p0, Vector2(p0["pos"]), 15.0)
	game._spawn_poison_pool(game.PARTY_START + Vector2(400, 0), 60.0, 2.0)
	if not _expect_count(sfx, "rock_slam") or not _expect_count(sfx, "frost_nova") or not _expect_count(sfx, "chain_lightning") or not _expect_count(sfx, "poison_splat"):
		return

	# 7. Verify player hurt, block, downed, revive, wipe
	sfx.reset_stats()
	p0["shield"] = 100.0
	game._apply_player_damage(p0, 20.0)
	p0["shield"] = 0.0
	game._apply_player_damage(p0, 20.0)
	if not _expect_count(sfx, "player_block") or not _expect_count(sfx, "player_hurt"):
		return

	game._knock_down_player(p0)
	if not _expect_count(sfx, "player_downed"):
		return
	p0["revive_progress"] = 4.95
	p1["pos"] = Vector2(p0["pos"]) + Vector2(20, 0)
	p1["downed"] = false
	p1["respawn_time"] = 0.0
	game.state = "game"
	game._update_game(0.1)
	if not _expect_count(sfx, "player_revive"):
		return

	game.story_current = {}
	game.story_queue.clear()
	game._knock_down_player(p0)
	game._knock_down_player(p1)
	game.wipe_timer = 0.0
	game._update_game(0.016)
	if not _expect_count(sfx, "party_wipe"):
		return

	# 8. Verify level up, upgrade, reliquary pickup, chapter complete
	sfx.reset_stats()
	p0["downed"] = false
	p0["respawn_time"] = 0.0
	p0["hp"] = 100.0
	p0["xp"] = 0
	p0["next_xp"] = 50
	game._award_xp(p0, 60)
	if not _expect_count(sfx, "level_up"):
		return
	game._apply_upgrade_choice(p0, 1)
	if not _expect_count(sfx, "upgrade_pick"):
		return

	game.active_save_name = "SFX"
	game.dungeon_drops["chapter1_castle"] = Vector2(p0["pos"])
	game._interact(p0)
	if not _expect_count(sfx, "reliquary_pickup") or not _expect_count(sfx, "chapter_complete"):
		return

	# 9. Verify background music assets, contextual routing, crossfade & ducking
	var music_errs: Array[String] = sfx.validate_all_music()
	if not music_errs.is_empty():
		_fail("Missing/invalid music streams: %s" % str(music_errs))
		return

	game.players.clear()
	game._join_player(game.KEYBOARD_DEVICE, 6)
	var mp0: Dictionary = game.players[0]
	game.state = "title"
	game._update_music()
	if sfx.current_music_id != "village":
		_fail("Title screen music should be 'village', got '%s'" % sfx.current_music_id)
		return
	game.state = "chapter_select"
	game._update_music()
	if sfx.current_music_id != "village":
		_fail("Chapter select music should be 'village', got '%s'" % sfx.current_music_id)
		return

	# Chapter 1 routing
	game.current_chapter = 1
	game.world_gen.configure_chapter(1, game.world_seed, game.PARTY_START)
	game.state = "game"
	mp0["pos"] = game.PARTY_START # calm start clearing
	game._update_music()
	if sfx.current_music_id != "village":
		_fail("Ch1 calm start should play 'village', got '%s'" % sfx.current_music_id)
		return
	mp0["pos"] = Vector2(139.0 * 64.0, 22.0 * 64.0) # Village de Valombre
	game._update_music()
	if sfx.current_music_id != "village":
		_fail("Ch1 Village de Valombre should play 'village', got '%s'" % sfx.current_music_id)
		return
	mp0["pos"] = Vector2(180.0 * 64.0, 22.0 * 64.0) # Bois Maudit (exterior)
	game._update_music()
	if sfx.current_music_id != "overworld":
		_fail("Ch1 outdoor forest should play 'overworld', got '%s'" % sfx.current_music_id)
		return
	sfx.update_music(1.5)
	mp0["pos"] = Vector2(310.0 * 64.0, 22.0 * 64.0) # Castle Courtyard (cave biome)
	game._update_music()
	if sfx.current_music_id != "dungeon":
		_fail("Ch1 castle courtyard should play 'dungeon', got '%s'" % sfx.current_music_id)
		return

	# Chapter 2 Castle & calm room routing
	game.current_chapter = 2
	game.world_gen.configure_chapter(2, game.world_seed, game.PARTY_START)
	mp0["pos"] = Vector2(10.0 * 64.0, 30.0 * 64.0) # Castle hall
	game._update_music()
	if sfx.current_music_id != "dungeon":
		_fail("Ch2 castle hall should play 'dungeon', got '%s'" % sfx.current_music_id)
		return
	mp0["pos"] = Vector2(78.0 * 64.0, 33.0 * 64.0) # Calm sanctuary inside Ch2
	game._update_music()
	if sfx.current_music_id != "village":
		_fail("Ch2 calm sanctuary should play 'village', got '%s'" % sfx.current_music_id)
		return

	# Chapter 3 Donjon & Chapter 4 Jungle outdoor routing
	game.current_chapter = 3
	game.world_gen.configure_chapter(3, game.world_seed, game.PARTY_START)
	mp0["pos"] = Vector2(50.0 * 64.0, 20.0 * 64.0)
	if game._desired_music_track() != "dungeon":
		_fail("Ch3 dungeon should request 'dungeon', got '%s'" % game._desired_music_track())
		return
	game.current_chapter = 4
	game.world_gen.configure_chapter(4, game.world_seed, game.PARTY_START)
	mp0["pos"] = Vector2(180.0 * 64.0, 22.0 * 64.0)
	if game._desired_music_track() != "overworld":
		_fail("Ch4 jungle exterior should request 'overworld', got '%s'" % game._desired_music_track())
		return

	# Verify crossfade & ducking
	sfx.set_music_ducked(true)
	sfx.update_music(1.5)
	if sfx._music_duck_db >= -1.0:
		_fail("Expected music ducking to lower gain (got %.2f dB)" % sfx._music_duck_db)
		return

	# Clean up test save
	game.save_manager.delete_save("SFX")
	print("All audio SFX & music validation, routing, crossfade, ducking, cooldown, menu, 9-class, combat, hazard, survival, and progression tests passed (%d SFX IDs, %d BGM themes verified)" % [sfx.SOUNDS.size(), sfx.MUSIC_TRACKS.size()])
	quit(0)


func _fail(message: String) -> void:
	printerr("TEST FAILED: " + message)
	quit(1)
