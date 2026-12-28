extends Node

# Pooled SFX & Jingle manager for Chroniques de Valombre.
# - Fixed pool of 20 AudioStreamPlayer nodes (zero runtime allocation on Batocera/RPi).
# - Dedicated jingle_player so fanfares are never cut off by combat SFX.
# - Per-ID cooldown anti-spam + anti-repeat variant picker + subtle pitch jitter.

const BASE := "res://assets/sfx/"
const MUSIC_BASE := "res://assets/musics/"
const POOL_SIZE := 20

const MUSIC_TRACKS := {
	"village": {"files": ["animal_village.ogg"], "vol": -1.5},
	"overworld": {"files": ["overworld.ogg", "overworld_2.ogg"], "vol": -2.0},
	"dungeon": {"files": ["dungeon_1.ogg"], "vol": -1.5},
}

const SOUNDS := {
	# --- UI / Menus ---
	"ui_move": {"files": ["ui/pop_1.wav", "ui/pop_2.wav"], "vol": -10.0, "pitch_min": 0.96, "pitch_max": 1.06, "cd": 0.03},
	"ui_confirm": {"files": ["ui/select_1.wav", "ui/select_2.wav"], "vol": -6.5, "pitch_min": 0.98, "pitch_max": 1.04, "cd": 0.04},
	"ui_back": {"files": ["ui/cancel.wav"], "vol": -6.5, "pitch_min": 0.96, "pitch_max": 1.02, "cd": 0.04},
	"ui_error": {"files": ["ui/click_double_off.wav"], "vol": -6.0, "pitch_min": 0.95, "pitch_max": 1.0, "cd": 0.12},
	"ui_delete": {"files": ["materials/paper_tear_1.wav"], "vol": -5.0, "pitch_min": 0.96, "pitch_max": 1.04, "cd": 0.10},
	"hero_lock": {"files": ["weapons/weapon_equip_short.wav"], "vol": -4.5, "pitch_min": 0.95, "pitch_max": 1.08, "cd": 0.05},
	"pause_open": {"files": ["ui/toggle_on.wav"], "vol": -6.5, "pitch_min": 1.0, "pitch_max": 1.0, "cd": 0.08},
	"pause_close": {"files": ["ui/toggle_off.wav"], "vol": -6.5, "pitch_min": 1.0, "pitch_max": 1.0, "cd": 0.08},
	"intro_page": {"files": ["items/page_turn.wav"], "vol": -5.5, "pitch_min": 0.96, "pitch_max": 1.04, "cd": 0.08},
	"intro_raid": {"files": ["jingles/horror_sting.wav"], "vol": -5.0, "pitch_min": 1.0, "pitch_max": 1.0, "cd": 0.30},
	"story_open": {"files": ["items/book_open.wav"], "vol": -6.5, "pitch_min": 0.96, "pitch_max": 1.04, "cd": 0.12},
	"story_next": {"files": ["items/page_turn.wav"], "vol": -7.0, "pitch_min": 0.98, "pitch_max": 1.06, "cd": 0.06},
	"target_lock": {"files": ["ui/select_3.wav"], "vol": -10.5, "pitch_min": 1.15, "pitch_max": 1.25, "cd": 0.06},

	# --- Movement & Footsteps ---
	"footstep_grass": {"files": ["footsteps/grass/digital_footstep_grass_1.wav", "footsteps/grass/digital_footstep_grass_2.wav", "footsteps/grass/digital_footstep_grass_3.wav", "footsteps/grass/digital_footstep_grass_4.wav"], "vol": -16.0, "pitch_min": 0.92, "pitch_max": 1.08, "cd": 0.22},
	"footstep_gravel": {"files": ["footsteps/gravel/digital_footstep_gravel_1.wav", "footsteps/gravel/digital_footstep_gravel_2.wav", "footsteps/gravel/digital_footstep_gravel_3.wav", "footsteps/gravel/digital_footstep_gravel_4.wav"], "vol": -16.0, "pitch_min": 0.92, "pitch_max": 1.08, "cd": 0.22},
	"footstep_stone": {"files": ["footsteps/stone/foley_footstep_concrete_1.wav", "footsteps/stone/foley_footstep_concrete_2.wav", "footsteps/stone/foley_footstep_concrete_3.wav", "footsteps/stone/foley_footstep_concrete_4.wav"], "vol": -15.5, "pitch_min": 0.92, "pitch_max": 1.08, "cd": 0.22},
	"footstep_wood": {"files": ["footsteps/wood/digital_footstep_wood_1.wav", "footsteps/wood/digital_footstep_wood_2.wav", "footsteps/wood/digital_footstep_wood_3.wav", "footsteps/wood/digital_footstep_wood_4.wav"], "vol": -15.5, "pitch_min": 0.92, "pitch_max": 1.08, "cd": 0.22},
	"dash": {"files": ["weapons/whoosh_1.wav", "weapons/whoosh_2.wav"], "vol": -5.5, "pitch_min": 1.08, "pitch_max": 1.22, "cd": 0.08},
	"heavy_stomp": {"files": ["footsteps/stone/foley_footstep_concrete_1.wav", "footsteps/stone/foley_footstep_concrete_2.wav", "footsteps/stone/foley_footstep_concrete_3.wav", "footsteps/stone/foley_footstep_concrete_4.wav"], "vol": -7.0, "pitch_min": 0.52, "pitch_max": 0.65, "cd": 0.24},

	# --- Basic Attacks (9 classes) ---
	"attack_bow": {"files": ["weapons/elastic_twang.wav"], "vol": -5.5, "pitch_min": 0.95, "pitch_max": 1.10, "cd": 0.06},
	"attack_magic": {"files": ["weapons/throw.wav"], "vol": -6.5, "pitch_min": 1.12, "pitch_max": 1.26, "cd": 0.06},
	"attack_dagger": {"files": ["weapons/sword_light.wav"], "vol": -6.0, "pitch_min": 1.16, "pitch_max": 1.30, "cd": 0.05},
	"attack_holy": {"files": ["materials/glass_ping_small.wav"], "vol": -8.5, "pitch_min": 1.08, "pitch_max": 1.22, "cd": 0.07},
	"attack_engineer": {"files": ["weapons/shot_muffled.wav"], "vol": -6.0, "pitch_min": 1.0, "pitch_max": 1.14, "cd": 0.06},
	"attack_nature": {"files": ["magic/air_burst.wav"], "vol": -6.5, "pitch_min": 1.05, "pitch_max": 1.20, "cd": 0.06},
	"attack_sword": {"files": ["weapons/sword_slice.wav", "weapons/sword_light.wav"], "vol": -5.5, "pitch_min": 0.92, "pitch_max": 1.04, "cd": 0.06},
	"attack_paladin": {"files": ["weapons/sword_clash.wav", "weapons/sword_slice.wav"], "vol": -5.5, "pitch_min": 0.88, "pitch_max": 1.0, "cd": 0.06},
	"attack_axe": {"files": ["combat/swipe.wav", "weapons/harsh_thud.wav"], "vol": -4.5, "pitch_min": 0.80, "pitch_max": 0.94, "cd": 0.06},
	"crit_hit": {"files": ["weapons/sword_clash_2.wav"], "vol": -2.5, "pitch_min": 1.05, "pitch_max": 1.15, "cd": 0.06},

	# --- Specials (9 classes) ---
	"skill_pierce_arrow": {"files": ["weapons/whoosh_2.wav"], "vol": -4.0, "pitch_min": 1.18, "pitch_max": 1.28, "cd": 0.08},
	"skill_fireball_cast": {"files": ["magic/fire_lighting.wav"], "vol": -3.5, "pitch_min": 0.95, "pitch_max": 1.05, "cd": 0.08},
	"skill_bleed_slash": {"files": ["weapons/sword_slice.wav"], "vol": -4.0, "pitch_min": 1.15, "pitch_max": 1.25, "cd": 0.06},
	"skill_heal": {"files": ["items/heart_collect.wav"], "vol": -4.5, "pitch_min": 0.98, "pitch_max": 1.06, "cd": 0.08},
	"skill_mine_drop": {"files": ["environment/lock_lock.wav"], "vol": -5.0, "pitch_min": 0.95, "pitch_max": 1.05, "cd": 0.08},
	"skill_vines": {"files": ["items/broom_sweep_1.wav", "items/broom_sweep_2.wav"], "vol": -4.0, "pitch_min": 0.85, "pitch_max": 0.98, "cd": 0.08},
	"skill_shield_bash": {"files": ["materials/metal_clang.wav"], "vol": -3.5, "pitch_min": 0.92, "pitch_max": 1.04, "cd": 0.08},
	"skill_judgement": {"files": ["materials/glass_ping_big.wav"], "vol": -4.0, "pitch_min": 0.96, "pitch_max": 1.05, "cd": 0.08},
	"skill_whirlwind": {"files": ["weapons/whoosh_2.wav"], "vol": -3.5, "pitch_min": 0.82, "pitch_max": 0.92, "cd": 0.08},

	# --- Ultis (9 classes) ---
	"ulti_arrow_cone": {"files": ["weapons/whoosh_2.wav"], "vol": -2.5, "pitch_min": 1.05, "pitch_max": 1.15, "cd": 0.10},
	"ulti_arcane_nova": {"files": ["magic/explosion_large.wav"], "vol": -2.0, "pitch_min": 1.05, "pitch_max": 1.12, "cd": 0.10},
	"ulti_stealth": {"files": ["magic/ghost.wav"], "vol": -3.5, "pitch_min": 0.95, "pitch_max": 1.05, "cd": 0.10},
	"ulti_sanctuary": {"files": ["jingles/vibraphone/vibraphone_chime_positive.wav"], "vol": -3.0, "pitch_min": 1.0, "pitch_max": 1.05, "cd": 0.12},
	"ulti_turret_deploy": {"files": ["machines/hydraulic_up.wav"], "vol": -3.5, "pitch_min": 0.98, "pitch_max": 1.06, "cd": 0.10},
	"ulti_forest_fury": {"files": ["magic/power_up_2.wav"], "vol": -3.0, "pitch_min": 0.95, "pitch_max": 1.05, "cd": 0.10},
	"ulti_bastion": {"files": ["voices/man_0.wav", "voices/man_4.wav"], "vol": -2.5, "pitch_min": 0.88, "pitch_max": 0.96, "cd": 0.10},
	"ulti_aegis": {"files": ["jingles/brass/brass_chime_positive.wav"], "vol": -3.0, "pitch_min": 1.0, "pitch_max": 1.04, "cd": 0.10},
	"ulti_berserk": {"files": ["magic/grow_big.wav"], "vol": -2.0, "pitch_min": 0.85, "pitch_max": 0.95, "cd": 0.10},

	# --- Hits, Enemies, Hazards, Turrets, Crates ---
	"enemy_hit": {"files": ["combat/punch.wav", "combat/punch_2.wav", "combat/punch_3.wav"], "vol": -7.5, "pitch_min": 0.92, "pitch_max": 1.12, "cd": 0.05},
	"enemy_hit_bone": {"files": ["combat/bone_snap.wav"], "vol": -7.0, "pitch_min": 0.95, "pitch_max": 1.12, "cd": 0.06},
	"enemy_hit_slime": {"files": ["combat/splat_quick.wav", "combat/splat_double_quick.wav"], "vol": -7.5, "pitch_min": 0.92, "pitch_max": 1.12, "cd": 0.06},
	"enemy_hit_armor": {"files": ["materials/metal_blunt_tap.wav"], "vol": -7.0, "pitch_min": 0.88, "pitch_max": 1.05, "cd": 0.06},
	"enemy_death": {"files": ["combat/crunch_quick.wav", "combat/crunch_splat.wav"], "vol": -6.0, "pitch_min": 0.90, "pitch_max": 1.10, "cd": 0.06},
	"enemy_aggro": {"files": ["voices/man_1.wav", "voices/man_2.wav"], "vol": -10.0, "pitch_min": 1.15, "pitch_max": 1.35, "cd": 0.35},
	"enemy_attack_slash": {"files": ["weapons/sword_light.wav"], "vol": -7.5, "pitch_min": 0.84, "pitch_max": 0.96, "cd": 0.08},
	"enemy_attack_claw": {"files": ["combat/swipe.wav"], "vol": -7.5, "pitch_min": 1.05, "pitch_max": 1.20, "cd": 0.08},
	"enemy_attack_ranged": {"files": ["weapons/throw.wav"], "vol": -8.0, "pitch_min": 0.95, "pitch_max": 1.10, "cd": 0.08},
	"enemy_charge": {"files": ["weapons/harsh_thud.wav"], "vol": -3.0, "pitch_min": 0.85, "pitch_max": 0.95, "cd": 0.10},
	"explosion_fireball": {"files": ["magic/explosion_medium.wav"], "vol": -3.0, "pitch_min": 0.94, "pitch_max": 1.06, "cd": 0.08},
	"explosion_mine": {"files": ["magic/explosion_large.wav"], "vol": -2.5, "pitch_min": 0.96, "pitch_max": 1.05, "cd": 0.08},
	"explosion_bomb": {"files": ["magic/explosion_large.wav"], "vol": -2.0, "pitch_min": 0.88, "pitch_max": 0.98, "cd": 0.08},
	"rock_slam": {"files": ["weapons/harsh_thud.wav"], "vol": -2.0, "pitch_min": 0.72, "pitch_max": 0.82, "cd": 0.10},
	"rock_rumble": {"files": ["materials/stone_push_short.wav"], "vol": -5.0, "pitch_min": 0.85, "pitch_max": 0.95, "cd": 0.12},
	"frost_nova": {"files": ["magic/ice_in_water.wav"], "vol": -3.0, "pitch_min": 0.85, "pitch_max": 0.95, "cd": 0.10},
	"frost_hit": {"files": ["magic/ice_in_water.wav"], "vol": -5.5, "pitch_min": 1.08, "pitch_max": 1.20, "cd": 0.08},
	"chain_lightning": {"files": ["magic/wobble.wav"], "vol": -4.5, "pitch_min": 1.25, "pitch_max": 1.45, "cd": 0.08},
	"poison_splat": {"files": ["combat/squelching_3.wav"], "vol": -6.0, "pitch_min": 0.92, "pitch_max": 1.08, "cd": 0.10},
	"turret_shot": {"files": ["weapons/shot_muffled.wav"], "vol": -11.0, "pitch_min": 1.25, "pitch_max": 1.40, "cd": 0.08},
	"crate_hit": {"files": ["materials/wood_small_hollow.wav", "materials/wood_small_drop.wav"], "vol": -6.0, "pitch_min": 0.92, "pitch_max": 1.10, "cd": 0.05},
	"crate_break": {"files": ["combat/crunch.wav"], "vol": -4.5, "pitch_min": 0.95, "pitch_max": 1.08, "cd": 0.08},

	# --- Player Damage, Status, Survival, Items ---
	"player_hurt": {"files": ["combat/hurt.wav"], "vol": -5.0, "pitch_min": 0.92, "pitch_max": 1.08, "cd": 0.08},
	"player_block": {"files": ["materials/metal_blunt_tap.wav"], "vol": -5.5, "pitch_min": 1.05, "pitch_max": 1.18, "cd": 0.08},
	"status_poison": {"files": ["combat/squelching_1.wav"], "vol": -7.0, "pitch_min": 1.0, "pitch_max": 1.12, "cd": 0.20},
	"status_burn": {"files": ["magic/fire_lighting.wav"], "vol": -6.5, "pitch_min": 1.05, "pitch_max": 1.18, "cd": 0.20},
	"status_stun": {"files": ["magic/undesired_effect.wav"], "vol": -5.5, "pitch_min": 0.95, "pitch_max": 1.05, "cd": 0.20},
	"player_downed": {"files": ["jingles/brass/brass_negative.wav"], "vol": -3.0, "pitch_min": 1.0, "pitch_max": 1.0, "cd": 0.25},
	"player_revive": {"files": ["jingles/brass/brass_chime_positive.wav"], "vol": -3.0, "pitch_min": 1.0, "pitch_max": 1.05, "cd": 0.20},
	"potion_drink": {"files": ["items/drink_slurp.wav"], "vol": -4.5, "pitch_min": 0.98, "pitch_max": 1.05, "cd": 0.15},
	"heal_tick": {"files": ["items/heart_collect.wav"], "vol": -11.0, "pitch_min": 1.08, "pitch_max": 1.18, "cd": 0.25},

	# --- Progression, Loot, Events & Jingles ---
	"level_up": {"files": ["jingles/brass/brass_positive_long.wav"], "vol": -2.0, "pitch_min": 1.0, "pitch_max": 1.0, "cd": 0.20},
	"upgrade_pick": {"files": ["weapons/weapon_upgrade.wav"], "vol": -3.5, "pitch_min": 0.98, "pitch_max": 1.06, "cd": 0.08},
	"reliquary_pickup": {"files": ["items/gem_collect.wav"], "vol": -2.5, "pitch_min": 1.0, "pitch_max": 1.0, "cd": 0.20},
	"chapter_start": {"files": ["jingles/brass/brass_level_start.wav"], "vol": -3.0, "pitch_min": 1.0, "pitch_max": 1.0, "cd": 0.30},
	"chapter_complete": {"files": ["jingles/brass/brass_level_complete.wav"], "vol": -2.0, "pitch_min": 1.0, "pitch_max": 1.0, "cd": 0.30},
	"boss_death": {"files": ["jingles/brass/brass_positive_long.wav"], "vol": -2.0, "pitch_min": 0.92, "pitch_max": 0.98, "cd": 0.30},
	"party_wipe": {"files": ["jingles/brass/brass_defeated.wav"], "vol": -2.5, "pitch_min": 1.0, "pitch_max": 1.0, "cd": 0.30},
	"alert_boss": {"files": ["jingles/horror_sting.wav"], "vol": -3.0, "pitch_min": 0.92, "pitch_max": 0.98, "cd": 0.30},
	"alert_horde": {"files": ["jingles/brass/brass_mystery.wav"], "vol": -3.5, "pitch_min": 1.0, "pitch_max": 1.0, "cd": 0.30},
	"event_clear": {"files": ["jingles/brass/brass_chime_positive.wav"], "vol": -3.0, "pitch_min": 1.0, "pitch_max": 1.0, "cd": 0.20},
	"village_heal": {"files": ["jingles/vibraphone/vibraphone_chime_positive.wav"], "vol": -4.0, "pitch_min": 1.0, "pitch_max": 1.0, "cd": 0.25},
	"cave_enter": {"files": ["environment/creaky_door_short.wav"], "vol": -4.5, "pitch_min": 0.92, "pitch_max": 1.0, "cd": 0.25},

	# --- Chapter 2: Castle Mechanics & WoW Bosses ---
	"gate_open": {"files": ["machines/industrial_door_open.wav"], "vol": -3.5, "pitch_min": 0.95, "pitch_max": 1.05, "cd": 0.15},
	"gate_close": {"files": ["machines/industrial_door_close.wav"], "vol": -3.0, "pitch_min": 0.92, "pitch_max": 1.02, "cd": 0.15},
	"rockslide": {"files": ["materials/stone_push_long.wav", "materials/concrete_scrape.wav"], "vol": -2.5, "pitch_min": 0.86, "pitch_max": 0.98, "cd": 0.20},
	"switch_press": {"files": ["environment/lock_unlock.wav"], "vol": -4.0, "pitch_min": 0.98, "pitch_max": 1.08, "cd": 0.10},
	"lever_pull": {"files": ["environment/lock_quick.wav"], "vol": -3.5, "pitch_min": 0.95, "pitch_max": 1.06, "cd": 0.10},
	"cart_move": {"files": ["machines/hydraulic_up.wav"], "vol": -3.5, "pitch_min": 0.94, "pitch_max": 1.04, "cd": 0.25},
	"cart_stop": {"files": ["machines/hydraulic_down.wav"], "vol": -3.5, "pitch_min": 0.94, "pitch_max": 1.04, "cd": 0.25},
	"spike_trap": {"files": ["materials/metal_clang.wav"], "vol": -5.0, "pitch_min": 1.05, "pitch_max": 1.20, "cd": 0.18},
	"boss_repulse": {"files": ["magic/air_burst.wav"], "vol": -2.0, "pitch_min": 0.78, "pitch_max": 0.90, "cd": 0.18},
	"hound_summon": {"files": ["voices/man_2.wav"], "vol": -3.0, "pitch_min": 0.75, "pitch_max": 0.88, "cd": 0.25},
}

