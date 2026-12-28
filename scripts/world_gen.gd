extends RefCounted

# Chapter 1: "La Longue Route de Valombre"
# Compact, cozy hubs & tight corridors (5-7 tiles tall) stretched into a LONG,
# action-packed journey (x: 0..326) with zero empty dead space!
# Framed by dense Tiny Swords forests and elevated northern cliffs with
# perspective-scaled alpine pines (bigger up on the ridges than in the valley!).

const TILE := 64.0
const BAND_W := 512.0
const MAP_MIN_X := 0
const MAP_MAX_X := 328
const MAP_MIN_Y := 2
const MAP_MAX_Y := 42

const BIOME_INFO := {
	"plains": {"name": "Sentier d'Apprentissage", "short": "Depart", "accent": Color("#8de097"), "ambient": Color("#fff59e")},
	"ice": {"name": "Crete des Roches", "short": "Roches", "accent": Color("#8ce0ff"), "ambient": Color("#eef8ff")},
	"desert": {"name": "Village de Valombre", "short": "Valombre", "accent": Color("#ffd06b"), "ambient": Color("#fff2b3")},
	"jungle": {"name": "Chemin des Fermes", "short": "Fermes", "accent": Color("#79ed94"), "ambient": Color("#d8ff9e")},
	"cave": {"name": "Cour du Chateau", "short": "Chateau", "accent": Color("#ff9485"), "ambient": Color("#ffe0b0")},
	"castle_hall": {"name": "Vestibule du Chateau", "short": "Vestibule", "accent": Color("#8cb4ff"), "ambient": Color("#ffdca8")},
	"castle_gallery": {"name": "Galerie des Bannieres", "short": "Galerie", "accent": Color("#b3a4ff"), "ambient": Color("#e0d8ff")},
	"castle_puzzle": {"name": "Salle des Sceaux", "short": "Sceaux", "accent": Color("#6be0ff"), "ambient": Color("#b8f2ff")},
	"castle_bridge": {"name": "Pont des Douves & Chenil", "short": "Pont", "accent": Color("#ffb86b"), "ambient": Color("#ffe2b3")},
	"castle_rampart": {"name": "Descente des Remparts", "short": "Remparts", "accent": Color("#88d4c8"), "ambient": Color("#d4fff5")},
	"castle_viaduct": {"name": "Viaduc du Chariot", "short": "Viaduc", "accent": Color("#ffd06b"), "ambient": Color("#ffecb3")},
	"castle_throne": {"name": "Salle du Trone", "short": "Trone", "accent": Color("#ff6e6e"), "ambient": Color("#ffb8a8")},
}

var origin: Vector2 = Vector2(256, 1408)
var world_seed: int = 1
var current_level: int = 0
var chapter_id: int = 1
var map_theme: String = "forest"
var start_pos: Vector2 = Vector2(256.0, 1408.0)

var tile_map: Dictionary = {}
var border_cliffs: Dictionary = {}
var walk_tiles_by_col: Dictionary = {}
var cliff_tiles_by_col: Dictionary = {}
var border_forest_trees: Array[Dictionary] = []
var border_trees_by_band: Dictionary = {}
var props_by_band: Dictionary = {}
var decor_by_band: Dictionary = {}
var pond_rect: Rect2 = Rect2(76.0 * TILE, 35.0 * TILE, 2.6 * TILE, 1.4 * TILE)
var overworld_buildings: Array[Dictionary] = []
var overworld_props: Array[Dictionary] = []
var overworld_decor: Array[Dictionary] = []
var overworld_gold: Array[Dictionary] = []
var water_rocks: Array[Dictionary] = []
var coast_foam_tiles: Array[Vector2i] = []
var clouds: Array[Dictionary] = []
var torches: Array[Vector2] = []
var zone_signs: Array[Dictionary] = []
var checkpoints: Array[Dictionary] = []
var dungeon_data: Dictionary = {}

# Chapter 2 castle-specific structures (empty in Chapter 1)
var castle_banners: Array[Dictionary] = []
var castle_fountains: Array[Dictionary] = []
var castle_columns: Array[Vector2] = []
var castle_moats: Array[Rect2] = []
var castle_rail_rect: Rect2 = Rect2()
var castle_carpets: Array[Rect2] = []
var castle_balconies: Array[Rect2] = []
var castle_props: Array[Dictionary] = []
var dynamic_block_rects: Array[Rect2] = []
var dynamic_walk_rect: Rect2 = Rect2()

# Compatibility arrays kept minimal for callers
var overworld_halls: Array[Dictionary] = []
var overworld_roads: Array[Dictionary] = []
var overworld_waters: Array[Rect2] = []
var overworld_bridges: Array[Rect2] = []
var overworld_plazas: Array[Dictionary] = []
var overworld_lanterns: Array[Vector2] = []
var cave_entrance_pos: Vector2 = Vector2(-9999, -9999)
var cave_exit_pos: Vector2 = Vector2(-9999, -9999)
var cave_boss_point: Vector2 = Vector2(315.0 * TILE, 22.0 * TILE)
var cave_boss_trigger: Vector2 = Vector2(304.0 * TILE, 22.0 * TILE)
var cave_floor_rects: Array[Rect2] = []
var cave_walls: Array[Dictionary] = []
var cave_crystals: Array[Vector2] = []
var cave_gold: Array[Dictionary] = []
var cave_mushrooms: Array[Vector2] = []
var cave_torches: Array[Vector2] = []


func configure(_new_seed: int = 1, world_origin: Vector2 = Vector2(256, 1408)) -> void:
	configure_chapter(1, _new_seed, world_origin)


func configure_chapter(ch_id: int, _new_seed: int = 1, world_origin: Vector2 = Vector2(256, 1408)) -> void:
	chapter_id = maxi(1, ch_id)
	world_seed = _new_seed
	origin = world_origin
	dynamic_block_rects.clear()
	dynamic_walk_rect = Rect2()
	if chapter_id == 2:
		map_theme = "castle"
		_build_chapter2()
	else:
		map_theme = "forest"
		start_pos = world_origin
		_clear_castle_data()
		_build_chapter1()


func _clear_castle_data() -> void:
	castle_banners.clear()
	castle_fountains.clear()
	castle_columns.clear()
	castle_moats.clear()
	castle_rail_rect = Rect2()
	castle_carpets.clear()
	castle_balconies.clear()
	castle_props.clear()


func _fill_rect(x0: int, y0: int, x1: int, y1: int, variant: int) -> void:
	for tx in range(x0, x1 + 1):
		for ty in range(y0, y1 + 1):
			tile_map[Vector2i(tx, ty)] = variant


func _band_of(wx: float) -> int:
	return floori(wx / BAND_W)


func _index_into_bands(items: Array[Dictionary], target: Dictionary) -> void:
	target.clear()
	for it in items:
		var p: Vector2 = it["pos"]
		var b := _band_of(p.x)
		if not target.has(b):
			target[b] = []
		target[b].append(it)


