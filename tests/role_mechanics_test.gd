extends SceneTree

const GameScript = preload("res://scripts/game.gd")
const SpriteBankScript = preload("res://scripts/sprite_bank.gd")


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game = GameScript.new()
	root.add_child(game)
	game._join_player(-1, 2) # Assassin (keyboard)
	game._join_player(0, 3)  # Priest (pad 0)
	game._join_player(1, 6)  # Warrior (pad 1)
	game._join_player(2, 1)  # Mage (pad 2)

	var assassin: Dictionary = game.players[0]
	var priest: Dictionary = game.players[1]
	var warrior: Dictionary = game.players[2]
	var mage: Dictionary = game.players[3]

	# Verify class constants exist
	for cdata in game.CLASSES:
		if not cdata.has("attack_speed") or not cdata.has("magic_power") or not cdata.has("special_cd") or not cdata.has("ulti_cd"):
			_fail("Every class must define attack_speed, magic_power, special_cd, ulti_cd")
			return

	# Verify 3-button gamepad input helpers
	game.joy_just["0:%d" % JOY_BUTTON_X] = true
	if not game._special_just_pressed(0):
		_fail("Gamepad X should trigger Special")
		return
	game.joy_just.clear()
	game.joy_just["0:%d" % JOY_BUTTON_Y] = true
	if not game._ulti_just_pressed(0):
		_fail("Gamepad Y should trigger Ulti")
		return
	game.joy_just.clear()

	# Spawn test enemy near party
	var enemy := {
		"name": "Cible de test",
		"biome": "plains",
		"pos": game.PARTY_START + Vector2(30, 0),
		"hp": 2000.0,
		"max_hp": 2000.0,
		"damage": 20.0,
		"speed": 0.0,
		"xp": 0,
		"boss": false,
		"attack_cd": 0.0,
		"stun_time": 0.0,
		"slow_time": 0.0,
		"taunt_time": 0.0,
		"taunt_device": -999,
		"strike_count": 0,
		"aggro": {},
	}
	game.enemies.append(enemy)

	# 1. Assassin Special stacks Bleed up to max 10x
	for _i in range(12):
		assassin["resource"] = 100.0
		assassin["special_cd"] = 0.0
		game._use_special(assassin)
	if int(enemy.get("bleed_stacks", 0)) != 10:
		_fail("Assassin special bleed must cap at 10 stacks (got %d)" % int(enemy.get("bleed_stacks", 0)))
		return
	var hp_before_bleed: float = enemy["hp"]
	game._update_enemies(0.6)
	if float(enemy["hp"]) >= hp_before_bleed:
		_fail("Bleed stacks should deal damage over time")
		return

	# 2. Assassin Ulti drops aggro, makes untargetable, breaks on attack
	enemy["aggro"][-1] = 500.0
	assassin["resource"] = 100.0
	assassin["ulti_cd"] = 0.0
	var base_stealth := 3.5 + float(assassin["magic_power"]) * 0.8
	game._use_ulti(assassin)
	if float(assassin["stealth_time"]) < base_stealth - 0.1:
		_fail("Assassin ulti should grant stealth duration scaled by magic_power")
		return
	if enemy["aggro"].has(-1):
		_fail("Assassin ulti must clear its aggro")
		return
	if game._enemy_target(enemy)["device"] == -1:
		_fail("Enemies must not target a stealthed Assassin")
		return
	# Attacking breaks stealth and deals ambush crit
	game._player_attack(assassin)
	if float(assassin["stealth_time"]) != 0.0:
		_fail("Attacking should break stealth")
		return

	# 3. Priest Special heals lowest-HP ally; Mage Special deals AoE damage
	warrior["hp"] = 50.0
	priest["resource"] = 100.0
	game._use_special(priest)
	if float(warrior["hp"]) <= 50.0:
		_fail("Priest special should heal the weakest ally")
		return

	mage["resource"] = 100.0
	mage["target_enemy_id"] = -1
	mage["facing"] = (Vector2(enemy["pos"]) - Vector2(mage["pos"])).normalized()
	var hp_before_mage: float = enemy["hp"]
	game._use_special(mage)
	for _s in range(20):
		game._update_player_projectiles(0.05)
	if float(enemy["hp"]) >= hp_before_mage:
		_fail("Mage fireball should travel, detonate, and damage nearby enemies")
		return
	if float(enemy.get("burn_time", 0.0)) <= 0.0:
		_fail("Mage fireball should ignite hit enemies (burn_time > 0)")
		return
	var hp_before_eburn: float = enemy["hp"]
	game._update_enemies(0.6)
	if float(enemy["hp"]) >= hp_before_eburn:
		_fail("Enemy burn DoT should deal damage over time")
		return

	# 3b. Mage Ulti: huge AOE hitting multiple enemies, stunning & burning them
	game.enemies.clear()
	game.player_projectiles.clear()
	var m_pos: Vector2 = mage["pos"]
	var aoe_e1 := {"id": 501, "name": "AOE 1", "biome": "plains", "pos": m_pos + Vector2(180, 0), "hp": 500.0, "max_hp": 500.0, "damage": 5.0, "speed": 0.0, "xp": 0, "boss": false, "attack_cd": 0.0, "stun_time": 0.0, "slow_time": 0.0, "taunt_time": 0.0, "taunt_device": -999, "strike_count": 0, "aggro": {}}
	var aoe_e2 := {"id": 502, "name": "AOE 2", "biome": "plains", "pos": m_pos + Vector2(-210, 80), "hp": 500.0, "max_hp": 500.0, "damage": 5.0, "speed": 0.0, "xp": 0, "boss": false, "attack_cd": 0.0, "stun_time": 0.0, "slow_time": 0.0, "taunt_time": 0.0, "taunt_device": -999, "strike_count": 0, "aggro": {}}
	game.enemies.append(aoe_e1)
	game.enemies.append(aoe_e2)
	mage["resource"] = 100.0
	mage["ulti_cd"] = 0.0
	game._use_ulti(mage)
	if float(aoe_e1["hp"]) >= 500.0 or float(aoe_e2["hp"]) >= 500.0:
		_fail("Mage Nova AOE should hit multiple enemies in wide radius")
		return
	if float(aoe_e1["stun_time"]) <= 0.0 or float(aoe_e1.get("burn_time", 0.0)) <= 0.0:
		_fail("Mage Nova AOE should stun and burn hit enemies")
		return

	# 3c. Archer Special: straight piercing arrow hits ALL enemies in a line
	var saved_assassin: Dictionary = game.players[0]
	game.players.remove_at(0) # Keep MAX_PLAYERS=4 while testing Archer
	game._join_player(3, 0) # Archer (pad 3)
	var archer: Dictionary = game.players[game.players.size() - 1]
	archer["pos"] = Vector2(2000.0, 1408.0)
	archer["facing"] = Vector2.RIGHT
	archer["target_enemy_id"] = -1
	archer["resource"] = 100.0
	archer["special_cd"] = 0.0
	game.enemies.clear()
	game.player_projectiles.clear()
	var line1 := {"id": 601, "name": "L1", "biome": "plains", "pos": Vector2(2080.0, 1408.0), "hp": 400.0, "max_hp": 400.0, "damage": 5.0, "speed": 0.0, "xp": 0, "boss": false, "attack_cd": 0.0, "stun_time": 0.0, "slow_time": 0.0, "taunt_time": 0.0, "taunt_device": -999, "strike_count": 0, "aggro": {}}
	var line2 := {"id": 602, "name": "L2", "biome": "plains", "pos": Vector2(2180.0, 1408.0), "hp": 400.0, "max_hp": 400.0, "damage": 5.0, "speed": 0.0, "xp": 0, "boss": false, "attack_cd": 0.0, "stun_time": 0.0, "slow_time": 0.0, "taunt_time": 0.0, "taunt_device": -999, "strike_count": 0, "aggro": {}}
	var line3 := {"id": 603, "name": "L3", "biome": "plains", "pos": Vector2(2280.0, 1408.0), "hp": 400.0, "max_hp": 400.0, "damage": 5.0, "speed": 0.0, "xp": 0, "boss": false, "attack_cd": 0.0, "stun_time": 0.0, "slow_time": 0.0, "taunt_time": 0.0, "taunt_device": -999, "strike_count": 0, "aggro": {}}
	game.enemies.append(line1)
	game.enemies.append(line2)
	game.enemies.append(line3)
	game._use_special(archer)
	for _s in range(20):
		game._update_player_projectiles(0.05)
	if float(line1["hp"]) >= 400.0 or float(line2["hp"]) >= 400.0 or float(line3["hp"]) >= 400.0:
		_fail("Archer piercing arrow must damage ALL 3 enemies in a line (got %s, %s, %s)" % [str(line1["hp"]), str(line2["hp"]), str(line3["hp"])])
		return

	# 3d. Archer Ulti: cone volley hits front cone targets, misses enemy behind
	game.enemies.clear()
	game.player_projectiles.clear()
	archer["facing"] = Vector2.RIGHT
	archer["target_enemy_id"] = -1
	archer["resource"] = 100.0
	archer["ulti_cd"] = 0.0
	var ap: Vector2 = archer["pos"]
	var cone_c := {"id": 701, "name": "CC", "biome": "plains", "pos": ap + Vector2(200.0, 0.0), "hp": 400.0, "max_hp": 400.0, "damage": 5.0, "speed": 0.0, "xp": 0, "boss": false, "attack_cd": 0.0, "stun_time": 0.0, "slow_time": 0.0, "taunt_time": 0.0, "taunt_device": -999, "strike_count": 0, "aggro": {}}
	var cone_u := {"id": 702, "name": "CU", "biome": "plains", "pos": ap + Vector2.from_angle(deg_to_rad(-25.0)) * 210.0, "hp": 400.0, "max_hp": 400.0, "damage": 5.0, "speed": 0.0, "xp": 0, "boss": false, "attack_cd": 0.0, "stun_time": 0.0, "slow_time": 0.0, "taunt_time": 0.0, "taunt_device": -999, "strike_count": 0, "aggro": {}}
	var cone_d := {"id": 703, "name": "CD", "biome": "plains", "pos": ap + Vector2.from_angle(deg_to_rad(25.0)) * 210.0, "hp": 400.0, "max_hp": 400.0, "damage": 5.0, "speed": 0.0, "xp": 0, "boss": false, "attack_cd": 0.0, "stun_time": 0.0, "slow_time": 0.0, "taunt_time": 0.0, "taunt_device": -999, "strike_count": 0, "aggro": {}}
	var behind := {"id": 704, "name": "BH", "biome": "plains", "pos": ap + Vector2(-150.0, 0.0), "hp": 400.0, "max_hp": 400.0, "damage": 5.0, "speed": 0.0, "xp": 0, "boss": false, "attack_cd": 0.0, "stun_time": 0.0, "slow_time": 0.0, "taunt_time": 0.0, "taunt_device": -999, "strike_count": 0, "aggro": {}}
	game.enemies.append(cone_c)
	game.enemies.append(cone_u)
	game.enemies.append(cone_d)
	game.enemies.append(behind)
	game._use_ulti(archer)
	for _s in range(25):
		game._update_player_projectiles(0.05)
	if float(cone_c["hp"]) >= 400.0 or float(cone_u["hp"]) >= 400.0 or float(cone_d["hp"]) >= 400.0:
		_fail("Archer cone volley should hit all 3 enemies in front cone")
		return
	if float(cone_c["slow_time"]) <= 0.0 or float(cone_u["slow_time"]) <= 0.0 or float(cone_d["slow_time"]) <= 0.0:
		_fail("Archer cone volley should slow hit enemies")
		return
	if float(behind["hp"]) != 400.0:
		_fail("Archer cone volley must NOT hit enemy behind the Archer")
		return
	game.players.remove_at(game.players.size() - 1)
	game.players.insert(0, saved_assassin)
	game.enemies.clear()
	game.enemies.append(enemy)

	# 4. Warrior Ulti taunts, guards, shields
	warrior["resource"] = 100.0
	game._use_ulti(warrior)
	if float(warrior["guard_time"]) <= 0.0 or float(warrior["shield"]) <= 0.0:
		_fail("Warrior ulti should grant guard and shield")
		return

	# 5. Out-of-combat Level-Up modal (NO mid-combat missclick!)
	game.state = "game"
	var base_dmg: float = mage["damage"]
	var base_mag: float = mage["magic_power"]
	var base_arm: float = mage["armor"]
	if int(mage["next_xp"]) != 1800:
		_fail("Expected initial next_xp == 1800 for ~1 level/chapter curve (got %d)" % int(mage["next_xp"]))
		return
	game._award_xp(mage, 8500) # 3 levels under 1800 * 1.45^n curve (1800+2610+3784=8194)
	if int(mage["upgrade_choices"]) < 3:
		_fail("Expected at least 3 level-up choices (got %d)" % int(mage["upgrade_choices"]))
		return
	if float(mage.get("level_up_flash", 0.0)) <= 0.0:
		_fail("Expected level_up_flash to be set on level-up")
		return
	# Pressing combat button A while enemy is still alive must NOT consume upgrade choices or leave game state
	var choices_before := int(mage["upgrade_choices"])
	game.joy_just["2:%d" % JOY_BUTTON_A] = true
	game._update_game(0.016)
	game.joy_just.clear()
	if game.state != "game" or int(mage["upgrade_choices"]) != choices_before:
		_fail("Combat input must NOT spend level-up choices while in combat")
		return
	# Clear enemies so out-of-combat timer opens the paused level_up modal
	game.enemies.clear()
	game.story_current = {}
	game.story_queue.clear()
	game.hazard_zones.clear()
	game.panic_events.clear()
	game.upgrade_modal_cooldown = 0.0
	game.out_of_combat_timer = 1.30
	game._update_game(0.1)
	if game.state != "level_up":
		_fail("Expected state 'level_up' after clearing combat (got '%s')" % game.state)
		return
	# Anti-missclick lock: confirm ignored while level_up_lock_timer > 0
	game.joy_just["2:%d" % JOY_BUTTON_A] = true
	game._update_level_up(0.05)
	game.joy_just.clear()
	if int(mage["upgrade_choices"]) != choices_before:
		_fail("Level-up modal lock must block premature confirm")
		return
	# Advance past lock, verify B (O) does NOT close modal in 4-player coop
	game.level_up_lock_timer = 0.0
	game.joy_just["0:%d" % JOY_BUTTON_B] = true
	game._update_level_up(0.016)
	game.joy_just.clear()
	if game.state != "level_up":
		_fail("Pressing O/B must NOT close level-up modal for teammates in coop")
		return
	# Pick ATQ (0), PUI (1), ARM (2)
	mage["upgrade_confirm_lock"] = 0.0
	mage["upgrade_cursor"] = 0
	game.joy_just["2:%d" % JOY_BUTTON_A] = true
	game._update_level_up(0.016)
	game.joy_just.clear()
	if float(mage["damage"]) <= base_dmg:
		_fail("Choice 1 should increase Attaque")
		return
	mage["upgrade_confirm_lock"] = 0.0
	game.joy_just["2:%d" % JOY_BUTTON_DPAD_RIGHT] = true
	game._update_level_up(0.016)
	game.joy_just.clear()
	game.joy_just["2:%d" % JOY_BUTTON_A] = true
	game._update_level_up(0.016)
	game.joy_just.clear()
	if float(mage["magic_power"]) <= base_mag:
		_fail("Choice 2 should increase Puissance")
		return
	mage["upgrade_confirm_lock"] = 0.0
	game.joy_just["2:%d" % JOY_BUTTON_DPAD_RIGHT] = true
	game._update_level_up(0.016)
	game.joy_just.clear()
	game.joy_just["2:%d" % JOY_BUTTON_A] = true
	game._update_level_up(0.016)
	game.joy_just.clear()
	if float(mage["armor"]) <= base_arm:
		_fail("Choice 3 should increase Armure")
		return
	# Drain any remaining choices to verify automatic return to game
	while int(mage["upgrade_choices"]) > 0:
		game._apply_upgrade_choice(mage, 1)
	game._update_level_up(0.016)
	if game.state != "game":
		_fail("Expected return to 'game' after all level-up choices spent (got '%s')" % game.state)
		return

	# 5b. Shared XP in 4-player coop: killing a normal enemy awards XP to ALL 4 players
	game.enemies.clear()
	var xp_before_all: Array[int] = []
	for p_item in game.players:
		xp_before_all.append(int(p_item["xp"]))
	var xp_enemy := {
		"id": 901,
		"name": "Gobelin XP",
		"biome": "plains",
		"pos": game.PARTY_START + Vector2(60, 0),
		"hp": 0.0,
		"max_hp": 40.0,
		"damage": 5.0,
		"speed": 0.0,
		"xp": 25,
		"boss": false,
		"attack_cd": 0.0,
		"stun_time": 0.0,
		"slow_time": 0.0,
		"taunt_time": 0.0,
		"taunt_device": -999,
		"strike_count": 0,
		"aggro": {1: 999.0}, # Warrior holds highest threat
	}
	game.enemies.append(xp_enemy)
	game._update_enemies(0.016)
	for pi in range(game.players.size()):
		if int(game.players[pi]["xp"]) != xp_before_all[pi] + 25:
			_fail("Shared XP failed for player %d (expected %d, got %d)" % [pi, xp_before_all[pi] + 25, int(game.players[pi]["xp"])])
			return

	# 6. Centered blocking story dialogue freezes combat/enemies and respects lock timer
	game.story_queue.clear()
	game.story_current = {}
	var dlg_enemy := {
		"name": "Test foe",
		"biome": "plains",
		"pos": game.PARTY_START + Vector2(30, 0),
		"hp": 100.0,
		"max_hp": 100.0,
		"damage": 15.0,
		"speed": 100.0,
		"xp": 0,
		"boss": false,
		"aggro_active": true,
		"attack_cd": 0.0,
		"stun_time": 0.0,
		"slow_time": 0.0,
		"taunt_time": 0.0,
		"taunt_device": -999,
		"strike_count": 0,
		"aggro": {},
	}
	game.enemies.append(dlg_enemy)
	var time_before: float = float(game.game_time)
	var hp_before_dlg: float = mage["hp"]
	game.queue_story("Ancien Mael", 1, ["Attention au danger !"], true)
	if not game._is_blocking_dialogue_active():
		_fail("Blocking dialogue should report active")
		return
	# Premature confirm during lock timer must NOT close or skip dialogue
	game.joy_just["0:%d" % JOY_BUTTON_A] = true
	game._update_game(0.05)
	game.joy_just.clear()
	if game.game_time != time_before or float(mage["hp"]) != hp_before_dlg:
		_fail("Blocking dialogue must freeze game_time and enemy attacks")
		return
	if game.story_current.is_empty():
		_fail("Lock timer must prevent instant skip of blocking dialogue")
		return
	# Once lock expires, first confirm reveals full text, second closes dialogue
	game.story_lock_timer = 0.0
	game.story_chars = 0.0
	game.joy_just["0:%d" % JOY_BUTTON_A] = true
	game._update_game(0.016)
	game.joy_just.clear()
	if int(game.story_chars) < str(game.story_current["text"]).length():
		_fail("First confirm should reveal full blocking dialogue text")
		return
	game.story_lock_timer = 0.0
	game.joy_just["0:%d" % JOY_BUTTON_A] = true
	game._update_game(0.016)
	game.joy_just.clear()
	if not game.story_current.is_empty():
		_fail("Second confirm should close finished blocking dialogue")
		return
	game.enemies.clear()

	# 7. Poison & Burn DoT + Priest Sanctuaire cleanse
	warrior["hp"] = warrior["max_hp"]
	game._apply_poison(warrior, 4.0)
	game._apply_burn(warrior, 4.0)
	if float(warrior["poison_time"]) <= 0.0 or float(warrior["burn_time"]) <= 0.0:
		_fail("Poison and burn should be applied")
		return
	warrior["poison_tick"] = 0.01
	warrior["burn_tick"] = 0.01
	var hp_before_dots: float = warrior["hp"]
	game._update_game(0.05)
	if float(warrior["hp"]) >= hp_before_dots:
		_fail("Poison and burn should deal damage over time")
		return
	priest["resource"] = 100.0
	priest["ulti_cd"] = 0.0
	game._use_ulti(priest)
	if float(warrior["poison_time"]) != 0.0 or float(warrior["burn_time"]) != 0.0:
		_fail("Priest Sanctuaire should cleanse poison and burn")
		return

	# 8. Telegraphed explosion hazard damages, knocks back, and burns players
	mage["hp"] = mage["max_hp"]
	mage["shield"] = 0.0
	mage["guard_time"] = 0.0
	mage["burn_time"] = 0.0
	mage["knockback_vel"] = Vector2.ZERO
	var mpos: Vector2 = mage["pos"]
	var hp_before_boom: float = mage["hp"]
	game._spawn_hazard_zone(mpos + Vector2(10, 0), 100.0, 0.2, 24.0, true)
	game._update_hazard_zones(0.25)
	if float(mage["hp"]) >= hp_before_boom:
		_fail("Explosion hazard should damage players inside radius")
		return
	if float(mage["burn_time"]) <= 0.0 or Vector2(mage["knockback_vel"]).length_squared() <= 1.0:
		_fail("Explosion hazard should apply burn and knockback")
		return

	# 9. Panicked NPC + 20-monster horde event
	game.npcs.clear()
	game.enemies.clear()
	game.panic_events.clear()
	var swarm20: Array = []
	for _i in range(10): swarm20.append("gobelin_horde")
	for _i in range(5): swarm20.append("spider")
	for _i in range(3): swarm20.append("bat")
	for _i in range(2): swarm20.append("gobelin_bombe")
	game._trigger_panic_horde("HORDE TEST", "Paysan Theo", "ATTENTION ! ATTENTION !", swarm20, game._party_center(), "plains")
	if game.npcs.is_empty() or not bool(game.npcs[0].get("panic", false)):
		_fail("Panic horde should spawn a panicked NPC")
		return
	game._update_panic_events(1.3)
	if game.enemies.is_empty():
		_fail("Panic horde stage 0 should spawn first wave of monsters")
		return
	game._update_panic_events(0.6)
	if game.enemies.size() != 20:
		_fail("Panic horde should spawn all 20 monsters (got %d)" % game.enemies.size())
		return

	# 10. Dodge & potion still work
	var orig_pos: Vector2 = mage["pos"]
	game._dash(mage, Vector2.RIGHT, game._party_center())
	if Vector2(mage["pos"]).distance_to(orig_pos) <= 0.0 or float(mage["dash_cd"]) <= 0.0:
		_fail("Dash should move player and start cooldown")
		return
	mage["hp"] = float(mage["max_hp"]) - 30.0
	game._use_potion(mage)
	if float(mage["hp"]) != float(mage["max_hp"]) or float(mage["potion_cd"]) <= 0.0:
		_fail("Potion should restore health and start cooldown")
		return

	# 11. Player faces selected target even while walking away, and turns on target cycle
	game.enemies.clear()
	mage["pos"] = Vector2(200, 800)
	mage["target_enemy_id"] = -1
	var right_foe := {"id": 901, "name": "Right", "pos": Vector2(320, 800), "hp": 100.0, "max_hp": 100.0}
	var left_foe := {"id": 902, "name": "Left", "pos": Vector2(100, 800), "hp": 100.0, "max_hp": 100.0}
	game.enemies.append(right_foe)
	mage["facing"] = Vector2.LEFT # Simulate walking left while targeting right
	game._update_player_target(mage)
	game._update_player_facing_to_target(mage)
	if Vector2(mage["facing"]).x <= 0.5:
		_fail("Player must face targeted monster on the right (got facing=%s)" % str(mage["facing"]))
		return
	game.enemies.append(left_foe)
	game._cycle_player_target(mage, 1)
	game._update_player_facing_to_target(mage)
	if Vector2(mage["facing"]).x >= -0.5:
		_fail("Player must turn to face newly cycled monster on the left (got facing=%s)" % str(mage["facing"]))
		return

	# 12. 5s coop revive, full-wipe chapter restart, stun+cleanse, chain lightning, poison pool, signpost & AoE mine
	game.state = "game"
	game.story_current = {}
	game.story_queue.clear()
	game.triggered_beats["intro"] = true
	game.triggered_beats["barricade"] = true
	game.enemies.clear()
	game.hazard_zones.clear()
	game.poison_pools.clear()
	game.enemy_projectiles.clear()
	game.enemy_charges.clear()
	game.traps.clear()
	for p_reset in game.players:
		p_reset["knockback_vel"] = Vector2.ZERO
		p_reset["poison_time"] = 0.0
		p_reset["burn_time"] = 0.0
		p_reset["wound_time"] = 0.0
		p_reset["stun_time"] = 0.0
		p_reset["downed"] = false
		p_reset["respawn_time"] = 0.0
		p_reset["revive_progress"] = 0.0
		p_reset["hp"] = p_reset["max_hp"]
		p_reset["pos"] = game.PARTY_START

	# 12a. 5s coop revive
	game._knock_down_player(warrior)
	if not game._is_player_dead(warrior):
		_fail("Knocked down warrior should report dead/downed")
		return
	priest["downed"] = false
	priest["respawn_time"] = 0.0
	priest["stun_time"] = 0.0
	priest["pos"] = warrior["pos"]
	for _r in range(11):
		game._update_game(0.5)
	if game._is_player_dead(warrior) or float(warrior["hp"]) <= 0.0:
		_fail("Warrior should be revived after 5s of adjacent living ally")
		return

	# 12b. Full wipe restarts chapter keeping levels
	var saved_mage_lvl: int = int(mage["level"])
	for p_item in game.players:
		p_item["pos"] = Vector2(2400.0, 1408.0)
		game._knock_down_player(p_item)
	game._update_game(0.1)
	if game.wipe_timer <= 0.0:
		_fail("Full wipe must start wipe_timer countdown")
		return
	for _w in range(5):
		game._update_game(0.5)
	if game.wipe_timer != 0.0 or game._all_players_dead():
		_fail("Full wipe countdown should restart chapter and revive party")
		return
	if Vector2(game.players[0]["pos"]).distance_to(game.PARTY_START) >= 120.0:
		_fail("Full wipe restart must return players to PARTY_START")
		return
	if int(mage["level"]) != saved_mage_lvl:
		_fail("Full wipe restart must preserve player levels (expected %d, got %d)" % [saved_mage_lvl, int(mage["level"])])
		return

	# 12b-2. Checkpoints (3 per chapter, passable) & wipe respawns at last reached checkpoint without disk save
	game.world_gen.configure_chapter(1, game.world_seed, game.PARTY_START)
	if game.world_gen.checkpoints.size() != 3:
		_fail("Expected 3 calm checkpoints in Chapter 1 (got %d)" % game.world_gen.checkpoints.size())
		return
	for cp1 in game.world_gen.checkpoints:
		if not game.world_gen.is_passable_terrain(Vector2(cp1["pos"])):
			_fail("Chapter 1 checkpoint '%s' is not on passable terrain" % str(cp1["id"]))
			return
	var tmp_save_dir := "/tmp/valombre_cp_test"
	game.save_manager.set_override_dir(tmp_save_dir)
	game.active_save_name = "CPT"
	game.save_manager.delete_save("CPT")
	var village_cp: Dictionary = game.world_gen.checkpoints[0]
	var village_pos: Vector2 = village_cp["pos"]
	for p_item in game.players:
		p_item["pos"] = village_pos
	game._check_checkpoints()
	if str(game.active_checkpoint.get("id", "")) != "ch1_village":
		_fail("Stepping on Village checkpoint must activate ch1_village (got '%s')" % str(game.active_checkpoint.get("id", "")))
		return
	if game.save_manager.save_exists("CPT"):
		_fail("Reaching a checkpoint must NOT write a save file to disk (saves stay at chapter end only)")
		return
	# Move ahead, spawn a boss, wipe party -> must respawn at Village de Valombre keeping levels!
	game.boss_spawned = true
	game.boss_defeated = false
	for p_item in game.players:
		p_item["pos"] = village_pos + Vector2(1800.0, 0.0)
		game._knock_down_player(p_item)
	game._update_game(0.1)
	for _w2 in range(5):
		game._update_game(0.5)
	if game.wipe_timer != 0.0 or game._all_players_dead():
		_fail("Wipe countdown with active checkpoint must revive party")
		return
	if Vector2(game.players[0]["pos"]).distance_to(village_pos) >= 100.0:
		_fail("Party must respawn at active checkpoint Village de Valombre (got %s vs %s)" % [str(game.players[0]["pos"]), str(village_pos)])
		return
	if game.boss_spawned or int(mage["level"]) != saved_mage_lvl:
		_fail("Respawning at checkpoint must reset unfinished boss and preserve player level")
		return
	if game.save_manager.save_exists("CPT"):
		_fail("Respawning at checkpoint must NOT write a save file to disk")
		return
	# Verify Chapter 2 also defines 3 passable checkpoints
	game.world_gen.configure_chapter(2, game.world_seed, game.PARTY_START)
	if game.world_gen.checkpoints.size() != 3:
		_fail("Expected 3 calm checkpoints in Chapter 2 (got %d)" % game.world_gen.checkpoints.size())
		return
	for cp2 in game.world_gen.checkpoints:
		if not game.world_gen.is_passable_terrain(Vector2(cp2["pos"])):
			_fail("Chapter 2 checkpoint '%s' is not on passable terrain" % str(cp2["id"]))
			return
	game.world_gen.configure_chapter(1, game.world_seed, game.PARTY_START)
	game.active_checkpoint = {}
	game.reached_checkpoints.clear()

	# 12c. Player stun blocks movement and Priest Sanctuaire cleanses stun
	game.enemies.clear()
	game._apply_stun(mage, 2.0)
	if float(mage["stun_time"]) <= 0.0:
		_fail("Expected mage stun_time > 0 after _apply_stun")
		return
	mage["is_moving"] = true
	game._update_game(0.05)
	if bool(mage["is_moving"]):
		_fail("Stunned player must not move during _update_game")
		return
	priest["resource"] = 100.0
	priest["ulti_cd"] = 0.0
	game._use_ulti(priest)
	if float(mage["stun_time"]) != 0.0:
		_fail("Priest Sanctuaire should cleanse stun_time")
		return

	# 12d. Chain lightning propagation to nearby ally
	warrior["downed"] = false
	warrior["respawn_time"] = 0.0
	warrior["hp"] = warrior["max_hp"]
	warrior["shield"] = 0.0
	warrior["guard_time"] = 0.0
	warrior["stealth_time"] = 0.0
	warrior["pos"] = Vector2(2000.0, 1408.0)
	priest["downed"] = false
	priest["respawn_time"] = 0.0
	priest["hp"] = priest["max_hp"]
	priest["shield"] = 0.0
	priest["guard_time"] = 0.0
	priest["stealth_time"] = 0.0
	priest["pos"] = Vector2(2110.0, 1408.0)
	game._spawn_enemy_projectile("chain_orb", Vector2(1980.0, 1408.0), Vector2.RIGHT, 300.0, 24.0)
	game._update_enemy_projectiles(0.1)
	if float(warrior["hp"]) >= float(warrior["max_hp"]) or float(priest["hp"]) >= float(priest["max_hp"]):
		_fail("Chain orb must damage primary target and propagate to nearby ally")
		return

	# 12e. Poison pool DoT + slow
	mage["hp"] = mage["max_hp"]
	mage["poison_time"] = 0.0
	mage["slow_time"] = 0.0
	game._spawn_poison_pool(Vector2(mage["pos"]), 74.0, 4.8)
	game._update_poison_pools(0.4)
	if float(mage["hp"]) >= float(mage["max_hp"]) or float(mage["poison_time"]) <= 0.0 or float(mage["slow_time"]) <= 0.0:
		_fail("Poison pool must damage, poison, and slow players inside radius")
		return

	# 12f. Interactive signpost opens blocking dialogue
	game.story_current = {}
	game.story_queue.clear()
	warrior["pos"] = Vector2(game.world_gen.zone_signs[0]["pos"])
	game._interact(warrior)
	if not game._is_blocking_dialogue_active() or str(game.story_current.get("speaker", "")) != str(game.world_gen.zone_signs[0]["title"]):
		_fail("Interacting with signpost should open blocking dialogue with signpost title")
		return
	game.story_current = {}
	game.story_queue.clear()

	# 12g. Engineer AoE proximity mine damages and stuns multiple enemies
	game.enemies.clear()
	game.traps.clear()
	var mine_e1 := {"id": 951, "name": "M1", "pos": Vector2(2200.0, 1408.0), "hp": 300.0, "max_hp": 300.0, "boss": false, "stun_time": 0.0, "burn_time": 0.0, "aggro": {}, "knockback_vel": Vector2.ZERO}
	var mine_e2 := {"id": 952, "name": "M2", "pos": Vector2(2280.0, 1408.0), "hp": 300.0, "max_hp": 300.0, "boss": false, "stun_time": 0.0, "burn_time": 0.0, "aggro": {}, "knockback_vel": Vector2.ZERO}
	game.enemies.append(mine_e1)
	game.enemies.append(mine_e2)
	game.traps.append({"owner": int(warrior["device"]), "pos": Vector2(2230.0, 1408.0), "detect_radius": 78.0, "blast_radius": 122.0, "power": 1.0, "life": 20.0, "pulse_phase": 0.0})
	game._update_traps(0.1)
	if not game.traps.is_empty():
		_fail("Engineer mine should detonate and be removed when enemy enters detect_radius")
		return
	if float(mine_e1["hp"]) >= 300.0 or float(mine_e2["hp"]) >= 300.0 or float(mine_e1["stun_time"]) <= 0.0 or float(mine_e2["stun_time"]) <= 0.0:
		_fail("Engineer AoE mine must damage and stun both enemies in blast_radius")
		return

	# 13. Difficulty badges, zero Ulti time CD, zero passive charge, and strict role-only Ulti charging
	for cdata in game.CLASSES:
		if not cdata.has("difficulty") or not cdata.has("difficulty_label"):
			_fail("Every class must define difficulty and difficulty_label")
			return
		if int(cdata["difficulty"]) < 1 or int(cdata["difficulty"]) > 3:
			_fail("Class difficulty must be in 1..3 (got %s)" % str(cdata["difficulty"]))
			return
		if float(cdata["special_cost"]) != 0.0 or float(cdata["ulti_cost"]) != 100.0 or float(cdata["ulti_cd"]) != 0.0:
			_fail("Every class must have special_cost == 0.0, ulti_cost == 100.0, ulti_cd == 0.0")
			return
	game.enemies.clear()
	for p_idle in game.players:
		p_idle["hot_time"] = 0.0
		p_idle["resource"] = 0.0
	game._update_game(1.0)
	if float(assassin["resource"]) != 0.0 or float(priest["resource"]) != 0.0 or float(warrior["resource"]) != 0.0:
		_fail("Ulti gauge must NOT charge passively when idle (got ass=%s pri=%s war=%s)" % [str(assassin["resource"]), str(priest["resource"]), str(warrior["resource"])])
		return
	var dps_test_foe := {"id": 960, "name": "Dummy", "pos": assassin["pos"] + Vector2(30, 0), "hp": 2000.0, "max_hp": 2000.0, "armor": 0.0, "boss": false, "stun_time": 0.0, "slow_time": 0.0, "taunt_time": 0.0, "aggro": {}, "knockback_vel": Vector2.ZERO}
	game.enemies.append(dps_test_foe)
	# DPS does NOT charge Ulti by taking damage, only by dealing damage
	assassin["resource"] = 0.0
	assassin["hp"] = assassin["max_hp"]
	game._apply_player_damage(assassin, 20.0)
	if float(assassin["resource"]) != 0.0:
		_fail("DPS taking damage must NOT charge Ulti gauge")
		return
	assassin["special_cd"] = 0.0
	game._use_special(assassin)
	if float(assassin["resource"]) <= 0.0:
		_fail("Assassin dealing damage must charge Ulti gauge")
		return
	# Tank charges Ulti by taking/blocking damage & records raw stat_damage_taken
	warrior["resource"] = 0.0
	warrior["stat_damage_taken"] = 0.0
	warrior["hp"] = warrior["max_hp"]
	warrior["guard_time"] = 2.0
	game._apply_player_damage(warrior, 40.0)
	if float(warrior["resource"]) <= 0.0 or absf(float(warrior["stat_damage_taken"]) - 40.0) > 0.01:
		_fail("Tank taking damage must charge Ulti gauge and record raw stat_damage_taken (got res=%s, taken=%s)" % [str(warrior["resource"]), str(warrior["stat_damage_taken"])])
		return
	# Priest does NOT charge Ulti by taking damage, only by healing / shielding / purifying
	priest["resource"] = 0.0
	priest["hp"] = priest["max_hp"]
	game._apply_player_damage(priest, 20.0)
	if float(priest["resource"]) != 0.0:
		_fail("Priest taking damage must NOT charge Ulti gauge")
		return
	priest["stat_healing_done"] = 0.0
	warrior["hp"] = float(warrior["max_hp"]) - 50.0
	game._heal_player(warrior, 30.0, priest)
	game._grant_shield(warrior, 20.0, priest)
	if float(priest["resource"]) <= 0.0 or float(priest["stat_healing_done"]) < 49.0:
		_fail("Healer must charge Ulti gauge and record stat_healing_done on heal+shield")
		return

	# 14. COMBO synergy (+30% damage on provoked/slowed/stunned enemy for DPS)
	var c_foe1 := {"id": 961, "name": "Normal", "pos": assassin["pos"] + Vector2(30, 0), "hp": 2000.0, "max_hp": 2000.0, "armor": 0.0, "boss": false, "stun_time": 0.0, "slow_time": 0.0, "taunt_time": 0.0, "aggro": {}, "knockback_vel": Vector2.ZERO}
	var c_foe2 := {"id": 962, "name": "Controlled", "pos": assassin["pos"] + Vector2(30, 0), "hp": 2000.0, "max_hp": 2000.0, "armor": 0.0, "boss": false, "stun_time": 0.0, "slow_time": 0.0, "taunt_time": 2.0, "aggro": {}, "knockback_vel": Vector2.ZERO}
	game._damage_enemy(c_foe1, 100.0, assassin, true, 0.0)
	game._damage_enemy(c_foe2, 100.0, assassin, true, 0.0)
	if absf((2000.0 - float(c_foe2["hp"])) - (2000.0 - float(c_foe1["hp"])) * 1.30) > 0.5:
		_fail("DPS COMBO must deal +30% damage on controlled enemy (norm=%s, combo=%s)" % [str(2000.0 - float(c_foe1["hp"])), str(2000.0 - float(c_foe2["hp"]))])
		return

	# 15. Priest 3rd attack heal, Lumiere AoE wave, Sanctuaire +50% revive miracle
	game.enemies.clear()
	var p_foe := {"id": 963, "name": "PFoe", "pos": priest["pos"] + Vector2(40, 0), "hp": 2000.0, "max_hp": 2000.0, "armor": 0.0, "boss": false, "stun_time": 0.0, "slow_time": 0.0, "taunt_time": 0.0, "aggro": {}, "knockback_vel": Vector2.ZERO}
	game.enemies.append(p_foe)
	warrior["hp"] = 50.0
	priest["attack_hit_count"] = 0
	for _h in range(3):
		priest["attack_cd"] = 0.0
		game._player_attack(priest)
	if float(warrior["hp"]) <= 50.0:
		_fail("Priest every 3rd hit must heal lowest HP ally")
		return
	p_foe["pos"] = warrior["pos"] + Vector2(30, 0)
	var hp_p_foe_before := float(p_foe["hp"])
	priest["special_cd"] = 0.0
	game._use_special(priest)
	if float(p_foe["hp"]) >= hp_p_foe_before:
		_fail("Priest Lumiere must trigger golden AoE wave around healed ally")
		return
	game._knock_down_player(warrior)
	priest["resource"] = 100.0
	game._use_ulti(priest)
	if absf(float(warrior["revive_progress"]) - 2.5) > 0.05:
		_fail("Priest Sanctuaire must add +2.5s (+50%) revive progress to downed ally (got %s)" % str(warrior["revive_progress"]))
		return
	warrior["downed"] = false
	warrior["respawn_time"] = 0.0
	warrior["revive_progress"] = 0.0
	warrior["hp"] = warrior["max_hp"]

	# 16. Engineer max 2 turrets (3rd explodes oldest) + aura amplifies active Ulti gain (+40%, NO AFK charge) + shields
	game.players.clear()
	game._join_player(0, 4) # Engineer
	game._join_player(1, 5) # Druid
	game._join_player(2, 7) # Paladin
	game._join_player(3, 8) # Barbarian
	var eng: Dictionary = game.players[0]
	var druid: Dictionary = game.players[1]
	var paladin: Dictionary = game.players[2]
	var barb: Dictionary = game.players[3]
	game.turrets.clear()
	game.barbarian_totems.clear()
	game.enemies.clear()
	var t_foe := {"id": 970, "name": "TFoe", "pos": eng["pos"] + Vector2(40, 0), "hp": 1000.0, "max_hp": 1000.0, "armor": 0.0, "boss": false, "stun_time": 0.0, "slow_time": 0.0, "taunt_time": 0.0, "aggro": {}, "knockback_vel": Vector2.ZERO}
	game.enemies.append(t_foe)
	for _ti in range(3):
		eng["resource"] = 100.0
		game._use_ulti(eng)
	if game.turrets.size() != 2:
		_fail("Engineer must have at most 2 active turrets (got %d)" % game.turrets.size())
		return
	if float(t_foe["hp"]) >= 1000.0 or float(t_foe["stun_time"]) <= 0.0:
		_fail("Placing a 3rd Engineer turret must detonate the oldest and damage/stun nearby foes")
		return
	druid["pos"] = eng["pos"] + Vector2(40, 0)
	druid["resource"] = 0.0
	druid["shield"] = 0.0
	game.turrets[0]["aura_tick"] = 0.05
	game._update_turrets(0.2)
	if float(druid["resource"]) != 0.0 or float(druid["shield"]) <= 0.0:
		_fail("Engineer Mega-Turret aura must NOT give passive AFK Ulti charge, but must shield nearby allies")
		return
	game._charge_ulti(druid, 10.0)
	if absf(float(druid["resource"]) - 14.0) > 0.05:
		_fail("Engineer Mega-Turret aura must amplify active Ulti gain by +40%% (expected 14.0, got %s)" % str(druid["resource"]))
		return

	# 17. Druid Ronces spawns persistent zone that damages/slows foes and heals allies
	game.druid_zones.clear()
	druid["hp"] = float(druid["max_hp"]) - 40.0
	t_foe["pos"] = druid["pos"] + Vector2(30, 0)
	t_foe["slow_time"] = 0.0
	var hp_t_before := float(t_foe["hp"])
	druid["special_cd"] = 0.0
	game._use_special(druid)
	if game.druid_zones.size() != 1:
		_fail("Druid Ronces must spawn a persistent druid_zone")
		return
	var d_hp_after_cast := float(druid["hp"])
	game.druid_zones[0]["tick"] = 0.05
	game._update_druid_zones(0.1)
	if float(druid["hp"]) <= d_hp_after_cast or float(t_foe["hp"]) >= hp_t_before:
		_fail("Druid zone tick must heal allies and damage enemies inside")
		return

	# 18. Paladin Egide limited to 230px aura; Barbarian War Totem tank rework
	eng["pos"] = paladin["pos"] + Vector2(500.0, 0.0) # Outside 230px
	druid["pos"] = paladin["pos"] + Vector2(100.0, 0.0) # Inside 230px
	eng["shield"] = 0.0
	druid["shield"] = 0.0
	paladin["resource"] = 100.0
	game._use_ulti(paladin)
	if float(druid["shield"]) <= 0.0 or float(eng["shield"]) != 0.0:
		_fail("Paladin Egide must shield allies inside 230px aura and NOT far allies")
		return
	# Barbarian has lower personal HP and uses a War Totem to grab aggro & feed on zone damage
	if float(barb["max_hp"]) != 135.0:
		_fail("Barbarian must have 135 personal max_hp (got %s)" % str(barb["max_hp"]))
		return
	game.barbarian_totems.clear()
	barb["resource"] = 0.0
	barb["stat_damage_taken"] = 0.0
	barb["special_cd"] = 0.0
	t_foe["pos"] = barb["pos"] + Vector2(90.0, 0.0)
	t_foe["taunt_time"] = 0.0
	t_foe["taunt_device"] = -999
	game._use_special(barb)
	if game.barbarian_totems.size() != 1:
		_fail("Barbarian special must spawn a War Totem")
		return
	var totem_tgt: Dictionary = game._enemy_target(t_foe)
	if not bool(totem_tgt.get("is_totem", false)):
		_fail("Enemy near Barbarian War Totem must target the Totem")
		return
	var totem_ref: Dictionary = game.barbarian_totems[0]
	var t_hp_before_hit := float(totem_ref["hp"])
	barb["resource"] = 0.0
	game._damage_totem(int(totem_ref["id"]), 50.0)
	if float(totem_ref["hp"]) >= t_hp_before_hit or float(barb["stat_damage_taken"]) != 50.0 or float(barb["resource"]) <= 0.0:
		_fail("Damaging Barbarian Totem must reduce Totem HP, credit stat_damage_taken, and charge Barbarian Ulti")
		return
	var t_hp_before_feed := float(totem_ref["hp"])
	barb["resource"] = 0.0
	game._damage_enemy(t_foe, 100.0, barb, false, 1.0)
	if float(totem_ref["hp"]) <= t_hp_before_feed or float(barb["resource"]) <= 0.0:
		_fail("Damaging an enemy inside the Totem zone must heal the Totem and charge Barbarian Ulti")
		return
	# Barbarian Ulti (Rage Totemique) refills Totem HP, adds shield, buffs Barbarian
	totem_ref["hp"] = 10.0
	totem_ref["shield"] = 0.0
	barb["resource"] = 100.0
	game._use_ulti(barb)
	if float(totem_ref["hp"]) != float(totem_ref["max_hp"]) or float(totem_ref["shield"]) <= 0.0 or float(barb["buff_time"]) <= 0.0:
		_fail("Barbarian Rage Totemique must refill Totem HP, grant Totem shield, and buff Barbarian")
		return

	# 19. Level-Up playstyle upgrades: Furie (+spd/+as), Maitrise (+ulti gain), Bastion (dash shield)
	var base_spd := float(eng["speed"])
	var base_as := float(eng["attack_speed"])
	eng["upgrade_choices"] = 3
	game._apply_upgrade_choice(eng, 1) # Furie
	if float(eng["speed"]) <= base_spd or float(eng["attack_speed"]) >= base_as:
		_fail("Furie upgrade must increase move speed and attack rate")
		return
	game._apply_upgrade_choice(eng, 2) # Maitrise
	eng["resource"] = 0.0
	game._charge_ulti(eng, 10.0)
	if float(eng["resource"]) <= 11.0:
		_fail("Maitrise upgrade must boost Ulti charge gain by +25%% (got %s)" % str(eng["resource"]))
		return
	game._apply_upgrade_choice(eng, 3) # Bastion
	eng["shield"] = 0.0
	game._dash(eng, Vector2.RIGHT, game._party_center())
	if float(eng["shield"]) <= 0.0:
		_fail("Bastion upgrade must grant shield on dodge/dash")
		return

	# 20. Chapter restart resets match stats
	eng["stat_damage_dealt"] = 500.0
	eng["stat_damage_taken"] = 200.0
	eng["stat_healing_done"] = 150.0
	game._restart_chapter(true)
	if float(eng["stat_damage_dealt"]) != 0.0 or float(eng["stat_damage_taken"]) != 0.0 or float(eng["stat_healing_done"]) != 0.0:
		_fail("Chapter restart must reset end-of-chapter stats")
		return

	# 21. Monster death animations & stylized persistent battle traces (Option B)
	var orc_death := SpriteBankScript.get_enemy_sheet("Orc guerrier", false, "death", "plains")
	if orc_death.is_empty() or not bool(orc_death.get("has_death_anim", false)) or int(orc_death.get("cols", 0)) != 4:
		_fail("Orc death sheet must load with has_death_anim=true and 4 frames (got %s)" % str(orc_death))
		return
	var demon_death := SpriteBankScript.get_enemy_sheet("Demon rapide", false, "death", "plains")
	if demon_death.is_empty() or not bool(demon_death.get("has_death_anim", false)) or int(demon_death.get("cols", 0)) != 4:
		_fail("Demon death sheet must load with has_death_anim=true and 4 frames")
		return
	var blood_death := SpriteBankScript.get_enemy_sheet("Monstre de sang", false, "death", "plains")
	if blood_death.is_empty() or not bool(blood_death.get("has_death_anim", false)) or int(blood_death.get("cols", 0)) != 4:
		_fail("Blood Monster death sheet must load with has_death_anim=true and 4 frames")
		return
	if SpriteBankScript.get_0x72_skull_tex() == null or SpriteBankScript.get_ninja_skull_tex() == null or SpriteBankScript.get_ninja_bone_tex() == null:
		_fail("Skull and bone remain textures must load cleanly")
		return
	if SpriteBankScript.get_ninja_fx_sheet("smoke_puff").is_empty():
		_fail("smoke_puff FX sheet must load cleanly")
		return
	game.enemies.clear()
	game.dying_enemies.clear()
	game.battle_remains.clear()
	var test_kills := [
		{"type_id": "squelette", "expected": "bones"},
		{"type_id": "slime_neutre", "expected": "slime"},
		{"type_id": "orc", "expected": "blood"},
		{"type_id": "gobelin_bombe", "expected": "scorch"},
	]
	for ki in range(test_kills.size()):
		var spec: Dictionary = test_kills[ki]
		var ke := game._spawn_enemy_type(str(spec["type_id"]), game.PARTY_START + Vector2(60.0 * float(ki), 0.0), "plains", false)
		ke["hp"] = 0.0
	game._update_enemies(0.016)
	if not game.enemies.is_empty():
		_fail("Dead enemies must be removed from active enemies array")
		return
	if game.dying_enemies.size() != test_kills.size():
		_fail("Killing %d enemies must queue %d dying_enemies (got %d)" % [test_kills.size(), test_kills.size(), game.dying_enemies.size()])
		return
	var got_kinds: Array[String] = []
	for de in game.dying_enemies:
		got_kinds.append(str(de.get("remain_kind", "")))
	for spec in test_kills:
		if not got_kinds.has(str(spec["expected"])):
			_fail("Expected remain_kind '%s' in dying_enemies (got %s)" % [str(spec["expected"]), str(got_kinds)])
			return
	for _step in range(12):
		game._update_dying_enemies(0.06)
	if not game.dying_enemies.is_empty():
		_fail("dying_enemies must clear after death animation duration elapses (left %d)" % game.dying_enemies.size())
		return
	if game.battle_remains.size() != test_kills.size():
		_fail("battle_remains must contain %d traces after death animations complete (got %d)" % [test_kills.size(), game.battle_remains.size()])
		return
	for ci in range(game.MAX_BATTLE_REMAINS + 20):
		game._spawn_battle_remain(game.PARTY_START + Vector2(float(ci), 0.0), "blood", 1.0, false, false)
	if game.battle_remains.size() != game.MAX_BATTLE_REMAINS:
		_fail("battle_remains must enforce FIFO cap of %d (got %d)" % [game.MAX_BATTLE_REMAINS, game.battle_remains.size()])
		return
	game._restart_chapter(false)
	if not game.dying_enemies.is_empty() or not game.battle_remains.is_empty():
		_fail("_restart_chapter must clear dying_enemies and battle_remains")
		return

	print("All 3-button class, difficulty badge, zero-passive role-only ulti gauge, COMBO synergy, Priest/Engineer/Druid/Paladin/Barbarian Totem, playstyle level-up, rankings stats, revive, wipe, stun, chain lightning, poison pool, signpost, AoE mine, and death animation/battle remains tests passed")
	quit(0)


func _fail(message: String) -> void:
	push_error(message)
	quit(1)
