extends Node2D

const WorldRenderer = preload("res://scripts/world_renderer.gd")
const UIRenderer = preload("res://scripts/ui_renderer.gd")
const WorldGen = preload("res://scripts/world_gen.gd")
const SaveManager = preload("res://scripts/save_manager.gd")
const IntroRenderer = preload("res://scripts/intro_renderer.gd")
const SoundManager = preload("res://scripts/sound_manager.gd")
const ChapterMapRenderer = preload("res://scripts/chapter_map_renderer.gd")

const KEYBOARD_DEVICE := -1
const WORLD_SIZE := Vector2(2500, 1600) # Kept for compatibility; movement is infinite.
const PARTY_START := Vector2(256, 1408)
const DUNGEON_GATE := Vector2(298.0 * 64.0, 22.0 * 64.0)
const BOSS_POINT := Vector2(315.0 * 64.0, 22.0 * 64.0)
const MAX_PLAYERS := 4
const PARTY_TETHER_RADIUS := 300.0

const CLASSES := [
	{"name": "Archer", "role": "DPS distance", "role_short": "Distance", "role_icon": "bow", "difficulty": 2, "difficulty_label": "Moyen", "hp": 105, "damage": 20, "speed": 232, "range": 320, "attack_speed": 0.40, "armor": 0.0, "magic_power": 1.0, "color": Color("#63bd73"), "skill": "Salve en cone", "special_name": "Perforante", "special_short": "Ligne perce", "special_cd": 2.0, "special_cost": 0.0, "ulti_name": "Salve en cone", "ulti_short": "Cone fleches", "ulti_cd": 0.0, "ulti_cost": 100.0, "pips_hp": 2, "pips_atk": 4, "pips_def": 1, "attack_desc": "Fleches rapides qui chargent l'Ulti.", "special_desc": "Fleche perforante (COMBO +30% sur cible provoquee/ralentie/etourdie).", "ulti_desc": "Rafale en cone qui ralentit (COMBO +30% sur cible controlee)."},
	{"name": "Mage", "role": "DPS magique", "role_short": "Magie", "role_icon": "star", "difficulty": 1, "difficulty_label": "Facile", "hp": 92, "damage": 23, "speed": 206, "range": 295, "attack_speed": 0.48, "armor": 0.0, "magic_power": 1.15, "color": Color("#6d8ee8"), "skill": "Nova arcanique", "special_name": "Boule de feu", "special_short": "Boule feu", "special_cd": 2.2, "special_cost": 0.0, "ulti_name": "Nova arcanique", "ulti_short": "Grande AOE", "ulti_cd": 0.0, "ulti_cost": 100.0, "pips_hp": 1, "pips_atk": 5, "pips_def": 1, "attack_desc": "Projectiles magiques qui chargent l'Ulti.", "special_desc": "Boule de feu explosive et brulante (COMBO +30% sur cible controlee).", "ulti_desc": "Grande AOE : degats, brulure, stun + bouclier arcanique (COMBO !)."},
	{"name": "Assassin", "role": "DPS melee / furtif", "role_short": "Furtif", "role_icon": "dagger", "difficulty": 3, "difficulty_label": "Difficile", "hp": 102, "damage": 21, "speed": 258, "range": 90, "attack_speed": 0.34, "armor": 0.06, "magic_power": 1.0, "color": Color("#bd69c9"), "skill": "Disparition", "special_name": "Entaille (Saigne)", "special_short": "Saignement", "special_cd": 1.8, "special_cost": 0.0, "ulti_name": "Disparition", "ulti_short": "Invisible", "ulti_cd": 0.0, "ulti_cost": 100.0, "pips_hp": 2, "pips_atk": 5, "pips_def": 1, "attack_desc": "Coups vifs au contact qui chargent l'Ulti.", "special_desc": "Saignement (max 10) et COMBO +30% sur cible provoquee/controlee.", "ulti_desc": "Invisible sans aggro ; prochaine attaque critique + soin !"},
	{"name": "Pretre", "role": "Healer / soutien", "role_short": "Soin", "role_icon": "heart", "difficulty": 1, "difficulty_label": "Facile", "hp": 120, "damage": 13, "speed": 198, "range": 165, "attack_speed": 0.50, "armor": 0.06, "magic_power": 1.1, "color": Color("#f0df9a"), "skill": "Sanctuaire", "special_name": "Lumiere", "special_short": "Soin + Onde", "special_cd": 2.2, "special_cost": 0.0, "ulti_name": "Sanctuaire", "ulti_short": "Soin + Miracle", "ulti_cd": 0.0, "ulti_cost": 100.0, "pips_hp": 3, "pips_atk": 2, "pips_def": 2, "attack_desc": "Toutes les 3 attaques, un rayon soigne l'allie le plus blesse !", "special_desc": "Soigne, purifie et cree une onde doree explosive autour de l'allie.", "ulti_desc": "Soin, bouclier, purge, stun et +50% reanimation des allies a terre !"},
	{"name": "Ingenieur", "role": "Support / tourelle", "role_short": "Gadgets", "role_icon": "gear", "difficulty": 3, "difficulty_label": "Difficile", "hp": 128, "damage": 16, "speed": 192, "range": 195, "attack_speed": 0.46, "armor": 0.08, "magic_power": 1.0, "color": Color("#d59a55"), "skill": "Mega-Tourelle", "special_name": "Mine explosive", "special_short": "Mine AOE", "special_cd": 2.0, "special_cost": 0.0, "ulti_name": "Mega-Tourelle", "ulti_short": "Tourelle + Zone", "ulti_cd": 0.0, "ulti_cost": 100.0, "pips_hp": 3, "pips_atk": 3, "pips_def": 2, "attack_desc": "Tirs precis a moyenne distance qui chargent l'Ulti.", "special_desc": "Pose une mine (max 3) qui explose, repousse et etourdit (ouvre COMBO !).", "ulti_desc": "Max 2 tourelles (la 3e fait exploser l'ancienne) + zone +40% charge Ulti & bouclier !"},
	{"name": "Druide", "role": "Support / controle", "role_short": "Nature", "role_icon": "leaf", "difficulty": 2, "difficulty_label": "Moyen", "hp": 120, "damage": 17, "speed": 210, "range": 185, "attack_speed": 0.45, "armor": 0.06, "magic_power": 1.05, "color": Color("#68bb85"), "skill": "Fureur sylvestre", "special_name": "Ronces", "special_short": "Zone + Soin", "special_cd": 2.4, "special_cost": 0.0, "ulti_name": "Fureur sylvestre", "ulti_short": "Boost + Stun", "ulti_cd": 0.0, "ulti_cost": 100.0, "pips_hp": 3, "pips_atk": 3, "pips_def": 2, "attack_desc": "Attaque naturelle a moyenne distance.", "special_desc": "Pose un jardin de ronces qui ralentit les ennemis et soigne les allies.", "ulti_desc": "Halo vert/or d'equipe (vitesse + degats) et stun AOE (ouvre COMBO !)."},
	{"name": "Guerrier", "role": "Tank / bastion", "role_short": "Tank", "role_icon": "shield", "difficulty": 2, "difficulty_label": "Moyen", "hp": 205, "damage": 19, "speed": 178, "range": 98, "attack_speed": 0.44, "armor": 0.30, "magic_power": 1.0, "color": Color("#cf765d"), "skill": "Cri du bastion", "special_name": "Bouclier", "special_short": "Garde + Prov", "special_cd": 2.0, "special_cost": 0.0, "ulti_name": "Cri du bastion", "ulti_short": "Bouclier", "ulti_cd": 0.0, "ulti_cost": 100.0, "pips_hp": 5, "pips_atk": 3, "pips_def": 5, "attack_desc": "Coups solides (forte menace et haute armure).", "special_desc": "Frappe, provoque (ouvre COMBO !) et reduit les degats subis.", "ulti_desc": "Provoque en zone, gros bouclier et etourdit autour de soi."},
	{"name": "Paladin", "role": "Tank / soins", "role_short": "Tank/Soin", "role_icon": "crown", "difficulty": 1, "difficulty_label": "Facile", "hp": 195, "damage": 18, "speed": 176, "range": 108, "attack_speed": 0.46, "armor": 0.26, "magic_power": 1.05, "color": Color("#e9d88d"), "skill": "Egide divine", "special_name": "Jugement", "special_short": "Coup + Soin", "special_cd": 2.2, "special_cost": 0.0, "ulti_name": "Egide divine", "ulti_short": "Aura groupe", "ulti_cd": 0.0, "ulti_cost": 100.0, "pips_hp": 4, "pips_atk": 3, "pips_def": 4, "attack_desc": "Frappes sacrees solides (forte menace).", "special_desc": "Frappe, provoque (ouvre COMBO !) et soigne l'allie le plus blesse.", "ulti_desc": "Provoque et offre soin + bouclier dans son aura (230px)."},
	{"name": "Barbare", "role": "Tank / totem", "role_short": "Totem", "role_icon": "flame", "difficulty": 3, "difficulty_label": "Difficile", "hp": 135, "damage": 23, "speed": 205, "range": 100, "attack_speed": 0.42, "armor": 0.12, "magic_power": 1.0, "color": Color("#c34e47"), "skill": "Rage Totemique", "special_name": "Totem de Guerre", "special_short": "Totem aggro", "special_cd": 3.0, "special_cost": 0.0, "ulti_name": "Rage Totemique", "ulti_short": "Super Totem", "ulti_cd": 0.0, "ulti_cost": 100.0, "pips_hp": 3, "pips_atk": 4, "pips_def": 3, "attack_desc": "Taper dans la zone du Totem lui rend des PV et charge l'Ulti !", "special_desc": "Pose un Totem (max 1) qui prend l'aggro ; les degats dans sa zone le soignent !", "ulti_desc": "Surcharge le Totem (100% PV + bouclier + provocation) et explose de rage !"},
]

const HERO_SELECT_GRID := [
	1, 0, 2, # DPS : Mage (Facile), Archer (Moyen), Assassin (Difficile)
	3, 5, 4, # Support : Pretre (Facile), Druide (Moyen), Ingenieur (Difficile)
	7, 6, 8, # Tank : Paladin (Facile), Guerrier (Moyen), Barbare (Difficile)
]

const CLASS_ACTIONS := [
	[{"name": "Attaque", "kind": "attack"}, {"name": "Vollee", "kind": "volley"}],
	[{"name": "Attaque", "kind": "attack"}, {"name": "Nova", "kind": "nova"}],
	[{"name": "Attaque", "kind": "attack"}, {"name": "Frappe fatale", "kind": "execute"}],
	[{"name": "Attaque", "kind": "attack"}, {"name": "Soin sacre", "kind": "heal"}],
	[{"name": "Attaque", "kind": "attack"}, {"name": "Tourelle piegee", "kind": "deploy"}],
	[{"name": "Attaque", "kind": "attack"}, {"name": "Racines et vigueur", "kind": "roots"}],
	[{"name": "Attaque", "kind": "attack"}, {"name": "Bloquer (maintenir)", "kind": "block"}, {"name": "Provocation", "kind": "taunt"}],
	[{"name": "Attaque", "kind": "attack"}, {"name": "Bloquer (maintenir)", "kind": "block"}, {"name": "Cri sacre", "kind": "consecrate"}],
	[{"name": "Attaque", "kind": "attack"}, {"name": "Rage", "kind": "rage"}, {"name": "Bloquer (maintenir)", "kind": "block"}],
]

var players: Array[Dictionary] = []
var enemies: Array[Dictionary] = []
var props: Array[Vector2] = []
var decorations: Array[Dictionary] = []
var turrets: Array[Dictionary] = []
var traps: Array[Dictionary] = []
var effects: Array[Dictionary] = []
var particles: Array[Dictionary] = []
var floating_texts: Array[Dictionary] = []
var menu_classes: Dictionary = {}
var joy_previous: Dictionary = {}
var joy_just: Dictionary = {}
var joy_stick_previous: Dictionary = {}
var joy_stick_just: Dictionary = {}
var joy_repeat_timers: Dictionary = {}
var joy_trigger_previous: Dictionary = {}
var joy_trigger_just: Dictionary = {}
var just_keys: Array[int] = []
var next_enemy_id := 1
var destructibles: Array[Dictionary] = []

const NAME_ALPHABET := "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"

var state := "title"
var save_manager = SaveManager.new()
var sfx: Node = null
var title_index := 0
var saved_games_cache: Array[Dictionary] = []
var load_index := 0
var load_delete_confirm := false
var save_name_chars: Array[int] = [0, 0, 0]
var save_name_cursor := 0
var active_save_name := "AAA"
var selected_player_count := 1
var hero_cursors: Array[int] = [0, 1, 2, 3]
var hero_locked: Array[bool] = [false, false, false, false]
var hero_slot_devices: Array[int] = [-1, -101, -102, -103]
var hero_feedback_timers: Array[float] = [0.0, 0.0, 0.0, 0.0]
var hero_info_held: Array[bool] = [false, false, false, false]
var test_info_held: Dictionary = {}
var ready_index := 0
var intro_slide := 0
var intro_slide_time := 0.0
var intro_chars := 0.0
const CHAPTERS := [
	{"id": 1, "short": "Foret", "name": "La Foret de Valombre", "subtitle": "Bois Maudit, Pont & Chateau", "boss": "Capitaine Noir & Seigneur d'Azur", "biome": "forest", "playable": true, "color": Color("#63d179"), "map_pos": Vector2(215.0, 425.0)},
	{"id": 2, "short": "Chateau", "name": "Le Chateau Assiege", "subtitle": "Couloirs, Sceaux, Pont, Chariot & Trone", "boss": "Maitre-Chien Varkor & Commandant d'Acier", "biome": "castle", "playable": true, "color": Color("#7ea8ff"), "map_pos": Vector2(368.0, 268.0)},
	{"id": 3, "short": "Donjon", "name": "Le Donjon des Ombres", "subtitle": "Cryptes, Geoles & Catacombes", "boss": "Seigneur Liche", "biome": "dungeon", "playable": false, "color": Color("#b57cff"), "map_pos": Vector2(492.0, 420.0)},
	{"id": 4, "short": "Jungle", "name": "La Jungle Oubliee", "subtitle": "Lianes, Ruines & Temple Ancien", "boss": "Hydre Venimeuse", "biome": "jungle", "playable": false, "color": Color("#38c97a"), "map_pos": Vector2(668.0, 305.0)},
	{"id": 5, "short": "Desert", "name": "Le Desert de Braise", "subtitle": "Dunes, Oasis & Citadelle d'Or", "boss": "Pharaon des Sables", "biome": "desert", "playable": false, "color": Color("#f0b84c"), "map_pos": Vector2(782.0, 448.0)},
	{"id": 6, "short": "Enfer / Lave", "name": "Les Terres de Lave", "subtitle": "Volcan, Magma & Trone Infernal", "boss": "Demon de Cendre", "biome": "lava", "playable": false, "color": Color("#ff5b42"), "map_pos": Vector2(962.0, 290.0)},
	{"id": 7, "short": "Plaines / Village", "name": "Les Plaines du Renouveau", "subtitle": "Grand Village & Citadelle de Lumiere", "boss": "Ombre de Valombre", "biome": "plains", "playable": false, "color": Color("#ffe06b"), "map_pos": Vector2(1095.0, 392.0)},
]

const CHAPTER_CLEAR_DURATION := 12.0

var current_chapter := 1
var completed_chapter := 0
var chapter_select_index := 0
var pending_chapter_select := false
var chapter_select_from_pause := false
var chapter_exit_portal: Dictionary = {}
var chapter_clear_active := false
var chapter_clear_timer := 0.0
var chapter_clear_fw_timer := 0.0
var map_party_t := 0.0
var map_party_facing := Vector2.RIGHT
var map_party_moving := false
var wipe_timer := 0.0
var active_checkpoint: Dictionary = {}
var reached_checkpoints: Dictionary = {}
var save_toast_timer := 0.0
var save_toast_text := ""
var pause_index := 0
var loaded_save_pending := false
var hitstop_timer := 0.0
var screen_flash_color := Color.WHITE
var screen_flash_alpha := 0.0
var damage_vignette_alpha := 0.0
var out_of_combat_timer := 0.0
var level_up_lock_timer := 0.0
var upgrade_modal_cooldown := 0.0
var story_lock_timer := 0.0
var hazard_zones: Array[Dictionary] = []
var panic_events: Array[Dictionary] = []
var player_projectiles: Array[Dictionary] = []
var enemy_projectiles: Array[Dictionary] = []
var poison_pools: Array[Dictionary] = []
const MAX_BATTLE_REMAINS := 160
var dying_enemies: Array[Dictionary] = []
var battle_remains: Array[Dictionary] = []
var druid_zones: Array[Dictionary] = []
var barbarian_totems: Array[Dictionary] = []
var next_totem_id := 1
var enemy_charges: Array[Dictionary] = []
var current_level: int = 0
var cave_transition_timer := 0.0
var npcs: Array[Dictionary] = []
var critters: Array[Dictionary] = []
var active_event: Dictionary = {}
var stream_event: Dictionary = {}
var event_timer := 18.0
var event_index := 0
var story_queue: Array[Dictionary] = []
var story_current: Dictionary = {}
var story_chars := 0.0
var story_hold := 0.0
var triggered_beats: Dictionary = {}
var world_seed: int = 78231
var world_gen = WorldGen.new()
var seed_editing := false
var seed_input := ""
var cleared_dungeons: Dictionary = {}
var active_dungeons: Dictionary = {}
var dungeon_drops: Dictionary = {}
var reliquaries_collected := 0

# In-game cinematic engine
var cinematic_active := false
var cinematic_steps: Array[Dictionary] = []
var cinematic_step_idx := 0
var cinematic_step_timer := 0.0
var cinematic_camera_target := Vector2.ZERO
var cinematic_use_camera := false
var cinematic_caption_speaker := ""
var cinematic_caption_text := ""
var cinematic_letterbox := 0.0
var cinematic_on_finish := ""
var cinematic_actors: Array[Dictionary] = []
var cinematic_lock_timer := 0.0

# Chapter 2 castle mechanics state
var castle_gates: Dictionary = {}
var castle_rockslides: Array[Dictionary] = []
var castle_plates: Array[Dictionary] = []
var castle_levers: Array[Dictionary] = []
var puzzle_state: Dictionary = {}
var floor_spikes: Array[Dictionary] = []
var moving_cart: Dictionary = {}
var escort_npc: Dictionary = {}
var ch2_varkor_spawned := false
var ch2_varkor_defeated := false
var ch2_borin_healed := false
var ch2_triggered_events: Dictionary = {}
var ch2_throne_braziers_lit := false

const ENEMY_TYPES := {
	"loup": {"name": "Demon rapide", "hp": 58.0, "damage": 13.0, "armor": 0.0, "speed": 130.0, "attack_speed": 0.85, "attack_range": 40.0, "aggro_range": 290.0, "ranged": false, "neutral": false, "size_mult": 0.92, "xp": 18, "level": 1},
	"orc": {"name": "Orc guerrier", "hp": 108.0, "damage": 18.0, "armor": 0.14, "speed": 90.0, "attack_speed": 1.15, "attack_range": 44.0, "aggro_range": 280.0, "ranged": false, "neutral": false, "size_mult": 1.0, "xp": 28, "level": 2},
	"blood_monster": {"name": "Monstre de sang", "hp": 225.0, "damage": 26.0, "armor": 0.16, "speed": 82.0, "attack_speed": 1.35, "attack_range": 50.0, "aggro_range": 295.0, "ranged": false, "neutral": false, "size_mult": 1.15, "xp": 68, "level": 5},
	"gobelin": {"name": "Gobelin", "hp": 64.0, "damage": 10.0, "armor": 0.05, "speed": 96.0, "attack_speed": 0.92, "attack_range": 38.0, "aggro_range": 270.0, "ranged": false, "neutral": false, "size_mult": 0.85, "xp": 16, "level": 1},
	"gobelin_horde": {"name": "Gobelin furtif", "hp": 32.0, "damage": 8.0, "armor": 0.0, "speed": 122.0, "attack_speed": 0.85, "attack_range": 36.0, "aggro_range": 295.0, "ranged": false, "neutral": false, "size_mult": 0.72, "xp": 11, "level": 1},
	"gobelin_bombe": {"name": "Gobelin Bomba", "hp": 44.0, "damage": 24.0, "armor": 0.0, "speed": 138.0, "attack_speed": 1.35, "attack_range": 78.0, "aggro_range": 325.0, "ranged": false, "neutral": false, "explosive": true, "size_mult": 0.88, "xp": 20, "level": 2},
	"squelette": {"name": "Squelette", "hp": 58.0, "damage": 13.0, "armor": 0.06, "speed": 102.0, "attack_speed": 0.92, "attack_range": 40.0, "aggro_range": 285.0, "ranged": false, "neutral": false, "size_mult": 0.92, "xp": 20, "level": 3},
	"archer_brigand": {"name": "Archer brigand", "hp": 74.0, "damage": 16.0, "armor": 0.06, "speed": 88.0, "attack_speed": 1.35, "attack_range": 295.0, "aggro_range": 325.0, "ranged": true, "neutral": false, "size_mult": 0.95, "xp": 26, "level": 3},
	"mage_sombre": {"name": "Mage sombre", "hp": 80.0, "damage": 20.0, "armor": 0.08, "speed": 80.0, "attack_speed": 1.65, "attack_range": 315.0, "aggro_range": 340.0, "ranged": true, "neutral": false, "size_mult": 1.0, "xp": 34, "level": 4},
	"chevalier": {"name": "Chevalier noir", "hp": 190.0, "damage": 23.0, "armor": 0.36, "speed": 74.0, "attack_speed": 1.45, "attack_range": 50.0, "aggro_range": 270.0, "ranged": false, "neutral": false, "size_mult": 1.25, "xp": 48, "level": 5},
	"ogre_elite": {"name": "Golem Ogre", "hp": 310.0, "damage": 30.0, "armor": 0.26, "speed": 60.0, "attack_speed": 1.75, "attack_range": 58.0, "aggro_range": 280.0, "ranged": false, "neutral": false, "size_mult": 1.38, "xp": 95, "level": 4},
	"slime_neutre": {"name": "Slime curieux", "hp": 56.0, "damage": 6.0, "armor": 0.0, "speed": 62.0, "attack_speed": 1.4, "attack_range": 34.0, "aggro_range": 0.0, "ranged": false, "neutral": true, "size_mult": 0.90, "xp": 20, "level": 1},
	"spider": {"name": "Araignee venimeuse", "hp": 48.0, "damage": 11.0, "armor": 0.0, "speed": 128.0, "attack_speed": 0.90, "attack_range": 38.0, "aggro_range": 295.0, "ranged": false, "neutral": false, "size_mult": 0.95, "xp": 18, "level": 2},
	"bat": {"name": "Chauve-souris", "hp": 38.0, "damage": 9.0, "armor": 0.0, "speed": 140.0, "attack_speed": 0.82, "attack_range": 36.0, "aggro_range": 295.0, "ranged": false, "neutral": false, "size_mult": 0.95, "xp": 16, "level": 2},
	"golem_neutre": {"name": "Golem ancien", "hp": 240.0, "damage": 26.0, "armor": 0.34, "speed": 60.0, "attack_speed": 1.65, "attack_range": 54.0, "aggro_range": 0.0, "ranged": false, "neutral": true, "size_mult": 1.42, "xp": 60, "level": 5},
	"chien_garde": {"name": "Chien de garde", "hp": 52.0, "damage": 13.0, "armor": 0.0, "speed": 152.0, "attack_speed": 0.78, "attack_range": 38.0, "aggro_range": 330.0, "ranged": false, "neutral": false, "size_mult": 1.0, "xp": 22, "level": 3},
	"diablotin": {"name": "Diablotin de braise", "hp": 46.0, "damage": 14.0, "armor": 0.0, "speed": 136.0, "attack_speed": 0.85, "attack_range": 38.0, "aggro_range": 310.0, "ranged": false, "neutral": false, "size_mult": 0.95, "xp": 20, "level": 3},
	"orc_masque": {"name": "Garde d'elite", "hp": 145.0, "damage": 21.0, "armor": 0.22, "speed": 94.0, "attack_speed": 1.10, "attack_range": 46.0, "aggro_range": 295.0, "ranged": false, "neutral": false, "size_mult": 1.05, "xp": 38, "level": 4},
	"demon_geolier": {"name": "Geolier demon", "hp": 290.0, "damage": 28.0, "armor": 0.24, "speed": 68.0, "attack_speed": 1.55, "attack_range": 56.0, "aggro_range": 290.0, "ranged": false, "neutral": false, "size_mult": 1.15, "xp": 85, "level": 5},
}
var camera_position := PARTY_START
var camera_shake := 0.0
var spawn_timer := 0.0
var game_time := 0.0
var menu_time := 0.0
var boss_spawned := false
var boss_defeated := false
var boss_drop_taken := false
var notification_text := ""
var notification_time := 0.0
var batocera_pad_guids: Array[String] = []
var batocera_pad_names: Array[String] = []


func _ready() -> void:
	randomize()
	sfx = SoundManager.new()
	sfx.name = "SoundManager"
	add_child(sfx)
	_load_batocera_controller_order()
	world_gen.configure(world_seed, PARTY_START)
	saved_games_cache = save_manager.list_saves()
	_update_music()
	set_process(true)


func _desired_music_track() -> String:
	if state in ["title", "load_game", "new_name", "player_count", "hero_select", "ready_confirm", "menu", "intro_story", "chapter_select"]:
		return "village"
	var ppos := _party_center() if not players.is_empty() else PARTY_START
	if world_gen.is_inside_town(ppos):
		return "village"
	if current_chapter == 1 and ppos.x < 1200.0:
		return "village"
	if current_chapter in [2, 3] or current_level == 1 or world_gen.get_biome(ppos) == "cave":
		return "dungeon"
	return "overworld"


func _update_music() -> void:
	if sfx == null:
		return
	var track := _desired_music_track()
	if track != sfx.target_music_id:
		sfx.play_music(track, 1.2)
	var jingle_playing: bool = sfx._jingle_player != null and sfx._jingle_player.playing
	var should_duck: bool = state in ["pause", "level_up", "chapter_clear"] or _is_blocking_dialogue_active() or jingle_playing
	sfx.set_music_ducked(should_duck)


func _play_sfx(sound_id: String, pitch_override: float = 0.0, vol_offset_db: float = 0.0) -> void:
	if sfx != null:
		sfx.play(sound_id, pitch_override, vol_offset_db)


func _play_jingle(sound_id: String, vol_offset_db: float = 0.0) -> void:
	if sfx != null:
		sfx.play_jingle(sound_id, vol_offset_db)


func _play_class_attack_sfx(class_id: int) -> void:
	match class_id:
		0: _play_sfx("attack_bow")
		1: _play_sfx("attack_magic")
		2: _play_sfx("attack_dagger")
		3: _play_sfx("attack_holy")
		4: _play_sfx("attack_engineer")
		5: _play_sfx("attack_nature")
		6: _play_sfx("attack_sword")
		7: _play_sfx("attack_paladin")
		8: _play_sfx("attack_axe")
		_: _play_sfx("attack_sword")


func _play_enemy_hit_sfx(enemy: Dictionary) -> void:
	var et := str(enemy.get("type_id", ""))
	if bool(enemy.get("boss", false)) or et in ["chevalier", "ogre_elite", "golem_neutre"]:
		_play_sfx("enemy_hit_armor")
	elif et == "squelette":
		_play_sfx("enemy_hit_bone")
	elif et in ["slime_neutre", "blood_monster", "spider"]:
		_play_sfx("enemy_hit_slime")
	else:
		_play_sfx("enemy_hit")


func _play_footstep_sfx(pos: Vector2) -> void:
	if world_gen.map_theme == "castle":
		_play_sfx("footstep_stone")
		return
	var biome := world_gen.get_biome(pos)
	if biome == "cave":
		_play_sfx("footstep_stone")
	elif biome == "desert" or biome == "ice" or world_gen.is_inside_town(pos):
		_play_sfx("footstep_gravel")
	else:
		_play_sfx("footstep_grass")


func _load_batocera_controller_order(config_override: String = "") -> void:
	batocera_pad_guids.clear()
	batocera_pad_names.clear()
	var raw := config_override if not config_override.is_empty() else OS.get_environment("SDL_GAMECONTROLLERCONFIG")
	if raw.is_empty():
		return
	for raw_line in raw.split("\n", false):
		var line := raw_line.strip_edges()
		if line.is_empty() or not line.contains(","):
			continue
		if config_override.is_empty():
			Input.add_joy_mapping(line, true)
		var parts := line.split(",")
		if parts.size() >= 2:
			batocera_pad_guids.append(parts[0].strip_edges().to_lower())
			batocera_pad_names.append(parts[1].strip_edges())


func _get_ordered_joypads(raw_pads_override: Array = [], guid_map_override: Dictionary = {}, name_map_override: Dictionary = {}) -> Array[int]:
	var src_pads: Array = raw_pads_override if not raw_pads_override.is_empty() else Input.get_connected_joypads()
	var remaining: Array[int] = []
	for p in src_pads:
		remaining.append(int(p))
	if batocera_pad_guids.is_empty():
		return remaining
	var ordered: Array[int] = []
	for i in range(batocera_pad_guids.size()):
		var target_guid := batocera_pad_guids[i]
		var target_name := batocera_pad_names[i]
		var matched_idx := -1
		for ri in range(remaining.size()):
			var dev := remaining[ri]
			var dev_guid := str(guid_map_override[dev] if guid_map_override.has(dev) else Input.get_joy_guid(dev)).to_lower()
			if not target_guid.is_empty() and dev_guid == target_guid:
				matched_idx = ri
				break
		if matched_idx == -1 and not target_name.is_empty():
			for ri in range(remaining.size()):
				var dev := remaining[ri]
				var dev_name := str(name_map_override[dev] if name_map_override.has(dev) else Input.get_joy_name(dev))
				if dev_name == target_name:
					matched_idx = ri
					break
		if matched_idx != -1:
			ordered.append(remaining[matched_idx])
			remaining.remove_at(matched_idx)
	for leftover in remaining:
		ordered.append(leftover)
	return ordered


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		just_keys.append(event.keycode)
		if event.physical_keycode != 0 and event.physical_keycode != event.keycode:
			just_keys.append(event.physical_keycode)


func _process(delta: float) -> void:
	_capture_joy_buttons(delta)
	match state:
		"title":
			menu_time += delta
			_update_title()
		"load_game":
			menu_time += delta
			_update_load_game()
		"new_name":
			menu_time += delta
			_update_new_name(delta)
		"player_count":
			menu_time += delta
			_update_player_count()
		"hero_select", "menu":
			menu_time += delta
			_update_hero_select(delta)
		"ready_confirm":
			menu_time += delta
			_update_ready_confirm()
		"intro_story":
			menu_time += delta
			_update_intro_story(delta)
		"level_up":
			menu_time += delta
			_update_level_up(delta)
		"chapter_clear":
			menu_time += delta
			_update_chapter_clear(delta)
		"chapter_select":
			menu_time += delta
			_update_chapter_select(delta)
		"pause":
			_update_pause()
		_:
			if hitstop_timer > 0.0:
				hitstop_timer = maxf(0.0, hitstop_timer - delta)
			else:
				_update_game(delta)
	if state != "pause" and state != "level_up":
		_update_effects(delta)
		_update_particles(delta)
		_update_floating_texts(delta)
	camera_shake = maxf(0.0, camera_shake - delta * 28.0)
	screen_flash_alpha = maxf(0.0, screen_flash_alpha - delta * 2.4)
	damage_vignette_alpha = maxf(0.0, damage_vignette_alpha - delta * 1.4)
	notification_time = maxf(0.0, notification_time - delta)
	save_toast_timer = maxf(0.0, save_toast_timer - delta)
	_update_music()
	_update_camera(delta)
	queue_redraw()
	just_keys.clear()


func _capture_joy_buttons(delta: float = 0.016) -> void:
	joy_just.clear()
	joy_stick_just.clear()
	joy_trigger_just.clear()
	var tracked_buttons := [
		JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_X, JOY_BUTTON_Y,
		JOY_BUTTON_START, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT,
		JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN,
		JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER,
	]
	for device in Input.get_connected_joypads():
		for button in tracked_buttons:
			var key := "%d:%d" % [device, button]
			var down := Input.is_joy_button_pressed(device, button)
			if down and not joy_previous.get(key, false):
				joy_just[key] = true
			joy_previous[key] = down
		# Track L2 / R2 analog triggers as edge-triggered buttons
		for pair in [["L2", JOY_AXIS_TRIGGER_LEFT], ["R2", JOY_AXIS_TRIGGER_RIGHT]]:
			var tkey := "%d:%s" % [device, pair[0]]
			var tdown := Input.get_joy_axis(device, int(pair[1])) > 0.5
			if tdown and not joy_trigger_previous.get(tkey, false):
				joy_trigger_just[tkey] = true
			joy_trigger_previous[tkey] = tdown
		# Capture left stick edge + smooth vertical hold-repeat once per frame
		var axis := Vector2(
			Input.get_joy_axis(device, JOY_AXIS_LEFT_X),
			Input.get_joy_axis(device, JOY_AXIS_LEFT_Y)
		)
		var cur := Vector2i.ZERO
		var threshold := 0.55
		if absf(axis.x) >= threshold or absf(axis.y) >= threshold:
			if absf(axis.x) >= absf(axis.y):
				cur.x = 1 if axis.x > 0.0 else -1
			else:
				cur.y = 1 if axis.y > 0.0 else -1
		var prev: Vector2i = joy_stick_previous.get(device, Vector2i.ZERO)
		joy_stick_previous[device] = cur
		if cur != Vector2i.ZERO and cur != prev:
			joy_stick_just[device] = cur
			joy_repeat_timers[device] = 0.35
		elif cur != Vector2i.ZERO and cur == prev and state == "new_name":
			var rep := float(joy_repeat_timers.get(device, 0.35)) - delta
			if rep <= 0.0:
				joy_stick_just[device] = cur
				joy_repeat_timers[device] = 0.14
			else:
				joy_repeat_timers[device] = rep
		else:
			joy_repeat_timers[device] = 0.35


func _joy_just_pressed(device: int, button: int) -> bool:
	return joy_just.get("%d:%d" % [device, button], false)


func _move_menu_class(device: int, delta_index: int) -> void:
	var next_class := posmod(int(menu_classes.get(device, 0)) + delta_index, CLASSES.size())
	menu_classes[device] = next_class
	_update_player_class(device, next_class)


func _joy_stick_dir_just_pressed(device: int) -> Vector2i:
	return joy_stick_just.get(device, Vector2i.ZERO)


func _all_menu_devices() -> Array[int]:
	var devs: Array[int] = [KEYBOARD_DEVICE]
	var seen: Dictionary = {KEYBOARD_DEVICE: true}
	for d in _get_ordered_joypads():
		var id := int(d)
		if not seen.has(id):
			seen[id] = true
			devs.append(id)
	for p in players:
		var pd := int(p["device"])
		if pd >= 0 and not seen.has(pd):
			seen[pd] = true
			devs.append(pd)
	return devs


func _menu_dir_just(device: int) -> Vector2i:
	if device == KEYBOARD_DEVICE:
		var d := Vector2i.ZERO
		if _key_just_pressed(KEY_LEFT) or _key_just_pressed(KEY_A):
			d.x = -1
		elif _key_just_pressed(KEY_RIGHT) or _key_just_pressed(KEY_D):
			d.x = 1
		if _key_just_pressed(KEY_UP) or _key_just_pressed(KEY_W):
			d.y = -1
		elif _key_just_pressed(KEY_DOWN) or _key_just_pressed(KEY_S):
			d.y = 1
		return d
	var sd := _joy_stick_dir_just_pressed(device)
	if sd != Vector2i.ZERO:
		return sd
	if _joy_just_pressed(device, JOY_BUTTON_DPAD_LEFT):
		return Vector2i(-1, 0)
	if _joy_just_pressed(device, JOY_BUTTON_DPAD_RIGHT):
		return Vector2i(1, 0)
	if _joy_just_pressed(device, JOY_BUTTON_DPAD_UP):
		return Vector2i(0, -1)
	if _joy_just_pressed(device, JOY_BUTTON_DPAD_DOWN):
		return Vector2i(0, 1)
	return Vector2i.ZERO


func _menu_confirm_just(device: int) -> bool:
	if device == KEYBOARD_DEVICE:
		return _key_just_pressed(KEY_SPACE) or _key_just_pressed(KEY_ENTER) or _key_just_pressed(KEY_KP_ENTER)
	return _joy_just_pressed(device, JOY_BUTTON_A)


func _menu_back_just(device: int) -> bool:
	if device == KEYBOARD_DEVICE:
		return _key_just_pressed(KEY_ESCAPE) or _key_just_pressed(KEY_BACKSPACE)
	return _joy_just_pressed(device, JOY_BUTTON_B)


func _menu_alt_just(device: int) -> bool:
	if device == KEYBOARD_DEVICE:
		return _key_just_pressed(KEY_DELETE) or _key_just_pressed(KEY_TAB)
	return _joy_just_pressed(device, JOY_BUTTON_Y)


func _menu_info_held(device: int) -> bool:
	if bool(test_info_held.get(device, false)):
		return true
	if device == KEYBOARD_DEVICE:
		return Input.is_key_pressed(KEY_I) or Input.is_key_pressed(KEY_SHIFT) or Input.is_key_pressed(KEY_TAB)
	return Input.is_joy_button_pressed(device, JOY_BUTTON_Y) or Input.is_joy_button_pressed(device, JOY_BUTTON_X)


func _sync_save_name() -> void:
	var out := ""
	for i in range(3):
		var idx := posmod(int(save_name_chars[i]), NAME_ALPHABET.length())
		out += NAME_ALPHABET[idx]
	active_save_name = out


func _sync_hero_slot_devices() -> void:
	var pads := _get_ordered_joypads()
	var assigned: Array[int] = []
	for p in pads:
		if assigned.size() >= selected_player_count:
			break
		assigned.append(int(p))
	var used_kb := false
	var v_id := -101
	while assigned.size() < MAX_PLAYERS:
		if not used_kb and assigned.size() < selected_player_count:
			assigned.append(KEYBOARD_DEVICE)
			used_kb = true
		else:
			assigned.append(v_id)
			v_id -= 1
	hero_slot_devices = assigned


func _is_class_locked_by_other(class_id: int, slot: int) -> bool:
	for s in range(selected_player_count):
		if s != slot and hero_locked[s] and hero_cursors[s] == class_id:
			return true
	return false


func _first_unlocked_class(start_from: int = 0) -> int:
	var start_idx := HERO_SELECT_GRID.find(start_from)
	if start_idx == -1:
		start_idx = 0
	for off in range(HERO_SELECT_GRID.size()):
		var cid: int = HERO_SELECT_GRID[posmod(start_idx + off, HERO_SELECT_GRID.size())]
		if not _is_class_locked_by_other(cid, -1):
			return cid
	return HERO_SELECT_GRID[0]


func _all_hero_slots_locked() -> bool:
	for s in range(selected_player_count):
		if not hero_locked[s]:
			return false
	return selected_player_count > 0


func _enter_hero_select(reset_locks: bool = true) -> void:
	_sync_hero_slot_devices()
	hero_info_held = [false, false, false, false]
	if reset_locks:
		hero_locked = [false, false, false, false]
		hero_cursors = [HERO_SELECT_GRID[0], HERO_SELECT_GRID[1], HERO_SELECT_GRID[2], HERO_SELECT_GRID[3]]
		hero_feedback_timers = [0.0, 0.0, 0.0, 0.0]
	state = "hero_select"


func _return_to_title() -> void:
	saved_games_cache = save_manager.list_saves()
	title_index = 0
	load_delete_confirm = false
	pause_index = 0
	players.clear()
	enemies.clear()
	turrets.clear()
	traps.clear()
	effects.clear()
	particles.clear()
	floating_texts.clear()
	story_queue.clear()
	story_current = {}
	hazard_zones.clear()
	panic_events.clear()
	player_projectiles.clear()
	enemy_projectiles.clear()
	poison_pools.clear()
	dying_enemies.clear()
	battle_remains.clear()
	druid_zones.clear()
	barbarian_totems.clear()
	enemy_charges.clear()
	wipe_timer = 0.0
	active_checkpoint = {}
	reached_checkpoints.clear()
	pending_chapter_select = false
	chapter_select_from_pause = false
	chapter_exit_portal = {}
	chapter_clear_active = false
	chapter_clear_timer = 0.0
	chapter_clear_fw_timer = 0.0
	map_party_moving = false
	hitstop_timer = 0.0
	screen_flash_alpha = 0.0
	damage_vignette_alpha = 0.0
	out_of_combat_timer = 0.0
	level_up_lock_timer = 0.0
	upgrade_modal_cooldown = 0.0
	story_lock_timer = 0.0
	_reset_chapter2_state()
	state = "title"


func _update_title() -> void:
	for dev in _all_menu_devices():
		var d := _menu_dir_just(dev)
		if d.y != 0 or d.x != 0:
			title_index = posmod(title_index + (1 if (d.y > 0 or d.x > 0) else -1), 2)
			_play_sfx("ui_move")
		if _menu_confirm_just(dev) or (dev != KEYBOARD_DEVICE and _joy_just_pressed(dev, JOY_BUTTON_START)):
			_play_sfx("ui_confirm")
			if title_index == 0:
				save_name_chars = [0, 0, 0]
				save_name_cursor = 0
				_sync_save_name()
				state = "new_name"
				return
			else:
				saved_games_cache = save_manager.list_saves()
				load_index = clampi(load_index, 0, maxi(0, saved_games_cache.size() - 1))
				load_delete_confirm = false
				state = "load_game"
				return


func _update_load_game() -> void:
	if saved_games_cache.is_empty():
		for dev in _all_menu_devices():
			if _menu_back_just(dev) or _menu_confirm_just(dev):
				_play_sfx("ui_back")
				state = "title"
				return
		return

	if load_delete_confirm:
		for dev in _all_menu_devices():
			if _menu_back_just(dev):
				_play_sfx("ui_back")
				load_delete_confirm = false
				return
			if _menu_confirm_just(dev):
				_play_sfx("ui_delete")
				var entry: Dictionary = saved_games_cache[load_index]
				save_manager.delete_save(str(entry["save_name"]))
				saved_games_cache = save_manager.list_saves()
				load_index = clampi(load_index, 0, maxi(0, saved_games_cache.size() - 1))
				load_delete_confirm = false
				return
		return

	for dev in _all_menu_devices():
		var d := _menu_dir_just(dev)
		if d.y != 0:
			load_index = posmod(load_index + d.y, saved_games_cache.size())
			_play_sfx("ui_move")
		if _menu_back_just(dev):
			_play_sfx("ui_back")
			state = "title"
			return
		if _menu_alt_just(dev):
			_play_sfx("ui_confirm")
			load_delete_confirm = true
			return
		if _menu_confirm_just(dev) or (dev != KEYBOARD_DEVICE and _joy_just_pressed(dev, JOY_BUTTON_START)):
			_play_sfx("ui_confirm")
			_start_from_save(saved_games_cache[load_index])
			return


func _update_new_name(_delta: float) -> void:
	# Allow direct keyboard typing of A-Z / 0-9
	var typed := false
	for k in just_keys:
		var ch := ""
		if k >= KEY_A and k <= KEY_Z:
			ch = char(65 + (k - KEY_A))
		elif k >= KEY_0 and k <= KEY_9:
			ch = char(48 + (k - KEY_0))
		elif k >= KEY_KP_0 and k <= KEY_KP_9:
			ch = char(48 + (k - KEY_KP_0))
		if not ch.is_empty():
			var idx := NAME_ALPHABET.find(ch)
			if idx != -1:
				save_name_chars[save_name_cursor] = idx
				_sync_save_name()
				_play_sfx("ui_move")
				if save_name_cursor < 2:
					save_name_cursor += 1
				typed = true
				break
	if typed:
		return

	for dev in _all_menu_devices():
		var d := _menu_dir_just(dev)
		if d.y != 0:
			# Up goes to next letter (A->B->C or Z->A), Down goes previous
			save_name_chars[save_name_cursor] = posmod(save_name_chars[save_name_cursor] - d.y, NAME_ALPHABET.length())
			_sync_save_name()
			_play_sfx("ui_move")
		if d.x != 0:
			save_name_cursor = posmod(save_name_cursor + d.x, 3)
			_play_sfx("ui_move")
		if _menu_back_just(dev):
			_play_sfx("ui_back")
			if save_name_cursor > 0:
				save_name_cursor -= 1
			else:
				state = "title"
			return
		if _menu_confirm_just(dev):
			_play_sfx("ui_confirm")
			if save_name_cursor < 2:
				save_name_cursor += 1
			else:
				_sync_save_name()
				selected_player_count = clampi(selected_player_count, 1, MAX_PLAYERS)
				state = "player_count"
			return
		if dev != KEYBOARD_DEVICE and _joy_just_pressed(dev, JOY_BUTTON_START):
			_play_sfx("ui_confirm")
			_sync_save_name()
			selected_player_count = clampi(selected_player_count, 1, MAX_PLAYERS)
			state = "player_count"
			return


func _update_player_count() -> void:
	for dev in _all_menu_devices():
		var d := _menu_dir_just(dev)
		if d.x != 0:
			selected_player_count = 1 + posmod(selected_player_count - 1 + d.x, MAX_PLAYERS)
			_play_sfx("ui_move")
		elif d.y != 0:
			selected_player_count = 1 + posmod(selected_player_count - 1 + d.y * 2, MAX_PLAYERS)
			_play_sfx("ui_move")
		if _menu_back_just(dev):
			_play_sfx("ui_back")
			save_name_cursor = 2
			state = "new_name"
			return
		if _menu_confirm_just(dev) or (dev != KEYBOARD_DEVICE and _joy_just_pressed(dev, JOY_BUTTON_START)):
			_play_sfx("ui_confirm")
			_enter_hero_select(true)
			return


func _find_slot_for_device(device: int) -> int:
	# 1. Exact hardware/keyboard slot match if still unlocked
	var own_slot := -1
	for s in range(selected_player_count):
		if hero_slot_devices[s] == device:
			own_slot = s
			if not hero_locked[s]:
				return s
	# 2. If testing multiple players with fewer physical devices, control the first unlocked virtual slot
	var primary := KEYBOARD_DEVICE
	var ordered_pads := _get_ordered_joypads()
	if not ordered_pads.is_empty() and device != KEYBOARD_DEVICE:
		primary = ordered_pads[0]
	if device == KEYBOARD_DEVICE or device == primary:
		for s in range(selected_player_count):
			if hero_slot_devices[s] <= -100 and not hero_locked[s]:
				return s
	# 3. Fallback to own locked slot (allows pressing Back to unlock)
	return own_slot


func _update_hero_select(delta: float) -> void:
	for s in range(MAX_PLAYERS):
		hero_feedback_timers[s] = maxf(0.0, hero_feedback_timers[s] - delta)
	hero_info_held = [false, false, false, false]
	_sync_hero_slot_devices()

	for dev in _all_menu_devices():
		var slot := _find_slot_for_device(dev)
		if slot == -1:
			continue

		if _menu_info_held(dev):
			hero_info_held[slot] = true

		if _menu_back_just(dev):
			_play_sfx("ui_back")
			if hero_locked[slot]:
				hero_locked[slot] = false
				return
			# Check if another virtual slot is locked (single-device multi-player back)
			var any_locked := false
			for s in range(selected_player_count - 1, -1, -1):
				if hero_locked[s]:
					any_locked = true
					if hero_slot_devices[s] <= -100 or dev == KEYBOARD_DEVICE and hero_slot_devices[s] == KEYBOARD_DEVICE:
						hero_locked[s] = false
						return
			if not any_locked:
				hero_info_held = [false, false, false, false]
				state = "player_count"
				return

		if hero_locked[slot]:
			continue

		var d := _menu_dir_just(dev)
		var gidx := HERO_SELECT_GRID.find(hero_cursors[slot])
		if gidx == -1:
			gidx = 0
		if d.x != 0:
			var row := gidx / 3
			var col := posmod((gidx % 3) + d.x, 3)
			hero_cursors[slot] = HERO_SELECT_GRID[row * 3 + col]
			_play_sfx("ui_move")
		elif d.y != 0:
			var col := gidx % 3
			var row := posmod((gidx / 3) + d.y, 3)
			hero_cursors[slot] = HERO_SELECT_GRID[row * 3 + col]
			_play_sfx("ui_move")

		if _menu_confirm_just(dev):
			var chosen := hero_cursors[slot]
			if _is_class_locked_by_other(chosen, slot):
				hero_feedback_timers[slot] = 0.35
				_play_sfx("ui_error")
			else:
				hero_locked[slot] = true
				_play_sfx("hero_lock")
				# Nudge any other unlocked cursor off the freshly grayed card
				for other in range(selected_player_count):
					if other != slot and not hero_locked[other] and hero_cursors[other] == chosen:
						hero_cursors[other] = _first_unlocked_class(chosen + 1)
				if _all_hero_slots_locked():
					hero_info_held = [false, false, false, false]
					ready_index = 0
					state = "ready_confirm"
					return


func _update_ready_confirm() -> void:
	for dev in _all_menu_devices():
		var d := _menu_dir_just(dev)
		if d.x != 0 or d.y != 0:
			ready_index = posmod(ready_index + 1, 2)
			_play_sfx("ui_move")
		if _menu_back_just(dev):
			_play_sfx("ui_back")
			# If a virtual slot is locked (single-device multi-player), unlock the last locked one first
			var pads := _get_ordered_joypads()
			var can_unlock_virtual := (dev == KEYBOARD_DEVICE) or (not pads.is_empty() and dev == pads[0])
			if can_unlock_virtual:
				for s in range(selected_player_count - 1, -1, -1):
					if hero_locked[s] and hero_slot_devices[s] <= -100:
						hero_locked[s] = false
						state = "hero_select"
						return
			var slot := _find_slot_for_device(dev)
			if slot != -1 and hero_locked[slot]:
				hero_locked[slot] = false
			else:
				for s in range(selected_player_count - 1, -1, -1):
					if hero_locked[s]:
						hero_locked[s] = false
						break
			state = "hero_select"
			return
		if _menu_confirm_just(dev) or (dev != KEYBOARD_DEVICE and _joy_just_pressed(dev, JOY_BUTTON_START)):
			if ready_index == 1 and not (dev != KEYBOARD_DEVICE and _joy_just_pressed(dev, JOY_BUTTON_START)):
				_play_sfx("ui_back")
				for s in range(selected_player_count - 1, -1, -1):
					if hero_locked[s]:
						hero_locked[s] = false
						break
				state = "hero_select"
				return
			# Build party from locked selections and launch the cute intro!
			_play_sfx("ui_confirm")
			_play_sfx("intro_page")
			players.clear()
			for s in range(selected_player_count):
				_join_player(hero_slot_devices[s], hero_cursors[s])
			current_chapter = 1
			completed_chapter = 0
			reliquaries_collected = 0
			intro_slide = 0
			intro_slide_time = 0.0
			intro_chars = 0.0
			state = "intro_story"
			return


func _update_intro_story(delta: float) -> void:
	intro_slide_time += delta
	var full_len := float(IntroRenderer.get_slide_text(intro_slide, active_save_name).length())
	intro_chars = minf(full_len, intro_chars + delta * 52.0)

	for dev in _all_menu_devices():
		if _menu_alt_just(dev) or (dev != KEYBOARD_DEVICE and _joy_just_pressed(dev, JOY_BUTTON_START)):
			_play_sfx("ui_confirm")
			_start_game(false)
			return
		if _menu_back_just(dev):
			_play_sfx("ui_back")
			if intro_slide > 0:
				intro_slide -= 1
				intro_slide_time = 0.0
				intro_chars = 0.0
			else:
				state = "ready_confirm"
			return
		if _menu_confirm_just(dev):
			if intro_chars < full_len:
				intro_chars = full_len
			elif intro_slide < IntroRenderer.INTRO_SLIDES.size() - 1:
				intro_slide += 1
				intro_slide_time = 0.0
				intro_chars = 0.0
				_play_sfx("intro_page")
				if intro_slide == 1:
					_play_sfx("intro_raid")
			else:
				_play_sfx("ui_confirm")
				_start_game(false)
			return


func _update_pause() -> void:
	var has_upg := _any_player_has_upgrades()
	var opt_count := 4 if has_upg else 3
	for dev in _all_menu_devices():
		var d := _menu_dir_just(dev)
		if d.y != 0 or d.x != 0:
			pause_index = posmod(pause_index + (1 if (d.y > 0 or d.x > 0) else -1), opt_count)
			_play_sfx("ui_move")
		if _menu_back_just(dev) or (dev != KEYBOARD_DEVICE and _joy_just_pressed(dev, JOY_BUTTON_START)):
			_play_sfx("pause_close")
			state = "game"
			return
		if _menu_confirm_just(dev):
			var idx := pause_index
			if has_upg:
				if idx == 0:
					_play_sfx("ui_confirm")
					_open_level_up_modal()
					return
				idx -= 1
			if idx == 0:
				_play_sfx("pause_close")
				state = "game"
			elif idx == 1:
				_play_sfx("ui_confirm")
				chapter_select_from_pause = true
				chapter_select_index = clampi(current_chapter - 1, 0, CHAPTERS.size() - 1)
				map_party_t = float(chapter_select_index)
				map_party_moving = false
				state = "chapter_select"
			else:
				_play_sfx("ui_back")
				_return_to_title()
			return


func _update_chapter_select(delta: float = 0.016) -> void:
	var target_t := float(chapter_select_index)
	var diff := target_t - map_party_t
	map_party_moving = absf(diff) > 0.02
	if map_party_moving:
		var tang: Vector2 = ChapterMapRenderer.sample_path_tangent(CHAPTERS, map_party_t)
		map_party_facing = tang if diff > 0.0 else -tang
		map_party_t = move_toward(map_party_t, target_t, delta * 2.4)
	else:
		map_party_t = target_t
	for dev in _all_menu_devices():
		var d := _menu_dir_just(dev)
		if d.x != 0 or d.y != 0:
			var step := 1 if (d.x > 0 or d.y > 0) else -1
			var next_idx := clampi(chapter_select_index + step, 0, CHAPTERS.size() - 1)
			if next_idx != chapter_select_index:
				chapter_select_index = next_idx
				_play_sfx("ui_move")
		if _menu_back_just(dev):
			_play_sfx("ui_back")
			if chapter_select_from_pause:
				chapter_select_from_pause = false
				state = "game"
			else:
				_return_to_title()
			return
		if _menu_confirm_just(dev) or (dev != KEYBOARD_DEVICE and _joy_just_pressed(dev, JOY_BUTTON_START)):
			var ch: Dictionary = CHAPTERS[chapter_select_index]
			var cid := int(ch["id"])
			var unlocked := cid <= completed_chapter + 1
			if not unlocked:
				_play_sfx("ui_error")
				_show_message("Terminez le chapitre precedent !")
				return
			if not bool(ch.get("playable", false)):
				_play_sfx("ui_error")
				_show_message("Chapitre %d bientot disponible ! Rejouez le Chapitre 1 !" % cid)
				return
			_play_sfx("ui_confirm")
			_launch_chapter(cid)
			return


func _open_chapter_exit_portal(pos: Vector2, chapter_id: int, silent: bool = false) -> void:
	var ppos := world_gen.resolve_building_collision(pos, 24.0)
	chapter_exit_portal = {
		"pos": ppos,
		"chapter": chapter_id,
		"open_time": 0.55 if silent else 0.0,
	}
	if not silent:
		_add_visual_effect("ring", ppos, ppos, Color("#6be0ff"), 0.85, 190.0)
		_add_visual_effect("level_up", ppos, ppos, Color("#ffe06b"), 1.2, 165.0)
		_spawn_particles(ppos, Color("#7ae8ff"), 28, 190.0, 1.0, 4.5, -45.0)
		_spawn_floating_text(ppos + Vector2(0, -48), "PORTAIL OUVERT !", Color("#ffe885"), 20)
		camera_shake = maxf(camera_shake, 7.0)
		_show_message("Portail de sortie ouvert ! Entrez dedans pour finir le chapitre !")


func _trigger_chapter_clear_sequence(chapter_id: int) -> void:
	if state == "chapter_clear":
		return
	complete_chapter(chapter_id)
	current_chapter = chapter_id
	state = "chapter_clear"
	chapter_clear_active = true
	chapter_clear_timer = 0.0
	chapter_clear_fw_timer = 0.0
	pending_chapter_select = true
	chapter_exit_portal = {}
	_play_jingle("level_up")
	screen_flash_color = Color("#ffe885")
	screen_flash_alpha = 0.55
	camera_shake = maxf(camera_shake, 6.0)
	_vibrate_all(0.7, 0.85, 0.35)
	for p in players:
		var pp: Vector2 = p["pos"]
		_add_visual_effect("level_up", pp, pp, Color("#ffe06b"), 1.8, 150.0)
		_spawn_particles(pp, Color("#ffe06b"), 22, 175.0, 1.1, 4.2, -55.0)


func _update_chapter_clear(delta: float) -> void:
	chapter_clear_timer += delta
	chapter_clear_fw_timer -= delta
	if chapter_clear_fw_timer <= 0.0:
		chapter_clear_fw_timer = 0.38
		var pc := _party_center() + Vector2(randf_range(-190.0, 190.0), randf_range(-120.0, 40.0))
		var fw_cols := [Color("#ffe06b"), Color("#6be0ff"), Color("#7dff8c"), Color("#ff8fd4")]
		var col: Color = fw_cols[randi() % fw_cols.size()]
		_add_visual_effect("ring", pc, pc, col, 0.65, 110.0)
		_spawn_particles(pc, col, 16, 150.0, 0.85, 3.8, -30.0)
	for p in players:
		p["walk_phase"] = float(p.get("walk_phase", 0.0)) + delta * 10.0
	var skip := false
	if chapter_clear_timer >= 1.1:
		for dev in _all_menu_devices():
			if _menu_confirm_just(dev) or _menu_back_just(dev):
				skip = true
				break
	if skip or chapter_clear_timer >= CHAPTER_CLEAR_DURATION:
		var from_ch := maxi(1, current_chapter)
		chapter_clear_active = false
		pending_chapter_select = false
		chapter_select_from_pause = false
		map_party_t = float(clampi(from_ch - 1, 0, CHAPTERS.size() - 1))
		chapter_select_index = mini(completed_chapter, CHAPTERS.size() - 1)
		map_party_moving = absf(float(chapter_select_index) - map_party_t) > 0.02
		state = "chapter_select"


func _launch_chapter(chapter_id: int) -> void:
	current_chapter = chapter_id
	chapter_select_from_pause = false
	pending_chapter_select = false
	_restart_chapter(true)


func _check_checkpoints() -> void:
	if _all_players_dead() or wipe_timer > 0.0:
		return
	for cp in world_gen.checkpoints:
		var cp_id := str(cp.get("id", ""))
		if cp_id.is_empty() or reached_checkpoints.has(cp_id):
			continue
		var cp_pos: Vector2 = cp["pos"]
		var rad := float(cp.get("radius", 190.0))
		if _party_near(cp_pos, rad):
			reached_checkpoints[cp_id] = true
			active_checkpoint = cp
			_play_sfx("heal")
			_add_visual_effect("ring", cp_pos, cp_pos, Color("#7ef0ff"), 0.8, 175.0)
			_spawn_particles(cp_pos, Color("#ffe885"), 20, 120.0, 0.75, 4.0, -45.0)
			_spawn_floating_text(cp_pos + Vector2(0, -48), "CHECKPOINT !", Color("#ffe885"), 19)
			_show_message("Checkpoint : %s" % str(cp.get("name", "")))


func _respawn_at_checkpoint() -> void:
	if active_checkpoint.is_empty():
		_restart_chapter(false)
		return
	var cp_pos: Vector2 = active_checkpoint["pos"]
	var cp_name := str(active_checkpoint.get("name", "Checkpoint"))
	wipe_timer = 0.0
	active_event = {}
	stream_event = {}
	active_dungeons.clear()
	dungeon_drops.clear()
	hazard_zones.clear()
	poison_pools.clear()
	dying_enemies.clear()
	druid_zones.clear()
	barbarian_totems.clear()
	enemy_charges.clear()
	enemy_projectiles.clear()
	player_projectiles.clear()
	panic_events.clear()
	turrets.clear()
	traps.clear()
	effects.clear()
	particles.clear()
	floating_texts.clear()
	story_queue.clear()
	story_current = {}
	hitstop_timer = 0.0
	screen_flash_alpha = 0.0
	damage_vignette_alpha = 0.0
	out_of_combat_timer = 0.0

	# Reset unfinished bosses / encounters so players can cleanly re-engage
	if boss_spawned and not boss_defeated:
		boss_spawned = false
		boss_defeated = false
		boss_drop_taken = false
	if current_chapter == 1:
		if not cleared_dungeons.has("chapter1_castle"):
			triggered_beats.erase("castle")
		for beat in world_gen.get_chapter1_story_beats():
			var bid := str(beat["id"])
			if bid in ["stream_event", "panic_horde_1", "mid_ogre", "panic_horde_2", "double_miniboss"] and float(beat.get("x", 0.0)) > cp_pos.x:
				triggered_beats.erase(bid)
	elif current_chapter == 2:
		if ch2_varkor_spawned and not ch2_varkor_defeated:
			ch2_varkor_spawned = false
		if not cleared_dungeons.has("chapter2_throne"):
			ch2_triggered_events.erase("throne_intro")
			if castle_gates.has("throne_entry_gate"):
				castle_gates["throne_entry_gate"]["open"] = true
			_sync_castle_dynamic_blocks()
		if not moving_cart.is_empty() and str(moving_cart.get("state", "")) in ["moving", "ambush"]:
			var start_x := float(moving_cart.get("start_x", 85.5 * 64.0))
			moving_cart["pos"] = Vector2(start_x, 33.0 * 64.0)
			moving_cart["state"] = "waiting"
			moving_cart["wait_timer"] = 0.0
			moving_cart["wave1_spawned"] = false
			moving_cart["ambush_done"] = false
			moving_cart["ambush_timer"] = 0.0
			moving_cart["boarded_enemy_ids"] = []
			world_gen.dynamic_walk_rect = Rect2(Vector2(moving_cart["pos"]) - Vector2(moving_cart["size"]) * 0.5, Vector2(moving_cart["size"]))

	# Clear bosses / event / nearby enemies and reset remaining camp monsters to full HP
	for ei in range(enemies.size() - 1, -1, -1):
		var en: Dictionary = enemies[ei]
		var epos: Vector2 = en.get("pos", Vector2.ZERO)
		var is_temp := (
			bool(en.get("boss", false))
			or bool(en.get("miniboss", false))
			or bool(en.get("event_tag", false))
			or bool(en.get("boarded", false))
			or not en.has("home_pos")
		)
		if is_temp or epos.distance_to(cp_pos) <= 420.0:
			enemies.remove_at(ei)
			continue
		en["pos"] = en["home_pos"]
		en["hp"] = float(en.get("max_hp", en["hp"]))
		en["display_hp"] = float(en["hp"])
		en["aggro_active"] = false
		en["aggro"] = {}
		en["taunt_time"] = 0.0
		en["stun_time"] = 0.0
		en["slow_time"] = 0.0
		en["bleed_time"] = 0.0
		en["bleed_stacks"] = 0
		en["burn_time"] = 0.0

	# Revive entire party cleanly at the active checkpoint
	for i in range(players.size()):
		var p: Dictionary = players[i]
		var spawn_p := cp_pos + Vector2((i % 2) * 56.0 - 28.0, (i / 2) * 56.0 - 28.0)
		spawn_p = world_gen.resolve_building_collision(spawn_p, 15.0)
		if not world_gen.is_passable_terrain(spawn_p):
			spawn_p = cp_pos
		p["pos"] = spawn_p
		p["hp"] = float(p["max_hp"])
		p["display_hp"] = float(p["max_hp"])
		p["resource"] = float(p.get("max_resource", 100.0))
		p["shield"] = 0.0
		p["downed"] = false
		p["respawn_time"] = 0.0
		p["revive_progress"] = 0.0
		p["poison_time"] = 0.0
		p["burn_time"] = 0.0
		p["stun_time"] = 0.0
		p["wound_time"] = 0.0
		p["slow_time"] = 0.0
		p["hot_time"] = 0.0
		p["buff_time"] = 0.0
		p["guard_time"] = 0.0
		p["stealth_time"] = 0.0
		p["knockback_vel"] = Vector2.ZERO
		p["attack_cd"] = 0.0
		p["special_cd"] = 0.0
		p["ulti_cd"] = 0.0
		p["dash_cd"] = 0.0
		p["potion_cd"] = 0.0

	state = "game"
	_update_camera(0.0, true)
	_add_visual_effect("ring", cp_pos, cp_pos, Color("#ffe06b"), 0.85, 190.0)
	_spawn_particles(cp_pos, Color("#7ef0ff"), 22, 130.0, 0.75, 4.0, -40.0)
	_play_jingle("chapter_start")
	_show_message("Reapparition : %s !" % cp_name)


func _restart_chapter(is_replay: bool = false) -> void:
	wipe_timer = 0.0
	active_checkpoint = {}
	reached_checkpoints.clear()
	chapter_exit_portal = {}
	chapter_clear_active = false
	chapter_clear_timer = 0.0
	chapter_clear_fw_timer = 0.0
	world_gen.configure_chapter(current_chapter, world_seed, PARTY_START)
	cleared_dungeons.erase("chapter%d_castle" % current_chapter)
	if current_chapter == 1:
		cleared_dungeons.erase("chapter1_castle")
	elif current_chapter == 2:
		cleared_dungeons.erase("chapter2_throne")
		cleared_dungeons.erase("chapter2_kennel")
	_reset_chapter2_state()
	active_event = {}
	stream_event = {}
	active_dungeons.clear()
	dungeon_drops.clear()
	hazard_zones.clear()
	poison_pools.clear()
	dying_enemies.clear()
	battle_remains.clear()
	druid_zones.clear()
	barbarian_totems.clear()
	enemy_charges.clear()
	enemy_projectiles.clear()
	player_projectiles.clear()
	panic_events.clear()
	turrets.clear()
	traps.clear()
	effects.clear()
	particles.clear()
	floating_texts.clear()
	story_queue.clear()
	story_current = {}
	boss_spawned = false
	boss_defeated = false
	boss_drop_taken = false
	hitstop_timer = 0.0
	screen_flash_alpha = 0.0
	damage_vignette_alpha = 0.0
	out_of_combat_timer = 0.0
	# Keep start tutorial already read on retry; reset all combat/boss beats
	var keep_intro := (not is_replay) and current_chapter == 1 and triggered_beats.has("intro")
	var keep_barricade := (not is_replay) and current_chapter == 1 and triggered_beats.has("barricade")
	triggered_beats.clear()
	if keep_intro:
		triggered_beats["intro"] = true
	if keep_barricade:
		triggered_beats["barricade"] = true
	var spawn_origin: Vector2 = world_gen.start_pos
	for i in range(players.size()):
		var p: Dictionary = players[i]
		p["pos"] = spawn_origin + Vector2((i % 2) * 56.0, (i / 2) * 56.0 - 28.0)
		p["hp"] = float(p["max_hp"])
		p["display_hp"] = float(p["max_hp"])
		p["resource"] = float(p["max_resource"])
		p["shield"] = 0.0
		p["downed"] = false
		p["respawn_time"] = 0.0
		p["revive_progress"] = 0.0
		p["poison_time"] = 0.0
		p["burn_time"] = 0.0
		p["stun_time"] = 0.0
		p["wound_time"] = 0.0
		p["slow_time"] = 0.0
		p["hot_time"] = 0.0
		p["buff_time"] = 0.0
		p["guard_time"] = 0.0
		p["stealth_time"] = 0.0
		p["knockback_vel"] = Vector2.ZERO
		p["attack_cd"] = 0.0
		p["special_cd"] = 0.0
		p["ulti_cd"] = 0.0
		p["dash_cd"] = 0.0
		p["potion_cd"] = 0.0
		p["resource"] = 0.0
		p["attack_hit_count"] = 0
		p["stat_damage_dealt"] = 0.0
		p["stat_damage_taken"] = 0.0
		p["stat_healing_done"] = 0.0
	state = "game"
	_populate_overworld(false)
	_update_camera(0.0, true)
	_play_jingle("chapter_start")
	_show_message("Chapitre %d lance !" % current_chapter if is_replay else "Chapitre %d recommence ! Courage !" % current_chapter)


func _is_player_dead(player: Dictionary) -> bool:
	return bool(player.get("downed", false)) or float(player.get("respawn_time", 0.0)) > 0.0


func _all_players_dead() -> bool:
	if players.is_empty():
		return false
	for p in players:
		if not _is_player_dead(p):
			return false
	return true


func _knock_down_player(player: Dictionary) -> void:
	if bool(player.get("downed", false)):
		return
	player["hp"] = 0.0
	player["downed"] = true
	player["revive_progress"] = 0.0
	player["respawn_time"] = 999.0
	player["poison_time"] = 0.0
	player["burn_time"] = 0.0
	player["stun_time"] = 0.0
	player["wound_time"] = 0.0
	player["slow_time"] = 0.0
	player["knockback_vel"] = Vector2.ZERO
	_play_sfx("player_downed")
	_spawn_floating_text(Vector2(player["pos"]) + Vector2(0, -40), "A TERRE !", Color("#ff5c5c"), 18)
	damage_vignette_alpha = maxf(damage_vignette_alpha, 0.75)
	_vibrate(int(player["device"]), 0.9, 1.0, 0.35)


func _apply_stun(player: Dictionary, duration: float) -> void:
	if player.is_empty() or _is_player_dead(player):
		return
	var fresh := float(player.get("stun_time", 0.0)) <= 0.0
	player["stun_time"] = maxf(float(player.get("stun_time", 0.0)), duration)
	if fresh:
		_play_sfx("status_stun")
		_spawn_floating_text(Vector2(player["pos"]) + Vector2(0, -50), "ETOURDI !", Color("#ffe066"), 15)
		_vibrate(int(player["device"]), 0.55, 0.7, 0.20)
	_spawn_particles(Vector2(player["pos"]), Color("#ffe87d"), 8, 90.0, 0.42, 3.0)


func _vibrate(device: int, weak: float, strong: float, duration: float) -> void:
	if device >= 0 and Input.get_connected_joypads().has(device):
		Input.start_joy_vibration(device, clampf(weak, 0.0, 1.0), clampf(strong, 0.0, 1.0), duration)


func _vibrate_all(weak: float, strong: float, duration: float) -> void:
	for p in players:
		_vibrate(int(p["device"]), weak, strong, duration)


func _apply_knockback_step(pos: Vector2, vel: Vector2, delta: float, radius: float) -> Vector2:
	if vel.length_squared() < 4.0:
		return pos
	var cand := pos + vel * delta
	if world_gen.is_passable_terrain(cand):
		return _resolve_destructible_collision(world_gen.resolve_building_collision(cand, radius), radius)
	var try_x := Vector2(cand.x, pos.y)
	var try_y := Vector2(pos.x, cand.y)
	if world_gen.is_passable_terrain(try_x):
		return _resolve_destructible_collision(world_gen.resolve_building_collision(try_x, radius), radius)
	if world_gen.is_passable_terrain(try_y):
		return _resolve_destructible_collision(world_gen.resolve_building_collision(try_y, radius), radius)
	return pos


func _apply_poison(player: Dictionary, duration: float) -> void:
	if player.is_empty() or float(player["respawn_time"]) > 0.0:
		return
	var fresh := float(player.get("poison_time", 0.0)) <= 0.0
	player["poison_time"] = maxf(float(player.get("poison_time", 0.0)), duration)
	if fresh:
		player["poison_tick"] = 0.75
		_play_sfx("status_poison")
		_spawn_floating_text(Vector2(player["pos"]) + Vector2(0, -44), "EMPOISONNE !", Color("#66ff66"), 14)
		_vibrate(int(player["device"]), 0.25, 0.14, 0.12)
	_spawn_particles(Vector2(player["pos"]), Color("#52eb59"), 7, 70.0, 0.45, 3.2, -35.0)


func _apply_burn(player: Dictionary, duration: float) -> void:
	if player.is_empty() or float(player["respawn_time"]) > 0.0:
		return
	var fresh := float(player.get("burn_time", 0.0)) <= 0.0
	player["burn_time"] = maxf(float(player.get("burn_time", 0.0)), duration)
	if fresh:
		player["burn_tick"] = 0.65
		_play_sfx("status_burn")
		_spawn_floating_text(Vector2(player["pos"]) + Vector2(0, -44), "ENFLAMME !", Color("#ff8a33"), 14)
		_vibrate(int(player["device"]), 0.30, 0.18, 0.14)
	_spawn_particles(Vector2(player["pos"]), Color("#ff7b24"), 8, 85.0, 0.45, 3.5, -55.0)


func _any_player_has_upgrades() -> bool:
	for p in players:
		if int(p.get("upgrade_choices", 0)) > 0:
			return true
	return false


func _is_party_in_combat() -> bool:
	if not stream_event.is_empty() or not active_event.is_empty() or not panic_events.is_empty() or not hazard_zones.is_empty():
		return true
	for enemy in enemies:
		if bool(enemy.get("aggro_active", false)):
			return true
		if not bool(enemy.get("neutral", false)):
			var ep: Vector2 = enemy["pos"]
			for p in players:
				if float(p["respawn_time"]) <= 0.0 and ep.distance_to(Vector2(p["pos"])) <= 360.0:
					return true
	return false


func _open_level_up_modal() -> void:
	state = "level_up"
	level_up_lock_timer = 0.42
	out_of_combat_timer = 0.0
	for p in players:
		p["upgrade_confirm_lock"] = 0.0


func _apply_upgrade_choice(player: Dictionary, choice: int) -> bool:
	if int(player.get("upgrade_choices", 0)) <= 0:
		return false
	var pp: Vector2 = player["pos"]
	if choice == 1:
		player["damage"] = float(player["damage"]) * 1.18
		player["attack_speed"] = maxf(0.18, float(player.get("attack_speed", 0.42)) * 0.90)
		player["speed"] = float(player.get("speed", 200.0)) + 10.0
		player["atk_upgrades"] = int(player.get("atk_upgrades", 0)) + 1
		_spawn_floating_text(pp + Vector2(0, -40), "+FURIE !", Color("#ff9b7a"), 17)
		_spawn_particles(pp, Color("#ff9b7a"), 12, 110.0, 0.55, 3.5, -40.0)
	elif choice == 2:
		player["magic_power"] = float(player.get("magic_power", 1.0)) + 0.22
		player["skill_power"] = float(player["magic_power"])
		player["skill_rank"] = int(player["skill_rank"]) + 1
		player["mag_upgrades"] = int(player.get("mag_upgrades", 0)) + 1
		_spawn_floating_text(pp + Vector2(0, -40), "+MAITRISE !", Color("#b89bff"), 17)
		_spawn_particles(pp, Color("#b89bff"), 12, 110.0, 0.55, 3.5, -40.0)
	elif choice == 3:
		player["armor"] = minf(0.75, float(player["armor"]) + 0.08)
		player["max_hp"] = float(player["max_hp"]) + 25.0
		player["hp"] = minf(float(player["max_hp"]), float(player["hp"]) + 25.0)
		player["arm_upgrades"] = int(player.get("arm_upgrades", 0)) + 1
		_spawn_floating_text(pp + Vector2(0, -40), "+BASTION !", Color("#8ee0a0"), 17)
		_spawn_particles(pp, Color("#8ee0a0"), 12, 110.0, 0.55, 3.5, -40.0)
	else:
		return false
	_vibrate(int(player["device"]), 0.35, 0.20, 0.14)
	_play_sfx("upgrade_pick")
	_consume_upgrade_choice(player)
	return true


func _find_upgrade_player_for_device(device: int) -> int:
	for i in range(players.size()):
		if int(players[i]["device"]) == device and int(players[i].get("upgrade_choices", 0)) > 0:
			return i
	var pads := _get_ordered_joypads()
	var is_primary := (device == KEYBOARD_DEVICE) or (not pads.is_empty() and device == pads[0])
	if is_primary:
		for i in range(players.size()):
			if int(players[i]["device"]) <= -100 and int(players[i].get("upgrade_choices", 0)) > 0:
				return i
	return -1


func _update_level_up(delta: float) -> void:
	level_up_lock_timer = maxf(0.0, level_up_lock_timer - delta)
	for p in players:
		p["upgrade_confirm_lock"] = maxf(0.0, float(p.get("upgrade_confirm_lock", 0.0)) - delta)
	if not _any_player_has_upgrades():
		state = "game"
		return
	var is_coop := players.size() > 1
	for dev in _all_menu_devices():
		var wants_defer := false
		if level_up_lock_timer <= 0.0:
			if is_coop:
				wants_defer = (dev == KEYBOARD_DEVICE and _key_just_pressed(KEY_ESCAPE)) or (dev != KEYBOARD_DEVICE and _joy_just_pressed(dev, JOY_BUTTON_START))
			else:
				wants_defer = _menu_back_just(dev) or (dev != KEYBOARD_DEVICE and _joy_just_pressed(dev, JOY_BUTTON_START))
		if wants_defer:
			_play_sfx("ui_back")
			upgrade_modal_cooldown = 10.0
			state = "game"
			_show_message("Points gardes en reserve (Start pour ouvrir)")
			return
		var pi := _find_upgrade_player_for_device(dev)
		if pi == -1:
			continue
		var pl: Dictionary = players[pi]
		var d := _menu_dir_just(dev)
		if d.x != 0:
			pl["upgrade_cursor"] = posmod(int(pl.get("upgrade_cursor", 0)) + d.x, 3)
			_play_sfx("ui_move")
		elif d.y != 0:
			pl["upgrade_cursor"] = posmod(int(pl.get("upgrade_cursor", 0)) + d.y, 3)
			_play_sfx("ui_move")
		if level_up_lock_timer <= 0.0 and float(pl.get("upgrade_confirm_lock", 0.0)) <= 0.0:
			var picked := 0
			if dev == KEYBOARD_DEVICE:
				if _key_just_pressed(KEY_1) or _key_just_pressed(KEY_KP_1):
					picked = 1
				elif _key_just_pressed(KEY_2) or _key_just_pressed(KEY_KP_2):
					picked = 2
				elif _key_just_pressed(KEY_3) or _key_just_pressed(KEY_KP_3):
					picked = 3
			if picked == 0 and _menu_confirm_just(dev):
				picked = int(pl.get("upgrade_cursor", 0)) + 1
			if picked > 0:
				_apply_upgrade_choice(pl, picked)
				pl["upgrade_confirm_lock"] = 0.22
	if not _any_player_has_upgrades():
		state = "game"
		_show_message("Ameliorations appliquees !")


func _is_blocking_dialogue_active() -> bool:
	return not story_current.is_empty() and bool(story_current.get("blocking", true))


func _update_blocking_story(delta: float) -> void:
	var full_len := float(str(story_current.get("text", "")).length())
	if story_chars < full_len:
		story_chars = minf(full_len, story_chars + delta * 68.0)
	story_lock_timer = maxf(0.0, story_lock_timer - delta)
	if story_lock_timer > 0.0:
		return
	for dev in _all_menu_devices():
		if _menu_alt_just(dev) or (dev == KEYBOARD_DEVICE and _key_just_pressed(KEY_ESCAPE)):
			_play_sfx("story_next")
			story_current = {}
			story_queue.clear()
			if pending_chapter_select:
				pending_chapter_select = false
				chapter_select_from_pause = false
				chapter_select_index = mini(completed_chapter, CHAPTERS.size() - 1)
				state = "chapter_select"
			return
		if _menu_confirm_just(dev) or _menu_back_just(dev):
			if story_chars < full_len:
				story_chars = full_len
				story_lock_timer = 0.16
			elif not story_queue.is_empty():
				_play_sfx("story_next")
				story_current = story_queue.pop_front()
				story_chars = 0.0
				story_hold = 2.6
				story_lock_timer = 0.25
			else:
				_play_sfx("story_next")
				story_current = {}
				if pending_chapter_select:
					pending_chapter_select = false
					chapter_select_from_pause = false
					chapter_select_index = mini(completed_chapter, CHAPTERS.size() - 1)
					state = "chapter_select"
			return


func _start_from_save(save_data: Dictionary) -> void:
	active_save_name = save_manager.sanitize_name(str(save_data.get("save_name", "AAA")))
	completed_chapter = int(save_data.get("chapter_completed", 0))
	current_chapter = maxi(1, int(save_data.get("current_chapter", 1)))
	var save_chapter := int(save_data.get("save_chapter", completed_chapter))
	reliquaries_collected = int(save_data.get("reliquaries_collected", 0))
	game_time = maxf(0.0, float(save_data.get("play_time", 0.0)))

	# Cap playable target chapter to 2 (when Ch2 is completed, resume Ch2 end-of-chapter state)
	var load_world_chapter := 1 if current_chapter == 1 else 2
	var is_post_ch2 := current_chapter >= 3 or completed_chapter >= 2
	world_gen.configure_chapter(load_world_chapter, world_seed, PARTY_START)
	_reset_chapter2_state()

	# Determine resume checkpoint
	var resume_pos: Vector2 = world_gen.start_pos
	var cp_val = save_data.get("checkpoint_pos", {})
	if is_post_ch2:
		resume_pos = Vector2(world_gen.dungeon_data.get("boss_point", Vector2(130.0 * 64.0, 6.5 * 64.0)))
	elif load_world_chapter == 2 and save_chapter == 2 and cp_val is Dictionary and cp_val.has("x") and cp_val.has("y"):
		resume_pos = Vector2(float(cp_val["x"]), float(cp_val["y"]))
	elif load_world_chapter == 1:
		if cp_val is Dictionary and cp_val.has("x") and cp_val.has("y"):
			resume_pos = Vector2(float(cp_val["x"]), float(cp_val["y"]))
		elif completed_chapter >= 1:
			resume_pos = Vector2(world_gen.dungeon_data.get("boss_point", BOSS_POINT))

	# Restore cleared dungeons & story beats so completed content does not replay
	cleared_dungeons.clear()
	for dk in save_data.get("cleared_dungeons", []):
		cleared_dungeons[str(dk)] = true
	if completed_chapter >= 1:
		cleared_dungeons["chapter1_castle"] = true
	if is_post_ch2:
		cleared_dungeons["chapter2_throne"] = true

	triggered_beats.clear()
	if load_world_chapter == 1:
		for bid in save_data.get("triggered_beats", []):
			triggered_beats[str(bid)] = true
		if completed_chapter >= 1:
			for beat in world_gen.get_chapter1_story_beats():
				triggered_beats[str(beat["id"])] = true

	boss_defeated = is_post_ch2 or (load_world_chapter == 1 and bool(save_data.get("boss_defeated", completed_chapter >= 1)))
	boss_drop_taken = is_post_ch2 or (load_world_chapter == 1 and bool(save_data.get("boss_drop_taken", completed_chapter >= 1)))
	boss_spawned = boss_defeated

	var saved_players: Array = save_data.get("players", [])
	selected_player_count = clampi(saved_players.size(), 1, MAX_PLAYERS)
	_sync_hero_slot_devices()
	players.clear()
	for i in range(selected_player_count):
		var sp: Dictionary = saved_players[i]
		var cid := clampi(int(sp.get("class_id", 0)), 0, CLASSES.size() - 1)
		_join_player(hero_slot_devices[i], cid)
		var p: Dictionary = players[players.size() - 1]
		p["level"] = maxi(1, int(sp.get("level", 1)))
		p["xp"] = int(sp.get("xp", 0))
		p["next_xp"] = maxi(10, int(sp.get("next_xp", 50)))
		p["max_hp"] = maxf(10.0, float(sp.get("max_hp", p["max_hp"])))
		p["hp"] = float(p["max_hp"])
		p["display_hp"] = float(p["max_hp"])
		p["damage"] = float(sp.get("damage", p["damage"]))
		p["magic_power"] = float(sp.get("magic_power", p["magic_power"]))
		p["skill_power"] = float(sp.get("skill_power", p["skill_power"]))
		p["skill_rank"] = int(sp.get("skill_rank", p["skill_rank"]))
		p["armor"] = float(sp.get("armor", p["armor"]))
		p["atk_upgrades"] = int(sp.get("atk_upgrades", 0))
		p["mag_upgrades"] = int(sp.get("mag_upgrades", 0))
		p["arm_upgrades"] = int(sp.get("arm_upgrades", 0))
		p["attack_speed"] = maxf(0.18, float(CLASSES[cid]["attack_speed"]) * pow(0.90, float(p["atk_upgrades"])))
		p["speed"] = float(CLASSES[cid]["speed"]) + float(p["atk_upgrades"]) * 10.0

		var fallback_pos := resume_pos + Vector2((i % 2) * 56.0 - 28.0, (i / 2) * 56.0 - 28.0)
		fallback_pos = world_gen.resolve_building_collision(fallback_pos, 15.0)
		if not world_gen.is_passable_terrain(fallback_pos):
			fallback_pos = resume_pos
		var target_pos := fallback_pos
		var use_saved_player_pos := (load_world_chapter == 1 and save_chapter <= 1) or (load_world_chapter == 2 and save_chapter == 2)
		if use_saved_player_pos and sp.has("pos_x") and sp.has("pos_y"):
			var saved_pos := Vector2(float(sp["pos_x"]), float(sp["pos_y"]))
			if world_gen.is_passable_terrain(saved_pos):
				target_pos = world_gen.resolve_building_collision(saved_pos, 15.0)
		p["pos"] = target_pos

		hero_cursors[i] = cid
		hero_locked[i] = true
	loaded_save_pending = true
	current_chapter = load_world_chapter
	_start_game(true)
	if is_post_ch2:
		_open_chapter_exit_portal(Vector2(130.0 * 64.0, 9.5 * 64.0), 2, true)
		_show_message("Partie %s chargee (Fin Chapitre 2) !" % active_save_name)
	elif load_world_chapter == 2:
		_show_message("Partie %s chargee — Chapitre 2 : Chateau Assiege !" % active_save_name)
	elif completed_chapter >= 1:
		_open_chapter_exit_portal(Vector2(317.5 * 64.0, 22.0 * 64.0), 1, true)
		_show_message("Partie %s chargee (Fin Chapitre %d) !" % [active_save_name, completed_chapter])
	else:
		_show_message("Partie %s chargee !" % active_save_name)


func complete_chapter(chapter_num: int) -> bool:
	completed_chapter = maxi(completed_chapter, chapter_num)
	current_chapter = chapter_num + 1
	var cp: Vector2 = _party_center() if not players.is_empty() else Vector2(world_gen.dungeon_data.get("boss_point", BOSS_POINT))
	var extra_state := {
		"save_chapter": chapter_num,
		"checkpoint_pos": {"x": cp.x, "y": cp.y},
		"cleared_dungeons": cleared_dungeons.keys(),
		"triggered_beats": triggered_beats.keys(),
		"boss_defeated": boss_defeated,
		"boss_drop_taken": boss_drop_taken,
	}
	var ok: bool = save_manager.save_game(
		active_save_name,
		completed_chapter,
		current_chapter,
		players,
		reliquaries_collected,
		game_time,
		extra_state
	)
	if ok:
		saved_games_cache = save_manager.list_saves()
		_play_jingle("chapter_complete")
		save_toast_text = "Partie %s sauvegardee !" % active_save_name
		save_toast_timer = 4.0
	else:
		save_toast_text = "Erreur de sauvegarde (%s)" % active_save_name
		save_toast_timer = 4.0
	return ok


func _update_menu() -> void:
	if not menu_classes.has(KEYBOARD_DEVICE):
		menu_classes[KEYBOARD_DEVICE] = 0

	# Seed entry mode toggled with Tab
	if _key_just_pressed(KEY_TAB):
		if seed_editing:
			if not seed_input.is_empty():
				world_seed = maxi(1, seed_input.to_int())
				world_gen.configure(world_seed, PARTY_START)
			seed_editing = false
		else:
			seed_editing = true
			seed_input = str(world_seed)
		return

	if seed_editing:
		for i in range(10):
			if (_key_just_pressed(KEY_0 + i) or _key_just_pressed(KEY_KP_0 + i)) and seed_input.length() < 8:
				seed_input += str(i)
		if _key_just_pressed(KEY_BACKSPACE) and not seed_input.is_empty():
			seed_input = seed_input.substr(0, seed_input.length() - 1)
		if _key_just_pressed(KEY_ENTER) or _key_just_pressed(KEY_KP_ENTER):
			if not seed_input.is_empty():
				world_seed = maxi(1, seed_input.to_int())
				world_gen.configure(world_seed, PARTY_START)
			seed_editing = false
		return

	if _key_just_pressed(KEY_R):
		world_seed = randi_range(10000, 999999)
		world_gen.configure(world_seed, PARTY_START)

	for i in range(9):
		if _key_just_pressed(KEY_1 + i) or _key_just_pressed(KEY_KP_1 + i):
			menu_classes[KEYBOARD_DEVICE] = i
			_update_player_class(KEYBOARD_DEVICE, i)

	if _key_just_pressed(KEY_LEFT) or _key_just_pressed(KEY_A):
		_move_menu_class(KEYBOARD_DEVICE, -1)
	if _key_just_pressed(KEY_RIGHT) or _key_just_pressed(KEY_D):
		_move_menu_class(KEYBOARD_DEVICE, 1)
	if _key_just_pressed(KEY_UP) or _key_just_pressed(KEY_W):
		_move_menu_class(KEYBOARD_DEVICE, -3)
	if _key_just_pressed(KEY_DOWN) or _key_just_pressed(KEY_S):
		_move_menu_class(KEYBOARD_DEVICE, 3)

	if _key_just_pressed(KEY_SPACE):
		_join_player(KEYBOARD_DEVICE, int(menu_classes.get(KEYBOARD_DEVICE, 0)))

	for device in Input.get_connected_joypads():
		if not menu_classes.has(device):
			menu_classes[device] = 0
		var stick_dir := _joy_stick_dir_just_pressed(device)
		if _joy_just_pressed(device, JOY_BUTTON_DPAD_LEFT) or stick_dir.x < 0:
			_move_menu_class(device, -1)
		if _joy_just_pressed(device, JOY_BUTTON_DPAD_RIGHT) or stick_dir.x > 0:
			_move_menu_class(device, 1)
		if _joy_just_pressed(device, JOY_BUTTON_DPAD_UP) or stick_dir.y < 0:
			_move_menu_class(device, -3)
		if _joy_just_pressed(device, JOY_BUTTON_DPAD_DOWN) or stick_dir.y > 0:
			_move_menu_class(device, 3)
		if _joy_just_pressed(device, JOY_BUTTON_Y):
			world_seed = randi_range(10000, 999999)
			world_gen.configure(world_seed, PARTY_START)
		if _joy_just_pressed(device, JOY_BUTTON_A):
			_join_player(device, int(menu_classes[device]))
		if _joy_just_pressed(device, JOY_BUTTON_START):
			if players.is_empty():
				_join_player(device, int(menu_classes[device]))
			_start_game()

	if _key_just_pressed(KEY_ENTER) or _key_just_pressed(KEY_KP_ENTER):
		_join_player(KEYBOARD_DEVICE, int(menu_classes.get(KEYBOARD_DEVICE, 0)))
		_start_game()


func _start_game(from_save: bool = false) -> void:
	if players.is_empty():
		return
	world_gen.configure_chapter(current_chapter, world_seed, PARTY_START)
	_reset_chapter2_state()
	current_level = 0
	world_gen.current_level = 0
	cave_transition_timer = 0.0
	active_event = {}
	event_timer = 20.0
	story_queue.clear()
	story_current = {}
	story_chars = 0.0
	story_hold = 0.0
	if not from_save:
		triggered_beats.clear()
		cleared_dungeons.clear()
		reliquaries_collected = 0
		boss_spawned = false
		boss_defeated = false
		boss_drop_taken = false
		game_time = 0.0
	active_dungeons.clear()
	dungeon_drops.clear()
	loaded_save_pending = false
	enemies.clear()
	turrets.clear()
	traps.clear()
	effects.clear()
	particles.clear()
	floating_texts.clear()
	hazard_zones.clear()
	panic_events.clear()
	player_projectiles.clear()
	enemy_projectiles.clear()
	poison_pools.clear()
	dying_enemies.clear()
	battle_remains.clear()
	druid_zones.clear()
	barbarian_totems.clear()
	enemy_charges.clear()
	if not from_save:
		for p_rst in players:
			p_rst["attack_hit_count"] = 0
			p_rst["stat_damage_dealt"] = 0.0
			p_rst["stat_damage_taken"] = 0.0
			p_rst["stat_healing_done"] = 0.0
			p_rst["resource"] = 0.0
	wipe_timer = 0.0
	active_checkpoint = {}
	reached_checkpoints.clear()
	pending_chapter_select = false
	chapter_select_from_pause = false
	chapter_exit_portal = {}
	chapter_clear_active = false
	chapter_clear_timer = 0.0
	chapter_clear_fw_timer = 0.0
	map_party_moving = false
	hitstop_timer = 0.0
	screen_flash_alpha = 0.0
	damage_vignette_alpha = 0.0
	out_of_combat_timer = 0.0
	level_up_lock_timer = 0.0
	upgrade_modal_cooldown = 0.0
	story_lock_timer = 0.0
	state = "game"
	_play_jingle("chapter_start")
	_populate_overworld(from_save)
	_update_camera(0.0, true)


func _populate_overworld(from_save: bool = false) -> void:
	if current_chapter == 2:
		_populate_chapter2(from_save)
		return
	enemies.clear()
	npcs.clear()
	critters.clear()
	destructibles.clear()
	stream_event = {}
	var T := 64.0
	var skip_chapter1_content := from_save and completed_chapter >= 1
	# Cute Chapter 1 NPCs placed along the compact, long action-packed journey!
	var npc_defs := [
		{"name": "Ancien Mael", "pos": Vector2(6.5 * T, 22.0 * T), "variant": 2, "line": "Suivez-moi vers les caisses !", "target": Vector2(10.5 * T, 22.0 * T), "guide_walk": true},
		{"name": "Eclaireur Lino", "pos": Vector2(42.0 * T, 22.0 * T), "variant": 0, "line": "Haut = dur & court, Bas = facile !"},
		{"name": "Clara", "pos": Vector2(136.0 * T, 21.2 * T), "variant": 0, "line": "Bienvenue a Valombre !"},
		{"name": "Garde Yvon", "pos": Vector2(146.0 * T, 21.4 * T), "variant": 1, "line": "Tenez la porte Est !"},
		{"name": "Frere Luc", "pos": Vector2(234.0 * T, 33.5 * T), "variant": 2, "line": "Je veille sur la Source."},
	]
	for nd in npc_defs:
		npcs.append({
			"name": nd["name"],
			"pos": nd["pos"],
			"home": nd["pos"],
			"variant": nd["variant"],
			"line": nd["line"],
			"moving": false,
			"flip_x": false,
			"timer": randf_range(1.0, 4.0),
			"target": nd.get("target", nd["pos"]),
			"guide_walk": bool(nd.get("guide_walk", false)),
		})

	# Adorable grazing sheep across meadows & compact Valombre!
	var sheep_spots := [
		Vector2(8.5 * T, 20.4 * T), Vector2(9.6 * T, 23.6 * T),
		Vector2(52.0 * T, 32.5 * T), Vector2(60.0 * T, 34.8 * T), Vector2(72.0 * T, 32.8 * T),
		Vector2(94.0 * T, 34.5 * T), Vector2(132.0 * T, 23.8 * T), Vector2(134.5 * T, 24.4 * T),
		Vector2(224.0 * T, 32.6 * T), Vector2(262.0 * T, 34.4 * T),
	]
	for sp in sheep_spots:
		critters.append({"kind": "sheep", "pos": sp, "home": sp, "target": sp, "timer": randf_range(1.0, 4.0), "moving": false, "flip_x": false, "phase": randf() * TAU})

	# Ducks bobbing cutely in the meadow pond on the Farm Path!
	var duck_spots := [
		Vector2(76.8 * T, 35.6 * T),
		Vector2(77.8 * T, 35.8 * T),
	]
	for i in range(duck_spots.size()):
		var dp: Vector2 = duck_spots[i]
		critters.append({"kind": "duck", "pos": dp, "home": dp, "target": dp, "timer": randf_range(1.0, 3.0), "moving": false, "flip_x": i % 2 == 0, "phase": randf() * TAU})

	# Cute Ninja Adventure cats & dogs in compact Village de Valombre!
	var pet_defs := [
		{"kind": "cat", "pos": Vector2(133.5 * T, 21.8 * T)},
		{"kind": "cat", "pos": Vector2(141.5 * T, 23.6 * T)},
		{"kind": "dog", "pos": Vector2(138.0 * T, 23.2 * T)},
		{"kind": "dog", "pos": Vector2(144.0 * T, 21.5 * T)},
	]
	for pd in pet_defs:
		var pp: Vector2 = pd["pos"]
		critters.append({"kind": pd["kind"], "pos": pp, "home": pp, "target": pp, "timer": randf_range(1.2, 3.8), "moving": false, "flip_x": false, "phase": randf() * TAU})

	if skip_chapter1_content:
		return

	# Zone 1 tutorial barricade (7 crates across tight corridor y: 19..25)
	for ci in range(7):
		destructibles.append({
			"pos": Vector2(12.0 * T, 19.3 * T + float(ci) * 58.0),
			"hp": 35.0,
			"max_hp": 35.0,
			"radius": 26.0,
			"hurt_flash": 0.0,
		})

	# 2nd barricade on hard Top Branch 1 (6 crates at x=77*T with archers behind it!)
	for ci2 in range(6):
		destructibles.append({
			"pos": Vector2(77.0 * T, 8.4 * T + float(ci2) * 56.0),
			"hp": 45.0,
			"max_hp": 45.0,
			"radius": 26.0,
			"hurt_flash": 0.0,
		})

	# Zone 1 neutral wandering Slime to practice attacking gently
	_spawn_enemy_type("slime_neutre", Vector2(19.0 * T, 22.0 * T), "plains", false)

	# Zone 1 stationary hostile Orc gate guards blocking the exit into Carrefour 1
	for gy in [20.5 * T, 23.5 * T]:
		var guard := _spawn_enemy_type("orc", Vector2(36.0 * T, gy), "plains", false)
		guard["guard_stationary"] = true
		guard["aggro_range"] = 230.0

	# Spawn Chapter 1 monster camps (wider radius for swarms!)
	for camp in world_gen.get_overworld_camps():
		var cpos: Vector2 = camp["pos"]
		var cbiome := str(camp["biome"])
		var members: Array = camp["members"]
		var spread := 0.0 if members.size() <= 1 else (86.0 if members.size() >= 4 else 62.0)
		for mi in range(members.size()):
			var ang := TAU * float(mi) / maxf(1.0, float(members.size()))
			var mpos := cpos + Vector2(cos(ang), sin(ang)) * spread
			_spawn_enemy_type(str(members[mi]), mpos, cbiome)

	# Trigger intro story beat right away!
	_check_chapter1_story(0.0)


func queue_story(speaker: String, avatar: int, lines: Array, blocking: bool = true) -> void:
	var was_empty := story_current.is_empty()
	for line in lines:
		story_queue.append({"speaker": speaker, "avatar": avatar, "text": str(line), "blocking": blocking})
	if was_empty and not story_queue.is_empty():
		story_current = story_queue.pop_front()
		story_chars = 0.0
		story_hold = 2.6
		story_lock_timer = 0.35
		if blocking:
			_play_sfx("story_open")


func _update_story(delta: float) -> void:
	if story_current.is_empty():
		if story_queue.is_empty():
			return
		story_current = story_queue.pop_front()
		story_chars = 0.0
		story_hold = 2.6
		story_lock_timer = 0.35
	if bool(story_current.get("blocking", true)):
		return
	var full_len := float(str(story_current["text"]).length())
	if story_chars < full_len:
		story_chars = minf(full_len, story_chars + delta * 44.0)
	else:
		story_hold -= delta
		if story_hold <= 0.0:
			story_current = {}


func _check_chapter1_story(party_x: float) -> void:
	var party_pos := _party_center()
	for beat in world_gen.get_chapter1_story_beats():
		var bid := str(beat["id"])
		if triggered_beats.has(bid):
			continue
		if party_x >= float(beat["x"]):
			triggered_beats[bid] = true
			if bool(beat.get("panic_horde", false)):
				var p_biome := world_gen.get_biome(party_pos)
				_trigger_panic_horde(
					str(beat.get("panic_title", "HORDE EN APPROCHE !")),
					str(beat["speaker"]),
					str(beat.get("panic_shout", "ATTENTION ! ATTENTION !")),
					beat.get("swarm_members", []),
					party_pos,
					p_biome
				)
				continue
			if bool(beat.get("silent_toast", false)):
				_show_message(str(beat.get("toast", "")))
			else:
				var beat_blocking := bool(beat.get("blocking", true))
				queue_story(str(beat["speaker"]), int(beat["avatar"]), beat["lines"], beat_blocking)
			if bool(beat.get("heal_party", false)):
				for pl in players:
					_heal_player(pl, float(pl["max_hp"]))
					pl["poison_time"] = 0.0
					pl["burn_time"] = 0.0
				_play_sfx("village_heal")
				_show_message("Groupe soigne au Village de Valombre !")
			if bool(beat.get("soft_ambush", false)):
				var south_p := Vector2(party_pos.x + 120.0, 24.5 * 64.0)
				_spawn_enemy_type("gobelin", south_p + Vector2(-30, 0), "plains", true, south_p)
				_spawn_enemy_type("gobelin", south_p + Vector2(30, 0), "plains", true, south_p)
			if bool(beat.get("mid_ogre", false)):
				var og_p := Vector2(party_pos.x + 340.0, 22.0 * 64.0)
				_spawn_enemy_type("ogre_elite", og_p, "plains", true, og_p)
				_play_sfx("alert_horde")
				_show_message("GOLEM OGRE en approche !")
			if bool(beat.get("pincer_event", false)):
				# Enemies charge in from BOTH front and back (never popping on top of players!)
				var front_p := Vector2(party_pos.x + 360.0, party_pos.y)
				var back_p := Vector2(party_pos.x - 340.0, party_pos.y)
				var biome_p := world_gen.get_biome(party_pos)
				_spawn_enemy_type("orc", front_p + Vector2(0, -48), biome_p, true, front_p)
				_spawn_enemy_type("archer_brigand", front_p + Vector2(40, 48), biome_p, true, front_p)
				_spawn_enemy_type("gobelin_bombe", front_p + Vector2(70, 0), biome_p, true, front_p)
				_spawn_enemy_type("gobelin_horde", back_p + Vector2(0, -45), biome_p, true, back_p)
				_spawn_enemy_type("spider", back_p + Vector2(-30, 45), biome_p, true, back_p)
				_spawn_enemy_type("loup", back_p + Vector2(-50, 0), biome_p, true, back_p)
				_play_sfx("alert_horde")
				_show_message("EMBUSCADE : Devant et derriere !")
			if bool(beat.get("stream_event", false)):
				var total_mobs := 10 + maxi(0, players.size() - 1) * 2
				stream_event = {
					"timer": 0.25,
					"remaining": total_mobs,
					"interval": 1.0,
					"spawn_point": Vector2(153.0 * 64.0, 22.0 * 64.0),
					"biome": "plains",
				}
				_play_sfx("alert_horde")
				_show_message("FLOT CONTINU : %d monstres en approche !" % total_mobs)
			if bool(beat.get("double_miniboss", false)):
				var sp_top := Vector2(party_pos.x + 380.0, party_pos.y - 70.0)
				var sp_bot := Vector2(party_pos.x + 380.0, party_pos.y + 70.0)
				var bm_biome := world_gen.get_biome(party_pos)
				_spawn_enemy_type("blood_monster", sp_top, bm_biome, true, sp_top)
				_spawn_enemy_type("blood_monster", sp_bot, bm_biome, true, sp_bot)
				_play_sfx("alert_horde")
				_show_message("DOUBLE MINI-BOSS : 2 Monstres de sang !")
			if bool(beat.get("trigger_event", false)) and active_event.is_empty():
				_trigger_random_event()
			if bool(beat.get("spawn_boss", false)):
				var d: Dictionary = world_gen.dungeon_data
				var dkey := str(d["key"])
				if not active_dungeons.has(dkey) and not cleared_dungeons.has(dkey):
					active_dungeons[dkey] = true
					boss_spawned = true
					boss_defeated = false
					_spawn_dungeon_boss(d)


func _populate_cave() -> void:
	enemies.clear()
	npcs.clear()
	critters.clear()
	turrets.clear()
	traps.clear()
	for camp in world_gen.get_cave_camps():
		var cpos: Vector2 = camp["pos"]
		var members: Array = camp["members"]
		for mi in range(members.size()):
			var ang := TAU * float(mi) / maxf(1.0, float(members.size()))
			var mpos := cpos + Vector2(cos(ang), sin(ang)) * (56.0 if members.size() > 1 else 0.0)
			_spawn_enemy_type(str(members[mi]), mpos, "cave")
	_spawn_dungeon_boss({
		"key": "cave_boss",
		"biome": "cave",
		"boss_name": "Gardien des Profondeurs",
		"boss_point": world_gen.cave_boss_point,
		"level": 6,
	})


func _enter_level(new_level: int) -> void:
	current_level = new_level
	world_gen.current_level = new_level
	cave_transition_timer = 0.0
	active_event = {}
	var dest: Vector2 = world_gen.cave_exit_pos + Vector2(140, 0) if new_level == -1 else world_gen.cave_entrance_pos + Vector2(0, 140)
	for i in range(players.size()):
		players[i]["pos"] = dest + Vector2((i % 2) * 44 - 22, (i / 2) * 44 - 22)
	if new_level == -1:
		_populate_cave()
		_play_sfx("cave_enter")
		_show_message("Descente dans la Grotte (Niveau -1) !")
	else:
		_populate_overworld()
		_play_sfx("cave_enter")
		_show_message("Retour a la Surface !")
	_update_camera(0.0, true)


func _all_alive_players_near(point: Vector2, radius: float) -> bool:
	var alive := 0
	for p in players:
		if float(p["respawn_time"]) > 0.0:
			continue
		alive += 1
		if Vector2(p["pos"]).distance_to(point) > radius:
			return false
	return alive > 0


func _trigger_random_event() -> void:
	var spots: Array = world_gen.get_event_spots()
	if spots.is_empty():
		return
	var spot: Dictionary = spots[event_index % spots.size()]
	event_index += 1
	var epos: Vector2 = spot["pos"]
	var ebiome := str(spot["biome"])
	var members: Array = spot["members"]
	for mi in range(members.size()):
		var ang := TAU * float(mi) / float(members.size())
		var e := _spawn_enemy_type(str(members[mi]), epos + Vector2(cos(ang), sin(ang)) * 72.0, ebiome, true)
		e["event_tag"] = true
	active_event = {
		"title": str(spot["title"]),
		"pos": epos,
		"biome": ebiome,
		"wave": 1,
		"wave2_members": spot.get("wave2_members", []),
		"enemy_count": members.size(),
	}
	_play_sfx("alert_horde")
	_show_message("EVENEMENT : %s" % str(spot["title"]))
	_add_visual_effect("ring", epos, epos, Color("#ff9c42"), 0.8, 220.0)


func _update_living_entities(delta: float) -> void:
	for ni in range(npcs.size() - 1, -1, -1):
		var npc: Dictionary = npcs[ni]
		if bool(npc.get("panic", false)):
			var p_cur: Vector2 = npc["pos"]
			var p_tgt: Vector2 = npc["target"]
			var p_spd := float(npc.get("speed", 205.0))
			var p_next := p_cur.move_toward(p_tgt, p_spd * delta)
			npc["flip_x"] = p_next.x < p_cur.x
			npc["pos"] = p_next
			npc["moving"] = true
			npc["life"] = float(npc.get("life", 5.0)) - delta
			npc["dust_timer"] = float(npc.get("dust_timer", 0.0)) - delta
			if float(npc["dust_timer"]) <= 0.0:
				npc["dust_timer"] = 0.09
				_spawn_particles(p_cur + Vector2(0, 12), Color("#d9ccb2"), 2, 42.0, 0.32, 3.0)
			if float(npc["life"]) <= 0.0 or p_next.distance_to(p_tgt) <= 8.0:
				npcs.remove_at(ni)
			continue
		npc["timer"] = float(npc["timer"]) - delta
		var cur: Vector2 = npc["pos"]
		var tgt: Vector2 = npc["target"]
		var is_guide := bool(npc.get("guide_walk", false))
		if cur.distance_to(tgt) > 6.0:
			var next := cur.move_toward(tgt, (55.0 if is_guide else 34.0) * delta)
			npc["flip_x"] = next.x < cur.x
			npc["pos"] = next
			npc["moving"] = true
		else:
			npc["moving"] = false
			if is_guide:
				npc["guide_walk"] = false
				npc["home"] = cur
				npc["target"] = cur
				npc["timer"] = 4.0
			elif float(npc["timer"]) <= 0.0:
				npc["timer"] = randf_range(2.5, 5.5)
				var home: Vector2 = npc["home"]
				npc["target"] = home + Vector2(randf_range(-55, 55), randf_range(-40, 40))

	for d in destructibles:
		d["hurt_flash"] = maxf(0.0, float(d.get("hurt_flash", 0.0)) - delta * 5.5)

	for cr in critters:
		cr["timer"] = float(cr["timer"]) - delta
		var cur: Vector2 = cr["pos"]
		var tgt: Vector2 = cr["target"]
		var spd := 46.0 if str(cr["kind"]) == "butterfly" else 22.0
		if cur.distance_to(tgt) > 5.0:
			var next := cur.move_toward(tgt, spd * delta)
			cr["flip_x"] = next.x < cur.x
			cr["pos"] = next
			cr["moving"] = true
		else:
			cr["moving"] = false
			if float(cr["timer"]) <= 0.0:
				cr["timer"] = randf_range(1.6, 4.5)
				var home: Vector2 = cr["home"]
				var rad := 85.0 if str(cr["kind"]) == "butterfly" else (48.0 if str(cr["kind"]) == "duck" else 72.0)
				cr["target"] = home + Vector2(randf_range(-rad, rad), randf_range(-rad * 0.7, rad * 0.7))


func _join_player(device: int, class_id: int) -> void:
	if _find_player(device) != -1 or players.size() >= MAX_PLAYERS:
		return
	var class_data: Dictionary = CLASSES[class_id]
	var offset := Vector2((players.size() % 2) * 70, (players.size() / 2) * 70)
	var start_position := _party_center() if state == "game" else PARTY_START
	players.append({
		"device": device,
		"class_id": class_id,
		"pos": start_position + offset,
		"hp": class_data["hp"],
		"max_hp": class_data["hp"],
		"damage": class_data["damage"],
		"speed": class_data["speed"],
		"attack_range": class_data["range"],
		"attack_speed": float(class_data["attack_speed"]),
		"armor": class_data["armor"],
		"magic_power": float(class_data["magic_power"]),
		"level": 1,
		"xp": 0,
		"next_xp": 1800,
		"attack_cd": 0.0,
		"skill_cd": 0.0,
		"special_cd": 0.0,
		"ulti_cd": 0.0,
		"skill_rank": 1,
		"skill_power": float(class_data["magic_power"]),
		"action_index": 0,
		"dash_cd": 0.0,
		"potion_cd": 0.0,
		"block_threat_timer": 0.0,
		"facing": Vector2.RIGHT,
		"resource": 0.0,
		"max_resource": 100.0,
		"buff_time": 0.0,
		"guard_time": 0.0,
		"stealth_time": 0.0,
		"active_spell_label": "",
		"active_spell_time": 0.0,
		"target_enemy_id": -1,
		"atk_upgrades": 0,
		"mag_upgrades": 0,
		"arm_upgrades": 0,
		"shield": 0.0,
		"hot_time": 0.0,
		"hot_tick": 0.0,
		"hot_owner": device,
		"wound_time": 0.0,
		"wound_tick": 0.0,
		"poison_time": 0.0,
		"poison_tick": 0.0,
		"burn_time": 0.0,
		"burn_tick": 0.0,
		"stun_time": 0.0,
		"slow_time": 0.0,
		"knockback_vel": Vector2.ZERO,
		"downed": false,
		"revive_progress": 0.0,
		"respawn_time": 0.0,
		"upgrade_pending": false,
		"upgrade_choices": 0,
		"upgrade_cursor": 0,
		"upgrade_confirm_lock": 0.0,
		"level_up_flash": 0.0,
		"heal_target_device": device,
		"walk_phase": 0.0,
		"step_index": 0,
		"attack_anim": 0.0,
		"cast_pop": 0.0,
		"hurt_flash": 0.0,
		"display_hp": float(class_data["hp"]),
		"trail": [],
		"attack_hit_count": 0,
		"stat_damage_dealt": 0.0,
		"stat_damage_taken": 0.0,
		"stat_healing_done": 0.0,
	})


func _update_player_class(device: int, class_id: int) -> void:
	var index := _find_player(device)
	if index == -1:
		return
	var data: Dictionary = CLASSES[class_id]
	players[index]["class_id"] = class_id
	players[index]["hp"] = data["hp"]
	players[index]["max_hp"] = data["hp"]
	players[index]["damage"] = data["damage"]
	players[index]["speed"] = data["speed"]
	players[index]["attack_range"] = data["range"]
	players[index]["attack_speed"] = float(data["attack_speed"])
	players[index]["armor"] = data["armor"]
	players[index]["magic_power"] = float(data["magic_power"])
	players[index]["skill_power"] = float(data["magic_power"])


func _find_player(device: int) -> int:
	for i in range(players.size()):
		if int(players[i]["device"]) == device:
			return i
	return -1


func _update_game(delta: float) -> void:
	if cinematic_active:
		_update_cinematic(delta)
		_update_living_entities(delta)
		return
	else:
		cinematic_letterbox = maxf(0.0, cinematic_letterbox - delta * 2.8)
	if _is_blocking_dialogue_active():
		_update_blocking_story(delta)
		return
	if wipe_timer > 0.0:
		wipe_timer = maxf(0.0, wipe_timer - delta)
		if wipe_timer <= 0.0:
			_respawn_at_checkpoint()
		return
	if _key_just_pressed(KEY_ESCAPE):
		pause_index = 0
		state = "pause"
		_play_sfx("pause_open")
		return
	for device in _get_ordered_joypads():
		if _joy_just_pressed(device, JOY_BUTTON_START):
			if _find_player(device) != -1:
				pause_index = 0
				state = "pause"
				_play_sfx("pause_open")
				return
			elif players.size() < MAX_PLAYERS:
				_join_player(device, int(menu_classes.get(device, 0)))

	game_time += delta
	upgrade_modal_cooldown = maxf(0.0, upgrade_modal_cooldown - delta)
	var party_center := _party_center()

	for player in players:
		player["attack_cd"] = maxf(0.0, float(player["attack_cd"]) - delta)
		player["skill_cd"] = maxf(0.0, float(player["skill_cd"]) - delta)
		player["special_cd"] = maxf(0.0, float(player.get("special_cd", 0.0)) - delta)
		player["ulti_cd"] = maxf(0.0, float(player.get("ulti_cd", 0.0)) - delta)
		player["dash_cd"] = maxf(0.0, float(player["dash_cd"]) - delta)
		player["potion_cd"] = maxf(0.0, float(player["potion_cd"]) - delta)
		player["buff_time"] = maxf(0.0, float(player["buff_time"]) - delta)
		player["guard_time"] = maxf(0.0, float(player["guard_time"]) - delta)
		player["stealth_time"] = maxf(0.0, float(player.get("stealth_time", 0.0)) - delta)
		player["active_spell_time"] = maxf(0.0, float(player.get("active_spell_time", 0.0)) - delta)
		if float(player["active_spell_time"]) <= 0.0:
			player["active_spell_label"] = ""
		player["hot_time"] = maxf(0.0, float(player["hot_time"]) - delta)
		player["hot_tick"] = maxf(0.0, float(player["hot_tick"]) - delta)
		player["wound_time"] = maxf(0.0, float(player["wound_time"]) - delta)
		player["wound_tick"] = maxf(0.0, float(player["wound_tick"]) - delta)
		player["poison_time"] = maxf(0.0, float(player.get("poison_time", 0.0)) - delta)
		player["poison_tick"] = maxf(0.0, float(player.get("poison_tick", 0.0)) - delta)
		player["burn_time"] = maxf(0.0, float(player.get("burn_time", 0.0)) - delta)
		player["burn_tick"] = maxf(0.0, float(player.get("burn_tick", 0.0)) - delta)
		player["stun_time"] = maxf(0.0, float(player.get("stun_time", 0.0)) - delta)
		player["slow_time"] = maxf(0.0, float(player["slow_time"]) - delta)
		player["level_up_flash"] = maxf(0.0, float(player.get("level_up_flash", 0.0)) - delta)
		player["attack_anim"] = maxf(0.0, float(player.get("attack_anim", 0.0)) - delta * 4.5)
		player["cast_pop"] = maxf(0.0, float(player.get("cast_pop", 0.0)) - delta * 3.8)
		player["hurt_flash"] = maxf(0.0, float(player.get("hurt_flash", 0.0)) - delta * 5.0)
		var cur_hp := float(player["hp"])
		var disp_hp := float(player.get("display_hp", cur_hp))
		player["display_hp"] = lerpf(disp_hp, cur_hp, clampf(delta * 5.5, 0.0, 1.0)) if disp_hp > cur_hp else cur_hp
		var trail: Array = player.get("trail", [])
		for ti in range(trail.size() - 1, -1, -1):
			trail[ti]["alpha"] = float(trail[ti]["alpha"]) - delta * 4.2
			if float(trail[ti]["alpha"]) <= 0.0:
				trail.remove_at(ti)
		if _is_player_dead(player):
			var pp_down: Vector2 = player["pos"]
			var helper_found := false
			for ally in players:
				if ally == player or _is_player_dead(ally) or float(ally.get("stun_time", 0.0)) > 0.0:
					continue
				if Vector2(ally["pos"]).distance_to(pp_down) <= 68.0:
					helper_found = true
					break
			if helper_found:
				player["revive_progress"] = float(player.get("revive_progress", 0.0)) + delta
				if randf() < delta * 6.0:
					_spawn_particles(pp_down, Color("#8cf59f"), 1, 55.0, 0.45, 2.8, -50.0)
				if float(player["revive_progress"]) >= 5.0:
					player["downed"] = false
					player["respawn_time"] = 0.0
					player["revive_progress"] = 0.0
					player["hp"] = float(player["max_hp"]) * 0.65
					player["guard_time"] = 1.5
					player["poison_time"] = 0.0
					player["burn_time"] = 0.0
					player["stun_time"] = 0.0
					player["wound_time"] = 0.0
					player["slow_time"] = 0.0
					_add_visual_effect("heal_beam", pp_down, pp_down, Color("#8cf59f"), 0.7, 70.0)
					_spawn_floating_text(pp_down + Vector2(0, -44), "REANIME !", Color("#8cf59f"), 18)
					_play_sfx("player_revive")
					_vibrate(int(player["device"]), 0.5, 0.4, 0.25)
			else:
				player["revive_progress"] = maxf(0.0, float(player.get("revive_progress", 0.0)) - delta * 0.6)
			continue

		var device := int(player["device"])
		var p_kb: Vector2 = player.get("knockback_vel", Vector2.ZERO)
		if p_kb.length_squared() > 4.0:
			player["pos"] = _apply_knockback_step(Vector2(player["pos"]), p_kb, delta, 15.0)
			player["knockback_vel"] = p_kb.move_toward(Vector2.ZERO, 950.0 * delta)
		else:
			player["knockback_vel"] = Vector2.ZERO

		if float(player["hot_time"]) > 0.0 and float(player["hot_tick"]) == 0.0:
			var healer_index := _find_player(int(player["hot_owner"]))
			var healer: Dictionary = players[healer_index] if healer_index != -1 else player
			_heal_player(player, 9.0, healer)
			player["hot_tick"] = 1.0
		if float(player["wound_time"]) > 0.0 and float(player["wound_tick"]) == 0.0:
			player["hp"] = maxf(0.0, float(player["hp"]) - 4.0)
			player["stat_damage_taken"] = float(player.get("stat_damage_taken", 0.0)) + 4.0
			player["wound_tick"] = 1.0
			if float(player["hp"]) == 0.0:
				_knock_down_player(player)
				continue
		if float(player["poison_time"]) > 0.0 and float(player["poison_tick"]) == 0.0:
			player["hp"] = maxf(0.0, float(player["hp"]) - 5.0)
			player["stat_damage_taken"] = float(player.get("stat_damage_taken", 0.0)) + 5.0
			player["poison_tick"] = 0.75
			_spawn_floating_text(Vector2(player["pos"]) + Vector2(randf_range(-10, 10), -26), "-5", Color("#5cff63"), 13)
			_spawn_particles(Vector2(player["pos"]), Color("#52eb59"), 5, 55.0, 0.42, 3.0, -35.0)
			_vibrate(device, 0.2, 0.08, 0.07)
			if float(player["hp"]) == 0.0:
				_knock_down_player(player)
				continue
		if float(player["burn_time"]) > 0.0 and float(player["burn_tick"]) == 0.0:
			player["hp"] = maxf(0.0, float(player["hp"]) - 6.0)
			player["stat_damage_taken"] = float(player.get("stat_damage_taken", 0.0)) + 6.0
			player["burn_tick"] = 0.65
			player["hurt_flash"] = maxf(float(player["hurt_flash"]), 0.45)
			_spawn_floating_text(Vector2(player["pos"]) + Vector2(randf_range(-10, 10), -26), "-6", Color("#ff8f33"), 14)
			_spawn_particles(Vector2(player["pos"]), Color("#ff7b24"), 6, 72.0, 0.42, 3.2, -55.0)
			_vibrate(device, 0.24, 0.12, 0.08)
			if float(player["hp"]) == 0.0:
				_knock_down_player(player)
				continue

		# Stunned player cannot move, attack, cast or dodge!
		if float(player.get("stun_time", 0.0)) > 0.0:
			player["is_moving"] = false
			continue

		var movement := _movement_for(device)
		player["is_moving"] = movement.length_squared() > 0.0
		if movement.length_squared() > 0.0:
			player["facing"] = movement
			player["walk_phase"] = float(player.get("walk_phase", 0.0)) + delta * 13.0
			var new_step := int(float(player["walk_phase"]) / PI)
			if new_step != int(player.get("step_index", 0)):
				player["step_index"] = new_step
				if new_step % 2 == 0:
					_play_footstep_sfx(Vector2(player["pos"]))
			var movement_speed := float(player["speed"])
			if float(player.get("stealth_time", 0.0)) > 0.0:
				movement_speed *= 1.35
			if float(player["buff_time"]) > 0.0:
				movement_speed *= 1.15
			if float(player["slow_time"]) > 0.0:
				movement_speed *= 0.55
			var next_position: Vector2 = Vector2(player["pos"]) + movement * movement_speed * delta
			if players.size() > 1:
				next_position = party_center + (next_position - party_center).limit_length(PARTY_TETHER_RADIUS)
			if world_gen.is_passable_terrain(next_position):
				player["pos"] = _resolve_destructible_collision(world_gen.resolve_building_collision(next_position, 15.0), 15.0)
			else:
				# Allow sliding along X or Y along riverbanks / cliffs
				var try_x := Vector2(next_position.x, Vector2(player["pos"]).y)
				var try_y := Vector2(Vector2(player["pos"]).x, next_position.y)
				if world_gen.is_passable_terrain(try_x):
					player["pos"] = _resolve_destructible_collision(world_gen.resolve_building_collision(try_x, 15.0), 15.0)
				elif world_gen.is_passable_terrain(try_y):
					player["pos"] = _resolve_destructible_collision(world_gen.resolve_building_collision(try_y, 15.0), 15.0)
		if float(player["hp"]) < float(player["max_hp"]) and world_gen.is_inside_town(Vector2(player["pos"])):
			player["hp"] = minf(float(player["max_hp"]), float(player["hp"]) + 3.0 * delta)

		_update_player_target(player)
		if _target_prev_just_pressed(device):
			_cycle_player_target(player, -1)
		if _target_next_just_pressed(device):
			_cycle_player_target(player, 1)
		_update_player_facing_to_target(player)
		if _action_held(device) and float(player["attack_cd"]) == 0.0:
			_player_attack(player)
		if _special_just_pressed(device):
			if float(player.get("special_cd", 0.0)) == 0.0:
				_use_special(player)
			else:
				_play_sfx("ui_error")
				_show_message("Speciale : %.1fs" % float(player["special_cd"]))
		if _ulti_just_pressed(device):
			_use_ulti(player)
		if _dash_just_pressed(device) and float(player["dash_cd"]) == 0.0:
			_dash(player, movement, party_center)
		if _interact_just_pressed(device):
			_interact(player)
		if _potion_just_pressed(device) and float(player["potion_cd"]) == 0.0:
			_use_potion(player)

	# Auto-collect chapter reliquary on walk-over so players never miss it
	for rel_key in ["chapter1_castle", "chapter2_throne"]:
		if dungeon_drops.has(rel_key):
			var rpos: Vector2 = dungeon_drops[rel_key]
			for p_chk in players:
				if not _is_player_dead(p_chk) and Vector2(p_chk["pos"]).distance_to(rpos) <= 46.0:
					_interact(p_chk)
					break

	# Tick Exit Portal and launch victory animation when any living hero steps inside
	if not chapter_exit_portal.is_empty():
		chapter_exit_portal["open_time"] = float(chapter_exit_portal.get("open_time", 0.0)) + delta
		if float(chapter_exit_portal["open_time"]) >= 0.45:
			var port_p: Vector2 = chapter_exit_portal["pos"]
			for p_pt in players:
				if not _is_player_dead(p_pt) and Vector2(p_pt["pos"]).distance_to(port_p) <= 54.0:
					_trigger_chapter_clear_sequence(int(chapter_exit_portal.get("chapter", 1)))
					return

	_check_checkpoints()
	if _all_players_dead() and wipe_timer <= 0.0:
		wipe_timer = 2.2
		_play_jingle("party_wipe")
		_vibrate_all(0.95, 1.0, 0.45)
		_show_message("TOUS LES HEROS SONT TOMBES !")
		return

	_update_hazard_zones(delta)
	_update_poison_pools(delta)
	_update_druid_zones(delta)
	_update_enemy_charges(delta)
	_update_enemy_projectiles(delta)
	_update_panic_events(delta)
	_update_player_projectiles(delta)
	_update_enemies(delta)
	_update_dying_enemies(delta)
	_update_turrets(delta)
	_update_barbarian_totems(delta)
	_update_traps(delta)
	_update_living_entities(delta)
	_update_story(delta)
	if current_chapter == 2:
		_update_chapter2_mechanics(delta)
	else:
		_check_chapter1_story(party_center.x)

	if _any_player_has_upgrades() and not _is_party_in_combat() and story_current.is_empty() and upgrade_modal_cooldown <= 0.0:
		out_of_combat_timer += delta
		if out_of_combat_timer >= 1.35:
			_open_level_up_modal()
			return
	else:
		out_of_combat_timer = 0.0

	# Continuous stream event (1 running monster per second from scenery gate!)
	if not stream_event.is_empty():
		stream_event["timer"] = float(stream_event["timer"]) - delta
		if float(stream_event["timer"]) <= 0.0 and int(stream_event["remaining"]) > 0:
			var sp: Vector2 = stream_event["spawn_point"]
			var s_offset := Vector2(randf_range(-20, 40), randf_range(-90, 90))
			var s_types := ["gobelin_horde", "bat", "loup", "spider", "squelette"]
			var stype: String = s_types[randi_range(0, s_types.size() - 1)]
			var se := _spawn_enemy_type(stype, sp + s_offset, str(stream_event["biome"]), true, sp + s_offset)
			se["event_tag"] = true
			stream_event["remaining"] = int(stream_event["remaining"]) - 1
			stream_event["timer"] = float(stream_event["interval"])
			if int(stream_event["remaining"]) <= 0:
				stream_event = {}

	# Track scripted 2-wave ambush event completion
	if not active_event.is_empty():
		var remaining := 0
		for e in enemies:
			if bool(e.get("event_tag", false)):
				remaining += 1
		active_event["enemy_count"] = remaining
		if remaining == 0:
			var wave2: Array = active_event.get("wave2_members", [])
			if int(active_event.get("wave", 1)) == 1 and not wave2.is_empty():
				var epos: Vector2 = active_event["pos"]
				var ebiome := str(active_event.get("biome", "plains"))
				for mi in range(wave2.size()):
					var ang := TAU * float(mi) / float(wave2.size())
					var e := _spawn_enemy_type(str(wave2[mi]), epos + Vector2(cos(ang), sin(ang)) * 78.0, ebiome, true)
					e["event_tag"] = true
				active_event["wave"] = 2
				active_event["enemy_count"] = wave2.size()
				_show_message("VAGUE 2 : Renforts de brigands !")
				queue_story("Garde Yvon", 4, ["Attention, des renforts arrivent !"], false)
				_add_visual_effect("ring", epos, epos, Color("#ff6b42"), 0.8, 220.0)
			else:
				active_event = {}
				_play_sfx("event_clear")
				queue_story("Garde Yvon", 4, ["Bravo ! La route est libre !", "Le chateau est tout droit a l'Est."], true)
				for pl in players:
					_award_xp(pl, 80)
					_heal_player(pl, 35.0)


func _movement_for(device: int) -> Vector2:
	if device == KEYBOARD_DEVICE:
		var movement := Vector2.ZERO
		movement.x = float(Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_key_pressed(KEY_LEFT))
		movement.y = float(Input.is_key_pressed(KEY_DOWN)) - float(Input.is_key_pressed(KEY_UP))
		return movement.normalized()

	var movement := Vector2(
		Input.get_joy_axis(device, JOY_AXIS_LEFT_X),
		Input.get_joy_axis(device, JOY_AXIS_LEFT_Y)
	)
	if movement.length() < 0.2:
		movement = Vector2.ZERO
		movement.x += float(Input.is_joy_button_pressed(device, JOY_BUTTON_DPAD_RIGHT))
		movement.x -= float(Input.is_joy_button_pressed(device, JOY_BUTTON_DPAD_LEFT))
		movement.y += float(Input.is_joy_button_pressed(device, JOY_BUTTON_DPAD_DOWN))
		movement.y -= float(Input.is_joy_button_pressed(device, JOY_BUTTON_DPAD_UP))
	return movement.limit_length(1.0)


func _action_held(device: int) -> bool:
	if device == KEYBOARD_DEVICE:
		return Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_J)
	return Input.is_joy_button_pressed(device, JOY_BUTTON_A)


func _action_just_pressed(device: int) -> bool:
	if device == KEYBOARD_DEVICE:
		return _key_just_pressed(KEY_SPACE) or _key_just_pressed(KEY_J)
	return _joy_just_pressed(device, JOY_BUTTON_A)


func _cycle_action_just_pressed(device: int, direction: int) -> bool:
	if device == KEYBOARD_DEVICE:
		return _key_just_pressed(KEY_A) if direction < 0 else _key_just_pressed(KEY_D)
	if direction < 0:
		return _joy_just_pressed(device, JOY_BUTTON_LEFT_SHOULDER)
	return _joy_just_pressed(device, JOY_BUTTON_RIGHT_SHOULDER)


func _special_just_pressed(device: int) -> bool:
	if device == KEYBOARD_DEVICE:
		return _key_just_pressed(KEY_E) or _key_just_pressed(KEY_K) or _key_just_pressed(KEY_A)
	return _joy_just_pressed(device, JOY_BUTTON_X)


func _ulti_just_pressed(device: int) -> bool:
	if device == KEYBOARD_DEVICE:
		return _key_just_pressed(KEY_R) or _key_just_pressed(KEY_L) or _key_just_pressed(KEY_D)
	return _joy_just_pressed(device, JOY_BUTTON_Y)


func _dash_just_pressed(device: int) -> bool:
	if device == KEYBOARD_DEVICE:
		return _key_just_pressed(KEY_SHIFT)
	return _joy_just_pressed(device, JOY_BUTTON_B)


func _interact_just_pressed(device: int) -> bool:
	if device == KEYBOARD_DEVICE:
		return _key_just_pressed(KEY_ENTER) or _key_just_pressed(KEY_KP_ENTER)
	return _joy_just_pressed(device, JOY_BUTTON_RIGHT_SHOULDER)


func _potion_just_pressed(device: int) -> bool:
	if device == KEYBOARD_DEVICE:
		return _key_just_pressed(KEY_H)
	return joy_trigger_just.get("%d:R2" % device, false)


func _target_prev_just_pressed(device: int) -> bool:
	if device == KEYBOARD_DEVICE:
		return _key_just_pressed(KEY_Q)
	return _joy_just_pressed(device, JOY_BUTTON_LEFT_SHOULDER)


func _target_next_just_pressed(device: int) -> bool:
	if device == KEYBOARD_DEVICE:
		return _key_just_pressed(KEY_TAB)
	return joy_trigger_just.get("%d:L2" % device, false)


func _handle_upgrade_choice(player: Dictionary) -> bool:
	var choice := 0
	var device := int(player["device"])
	if device == KEYBOARD_DEVICE:
		if _key_just_pressed(KEY_1) or _key_just_pressed(KEY_KP_1):
			choice = 1
		elif _key_just_pressed(KEY_2) or _key_just_pressed(KEY_KP_2):
			choice = 2
		elif _key_just_pressed(KEY_3) or _key_just_pressed(KEY_KP_3):
			choice = 3
	else:
		if _joy_just_pressed(device, JOY_BUTTON_A) or _joy_just_pressed(device, JOY_BUTTON_DPAD_LEFT):
			choice = 1
		elif _joy_just_pressed(device, JOY_BUTTON_B) or _joy_just_pressed(device, JOY_BUTTON_DPAD_UP):
			choice = 2
		elif _joy_just_pressed(device, JOY_BUTTON_Y) or _joy_just_pressed(device, JOY_BUTTON_DPAD_RIGHT):
			choice = 3
	if choice == 1:
		player["damage"] = float(player["damage"]) * 1.18
		player["attack_speed"] = maxf(0.18, float(player.get("attack_speed", 0.42)) * 0.90)
		player["speed"] = float(player.get("speed", 200.0)) + 10.0
		player["atk_upgrades"] = int(player.get("atk_upgrades", 0)) + 1
		_spawn_floating_text(Vector2(player["pos"]) + Vector2(0, -40), "+FURIE !", Color("#ff9b7a"), 16)
		_consume_upgrade_choice(player)
		return true
	elif choice == 2:
		player["magic_power"] = float(player.get("magic_power", 1.0)) + 0.22
		player["skill_power"] = float(player["magic_power"])
		player["skill_rank"] = int(player["skill_rank"]) + 1
		player["mag_upgrades"] = int(player.get("mag_upgrades", 0)) + 1
		_spawn_floating_text(Vector2(player["pos"]) + Vector2(0, -40), "+MAITRISE !", Color("#b89bff"), 16)
		_consume_upgrade_choice(player)
		return true
	elif choice == 3:
		player["armor"] = minf(0.75, float(player["armor"]) + 0.08)
		player["max_hp"] = float(player["max_hp"]) + 25.0
		player["hp"] = minf(float(player["max_hp"]), float(player["hp"]) + 25.0)
		player["arm_upgrades"] = int(player.get("arm_upgrades", 0)) + 1
		_spawn_floating_text(Vector2(player["pos"]) + Vector2(0, -40), "+BASTION !", Color("#8ee0a0"), 16)
		_consume_upgrade_choice(player)
		return true
	return false


func _consume_upgrade_choice(player: Dictionary) -> void:
	player["upgrade_choices"] = maxi(0, int(player["upgrade_choices"]) - 1)
	player["upgrade_pending"] = int(player["upgrade_choices"]) > 0


func _selected_action(player: Dictionary) -> Dictionary:
	var actions: Array = CLASS_ACTIONS[int(player["class_id"])]
	var index := posmod(int(player["action_index"]), actions.size())
	return actions[index]


func _cycle_action(player: Dictionary, direction: int) -> void:
	var actions: Array = CLASS_ACTIONS[int(player["class_id"])]
	player["action_index"] = posmod(int(player["action_index"]) + direction, actions.size())
	_show_message("Action : %s" % actions[int(player["action_index"])]["name"])


func _hold_block(player: Dictionary, delta: float) -> void:
	player["guard_time"] = 0.12
	player["block_threat_timer"] = float(player["block_threat_timer"]) - delta
	if float(player["block_threat_timer"]) > 0.0:
		return
	player["block_threat_timer"] = 0.2
	var device := int(player["device"])
	for enemy in enemies:
		if Vector2(enemy["pos"]).distance_to(Vector2(player["pos"])) > 260.0:
			continue
		enemy["taunt_device"] = device
		enemy["taunt_time"] = 0.25
		var threat: Dictionary = enemy["aggro"]
		threat[device] = float(threat.get(device, 0.0)) + 8.0


func _use_potion(player: Dictionary) -> void:
	if float(player["hp"]) >= float(player["max_hp"]):
		_play_sfx("ui_error")
		_show_message("Tes PV sont deja au maximum")
		return
	player["hp"] = minf(float(player["max_hp"]), float(player["hp"]) + 35.0)
	player["potion_cd"] = 24.0
	_play_sfx("potion_drink")
	var position: Vector2 = player["pos"]
	_add_visual_effect("ring", position, position, Color("#79da85"), 0.45, 95.0)
	_spawn_particles(position, Color("#79da85"), 12, 85.0, 0.65, 3.8, -50.0)
	_spawn_floating_text(position + Vector2(0, -28), "+35", Color("#7dff8c"), 16)
	_show_message("Potion : +35 PV")


func _player_attack(player: Dictionary) -> void:
	var target_index := _get_player_target_index(player, float(player["attack_range"]))
	player["attack_cd"] = float(player.get("attack_speed", 0.42))
	player["attack_anim"] = 1.0
	var class_id := int(player["class_id"])
	var color: Color = CLASSES[class_id]["color"]
	var player_pos: Vector2 = player["pos"]
	var broke_stealth := false
	if float(player.get("stealth_time", 0.0)) > 0.0:
		player["stealth_time"] = 0.0
		player["active_spell_label"] = ""
		player["active_spell_time"] = 0.0
		broke_stealth = true
	var crate_idx := _nearest_destructible_index(player_pos, maxf(float(player["attack_range"]), 95.0))
	var hit_crate := crate_idx != -1 and (target_index == -1 or (player_pos.distance_to(Vector2(destructibles[crate_idx]["pos"])) <= 130.0 and player_pos.distance_to(Vector2(destructibles[crate_idx]["pos"])) < player_pos.distance_to(Vector2(enemies[target_index]["pos"]))))
	if hit_crate:
		var cp: Vector2 = destructibles[crate_idx]["pos"]
		if (cp - player_pos).length_squared() > 1.0:
			player["facing"] = (cp - player_pos).normalized()
		var c_fx := "projectile" if float(player["attack_range"]) > 150.0 else "slash"
		_add_visual_effect(c_fx, player_pos, cp, color, 0.16, 20.0)
		_play_class_attack_sfx(class_id)
		_damage_destructible(crate_idx, float(player["damage"]), player)
		return
	if target_index == -1:
		# If standing right next to a signpost or reliquary with no enemy nearby, let Action read/loot!
		if _try_context_interact(player):
			return
		var reach := 40.0 if float(player["attack_range"]) <= 150.0 else 90.0
		var finish: Vector2 = player_pos + Vector2(player["facing"]) * reach
		var effect_kind := "projectile" if float(player["attack_range"]) > 150.0 else "slash"
		_add_visual_effect(effect_kind, player_pos, finish, color, 0.16, 20.0)
		_play_class_attack_sfx(class_id)
		return
	var multiplier := 1.0
	if float(player["buff_time"]) > 0.0:
		multiplier = 1.35
		player["attack_cd"] = float(player.get("attack_speed", 0.42)) * 0.85
	_play_class_attack_sfx(class_id)
	if broke_stealth:
		multiplier *= 2.2 # Ambush crit out of stealth!
		_play_sfx("crit_hit")
		_spawn_floating_text(Vector2(enemies[target_index]["pos"]) + Vector2(0, -42), "CRITIQUE !", Color("#e58eff"), 18)
		hitstop_timer = maxf(hitstop_timer, 0.04)
		_vibrate(int(player["device"]), 0.55, 0.35, 0.14)
		if class_id == 2:
			_heal_player(player, 18.0 * float(player.get("magic_power", 1.0)), player)
	else:
		_vibrate(int(player["device"]), 0.22, 0.08, 0.07)
	var enemy_pos: Vector2 = enemies[target_index]["pos"]
	if (enemy_pos - player_pos).length_squared() > 1.0:
		player["facing"] = (enemy_pos - player_pos).normalized()
	var effect_kind := "projectile" if float(player["attack_range"]) > 150.0 else "slash"
	_add_visual_effect(effect_kind, player_pos, enemy_pos, color, 0.16, 20.0)
	_add_visual_effect("ring", enemy_pos, enemy_pos, color, 0.18, 24.0)
	_spawn_particles(enemy_pos, color, 6, 95.0, 0.32, 3.0)
	_damage_enemy(enemies[target_index], float(player["damage"]) * multiplier, player)
	if class_id == 3:
		var hits_p := int(player.get("attack_hit_count", 0)) + 1
		player["attack_hit_count"] = hits_p
		if hits_p % 3 == 0:
			var h_ally := _lowest_health_ally()
			if not h_ally.is_empty():
				_add_visual_effect("priest_link", enemy_pos, Vector2(h_ally["pos"]), Color("#fff09c"), 0.38, 16.0)
				_heal_player(h_ally, 14.0 * float(player.get("magic_power", 1.0)), player)
				_charge_ulti(player, 6.0)


func _apply_bleed(enemy: Dictionary, power: float, owner_device: int) -> void:
	var stacks := mini(10, int(enemy.get("bleed_stacks", 0)) + 1)
	enemy["bleed_stacks"] = stacks
	enemy["bleed_time"] = 5.0
	enemy["bleed_tick"] = minf(float(enemy.get("bleed_tick", 0.5)), 0.5)
	enemy["bleed_power"] = maxf(float(enemy.get("bleed_power", 0.0)), power)
	enemy["bleed_owner"] = owner_device
	_spawn_particles(Vector2(enemy["pos"]), Color("#e83547"), 5, 65.0, 0.4, 2.8)


func _directional_aim_dir(player: Dictionary, max_dist: float) -> Vector2:
	var ppos: Vector2 = player["pos"]
	var facing: Vector2 = Vector2(player.get("facing", Vector2.RIGHT))
	if facing.length_squared() < 0.0001:
		facing = Vector2.RIGHT
	else:
		facing = facing.normalized()
	# Priority 1: explicit locked target within range
	var locked_idx := _find_enemy_index_by_id(int(player.get("target_enemy_id", -1)))
	if locked_idx != -1 and float(enemies[locked_idx]["hp"]) > 0.0:
		var lp: Vector2 = enemies[locked_idx]["pos"]
		if ppos.distance_to(lp) <= max_dist and lp.distance_to(ppos) > 1.0:
			return (lp - ppos).normalized()
	# Priority 2: nearest alive enemy in front cone (dot > 0.25) so shots never snap 180 deg backward
	var best_dir := Vector2.ZERO
	var best_dist := max_dist
	for enemy in enemies:
		if float(enemy["hp"]) <= 0.0:
			continue
		var ep: Vector2 = enemy["pos"]
		var diff := ep - ppos
		var dist := diff.length()
		if dist > 1.0 and dist <= best_dist:
			var ndir := diff / dist
			if ndir.dot(facing) > 0.25:
				best_dist = dist
				best_dir = ndir
	if best_dir != Vector2.ZERO:
		return best_dir
	# Priority 3: free aim along current facing
	return facing


func _use_special(player: Dictionary) -> void:
	var class_id := int(player["class_id"])
	var cdata: Dictionary = CLASSES[class_id]
	var cost := float(cdata["special_cost"])
	if cost > 0.0 and float(player["resource"]) < cost:
		_play_sfx("ui_error")
		_show_message("Ulti : %d%%" % int(round(float(player["resource"]))))
		return
	if cost > 0.0:
		player["resource"] = float(player["resource"]) - cost
	var cd_mult := maxf(0.60, 1.0 - float(player.get("mag_upgrades", 0)) * 0.08)
	player["special_cd"] = float(cdata["special_cd"]) * cd_mult
	player["attack_anim"] = 1.0
	player["cast_pop"] = 0.65
	if float(player.get("stealth_time", 0.0)) > 0.0:
		player["stealth_time"] = 0.0
	var ppos: Vector2 = player["pos"]
	var power := float(player.get("magic_power", 1.0))
	var color: Color = cdata["color"]
	_vibrate(int(player["device"]), 0.45, 0.25, 0.14)

	match class_id:
		0: # Archer: Flèche perforante en ligne droite
			_play_sfx("skill_pierce_arrow")
			var dir := _directional_aim_dir(player, 440.0)
			player["facing"] = dir
			_spawn_player_projectile(
				"pierce_arrow",
				ppos + dir * 14.0,
				dir,
				760.0,
				0.65,
				float(player["damage"]) * 1.45 * power,
				24.0,
				int(player["device"]),
				{"pierce_left": -1, "knockback": 170.0, "color": Color("#88ff9c"), "power": power, "allow_combo": true}
			)
			_spawn_particles(ppos + dir * 16.0, Color("#b8ffbe"), 8, 110.0, 0.28, 3.0)
			_spawn_floating_text(ppos + Vector2(0, -48), "PERFORANTE !", Color("#9effa8"), 13)
			camera_shake = maxf(camera_shake, 2.8)
		1: # Mage: Boule de feu explosive
			_play_sfx("skill_fireball_cast")
			var dir := _directional_aim_dir(player, 400.0)
			player["facing"] = dir
			_spawn_player_projectile(
				"fireball",
				ppos + dir * 16.0,
				dir,
				520.0,
				0.78,
				float(player["damage"]) * 1.65 * power,
				22.0,
				int(player["device"]),
				{"pierce_left": 1, "splash_radius": 110.0 * sqrt(power), "apply_burn": 4.0, "knockback": 200.0, "color": Color("#ff7b24"), "power": power, "allow_combo": true}
			)
			_spawn_particles(ppos + dir * 18.0, Color("#ff9c42"), 10, 120.0, 0.32, 3.4)
			_spawn_floating_text(ppos + Vector2(0, -48), "BOULE DE FEU !", Color("#ffae52"), 13)
			camera_shake = maxf(camera_shake, 3.2)
		2: # Assassin: Entaille (saignement stackable max 10x!)
			_play_sfx("skill_bleed_slash")
			var idx := _get_player_target_index(player, 130.0)
			if idx != -1:
				var ep: Vector2 = enemies[idx]["pos"]
				if (ep - ppos).length_squared() > 1.0:
					player["facing"] = (ep - ppos).normalized()
				_add_visual_effect("cross_slash", ep, ep, Color("#ff3b52"), 0.34, 48.0)
				_damage_enemy(enemies[idx], float(player["damage"]) * 1.15 * power, player, true)
				_apply_bleed(enemies[idx], power, int(player["device"]))
				_spawn_floating_text(ep + Vector2(0, -44), "SAIGNE x%d !" % int(enemies[idx].get("bleed_stacks", 1)), Color("#ff6878"), 14)
				camera_shake = maxf(camera_shake, 3.2)
			else:
				var fp := ppos + Vector2(player["facing"]).normalized() * 58.0
				_add_visual_effect("cross_slash", fp, fp, Color("#ff3b52"), 0.28, 38.0)
				_damage_destructibles_near(fp, 72.0, float(player["damage"]) * 1.15 * power, player)
		3: # Prêtre: Lumière apaisante + onde dorée explosive autour de la cible soignée
			_play_sfx("skill_heal")
			var target := _lowest_health_ally()
			var tp: Vector2 = target["pos"]
			_add_visual_effect("heal_beam", tp, tp, Color("#fff2a8"), 0.55, 62.0)
			_spawn_particles(tp, Color("#ffe885"), 14, 90.0, 0.65, 3.6, -65.0)
			_spawn_floating_text(tp + Vector2(0, -52), "LUMIERE !", Color("#fff5b8"), 14)
			_heal_player(target, 22.0 * power, player)
			target["hot_time"] = maxf(float(target["hot_time"]), 3.5)
			target["hot_tick"] = 0.5
			target["hot_owner"] = int(player["device"])
			if float(target.get("poison_time", 0.0)) > 0.0 or float(target.get("burn_time", 0.0)) > 0.0 or float(target.get("stun_time", 0.0)) > 0.0:
				target["poison_time"] = 0.0
				target["burn_time"] = 0.0
				target["stun_time"] = 0.0
				_charge_ulti(player, 10.0)
				_spawn_floating_text(tp + Vector2(0, -34), "PURIFIE !", Color("#b8fff0"), 14)
			var wave_r := 128.0 * sqrt(power)
			_add_visual_effect("ring", tp, tp, Color("#ffe885"), 0.42, wave_r)
			_spawn_particles(tp, Color("#fff2a8"), 12, 140.0, 0.42, 3.4)
			for enemy in enemies:
				var ep_w: Vector2 = enemy["pos"]
				if float(enemy["hp"]) > 0.0 and ep_w.distance_to(tp) <= wave_r:
					_damage_enemy(enemy, float(player["damage"]) * 1.45 * power, player)
					if not bool(enemy.get("boss", false)):
						var out_w := (ep_w - tp).normalized() if ep_w.distance_to(tp) > 1.0 else Vector2.RIGHT
						enemy["knockback_vel"] = out_w * 150.0
		4: # Ingénieur: Mine explosive (max 3 actives)
			_play_sfx("skill_mine_drop")
			if traps.size() >= 3:
				traps.remove_at(0)
			traps.append({
				"pos": ppos,
				"owner": int(player["device"]),
				"life": 28.0,
				"power": power,
				"detect_radius": 78.0,
				"blast_radius": 122.0,
				"pulse_phase": 0.0,
			})
			_add_visual_effect("trap_drop", ppos, ppos, Color("#ffae42"), 0.45, 78.0)
			_spawn_particles(ppos, Color("#ffe085"), 12, 110.0, 0.4, 3.4)
			_spawn_floating_text(ppos + Vector2(0, -48), "MINE POSEE !", Color("#ffd87a"), 13)
		5: # Druide: Ronces (burst AoE + jardin de ronces persistant qui ralentit & soigne!)
			_play_sfx("skill_vines")
			var radius := 155.0 * sqrt(power)
			_add_visual_effect("vine_burst", ppos, ppos, Color("#56cf6d"), 0.5, radius)
			_spawn_particles(ppos, Color("#73e888"), 16, 130.0, 0.5, 3.8)
			_spawn_floating_text(ppos + Vector2(0, -48), "RONCES !", Color("#8ff59f"), 13)
			var d_slowed := 0
			for enemy in enemies:
				if not _is_enemy_entering(enemy) and Vector2(enemy["pos"]).distance_to(ppos) <= radius:
					_damage_enemy(enemy, float(player["damage"]) * 0.85 * power, player)
					enemy["slow_time"] = maxf(float(enemy["slow_time"]), 3.0 * sqrt(power))
					d_slowed += 1
			if d_slowed > 0:
				_charge_ulti(player, minf(18.0, float(d_slowed) * 4.5))
			var dev_d := int(player["device"])
			var owned_dz := 0
			var oldest_dz := -1
			for zi in range(druid_zones.size()):
				if int(druid_zones[zi].get("owner", -999)) == dev_d:
					owned_dz += 1
					if oldest_dz == -1:
						oldest_dz = zi
			if owned_dz >= 2 and oldest_dz != -1:
				druid_zones.remove_at(oldest_dz)
			druid_zones.append({
				"pos": ppos,
				"owner": dev_d,
				"life": 3.5,
				"max_life": 3.5,
				"radius": radius,
				"tick": 0.65,
				"power": power,
			})
		6: # Guerrier: Coup de bouclier (taunt court + garde)
			_play_sfx("skill_shield_bash")
			player["guard_time"] = maxf(float(player["guard_time"]), 2.2)
			player["active_spell_label"] = "Garde"
			player["active_spell_time"] = 2.2
			var f_end := ppos + Vector2(player["facing"]).normalized() * 125.0
			_add_visual_effect("shield_bash", ppos, f_end, Color("#9adfff"), 0.36, 95.0)
			_spawn_particles(ppos + Vector2(player["facing"]).normalized() * 60.0, Color("#c2eeff"), 12, 120.0, 0.4, 3.6)
			_spawn_floating_text(ppos + Vector2(0, -50), "GARDE !", Color("#a9e2ff"), 14)
			camera_shake = maxf(camera_shake, 3.5)
			_apply_taunt(player, 2.4 * sqrt(power))
			for enemy in enemies:
				if not _is_enemy_entering(enemy) and Vector2(enemy["pos"]).distance_to(ppos) <= 130.0:
					_damage_enemy(enemy, float(player["damage"]) * 1.1 * power, player)
		7: # Paladin: Jugement (dégâts + petit soin allié)
			_play_sfx("skill_judgement")
			var idx := _get_player_target_index(player, 150.0)
			var jp: Vector2 = Vector2(enemies[idx]["pos"]) if idx != -1 else ppos + Vector2(player["facing"]).normalized() * 75.0
			if idx != -1 and (jp - ppos).length_squared() > 1.0:
				player["facing"] = (jp - ppos).normalized()
			_add_visual_effect("holy_hammer", jp, jp, Color("#ffe885"), 0.45, 92.0)
			_spawn_particles(jp, Color("#fff2ab"), 14, 130.0, 0.5, 4.0)
			_spawn_floating_text(jp + Vector2(0, -54), "JUGEMENT !", Color("#fff0a8"), 14)
			camera_shake = maxf(camera_shake, 4.0)
			if idx != -1:
				_damage_enemy(enemies[idx], float(player["damage"]) * 1.3 * power, player)
				_apply_taunt(player, 2.2)
			_damage_destructibles_near(jp, 92.0, float(player["damage"]) * 1.3 * power, player)
			_heal_player(_lowest_health_ally(), 16.0 * power, player)
		8: # Barbare: Totem de Guerre (prend l'aggro, soigne par les degats dans sa zone!)
			_play_sfx("skill_whirlwind")
			var totem := _spawn_barbarian_totem(player, false)
			var tpos: Vector2 = totem["pos"]
			_add_visual_effect("ring", tpos, tpos, Color("#ff6b42"), 0.55, float(totem["radius"]))
			_spawn_particles(tpos, Color("#ff8a42"), 18, 150.0, 0.52, 4.2)
			_spawn_floating_text(tpos + Vector2(0, -56), "TOTEM DE GUERRE !", Color("#ffae66"), 15)
			camera_shake = maxf(camera_shake, 4.2)


func _use_ulti(player: Dictionary) -> void:
	var class_id := int(player["class_id"])
	var cdata: Dictionary = CLASSES[class_id]
	var cost := float(cdata["ulti_cost"])
	if float(player["resource"]) < cost:
		_play_sfx("ui_error")
		_show_message("Ulti : %d%%" % int(round(float(player["resource"]))))
		return
	player["resource"] = maxf(0.0, float(player["resource"]) - cost)
	player["ulti_cd"] = float(cdata["ulti_cd"])
	player["attack_anim"] = 1.0
	player["cast_pop"] = 1.0
	var ppos: Vector2 = player["pos"]
	var power := float(player.get("magic_power", 1.0))
	var color: Color = cdata["color"]
	_vibrate(int(player["device"]), 0.45, 0.25, 0.14)
	_add_visual_effect("ring", ppos, ppos, color, 0.6, 235.0)
	_spawn_particles(ppos, color, 24, 210.0, 0.72, 4.8)
	hitstop_timer = maxf(hitstop_timer, 0.04)
	_vibrate(int(player["device"]), 0.75, 0.70, 0.32)
	_show_message("ULTI : %s !" % str(cdata["ulti_name"]))

	match class_id:
		0: # Archer: Salve de flèches en cône dans la direction
			_play_sfx("ulti_arrow_cone")
			var dir := _directional_aim_dir(player, 420.0)
			player["facing"] = dir
			var base_angle := dir.angle()
			var half_cone := 0.59 # ~68° total cone
			_add_visual_effect("arrow_cone", ppos, ppos + dir * 360.0, Color("#7eff92"), 0.45, 360.0)
			_spawn_floating_text(ppos + Vector2(0, -58), "SALVE EN CONE !", Color("#9effaa"), 19)
			camera_shake = maxf(camera_shake, 6.5)
			for wi in range(8):
				var frac := -1.0 + 2.0 * (float(wi) / 7.0)
				var a_dir := Vector2.from_angle(base_angle + frac * half_cone)
				_spawn_player_projectile(
					"cone_arrow",
					ppos + a_dir * 16.0,
					a_dir,
					690.0,
					0.56,
					float(player["damage"]) * 1.25 * power,
					18.0,
					int(player["device"]),
					{"pierce_left": 2, "apply_slow": 2.6, "knockback": 135.0, "color": Color("#9effaa"), "power": power, "allow_combo": true}
				)
			for wi2 in range(7):
				var frac2 := -1.0 + 2.0 * ((float(wi2) + 0.5) / 7.0)
				var a_dir2 := Vector2.from_angle(base_angle + frac2 * half_cone)
				_spawn_player_projectile(
					"cone_arrow",
					ppos + a_dir2 * 10.0,
					a_dir2,
					540.0,
					0.68,
					float(player["damage"]) * 1.25 * power,
					18.0,
					int(player["device"]),
					{"pierce_left": 2, "apply_slow": 2.6, "knockback": 135.0, "color": Color("#7eff92"), "power": power, "allow_combo": true}
				)
		1: # Mage: Grande AOE / Nova arcanique cataclysmique + petit bouclier arcanique
			_play_sfx("ulti_arcane_nova")
			var radius := 285.0 * sqrt(power)
			_grant_shield(player, 26.0 * power, player)
			_add_visual_effect("arcane_nova", ppos, ppos, Color("#88a8ff"), 0.78, radius)
			_add_visual_effect("explosion", ppos, ppos, Color("#ff7b33"), 0.58, radius * 0.78)
			_spawn_floating_text(ppos + Vector2(0, -58), "NOVA ARCANIQUE !", Color("#a8c8ff"), 19)
			screen_flash_color = Color(0.55, 0.75, 1.0)
			screen_flash_alpha = maxf(screen_flash_alpha, 0.24)
			camera_shake = maxf(camera_shake, 9.0)
			var dev_m := int(player["device"])
			for enemy in enemies:
				if _is_enemy_entering(enemy):
					continue
				var ep: Vector2 = enemy["pos"]
				if ep.distance_to(ppos) <= radius:
					_damage_enemy(enemy, float(player["damage"]) * 3.1 * power, player, true, 0.0)
					enemy["stun_time"] = maxf(float(enemy["stun_time"]), 1.4 * sqrt(power))
					_apply_enemy_burn(enemy, 3.5, power, dev_m)
					if not bool(enemy.get("boss", false)):
						var out_dir := (ep - ppos).normalized() if ep.distance_to(ppos) > 1.0 else Vector2.RIGHT
						enemy["knockback_vel"] = out_dir * 260.0
			_damage_destructibles_near(ppos, radius, float(player["damage"]) * 3.1 * power, player)
		2: # Assassin: Disparition (perd aggro, intouchable sauf AoE, brise à l'attaque)
			_play_sfx("ulti_stealth")
			var dur := 3.5 + power * 0.8
			player["stealth_time"] = dur
			player["active_spell_label"] = "Furtif"
			player["active_spell_time"] = dur
			_add_visual_effect("smoke_bomb", ppos, ppos, Color("#b86bff"), 0.65, 130.0)
			_spawn_floating_text(ppos + Vector2(0, -58), "INVISIBLE !", Color("#e5a8ff"), 18)
			camera_shake = maxf(camera_shake, 4.5)
			var device := int(player["device"])
			for enemy in enemies:
				var threat: Dictionary = enemy["aggro"]
				threat.erase(device)
				if int(enemy["taunt_device"]) == device:
					enemy["taunt_time"] = 0.0
					enemy["taunt_device"] = -999
			_spawn_particles(ppos, Color("#c46eff"), 24, 130.0, 0.75, 4.8)
		3: # Prêtre: Sanctuaire sacré (+50% réanimation des alliés à terre!)
			_play_sfx("ulti_sanctuary")
			_add_visual_effect("sanctuary_dome", ppos, ppos, Color("#ffe885"), 0.9, 260.0)
			_spawn_floating_text(ppos + Vector2(0, -58), "SANCTUAIRE !", Color("#fff4b3"), 19)
			camera_shake = maxf(camera_shake, 5.0)
			for ally in players:
				if _is_player_dead(ally):
					var ap_d: Vector2 = ally["pos"]
					ally["revive_progress"] = float(ally.get("revive_progress", 0.0)) + 2.5
					_add_visual_effect("priest_link", ppos, ap_d, Color("#fff4a8"), 0.75, 22.0)
					if float(ally["revive_progress"]) >= 5.0:
						ally["downed"] = false
						ally["respawn_time"] = 0.0
						ally["revive_progress"] = 0.0
						ally["hp"] = float(ally["max_hp"]) * 0.65
						ally["guard_time"] = 1.5
						ally["poison_time"] = 0.0
						ally["burn_time"] = 0.0
						ally["stun_time"] = 0.0
						ally["wound_time"] = 0.0
						ally["slow_time"] = 0.0
						_add_visual_effect("heal_beam", ap_d, ap_d, Color("#8cf59f"), 0.7, 70.0)
						_spawn_floating_text(ap_d + Vector2(0, -44), "REANIME !", Color("#8cf59f"), 18)
						_play_sfx("player_revive")
						_vibrate(int(ally["device"]), 0.5, 0.4, 0.25)
					else:
						_spawn_floating_text(ap_d + Vector2(0, -56), "MIRACLE +50% !", Color("#fff4a8"), 16)
					continue
				_heal_player(ally, 52.0 * power, player)
				_grant_shield(ally, 38.0 * power, player)
				ally["wound_time"] = 0.0
				ally["poison_time"] = 0.0
				ally["burn_time"] = 0.0
				ally["stun_time"] = 0.0
				ally["slow_time"] = 0.0
				ally["hot_time"] = maxf(float(ally["hot_time"]), 6.0)
			for enemy in enemies:
				if not _is_enemy_entering(enemy) and Vector2(enemy["pos"]).distance_to(ppos) <= 210.0:
					enemy["stun_time"] = maxf(float(enemy["stun_time"]), 1.6)
			player["active_spell_label"] = "Sanctuaire"
			player["active_spell_time"] = 6.0
		4: # Ingénieur: Méga-Tourelle (max 2, la 3e fait exploser la plus ancienne!)
			_play_sfx("ulti_turret_deploy")
			var dev_e := int(player["device"])
			var owned_t := 0
			var oldest_t := -1
			for ti in range(turrets.size()):
				if int(turrets[ti].get("owner", -999)) == dev_e:
					owned_t += 1
					if oldest_t == -1:
						oldest_t = ti
			if owned_t >= 2 and oldest_t != -1:
				var old_pos: Vector2 = turrets[oldest_t]["pos"]
				turrets.remove_at(oldest_t)
				var det_r := 140.0
				_add_visual_effect("explosion2", old_pos, old_pos, Color("#ff8c38"), 0.62, det_r)
				_play_sfx("explosion_mine")
				_spawn_particles(old_pos, Color("#ffaa44"), 22, 190.0, 0.55, 4.4)
				_spawn_floating_text(old_pos + Vector2(0, -48), "DETONATION !", Color("#ffae52"), 17)
				camera_shake = maxf(camera_shake, 7.5)
				for e_det in enemies:
					var ep_d: Vector2 = e_det["pos"]
					if float(e_det["hp"]) > 0.0 and ep_d.distance_to(old_pos) <= det_r:
						_damage_enemy(e_det, 55.0 * power, player, false, 0.0)
						e_det["stun_time"] = maxf(float(e_det["stun_time"]), 0.9)
			turrets.append({
				"pos": ppos,
				"owner": dev_e,
				"life": 16.0 * sqrt(power),
				"cooldown": 0.0,
				"power": power,
				"mega": true,
				"aura_radius": 155.0,
				"aura_tick": 1.2,
			})
			_add_visual_effect("turret_deploy", ppos, ppos, Color("#ffd06b"), 0.65, 155.0)
			_spawn_floating_text(ppos + Vector2(0, -58), "MEGA-TOURELLE !", Color("#ffd87a"), 18)
			camera_shake = maxf(camera_shake, 6.0)
			player["active_spell_label"] = "Tourelle"
			player["active_spell_time"] = 16.0 * sqrt(power)
		5: # Druide: Fureur sylvestre
			_play_sfx("ulti_forest_fury")
			var dur := 8.0 * sqrt(power)
			_add_visual_effect("forest_fury", ppos, ppos, Color("#68f085"), 0.85, 320.0)
			_spawn_floating_text(ppos + Vector2(0, -58), "FUREUR SYLVESTRE !", Color("#9cffad"), 18)
			camera_shake = maxf(camera_shake, 6.0)
			for ally in players:
				if Vector2(ally["pos"]).distance_to(ppos) <= 340.0:
					ally["buff_time"] = maxf(float(ally["buff_time"]), dur)
					ally["active_spell_label"] = "Vigueur"
					ally["active_spell_time"] = dur
			for enemy in enemies:
				if not _is_enemy_entering(enemy) and Vector2(enemy["pos"]).distance_to(ppos) <= 320.0:
					enemy["slow_time"] = maxf(float(enemy["slow_time"]), 5.0)
					enemy["stun_time"] = maxf(float(enemy["stun_time"]), 1.8)
		6: # Guerrier: Cri du bastion
			_play_sfx("ulti_bastion")
			_apply_taunt(player, 5.5)
			player["guard_time"] = 5.5
			_grant_shield(player, 55.0 * power, player)
			player["active_spell_label"] = "Bastion"
			player["active_spell_time"] = 5.5
			_add_visual_effect("bastion_roar", ppos, ppos, Color("#a9e2ff"), 0.72, 260.0)
			_spawn_floating_text(ppos + Vector2(0, -58), "CRI DU BASTION !", Color("#c2ecff"), 19)
			camera_shake = maxf(camera_shake, 7.5)
			for enemy in enemies:
				if not _is_enemy_entering(enemy) and Vector2(enemy["pos"]).distance_to(ppos) <= 260.0:
					enemy["stun_time"] = maxf(float(enemy["stun_time"]), 1.1)
		7: # Paladin: Égide divine (aura dorée visible 230px)
			_play_sfx("ulti_aegis")
			_apply_taunt(player, 5.0)
			player["guard_time"] = 5.0
			var aegis_r := 230.0
			_add_visual_effect("divine_aegis", ppos, ppos, Color("#ffe885"), 0.85, aegis_r)
			_spawn_floating_text(ppos + Vector2(0, -58), "EGIDE DIVINE !", Color("#fff5b8"), 19)
			camera_shake = maxf(camera_shake, 6.5)
			for ally in players:
				if ally == player or Vector2(ally["pos"]).distance_to(ppos) <= aegis_r:
					_heal_player(ally, 28.0 * power, player)
					_grant_shield(ally, 36.0 * power, player)
			player["active_spell_label"] = "Egide"
			player["active_spell_time"] = 5.0
		8: # Barbare: Rage Totemique (surcharge le Totem + provocation + rage!)
			_play_sfx("ulti_berserk")
			_play_sfx("explosion_fireball")
			var dur := 7.0 * sqrt(power)
			var dev_b := int(player["device"])
			var active_totem: Dictionary = {}
			for t_item in barbarian_totems:
				if int(t_item.get("owner", -999)) == dev_b and float(t_item.get("hp", 0.0)) > 0.0:
					active_totem = t_item
					break
			if active_totem.is_empty():
				active_totem = _spawn_barbarian_totem(player, true)
			else:
				active_totem["hp"] = float(active_totem["max_hp"])
				active_totem["shield"] = float(active_totem.get("shield", 0.0)) + 60.0 * power
				active_totem["life"] = float(active_totem.get("max_life", 22.0))
				active_totem["feed_flash"] = 1.0
				_taunt_enemies_to_totem(active_totem, 380.0, 5.0, false)
			var tp_b: Vector2 = active_totem["pos"]
			player["buff_time"] = maxf(float(player["buff_time"]), dur)
			player["guard_time"] = maxf(float(player["guard_time"]), 4.0)
			player["active_spell_label"] = "Rage"
			player["active_spell_time"] = dur
			_add_visual_effect("berserk_eruption", ppos, ppos, Color("#ff5038"), 0.75, 210.0)
			_add_visual_effect("explosion", tp_b, tp_b, Color("#ff6b2b"), 0.58, 175.0)
			_spawn_particles(ppos, Color("#ff7b38"), 28, 220.0, 0.75, 5.2)
			_spawn_floating_text(ppos + Vector2(0, -58), "RAGE TOTEMIQUE !", Color("#ff9466"), 21)
			camera_shake = maxf(camera_shake, 10.5)
			screen_flash_color = Color(1.0, 0.45, 0.16)
			screen_flash_alpha = maxf(screen_flash_alpha, 0.28)
			_vibrate_all(0.75, 0.9, 0.34)
			var hit_ids_b: Dictionary = {}
			for enemy in enemies:
				if _is_enemy_entering(enemy):
					continue
				var ep_b: Vector2 = enemy["pos"]
				var eid_b := int(enemy.get("id", -1))
				if eid_b != -1 and hit_ids_b.has(eid_b):
					continue
				if ep_b.distance_to(ppos) <= 180.0 or ep_b.distance_to(tp_b) <= 180.0:
					if eid_b != -1:
						hit_ids_b[eid_b] = true
					_damage_enemy(enemy, float(player["damage"]) * 1.9 * power, player, false, 0.0)


func _use_skill(player: Dictionary, action_kind: String) -> void:
	var class_id := int(player["class_id"])
	var player_pos: Vector2 = player["pos"]
	var resource_cost := 35.0 if class_id == 3 else 25.0
	if float(player["resource"]) < resource_cost:
		_play_sfx("ui_error")
		_show_message("Pas assez de mana")
		return
	player["resource"] = float(player["resource"]) - resource_cost
	player["skill_cd"] = 6.0 if class_id == 3 else 8.0
	player["attack_anim"] = 1.0
	var skill_power := float(player["skill_power"])
	var class_color: Color = CLASSES[class_id]["color"]
	_add_visual_effect("ring", player_pos, player_pos, class_color, 0.45, 190.0)
	_spawn_particles(player_pos, class_color, 14, 150.0, 0.55, 4.0)
	camera_shake = maxf(camera_shake, 3.8)
	_show_message("Action : %s" % _selected_action(player)["name"])

	match action_kind:
		"volley":
			_play_sfx("ulti_arrow_cone")
			for enemy in enemies:
				if Vector2(enemy["pos"]).distance_to(player_pos) <= 340.0:
					_damage_enemy(enemy, float(player["damage"]) * 1.35 * skill_power, player)
		"nova":
			_play_sfx("ulti_arcane_nova")
			for enemy in enemies:
				if Vector2(enemy["pos"]).distance_to(player_pos) <= 220.0:
					_damage_enemy(enemy, float(player["damage"]) * 1.8 * skill_power, player)
		"execute":
			_play_sfx("skill_bleed_slash")
			var target_index := _nearest_enemy_index(player_pos, 150.0)
			if target_index != -1:
				_damage_enemy(enemies[target_index], float(player["damage"]) * 2.8 * skill_power, player)
		"heal":
			_play_sfx("skill_heal")
			var target := _lowest_health_ally()
			_add_visual_effect("ring", Vector2(target["pos"]), Vector2(target["pos"]), Color("#89d9ff"), 0.5, 90.0)
			_heal_player(target, 42.0 * skill_power, player)
			target["hot_time"] = maxf(float(target["hot_time"]), 6.0)
			target["hot_tick"] = 0.5
			target["hot_owner"] = int(player["device"])
			_grant_shield(target, 24.0 * skill_power, player)
			target["wound_time"] = 0.0
			target["slow_time"] = 0.0
			for enemy in enemies:
				if Vector2(enemy["pos"]).distance_to(player_pos) <= 190.0:
					enemy["stun_time"] = maxf(float(enemy["stun_time"]), 1.2)
		"deploy":
			_play_sfx("ulti_turret_deploy")
			turrets.append({"pos": player_pos, "owner": int(player["device"]), "life": 15.0, "cooldown": 0.0})
			traps.append({"pos": player_pos, "owner": int(player["device"]), "life": 25.0})
		"roots":
			_play_sfx("ulti_forest_fury")
			for ally in players:
				if Vector2(ally["pos"]).distance_to(player_pos) <= 300.0:
					ally["buff_time"] = 8.0
			for enemy in enemies:
				if not _is_enemy_entering(enemy) and Vector2(enemy["pos"]).distance_to(player_pos) <= 300.0:
					enemy["slow_time"] = 5.0
					enemy["stun_time"] = maxf(float(enemy["stun_time"]), 1.2)
		"taunt":
			_play_sfx("ulti_bastion")
			_apply_taunt(player, 5.0)
			player["guard_time"] = 5.0
		"consecrate":
			_play_sfx("ulti_aegis")
			_apply_taunt(player, 5.0)
			player["guard_time"] = 5.0
			var target := _lowest_health_ally()
			_heal_player(target, 28.0 * skill_power, player)
			_grant_shield(target, 25.0 * skill_power, player)
			for ally in players:
				if Vector2(ally["pos"]).distance_to(player_pos) <= 250.0:
					_heal_player(ally, 10.0 * skill_power, player)
		"rage":
			_play_sfx("ulti_berserk")
			player["buff_time"] = 7.0
			player["guard_time"] = 4.0
		_:
			_show_message("Action inconnue")


func _lowest_health_ally() -> Dictionary:
	var target: Dictionary = players[0]
	var lowest_ratio := INF
	for player in players:
		if float(player["respawn_time"]) > 0.0:
			continue
		var ratio := float(player["hp"]) / float(player["max_hp"])
		if ratio < lowest_ratio:
			lowest_ratio = ratio
			target = player
	return target


func _charge_ulti(player: Dictionary, base_amount: float) -> void:
	if player.is_empty() or _is_player_dead(player) or base_amount <= 0.0:
		return
	var turret_mult := 1.0
	var ppos: Vector2 = player["pos"]
	for turret in turrets:
		if bool(turret.get("mega", false)) and ppos.distance_to(Vector2(turret["pos"])) <= float(turret.get("aura_radius", 155.0)):
			turret_mult = 1.40
			break
	var gain := base_amount * (1.0 + float(player.get("mag_upgrades", 0)) * 0.25) * turret_mult
	var prev := float(player.get("resource", 0.0))
	var max_r := float(player.get("max_resource", 100.0))
	var next_r := minf(max_r, prev + gain)
	player["resource"] = next_r
	if prev < max_r and next_r >= max_r:
		_spawn_floating_text(ppos + Vector2(0, -56), "★ ULTI PRET !", Color("#ffe87d"), 15)
		_spawn_particles(ppos, Color("#ffe885"), 10, 110.0, 0.5, 3.4, -40.0)


func _grant_shield(target: Dictionary, amount: float, source: Dictionary = {}) -> float:
	if target.is_empty() or _is_player_dead(target) or amount <= 0.0:
		return 0.0
	var cap := float(target["max_hp"]) * 0.85
	var old_shield := float(target.get("shield", 0.0))
	var new_shield := minf(cap, old_shield + amount)
	var added := maxf(0.0, new_shield - old_shield)
	target["shield"] = new_shield
	if added > 0.0:
		var giver: Dictionary = source if not source.is_empty() else target
		giver["stat_healing_done"] = float(giver.get("stat_healing_done", 0.0)) + added
		if int(giver.get("class_id", -1)) in [3, 4, 5, 6, 7, 8]:
			_charge_ulti(giver, clampf(added * 0.35, 1.5, 12.0))
	return added


func _heal_player(target: Dictionary, amount: float, source: Dictionary = {}) -> void:
	if target.is_empty() or _is_player_dead(target):
		return
	var actual_heal := minf(amount, float(target["max_hp"]) - float(target["hp"]))
	target["hp"] = minf(float(target["max_hp"]), float(target["hp"]) + amount)
	var healer: Dictionary = source if not source.is_empty() else target
	if actual_heal >= 1.0:
		_play_sfx("heal_tick")
		_spawn_floating_text(Vector2(target["pos"]) + Vector2(randf_range(-10, 10), -26), "+%d" % int(round(actual_heal)), Color("#7dff8c"), 14)
		_spawn_particles(Vector2(target["pos"]), Color("#7dff8c"), 5, 55.0, 0.55, 3.2, -45.0)
	if actual_heal > 0.0:
		healer["stat_healing_done"] = float(healer.get("stat_healing_done", 0.0)) + actual_heal
		if int(healer.get("class_id", -1)) in [3, 5, 7]:
			_charge_ulti(healer, clampf(actual_heal * 0.55, 2.5, 18.0))
	_add_healing_threat(healer, actual_heal)


func _add_healing_threat(healer: Dictionary, amount: float) -> void:
	if amount <= 0.0:
		return
	for enemy in enemies:
		if Vector2(enemy["pos"]).distance_to(Vector2(healer["pos"])) <= 520.0:
			var threat: Dictionary = enemy["aggro"]
			var device := int(healer["device"])
			threat[device] = float(threat.get(device, 0.0)) + amount * 0.18


func _dash(player: Dictionary, movement: Vector2, party_center: Vector2) -> void:
	var direction := movement if movement.length_squared() > 0.0 else Vector2(player["facing"])
	direction = direction.normalized()
	var start: Vector2 = player["pos"]
	var cur := start
	var steps := 10
	var step_vec := direction * (125.0 / float(steps))
	# Sub-step collision so players NEVER dash into cliffs, forests, buildings, or through crates!
	for _s in range(steps):
		var cand := cur + step_vec
		if players.size() > 1:
			cand = party_center + (cand - party_center).limit_length(PARTY_TETHER_RADIUS)
		if not world_gen.is_passable_terrain(cand):
			var try_x := Vector2(cand.x, cur.y)
			var try_y := Vector2(cur.x, cand.y)
			if world_gen.is_passable_terrain(try_x) and absf(try_x.x - cur.x) > 0.1:
				cand = try_x
			elif world_gen.is_passable_terrain(try_y) and absf(try_y.y - cur.y) > 0.1:
				cand = try_y
			else:
				break
		cand = _resolve_destructible_collision(world_gen.resolve_building_collision(cand, 15.0), 15.0)
		if not world_gen.is_passable_terrain(cand):
			break
		if cand.distance_to(cur) < 0.2:
			break
		cur = cand
	var destination := cur
	player["pos"] = destination
	player["dash_cd"] = 1.2
	player["guard_time"] = maxf(float(player["guard_time"]), 0.3)
	var color: Color = CLASSES[int(player["class_id"])]["color"]
	var trail: Array = player.get("trail", [])
	for step_i in range(4):
		var frac := float(step_i) / 4.0
		trail.append({"pos": _screen(start.lerp(destination, frac)), "alpha": 0.45 + frac * 0.4})
	player["trail"] = trail
	_spawn_particles(start, Color("#cfd6c9"), 8, 70.0, 0.38, 3.5)
	_play_sfx("dash")
	_add_visual_effect("dash", start, destination, color, 0.22, 28.0)
	var bastion_ranks := int(player.get("arm_upgrades", 0))
	if bastion_ranks > 0:
		_grant_shield(player, float(bastion_ranks) * 15.0, player)
		_add_visual_effect("ring", destination, destination, Color("#8ee0a0"), 0.28, 36.0)


func _try_context_interact(player: Dictionary) -> bool:
	var ppos: Vector2 = player["pos"]
	for drop_key in dungeon_drops.keys():
		if ppos.distance_to(Vector2(dungeon_drops[drop_key])) <= 85.0:
			_interact(player)
			return true
	for li in range(castle_levers.size()):
		if ppos.distance_to(Vector2(castle_levers[li]["pos"])) <= 78.0:
			_pull_castle_lever(li)
			return true
	for zs in world_gen.zone_signs:
		if ppos.distance_to(Vector2(zs["pos"])) <= 76.0:
			queue_story(str(zs.get("title", "Panneau")), 2, zs.get("detail", [str(zs["text"])]), true)
			return true
	return false


func _interact(player: Dictionary) -> void:
	var ppos: Vector2 = player["pos"]
	for drop_key in dungeon_drops.keys():
		var drop_pos: Vector2 = dungeon_drops[drop_key]
		if ppos.distance_to(drop_pos) <= 85.0:
			dungeon_drops.erase(drop_key)
			cleared_dungeons[drop_key] = true
			reliquaries_collected += 1
			boss_drop_taken = true
			_add_visual_effect("ring", drop_pos, drop_pos, Color("#f4d35e"), 0.65, 160.0)
			_play_sfx("reliquary_pickup")
			_spawn_particles(drop_pos, Color("#ffe066"), 28, 190.0, 1.1, 4.5, -35.0)
			_spawn_floating_text(drop_pos + Vector2(0, -34), "RELIQUAIRE !", Color("#fff0a8"), 20)
			camera_shake = maxf(camera_shake, 6.0)
			if drop_key == "chapter1_castle":
				complete_chapter(1)
				_open_chapter_exit_portal(Vector2(317.5 * 64.0, 22.0 * 64.0), 1)
			elif drop_key == "chapter2_throne":
				complete_chapter(2)
				_open_chapter_exit_portal(Vector2(130.0 * 64.0, 9.5 * 64.0), 2)
			else:
				_show_message("Reliquaire recupere ! (Total : %d)" % reliquaries_collected)
			return
	for li in range(castle_levers.size()):
		if ppos.distance_to(Vector2(castle_levers[li]["pos"])) <= 78.0:
			_pull_castle_lever(li)
			return
	for zs in world_gen.zone_signs:
		if ppos.distance_to(Vector2(zs["pos"])) <= 85.0:
			queue_story(str(zs.get("title", "Panneau")), 2, zs.get("detail", [str(zs["text"])]), true)
			return
	if boss_defeated and not boss_drop_taken and ppos.distance_to(BOSS_POINT) <= 80.0:
		boss_drop_taken = true
		reliquaries_collected += 1
		_play_sfx("reliquary_pickup")
		_add_visual_effect("ring", BOSS_POINT, BOSS_POINT, Color("#f4d35e"), 0.6, 150.0)
		_spawn_particles(BOSS_POINT, Color("#ffe066"), 28, 190.0, 1.1, 4.5, -35.0)
		_spawn_floating_text(BOSS_POINT + Vector2(0, -34), "RELIQUAIRE !", Color("#fff0a8"), 20)
		camera_shake = maxf(camera_shake, 6.0)
		_show_message("Reliquaire recupere !")
	else:
		_play_sfx("ui_error")
		_show_message("Rien a utiliser ici")


func _show_message(message: String) -> void:
	notification_text = message
	notification_time = 1.4


func _add_visual_effect(kind: String, start: Vector2, finish: Vector2, color: Color, duration: float, radius: float) -> void:
	effects.append({
		"kind": kind,
		"start": start,
		"finish": finish,
		"color": color,
		"duration": duration,
		"time": duration,
		"radius": radius,
	})


func _update_effects(delta: float) -> void:
	for i in range(effects.size() - 1, -1, -1):
		effects[i]["time"] = float(effects[i]["time"]) - delta
		if float(effects[i]["time"]) <= 0.0:
			effects.remove_at(i)


func _spawn_particles(pos: Vector2, color: Color, count: int, speed: float, duration: float, size: float = 3.2, gravity: float = 0.0) -> void:
	if particles.size() > 260:
		return
	for _i in range(count):
		var angle := randf_range(0.0, TAU)
		var spd := randf_range(speed * 0.35, speed)
		particles.append({
			"pos": pos + Vector2(randf_range(-5, 5), randf_range(-5, 5)),
			"vel": Vector2(cos(angle), sin(angle)) * spd,
			"color": color,
			"life": randf_range(duration * 0.6, duration),
			"max_life": duration,
			"size": size,
			"gravity": gravity,
		})


func _update_particles(delta: float) -> void:
	for i in range(particles.size() - 1, -1, -1):
		var pt: Dictionary = particles[i]
		pt["life"] = float(pt["life"]) - delta
		if float(pt["life"]) <= 0.0:
			particles.remove_at(i)
			continue
		var vel: Vector2 = pt["vel"]
		vel.y += float(pt["gravity"]) * delta
		vel *= maxf(0.0, 1.0 - delta * 2.5)
		pt["vel"] = vel
		pt["pos"] = Vector2(pt["pos"]) + vel * delta


func _spawn_floating_text(pos: Vector2, text: String, color: Color, size: int = 15) -> void:
	if floating_texts.size() > 60:
		floating_texts.remove_at(0)
	floating_texts.append({
		"pos": pos,
		"text": text,
		"color": color,
		"life": 0.9,
		"max_life": 0.9,
		"size": size,
	})


func _update_floating_texts(delta: float) -> void:
	for i in range(floating_texts.size() - 1, -1, -1):
		var ft: Dictionary = floating_texts[i]
		ft["life"] = float(ft["life"]) - delta
		if float(ft["life"]) <= 0.0:
			floating_texts.remove_at(i)
			continue
		ft["pos"] = Vector2(ft["pos"]) + Vector2(0, -40.0 * delta)


func _apply_taunt(player: Dictionary, duration: float) -> void:
	var dev := int(player["device"])
	var provoked := 0
	for enemy in enemies:
		if Vector2(enemy["pos"]).distance_to(Vector2(player["pos"])) <= 390.0:
			enemy["taunt_device"] = dev
			enemy["taunt_totem_id"] = -1
			enemy["taunt_time"] = duration
			enemy["aggro_active"] = true
			enemy["is_wandering"] = false
			var threat: Dictionary = enemy["aggro"]
			var top_t := 0.0
			for v in threat.values():
				top_t = maxf(top_t, float(v))
			# True WoW Taunt: snap Tank threat above the highest current threat!
			threat[dev] = top_t + 120.0
			provoked += 1
	if provoked > 0 and int(player.get("class_id", -1)) in [6, 7, 8]:
		_charge_ulti(player, minf(18.0, float(provoked) * 4.5))


func _taunt_enemies_to_totem(totem: Dictionary, taunt_range: float, duration: float, grant_charge: bool = true) -> int:
	var tpos: Vector2 = totem["pos"]
	var tid := int(totem["id"])
	var provoked := 0
	for enemy in enemies:
		if _is_enemy_entering(enemy) or float(enemy.get("hp", 0.0)) <= 0.0:
			continue
		if Vector2(enemy["pos"]).distance_to(tpos) <= taunt_range:
			enemy["taunt_totem_id"] = tid
			enemy["taunt_device"] = -999
			enemy["taunt_time"] = maxf(float(enemy.get("taunt_time", 0.0)), duration)
			enemy["aggro_active"] = true
			enemy["is_wandering"] = false
			provoked += 1
	if grant_charge and provoked > 0:
		var oidx := _find_player(int(totem.get("owner", -999)))
		if oidx != -1:
			_charge_ulti(players[oidx], minf(18.0, float(provoked) * 4.5))
	return provoked


func _spawn_barbarian_totem(player: Dictionary, empowered: bool = false) -> Dictionary:
	var dev := int(player["device"])
	for ti in range(barbarian_totems.size() - 1, -1, -1):
		if int(barbarian_totems[ti].get("owner", -999)) == dev:
			barbarian_totems.remove_at(ti)
	var power := float(player.get("magic_power", 1.0))
	var max_hp := (170.0 + float(player["max_hp"]) * 0.65) * power
	var start_hp := max_hp if empowered else max_hp * 0.80
	var shield := 60.0 * power if empowered else 0.0
	var rad := 185.0 * sqrt(power)
	var totem := {
		"id": next_totem_id,
		"owner": dev,
		"pos": Vector2(player["pos"]),
		"hp": start_hp,
		"max_hp": max_hp,
		"shield": shield,
		"armor": 0.15,
		"radius": rad,
		"life": 22.0,
		"max_life": 22.0,
		"hurt_flash": 0.0,
		"feed_flash": 0.0,
	}
	next_totem_id += 1
	barbarian_totems.append(totem)
	_taunt_enemies_to_totem(totem, 380.0 if empowered else 270.0, 5.0 if empowered else 3.5, not empowered)
	return totem


func _damage_totem(totem_id: int, raw_damage: float) -> void:
	for ti in range(barbarian_totems.size() - 1, -1, -1):
		var totem: Dictionary = barbarian_totems[ti]
		if int(totem.get("id", -1)) != totem_id:
			continue
		var incoming := raw_damage * (1.0 - float(totem.get("armor", 0.15)))
		var absorbed := minf(float(totem.get("shield", 0.0)), incoming)
		totem["shield"] = float(totem.get("shield", 0.0)) - absorbed
		incoming -= absorbed
		totem["hp"] = maxf(0.0, float(totem["hp"]) - incoming)
		totem["hurt_flash"] = 1.0
		var tpos: Vector2 = totem["pos"]
		if incoming >= 1.0:
			_play_sfx("player_hurt")
			_spawn_floating_text(tpos + Vector2(randf_range(-10, 10), -44), "-%d" % int(round(incoming)), Color("#ff8a5c"), 14)
		else:
			_play_sfx("player_block")
			_spawn_floating_text(tpos + Vector2(0, -44), "Bloque", Color("#9be3ff"), 12)
		_spawn_particles(tpos, Color("#ff7b42"), 5, 80.0, 0.3, 2.8)
		var oidx := _find_player(int(totem.get("owner", -999)))
		if oidx != -1 and raw_damage > 0.0:
			var owner_p: Dictionary = players[oidx]
			owner_p["stat_damage_taken"] = float(owner_p.get("stat_damage_taken", 0.0)) + raw_damage
			_charge_ulti(owner_p, clampf(raw_damage * 0.70, 3.0, 22.0))
		if float(totem["hp"]) <= 0.0:
			_add_visual_effect("ring", tpos, tpos, Color("#ff4757"), 0.55, 110.0)
			_spawn_particles(tpos, Color("#ff6b42"), 16, 150.0, 0.5, 4.0)
			_spawn_floating_text(tpos + Vector2(0, -52), "TOTEM DETRUIT !", Color("#ff5c5c"), 16)
			barbarian_totems.remove_at(ti)
		return


func _update_barbarian_totems(delta: float) -> void:
	for ti in range(barbarian_totems.size() - 1, -1, -1):
		var totem: Dictionary = barbarian_totems[ti]
		totem["life"] = float(totem["life"]) - delta
		totem["hurt_flash"] = maxf(0.0, float(totem.get("hurt_flash", 0.0)) - delta * 5.0)
		totem["feed_flash"] = maxf(0.0, float(totem.get("feed_flash", 0.0)) - delta * 3.5)
		if float(totem["life"]) <= 0.0 or float(totem["hp"]) <= 0.0:
			barbarian_totems.remove_at(ti)
			continue
		var tpos: Vector2 = totem["pos"]
		var trad := float(totem.get("radius", 185.0))
		var tid := int(totem["id"])
		for enemy in enemies:
			if _is_enemy_entering(enemy) or float(enemy.get("hp", 0.0)) <= 0.0:
				continue
			# Keep aggro on enemies inside totem zone unless actively taunted by a Tank player
			if float(enemy.get("taunt_time", 0.0)) > 0.0 and int(enemy.get("taunt_device", -999)) != -999:
				continue
			if Vector2(enemy["pos"]).distance_to(tpos) <= trad:
				enemy["taunt_totem_id"] = tid
				enemy["taunt_device"] = -999
				enemy["taunt_time"] = maxf(float(enemy.get("taunt_time", 0.0)), 1.5)
				enemy["aggro_active"] = true
				enemy["is_wandering"] = false


func _point_to_segment_distance(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var len_sq := ab.length_squared()
	if len_sq < 0.0001:
		return p.distance_to(a)
	var t := clampf((p - a).dot(ab) / len_sq, 0.0, 1.0)
	return p.distance_to(a + ab * t)


func _spawn_player_projectile(
	kind: String,
	pos: Vector2,
	dir: Vector2,
	speed: float,
	life: float,
	damage: float,
	radius: float,
	owner_device: int,
	opts: Dictionary = {}
) -> Dictionary:
	var ndir := dir.normalized() if dir.length_squared() > 0.0001 else Vector2.RIGHT
	var proj := {
		"kind": kind,
		"pos": pos,
		"prev_pos": pos,
		"vel": ndir * speed,
		"dir": ndir,
		"owner_device": owner_device,
		"damage": damage,
		"radius": radius,
		"life": life,
		"max_life": life,
		"pierce_left": int(opts.get("pierce_left", 1)),
		"hit_enemy_ids": {},
		"hit_crate_positions": {},
		"splash_radius": float(opts.get("splash_radius", 0.0)),
		"apply_burn": float(opts.get("apply_burn", 0.0)),
		"apply_slow": float(opts.get("apply_slow", 0.0)),
		"power": float(opts.get("power", 1.0)),
		"knockback": float(opts.get("knockback", 110.0)),
		"color": opts.get("color", Color.WHITE),
		"allow_combo": bool(opts.get("allow_combo", false)),
		"trail_timer": 0.0,
	}
	player_projectiles.append(proj)
	return proj


func _apply_enemy_burn(enemy: Dictionary, duration: float, power: float, owner_device: int) -> void:
	enemy["burn_time"] = maxf(float(enemy.get("burn_time", 0.0)), duration)
	enemy["burn_tick"] = minf(float(enemy.get("burn_tick", 0.55)), 0.55)
	enemy["burn_power"] = maxf(float(enemy.get("burn_power", 0.0)), power)
	enemy["burn_owner"] = owner_device
	_spawn_particles(Vector2(enemy["pos"]), Color("#ff7b24"), 5, 70.0, 0.38, 3.0, -45.0)


func _detonate_fireball(proj: Dictionary, owner_player: Dictionary) -> void:
	var fp: Vector2 = proj["pos"]
	var rad := float(proj.get("splash_radius", 100.0))
	var dmg := float(proj["damage"])
	var power := float(proj.get("power", 1.0))
	var owner_dev := int(proj["owner_device"])
	var burn_dur := float(proj.get("apply_burn", 0.0))
	_add_visual_effect("explosion", fp, fp, Color("#ff6b2b"), 0.50, rad)
	_play_sfx("explosion_fireball")
	_spawn_particles(fp, Color("#ff8c38"), 20, 195.0, 0.55, 4.6)
	_spawn_particles(fp, Color("#3a3230"), 8, 115.0, 0.65, 5.2, -35.0)
	camera_shake = maxf(camera_shake, 6.5)
	hitstop_timer = maxf(hitstop_timer, 0.035)
	_vibrate(owner_dev, 0.55, 0.45, 0.18)
	var combo_ok := bool(proj.get("allow_combo", false))
	for enemy in enemies:
		if _is_enemy_entering(enemy):
			continue
		var ep: Vector2 = enemy["pos"]
		if float(enemy["hp"]) > 0.0 and ep.distance_to(fp) <= rad:
			_damage_enemy(enemy, dmg, owner_player, combo_ok)
			if not bool(enemy.get("boss", false)):
				var out_dir := (ep - fp).normalized() if ep.distance_to(fp) > 1.0 else Vector2(proj["dir"])
				enemy["knockback_vel"] = out_dir * float(proj.get("knockback", 200.0))
			if burn_dur > 0.0:
				_apply_enemy_burn(enemy, burn_dur, power, owner_dev)
	_damage_destructibles_near(fp, rad, dmg, owner_player)


func _update_player_projectiles(delta: float) -> void:
	for i in range(player_projectiles.size() - 1, -1, -1):
		var proj: Dictionary = player_projectiles[i]
		var owner_idx := _find_player(int(proj["owner_device"]))
		if owner_idx == -1:
			player_projectiles.remove_at(i)
			continue
		var owner_player: Dictionary = players[owner_idx]
		var prev_pos: Vector2 = proj["pos"]
		var cur_pos: Vector2 = prev_pos + Vector2(proj["vel"]) * delta
		proj["prev_pos"] = prev_pos
		proj["pos"] = cur_pos
		proj["life"] = float(proj["life"]) - delta
		var kind := str(proj["kind"])
		var p_rad := float(proj["radius"])
		var p_dmg := float(proj["damage"])
		var p_dir: Vector2 = proj["dir"]

		proj["trail_timer"] = float(proj.get("trail_timer", 0.0)) - delta
		if float(proj["trail_timer"]) <= 0.0:
			proj["trail_timer"] = 0.03
			if kind == "fireball":
				_spawn_particles(cur_pos, Color("#ff8c2e"), 2, 45.0, 0.28, 3.2, -30.0)
			elif kind == "pierce_arrow":
				_spawn_particles(cur_pos, Color("#9effb4"), 1, 30.0, 0.22, 2.4)

		var removed := false
		var hit_ids: Dictionary = proj["hit_enemy_ids"]
		for enemy in enemies:
			if float(enemy["hp"]) <= 0.0 or _is_enemy_entering(enemy):
				continue
			var eid := int(enemy.get("id", -1))
			if eid != -1 and hit_ids.has(eid):
				continue
			var ep: Vector2 = enemy["pos"]
			var e_rad := (36.0 if bool(enemy.get("boss", false)) else 18.0) * float(enemy.get("size_mult", 1.0))
			if _point_to_segment_distance(ep, prev_pos, cur_pos) <= p_rad + e_rad:
				if kind == "fireball":
					_detonate_fireball(proj, owner_player)
					removed = true
					break
				if eid != -1:
					hit_ids[eid] = true
				_damage_enemy(enemy, p_dmg, owner_player, bool(proj.get("allow_combo", false)))
				if not bool(enemy.get("boss", false)):
					enemy["knockback_vel"] = p_dir * float(proj.get("knockback", 110.0))
				var slow_dur := float(proj.get("apply_slow", 0.0))
				if slow_dur > 0.0:
					enemy["slow_time"] = maxf(float(enemy["slow_time"]), slow_dur)
				_add_visual_effect("ring", ep, ep, proj.get("color", Color("#9effaa")), 0.18, 28.0)
				_spawn_particles(ep, proj.get("color", Color("#9effaa")), 6, 105.0, 0.28, 2.8)
				var pierce_left := int(proj["pierce_left"])
				if pierce_left > 0:
					pierce_left -= 1
					proj["pierce_left"] = pierce_left
					if pierce_left == 0:
						removed = true
						break

		if not removed:
			var hit_crates: Dictionary = proj["hit_crate_positions"]
			for ci in range(destructibles.size() - 1, -1, -1):
				var cp: Vector2 = destructibles[ci]["pos"]
				var ckey := "%d:%d" % [int(round(cp.x)), int(round(cp.y))]
				if hit_crates.has(ckey):
					continue
				var c_rad := float(destructibles[ci].get("radius", 26.0))
				if _point_to_segment_distance(cp, prev_pos, cur_pos) <= p_rad + c_rad:
					if kind == "fireball":
						_detonate_fireball(proj, owner_player)
						removed = true
						break
					hit_crates[ckey] = true
					_damage_destructible(ci, p_dmg, owner_player)
					var pierce_left_c := int(proj["pierce_left"])
					if pierce_left_c > 0:
						pierce_left_c -= 1
						proj["pierce_left"] = pierce_left_c
						if pierce_left_c == 0:
							removed = true
							break

		if not removed and float(proj["life"]) <= 0.0:
			if kind == "fireball":
				_detonate_fireball(proj, owner_player)
			removed = true

		if removed:
			player_projectiles.remove_at(i)


func _spawn_hazard_zone(pos: Vector2, radius: float, fuse: float, damage: float, apply_burn: bool = true, kind: String = "fire_bomb") -> void:
	hazard_zones.append({
		"pos": pos,
		"radius": radius,
		"timer": fuse,
		"max_timer": maxf(0.1, fuse),
		"damage": damage,
		"apply_burn": apply_burn,
		"kind": kind,
	})


func _spawn_poison_pool(pos: Vector2, radius: float = 74.0, life: float = 4.8) -> void:
	if poison_pools.size() >= 10:
		poison_pools.remove_at(0)
	_play_sfx("poison_splat")
	poison_pools.append({
		"pos": pos,
		"radius": radius,
		"life": life,
		"max_life": life,
		"tick": 0.35,
	})


func _update_poison_pools(delta: float) -> void:
	for i in range(poison_pools.size() - 1, -1, -1):
		var pool: Dictionary = poison_pools[i]
		pool["life"] = float(pool["life"]) - delta
		if float(pool["life"]) <= 0.0:
			poison_pools.remove_at(i)
			continue
		pool["tick"] = float(pool["tick"]) - delta
		if float(pool["tick"]) <= 0.0:
			pool["tick"] = 0.70
			var pp_c: Vector2 = pool["pos"]
			var rad := float(pool["radius"])
			for p in players:
				if _is_player_dead(p):
					continue
				if Vector2(p["pos"]).distance_to(pp_c) <= rad:
					p["hp"] = maxf(0.0, float(p["hp"]) - 5.0)
					p["stat_damage_taken"] = float(p.get("stat_damage_taken", 0.0)) + 5.0
					_apply_poison(p, 3.5)
					p["slow_time"] = maxf(float(p["slow_time"]), 1.2)
					if float(p["hp"]) <= 0.0:
						_knock_down_player(p)


func _enemy_remain_kind(enemy: Dictionary) -> String:
	if bool(enemy.get("boss", false)):
		return "boss_scorch" if str(enemy.get("name", "")).contains("Braise") else "boss_crater"
	var tid := str(enemy.get("type_id", ""))
	var ename := str(enemy.get("name", ""))
	if tid == "squelette" or ename.begins_with("Squelette"):
		return "bones"
	if tid == "slime_neutre" or ename.begins_with("Slime"):
		return "slime"
	if tid in ["gobelin_bombe", "diablotin"] or bool(enemy.get("explosive", false)):
		return "scorch"
	if tid in ["golem_neutre", "ogre_elite"] or ename.begins_with("Golem"):
		return "rubble"
	if tid in ["spider", "bat"]:
		return "ichor"
	if tid == "blood_monster":
		return "blood_big"
	if tid in ["chevalier", "orc_masque", "demon_geolier"]:
		return "armored_fall"
	return "blood"


func _spawn_battle_remain(pos: Vector2, kind: String, scale_mult: float = 1.0, flip_x: bool = false, charred: bool = false) -> void:
	while battle_remains.size() >= MAX_BATTLE_REMAINS:
		battle_remains.remove_at(0)
	var sc := clampf(scale_mult, 0.7, 1.8)
	var dots: Array[Dictionary] = []
	var dot_count := 6 if kind in ["boss_crater", "boss_scorch", "blood_big"] else (5 if kind in ["rubble", "crate_debris"] else 4)
	for i in range(dot_count):
		var a := (TAU * float(i) / float(dot_count)) + randf_range(-0.42, 0.42)
		var dist_base := randf_range(24.0, 56.0) if kind in ["boss_crater", "boss_scorch"] else randf_range(12.0, 28.0)
		var dr := randf_range(3.5, 8.0) if kind in ["boss_crater", "boss_scorch", "rubble"] else randf_range(2.0, 5.2)
		dots.append({
			"off": Vector2(cos(a) * dist_base * sc, sin(a) * dist_base * 0.65 * sc),
			"r": dr * sc,
		})
	var cracks: Array[Vector2] = []
	if kind in ["scorch", "rubble", "boss_crater", "boss_scorch"]:
		var crack_count := 5 if kind in ["boss_crater", "boss_scorch"] else 4
		for ci in range(crack_count):
			var ca := (TAU * float(ci) / float(crack_count)) + randf_range(-0.35, 0.35)
			var clen := (randf_range(44.0, 74.0) if kind in ["boss_crater", "boss_scorch"] else randf_range(20.0, 36.0)) * sc
			cracks.append(Vector2(cos(ca) * clen, sin(ca) * clen * 0.66))
	var planks: Array[Dictionary] = []
	if kind == "crate_debris":
		for pi in range(4):
			var pa := (TAU * float(pi) / 4.0) + randf_range(-0.3, 0.3)
			var pd := randf_range(6.0, 18.0) * sc
			var pw := randf_range(12.0, 20.0) * sc
			var ph := randf_range(4.0, 6.0) * sc
			planks.append({
				"off": Vector2(cos(pa) * pd, sin(pa) * pd * 0.72),
				"size": Vector2(pw, ph) if pi % 2 == 0 else Vector2(ph, pw * 0.75),
			})
	var has_skull := (kind in ["bones", "boss_crater", "boss_scorch"]) or (kind == "armored_fall" and randf() < 0.35)
	var skull_off := Vector2(randf_range(-11.0, 11.0), randf_range(-7.0, 7.0)) * sc
	var bone_offs: Array[Vector2] = []
	if kind == "bones":
		var bcount := randi_range(2, 3)
		for bi in range(bcount):
			var ba := TAU * float(bi) / float(bcount) + randf_range(-0.4, 0.4)
			bone_offs.append(Vector2(cos(ba) * randf_range(10.0, 18.0), sin(ba) * randf_range(5.0, 11.0)) * sc)
	battle_remains.append({
		"pos": pos,
		"kind": kind,
		"scale": sc,
		"flip_x": flip_x,
		"charred": charred,
		"spawn_time": game_time,
		"dots": dots,
		"cracks": cracks,
		"planks": planks,
		"has_skull": has_skull,
		"skull_off": skull_off,
		"bone_offs": bone_offs,
	})


func _spawn_dying_enemy(enemy: Dictionary) -> void:
	var is_boss := bool(enemy.get("boss", false))
	var tid := str(enemy.get("type_id", ""))
	var facing: Vector2 = enemy.get("facing", Vector2.LEFT)
	var vel: Vector2 = enemy.get("knockback_vel", Vector2.ZERO)
	if vel.length_squared() < 100.0:
		var back_dir := -facing.normalized() if facing.length_squared() > 0.01 else Vector2.LEFT
		vel = back_dir * (45.0 if is_boss else 95.0)
	var max_v := 110.0 if is_boss else 230.0
	if vel.length() > max_v:
		vel = vel.normalized() * max_v
	var duration := 0.95 if is_boss else (0.58 if tid in ["orc", "loup", "blood_monster"] else 0.46)
	dying_enemies.append({
		"pos": Vector2(enemy["pos"]),
		"vel": vel,
		"name": str(enemy.get("name", "Gobelin")),
		"type_id": tid,
		"biome": str(enemy.get("biome", "plains")),
		"boss": is_boss,
		"size_mult": float(enemy.get("size_mult", 1.0)),
		"facing": facing,
		"remain_kind": _enemy_remain_kind(enemy),
		"charred": float(enemy.get("burn_time", 0.0)) > 0.0,
		"timer": 0.0,
		"duration": duration,
		"remain_spawned": false,
		"spark_cd": 0.0,
	})


func _update_dying_enemies(delta: float) -> void:
	for i in range(dying_enemies.size() - 1, -1, -1):
		var d: Dictionary = dying_enemies[i]
		var dur := maxf(0.05, float(d.get("duration", 0.46)))
		var t := float(d.get("timer", 0.0)) + delta
		d["timer"] = t
		var is_boss := bool(d.get("boss", false))
		var vel: Vector2 = d.get("vel", Vector2.ZERO)
		if vel.length_squared() > 4.0:
			d["pos"] = _apply_knockback_step(Vector2(d["pos"]), vel, delta, 24.0 if is_boss else 12.0)
			d["vel"] = vel.move_toward(Vector2.ZERO, 540.0 * delta)
		var p := t / dur
		if is_boss and p < 0.68:
			var scd := float(d.get("spark_cd", 0.0)) - delta
			if scd <= 0.0:
				d["spark_cd"] = 0.15
				_spawn_particles(Vector2(d["pos"]) + Vector2(randf_range(-24.0, 24.0), randf_range(-18.0, 12.0)), Color("#ffcf6b"), 4, 110.0, 0.35, 3.2)
			else:
				d["spark_cd"] = scd
		if not bool(d.get("remain_spawned", false)) and t >= dur * 0.65:
			d["remain_spawned"] = true
			var dpos: Vector2 = d["pos"]
			_spawn_battle_remain(dpos, str(d.get("remain_kind", "blood")), float(d.get("size_mult", 1.0)) * (1.35 if is_boss else 1.0), Vector2(d.get("facing", Vector2.LEFT)).x < 0.0, bool(d.get("charred", false)))
			_spawn_particles(dpos, Color("#ffd27d") if is_boss else Color("#b8b2a8"), 14 if is_boss else 6, 95.0 if is_boss else 60.0, 0.42, 3.6, -28.0)
		if t >= dur:
			dying_enemies.remove_at(i)


func _update_druid_zones(delta: float) -> void:
	for i in range(druid_zones.size() - 1, -1, -1):
		var zone: Dictionary = druid_zones[i]
		zone["life"] = float(zone["life"]) - delta
		if float(zone["life"]) <= 0.0:
			druid_zones.remove_at(i)
			continue
		zone["tick"] = float(zone.get("tick", 0.7)) - delta
		if float(zone["tick"]) <= 0.0:
			zone["tick"] = 0.7
			var zpos: Vector2 = zone["pos"]
			var zrad := float(zone.get("radius", 155.0))
			var zpow := float(zone.get("power", 1.0))
			var owner_idx := _find_player(int(zone.get("owner", -999)))
			var owner_p: Dictionary = players[owner_idx] if owner_idx != -1 else {}
			var dz_slowed := 0
			for enemy in enemies:
				if not _is_enemy_entering(enemy) and float(enemy["hp"]) > 0.0 and Vector2(enemy["pos"]).distance_to(zpos) <= zrad:
					if not owner_p.is_empty():
						_damage_enemy(enemy, 6.5 * zpow, owner_p, false, 0.35)
					else:
						enemy["hp"] = float(enemy["hp"]) - 6.5 * zpow
					enemy["slow_time"] = maxf(float(enemy["slow_time"]), 1.8)
					dz_slowed += 1
			if dz_slowed > 0 and not owner_p.is_empty():
				_charge_ulti(owner_p, minf(10.0, float(dz_slowed) * 2.5))
			for ally in players:
				if not _is_player_dead(ally) and Vector2(ally["pos"]).distance_to(zpos) <= zrad:
					_heal_player(ally, 7.5 * zpow, owner_p)
					_spawn_particles(Vector2(ally["pos"]), Color("#7dff9a"), 3, 45.0, 0.4, 2.6, -40.0)


func _spawn_enemy_projectile(kind: String, pos: Vector2, dir: Vector2, speed: float, damage: float, life: float = 1.6) -> void:
	var ndir := dir.normalized() if dir.length_squared() > 0.0001 else Vector2.LEFT
	enemy_projectiles.append({
		"kind": kind,
		"pos": pos,
		"prev_pos": pos,
		"dir": ndir,
		"vel": ndir * speed,
		"damage": damage,
		"life": life,
		"radius": 18.0 if kind == "chain_orb" else 14.0,
	})


func _propagate_chain_lightning(hit_player: Dictionary, start_pos: Vector2, base_damage: float) -> void:
	var visited: Dictionary = {int(hit_player["device"]): true}
	var cur_pos := start_pos
	var cur_dmg := base_damage * 0.78
	for _bounce in range(3):
		var best_p: Dictionary = {}
		var best_dist := 175.0
		for p in players:
			var pd := int(p["device"])
			if visited.has(pd) or _is_player_dead(p):
				continue
			var d := Vector2(p["pos"]).distance_to(cur_pos)
			if d <= best_dist:
				best_dist = d
				best_p = p
		if best_p.is_empty():
			break
		visited[int(best_p["device"])] = true
		var next_pos: Vector2 = best_p["pos"]
		_add_visual_effect("chain_arc", cur_pos, next_pos, Color("#6be0ff"), 0.36, 26.0)
		_play_sfx("chain_lightning")
		var dmg := _apply_player_damage(best_p, cur_dmg, (next_pos - cur_pos).normalized(), 120.0)
		_spawn_floating_text(next_pos + Vector2(0, -40), "PROPAGATION -%d" % int(round(dmg)), Color("#78e4ff"), 13)
		cur_pos = next_pos
		cur_dmg *= 0.80


func _apply_player_damage(p: Dictionary, raw_damage: float, kb_dir: Vector2 = Vector2.ZERO, kb_force: float = 0.0) -> float:
	if p.is_empty() or _is_player_dead(p):
		return 0.0
	if raw_damage > 0.0:
		p["stat_damage_taken"] = float(p.get("stat_damage_taken", 0.0)) + raw_damage
		if int(p["class_id"]) in [6, 7, 8]:
			_charge_ulti(p, clampf(raw_damage * 0.70, 3.0, 22.0))
	var incoming := raw_damage * (1.0 - float(p["armor"]))
	if float(p["guard_time"]) > 0.0:
		incoming *= 0.55
	var absorbed := minf(float(p["shield"]), incoming)
	p["shield"] = float(p["shield"]) - absorbed
	incoming -= absorbed
	p["hp"] = maxf(0.0, float(p["hp"]) - incoming)
	p["hurt_flash"] = 1.0
	if kb_force > 0.0 and kb_dir.length_squared() > 0.01:
		p["knockback_vel"] = kb_dir.normalized() * kb_force
	if incoming >= 1.0:
		_play_sfx("player_hurt")
	else:
		_play_sfx("player_block")
	if float(p["hp"]) <= 0.0:
		_knock_down_player(p)
	return incoming


func _update_enemy_projectiles(delta: float) -> void:
	for i in range(enemy_projectiles.size() - 1, -1, -1):
		var proj: Dictionary = enemy_projectiles[i]
		var prev_p: Vector2 = proj["pos"]
		var cur_p: Vector2 = prev_p + Vector2(proj["vel"]) * delta
		proj["prev_pos"] = prev_p
		proj["pos"] = cur_p
		proj["life"] = float(proj["life"]) - delta
		var kind := str(proj["kind"])
		var hit_done := false
		for p in players:
			if _is_player_dead(p) or float(p.get("stealth_time", 0.0)) > 0.0:
				continue
			var pp: Vector2 = p["pos"]
			if _point_to_segment_distance(pp, prev_p, cur_p) <= float(proj["radius"]) + 16.0:
				hit_done = true
				var dmg := _apply_player_damage(p, float(proj["damage"]), Vector2(proj["dir"]), 140.0 if kind != "venom_spit" else 60.0)
				_vibrate(int(p["device"]), 0.45, 0.55, 0.16)
				match kind:
					"chain_orb":
						_add_visual_effect("chain_arc", pp + Vector2(0, -10), pp + Vector2(0, 10), Color("#6be0ff"), 0.34, 34.0)
						_play_sfx("chain_lightning")
						_spawn_floating_text(pp + Vector2(0, -28), "FOUDRE -%d" % int(round(dmg)), Color("#78e4ff"), 15)
						_propagate_chain_lightning(p, pp, float(proj["damage"]))
					"venom_spit":
						_apply_poison(p, 4.5)
						_spawn_poison_pool(pp, 74.0, 4.8)
					"frost_bolt":
						p["slow_time"] = maxf(float(p["slow_time"]), 2.8)
						_add_visual_effect("frost", pp, pp, Color("#7cd8ff"), 0.45, 64.0)
						_play_sfx("frost_hit")
						_spawn_floating_text(pp + Vector2(0, -28), "RALENTI !", Color("#8ce4ff"), 13)
				break
		if hit_done or float(proj["life"]) <= 0.0:
			if not hit_done and kind == "venom_spit":
				_spawn_poison_pool(cur_p, 74.0, 4.8)
			enemy_projectiles.remove_at(i)


func _spawn_enemy_charge(enemy_pos: Vector2, dir: Vector2, length: float, fuse: float, damage: float, enemy_id: int) -> void:
	var ndir := dir.normalized() if dir.length_squared() > 0.0001 else Vector2.LEFT
	enemy_charges.append({
		"start": enemy_pos,
		"end": enemy_pos + ndir * length,
		"dir": ndir,
		"timer": fuse,
		"max_timer": maxf(0.1, fuse),
		"damage": damage,
		"enemy_id": enemy_id,
		"width": 44.0,
	})


func _update_enemy_charges(delta: float) -> void:
	for i in range(enemy_charges.size() - 1, -1, -1):
		var ch: Dictionary = enemy_charges[i]
		ch["timer"] = float(ch["timer"]) - delta
		if float(ch["timer"]) <= 0.0:
			var s: Vector2 = ch["start"]
			var e: Vector2 = ch["end"]
			var cdir: Vector2 = ch["dir"]
			var dmg := float(ch["damage"])
			var eid := int(ch["enemy_id"])
			enemy_charges.remove_at(i)
			# Move charging knight to destination if still alive
			var eidx := _find_enemy_index_by_id(eid)
			if eidx != -1:
				var dest := e if world_gen.is_passable_terrain(e) else s
				enemies[eidx]["pos"] = world_gen.resolve_building_collision(dest, 15.0)
				enemies[eidx]["attack_anim"] = 1.0
			_add_visual_effect("slash_arc", s, e, Color("#ff6b4a"), 0.4, 80.0)
			_add_visual_effect("dust_stomp", e, e, Color("#d4c2a2"), 0.45, 76.0)
			_play_sfx("enemy_charge")
			camera_shake = maxf(camera_shake, 8.0)
			_vibrate_all(0.6, 0.75, 0.24)
			for p in players:
				if _is_player_dead(p):
					continue
				if _point_to_segment_distance(Vector2(p["pos"]), s, e) <= 38.0:
					var dealt := _apply_player_damage(p, dmg, cdir, 310.0)
					_apply_stun(p, 1.4)
					_spawn_floating_text(Vector2(p["pos"]) + Vector2(0, -32), "CHARGE -%d" % int(round(dealt)), Color("#ff7b5c"), 16)


func _update_hazard_zones(delta: float) -> void:
	for i in range(hazard_zones.size() - 1, -1, -1):
		var hz: Dictionary = hazard_zones[i]
		hz["timer"] = float(hz["timer"]) - delta
		if float(hz["timer"]) <= 0.0:
			var hpos: Vector2 = hz["pos"]
			var hrad := float(hz["radius"])
			var hdmg := float(hz["damage"])
			var hburn := bool(hz.get("apply_burn", true))
			var hkind := str(hz.get("kind", "fire_bomb"))
			hazard_zones.remove_at(i)
			match hkind:
				"rock_slam":
					_trigger_rock_slam(hpos, hrad, hdmg)
				"frost_nova":
					_trigger_frost_nova(hpos, hrad, hdmg)
				"repulse_wave":
					_trigger_repulse_wave(hpos, hrad, hdmg)
				_:
					_trigger_explosion(hpos, hrad, hdmg, hburn)


func _trigger_repulse_wave(pos: Vector2, radius: float, damage: float) -> void:
	_add_visual_effect("ring", pos, pos, Color("#ffd06b"), 0.55, radius)
	_add_visual_effect("dust_stomp", pos, pos, Color("#ffe2a8"), 0.50, radius * 0.9)
	_play_sfx("boss_repulse")
	_spawn_particles(pos, Color("#ffd06b"), 24, 240.0, 0.52, 4.4)
	camera_shake = maxf(camera_shake, 10.5)
	_vibrate_all(0.75, 0.90, 0.30)
	for p in players:
		if _is_player_dead(p):
			continue
		var pp: Vector2 = p["pos"]
		if pp.distance_to(pos) <= radius:
			var out_dir := (pp - pos).normalized() if pp.distance_to(pos) > 1.0 else Vector2.LEFT
			var dealt := _apply_player_damage(p, damage, out_dir, 480.0)
			_apply_stun(p, 0.7)
			if dealt >= 1.0:
				_spawn_floating_text(pp + Vector2(0, -34), "REPOUSSE -%d" % int(round(dealt)), Color("#ffd87a"), 17)


func _trigger_rock_slam(pos: Vector2, radius: float, damage: float) -> void:
	_add_visual_effect("rock_spike", pos, pos, Color("#c99d66"), 0.65, radius)
	_play_sfx("rock_slam")
	_play_sfx("rock_rumble")
	_spawn_particles(pos, Color("#b58b58"), 20, 175.0, 0.55, 4.8)
	camera_shake = maxf(camera_shake, 12.0)
	hitstop_timer = maxf(hitstop_timer, 0.05)
	_vibrate_all(0.85, 0.95, 0.34)
	for p in players:
		if _is_player_dead(p):
			continue
		var pp: Vector2 = p["pos"]
		if pp.distance_to(pos) <= radius:
			var out_dir := (pp - pos).normalized() if pp.distance_to(pos) > 1.0 else Vector2.LEFT
			var dealt := _apply_player_damage(p, damage, out_dir, 340.0)
			_apply_stun(p, 1.3)
			damage_vignette_alpha = maxf(damage_vignette_alpha, 0.65)
			if dealt >= 1.0:
				_spawn_floating_text(pp + Vector2(0, -34), "SEISME -%d" % int(round(dealt)), Color("#ffbe6b"), 17)


func _trigger_frost_nova(pos: Vector2, radius: float, damage: float) -> void:
	_add_visual_effect("frost_nova", pos, pos, Color("#7cd8ff"), 0.65, radius)
	_play_sfx("frost_nova")
	_spawn_particles(pos, Color("#9ee8ff"), 20, 165.0, 0.55, 4.2)
	camera_shake = maxf(camera_shake, 8.5)
	_vibrate_all(0.6, 0.7, 0.28)
	for p in players:
		if _is_player_dead(p):
			continue
		var pp: Vector2 = p["pos"]
		if pp.distance_to(pos) <= radius:
			var out_dir := (pp - pos).normalized() if pp.distance_to(pos) > 1.0 else Vector2.LEFT
			var dealt := _apply_player_damage(p, damage, out_dir, 210.0)
			p["slow_time"] = maxf(float(p["slow_time"]), 3.5)
			if dealt >= 1.0:
				_spawn_floating_text(pp + Vector2(0, -34), "GEL -%d" % int(round(dealt)), Color("#9ee8ff"), 16)


func _trigger_explosion(pos: Vector2, radius: float, damage: float, apply_burn: bool) -> void:
	_add_visual_effect("explosion2", pos, pos, Color("#ff6b2b"), 0.62, radius)
	_spawn_battle_remain(pos, "scorch", clampf(radius / 95.0, 0.85, 1.45), false, true)
	_play_sfx("explosion_bomb")
	_spawn_particles(pos, Color("#ff8c38"), 24, 210.0, 0.6, 5.0)
	_spawn_particles(pos, Color("#3a3230"), 12, 130.0, 0.75, 6.0, -35.0)
	camera_shake = maxf(camera_shake, 13.5)
	hitstop_timer = maxf(hitstop_timer, 0.06)
	screen_flash_color = Color(1.0, 0.52, 0.16)
	screen_flash_alpha = maxf(screen_flash_alpha, 0.34)
	_vibrate_all(0.85, 1.0, 0.36)
	for p in players:
		if _is_player_dead(p):
			continue
		var pp: Vector2 = p["pos"]
		if pp.distance_to(pos) <= radius:
			var kb_dir := (pp - pos).normalized() if pp.distance_to(pos) > 1.0 else Vector2.LEFT
			var incoming := _apply_player_damage(p, damage, kb_dir, 320.0)
			damage_vignette_alpha = maxf(damage_vignette_alpha, 0.7)
			if incoming >= 1.0:
				_spawn_floating_text(pp + Vector2(randf_range(-10, 10), -30), "BOOM -%d" % int(round(incoming)), Color("#ff6b3d"), 17)
			if apply_burn:
				_apply_burn(p, 3.5)
	if not players.is_empty():
		_damage_destructibles_near(pos, radius, damage * 1.5, players[0])
	for ti_ex in range(barbarian_totems.size() - 1, -1, -1):
		if Vector2(barbarian_totems[ti_ex]["pos"]).distance_to(pos) <= radius:
			_damage_totem(int(barbarian_totems[ti_ex]["id"]), damage)


func _find_passable_near(base: Vector2, max_offset: float = 160.0) -> Vector2:
	if world_gen.is_passable_terrain(base):
		return base
	for dy in [0.0, -48.0, 48.0, -96.0, 96.0, -144.0, 144.0]:
		if absf(dy) > max_offset:
			continue
		var cand := base + Vector2(0.0, dy)
		if world_gen.is_passable_terrain(cand):
			return cand
	return base


func _trigger_panic_horde(title: String, speaker: String, shout: String, swarm_members: Array, party_pos: Vector2, biome: String) -> void:
	var spawn_y := party_pos.y
	var npc_start := _find_passable_near(Vector2(party_pos.x + 410.0, spawn_y), 144.0)
	var npc_target := _find_passable_near(Vector2(party_pos.x - 520.0, spawn_y), 144.0)
	npcs.append({
		"name": speaker,
		"pos": npc_start,
		"home": npc_start,
		"variant": 0,
		"line": shout,
		"moving": true,
		"flip_x": true,
		"timer": 0.0,
		"target": npc_target,
		"guide_walk": false,
		"panic": true,
		"speed": 205.0,
		"life": 5.5,
		"dust_timer": 0.0,
	})
	panic_events.append({
		"title": title,
		"delay": 1.25,
		"burst2_delay": 0.55,
		"stage": 0,
		"origin_x": party_pos.x + 430.0,
		"origin_y": spawn_y,
		"biome": biome,
		"members": swarm_members.duplicate(),
	})
	camera_shake = maxf(camera_shake, 6.0)
	_play_sfx("alert_horde")
	_vibrate_all(0.35, 0.55, 0.35)
	_show_message("⚠ %s" % title)


func _update_panic_events(delta: float) -> void:
	for i in range(panic_events.size() - 1, -1, -1):
		var pe: Dictionary = panic_events[i]
		var members: Array = pe.get("members", [])
		var total := members.size()
		var split_idx := int(ceil(float(total) * 0.6))
		var ox := float(pe["origin_x"])
		var oy := float(pe["origin_y"])
		var pbiome := str(pe["biome"])
		if int(pe["stage"]) == 0:
			pe["delay"] = float(pe["delay"]) - delta
			if float(pe["delay"]) <= 0.0:
				for mi in range(mini(split_idx, total)):
					var mtype := str(members[mi])
					var mpos := _find_passable_near(Vector2(ox + randf_range(0.0, 170.0), oy + randf_range(-120.0, 120.0)), 150.0)
					var se := _spawn_enemy_type(mtype, mpos, pbiome, true, mpos)
					se["spawn_charge_time"] = 1.9
					se["event_tag"] = true
					if mtype in ["gobelin_horde", "bat", "spider"]:
						se["hp"] = float(se["hp"]) * 0.62
						se["max_hp"] = float(se["max_hp"]) * 0.62
						se["display_hp"] = se["max_hp"]
				_vibrate_all(0.55, 0.85, 0.45)
				camera_shake = maxf(camera_shake, 9.0)
				screen_flash_color = Color(1.0, 0.22, 0.16)
				screen_flash_alpha = maxf(screen_flash_alpha, 0.24)
				_show_message("ALERTE : LA HORDE EST LA !!")
				pe["stage"] = 1
		else:
			pe["burst2_delay"] = float(pe["burst2_delay"]) - delta
			if float(pe["burst2_delay"]) <= 0.0:
				for mi in range(split_idx, total):
					var mtype := str(members[mi])
					var mpos := _find_passable_near(Vector2(ox + randf_range(90.0, 240.0), oy + randf_range(-130.0, 130.0)), 150.0)
					var se := _spawn_enemy_type(mtype, mpos, pbiome, true, mpos)
					se["spawn_charge_time"] = 1.9
					se["event_tag"] = true
					if mtype in ["gobelin_horde", "bat", "spider"]:
						se["hp"] = float(se["hp"]) * 0.62
						se["max_hp"] = float(se["max_hp"]) * 0.62
						se["display_hp"] = se["max_hp"]
				panic_events.remove_at(i)


func _spawn_enemy_type(type_id: String, at: Vector2, biome: String = "plains", start_aggro: bool = false, run_in_from: Vector2 = Vector2.INF) -> Dictionary:
	var t: Dictionary = ENEMY_TYPES.get(type_id, ENEMY_TYPES["gobelin"])
	var zone_tier: int = world_gen.get_distance_tier(at)
	var coop_count := maxi(1, players.size())
	var coop_hp_mult := 1.0 + float(coop_count - 1) * 0.45
	var coop_dmg_mult := 1.0 + float(coop_count - 1) * 0.12
	var tier_scale := 1.0 + float(zone_tier - 1) * 0.22
	var max_hp := float(t["hp"]) * tier_scale * coop_hp_mult
	var spawn_charge := 0.0
	if run_in_from != Vector2.INF:
		spawn_charge = 1.2
		_add_visual_effect("ring", run_in_from, run_in_from, Color("#d9c29c"), 0.45, 58.0)
		_spawn_particles(run_in_from, Color("#d9c8a8"), 8, 90.0, 0.4, 3.2)
	var e := {
		"id": next_enemy_id,
		"name": str(t["name"]),
		"type_id": type_id,
		"biome": biome,
		"level": int(t["level"]) + (zone_tier - 1),
		"pos": at,
		"home_pos": at,
		"wander_target": at,
		"wander_timer": randf_range(1.2, 3.2),
		"is_wandering": false,
		"guard_stationary": false,
		"spawn_charge_time": spawn_charge,
		"current_target_device": -999,
		"hp": max_hp,
		"max_hp": max_hp,
		"damage": float(t["damage"]) * tier_scale * coop_dmg_mult,
		"armor": float(t["armor"]),
		"speed": float(t["speed"]),
		"attack_speed": float(t["attack_speed"]),
		"attack_range": float(t["attack_range"]),
		"aggro_range": float(t["aggro_range"]),
		"aggro_active": start_aggro,
		"ranged": bool(t["ranged"]),
		"neutral": bool(t["neutral"]),
		"explosive": bool(t.get("explosive", false)),
		"size_mult": float(t["size_mult"]),
		"xp": int(round(float(t["xp"]) * tier_scale)),
		"boss": false,
		"attack_cd": 0.0,
		"attack_windup": 0.0,
		"ability_cd": randf_range(1.8, 3.2),
		"step_timer": 0.35,
		"heavy_walker": type_id in ["ogre_elite", "golem_neutre", "blood_monster"],
		"stun_time": 0.0,
		"slow_time": 0.0,
		"taunt_time": 0.0,
		"taunt_device": -999,
		"strike_count": 0,
		"aggro": {},
		"facing": Vector2.LEFT,
		"walk_phase": 0.0,
		"step_index": 0,
		"attack_anim": 0.0,
		"hurt_flash": 0.0,
		"knockback_vel": Vector2.ZERO,
		"display_hp": max_hp,
	}
	enemies.append(e)
	next_enemy_id += 1
	return e


func _spawn_enemy(at: Vector2) -> void:
	var types := ["gobelin", "loup", "archer_brigand", "chevalier"]
	_spawn_enemy_type(types[randi_range(0, types.size() - 1)], at, world_gen.get_biome(at))


func _create_boss_entry(bname: String, dkey: String, biome: String, bpos: Vector2, level: int, hp: float, dmg: float, spawn_charge: float = 0.0) -> Dictionary:
	return {
		"id": next_enemy_id,
		"name": bname,
		"biome": biome,
		"level": level,
		"armor": 0.18,
		"attack_speed": 1.3,
		"attack_range": 68.0,
		"aggro_range": 420.0,
		"aggro_active": true,
		"ranged": false,
		"neutral": false,
		"size_mult": 1.0,
		"dungeon_key": dkey,
		"boss_point": bpos,
		"pos": bpos,
		"home_pos": bpos,
		"wander_target": bpos,
		"wander_timer": 99.0,
		"is_wandering": false,
		"guard_stationary": true,
		"spawn_charge_time": spawn_charge,
		"current_target_device": -999,
		"hp": hp,
		"max_hp": hp,
		"damage": dmg,
		"speed": 68.0,
		"xp": 180,
		"boss": true,
		"reinforcements_called": false,
		"attack_cd": 0.0,
		"attack_windup": 0.0,
		"ability_cd": randf_range(1.8, 3.2),
		"step_timer": 0.35,
		"heavy_walker": true,
		"stun_time": 0.0,
		"slow_time": 0.0,
		"taunt_time": 0.0,
		"taunt_device": -999,
		"strike_count": 0,
		"aggro": {},
		"facing": Vector2.LEFT,
		"walk_phase": 0.0,
		"step_index": 0,
		"attack_anim": 0.0,
		"hurt_flash": 0.0,
		"knockback_vel": Vector2.ZERO,
		"display_hp": hp,
	}


func _spawn_dungeon_boss(poi: Dictionary) -> void:
	var biome := str(poi.get("biome", "plains"))
	var bpos: Vector2 = poi["boss_point"]
	var dkey := str(poi["key"])
	var tier: int = world_gen.get_distance_tier(bpos)
	var coop_count := maxi(1, players.size())
	var scale := 1.0 + float(tier - 1) * 0.22
	var coop_hp := 1.0 + float(coop_count - 1) * 0.45
	var hp := (580.0 + float(coop_count) * 180.0) * scale * (0.85 if dkey == "chapter1_castle" else 1.0)
	_play_jingle("alert_boss")
	if dkey == "chapter1_castle":
		# Double Castle Boss: Capitaine Noir (GiantRedSamurai) & Seigneur d'Azur (GiantBlueSamurai)!
		var p1 := bpos + Vector2(0.0, -140.0)
		var p2 := bpos + Vector2(0.0, 140.0)
		enemies.append(_create_boss_entry("Capitaine Noir", dkey, biome, p1, int(poi.get("level", 7)), hp, 22.0 * scale * (1.0 + float(coop_count - 1) * 0.08), 1.4))
		next_enemy_id += 1
		enemies.append(_create_boss_entry("Seigneur d'Azur", dkey, biome, p2, int(poi.get("level", 7)), hp * 0.92, 20.0 * scale * (1.0 + float(coop_count - 1) * 0.08), 1.4))
		next_enemy_id += 1
		_spawn_enemy_type("gobelin_horde", p1 + Vector2(-72.0, -50.0), biome, true, p1)
		_spawn_enemy_type("gobelin_horde", p2 + Vector2(-72.0, 50.0), biome, true, p2)
	else:
		enemies.append(_create_boss_entry(str(poi.get("boss_name", "Gardien de Valombre")), dkey, biome, bpos, int(poi.get("level", 7)), hp * coop_hp * 0.85, 24.0 * scale))
		next_enemy_id += 1


func _spawn_boss() -> void:
	_spawn_dungeon_boss({
		"key": "legacy_boss",
		"biome": "plains",
		"boss_name": "Ogre, gardien de Valombre",
		"boss_point": BOSS_POINT,
	})


func _update_enemies(delta: float) -> void:
	for enemy_index in range(enemies.size() - 1, -1, -1):
		var enemy: Dictionary = enemies[enemy_index]
		if _is_enemy_entering(enemy):
			var et := float(enemy["entry_time"]) - delta
			enemy["entry_time"] = maxf(0.0, et)
			var emode := str(enemy.get("entry_mode", ""))
			var edur := maxf(0.05, float(enemy.get("entry_duration", 0.85)))
			var tgt_p: Vector2 = enemy.get("entry_target_pos", enemy["pos"])
			if enemy.has("cart_local_offset") and not moving_cart.is_empty():
				tgt_p = Vector2(moving_cart["pos"]) + Vector2(enemy["cart_local_offset"])
				enemy["entry_target_pos"] = tgt_p
			if emode == "drop_in":
				enemy["pos"] = tgt_p
			elif emode == "fly_in":
				var start_p: Vector2 = enemy.get("entry_start_pos", tgt_p)
				var prog := clampf(1.0 - maxf(0.0, et) / edur, 0.0, 1.0)
				var ease_out := 1.0 - pow(1.0 - prog, 2.0)
				enemy["pos"] = start_p.lerp(tgt_p, ease_out)
				enemy["walk_phase"] = float(enemy.get("walk_phase", 0.0)) + delta * 11.0
				if tgt_p.distance_to(start_p) > 1.0:
					enemy["facing"] = (tgt_p - start_p).normalized()
			if et <= 0.0:
				enemy["pos"] = tgt_p
				enemy["entry_time"] = 0.0
				enemy["entry_mode"] = ""
				enemy.erase("cart_local_offset")
				if emode == "drop_in":
					_add_visual_effect("dust_stomp", tgt_p, tgt_p, Color("#d4c2a2"), 0.42, 68.0)
					_spawn_particles(tgt_p, Color("#d4c2a2"), 12, 115.0, 0.42, 3.6)
					_play_sfx("heavy_stomp")
					camera_shake = maxf(camera_shake, 4.5)
				elif emode == "fly_in":
					_add_visual_effect("ring", tgt_p, tgt_p, Color("#9eb8ff"), 0.30, 44.0)
					_play_sfx("dash")
			continue
		enemy["attack_cd"] = maxf(0.0, float(enemy["attack_cd"]) - delta)
		enemy["stun_time"] = maxf(0.0, float(enemy["stun_time"]) - delta)
		enemy["slow_time"] = maxf(0.0, float(enemy["slow_time"]) - delta)
		enemy["taunt_time"] = maxf(0.0, float(enemy["taunt_time"]) - delta)
		enemy["combo_fx_cd"] = maxf(0.0, float(enemy.get("combo_fx_cd", 0.0)) - delta)
		# Bleed DoT processing (stacks up to 10x from Assassin!)
		var b_time := float(enemy.get("bleed_time", 0.0))
		if b_time > 0.0:
			b_time = maxf(0.0, b_time - delta)
			enemy["bleed_time"] = b_time
			var b_tick := maxf(0.0, float(enemy.get("bleed_tick", 0.5)) - delta)
			if b_tick <= 0.0:
				var stacks := int(enemy.get("bleed_stacks", 0))
				var b_pow := float(enemy.get("bleed_power", 1.0))
				var b_dmg := 1.25 * float(stacks) * b_pow
				enemy["hp"] = float(enemy["hp"]) - b_dmg
				enemy["bleed_tick"] = 0.5
				var b_owner_idx := _find_player(int(enemy.get("bleed_owner", -999)))
				if b_owner_idx != -1:
					var bo: Dictionary = players[b_owner_idx]
					bo["stat_damage_dealt"] = float(bo.get("stat_damage_dealt", 0.0)) + b_dmg
					if int(bo.get("class_id", -1)) in [0, 1, 2]:
						_charge_ulti(bo, b_dmg * 0.20)
				_spawn_floating_text(Vector2(enemy["pos"]) + Vector2(randf_range(-8, 8), -20), "-%d" % maxi(1, int(round(b_dmg))), Color("#ff5e6e"), 11)
				_spawn_particles(Vector2(enemy["pos"]), Color("#d62839"), 2, 40.0, 0.3, 2.2)
			else:
				enemy["bleed_tick"] = b_tick
			if b_time <= 0.0:
				enemy["bleed_stacks"] = 0
		var eb_time := float(enemy.get("burn_time", 0.0))
		if eb_time > 0.0:
			eb_time = maxf(0.0, eb_time - delta)
			enemy["burn_time"] = eb_time
			var eb_tick := maxf(0.0, float(enemy.get("burn_tick", 0.55)) - delta)
			if eb_tick <= 0.0:
				var eb_pow := float(enemy.get("burn_power", 1.0))
				var eb_dmg := 3.2 * eb_pow
				enemy["hp"] = float(enemy["hp"]) - eb_dmg
				enemy["burn_tick"] = 0.55
				var eb_owner := int(enemy.get("burn_owner", -999))
				if eb_owner != -999:
					var e_threat: Dictionary = enemy["aggro"]
					e_threat[eb_owner] = float(e_threat.get(eb_owner, 0.0)) + eb_dmg
					var eb_owner_idx := _find_player(eb_owner)
					if eb_owner_idx != -1:
						var ebo: Dictionary = players[eb_owner_idx]
						ebo["stat_damage_dealt"] = float(ebo.get("stat_damage_dealt", 0.0)) + eb_dmg
						if int(ebo.get("class_id", -1)) in [0, 1, 2]:
							_charge_ulti(ebo, eb_dmg * 0.20)
				_spawn_floating_text(Vector2(enemy["pos"]) + Vector2(randf_range(-8, 8), -24), "-%d" % maxi(1, int(round(eb_dmg))), Color("#ff8f33"), 11)
				_spawn_particles(Vector2(enemy["pos"]), Color("#ff7b24"), 3, 55.0, 0.32, 2.5, -45.0)
			else:
				enemy["burn_tick"] = eb_tick
		enemy["attack_anim"] = maxf(0.0, float(enemy.get("attack_anim", 0.0)) - delta * 4.2)
		enemy["hurt_flash"] = maxf(0.0, float(enemy.get("hurt_flash", 0.0)) - delta * 5.5)
		var e_kb: Vector2 = enemy.get("knockback_vel", Vector2.ZERO)
		if e_kb.length_squared() > 4.0:
			enemy["pos"] = _apply_knockback_step(Vector2(enemy["pos"]), e_kb, delta, 26.0 if bool(enemy["boss"]) else 13.0)
			enemy["knockback_vel"] = e_kb.move_toward(Vector2.ZERO, 880.0 * delta)
		else:
			enemy["knockback_vel"] = Vector2.ZERO
		var e_hp := float(enemy["hp"])
		var e_disp := float(enemy.get("display_hp", e_hp))
		enemy["display_hp"] = lerpf(e_disp, e_hp, clampf(delta * 5.5, 0.0, 1.0)) if e_disp > e_hp else e_hp

		if float(enemy["hp"]) <= 0.0:
			var death_pos: Vector2 = enemy["pos"]
			_spawn_particles(death_pos, Color("#d9655b") if not bool(enemy["boss"]) else Color("#ffcf6b"), 26 if bool(enemy["boss"]) else 12, 160.0 if bool(enemy["boss"]) else 110.0, 0.65, 4.2)
			if bool(enemy.get("explosive", false)):
				_spawn_hazard_zone(death_pos, 105.0, 0.65, 22.0, true)
				_spawn_floating_text(death_pos + Vector2(0, -34), "CA VA EXPLOSER !", Color("#ff8a33"), 14)
			if bool(enemy["boss"]):
				hitstop_timer = maxf(hitstop_timer, 0.055)
				_play_jingle("boss_death")
				_play_sfx("explosion_bomb")
				var dkey := str(enemy.get("dungeon_key", ""))
				var other_boss_alive := false
				for oe in enemies:
					if oe != enemy and bool(oe.get("boss", false)) and str(oe.get("dungeon_key", "")) == dkey and float(oe["hp"]) > 0.0:
						other_boss_alive = true
						break
				if dkey == "chapter2_kennel":
					ch2_varkor_defeated = true
					active_dungeons.erase(dkey)
					cleared_dungeons[dkey] = true
					if castle_gates.has("kennel_exit_gate"):
						castle_gates["kennel_exit_gate"]["open"] = true
						_sync_castle_dynamic_blocks()
						_play_sfx("gate_open")
						_add_visual_effect("ring", Vector2(castle_gates["kennel_exit_gate"]["rect"].get_center()), Vector2(castle_gates["kennel_exit_gate"]["rect"].get_center()), Color("#6be0ff"), 0.8, 170.0)
					_spawn_floating_text(death_pos + Vector2(0, -40), "VARKOR VAINCU !", Color("#ffe67d"), 22)
					_show_message("VARKOR VAINCU ! Passage vers les Remparts ouvert !")
				elif not other_boss_alive:
					if not dkey.is_empty():
						active_dungeons.erase(dkey)
						if dkey == "chapter2_throne":
							dungeon_drops[dkey] = Vector2(130.0 * 64.0, 6.5 * 64.0)
							if castle_gates.has("throne_entry_gate"):
								castle_gates["throne_entry_gate"]["open"] = true
								_sync_castle_dynamic_blocks()
								_play_sfx("gate_open")
						else:
							dungeon_drops[dkey] = enemy.get("boss_point", death_pos)
					boss_defeated = true
					boss_drop_taken = false
					_spawn_floating_text(death_pos + Vector2(0, -40), "BOSS VAINCUS !", Color("#ffe67d"), 22)
				else:
					_spawn_floating_text(death_pos + Vector2(0, -40), "1 BOSS VAINCU !", Color("#ffe67d"), 19)
				camera_shake = maxf(camera_shake, 10.0)
				_vibrate_all(0.8, 0.95, 0.35)
				for player in players:
					_award_xp(player, int(enemy["xp"]))
			else:
				_play_sfx("enemy_death")
				if str(enemy.get("type_id", "")) in ["ogre_elite", "blood_monster", "chevalier"]:
					hitstop_timer = maxf(hitstop_timer, 0.04)
				for player in players:
					_award_xp(player, int(enemy["xp"]))
			_spawn_dying_enemy(enemy)
			enemies.remove_at(enemy_index)
			continue

		var target := _enemy_target(enemy)
		if target.is_empty() or float(enemy["stun_time"]) > 0.0:
			continue
		var target_pos: Vector2 = target["pos"]
		var enemy_pos: Vector2 = enemy["pos"]

		# Aggro radius & Neutral monster check (monsters ONLY attack when aggroed!)
		var aggro_active := bool(enemy.get("aggro_active", true))
		var aggro_range := float(enemy.get("aggro_range", 260.0))
		if not aggro_active:
			if not bool(enemy.get("neutral", false)) and enemy_pos.distance_to(target_pos) <= aggro_range:
				enemy["aggro_active"] = true
				enemy["is_wandering"] = false
				aggro_active = true
				_play_sfx("enemy_aggro")
				_spawn_floating_text(enemy_pos + Vector2(0, -34), "!", Color("#ff6859"), 18)
				# Alert nearby packmates!
				for ally_e in enemies:
					if ally_e != enemy and not bool(ally_e.get("neutral", false)) and Vector2(ally_e["pos"]).distance_to(enemy_pos) <= 230.0:
						ally_e["aggro_active"] = true
						ally_e["is_wandering"] = false
			else:
				# Gentle idle patrol / wandering around home_pos (except bosses & stationary guards!)
				if not bool(enemy.get("boss", false)) and not bool(enemy.get("guard_stationary", false)):
					var wt: Vector2 = enemy.get("wander_target", enemy_pos)
					if enemy_pos.distance_to(wt) > 6.0:
						var wdir := (wt - enemy_pos).normalized()
						var wnext := enemy_pos.move_toward(wt, float(enemy["speed"]) * 0.42 * delta)
						if world_gen.is_passable_terrain(wnext):
							enemy["pos"] = _resolve_destructible_collision(world_gen.resolve_building_collision(wnext, 13.0), 13.0)
							enemy["facing"] = wdir
							enemy["walk_phase"] = float(enemy.get("walk_phase", 0.0)) + delta * 5.0
							enemy["is_wandering"] = true
						else:
							enemy["wander_target"] = enemy_pos
							enemy["wander_timer"] = 0.6
							enemy["is_wandering"] = false
					else:
						enemy["is_wandering"] = false
						var wtimer := float(enemy.get("wander_timer", 2.0)) - delta
						if wtimer <= 0.0:
							var home_w: Vector2 = enemy.get("home_pos", enemy_pos)
							var ang := randf() * TAU
							var dist := randf_range(65.0, 110.0)
							var cand := home_w + Vector2(cos(ang), sin(ang)) * dist
							if world_gen.is_passable_terrain(cand):
								enemy["wander_target"] = _resolve_destructible_collision(world_gen.resolve_building_collision(cand, 13.0), 13.0)
							enemy["wander_timer"] = randf_range(1.8, 4.0)
						else:
							enemy["wander_timer"] = wtimer
				continue

		# Leash back to home_pos if dragged far away from camp
		if enemy.has("home_pos") and not bool(enemy["boss"]) and not bool(enemy.get("event_tag", false)):
			var home: Vector2 = enemy["home_pos"]
			if enemy_pos.distance_to(home) > 740.0 and enemy_pos.distance_to(target_pos) > 340.0:
				enemy["aggro_active"] = false
				enemy["aggro"] = {}
				enemy["pos"] = enemy_pos.move_toward(home, float(enemy["speed"]) * 1.4 * delta)
				continue

		var to_target := target_pos - enemy_pos
		if to_target.length_squared() > 1.0:
			enemy["facing"] = to_target.normalized()
		var distance := enemy_pos.distance_to(target_pos)
		var atk_range := float(enemy.get("attack_range", 38.0))
		var is_ranged := bool(enemy.get("ranged", false))
		var stop_dist := atk_range * 0.88 if is_ranged else maxf(34.0, atk_range)
		if distance > stop_dist:
			var speed := float(enemy["speed"])
			var charge_t := float(enemy.get("spawn_charge_time", 0.0))
			if charge_t > 0.0:
				enemy["spawn_charge_time"] = maxf(0.0, charge_t - delta)
				speed *= 1.45 # Brisk sprint-in from scenery gate/forest!
			if float(enemy["slow_time"]) > 0.0:
				speed *= 0.45
			var moved_pos := enemy_pos.move_toward(target_pos, speed * delta)
			enemy["pos"] = world_gen.resolve_building_collision(moved_pos, 26.0 if bool(enemy["boss"]) else 13.0)
			enemy["walk_phase"] = float(enemy.get("walk_phase", 0.0)) + delta * (8.5 if not bool(enemy["boss"]) else 5.5)
			# Heavy monster footstep tremor + dust puff!
			if (bool(enemy.get("boss", false)) or bool(enemy.get("heavy_walker", false))) and distance <= 520.0:
				var st := float(enemy.get("step_timer", 0.35)) - delta
				if st <= 0.0:
					enemy["step_timer"] = 0.50
					var prox := clampf(1.0 - distance / 520.0, 0.2, 1.0)
					camera_shake = maxf(camera_shake, 2.2 + prox * 2.0)
					_vibrate_all(0.14 * prox, 0.38 * prox, 0.10)
					_add_visual_effect("dust_stomp", enemy_pos + Vector2(0, 14), enemy_pos + Vector2(0, 14), Color("#d4c2a2"), 0.38, 44.0)
					_play_sfx("heavy_stomp")
				else:
					enemy["step_timer"] = st
		# Archer kiting backward when players rush in
		if str(enemy.get("type_id", "")) == "archer_brigand" and distance < 130.0:
			var back_pos: Vector2 = enemy_pos - Vector2(enemy["facing"]) * float(enemy["speed"]) * 0.6 * delta
			if world_gen.is_passable_terrain(back_pos):
				enemy["pos"] = world_gen.resolve_building_collision(back_pos, 13.0)

		# Monster strategic special spells (chain lightning, poison pools, rock slam, frost nova, knight charge!)
		if bool(enemy.get("boss", false)) and enemy.has("wow_pattern"):
			_update_boss_wow_rotation(enemy, target_pos, distance, delta)
		else:
			var ab_cd := float(enemy.get("ability_cd", 3.0)) - delta
			if ab_cd <= 0.0 and not _is_player_dead(target):
				var et := str(enemy.get("type_id", ""))
				if bool(enemy.get("boss", false)):
					enemy["ability_cd"] = 3.2
					enemy["strike_count"] = int(enemy["strike_count"]) + 1
					var is_blue := str(enemy.get("name", "")).contains("Azur")
					if is_blue:
						if int(enemy["strike_count"]) % 2 == 0:
							_spawn_hazard_zone(target_pos, 135.0, 0.9, 28.0, false, "frost_nova")
						else:
							_spawn_enemy_projectile("chain_orb", enemy_pos, target_pos - enemy_pos, 290.0, 22.0)
					else:
						if int(enemy["strike_count"]) % 2 == 0:
							_spawn_hazard_zone(target_pos, 128.0, 0.95, 30.0, false, "rock_slam")
						else:
							_spawn_hazard_zone(target_pos, 118.0, 0.9, 26.0, true, "fire_bomb")
				elif et == "chevalier" and distance >= 90.0 and distance <= 260.0:
					enemy["ability_cd"] = 4.5
					_spawn_enemy_charge(enemy_pos, target_pos - enemy_pos, minf(270.0, distance + 45.0), 0.75, float(enemy["damage"]) * 1.15, int(enemy.get("id", -1)))
				elif et in ["ogre_elite", "golem_neutre"] and distance <= 220.0:
					enemy["ability_cd"] = 4.4
					_spawn_hazard_zone(target_pos, 120.0, 0.95, float(enemy["damage"]) * 1.05, false, "rock_slam")
				elif et == "blood_monster" and distance <= 165.0:
					enemy["ability_cd"] = 4.2
					_add_visual_effect("slash_circular", enemy_pos, enemy_pos, Color("#ff4757"), 0.45, 130.0)
					_spawn_poison_pool(enemy_pos, 82.0, 4.5)
					for p_bm in players:
						if not _is_player_dead(p_bm) and Vector2(p_bm["pos"]).distance_to(enemy_pos) <= 130.0:
							var bm_dir := (Vector2(p_bm["pos"]) - enemy_pos).normalized()
							_apply_player_damage(p_bm, float(enemy["damage"]) * 0.95, bm_dir, 220.0)
							p_bm["wound_time"] = 4.5
				elif et == "spider" and distance <= 240.0:
					enemy["ability_cd"] = 3.8
					_spawn_enemy_projectile("venom_spit", enemy_pos, target_pos - enemy_pos, 260.0, 9.0)
				elif et == "mage_sombre" and distance <= 320.0:
					enemy["ability_cd"] = 3.6
					enemy["strike_count"] = int(enemy["strike_count"]) + 1
					if int(enemy["strike_count"]) % 2 == 0:
						_spawn_hazard_zone(target_pos, 92.0, 0.95, 20.0, true, "fire_bomb")
					else:
						_spawn_enemy_projectile("chain_orb", enemy_pos, target_pos - enemy_pos, 290.0, float(enemy["damage"]) * 0.9)
				else:
					enemy["ability_cd"] = 0.8
			else:
				enemy["ability_cd"] = ab_cd

		if distance <= stop_dist and float(enemy["attack_cd"]) == 0.0 and not _is_player_dead(target):
			var e_type := str(enemy.get("type_id", ""))
			if bool(enemy.get("explosive", false)):
				_spawn_hazard_zone(enemy_pos, 108.0, 0.72, 26.0, true, "fire_bomb")
				_spawn_floating_text(enemy_pos + Vector2(0, -34), "BOUM !!", Color("#ff6b33"), 16)
				_vibrate_all(0.35, 0.45, 0.16)
				_spawn_dying_enemy(enemy)
				enemies.remove_at(enemy_index)
				continue
			enemy["attack_anim"] = 1.0
			if is_ranged:
				if e_type == "archer_brigand":
					enemy["strike_count"] = int(enemy["strike_count"]) + 1
					if int(enemy["strike_count"]) % 3 == 0:
						_play_sfx("enemy_attack_ranged")
						_spawn_enemy_projectile("frost_bolt", enemy_pos, target_pos - enemy_pos, 380.0, float(enemy["damage"]) * 0.85)
						enemy["attack_cd"] = float(enemy.get("attack_speed", 1.35))
						continue
				_play_sfx("enemy_attack_ranged")
				_add_visual_effect("projectile", enemy_pos, target_pos, Color("#f2a65a"), 0.22, 16.0)
			elif e_type in ["orc", "chevalier"]:
				_play_sfx("enemy_attack_slash")
				_add_visual_effect("slash_arc", enemy_pos, target_pos, Color("#ff8a5c"), 0.28, 56.0)
			elif bool(enemy["boss"]):
				_play_sfx("enemy_attack_slash")
				_add_visual_effect("slash_circular", enemy_pos, enemy_pos, Color("#ff5c66"), 0.36, 95.0)
			elif e_type in ["loup", "gobelin_horde", "bat", "spider"]:
				_play_sfx("enemy_attack_claw")
				_add_visual_effect("claw_double", target_pos, target_pos, Color("#ff7b7b"), 0.24, 46.0)
			else:
				_play_sfx("enemy_attack_slash")
				_add_visual_effect("slash", enemy_pos, target_pos, Color("#f06a5d"), 0.14, 16.0)
			var kb_dir := (target_pos - enemy_pos).normalized() if target_pos.distance_to(enemy_pos) > 1.0 else Vector2.LEFT
			if bool(target.get("is_totem", false)):
				_damage_totem(int(target["totem_id"]), float(enemy["damage"]))
				enemy["attack_cd"] = float(enemy.get("attack_speed", 1.0 if not bool(enemy["boss"]) else 1.3))
				continue
			var kb_pow := 270.0 if (bool(enemy["boss"]) or e_type == "orc") else 145.0
			var incoming_damage := _apply_player_damage(target, float(enemy["damage"]), kb_dir, kb_pow)
			if incoming_damage >= 1.0:
				var hit_lbl := "REPOUSSE -%d" % int(round(incoming_damage)) if e_type == "orc" else "-%d" % int(round(incoming_damage))
				_spawn_floating_text(target_pos + Vector2(randf_range(-10, 10), -26), hit_lbl, Color("#ff7b6b"), 15)
				var is_heavy_hit := bool(enemy["boss"]) or incoming_damage >= float(target["max_hp"]) * 0.12
				camera_shake = maxf(camera_shake, 6.5 if is_heavy_hit else 3.2)
				if is_heavy_hit:
					hitstop_timer = maxf(hitstop_timer, 0.045)
					damage_vignette_alpha = maxf(damage_vignette_alpha, 0.65)
					screen_flash_color = Color(1.0, 0.18, 0.15)
					screen_flash_alpha = maxf(screen_flash_alpha, 0.24)
					_vibrate(int(target["device"]), 0.85, 0.95, 0.28)
				else:
					_vibrate(int(target["device"]), 0.45, 0.55, 0.16)
			else:
				_spawn_floating_text(target_pos + Vector2(0, -26), "Bloque", Color("#9be3ff"), 12)
				_vibrate(int(target["device"]), 0.18, 0.12, 0.07)
			enemy["attack_cd"] = float(enemy.get("attack_speed", 1.0 if not bool(enemy["boss"]) else 1.3))
			if e_type == "spider":
				_apply_poison(target, 4.5)
			elif e_type == "mage_sombre":
				_apply_burn(target, 3.8)
			elif bool(enemy["boss"]):
				enemy["strike_count"] = int(enemy["strike_count"]) + 1
				if int(enemy["strike_count"]) % 3 == 0:
					target["wound_time"] = 5.0
					target["slow_time"] = 2.5


func _compute_aggro_score(enemy: Dictionary, player: Dictionary) -> float:
	var threat: Dictionary = enemy["aggro"]
	var dev := int(player["device"])
	var threat_val := float(threat.get(dev, 0.0))
	var dist := Vector2(enemy["pos"]).distance_to(Vector2(player["pos"]))
	var prox_score := clampf(1.0 - dist / 420.0, 0.0, 1.0) * 45.0
	var squishy_score := (1.0 - clampf(float(player.get("armor", 0.0)), 0.0, 0.8)) * 24.0
	var hp_ratio := clampf(float(player["hp"]) / maxf(1.0, float(player["max_hp"])), 0.0, 1.0)
	var wounded_score := (1.0 - hp_ratio) * 28.0
	return threat_val + prox_score + squishy_score + wounded_score


func _enemy_target(enemy: Dictionary) -> Dictionary:
	# Wipe threat for stealthed Assassins so stealth truly drops aggro!
	var threat: Dictionary = enemy["aggro"]
	for p in players:
		if float(p.get("stealth_time", 0.0)) > 0.0:
			threat.erase(int(p["device"]))

	if float(enemy["taunt_time"]) > 0.0:
		var taunt_index := _find_player(int(enemy["taunt_device"]))
		if taunt_index != -1 and float(players[taunt_index]["respawn_time"]) == 0.0 and float(players[taunt_index].get("stealth_time", 0.0)) <= 0.0:
			enemy["current_target_device"] = int(players[taunt_index]["device"])
			return players[taunt_index]

	# Barbarian War Totem grabs aggro when nearby or taunting!
	if not barbarian_totems.is_empty():
		var epos_t: Vector2 = enemy["pos"]
		var pref_tid := int(enemy.get("taunt_totem_id", -1))
		var best_totem: Dictionary = {}
		var best_tdist := INF
		for totem in barbarian_totems:
			if float(totem.get("hp", 0.0)) <= 0.0:
				continue
			var tpos_t: Vector2 = totem["pos"]
			var td := epos_t.distance_to(tpos_t)
			var grab_r := maxf(260.0, float(totem.get("radius", 185.0)) * 1.35)
			if (float(enemy["taunt_time"]) > 0.0 and int(totem["id"]) == pref_tid) or td <= grab_r:
				if td < best_tdist:
					best_tdist = td
					best_totem = totem
		if not best_totem.is_empty():
			return {
				"is_totem": true,
				"totem_id": int(best_totem["id"]),
				"pos": Vector2(best_totem["pos"]),
				"hp": float(best_totem["hp"]),
				"max_hp": float(best_totem["max_hp"]),
				"device": -9999,
			}

	var cur_dev := int(enemy.get("current_target_device", -999))
	var cur_player: Dictionary = {}
	var cur_score := -1.0
	var best_player: Dictionary = {}
	var best_score := -1.0

	for player in players:
		if float(player["respawn_time"]) > 0.0 or float(player.get("stealth_time", 0.0)) > 0.0:
			continue
		var score := _compute_aggro_score(enemy, player)
		if int(player["device"]) == cur_dev:
			cur_player = player
			cur_score = score
		if score > best_score:
			best_score = score
			best_player = player

	if best_player.is_empty():
		return {}
	# 10% pull hysteresis so mobs don't jitter back and forth!
	if not cur_player.is_empty() and int(best_player["device"]) != cur_dev and best_score <= cur_score * 1.10:
		return cur_player
	enemy["current_target_device"] = int(best_player["device"])
	return best_player


func _player_with_highest_threat(enemy: Dictionary) -> Dictionary:
	var threat: Dictionary = enemy["aggro"]
	var best_player: Dictionary = {}
	var best_value := -1.0
	for player in players:
		var value := float(threat.get(int(player["device"]), 0.0))
		if value > best_value:
			best_value = value
			best_player = player
	return best_player if not best_player.is_empty() else players[0]


func _is_enemy_combo_ready(enemy: Dictionary) -> bool:
	return float(enemy.get("stun_time", 0.0)) > 0.0 or float(enemy.get("slow_time", 0.0)) > 0.0 or float(enemy.get("taunt_time", 0.0)) > 0.0


func _is_enemy_entering(enemy: Dictionary) -> bool:
	return float(enemy.get("entry_time", 0.0)) > 0.0


func _configure_enemy_entry(enemy: Dictionary, mode: String, duration: float, start_pos: Vector2, target_pos: Vector2, cart_offset: Vector2 = Vector2.INF) -> void:
	var dur := maxf(0.05, duration)
	enemy["entry_mode"] = mode
	enemy["entry_time"] = dur
	enemy["entry_duration"] = dur
	enemy["entry_start_pos"] = start_pos
	enemy["entry_target_pos"] = target_pos
	if cart_offset != Vector2.INF:
		enemy["cart_local_offset"] = cart_offset
	if mode == "fly_in":
		enemy["pos"] = start_pos
		if target_pos.distance_to(start_pos) > 1.0:
			enemy["facing"] = (target_pos - start_pos).normalized()
	else:
		enemy["pos"] = target_pos


func _damage_enemy(enemy: Dictionary, damage: float, player: Dictionary, allow_combo: bool = false, ulti_scale: float = 1.0) -> void:
	if _is_enemy_entering(enemy):
		return
	var ep: Vector2 = enemy["pos"]
	var triggered_combo := false
	if allow_combo and not player.is_empty() and int(player.get("class_id", -1)) in [0, 1, 2] and _is_enemy_combo_ready(enemy):
		damage *= 1.30
		triggered_combo = true
		if float(enemy.get("combo_fx_cd", 0.0)) <= 0.0:
			enemy["combo_fx_cd"] = 0.35
			_spawn_floating_text(ep + Vector2(0, -48), "★ COMBO ! ★", Color("#ffe06b"), 18)
			_add_visual_effect("ring", ep, ep, Color("#ffe06b"), 0.34, 62.0)
			_spawn_particles(ep, Color("#ffe885"), 12, 145.0, 0.42, 3.8)
			_play_sfx("crit_hit")
			camera_shake = maxf(camera_shake, 4.0)
			_charge_ulti(player, 7.0)
	var final_dmg := maxf(1.0, damage * (1.0 - float(enemy.get("armor", 0.0))))
	enemy["hp"] = float(enemy["hp"]) - final_dmg
	enemy["hurt_flash"] = 1.0
	enemy["aggro_active"] = true # Provokes even neutral monsters!
	_play_enemy_hit_sfx(enemy)
	if not player.is_empty():
		var cid_chg := int(player.get("class_id", -1))
		player["stat_damage_dealt"] = float(player.get("stat_damage_dealt", 0.0)) + final_dmg
		if ulti_scale > 0.0:
			if cid_chg in [0, 1, 2]:
				_charge_ulti(player, clampf(final_dmg * 0.30 * ulti_scale, 2.0 * ulti_scale, 16.0 * ulti_scale))
			elif cid_chg == 4:
				if _is_enemy_combo_ready(enemy):
					_charge_ulti(player, 5.5)
				else:
					_charge_ulti(player, clampf(final_dmg * 0.14 * ulti_scale, 2.0 * ulti_scale, 10.0 * ulti_scale))
			elif cid_chg == 5:
				if _is_enemy_combo_ready(enemy):
					_charge_ulti(player, 5.0)
			elif cid_chg in [6, 7]:
				_charge_ulti(player, clampf(final_dmg * 0.08 * ulti_scale, 1.0 * ulti_scale, 6.0 * ulti_scale))
	# Barbarian War Totem feeds on damage dealt inside its zone!
	for totem in barbarian_totems:
		if float(totem.get("hp", 0.0)) <= 0.0:
			continue
		var tpos_f: Vector2 = totem["pos"]
		if ep.distance_to(tpos_f) <= float(totem.get("radius", 185.0)):
			var is_totem_owner := not player.is_empty() and int(player.get("device", -999)) == int(totem["owner"])
			var feed_ratio := 0.35 if is_totem_owner else 0.15
			var feed_amt := final_dmg * feed_ratio
			var old_thp := float(totem["hp"])
			totem["hp"] = minf(float(totem["max_hp"]), old_thp + feed_amt)
			var actual_feed := float(totem["hp"]) - old_thp
			totem["feed_flash"] = 1.0
			_add_visual_effect("totem_feed", ep, tpos_f, Color("#ff7b42"), 0.28, 12.0)
			if is_totem_owner and ulti_scale > 0.0:
				player["stat_healing_done"] = float(player.get("stat_healing_done", 0.0)) + actual_feed
				_charge_ulti(player, clampf(feed_amt * 0.55, 2.5, 14.0))
	if not bool(enemy.get("boss", false)):
		var kb_dir := (ep - Vector2(player["pos"])).normalized() if ep.distance_to(Vector2(player["pos"])) > 1.0 else Vector2.RIGHT
		var cid_kb := int(player["class_id"])
		var kb_force := 210.0 if cid_kb in [6, 7, 8] else 120.0
		enemy["knockback_vel"] = kb_dir * kb_force
	_spawn_floating_text(ep + Vector2(randf_range(-12, 12), -26), "%d" % int(round(final_dmg)), Color("#ffe885") if triggered_combo else Color("#fff4b3"), 18 if (final_dmg >= 35.0 or triggered_combo) else 14)
	_spawn_particles(ep, Color("#ffdf8a"), 5, 90.0, 0.28, 2.8)
	var threat: Dictionary = enemy["aggro"]
	var dev := int(player["device"])
	# First-hit pull bonus (+25 threat)
	if threat.is_empty():
		threat[dev] = 25.0
	var cid := int(player["class_id"])
	var multiplier := 1.0
	if cid in [6, 7, 8]:
		multiplier = 2.8 # Tanks generate high threat!
	elif cid in [3, 4, 5]:
		multiplier = 0.8 # Healers / supports slightly less
	threat[dev] = float(threat.get(dev, 0.0)) + final_dmg * multiplier
	if bool(enemy.get("boss", false)) and str(enemy.get("dungeon_key", "")) == "chapter1_castle" and not bool(enemy.get("reinforcements_called", false)):
		var e_hp := float(enemy["hp"])
		if e_hp > 0.0 and e_hp <= float(enemy["max_hp"]) * 0.5:
			enemy["reinforcements_called"] = true
			var bpos: Vector2 = enemy.get("boss_point", ep)
			var bbiome := str(enemy.get("biome", "cave"))
			_spawn_enemy_type("archer_brigand", bpos + Vector2(60.0, -120.0), bbiome, true)
			_spawn_enemy_type("archer_brigand", bpos + Vector2(60.0, 120.0), bbiome, true)
			queue_story("Capitaine Noir", 5, ["Archers, a l'attaque !"], false)
	elif bool(enemy.get("boss", false)) and str(enemy.get("name", "")).contains("Commandant") and int(enemy.get("wow_phase", 1)) == 1:
		var c_hp := float(enemy["hp"])
		if c_hp > 0.0 and c_hp <= float(enemy["max_hp"]) * 0.5:
			enemy["wow_phase"] = 2
			enemy["reinforcements_called"] = true
			var fpos := Vector2(130.0 * 64.0, 5.2 * 64.0)
			var coop_c := maxi(1, players.size())
			var flam := _create_boss_entry("Esprit de Braise", "chapter2_throne", "castle_throne", fpos, 8, 520.0 + float(coop_c) * 140.0, 22.0, 0.8)
			flam["wow_pattern"] = ["fire_ring", "repulse_wave"]
			flam["wow_step"] = 0
			flam["wow_cd"] = 2.4
			flam["wow_cast_name"] = ""
			flam["wow_cast_timer"] = 0.0
			flam["wow_cast_max"] = 0.1
			flam["wow_phase"] = 1
			enemies.append(flam)
			next_enemy_id += 1
			screen_flash_color = Color(1.0, 0.45, 0.16)
			screen_flash_alpha = 0.36
			camera_shake = maxf(camera_shake, 11.0)
			_play_jingle("alert_boss")
			_add_visual_effect("explosion2", fpos, fpos, Color("#ff6b2b"), 0.72, 165.0)
			_show_message("PHASE 2 : L'Esprit de Braise s'eveille !")


func _award_xp(player: Dictionary, amount: int) -> void:
	if player.is_empty():
		return
	player["xp"] = int(player["xp"]) + amount
	while int(player["xp"]) >= int(player["next_xp"]):
		player["xp"] = int(player["xp"]) - int(player["next_xp"])
		player["level"] = int(player["level"]) + 1
		player["next_xp"] = int(float(player["next_xp"]) * 1.45)
		player["max_hp"] = float(player["max_hp"]) + 16.0
		player["hp"] = minf(float(player["max_hp"]), float(player["hp"]) + 16.0)
		player["upgrade_choices"] = int(player["upgrade_choices"]) + 1
		player["upgrade_pending"] = true
		player["level_up_flash"] = 2.6
		var pp: Vector2 = player["pos"]
		_add_visual_effect("level_up", pp, pp, Color("#ffe06b"), 1.5, 155.0)
		_play_jingle("level_up")
		_spawn_particles(pp, Color("#ffe885"), 22, 150.0, 1.0, 4.2, -70.0)
		_spawn_particles(pp, Color("#fff8d6"), 10, 110.0, 0.85, 3.2, -85.0)
		_spawn_floating_text(pp + Vector2(0, -46), "★ NIVEAU %d ! ★" % int(player["level"]), Color("#ffe87d"), 26)
		_spawn_floating_text(pp + Vector2(0, -14), "+16 PV  •  +1 POINT", Color("#fff4cc"), 13)
		screen_flash_color = Color(1.0, 0.9, 0.45)
		screen_flash_alpha = maxf(screen_flash_alpha, 0.26)
		camera_shake = maxf(camera_shake, 5.0)
		_vibrate(int(player["device"]), 0.55, 0.35, 0.28)


func _update_turrets(delta: float) -> void:
	for i in range(turrets.size() - 1, -1, -1):
		var turret: Dictionary = turrets[i]
		turret["life"] = float(turret["life"]) - delta
		turret["cooldown"] = maxf(0.0, float(turret["cooldown"]) - delta)
		if float(turret["life"]) <= 0.0:
			turrets.remove_at(i)
			continue
		var t_pos: Vector2 = turret["pos"]
		var t_power := float(turret.get("power", 1.0))
		var is_mega := bool(turret.get("mega", false))
		var owner_index := _find_player(int(turret["owner"]))
		var owner_p: Dictionary = players[owner_index] if owner_index != -1 else {}
		if is_mega:
			var aura_r := float(turret.get("aura_radius", 155.0))
			var a_tick := float(turret.get("aura_tick", 1.5)) - delta
			if a_tick <= 0.0:
				turret["aura_tick"] = 1.5
				for ally in players:
					if not _is_player_dead(ally) and Vector2(ally["pos"]).distance_to(t_pos) <= aura_r:
						_grant_shield(ally, 5.0 * t_power, owner_p)
						_spawn_particles(Vector2(ally["pos"]), Color("#8fd8ff"), 3, 45.0, 0.38, 2.5, -40.0)
			else:
				turret["aura_tick"] = a_tick
		if float(turret["cooldown"]) == 0.0:
			var target_index := _nearest_enemy_index(t_pos, 300.0 if is_mega else 250.0)
			if target_index != -1:
				var t_dmg := (12.5 if is_mega else 10.0) * t_power
				_play_sfx("turret_shot")
				_add_visual_effect("projectile", t_pos, Vector2(enemies[target_index]["pos"]), Color("#ffd27a"), 0.2, 10.0 if is_mega else 8.0)
				if not owner_p.is_empty():
					_damage_enemy(enemies[target_index], t_dmg, owner_p, false, 0.45)
				else:
					enemies[target_index]["hp"] = float(enemies[target_index]["hp"]) - t_dmg
				turret["cooldown"] = 0.55 if is_mega else 0.75


func _update_traps(delta: float) -> void:
	for i in range(traps.size() - 1, -1, -1):
		var trap: Dictionary = traps[i]
		trap["life"] = float(trap["life"]) - delta
		trap["pulse_phase"] = float(trap.get("pulse_phase", 0.0)) + delta * 6.0
		if float(trap["life"]) <= 0.0:
			traps.remove_at(i)
			continue
		var tpos: Vector2 = trap["pos"]
		var detect_r := float(trap.get("detect_radius", 78.0))
		var blast_r := float(trap.get("blast_radius", 122.0))
		var triggered := false
		for enemy in enemies:
			if not _is_enemy_entering(enemy) and float(enemy["hp"]) > 0.0 and Vector2(enemy["pos"]).distance_to(tpos) <= detect_r:
				triggered = true
				break
		if triggered:
			_add_visual_effect("explosion2", tpos, tpos, Color("#ff8c38"), 0.58, blast_r)
			_spawn_battle_remain(tpos, "scorch", 1.05, false, true)
			_play_sfx("explosion_mine")
			_spawn_particles(tpos, Color("#ffaa44"), 20, 190.0, 0.5, 4.4)
			camera_shake = maxf(camera_shake, 8.5)
			hitstop_timer = maxf(hitstop_timer, 0.04)
			_vibrate_all(0.65, 0.8, 0.26)
			var owner_index := _find_player(int(trap["owner"]))
			var tr_power := float(trap.get("power", 1.0))
			var tr_dmg := 58.0 * tr_power
			var mine_hits := 0
			for e_hit in enemies:
				if _is_enemy_entering(e_hit):
					continue
				var ep: Vector2 = e_hit["pos"]
				if float(e_hit["hp"]) > 0.0 and ep.distance_to(tpos) <= blast_r:
					mine_hits += 1
					if owner_index != -1:
						_damage_enemy(e_hit, tr_dmg, players[owner_index], false, 0.0)
						_apply_enemy_burn(e_hit, 3.0, tr_power, int(trap["owner"]))
					else:
						e_hit["hp"] = float(e_hit["hp"]) - tr_dmg
					if not bool(e_hit.get("boss", false)):
						var out_d := (ep - tpos).normalized() if ep.distance_to(tpos) > 1.0 else Vector2.RIGHT
						e_hit["knockback_vel"] = out_d * 250.0
					e_hit["stun_time"] = maxf(float(e_hit["stun_time"]), 1.4 * sqrt(tr_power))
			if owner_index != -1 and mine_hits > 0:
				_charge_ulti(players[owner_index], minf(27.0, float(mine_hits) * 9.0))
			if owner_index != -1:
				_damage_destructibles_near(tpos, blast_r, tr_dmg, players[owner_index])
			traps.remove_at(i)


func _nearest_enemy_index(from: Vector2, max_distance: float) -> int:
	var nearest_index := -1
	var nearest_distance := max_distance
	for i in range(enemies.size()):
		if _is_enemy_entering(enemies[i]):
			continue
		var distance := from.distance_to(Vector2(enemies[i]["pos"]))
		if distance <= nearest_distance:
			nearest_distance = distance
			nearest_index = i
	return nearest_index


func _find_enemy_index_by_id(eid: int) -> int:
	if eid == -1:
		return -1
	for i in range(enemies.size()):
		if int(enemies[i].get("id", -2)) == eid:
			return i
	return -1


func _in_range_enemy_indices(player: Dictionary, max_dist: float) -> Array[int]:
	var ppos: Vector2 = player["pos"]
	var res: Array[int] = []
	for i in range(enemies.size()):
		if not _is_enemy_entering(enemies[i]) and float(enemies[i]["hp"]) > 0.0 and ppos.distance_to(Vector2(enemies[i]["pos"])) <= max_dist:
			res.append(i)
	res.sort_custom(func(a: int, b: int) -> bool: return int(enemies[a].get("id", a)) < int(enemies[b].get("id", b)))
	return res


func _update_player_target(player: Dictionary) -> void:
	var max_r := float(player["attack_range"])
	var ppos: Vector2 = player["pos"]
	var cur_id := int(player.get("target_enemy_id", -1))
	var cur_idx := _find_enemy_index_by_id(cur_id)
	if cur_idx != -1 and not _is_enemy_entering(enemies[cur_idx]) and float(enemies[cur_idx]["hp"]) > 0.0 and ppos.distance_to(Vector2(enemies[cur_idx]["pos"])) <= max_r:
		return
	var nearest := _nearest_enemy_index(ppos, max_r)
	player["target_enemy_id"] = int(enemies[nearest].get("id", -1)) if nearest != -1 else -1


func _update_player_facing_to_target(player: Dictionary) -> void:
	var tid := int(player.get("target_enemy_id", -1))
	var tidx := _find_enemy_index_by_id(tid)
	if tidx != -1 and float(enemies[tidx]["hp"]) > 0.0:
		var to_target := Vector2(enemies[tidx]["pos"]) - Vector2(player["pos"])
		if to_target.length_squared() > 1.0:
			player["facing"] = to_target.normalized()


func _cycle_player_target(player: Dictionary, dir: int) -> void:
	var in_range := _in_range_enemy_indices(player, float(player["attack_range"]))
	if in_range.is_empty():
		player["target_enemy_id"] = -1
		return
	if in_range.size() == 1:
		player["target_enemy_id"] = int(enemies[in_range[0]].get("id", -1))
		return
	var cur_id := int(player.get("target_enemy_id", -1))
	var cur_pos := 0
	for k in range(in_range.size()):
		if int(enemies[in_range[k]].get("id", -2)) == cur_id:
			cur_pos = k
			break
	var next_idx: int = in_range[posmod(cur_pos + dir, in_range.size())]
	player["target_enemy_id"] = int(enemies[next_idx].get("id", -1))
	_play_sfx("target_lock")
	var ep: Vector2 = enemies[next_idx]["pos"]
	_add_visual_effect("ring", ep, ep, Color("#fff0a8"), 0.22, 34.0)


func _get_player_target_index(player: Dictionary, max_dist: float) -> int:
	var ppos: Vector2 = player["pos"]
	var cur_idx := _find_enemy_index_by_id(int(player.get("target_enemy_id", -1)))
	if cur_idx != -1 and not _is_enemy_entering(enemies[cur_idx]) and float(enemies[cur_idx]["hp"]) > 0.0 and ppos.distance_to(Vector2(enemies[cur_idx]["pos"])) <= max_dist:
		return cur_idx
	return _nearest_enemy_index(ppos, max_dist)


func _resolve_destructible_collision(pos: Vector2, radius: float) -> Vector2:
	var result := pos
	for d in destructibles:
		var dp: Vector2 = d["pos"]
		var min_d := radius + float(d.get("radius", 26.0))
		var diff := result - dp
		var dist := diff.length()
		if dist < min_d:
			if dist > 0.001:
				result = dp + (diff / dist) * min_d
			else:
				result = dp + Vector2(-min_d, 0.0)
	return result


func _nearest_destructible_index(from: Vector2, max_distance: float) -> int:
	var best_idx := -1
	var best_dist := max_distance
	for i in range(destructibles.size()):
		var dist := from.distance_to(Vector2(destructibles[i]["pos"]))
		if dist <= best_dist:
			best_dist = dist
			best_idx = i
	return best_idx


func _damage_destructible(idx: int, dmg: float, _player: Dictionary) -> void:
	if idx < 0 or idx >= destructibles.size():
		return
	var d: Dictionary = destructibles[idx]
	var dp: Vector2 = d["pos"]
	d["hp"] = float(d["hp"]) - dmg
	d["hurt_flash"] = 1.0
	_spawn_particles(dp, Color("#c9975b"), 8, 95.0, 0.36, 3.2)
	_spawn_floating_text(dp + Vector2(0, -24), "-%d" % int(round(dmg)), Color("#ffe0a8"), 13)
	if float(d["hp"]) <= 0.0:
		_play_sfx("crate_break")
		_spawn_battle_remain(dp, "crate_debris", 1.0, false, false)
		_spawn_particles(dp, Color("#a67138"), 16, 140.0, 0.52, 4.0)
		_spawn_floating_text(dp + Vector2(0, -34), "CASSE !", Color("#ffe67d"), 16)
		camera_shake = maxf(camera_shake, 3.5)
		destructibles.remove_at(idx)
	else:
		_play_sfx("crate_hit")


func _damage_destructibles_near(center: Vector2, radius: float, dmg: float, player: Dictionary) -> void:
	for i in range(destructibles.size() - 1, -1, -1):
		if Vector2(destructibles[i]["pos"]).distance_to(center) <= radius:
			_damage_destructible(i, dmg, player)


func _party_near(point: Vector2, radius: float) -> bool:
	for player in players:
		if float(player["respawn_time"]) == 0.0 and Vector2(player["pos"]).distance_to(point) <= radius:
			return true
	return false


func _update_camera(delta: float = 0.016, snap: bool = false) -> void:
	if cinematic_active and cinematic_use_camera:
		if snap:
			camera_position = cinematic_camera_target
		else:
			camera_position = camera_position.lerp(cinematic_camera_target, clampf(delta * 4.5, 0.0, 1.0))
		return
	if players.is_empty():
		camera_position = world_gen.start_pos
		return
	var target := _party_center()
	if snap:
		camera_position = target
	else:
		camera_position = camera_position.lerp(target, clampf(delta * 7.5, 0.0, 1.0))


func _party_center() -> Vector2:
	if players.is_empty():
		return PARTY_START
	var center := Vector2.ZERO
	for player in players:
		center += Vector2(player["pos"])
	return center / float(players.size())


func _key_just_pressed(key: int) -> bool:
	return just_keys.has(key)


func _draw() -> void:
	match state:
		"title", "load_game", "new_name", "player_count", "hero_select", "ready_confirm", "menu":
			_draw_menu()
		"intro_story":
			IntroRenderer.draw_intro(self, self, get_viewport_rect().size)
		"level_up":
			_draw_world()
			_draw_hud()
			UIRenderer.draw_level_up_overlay(self, self, get_viewport_rect().size)
		"chapter_clear":
			_draw_world()
			_draw_hud()
			UIRenderer.draw_chapter_clear_overlay(self, self, get_viewport_rect().size)
		"chapter_select":
			UIRenderer.draw_chapter_select_screen(self, self, get_viewport_rect().size)
		"pause":
			_draw_world()
			_draw_hud()
			UIRenderer.draw_pause_overlay(self, self, get_viewport_rect().size)
		_:
			_draw_world()
			_draw_hud()


func _draw_menu() -> void:
	UIRenderer.draw_menu_screen(self, self, get_viewport_rect().size)


func _draw_world() -> void:
	WorldRenderer.draw_world(self, self, get_viewport_rect().size)


func _draw_hud() -> void:
	UIRenderer.draw_hud(self, self, get_viewport_rect().size)


func _draw_effects() -> void:
	WorldRenderer.draw_effects(self, self)


func _screen(world_position: Vector2) -> Vector2:
	var shake := Vector2.ZERO
	if camera_shake > 0.05:
		shake = Vector2(sin(game_time * 67.0), cos(game_time * 59.0)) * camera_shake
	return world_position - camera_position + get_viewport_rect().size * 0.5 + shake


# ============================================================================
# CHAPTER 2: "LE CHATEAU ASSIEGE" — CINEMATICS, PUZZLES, CART & WOW BOSSES
# ============================================================================

func _reset_chapter2_state() -> void:
	cinematic_active = false
	cinematic_steps.clear()
	cinematic_step_idx = 0
	cinematic_step_timer = 0.0
	cinematic_use_camera = false
	cinematic_caption_speaker = ""
	cinematic_caption_text = ""
	cinematic_letterbox = 0.0
	cinematic_on_finish = ""
	cinematic_actors.clear()
	cinematic_lock_timer = 0.0

	castle_gates.clear()
	castle_rockslides.clear()
	castle_plates.clear()
	castle_levers.clear()
	puzzle_state.clear()
	floor_spikes.clear()
	moving_cart.clear()
	escort_npc.clear()
	ch2_varkor_spawned = false
	ch2_varkor_defeated = false
	ch2_borin_healed = false
	ch2_triggered_events.clear()
	ch2_throne_braziers_lit = false
	world_gen.dynamic_block_rects.clear()
	world_gen.dynamic_walk_rect = Rect2()


func _populate_chapter2(from_save: bool = false) -> void:
	enemies.clear()
	npcs.clear()
	critters.clear()
	destructibles.clear()
	stream_event = {}
	var T := 64.0
	var skip_ch2_content := from_save and completed_chapter >= 2

	# Gates blocking progression until puzzle / boss / events are cleared
	castle_gates = {
		"entrance_gate": {"rect": Rect2(2.2 * T, 28.0 * T, 0.9 * T, 7.0 * T), "open": true, "color": Color("#8cb4ff")},
		"puzzle_gate": {"rect": Rect2(46.2 * T, 5.5 * T, 1.0 * T, 5.0 * T), "open": skip_ch2_content, "color": Color("#6be0ff")},
		"kennel_exit_gate": {"rect": Rect2(73.0 * T, 13.8 * T, 7.0 * T, 0.9 * T), "open": skip_ch2_content, "color": Color("#ffb86b")},
		"throne_entry_gate": {"rect": Rect2(124.0 * T, 15.0 * T, 7.0 * T, 0.9 * T), "open": true, "color": Color("#ff6e6e")},
	}

	# Rockslide blocking the East shortcut off the vertical gallery
	castle_rockslides = [
		{"id": "gallery_east", "rect": Rect2(25.0 * T, 13.0 * T, 2.2 * T, 5.0 * T), "active": false, "progress": 0.0},
	]

	# Adaptive coop puzzle in Salle des Sceaux (compact around (40*T, 7.5*T) so tether=300px fits 4 players!)
	var pcount := clampi(players.size(), 1, 4)
	var plate_coords := [
		Vector2(38.2 * T, 6.2 * T),
		Vector2(41.8 * T, 6.2 * T),
		Vector2(38.2 * T, 8.8 * T),
		Vector2(41.8 * T, 8.8 * T),
	]
	if pcount == 1:
		plate_coords = [Vector2(40.0 * T, 7.5 * T)]
	castle_plates.clear()
	for i in range(pcount):
		castle_plates.append({
			"id": i,
			"pos": plate_coords[i],
			"radius": 38.0,
			"pressed": false,
			"color": "blue" if i % 2 == 0 else "red",
		})
	castle_levers = [
		{"id": 0, "pos": Vector2(37.5 * T, 3.8 * T), "active": false, "timer": 0.0, "label": "Levier Nord-Ouest"},
		{"id": 1, "pos": Vector2(42.5 * T, 3.8 * T), "active": false, "timer": 0.0, "label": "Levier Nord-Est"},
	]
	puzzle_state = {
		"solved": skip_ch2_content,
		"charge": 1.0 if skip_ch2_content else 0.0,
		"required": pcount,
		"pressed": 0,
		"solo_mode": pcount == 1,
		"spikes_disabled": skip_ch2_content,
	}

	# Timed floor spikes (vertical gallery + puzzle room + royal climb)
	floor_spikes = [
		{"pos": Vector2(20.0 * T, 19.0 * T), "size": Vector2(60, 60), "phase": 0.0, "disabled": false, "in_puzzle": false, "hit_cd": {}},
		{"pos": Vector2(22.0 * T, 19.0 * T), "size": Vector2(60, 60), "phase": 1.8, "disabled": false, "in_puzzle": false, "hit_cd": {}},
		{"pos": Vector2(20.0 * T, 12.5 * T), "size": Vector2(60, 60), "phase": 0.8, "disabled": false, "in_puzzle": false, "hit_cd": {}},
		{"pos": Vector2(22.0 * T, 12.5 * T), "size": Vector2(60, 60), "phase": 2.6, "disabled": false, "in_puzzle": false, "hit_cd": {}},
		{"pos": Vector2(38.2 * T, 7.5 * T), "size": Vector2(56, 56), "phase": 0.4, "disabled": skip_ch2_content, "in_puzzle": true, "hit_cd": {}},
		{"pos": Vector2(41.8 * T, 7.5 * T), "size": Vector2(56, 56), "phase": 2.1, "disabled": skip_ch2_content, "in_puzzle": true, "hit_cd": {}},
		{"pos": Vector2(126.0 * T, 23.0 * T), "size": Vector2(60, 60), "phase": 0.0, "disabled": false, "in_puzzle": false, "hit_cd": {}},
		{"pos": Vector2(128.0 * T, 23.0 * T), "size": Vector2(60, 60), "phase": 2.0, "disabled": false, "in_puzzle": false, "hit_cd": {}},
	]

	# Armored moving cart crossing the chasm viaduct (tx: 85.5 -> 121.5)
	moving_cart = {
		"pos": Vector2((121.5 if skip_ch2_content else 85.5) * T, 33.0 * T),
		"size": Vector2(256.0, 160.0),
		"start_x": 85.5 * T,
		"mid_x": 103.5 * T,
		"end_x": 121.5 * T,
		"speed": 115.0,
		"state": "arrived" if skip_ch2_content else "waiting",
		"wait_timer": 0.0,
		"wave1_spawned": skip_ch2_content,
		"ambush_done": skip_ch2_content,
		"ambush_timer": 0.0,
		"wheel_phase": 0.0,
		"boarded_enemy_ids": [],
		"shot_timer": 1.6,
	}

	# Guide NPC Marin to follow from Vestibule/Gallery to Salle des Sceaux + Forgeron Borin at Cart Dock
	escort_npc = {
		"name": "Eclaireur Marin",
		"pos": Vector2(21.0 * T, 24.5 * T),
		"home": Vector2(21.0 * T, 24.5 * T),
		"variant": 0,
		"line": "Suivez-moi vers la Salle des Sceaux !",
		"moving": false,
		"flip_x": false,
		"timer": 0.0,
		"target": Vector2(21.0 * T, 24.5 * T),
		"waypoints": [
			Vector2(21.0 * T, 16.0 * T),
			Vector2(21.0 * T, 7.5 * T),
			Vector2(33.0 * T, 7.5 * T),
			Vector2(36.0 * T, 7.5 * T),
		],
		"wp_idx": 0,
		"active": not skip_ch2_content,
		"finished": skip_ch2_content,
		"is_escort": true,
	}
	npcs.append(escort_npc)
	npcs.append({
		"name": "Forgeron Borin",
		"pos": Vector2(78.5 * T, 33.0 * T),
		"home": Vector2(78.5 * T, 33.0 * T),
		"variant": 2,
		"line": "Je soigne votre equipe avant le chariot !",
		"moving": false,
		"flip_x": false,
		"timer": 2.0,
		"target": Vector2(78.5 * T, 33.0 * T),
	})

	_sync_castle_dynamic_blocks()
	world_gen.dynamic_walk_rect = Rect2(Vector2(moving_cart["pos"]) - Vector2(moving_cart["size"]) * 0.5, Vector2(moving_cart["size"]))

	if skip_ch2_content:
		return

	# Crates along Vestibule entrance
	for ci in range(4):
		destructibles.append({
			"pos": Vector2(10.0 * T, 29.5 * T + float(ci) * 62.0),
			"hp": 45.0,
			"max_hp": 45.0,
			"radius": 26.0,
			"hurt_flash": 0.0,
		})

	# Spawn Chapter 2 enemy camps
	for camp in world_gen.get_chapter2_camps():
		var cpos: Vector2 = camp["pos"]
		var cbiome := str(camp["biome"])
		var members: Array = camp["members"]
		var spread := 0.0 if members.size() <= 1 else (78.0 if members.size() >= 4 else 56.0)
		for mi in range(members.size()):
			var ang := TAU * float(mi) / maxf(1.0, float(members.size()))
			var mpos := cpos + Vector2(cos(ang), sin(ang)) * spread
			_spawn_enemy_type(str(members[mi]), mpos, cbiome)

	# Trigger opening in-game cinematic
	ch2_triggered_events["intro"] = true
	start_cinematic([
		{
			"duration": 1.6,
			"cam_target": Vector2(14.0 * T, 31.0 * T),
			"speaker": "Commandant d'Acier",
			"text": "Heros de Valombre ! Vous osez penetrer dans ma forteresse ?",
			"action": "slam_entrance_gate",
			"sfx": "gate_close",
			"shake": 9.0,
			"spawn_actor": {"id": "cmd_intro", "name": "Commandant d'Acier", "pos": Vector2(18.5 * T, 31.0 * T), "boss": true, "flip_x": true},
		},
		{
			"duration": 1.7,
			"cam_target": Vector2(18.5 * T, 31.0 * T),
			"speaker": "Commandant d'Acier",
			"text": "Gardes ! Fermez la herse ! Personne ne sortira vivant d'ici !",
			"fx": {"kind": "ring", "pos": Vector2(18.5 * T, 31.0 * T), "color": Color("#ff6b2b"), "radius": 180.0},
			"sfx": "alert_boss",
			"shake": 6.0,
		},
		{
			"duration": 1.3,
			"cam_target": Vector2(19.5 * T, 25.0 * T),
			"speaker": "Eclaireur Marin",
			"text": "Par ici, suivez-moi vers la Galerie du Nord !",
			"move_actor": {"id": "cmd_intro", "to": Vector2(21.0 * T, 19.0 * T)},
		},
	], "ch2_intro_done")


func _sync_castle_dynamic_blocks() -> void:
	world_gen.dynamic_block_rects.clear()
	for gkey in castle_gates.keys():
		var g: Dictionary = castle_gates[gkey]
		if not bool(g.get("open", false)):
			world_gen.dynamic_block_rects.append(Rect2(g["rect"]))
	for rs in castle_rockslides:
		if bool(rs.get("active", false)):
			world_gen.dynamic_block_rects.append(Rect2(rs["rect"]))


func _pull_castle_lever(idx: int) -> void:
	if idx < 0 or idx >= castle_levers.size():
		return
	var lv: Dictionary = castle_levers[idx]
	lv["active"] = not bool(lv["active"])
	lv["timer"] = 16.0 if bool(lv["active"]) else 0.0
	_play_sfx("lever_pull")
	var lp: Vector2 = lv["pos"]
	_spawn_particles(lp, Color("#6be0ff"), 10, 90.0, 0.4, 3.0)
	_spawn_floating_text(lp + Vector2(0, -34), "LEVIER ACTIVE !" if bool(lv["active"]) else "LEVIER COUPE", Color("#8ce4ff"), 14)
	# Pulling either lever disables floor spikes in Salle des Sceaux permanently
	if not bool(puzzle_state.get("spikes_disabled", false)):
		puzzle_state["spikes_disabled"] = true
		for sp in floor_spikes:
			if bool(sp.get("in_puzzle", false)):
				sp["disabled"] = true
		_show_message("Piques de la Salle des Sceaux desactivees !")


func start_cinematic(steps: Array[Dictionary], on_finish: String = "") -> void:
	if steps.is_empty():
		return
	cinematic_active = true
	cinematic_steps = steps.duplicate(true)
	cinematic_step_idx = 0
	cinematic_step_timer = 0.0
	cinematic_on_finish = on_finish
	cinematic_lock_timer = 0.35
	cinematic_actors.clear()
	_apply_cinematic_step(cinematic_steps[0])


func _apply_cinematic_step(step: Dictionary) -> void:
	cinematic_caption_speaker = str(step.get("speaker", ""))
	cinematic_caption_text = str(step.get("text", ""))
	if step.has("cam_target"):
		cinematic_camera_target = Vector2(step["cam_target"])
		cinematic_use_camera = true
	if step.has("sfx"):
		_play_sfx(str(step["sfx"]))
	if step.has("shake"):
		camera_shake = maxf(camera_shake, float(step["shake"]))
	if step.has("action"):
		_trigger_ch2_cinematic_action(str(step["action"]))
	if step.has("spawn_actor"):
		var a: Dictionary = step["spawn_actor"]
		cinematic_actors.append({
			"id": str(a.get("id", "actor")),
			"name": str(a.get("name", "Commandant d'Acier")),
			"pos": Vector2(a.get("pos", world_gen.start_pos)),
			"target": Vector2(a.get("pos", world_gen.start_pos)),
			"boss": bool(a.get("boss", false)),
			"flip_x": bool(a.get("flip_x", false)),
		})
	if step.has("move_actor"):
		var mv: Dictionary = step["move_actor"]
		var aid := str(mv.get("id", ""))
		for act in cinematic_actors:
			if str(act["id"]) == aid:
				act["target"] = Vector2(mv["to"])
				act["flip_x"] = float(mv["to"].x) < float(act["pos"].x)
	if step.has("fx"):
		var fx: Dictionary = step["fx"]
		var fp: Vector2 = fx["pos"]
		_add_visual_effect(str(fx.get("kind", "ring")), fp, fp, fx.get("color", Color("#ff9c42")), 0.75, float(fx.get("radius", 160.0)))
		_spawn_particles(fp, fx.get("color", Color("#ff9c42")), 18, 175.0, 0.7, 4.2)


func _trigger_ch2_cinematic_action(action_name: String) -> void:
	match action_name:
		"slam_entrance_gate":
			if castle_gates.has("entrance_gate"):
				castle_gates["entrance_gate"]["open"] = false
				_sync_castle_dynamic_blocks()
		"trigger_rockslide":
			for rs in castle_rockslides:
				if str(rs["id"]) == "gallery_east":
					rs["active"] = true
					rs["progress"] = 1.0
					var rc: Vector2 = Rect2(rs["rect"]).get_center()
					_add_visual_effect("rock_spike", rc, rc, Color("#b58b58"), 0.8, 165.0)
					_spawn_particles(rc, Color("#8f785c"), 26, 185.0, 0.75, 5.0)
					_play_sfx("rockslide")
			_sync_castle_dynamic_blocks()
		"close_throne_gate":
			if castle_gates.has("throne_entry_gate"):
				castle_gates["throne_entry_gate"]["open"] = false
				_sync_castle_dynamic_blocks()
		"ignite_throne_braziers":
			ch2_throne_braziers_lit = true
			var T := 64.0
			for bp in [Vector2(124.5 * T, 4.0 * T), Vector2(135.5 * T, 4.0 * T), Vector2(124.5 * T, 12.0 * T), Vector2(135.5 * T, 12.0 * T)]:
				_add_visual_effect("explosion2", bp, bp, Color("#ff8a33"), 0.55, 85.0)
			_play_sfx("explosion_fireball")


func _run_cinematic_callback(cb: String) -> void:
	match cb:
		"ch2_intro_done":
			_show_message("Suivez l'Eclaireur Marin vers le Nord !")
		"ch2_rockslide_done":
			_show_message("Raccourci bloque ! Passez par la Salle des Sceaux au Nord !")
		"spawn_ch2_throne_boss":
			_spawn_ch2_throne_boss()


func _update_cinematic(delta: float) -> void:
	cinematic_letterbox = minf(1.0, cinematic_letterbox + delta * 3.8)
	cinematic_lock_timer = maxf(0.0, cinematic_lock_timer - delta)
	cinematic_step_timer += delta

	# Animate temporary actors smoothly
	for act in cinematic_actors:
		var ap: Vector2 = act["pos"]
		var at: Vector2 = act["target"]
		if ap.distance_to(at) > 4.0:
			act["pos"] = ap.move_toward(at, 260.0 * delta)

	# Allow skipping cinematic with Triangle/Tab/Escape or advancing step with Cross/Space
	if cinematic_lock_timer <= 0.0:
		for dev in _all_menu_devices():
			if _menu_alt_just(dev) or (dev == KEYBOARD_DEVICE and _key_just_pressed(KEY_ESCAPE)):
				_finish_cinematic(true)
				return
			if _menu_confirm_just(dev):
				cinematic_step_timer = 999.0
				cinematic_lock_timer = 0.18
				break

	if cinematic_step_idx < cinematic_steps.size():
		var cur_dur := float(cinematic_steps[cinematic_step_idx].get("duration", 1.5))
		if cinematic_step_timer >= cur_dur:
			cinematic_step_idx += 1
			cinematic_step_timer = 0.0
			if cinematic_step_idx >= cinematic_steps.size():
				_finish_cinematic(false)
			else:
				_apply_cinematic_step(cinematic_steps[cinematic_step_idx])


func _finish_cinematic(skipped: bool) -> void:
	if skipped:
		# Ensure mandatory gameplay actions from remaining steps always execute!
		for i in range(cinematic_step_idx, cinematic_steps.size()):
			var st: Dictionary = cinematic_steps[i]
			if st.has("action"):
				_trigger_ch2_cinematic_action(str(st["action"]))
	var cb := cinematic_on_finish
	cinematic_active = false
	cinematic_steps.clear()
	cinematic_step_idx = 0
	cinematic_step_timer = 0.0
	cinematic_use_camera = false
	cinematic_caption_speaker = ""
	cinematic_caption_text = ""
	cinematic_on_finish = ""
	cinematic_actors.clear()
	if not cb.is_empty():
		_run_cinematic_callback(cb)


func _update_chapter2_mechanics(delta: float) -> void:
	var T := 64.0
	var pc := _party_center()

	# 1. Cinematic trigger: Rockslide blocking East shortcut off vertical gallery
	if not ch2_triggered_events.has("rockslide"):
		for p in players:
			var pp: Vector2 = p["pos"]
			if pp.y <= 15.5 * T and pp.x >= 17.5 * T and pp.x <= 26.0 * T:
				ch2_triggered_events["rockslide"] = true
				start_cinematic([
					{
						"duration": 1.6,
						"cam_target": Vector2(26.5 * T, 15.0 * T),
						"speaker": "Eclaireur Marin",
						"text": "Attention !! Un eboulement condamne le raccourci Est !",
						"action": "trigger_rockslide",
						"shake": 13.0,
					},
					{
						"duration": 1.5,
						"cam_target": Vector2(24.0 * T, 9.0 * T),
						"speaker": "Eclaireur Marin",
						"text": "Il faut contourner par la Salle des Sceaux, tout au Nord !",
					},
				], "ch2_rockslide_done")
				return

	# 2. Mini-boss trigger: Maitre-Chien Varkor in Kennel Courtyard
	if not ch2_varkor_spawned and not ch2_varkor_defeated:
		for p in players:
			var pp: Vector2 = p["pos"]
			if pp.x >= 70.5 * T and pp.y <= 14.5 * T:
				_spawn_ch2_varkor()
				break

	# 3. Forgeron Borin heal at West Cart Dock
	if not ch2_borin_healed and pc.distance_to(Vector2(78.5 * T, 33.0 * T)) <= 170.0:
		ch2_borin_healed = true
		for p in players:
			_heal_player(p, float(p["max_hp"]))
			p["poison_time"] = 0.0
			p["burn_time"] = 0.0
		_play_sfx("village_heal")
		_show_message("Forgeron Borin : equipe soignee ! Montez sur le chariot !")

	# 4. Throne Room cinematic trigger -> Commandant d'Acier boss
	if not ch2_triggered_events.has("throne_intro") and not cleared_dungeons.has("chapter2_throne"):
		for p in players:
			var pp: Vector2 = p["pos"]
			if pp.x >= 118.0 * T and pp.y <= 14.8 * T:
				ch2_triggered_events["throne_intro"] = true
				start_cinematic([
					{
						"duration": 1.4,
						"cam_target": Vector2(127.0 * T, 14.8 * T),
						"speaker": "Commandant d'Acier",
						"text": "Plus aucune issue. Les portes sont scellees !",
						"action": "close_throne_gate",
						"sfx": "gate_close",
						"shake": 8.0,
					},
					{
						"duration": 1.7,
						"cam_target": Vector2(130.0 * T, 6.5 * T),
						"speaker": "Commandant d'Acier",
						"text": "Par les flammes de Valombre, affrontez ma garde !",
						"action": "ignite_throne_braziers",
						"sfx": "alert_boss",
						"shake": 10.0,
						"spawn_actor": {"id": "cmd_throne", "name": "Commandant d'Acier", "pos": Vector2(130.0 * T, 6.5 * T), "boss": true, "flip_x": true},
					},
				], "spawn_ch2_throne_boss")
				return

	# 5. Escort NPC Marin following waypoints when party stays close
	if not escort_npc.is_empty() and bool(escort_npc.get("active", false)) and not bool(escort_npc.get("finished", false)):
		var wps: Array = escort_npc["waypoints"]
		var wi := int(escort_npc["wp_idx"])
		if wi < wps.size():
			var wp: Vector2 = wps[wi]
			var epos: Vector2 = escort_npc["pos"]
			if _party_near(epos, 360.0):
				var next_p := epos.move_toward(wp, 118.0 * delta)
				escort_npc["flip_x"] = next_p.x < epos.x
				escort_npc["pos"] = next_p
				escort_npc["home"] = next_p
				escort_npc["target"] = wp
				escort_npc["moving"] = true
				escort_npc["line"] = "Suivez-moi vers la Salle des Sceaux !"
				if next_p.distance_to(wp) <= 8.0:
					escort_npc["wp_idx"] = wi + 1
					if wi + 1 >= wps.size():
						escort_npc["finished"] = true
						escort_npc["moving"] = false
						escort_npc["line"] = "Tenez les plaques pour ouvrir la grille !"
			else:
				escort_npc["moving"] = false
				escort_npc["line"] = "Attendez-moi ! Rejoignez-moi ici !"

	# 6. Timed Floor Spikes
	for sp in floor_spikes:
		if bool(sp.get("disabled", false)):
			continue
		var prev_phase := float(sp["phase"])
		var new_phase := fmod(prev_phase + delta, 4.2)
		sp["phase"] = new_phase
		var hit_cd: Dictionary = sp["hit_cd"]
		for k in hit_cd.keys():
			hit_cd[k] = maxf(0.0, float(hit_cd[k]) - delta)
		if prev_phase < 2.9 and new_phase >= 2.9 and _party_near(Vector2(sp["pos"]), 340.0):
			_play_sfx("spike_trap")
		if new_phase >= 2.9:
			var srect := Rect2(Vector2(sp["pos"]) - Vector2(sp["size"]) * 0.5, Vector2(sp["size"]))
			for p in players:
				if _is_player_dead(p):
					continue
				var pd := int(p["device"])
				if float(hit_cd.get(pd, 0.0)) <= 0.0 and srect.has_point(Vector2(p["pos"])):
					hit_cd[pd] = 0.85
					var dealt := _apply_player_damage(p, 14.0, (Vector2(p["pos"]) - Vector2(sp["pos"])).normalized(), 120.0)
					if dealt >= 1.0:
						_spawn_floating_text(Vector2(p["pos"]) + Vector2(0, -32), "PIQUES -%d" % int(round(dealt)), Color("#ff7b6b"), 14)

	# 7. Adaptive Coop Puzzle in Salle des Sceaux
	for lv in castle_levers:
		if bool(lv["active"]):
			lv["timer"] = maxf(0.0, float(lv["timer"]) - delta)
			if float(lv["timer"]) <= 0.0:
				lv["active"] = false
	if not bool(puzzle_state.get("solved", false)):
		var pressed_count := 0
		var used_devices: Dictionary = {}
		for pl in castle_plates:
			var p_pos: Vector2 = pl["pos"]
			var p_rad := float(pl["radius"])
			var is_on := false
			for p in players:
				var pd := int(p["device"])
				if _is_player_dead(p) or used_devices.has(pd):
					continue
				if Vector2(p["pos"]).distance_to(p_pos) <= p_rad + 14.0:
					is_on = true
					used_devices[pd] = true
					break
			if is_on and not bool(pl["pressed"]):
				_play_sfx("switch_press")
			pl["pressed"] = is_on
			if is_on:
				pressed_count += 1
		var alive_count := 0
		for p in players:
			if not _is_player_dead(p):
				alive_count += 1
		var req := mini(castle_plates.size(), maxi(1, alive_count))
		puzzle_state["pressed"] = pressed_count
		puzzle_state["required"] = req
		var levers_ready := true
		if bool(puzzle_state.get("solo_mode", false)) or castle_plates.size() == 1:
			for lv in castle_levers:
				if not bool(lv["active"]):
					levers_ready = false
					break
		if pressed_count >= req and levers_ready:
			puzzle_state["charge"] = minf(1.0, float(puzzle_state["charge"]) + delta / 1.1)
			if float(puzzle_state["charge"]) >= 1.0:
				puzzle_state["solved"] = true
				if castle_gates.has("puzzle_gate"):
					castle_gates["puzzle_gate"]["open"] = true
					_sync_castle_dynamic_blocks()
					var gc: Vector2 = Rect2(castle_gates["puzzle_gate"]["rect"]).get_center()
					_add_visual_effect("ring", gc, gc, Color("#6be0ff"), 0.85, 190.0)
				_play_sfx("gate_open")
				_play_sfx("event_clear")
				camera_shake = maxf(camera_shake, 7.0)
				_show_message("SCEAUX ACTIVES ! Grille vers le Pont ouverte !")
		else:
			puzzle_state["charge"] = maxf(0.0, float(puzzle_state["charge"]) - delta * 0.5)

	# 8. Moving Armored Cart over the Chasm Viaduct
	_update_moving_cart(delta)


func _update_moving_cart(delta: float) -> void:
	if moving_cart.is_empty():
		return
	var cpos: Vector2 = moving_cart["pos"]
	var csize: Vector2 = moving_cart["size"]
	var crect := Rect2(cpos - csize * 0.5, csize)
	var cstate := str(moving_cart["state"])
	world_gen.dynamic_walk_rect = crect

	if cstate == "waiting":
		var alive := 0
		var inside := 0
		for p in players:
			if _is_player_dead(p):
				continue
			alive += 1
			if crect.grow(10.0).has_point(Vector2(p["pos"])):
				inside += 1
		if alive > 0 and inside >= alive:
			moving_cart["wait_timer"] = float(moving_cart["wait_timer"]) + delta
			if float(moving_cart["wait_timer"]) >= 0.6:
				moving_cart["state"] = "moving"
				_play_sfx("cart_move")
				camera_shake = maxf(camera_shake, 5.0)
				_show_message("EN ROUTE ! Tenez bon sur le chariot !")
		else:
			moving_cart["wait_timer"] = 0.0
	elif cstate == "moving":
		var prev_x := cpos.x
		var spd := float(moving_cart["speed"])
		var next_x := minf(float(moving_cart["end_x"]), cpos.x + spd * delta)
		if not bool(moving_cart["ambush_done"]) and next_x >= float(moving_cart["mid_x"]):
			next_x = float(moving_cart["mid_x"])
		var dx := next_x - prev_x
		var delta_vec := Vector2(dx, 0.0)
		cpos.x = next_x
		moving_cart["pos"] = cpos
		moving_cart["wheel_phase"] = float(moving_cart["wheel_phase"]) + dx * 0.08
		var new_crect := Rect2(cpos - csize * 0.5, csize)
		world_gen.dynamic_walk_rect = new_crect
		# Carry players & boarded enemies smoothly across the chasm!
		var clamp_r := new_crect.grow(-18.0)
		for p in players:
			var np := Vector2(p["pos"]) + delta_vec
			np.x = clampf(np.x, clamp_r.position.x, clamp_r.end.x)
			np.y = clampf(np.y, clamp_r.position.y, clamp_r.end.y)
			p["pos"] = np
		var bids: Array = moving_cart["boarded_enemy_ids"]
		for e in enemies:
			if bids.has(int(e.get("id", -1))) and not _is_enemy_entering(e):
				e["pos"] = Vector2(e["pos"]) + delta_vec
		# Spawn rolling light wave at tx ~ 94 (drop from above onto the moving cart!)
		if not bool(moving_cart["wave1_spawned"]) and cpos.x >= 94.0 * 64.0:
			moving_cart["wave1_spawned"] = true
			var wave_defs := [
				{"off": Vector2(72.0, -38.0), "dur": 0.85},
				{"off": Vector2(72.0, 38.0), "dur": 1.10},
			]
			for wd in wave_defs:
				var woff: Vector2 = wd["off"]
				var se := _spawn_enemy_type("diablotin", cpos + woff, "castle_viaduct", true)
				_configure_enemy_entry(se, "drop_in", float(wd["dur"]), cpos + woff, cpos + woff, woff)
				bids.append(int(se["id"]))
			_show_message("Embuscade en plein trajet !")
		# Mid-viaduct ambush pause (drop_in + fly_in from North/South screen edges!)
		if not bool(moving_cart["ambush_done"]) and cpos.x >= float(moving_cart["mid_x"]):
			moving_cart["state"] = "ambush_pause"
			moving_cart["ambush_timer"] = 0.0
			moving_cart["shot_timer"] = 1.6
			_play_sfx("alert_horde")
			var ambush_drops := [
				{"t": "orc_masque", "off": Vector2(78.0, 0.0), "dur": 0.80},
				{"t": "diablotin", "off": Vector2(-72.0, -40.0), "dur": 0.95},
				{"t": "diablotin", "off": Vector2(-72.0, 40.0), "dur": 1.15},
			]
			for ad in ambush_drops:
				var aoff: Vector2 = ad["off"]
				var ae := _spawn_enemy_type(str(ad["t"]), cpos + aoff, "castle_viaduct", true)
				_configure_enemy_entry(ae, "drop_in", float(ad["dur"]), cpos + aoff, cpos + aoff, aoff)
				bids.append(int(ae["id"]))
			var ambush_flies := [
				{"off": Vector2(44.0, -46.0), "from": Vector2(120.0, -380.0)},
				{"off": Vector2(44.0, 46.0), "from": Vector2(-120.0, 380.0)},
			]
			for af in ambush_flies:
				var foff: Vector2 = af["off"]
				var fstart := cpos + Vector2(af["from"])
				var fe := _spawn_enemy_type("bat", cpos + foff, "castle_viaduct", true)
				_configure_enemy_entry(fe, "fly_in", 0.90, fstart, cpos + foff, foff)
				bids.append(int(fe["id"]))
			_show_message("CHARIOT BLOQUE ! Repoussez l'embuscade !")
		elif cpos.x >= float(moving_cart["end_x"]):
			moving_cart["state"] = "arrived"
			_play_sfx("cart_stop")
			camera_shake = maxf(camera_shake, 5.0)
			_show_message("Arrivee au Quai Est ! Montez vers la Salle du Trone !")
	elif cstate == "ambush_pause":
		moving_cart["ambush_timer"] = float(moving_cart["ambush_timer"]) + delta
		moving_cart["shot_timer"] = float(moving_cart["shot_timer"]) - delta
		if float(moving_cart["shot_timer"]) <= 0.0:
			moving_cart["shot_timer"] = 2.6
			if not players.is_empty():
				var rp: Dictionary = players[randi() % players.size()]
				_spawn_hazard_zone(Vector2(rp["pos"]), 82.0, 0.95, 16.0, true, "fire_bomb")
		var clamp_r := crect.grow(-18.0)
		for p in players:
			var pp := Vector2(p["pos"])
			pp.x = clampf(pp.x, clamp_r.position.x, clamp_r.end.x)
			pp.y = clampf(pp.y, clamp_r.position.y, clamp_r.end.y)
			p["pos"] = pp
		var alive_boarded := 0
		var bids: Array = moving_cart["boarded_enemy_ids"]
		for e in enemies:
			if bids.has(int(e.get("id", -1))) and float(e["hp"]) > 0.0:
				alive_boarded += 1
		if alive_boarded == 0 or float(moving_cart["ambush_timer"]) >= 9.0:
			moving_cart["ambush_done"] = true
			moving_cart["state"] = "moving"
			_play_sfx("cart_move")
			_show_message("Le chariot repart !")


func _spawn_ch2_varkor() -> void:
	ch2_varkor_spawned = true
	var T := 64.0
	var bpos := Vector2(76.0 * T, 8.2 * T)
	var coop_c := maxi(1, players.size())
	var hp := (680.0 + float(coop_c) * 180.0) * 1.15
	var boss := _create_boss_entry("Maitre-Chien Varkor", "chapter2_kennel", "castle_bridge", bpos, 7, hp, 23.0, 0.9)
	boss["wow_pattern"] = ["fire_ring", "melee_combo", "repulse_wave", "summon_hounds"]
	boss["wow_step"] = 0
	boss["wow_cd"] = 2.0
	boss["wow_cast_name"] = ""
	boss["wow_cast_timer"] = 0.0
	boss["wow_cast_max"] = 0.1
	boss["wow_phase"] = 1
	enemies.append(boss)
	next_enemy_id += 1
	active_dungeons["chapter2_kennel"] = true
	_play_jingle("alert_boss")
	_show_message("MINI-BOSS : Maitre-Chien Varkor !")


func _spawn_ch2_throne_boss() -> void:
	if cleared_dungeons.has("chapter2_throne") or active_dungeons.has("chapter2_throne"):
		return
	var T := 64.0
	var bpos := Vector2(130.0 * T, 6.5 * T)
	var coop_c := maxi(1, players.size())
	var hp := (960.0 + float(coop_c) * 260.0) * 1.15
	var boss := _create_boss_entry("Commandant d'Acier", "chapter2_throne", "castle_throne", bpos, 8, hp, 28.0, 1.0)
	boss["wow_pattern"] = ["fire_ring", "melee_combo", "repulse_wave", "summon_hounds", "royal_charge"]
	boss["wow_step"] = 0
	boss["wow_cd"] = 2.1
	boss["wow_cast_name"] = ""
	boss["wow_cast_timer"] = 0.0
	boss["wow_cast_max"] = 0.1
	boss["wow_phase"] = 1
	enemies.append(boss)
	next_enemy_id += 1
	active_dungeons["chapter2_throne"] = true
	boss_spawned = true
	boss_defeated = false
	_play_jingle("alert_boss")
	_show_message("BOSS FINAL : Commandant d'Acier !")


func _update_boss_wow_rotation(enemy: Dictionary, target_pos: Vector2, _distance: float, delta: float) -> void:
	var epos: Vector2 = enemy["pos"]
	var cast_t := float(enemy.get("wow_cast_timer", 0.0))
	if cast_t > 0.0:
		cast_t -= delta
		enemy["wow_cast_timer"] = maxf(0.0, cast_t)
		if cast_t <= 0.0:
			var move_name := str(enemy.get("wow_cast_move", ""))
			enemy["wow_cast_name"] = ""
			_execute_boss_wow_move(enemy, move_name, target_pos)
			var base_cd := 3.1 if int(enemy.get("wow_phase", 1)) == 1 else 2.45
			enemy["wow_cd"] = base_cd
		return

	var cd := float(enemy.get("wow_cd", 2.5)) - delta
	enemy["wow_cd"] = cd
	if cd <= 0.0:
		var pattern: Array = enemy.get("wow_pattern", [])
		if pattern.is_empty():
			return
		var step_i := posmod(int(enemy.get("wow_step", 0)), pattern.size())
		var move_id := str(pattern[step_i])
		enemy["wow_step"] = step_i + 1
		var cast_label := "INCANTATION"
		var cast_dur := 0.85
		match move_id:
			"fire_ring":
				cast_label = "BOUCLE DE FEU !"
				cast_dur = 0.9
			"melee_combo":
				cast_label = "ENCHAINEMENT AU CC !"
				cast_dur = 0.65
			"repulse_wave":
				cast_label = "ONDE REPULSIVE !"
				cast_dur = 0.85
			"summon_hounds":
				cast_label = "APPEL DES CHIENS !"
				cast_dur = 0.85
			"royal_charge":
				cast_label = "CHARGE ROYALE !"
				cast_dur = 0.75
		enemy["wow_cast_move"] = move_id
		enemy["wow_cast_name"] = cast_label
		enemy["wow_cast_timer"] = cast_dur
		enemy["wow_cast_max"] = cast_dur
		_spawn_floating_text(epos + Vector2(0, -56), cast_label, Color("#ffe06b"), 17)


func _execute_boss_wow_move(enemy: Dictionary, move_id: String, target_pos: Vector2) -> void:
	var epos: Vector2 = enemy["pos"]
	var bbiome := str(enemy.get("biome", "castle_throne"))
	var phase := int(enemy.get("wow_phase", 1))
	enemy["attack_anim"] = 1.0
	match move_id:
		"fire_ring":
			var count := 6 if phase == 1 else 10
			var ring_r := 145.0
			for i in range(count):
				var a := TAU * float(i) / float(count)
				_spawn_hazard_zone(epos + Vector2(cos(a), sin(a)) * ring_r, 82.0, 0.95, 22.0, true, "fire_bomb")
			if phase >= 2:
				for i2 in range(4):
					var a2 := TAU * float(i2) / 4.0 + 0.4
					_spawn_hazard_zone(epos + Vector2(cos(a2), sin(a2)) * 235.0, 76.0, 1.1, 20.0, true, "fire_bomb")
			_play_sfx("skill_fireball_cast")
		"melee_combo":
			_add_visual_effect("slash_circular", epos, epos, Color("#ff4757"), 0.48, 128.0)
			_play_sfx("enemy_attack_slash")
			camera_shake = maxf(camera_shake, 7.5)
			for p in players:
				if not _is_player_dead(p) and Vector2(p["pos"]).distance_to(epos) <= 132.0:
					var mdir := (Vector2(p["pos"]) - epos).normalized()
					var dealt := _apply_player_damage(p, float(enemy["damage"]) * 1.1, mdir, 200.0)
					_spawn_floating_text(Vector2(p["pos"]) + Vector2(0, -32), "CC -%d" % int(round(dealt)), Color("#ff6b6b"), 16)
			for ti_mc in range(barbarian_totems.size() - 1, -1, -1):
				if Vector2(barbarian_totems[ti_mc]["pos"]).distance_to(epos) <= 132.0:
					_damage_totem(int(barbarian_totems[ti_mc]["id"]), float(enemy["damage"]) * 1.1)
		"repulse_wave":
			_spawn_hazard_zone(epos, 265.0, 0.85, 24.0, false, "repulse_wave")
		"summon_hounds":
			_play_sfx("hound_summon")
			var h_count := 2 if phase == 1 else 3
			for hi in range(h_count):
				var ha := TAU * float(hi) / float(h_count)
				var hpos := _find_passable_near(epos + Vector2(cos(ha), sin(ha)) * 96.0, 120.0)
				var side_x := -260.0 if hi % 2 == 0 else 260.0
				var hstart := hpos + Vector2(side_x, -28.0 if hi % 2 == 0 else 28.0)
				var hound := _spawn_enemy_type("chien_garde", hpos, bbiome, true)
				_configure_enemy_entry(hound, "fly_in", 0.55, hstart, hpos)
			_show_message("%s appelle des chiens de garde !" % str(enemy["name"]))
		"royal_charge":
			_spawn_enemy_charge(epos, target_pos - epos, 290.0, 0.72, float(enemy["damage"]) * 1.25, int(enemy.get("id", -1)))