var enabled: bool = true
var music_enabled: bool = true
var master_volume_db: float = 0.0
var music_volume_db: float = -16.0
var play_counts: Dictionary = {}
var last_played_id: String = ""
var current_music_id: String = ""
var target_music_id: String = ""
var current_music_file: String = ""
var music_play_counts: Dictionary = {}

var _pool: Array[AudioStreamPlayer] = []
var _pool_cursor: int = 0
var _jingle_player: AudioStreamPlayer = null
var _stream_cache: Dictionary = {}
var _last_play_msec: Dictionary = {}
var _last_variant_idx: Dictionary = {}

var _music_players: Array[AudioStreamPlayer] = []
var _music_active_idx: int = 0
var _music_fade_t: float = 1.0
var _music_fade_dur: float = 1.2
var _music_duck_db: float = 0.0
var _music_duck_target: float = 0.0
var _music_stream_cache: Dictionary = {}
var _music_variant_idx: Dictionary = {}
var _music_stop_on_fade_done: bool = false


func _ready() -> void:
	for i in range(POOL_SIZE):
		var player := AudioStreamPlayer.new()
		player.name = "SfxPlayer%d" % i
		add_child(player)
		_pool.append(player)
	_jingle_player = AudioStreamPlayer.new()
	_jingle_player.name = "JinglePlayer"
	add_child(_jingle_player)
	for mi in range(2):
		var mp := AudioStreamPlayer.new()
		mp.name = "MusicPlayer%d" % mi
		mp.volume_db = -80.0
		add_child(mp)
		_music_players.append(mp)
	set_process(true)