func _build_chapter1() -> void:
	tile_map.clear()
	border_cliffs.clear()
	walk_tiles_by_col.clear()
	cliff_tiles_by_col.clear()
	border_forest_trees.clear()
	overworld_buildings.clear()
	overworld_props.clear()
	overworld_decor.clear()
	overworld_gold.clear()
	water_rocks.clear()
	coast_foam_tiles.clear()
	clouds.clear()
	torches.clear()
	zone_signs.clear()
	checkpoints.clear()

	# === ZONE 1: Sentier d'Apprentissage (tight 7-tile tall corridor, x: 0..42, y: 19..25) ===
	_fill_rect(0, 19, 42, 25, 1)

	# === ZONE 2: Carrefour 1 (x: 40..128) ===
	_fill_rect(40, 10, 44, 34, 1) # Left fork apron
	# TOP: Sentier des Roches (tight 6-tile tall highland shortcut!)
	_fill_rect(43, 8, 125, 13, 3)
	_fill_rect(74, 5, 78, 8, 3) # Watchtower bastion north of road
	# BOTTOM: Chemin des Fermes (6-tile tall cozy countryside path!)
	_fill_rect(43, 31, 125, 36, 1)
	_fill_rect(124, 10, 128, 34, 1) # Right merge apron

	# === ZONE 3: Village de Valombre (compact cozy 26x12 town square, x: 126..152, y: 16..28) ===
	_fill_rect(126, 16, 152, 28, 2)

	# === ZONE 4: La Longue Traversee — Bois Maudit (tight 7-tile corridor, x: 152..210, y: 19..25) ===
	_fill_rect(152, 19, 210, 25, 1)
	_fill_rect(179, 16, 183, 19, 3) # Ruins watchtower bastion

	# === ZONE 5: Carrefour 2 (x: 208..296) ===
	_fill_rect(208, 10, 212, 34, 1) # Left fork apron
	# TOP: Gorge Sanglante (tight 6-tile tall highland!)
	_fill_rect(211, 8, 293, 13, 3)
	# BOTTOM: Bois de la Source (tight 6-tile tall meadow!)
	_fill_rect(211, 31, 293, 36, 1)
	_fill_rect(292, 10, 296, 34, 1) # Right merge apron

	# === ZONE 6: Cour du Chateau (compact 32x14 arena, x: 294..326, y: 15..29) ===
	_fill_rect(294, 15, 326, 29, 2)

	# === BUILDINGS (100% Tiny Swords!) hugging flanks so corridors stay crisp & walkable ===
	overworld_buildings = [
		# Zone 1: Cozy starter cottage
		{"rect": Rect2(5.5 * TILE, 19.1 * TILE, 130, 114), "kind": "house1", "biome": "plains", "solid": true},
		# Zone 2 Top: Bastion watchtower
		{"rect": Rect2(74.5 * TILE, 5.2 * TILE, 118, 118), "kind": "tower", "biome": "ice", "solid": true},
		# Zone 2 Bottom: Countryside farmhouse
		{"rect": Rect2(64.0 * TILE, 31.1 * TILE, 134, 112), "kind": "house3", "biome": "plains", "solid": true},
		# Zone 3: Compact Village de Valombre
		{"rect": Rect2(129.0 * TILE, 16.4 * TILE, 172, 130), "kind": "monastery", "biome": "desert", "solid": true},
		{"rect": Rect2(134.0 * TILE, 16.6 * TILE, 132, 114), "kind": "house1", "biome": "plains", "solid": true},
		{"rect": Rect2(139.0 * TILE, 16.6 * TILE, 132, 114), "kind": "house2", "biome": "plains", "solid": true},
		{"rect": Rect2(133.0 * TILE, 26.2 * TILE, 132, 114), "kind": "house3", "biome": "desert", "solid": true},
		{"rect": Rect2(139.0 * TILE, 26.2 * TILE, 138, 114), "kind": "archery", "biome": "plains", "solid": true},
		{"rect": Rect2(149.0 * TILE, 16.8 * TILE, 118, 116), "kind": "tower", "biome": "plains", "solid": true},
		{"rect": Rect2(149.0 * TILE, 26.0 * TILE, 118, 116), "kind": "tower", "biome": "plains", "solid": true},
		# Zone 4: Mid-chapter ruins watchtower on north bastion
		{"rect": Rect2(179.5 * TILE, 16.2 * TILE, 118, 118), "kind": "tower", "biome": "ice", "solid": true},
		# Zone 5 Bottom: Frere Luc's cozy hermitage
		{"rect": Rect2(232.0 * TILE, 31.1 * TILE, 136, 112), "kind": "monastery", "biome": "plains", "solid": true},
		# Zone 6: Compact Grand Castle Courtyard
		{"rect": Rect2(319.0 * TILE, 20.1 * TILE, 260, 220), "kind": "castle", "biome": "plains", "solid": true},
		{"rect": Rect2(296.0 * TILE, 15.8 * TILE, 118, 118), "kind": "tower", "biome": "plains", "solid": true},
		{"rect": Rect2(296.0 * TILE, 26.4 * TILE, 118, 118), "kind": "tower", "biome": "plains", "solid": true},
		{"rect": Rect2(305.0 * TILE, 15.8 * TILE, 156, 118), "kind": "barracks", "biome": "plains", "solid": true},
		{"rect": Rect2(305.0 * TILE, 26.4 * TILE, 156, 118), "kind": "barracks", "biome": "plains", "solid": true},
		{"rect": Rect2(313.0 * TILE, 15.8 * TILE, 118, 118), "kind": "tower", "biome": "plains", "solid": true},
		{"rect": Rect2(313.0 * TILE, 26.4 * TILE, 118, 118), "kind": "tower", "biome": "plains", "solid": true},
	]

	# Torches flanking gates, town square, ruins, and castle arena
	torches = [
		Vector2(36.0 * TILE, 20.2 * TILE), Vector2(36.0 * TILE, 24.4 * TILE),
		Vector2(137.0 * TILE, 19.6 * TILE), Vector2(137.0 * TILE, 25.0 * TILE),
		Vector2(148.5 * TILE, 19.6 * TILE), Vector2(148.5 * TILE, 25.0 * TILE),
		Vector2(180.0 * TILE, 20.0 * TILE), Vector2(180.0 * TILE, 24.6 * TILE),
		Vector2(298.0 * TILE, 19.6 * TILE), Vector2(298.0 * TILE, 24.8 * TILE),
		Vector2(313.0 * TILE, 19.6 * TILE), Vector2(313.0 * TILE, 24.8 * TILE),
	]

	# Interactive signposts (players can press Action next to a post to read tactical info!)
	zone_signs = [
		{"pos": Vector2(42.5 * TILE, 11.2 * TILE), "text": "HAUT : Roches (Dur & Court)", "title": "Sentier des Roches", "detail": ["Route courte mais dangereuse !", "Mages sombres (eclairs en chaine) et gobelins bombes."], "col": Color("#ff9c7a")},
		{"pos": Vector2(42.5 * TILE, 33.8 * TILE), "text": "BAS : Fermes (Doux)", "title": "Chemin des Fermes", "detail": ["Route plus longue avec plus de repit.", "Restez groupes pour reanimer vos allies (5s) !"], "col": Color("#8de097")},
		{"pos": Vector2(139.0 * TILE, 19.4 * TILE), "text": "Valombre (Soin !)", "title": "Village de Valombre", "detail": ["Zone sure : vos PV se regenerent lentement.", "A l'Est, la porte est menacee par les hordes !"], "col": Color("#ffe06b")},
		{"pos": Vector2(181.0 * TILE, 19.6 * TILE), "text": "Bois Maudit (Danger !)", "title": "Bois Maudit", "detail": ["Araignees (flaques de poison) et Golem Ogre.", "Esquivez les cercles rouges et les ondes de choc !"], "col": Color("#ffae6b")},
		{"pos": Vector2(210.5 * TILE, 11.2 * TILE), "text": "HAUT : Gorge (Dur !)", "title": "Gorge Sanglante", "detail": ["Chevaliers noirs : charge qui etourdit !", "Escartez-vous des lignes rouges au sol."], "col": Color("#ff7878")},
		{"pos": Vector2(210.5 * TILE, 33.8 * TILE), "text": "BAS : Source (Doux)", "title": "Bois de la Source", "detail": ["Frere Luc vous attend pour vous soigner.", "Bon endroit pour souffler avant le chateau."], "col": Color("#8de097")},
		{"pos": Vector2(300.0 * TILE, 18.6 * TILE), "text": "Chateau (2 Boss !)", "title": "Cour du Chateau", "detail": ["Capitaine Noir : feu & seisme etourdissant.", "Seigneur d'Azur : eclairs en chaine & nova de glace !"], "col": Color("#ff7878")},
	]

	# Calm in-chapter respawn checkpoints (NOT disk saves; disk save only at chapter end!)
	checkpoints = [
		{"id": "ch1_village", "name": "Village de Valombre", "pos": Vector2(138.0 * TILE, 22.2 * TILE), "radius": 220.0},
		{"id": "ch1_fork2", "name": "Carrefour du Bois", "pos": Vector2(210.0 * TILE, 22.0 * TILE), "radius": 200.0},
		{"id": "ch1_castle_gate", "name": "Portes du Chateau", "pos": Vector2(294.5 * TILE, 22.0 * TILE), "radius": 210.0},
	]

	# Gold veins rewarding hard northern shortcuts!
	overworld_gold = [
		{"pos": Vector2(64.0 * TILE, 10.6 * TILE), "idx": 0},
		{"pos": Vector2(106.0 * TILE, 10.8 * TILE), "idx": 2},
		{"pos": Vector2(236.0 * TILE, 10.6 * TILE), "idx": 4},
		{"pos": Vector2(276.0 * TILE, 10.8 * TILE), "idx": 1},
	]

	# === Pass 1: mark every mountain cliff tile cleanly ===
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261226
	var dirs := [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]
	for tx in range(MAP_MIN_X - 4, MAP_MAX_X + 5):
		for ty in range(MAP_MIN_Y - 4, MAP_MAX_Y + 5):
			var c := Vector2i(tx, ty)
			if tile_map.has(c):
				continue
			var is_cliff := (
				ty <= 7
				or (ty <= 18 and (tx <= 39 or (tx >= 153 and tx <= 207)))
				or (ty <= 15 and ((tx >= 127 and tx <= 151) or tx >= 295))
				or (tx >= 45 and tx <= 123 and ty >= 14 and ty <= 18)
				or (tx >= 213 and tx <= 291 and ty >= 14 and ty <= 18)
			)
			if is_cliff:
				border_cliffs[c] = true

	# === Pass 2: perspective cliff-top pines (1.42..1.76!) & dense forest walls ===
	for tx in range(MAP_MIN_X - 4, MAP_MAX_X + 5):
		for ty in range(MAP_MIN_Y - 4, MAP_MAX_Y + 5):
			var c := Vector2i(tx, ty)
			if tile_map.has(c):
				continue
			var base_pos := Vector2(float(tx) * TILE + 32.0, float(ty) * TILE + 32.0)
			if border_cliffs.has(c):
				# Never put trees on rock wall row or grassy rim row right above it!
				if border_cliffs.has(c + Vector2i(0, 1)) and border_cliffs.has(c + Vector2i(0, 2)) and rng.randf() < 0.25:
					var ckind := "tree_frost" if rng.randf() < 0.72 else "rock"
					border_forest_trees.append({
						"pos": base_pos + Vector2(rng.randf_range(-10.0, 10.0), rng.randf_range(-10.0, 10.0)),
						"kind": ckind,
						"scale": rng.randf_range(1.42, 1.76),
						"seed": rng.randf(),
						"is_border": true,
					})
			else:
				var adj_land := false
				for d in dirs:
					if tile_map.has(c + d):
						adj_land = true
						break
				var prob := 0.78 if adj_land else 0.50
				if rng.randf() < prob:
					var choices := ["tree_oak", "tree_jungle", "tree_birch", "tree_pine"]
					var tkind: String = choices[rng.randi_range(0, choices.size() - 1)]
					border_forest_trees.append({
						"pos": base_pos + Vector2(rng.randf_range(-16.0, 16.0), rng.randf_range(-16.0, 16.0)),
						"kind": tkind,
						"scale": rng.randf_range(0.92, 1.24),
						"seed": rng.randf(),
						"is_border": true,
					})
				elif rng.randf() < 0.18:
					overworld_decor.append({
						"pos": base_pos + Vector2(rng.randf_range(-14.0, 14.0), rng.randf_range(-14.0, 14.0)),
						"kind": "bush" if rng.randf() < 0.7 else "rock",
						"size": rng.randf_range(12.0, 18.0),
						"color": Color.WHITE,
					})

	# Valley floor details (kept compact & off cliff bases!)
	for coord in tile_map.keys():
		var c: Vector2i = coord
		var variant: int = tile_map[c]
		var is_edge := not tile_map.has(c + Vector2i(0, -1)) or not tile_map.has(c + Vector2i(0, 1))
		var wp := Vector2(float(c.x) * TILE + 32.0, float(c.y) * TILE + 32.0)
		if wp.distance_to(origin) < 180.0 or _near_building(wp, 90.0):
			continue
		if is_edge and not border_cliffs.has(c + Vector2i(0, -1)) and rng.randf() < 0.22:
			var tkind := "tree_frost" if variant == 3 else ("tree_oak" if rng.randf() < 0.5 else "tree_birch")
			if rng.randf() < 0.20:
				tkind = "stump"
			overworld_props.append({"pos": wp, "kind": tkind, "scale": rng.randf_range(0.80, 1.05), "seed": rng.randf()})
		elif rng.randf() < 0.08:
			var dk := "bush" if rng.randf() < 0.65 else "rock"
			overworld_decor.append({"pos": wp, "kind": dk, "size": rng.randf_range(12.0, 17.0), "color": Color.WHITE})

	for i in range(22):
		clouds.append({"pos": Vector2(float(i) * 960.0, rng.randf_range(360.0, 2350.0)), "idx": i % 8, "speed": rng.randf_range(12.0, 24.0)})

	_index_into_bands(border_forest_trees, border_trees_by_band)
	_index_into_bands(overworld_props, props_by_band)
	_index_into_bands(overworld_decor, decor_by_band)
	_bake_tile_columns()

	dungeon_data = {
		"key": "chapter1_castle",
		"kind": "dungeon",
		"name": "Cour du Chateau",
		"boss_name": "Capitaine Noir",
		"biome": "cave",
		"gate": Vector2(298.0 * TILE, 22.0 * TILE),
		"boss_trigger": Vector2(304.0 * TILE, 22.0 * TILE),
		"boss_point": Vector2(315.0 * TILE, 22.0 * TILE),
	}