func _exit_tree() -> void:
	for p in _pool:
		p.stop()
		p.stream = null
	if _jingle_player != null:
		_jingle_player.stop()
		_jingle_player.stream = null
	for mp in _music_players:
		mp.stop()
		mp.stream = null
	_stream_cache.clear()
	_music_stream_cache.clear()


func _process(delta: float) -> void:
	update_music(delta)


func reset_stats() -> void:
	play_counts.clear()
	last_played_id = ""
	_last_play_msec.clear()
	music_play_counts.clear()


func _load_stream(rel_path: String) -> AudioStream:
	if _stream_cache.has(rel_path):
		return _stream_cache[rel_path]
	var full_path := BASE + rel_path
	var stream: AudioStream = null
	if ResourceLoader.exists(full_path):
		var res = load(full_path)
		if res is AudioStream:
			stream = res
	if stream == null and FileAccess.file_exists(full_path):
		var wav := AudioStreamWAV.load_from_file(full_path)
		if wav != null:
			stream = wav
	_stream_cache[rel_path] = stream
	return stream


func _pick_file(sound_id: String, files: Array) -> String:
	if files.is_empty():
		return ""
	if files.size() == 1:
		return str(files[0])
	var last_idx := int(_last_variant_idx.get(sound_id, -1))
	var idx := randi_range(0, files.size() - 1)
	if idx == last_idx:
		idx = posmod(idx + randi_range(1, files.size() - 1), files.size())
	_last_variant_idx[sound_id] = idx
	return str(files[idx])