func _bake_tile_columns() -> void:
	walk_tiles_by_col.clear()
	cliff_tiles_by_col.clear()
	for coord in tile_map.keys():
		var c: Vector2i = coord
		var variant: int = tile_map[c]
		var has_l: bool = tile_map.has(c + Vector2i(-1, 0))
		var has_r: bool = tile_map.has(c + Vector2i(1, 0))
		var has_u: bool = tile_map.has(c + Vector2i(0, -1))
		var has_d: bool = tile_map.has(c + Vector2i(0, 1))
		var col_i := 0 if not has_l else (2 if not has_r else 1)
		var row_i := 0 if not has_u else (2 if not has_d else 1)
		if not walk_tiles_by_col.has(c.x):
			walk_tiles_by_col[c.x] = []
		walk_tiles_by_col[c.x].append({
			"ty": c.y,
			"variant": variant,
			"pos": Vector2(float(c.x) * TILE, float(c.y) * TILE),
			"src": Rect2(float(col_i * 64), float(row_i * 64), 64.0, 64.0),
		})
	for coord in border_cliffs.keys():
		var c: Vector2i = coord
		var has_l: bool = border_cliffs.has(c + Vector2i(-1, 0))
		var has_r: bool = border_cliffs.has(c + Vector2i(1, 0))
		var has_u: bool = border_cliffs.has(c + Vector2i(0, -1))
		var has_d: bool = border_cliffs.has(c + Vector2i(0, 1))
		var has_d2: bool = border_cliffs.has(c + Vector2i(0, 2))
		var col_i := 5 if not has_l else (7 if not has_r else 6)
		var src: Rect2
		var has_shadow := false
		if not has_d:
			src = Rect2(float(col_i * 64), 256.0, 64.0, 64.0)
			has_shadow = true
		elif not has_d2:
			src = Rect2(float(col_i * 64), 192.0, 64.0, 64.0)
		else:
			var row_i := 0 if not has_u else 1
			src = Rect2(float(col_i * 64), float(row_i * 64), 64.0, 64.0)
		if not cliff_tiles_by_col.has(c.x):
			cliff_tiles_by_col[c.x] = []
		cliff_tiles_by_col[c.x].append({
			"ty": c.y,
			"pos": Vector2(float(c.x) * TILE, float(c.y) * TILE),
			"src": src,
			"has_shadow": has_shadow,
		})