func _can_play(sound_id: String, cooldown_sec: float) -> bool:
	if cooldown_sec <= 0.0:
		return true
	var now_msec := Time.get_ticks_msec()
	var prev_msec := int(_last_play_msec.get(sound_id, -999999))
	if now_msec - prev_msec < int(cooldown_sec * 1000.0):
		return false
	_last_play_msec[sound_id] = now_msec
	return true


func _acquire_player() -> AudioStreamPlayer:
	if _pool.is_empty():
		return null
	for offset in range(_pool.size()):
		var idx := (_pool_cursor + offset) % _pool.size()
		var p: AudioStreamPlayer = _pool[idx]
		if not p.playing:
			_pool_cursor = (idx + 1) % _pool.size()
			return p
	var oldest: AudioStreamPlayer = _pool[_pool_cursor]
	_pool_cursor = (_pool_cursor + 1) % _pool.size()
	return oldest


func play(sound_id: String, pitch_override: float = 0.0, vol_offset_db: float = 0.0) -> bool:
	if not enabled or not SOUNDS.has(sound_id):
		return false
	var cfg: Dictionary = SOUNDS[sound_id]
	if not _can_play(sound_id, float(cfg.get("cd", 0.0))):
		return false
	var files: Array = cfg.get("files", [])
	var picked := _pick_file(sound_id, files)
	var stream := _load_stream(picked) if not picked.is_empty() else null
	if stream == null:
		return false
	play_counts[sound_id] = int(play_counts.get(sound_id, 0)) + 1
	last_played_id = sound_id
	var player := _acquire_player()
	if player != null and is_inside_tree():
		player.stream = stream
		player.volume_db = master_volume_db + float(cfg.get("vol", 0.0)) + vol_offset_db
		if pitch_override > 0.0:
			player.pitch_scale = pitch_override
		else:
			player.pitch_scale = randf_range(float(cfg.get("pitch_min", 1.0)), float(cfg.get("pitch_max", 1.0)))
		player.play()
	return true


func play_jingle(sound_id: String, vol_offset_db: float = 0.0) -> bool:
	if not enabled or not SOUNDS.has(sound_id):
		return false
	var cfg: Dictionary = SOUNDS[sound_id]
	if not _can_play(sound_id, float(cfg.get("cd", 0.0))):
		return false
	var files: Array = cfg.get("files", [])
	var picked := _pick_file(sound_id, files)
	var stream := _load_stream(picked) if not picked.is_empty() else null
	if stream == null:
		return false
	play_counts[sound_id] = int(play_counts.get(sound_id, 0)) + 1
	last_played_id = sound_id
	if _jingle_player != null and is_inside_tree():
		_jingle_player.stream = stream
		_jingle_player.volume_db = master_volume_db + float(cfg.get("vol", 0.0)) + vol_offset_db
		_jingle_player.pitch_scale = randf_range(float(cfg.get("pitch_min", 1.0)), float(cfg.get("pitch_max", 1.0)))
		_jingle_player.play()
	return true


func _load_music_stream(rel_path: String, should_loop: bool) -> AudioStream:
	if _music_stream_cache.has(rel_path):
		var cached: AudioStream = _music_stream_cache[rel_path]
		if cached is AudioStreamWAV:
			cached.loop_mode = AudioStreamWAV.LOOP_FORWARD if should_loop else AudioStreamWAV.LOOP_DISABLED
		elif cached is AudioStreamOggVorbis:
			cached.loop = should_loop
		return cached
	var full_path := MUSIC_BASE + rel_path
	var stream: AudioStream = null
	if ResourceLoader.exists(full_path):
		var res = load(full_path)
		if res is AudioStream:
			stream = res
	if stream == null and FileAccess.file_exists(full_path):
		if rel_path.ends_with(".ogg"):
			var ogg := AudioStreamOggVorbis.load_from_file(full_path)
			if ogg != null:
				stream = ogg
		else:
			var wav := AudioStreamWAV.load_from_file(full_path)
			if wav != null:
				stream = wav
	if stream is AudioStreamWAV:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD if should_loop else AudioStreamWAV.LOOP_DISABLED
		if should_loop and stream.loop_end <= 0:
			stream.loop_begin = 0
			stream.loop_end = maxi(1, int(stream.get_length() * float(stream.mix_rate)))
	elif stream is AudioStreamOggVorbis:
		stream.loop = should_loop
	_music_stream_cache[rel_path] = stream
	return stream