func _near_building(p: Vector2, pad: float) -> bool:
	for b in overworld_buildings:
		if Rect2(b["rect"]).grow(pad).has_point(p):
			return true
	return false


func get_biome(world_pos: Vector2) -> String:
	var tx := world_pos.x / TILE
	var ty := world_pos.y / TILE
	if chapter_id == 2:
		if tx < 18.0 and ty >= 26.0:
			return "castle_hall"
		elif tx <= 31.0 and ty > 12.0:
			return "castle_gallery"
		elif tx <= 46.5 and ty <= 13.0:
			return "castle_puzzle"
		elif tx <= 83.5 and ty <= 15.0:
			return "castle_bridge"
		elif tx <= 86.5 and ty > 15.0:
			return "castle_rampart"
		elif tx <= 121.0 and ty >= 26.0:
			return "castle_viaduct"
		elif tx >= 117.0 and ty <= 15.5:
			return "castle_throne"
		return "castle_rampart"
	if tx < 42.0:
		return "plains"
	elif tx < 126.0:
		return "ice" if ty < 22.0 else "jungle"
	elif tx < 152.0:
		return "desert"
	elif tx < 210.0:
		return "plains"
	elif tx < 294.0:
		return "ice" if ty < 22.0 else "jungle"
	return "cave"


func get_distance_tier(world_pos: Vector2) -> int:
	var tx := world_pos.x / TILE
	var ty := world_pos.y / TILE
	if chapter_id == 2:
		if tx < 24.0 and ty >= 27.0:
			return 2
		elif tx < 34.0 and ty >= 12.0:
			return 2
		elif tx < 47.0 and ty <= 13.0:
			return 3
		elif tx < 84.0 and ty <= 15.0:
			return 4
		elif tx < 87.0 and ty > 15.0:
			return 4
		elif tx < 121.5:
			return 5
		return 5
	if tx < 44.0:
		return 1
	elif tx < 126.0:
		return 2
	elif tx < 154.0:
		return 3
	elif tx < 212.0:
		return 3
	elif tx < 294.0:
		return 4
	return 5


func is_passable_terrain(pos: Vector2) -> bool:
	if chapter_id == 2:
		if dynamic_walk_rect.size.x > 0.0 and dynamic_walk_rect.has_point(pos):
			return true
		for br in dynamic_block_rects:
			if br.has_point(pos):
				return false
	var c := Vector2i(floori(pos.x / TILE), floori(pos.y / TILE))
	return tile_map.has(c)


func resolve_building_collision(pos: Vector2, radius: float) -> Vector2:
	var result := pos
	for b in overworld_buildings:
		if not bool(b.get("solid", true)):
			continue
		var r: Rect2 = b["rect"]
		var closest := Vector2(clampf(result.x, r.position.x, r.end.x), clampf(result.y, r.position.y, r.end.y))
		var diff := result - closest
		var d2 := diff.length_squared()
		if d2 < radius * radius:
			if d2 > 0.0001:
				result = closest + diff.normalized() * radius
			else:
				var dl := absf(result.x - r.position.x)
				var dr := absf(r.end.x - result.x)
				var dt := absf(result.y - r.position.y)
				var db := absf(r.end.y - result.y)
				var m := minf(minf(dl, dr), minf(dt, db))
				if m == dl: result.x = r.position.x - radius
				elif m == dr: result.x = r.end.x + radius
				elif m == dt: result.y = r.position.y - radius
				else: result.y = r.end.y + radius
	if chapter_id == 2:
		for col_pos in castle_columns:
			var cr := Rect2(col_pos.x - 16.0, col_pos.y - 14.0, 32.0, 28.0)
			var c_close := Vector2(clampf(result.x, cr.position.x, cr.end.x), clampf(result.y, cr.position.y, cr.end.y))
			var c_diff := result - c_close
			var c_d2 := c_diff.length_squared()
			if c_d2 < radius * radius:
				if c_d2 > 0.0001:
					result = c_close + c_diff.normalized() * radius
				else:
					result.x = cr.position.x - radius
		for br in dynamic_block_rects:
			var b_close := Vector2(clampf(result.x, br.position.x, br.end.x), clampf(result.y, br.position.y, br.end.y))
			var b_diff := result - b_close
			var b_d2 := b_diff.length_squared()
			if b_d2 < radius * radius:
				if b_d2 > 0.0001:
					result = b_close + b_diff.normalized() * radius
				else:
					var bdl := absf(result.x - br.position.x)
					var bdr := absf(br.end.x - result.x)
					var bdt := absf(result.y - br.position.y)
					var bdb := absf(br.end.y - result.y)
					var bm := minf(minf(bdl, bdr), minf(bdt, bdb))
					if bm == bdl: result.x = br.position.x - radius
					elif bm == bdr: result.x = br.end.x + radius
					elif bm == bdt: result.y = br.position.y - radius
					else: result.y = br.end.y + radius
	return result