func _next_music_file(track_id: String, files: Array) -> String:
	if files.is_empty():
		return ""
	if files.size() == 1:
		return str(files[0])
	var prev_idx := int(_music_variant_idx.get(track_id, -1))
	var next_idx := posmod(prev_idx + 1, files.size())
	_music_variant_idx[track_id] = next_idx
	return str(files[next_idx])


func _music_target_db(track_id: String) -> float:
	if not MUSIC_TRACKS.has(track_id):
		return -80.0
	var cfg: Dictionary = MUSIC_TRACKS[track_id]
	return master_volume_db + music_volume_db + float(cfg.get("vol", 0.0)) + _music_duck_db


func play_music(track_id: String, fade_duration: float = 1.2, force_advance: bool = false) -> bool:
	if not enabled or not music_enabled or not MUSIC_TRACKS.has(track_id):
		return false
	if not force_advance and track_id == target_music_id and current_music_id == track_id:
		return true
	var cfg: Dictionary = MUSIC_TRACKS[track_id]
	var files: Array = cfg.get("files", [])
	var picked := _next_music_file(track_id, files)
	if picked.is_empty():
		return false
	var should_loop := files.size() == 1
	var stream := _load_music_stream(picked, should_loop)
	if stream == null:
		return false
	current_music_id = track_id
	target_music_id = track_id
	current_music_file = picked
	music_play_counts[track_id] = int(music_play_counts.get(track_id, 0)) + 1
	_music_stop_on_fade_done = false
	_music_fade_dur = maxf(0.05, fade_duration)
	if _music_players.size() == 2 and is_inside_tree():
		var next_idx := 1 - _music_active_idx
		var incoming: AudioStreamPlayer = _music_players[next_idx]
		incoming.stream = stream
		if fade_duration <= 0.0:
			var old_p: AudioStreamPlayer = _music_players[_music_active_idx]
			old_p.stop()
			incoming.volume_db = _music_target_db(track_id)
			_music_fade_t = 1.0
		else:
			incoming.volume_db = -80.0
			_music_fade_t = 0.0
		incoming.play()
		_music_active_idx = next_idx
	else:
		_music_fade_t = 1.0
	return true