func is_inside_town(pos: Vector2) -> bool:
	var tx := pos.x / TILE
	var ty := pos.y / TILE
	if chapter_id == 2:
		return tx >= 74.0 and tx <= 85.0 and ty >= 30.0 and ty <= 36.0
	return tx >= 126.0 and tx <= 152.0 and ty >= 16.0 and ty <= 28.0


func is_inside_cave(_pos: Vector2) -> bool:
	return false


func get_structures_near(_world_pos: Vector2) -> Array:
	return [dungeon_data]


func find_nearest_dungeon(_from_pos: Vector2, cleared_dungeons: Dictionary) -> Dictionary:
	if dungeon_data.is_empty() or cleared_dungeons.has(str(dungeon_data["key"])):
		return {}
	return dungeon_data


func get_overworld_camps() -> Array[Dictionary]:
	return [
		# Zone 2 Top (Roches — HARD): archers behind barricade, spider pack, tactical squad
		{"pos": Vector2(58.0 * TILE, 10.5 * TILE), "biome": "ice", "members": ["gobelin_horde", "gobelin_horde", "gobelin_horde", "gobelin_bombe"]},
		{"pos": Vector2(81.0 * TILE, 10.5 * TILE), "biome": "ice", "members": ["archer_brigand", "archer_brigand"]},
		{"pos": Vector2(110.0 * TILE, 10.5 * TILE), "biome": "ice", "members": ["chevalier", "mage_sombre", "archer_brigand"]},
		# Zone 2 Bottom (Fermes — EASY & LIVELY): swarm, bat flutter, demon pack, orc duo
		{"pos": Vector2(56.0 * TILE, 33.5 * TILE), "biome": "jungle", "members": ["gobelin_horde", "gobelin_horde", "gobelin_horde", "gobelin_horde", "gobelin_horde"]},
		{"pos": Vector2(86.0 * TILE, 33.5 * TILE), "biome": "jungle", "members": ["bat", "bat", "bat", "bat"]},
		{"pos": Vector2(102.0 * TILE, 33.5 * TILE), "biome": "jungle", "members": ["loup", "loup", "loup"]},
		{"pos": Vector2(116.0 * TILE, 33.5 * TILE), "biome": "jungle", "members": ["orc", "archer_brigand"]},
		# Zone 4 (Bois Maudit — mid-chapter adventure stretch!)
		{"pos": Vector2(166.0 * TILE, 22.0 * TILE), "biome": "plains", "members": ["spider", "spider", "spider", "spider"]},
		{"pos": Vector2(182.0 * TILE, 22.0 * TILE), "biome": "plains", "members": ["orc", "orc", "archer_brigand"]},
		# Zone 5 Top (Gorge Sanglante — HARD): skeleton horde, spiders+mage, heavy guard
		{"pos": Vector2(226.0 * TILE, 10.5 * TILE), "biome": "ice", "members": ["squelette", "squelette", "squelette", "squelette", "gobelin_bombe", "gobelin_bombe"]},
		{"pos": Vector2(248.0 * TILE, 10.5 * TILE), "biome": "ice", "members": ["spider", "spider", "mage_sombre"]},
		{"pos": Vector2(280.0 * TILE, 10.5 * TILE), "biome": "ice", "members": ["chevalier", "mage_sombre", "mage_sombre"]},
		# Zone 5 Bottom (Bois de la Source — SCENIC): neutral golem, bat+orc, knight duel
		{"pos": Vector2(222.0 * TILE, 33.5 * TILE), "biome": "jungle", "members": ["golem_neutre"]},
		{"pos": Vector2(256.0 * TILE, 33.5 * TILE), "biome": "jungle", "members": ["bat", "bat", "bat", "orc"]},
		{"pos": Vector2(276.0 * TILE, 33.5 * TILE), "biome": "jungle", "members": ["chevalier"]},
	]


func get_cave_camps() -> Array[Dictionary]:
	return []


func get_event_spots() -> Array[Dictionary]:
	return [
		{
			"pos": Vector2(150.0 * TILE, 22.0 * TILE),
			"title": "Horde a la Porte Est de Valombre !",
			"biome": "plains",
			"members": ["gobelin_horde", "gobelin_horde", "gobelin_horde"],
			"wave2_members": ["blood_monster", "archer_brigand", "archer_brigand"],
		},
	]


func get_chapter1_story_beats() -> Array[Dictionary]:
	# Full-screen blocking dialogues are kept ONLY for the start tutorial & key story moments.
	# Tactical tips live on NPCs and interactive signposts; minor events use light HUD toasts.
	return [
		{
			"id": "intro", "x": 0.0, "speaker": "Ancien Mael", "avatar": 1,
			"lines": ["Bienvenue dans Valombre, heros !", "Avancez vers l'Est. Si un allie tombe, restez sur lui 5s pour le reanimer !"],
		},
		{
			"id": "barricade", "x": 580.0, "speaker": "Ancien Mael", "avatar": 1,
			"lines": ["Des caisses bloquent le sentier !", "Attaquez avec X/Espace. Lisez les panneaux pour connaitre les dangers."],
		},
		{
			"id": "slime", "x": 1000.0, "speaker": "Ancien Mael", "avatar": 1,
			"silent_toast": true,
			"toast": "Un slime curieux se promene !",
		},
		{
			"id": "soft_ambush", "x": 1650.0, "speaker": "Eclaireur Lino", "avatar": 2,
			"silent_toast": true,
			"toast": "Embuscade de gobelins !",
			"soft_ambush": true,
		},
		{
			"id": "guards", "x": 2050.0, "speaker": "Eclaireur Lino", "avatar": 2,
			"silent_toast": true,
			"toast": "Deux orcs gardent la sortie !",
		},
		{
			"id": "fork1", "x": 2620.0, "speaker": "Eclaireur Lino", "avatar": 2,
			"silent_toast": true,
			"toast": "Carrefour : lisez les panneaux !",
		},
		{
			"id": "pincer1", "x": 5900.0, "speaker": "Eclaireur Lino", "avatar": 2,
			"silent_toast": true,
			"toast": "EMBUSCADE : Devant et derriere !",
			"pincer_event": true,
		},
		{
			"id": "village", "x": 8320.0, "speaker": "Clara", "avatar": 3,
			"lines": ["Bienvenue a Valombre !", "Vos blessures sont soignees. Le Chateau vous attend a l'Est !"],
			"heal_party": true,
		},
		{
			"id": "stream_event", "x": 9450.0, "speaker": "Garde Yvon", "avatar": 4,
			"silent_toast": true,
			"toast": "ALERTE : Porte Est attaquee !",
			"stream_event": true,
		},
		{
			"id": "panic_horde_1", "x": 10400.0, "speaker": "Paysan Theo", "avatar": 1,
			"panic_horde": true,
			"panic_title": "UNE HORDE ARRIVE !",
			"panic_shout": "ATTENTION ! ATTENTION !! ILS ARRIVENT !",
			"swarm_members": [
				"gobelin_horde", "gobelin_horde", "gobelin_horde", "gobelin_horde", "gobelin_horde",
				"gobelin_horde", "gobelin_horde", "gobelin_horde", "gobelin_horde", "gobelin_horde",
				"spider", "spider", "spider", "spider", "spider",
				"bat", "bat", "bat",
				"gobelin_bombe", "gobelin_bombe",
			],
		},
		{
			"id": "mid_ogre", "x": 12400.0, "speaker": "Garde Yvon", "avatar": 4,
			"silent_toast": true,
			"toast": "Un Golem Ogre approche !",
			"mid_ogre": true,
		},
		{
			"id": "fork2", "x": 13300.0, "speaker": "Eclaireur Lino", "avatar": 2,
			"silent_toast": true,
			"toast": "Dernier carrefour avant le Chateau !",
		},
		{
			"id": "luc_heal", "x": 15000.0, "speaker": "Frere Luc", "avatar": 3,
			"silent_toast": true,
			"toast": "Source benie : equipe soignee !",
			"heal_party": true,
		},
		{
			"id": "panic_horde_2", "x": 16000.0, "speaker": "Eclaireur panique", "avatar": 2,
			"panic_horde": true,
			"panic_title": "EMBUSCADE DEVANT LE CHATEAU !",
			"panic_shout": "ATTENTION ! ATTENTION ! EMBUSCADE !",
			"swarm_members": [
				"gobelin_horde", "gobelin_horde", "gobelin_horde", "gobelin_horde", "gobelin_horde", "gobelin_horde",
				"spider", "spider", "spider", "spider",
				"bat", "bat", "bat",
				"gobelin_bombe", "gobelin_bombe", "gobelin_bombe",
			],
		},
		{
			"id": "double_miniboss", "x": 17000.0, "speaker": "Capitaine Noir", "avatar": 5,
			"silent_toast": true,
			"toast": "Deux Monstres de sang vous barrent la route !",
			"double_miniboss": true,
		},
		{
			"id": "castle", "x": 19400.0, "speaker": "Capitaine Noir", "avatar": 5,
			"lines": ["Seigneur d'Azur, a mes cotes !", "Personne ne quittera cette cour vivant !"],
			"spawn_boss": true,
		},
	]


func _is_in_moat(wx: float, wy: float) -> bool:
	var pt := Vector2(wx, wy)
	for m in castle_moats:
		if m.has_point(pt):
			return true
	return false