func stop_music(fade_duration: float = 0.8) -> void:
	target_music_id = ""
	if _music_players.size() < 2:
		current_music_id = ""
		current_music_file = ""
		return
	if fade_duration <= 0.0:
		for mp in _music_players:
			mp.stop()
		current_music_id = ""
		current_music_file = ""
		_music_fade_t = 1.0
		_music_stop_on_fade_done = false
	else:
		_music_fade_dur = maxf(0.05, fade_duration)
		_music_fade_t = 0.0
		_music_stop_on_fade_done = true


func set_music_ducked(ducked: bool) -> void:
	_music_duck_target = -5.5 if ducked else 0.0


func update_music(delta: float) -> void:
	_music_duck_db = move_toward(_music_duck_db, _music_duck_target, delta * 14.0)
	if _music_players.size() < 2:
		return
	var active: AudioStreamPlayer = _music_players[_music_active_idx]
	var outgoing: AudioStreamPlayer = _music_players[1 - _music_active_idx]
	var target_db := _music_target_db(current_music_id)

	if _music_fade_t < 1.0:
		_music_fade_t = minf(1.0, _music_fade_t + delta / maxf(0.05, _music_fade_dur))
		var gain_in := clampf(_music_fade_t, 0.0, 1.0)
		var gain_out := 1.0 - gain_in
		if _music_stop_on_fade_done:
			active.volume_db = linear_to_db(maxf(0.0001, db_to_linear(target_db) * gain_out))
			if outgoing.playing:
				outgoing.stop()
		else:
			active.volume_db = linear_to_db(maxf(0.0001, db_to_linear(target_db) * gain_in))
			if outgoing.playing:
				outgoing.volume_db = linear_to_db(maxf(0.0001, db_to_linear(target_db) * gain_out))
		if _music_fade_t >= 1.0:
			if _music_stop_on_fade_done:
				active.stop()
				current_music_id = ""
				current_music_file = ""
				_music_stop_on_fade_done = false
			elif outgoing.playing:
				outgoing.stop()
	elif active.playing:
		active.volume_db = target_db
	elif enabled and music_enabled and not target_music_id.is_empty() and MUSIC_TRACKS.has(target_music_id):
		var cfg: Dictionary = MUSIC_TRACKS[target_music_id]
		var files: Array = cfg.get("files", [])
		if files.size() > 1 and is_inside_tree():
			play_music(target_music_id, 0.6, true)