func _build_chapter2() -> void:
	tile_map.clear()
	border_cliffs.clear()
	walk_tiles_by_col.clear()
	cliff_tiles_by_col.clear()
	border_forest_trees.clear()
	border_trees_by_band.clear()
	props_by_band.clear()
	decor_by_band.clear()
	overworld_buildings.clear()
	overworld_props.clear()
	overworld_decor.clear()
	overworld_gold.clear()
	water_rocks.clear()
	coast_foam_tiles.clear()
	clouds.clear()
	torches.clear()
	zone_signs.clear()
	checkpoints.clear()
	_clear_castle_data()

	start_pos = Vector2(5.0 * TILE, 31.0 * TILE)

	# === ZONE 1: Vestibule d'Entree (Horizontal Est, x: 2..24, y: 28..34) ===
	_fill_rect(2, 28, 24, 34, 1)

	# === ZONE 2: Galerie des Bannieres (Vertical NORD, x: 18..24, y: 4..29) ===
	_fill_rect(18, 4, 24, 29, 2)
	# Embranchement Est (raccourci bloque par l'eboulement en cinematique #2)
	_fill_rect(25, 13, 30, 17, 3)
	# Alcove secrete Ouest (or + embuscade optionnelle)
	_fill_rect(12, 18, 17, 22, 2)

	# === ZONE 3: Couloir Nord & Salle des Sceaux (Horizontal Est) ===
	_fill_rect(24, 5, 34, 10, 2)
	_fill_rect(34, 3, 46, 12, 4)

	# === ZONE 4: Pont des Douves (variant 11 = planches) & Cour du Chenil ===
	_fill_rect(47, 6, 68, 9, 11)
	_fill_rect(69, 3, 83, 14, 3)

	# === ZONE 5: Descente des Remparts (Vertical SUD) & Quai Ouest ===
	_fill_rect(73, 14, 79, 35, 2)
	_fill_rect(73, 30, 86, 36, 4)

	# === ZONE 6: Viaduc du Chariot Mobile (Gouffre infranchissable x: 87..120) ===
	# Quai Est du Chariot
	_fill_rect(121, 29, 132, 36, 4)

	# === ZONE 7: Montee Royale (Vertical NORD) & Salle du Trone ===
	_fill_rect(124, 15, 130, 29, 2)
	_fill_rect(118, 2, 142, 15, 4)

	# Moats & Chasm rects (rendered as deep castle abyss / water below bridges & cart)
	castle_moats = [
		Rect2(49.0 * TILE, 1.5 * TILE, 18.0 * TILE, 4.5 * TILE),
		Rect2(49.0 * TILE, 10.0 * TILE, 18.0 * TILE, 5.5 * TILE),
		Rect2(87.0 * TILE, 26.5 * TILE, 34.0 * TILE, 13.0 * TILE),
	]
	castle_rail_rect = Rect2(85.0 * TILE, 32.0 * TILE, 38.0 * TILE, 2.0 * TILE)
	castle_balconies = [
		Rect2(99.0 * TILE, 27.0 * TILE, 8.0 * TILE, 2.0 * TILE),
		Rect2(99.0 * TILE, 36.8 * TILE, 8.0 * TILE, 2.0 * TILE),
	]

	# Royal carpets highlighting both horizontal & vertical corridors!
	castle_carpets = [
		Rect2(4.0 * TILE, 30.2 * TILE, 18.5 * TILE, 1.6 * TILE),   # Vestibule Est
		Rect2(20.6 * TILE, 6.0 * TILE, 1.8 * TILE, 24.5 * TILE),   # Galerie Nord
		Rect2(24.0 * TILE, 6.8 * TILE, 10.5 * TILE, 1.5 * TILE),   # Couloir Nord
		Rect2(75.2 * TILE, 14.0 * TILE, 1.6 * TILE, 19.0 * TILE),  # Descente Sud
		Rect2(126.1 * TILE, 14.5 * TILE, 1.8 * TILE, 17.0 * TILE), # Montee Royale
		Rect2(128.6 * TILE, 4.2 * TILE, 2.8 * TILE, 10.5 * TILE),  # Salle du Trone
	]

	# Wall banners along corridors & throne room
	castle_banners = [
		{"pos": Vector2(8.0 * TILE, 27.5 * TILE), "color": "blue"},
		{"pos": Vector2(13.0 * TILE, 27.5 * TILE), "color": "red"},
		{"pos": Vector2(19.5 * TILE, 3.5 * TILE), "color": "blue"},
		{"pos": Vector2(22.5 * TILE, 3.5 * TILE), "color": "red"},
		{"pos": Vector2(27.5 * TILE, 4.5 * TILE), "color": "yellow"},
		{"pos": Vector2(31.5 * TILE, 4.5 * TILE), "color": "blue"},
		{"pos": Vector2(36.0 * TILE, 2.5 * TILE), "color": "blue"},
		{"pos": Vector2(44.0 * TILE, 2.5 * TILE), "color": "blue"},
		{"pos": Vector2(71.5 * TILE, 2.5 * TILE), "color": "red"},
		{"pos": Vector2(80.5 * TILE, 2.5 * TILE), "color": "red"},
		{"pos": Vector2(77.5 * TILE, 29.5 * TILE), "color": "green"},
		{"pos": Vector2(83.5 * TILE, 29.5 * TILE), "color": "yellow"},
		{"pos": Vector2(122.0 * TILE, 1.5 * TILE), "color": "red"},
		{"pos": Vector2(126.0 * TILE, 1.5 * TILE), "color": "yellow"},
		{"pos": Vector2(134.0 * TILE, 1.5 * TILE), "color": "yellow"},
		{"pos": Vector2(138.0 * TILE, 1.5 * TILE), "color": "red"},
	]

	# Animated wall fountains
	castle_fountains = [
		{"pos": Vector2(10.5 * TILE, 27.5 * TILE), "color": "blue"},
		{"pos": Vector2(40.0 * TILE, 2.5 * TILE), "color": "blue"},
		{"pos": Vector2(76.0 * TILE, 2.5 * TILE), "color": "red"},
		{"pos": Vector2(80.5 * TILE, 29.5 * TILE), "color": "blue"},
		{"pos": Vector2(130.0 * TILE, 1.5 * TILE), "color": "red"},
	]

	# Solid stone columns flanking wide halls (kept clear of puzzle plates, gates & cart!)
	castle_columns = [
		Vector2(11.0 * TILE, 29.2 * TILE), Vector2(11.0 * TILE, 33.4 * TILE),
		Vector2(19.2 * TILE, 21.0 * TILE), Vector2(23.8 * TILE, 21.0 * TILE),
		Vector2(19.2 * TILE, 11.5 * TILE), Vector2(23.8 * TILE, 11.5 * TILE),
		Vector2(70.8 * TILE, 5.2 * TILE), Vector2(81.2 * TILE, 5.2 * TILE),
		Vector2(70.8 * TILE, 12.2 * TILE), Vector2(81.2 * TILE, 12.2 * TILE),
		Vector2(121.0 * TILE, 5.5 * TILE), Vector2(139.0 * TILE, 5.5 * TILE),
		Vector2(121.0 * TILE, 11.5 * TILE), Vector2(139.0 * TILE, 11.5 * TILE),
	]

	# Decorative skull props near traps & kennel
	castle_props = [
		{"pos": Vector2(29.0 * TILE, 14.0 * TILE), "kind": "skull"},
		{"pos": Vector2(28.0 * TILE, 16.5 * TILE), "kind": "skull"},
		{"pos": Vector2(72.0 * TILE, 4.0 * TILE), "kind": "skull"},
		{"pos": Vector2(80.5 * TILE, 4.2 * TILE), "kind": "skull"},
		{"pos": Vector2(125.0 * TILE, 3.8 * TILE), "kind": "skull"},
		{"pos": Vector2(135.0 * TILE, 3.8 * TILE), "kind": "skull"},
	]

	# Gold veins rewarding secret West Alcove & kennel flanks
	overworld_gold = [
		{"pos": Vector2(14.0 * TILE, 20.0 * TILE), "idx": 1},
		{"pos": Vector2(15.5 * TILE, 21.2 * TILE), "idx": 3},
		{"pos": Vector2(81.5 * TILE, 4.5 * TILE), "idx": 0},
		{"pos": Vector2(139.5 * TILE, 4.0 * TILE), "idx": 4},
	]

	# Animated flickering torches framing corridors, bridges, docks & throne room
	torches = [
		Vector2(4.0 * TILE, 28.5 * TILE), Vector2(4.0 * TILE, 33.8 * TILE),
		Vector2(17.5 * TILE, 28.5 * TILE), Vector2(17.5 * TILE, 33.8 * TILE),
		Vector2(19.0 * TILE, 26.0 * TILE), Vector2(24.0 * TILE, 26.0 * TILE),
		Vector2(19.0 * TILE, 17.0 * TILE), Vector2(24.0 * TILE, 17.0 * TILE),
		Vector2(19.0 * TILE, 9.0 * TILE), Vector2(24.0 * TILE, 9.0 * TILE),
		Vector2(35.0 * TILE, 4.0 * TILE), Vector2(45.0 * TILE, 4.0 * TILE),
		Vector2(35.0 * TILE, 11.8 * TILE), Vector2(45.0 * TILE, 11.8 * TILE),
		Vector2(49.0 * TILE, 6.4 * TILE), Vector2(49.0 * TILE, 9.4 * TILE),
		Vector2(67.0 * TILE, 6.4 * TILE), Vector2(67.0 * TILE, 9.4 * TILE),
		Vector2(70.5 * TILE, 4.0 * TILE), Vector2(82.0 * TILE, 4.0 * TILE),
		Vector2(74.0 * TILE, 18.0 * TILE), Vector2(78.5 * TILE, 18.0 * TILE),
		Vector2(74.0 * TILE, 26.0 * TILE), Vector2(78.5 * TILE, 26.0 * TILE),
		Vector2(84.5 * TILE, 30.8 * TILE), Vector2(84.5 * TILE, 35.2 * TILE),
		Vector2(122.0 * TILE, 30.8 * TILE), Vector2(122.0 * TILE, 35.2 * TILE),
		Vector2(124.8 * TILE, 22.0 * TILE), Vector2(129.5 * TILE, 22.0 * TILE),
		Vector2(124.5 * TILE, 4.0 * TILE), Vector2(135.5 * TILE, 4.0 * TILE),
		Vector2(124.5 * TILE, 12.0 * TILE), Vector2(135.5 * TILE, 12.0 * TILE),
	]

	# Interactive tactical signposts for Chapter 2
	zone_signs = [
		{
			"pos": Vector2(22.0 * TILE, 27.5 * TILE),
			"text": "Suivez Marin vers le Nord !",
			"title": "Galerie des Bannieres",
			"detail": ["Des piques sortent du sol en rythme.", "Alcove Ouest : tresor cache !"],
			"col": Color("#8cb4ff"),
		},
		{
			"pos": Vector2(36.0 * TILE, 11.2 * TILE),
			"text": "Salle des Sceaux (Enigme !)",
			"title": "Enigme des Sceaux",
			"detail": ["Solo : tirez les 2 leviers puis marchez sur la plaque.", "Coop : tenez les plaques ensemble pour ouvrir la grille !"],
			"col": Color("#6be0ff"),
		},
		{
			"pos": Vector2(48.0 * TILE, 5.8 * TILE),
			"text": "Pont des Douves -> Chenil",
			"title": "Pont des Douves",
			"detail": ["Maitre-Chien Varkor garde la Cour !", "Boucle de feu, onde de repousse et chiens de garde !"],
			"col": Color("#ffb86b"),
		},
		{
			"pos": Vector2(82.5 * TILE, 34.8 * TILE),
			"text": "Quai du Chariot (Montez !)",
			"title": "Viaduc du Chariot",
			"detail": ["Forgeron Borin soigne votre equipe ici.", "Montez tous sur le chariot pour traverser le gouffre !"],
			"col": Color("#ffd06b"),
		},
		{
			"pos": Vector2(129.0 * TILE, 16.5 * TILE),
			"text": "Portes de la Salle du Trone",
			"title": "Commandant d'Acier",
			"detail": ["Enchainements mortels : feu, melee, repousse, chiens & charge !", "Sous 50% PV, il invoque l'Esprit de Braise !"],
			"col": Color("#ff6e6e"),
		},
	]

	# Calm in-chapter respawn checkpoints (NOT disk saves; disk save only at chapter end!)
	checkpoints = [
		{"id": "ch2_puzzle", "name": "Salle des Sceaux", "pos": Vector2(35.8 * TILE, 7.5 * TILE), "radius": 180.0},
		{"id": "ch2_dock_west", "name": "Quai du Chariot", "pos": Vector2(80.5 * TILE, 33.0 * TILE), "radius": 200.0},
		{"id": "ch2_dock_east", "name": "Quai Est du Viaduc", "pos": Vector2(126.5 * TILE, 32.5 * TILE), "radius": 200.0},
	]

	_bake_castle_columns()

	dungeon_data = {
		"key": "chapter2_throne",
		"kind": "dungeon",
		"name": "Salle du Trone",
		"boss_name": "Commandant d'Acier",
		"biome": "castle_throne",
		"gate": Vector2(127.0 * TILE, 15.2 * TILE),
		"boss_trigger": Vector2(127.0 * TILE, 14.5 * TILE),
		"boss_point": Vector2(130.0 * TILE, 6.5 * TILE),
	}


func _bake_castle_columns() -> void:
	walk_tiles_by_col.clear()
	cliff_tiles_by_col.clear()
	border_cliffs.clear()

	# Pre-bake walkable floor tiles by column (with deterministic slab variety 1..8, or 11 = bridge planks)
	for coord in tile_map.keys():
		var c: Vector2i = coord
		var variant: int = int(tile_map[c])
		var floor_idx := 1 + posmod(c.x * 7 + c.y * 13, 8)
		if not walk_tiles_by_col.has(c.x):
			walk_tiles_by_col[c.x] = []
		walk_tiles_by_col[c.x].append({
			"ty": c.y,
			"variant": variant,
			"floor_idx": floor_idx,
			"pos": Vector2(float(c.x) * TILE, float(c.y) * TILE),
			"src": Rect2(0.0, 0.0, 16.0, 16.0),
		})

	# Mark surrounding stone wall tiles (skip moat interiors so chasm/water stays visible)
	var wall_offsets := [
		Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1),
		Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1),
		Vector2i(0, -2),
	]
	for coord in tile_map.keys():
		var c: Vector2i = coord
		for off in wall_offsets:
			var wc: Vector2i = c + off
			if tile_map.has(wc) or border_cliffs.has(wc):
				continue
			var wx := (float(wc.x) + 0.5) * TILE
			var wy := (float(wc.y) + 0.5) * TILE
			if _is_in_moat(wx, wy):
				continue
			border_cliffs[wc] = true

	# Pre-bake wall sprite kind per column
	for coord in border_cliffs.keys():
		var c: Vector2i = coord
		var walk_s := tile_map.has(c + Vector2i(0, 1))
		var walk_n := tile_map.has(c + Vector2i(0, -1))
		var walk_e := tile_map.has(c + Vector2i(1, 0))
		var walk_w := tile_map.has(c + Vector2i(-1, 0))
		var wall_kind := "top"
		var has_shadow := false
		if walk_s:
			wall_kind = "mid"
			has_shadow = true
		elif walk_e and not walk_w:
			wall_kind = "left"
		elif walk_w and not walk_e:
			wall_kind = "right"
		elif walk_n:
			wall_kind = "mid"
		else:
			wall_kind = "top"
		if not cliff_tiles_by_col.has(c.x):
			cliff_tiles_by_col[c.x] = []
		cliff_tiles_by_col[c.x].append({
			"ty": c.y,
			"pos": Vector2(float(c.x) * TILE, float(c.y) * TILE),
			"wall_kind": wall_kind,
			"has_shadow": has_shadow,
			"src": Rect2(0.0, 0.0, 16.0, 16.0),
		})


func get_chapter2_camps() -> Array[Dictionary]:
	return [
		# Zone 1: Vestibule d'Entree (intro guards)
		{"pos": Vector2(14.5 * TILE, 31.0 * TILE), "biome": "castle_hall", "members": ["orc_masque", "squelette", "squelette"]},
		# Zone 2: Galerie des Bannieres (Vertical Nord)
		{"pos": Vector2(21.0 * TILE, 21.5 * TILE), "biome": "castle_gallery", "members": ["chien_garde", "chien_garde", "archer_brigand"]},
		{"pos": Vector2(21.0 * TILE, 10.0 * TILE), "biome": "castle_gallery", "members": ["orc_masque", "diablotin", "diablotin"]},
		# Alcove secrete Ouest
		{"pos": Vector2(15.0 * TILE, 20.0 * TILE), "biome": "castle_gallery", "members": ["chevalier", "mage_sombre"]},
		# Zone 3: Couloir Nord avant Salle des Sceaux
		{"pos": Vector2(30.0 * TILE, 7.5 * TILE), "biome": "castle_puzzle", "members": ["squelette", "squelette", "gobelin_bombe", "mage_sombre"]},
		# Zone 4: Pont des Douves
		{"pos": Vector2(56.0 * TILE, 7.5 * TILE), "biome": "castle_bridge", "members": ["orc_masque", "archer_brigand", "diablotin", "diablotin"]},
		{"pos": Vector2(63.5 * TILE, 7.5 * TILE), "biome": "castle_bridge", "members": ["chien_garde", "chien_garde", "gobelin_bombe"]},
		# Zone 5: Descente des Remparts (Vertical Sud)
		{"pos": Vector2(76.0 * TILE, 19.5 * TILE), "biome": "castle_rampart", "members": ["demon_geolier", "diablotin", "diablotin"]},
		{"pos": Vector2(76.0 * TILE, 26.5 * TILE), "biome": "castle_rampart", "members": ["squelette", "squelette", "squelette", "mage_sombre"]},
		# Zone 7: Montee Royale (Vertical Nord)
		{"pos": Vector2(127.0 * TILE, 24.5 * TILE), "biome": "castle_throne", "members": ["chevalier", "orc_masque", "archer_brigand"]},
		{"pos": Vector2(127.0 * TILE, 19.0 * TILE), "biome": "castle_throne", "members": ["demon_geolier", "chien_garde", "chien_garde"]},
	]