func validate_all_music() -> Array[String]:
	var errors: Array[String] = []
	for track_id in MUSIC_TRACKS.keys():
		var cfg: Dictionary = MUSIC_TRACKS[track_id]
		var files: Array = cfg.get("files", [])
		if files.is_empty():
			errors.append("%s: empty music files list" % str(track_id))
			continue
		var should_loop := files.size() == 1
		for rel_path in files:
			var full_path := MUSIC_BASE + str(rel_path)
			if not ResourceLoader.exists(full_path) and not FileAccess.file_exists(full_path):
				errors.append("%s: missing music file %s" % [str(track_id), full_path])
				continue
			var stream := _load_music_stream(str(rel_path), should_loop)
			if stream == null:
				errors.append("%s: failed to load music stream %s" % [str(track_id), full_path])
	return errors


func validate_all_sounds() -> Array[String]:
	var errors: Array[String] = []
	for sound_id in SOUNDS.keys():
		var cfg: Dictionary = SOUNDS[sound_id]
		var files: Array = cfg.get("files", [])
		if files.is_empty():
			errors.append("%s: empty files list" % str(sound_id))
			continue
		for rel_path in files:
			var full_path := BASE + str(rel_path)
			if not ResourceLoader.exists(full_path) and not FileAccess.file_exists(full_path):
				errors.append("%s: missing file %s" % [str(sound_id), full_path])
				continue
			var stream := _load_stream(str(rel_path))
			if stream == null:
				errors.append("%s: failed to load stream %s" % [str(sound_id), full_path])
	return errors
