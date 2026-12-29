extends RefCounted

# Lazy cached loader & frame-drawing helpers for the Tiny Swords asset pack.
# Returns empty Dictionary / null cleanly if any file is missing so callers can fall back.

const BASE := "res://assets/tiny_swords/"

static var _tex_cache: Dictionary = {}
static var _sheet_cache: Dictionary = {}
static var _flipped_tex_cache: Dictionary = {}


static func _get_flipped_tex(tex: Texture2D) -> Texture2D:
	if tex == null:
		return null
	if _flipped_tex_cache.has(tex):
		return _flipped_tex_cache[tex]
	var img := tex.get_image()
	if img == null:
		_flipped_tex_cache[tex] = null
		return null
	var copy: Image = img.duplicate()
	if copy.is_compressed():
		copy.decompress()
	copy.flip_x()
	var ftex := ImageTexture.create_from_image(copy)
	_flipped_tex_cache[tex] = ftex
	return ftex


static func _get_tex(rel_path: String) -> Texture2D:
	if _tex_cache.has(rel_path):
		return _tex_cache[rel_path]
	var full := BASE + rel_path
	var tex: Texture2D = null
	if ResourceLoader.exists(full):
		var res = load(full)
		if res is Texture2D:
			tex = res
	_tex_cache[rel_path] = tex
	return tex


static func _get_abs_tex(res_path: String) -> Texture2D:
	if _tex_cache.has(res_path):
		return _tex_cache[res_path]
	var tex: Texture2D = null
	if ResourceLoader.exists(res_path):
		var res = load(res_path)
		if res is Texture2D:
			tex = res
	if tex == null:
		var abs_path := ProjectSettings.globalize_path(res_path)
		if FileAccess.file_exists(abs_path):
			var img := Image.load_from_file(abs_path)
			if img != null and not img.is_empty():
				tex = ImageTexture.create_from_image(img)
	_tex_cache[res_path] = tex
	return tex


static func get_0x72_frames(prefix: String, anim: String = "idle") -> Array[Texture2D]:
	var frames: Array[Texture2D] = []
	for i in range(4):
		var p := "res://assets/0x72_DungeonTilesetII_v1.7/frames/%s_%s_anim_f%d.png" % [prefix, anim, i]
		var tex := _get_abs_tex(p)
		if tex != null:
			frames.append(tex)
	return frames


static func get_0x72_chest_frames() -> Array[Texture2D]:
	var frames: Array[Texture2D] = []
	for i in range(3):
		var p := "res://assets/0x72_DungeonTilesetII_v1.7/frames/chest_full_open_anim_f%d.png" % i
		var tex := _get_abs_tex(p)
		if tex != null:
			frames.append(tex)
	return frames


static func get_0x72_crate_tex() -> Texture2D:
	return _get_abs_tex("res://assets/0x72_DungeonTilesetII_v1.7/frames/crate.png")


static func get_0x72_skull_tex() -> Texture2D:
	return _get_abs_tex("res://assets/0x72_DungeonTilesetII_v1.7/frames/skull.png")


static func get_ninja_skull_tex() -> Texture2D:
	return _get_abs_tex("res://assets/Ninja Adventure - Asset Pack/Items/Object/Skull.png")


static func get_ninja_bone_tex() -> Texture2D:
	return _get_abs_tex("res://assets/Ninja Adventure - Asset Pack/Items/WeaponCharacter/Bone/Sprite.png")


static func get_ninja_slime_sheet() -> Dictionary:
	var tex := _get_abs_tex("res://assets/Ninja Adventure - Asset Pack/Actor/Monster/Slime/Slime.png")
	if tex == null:
		return {}
	return {"tex": tex, "fw": 16, "fh": 16, "cols": maxi(1, int(tex.get_width()) / 16), "dest": 58.0, "y_off": -6.0, "tint": Color.WHITE}


static func get_world_map_tex() -> Texture2D:
	return _get_abs_tex("res://assets/ui/world_map_floating_island.png")


static func get_ninja_monster_sheet(folder_name: String, dest: float = 58.0) -> Dictionary:
	var ckey := "nmon:%s:%.1f" % [folder_name, dest]
	if _sheet_cache.has(ckey):
		return _sheet_cache[ckey]
	var path := "res://assets/Ninja Adventure - Asset Pack/Actor/Monster/%s/SpriteSheet.png" % folder_name
	var tex := _get_abs_tex(path)
	if tex == null:
		path = "res://assets/Ninja Adventure - Asset Pack/Actor/Monster/%s/%s.png" % [folder_name, folder_name]
		tex = _get_abs_tex(path)
	if tex == null:
		_sheet_cache[ckey] = {}
		return {}
	var res := {"tex": tex, "fw": 16, "fh": 16, "cols": maxi(1, int(tex.get_width()) / 16), "dest": dest, "y_off": -6.0, "tint": Color.WHITE}
	_sheet_cache[ckey] = res
	return res


static func get_ninja_animal_sheet(kind: String) -> Dictionary:
	var path := ""
	match kind:
		"cat":
			path = "res://assets/Ninja Adventure - Asset Pack/Actor/Animal/Cat/SpriteSheet.png"
		"dog":
			path = "res://assets/Ninja Adventure - Asset Pack/Actor/Animal/Dog/SpriteSheet.png"
		_:
			return {}
	var tex := _get_abs_tex(path)
	if tex == null:
		return {}
	return {"tex": tex, "fw": 16, "fh": 16, "cols": maxi(1, int(tex.get_width()) / 16)}


static func get_tiny_rpg_sheet(char_id: String, anim_state: String) -> Dictionary:
	var anim := "Idle"
	if anim_state == "attack":
		anim = "Attack01"
	elif anim_state == "run":
		anim = "Walk"
	elif anim_state == "death":
		anim = "Death"
	var path := ""
	var dest := 215.0
	var y_off := -8.0
	match char_id:
		"soldier":
			path = "res://assets/Tiny RPG Character Asset Pack 01 v2.0 -Free Soldier&Orc/Characters(100x100 split)/Soldier/Soldier/Soldier_%s.png" % anim
			dest = 275.0
			y_off = -12.0
		"orc":
			path = "res://assets/Tiny RPG Character Asset Pack 01 v2.0 -Free Soldier&Orc/Characters(100x100 split)/Orc/Orc/Orc_%s.png" % anim
			dest = 285.0
			y_off = -12.0
		"demon_a":
			path = "res://assets/Tiny RPG Character Asset Pack 02 -Free Demon_A&Blood Monster_A/Characters(100x100 split)/Demon_A/Demon_A/Demon_A_%s.png" % anim
			dest = 295.0
			y_off = -14.0
		"blood_monster_a":
			path = "res://assets/Tiny RPG Character Asset Pack 02 -Free Demon_A&Blood Monster_A/Characters(100x100 split)/Blood Monster_A/Blood Monster_A/Blood Monster_A_%s.png" % anim
			dest = 315.0
			y_off = -16.0
		_:
			return {}
	var tex := _get_abs_tex(path)
	if tex == null:
		return {}
	return {
		"tex": tex,
		"fw": 100,
		"fh": 100,
		"dest": dest,
		"tint": Color.WHITE,
		"y_off": y_off,
		"cols": maxi(1, int(tex.get_width()) / 100),
		"has_death_anim": (anim_state == "death"),
	}


static func get_ninja_fx_sheet(fx_name: String) -> Dictionary:
	var ckey := "nfx:" + fx_name
	if _sheet_cache.has(ckey):
		return _sheet_cache[ckey]
	var path := ""
	var fw := 32
	var fh := 32
	match fx_name:
		"thunder":
			path = "res://assets/Ninja Adventure - Asset Pack/FX/Elemental/Thunder/SpriteSheet.png"
			fw = 20
			fh = 28
		"ice":
			path = "res://assets/Ninja Adventure - Asset Pack/FX/Elemental/Ice/SpriteSheet.png"
			fw = 32
			fh = 32
		"magic_circle":
			path = "res://assets/Ninja Adventure - Asset Pack/FX/Magic/Circle/SpriteSheetSpark.png"
			fw = 32
			fh = 32
		"rock_spike":
			path = "res://assets/Ninja Adventure - Asset Pack/FX/Elemental/RockSpike/SpriteSheet.png"
			fw = 54
			fh = 48
		"plant":
			path = "res://assets/Ninja Adventure - Asset Pack/FX/Elemental/Plant/SpriteSheet.png"
			fw = 30
			fh = 28
		"flam":
			path = "res://assets/Ninja Adventure - Asset Pack/FX/Elemental/Flam/SpriteSheet.png"
			fw = 25
			fh = 30
		"explosion_sm":
			path = "res://assets/Ninja Adventure - Asset Pack/FX/Elemental/Explosion/SpriteSheet.png"
			fw = 40
			fh = 40
		"claw_double":
			path = "res://assets/Ninja Adventure - Asset Pack/FX/Attack/ClawDouble/SpriteSheet.png"
			fw = 32
			fh = 32
		"slash_circular":
			path = "res://assets/Ninja Adventure - Asset Pack/FX/Slash/SpriteSheetCircular.png"
			fw = 63
			fh = 55
		"slash_arc":
			path = "res://assets/Ninja Adventure - Asset Pack/FX/Slash/SpriteSheetArc.png"
			fw = 38
			fh = 34
		"circle_orange":
			path = "res://assets/Ninja Adventure - Asset Pack/FX/Magic/Circle/SpriteSheetOrange.png"
			fw = 32
			fh = 32
		"spark":
			path = "res://assets/Ninja Adventure - Asset Pack/FX/Magic/Spark/SpriteSheet.png"
			fw = 30
			fh = 35
		"smoke_ring":
			path = "res://assets/Ninja Adventure - Asset Pack/FX/Smoke/SmokeCircular/SpriteSheet.png"
			fw = 30
			fh = 14
		"smoke_puff":
			path = "res://assets/Ninja Adventure - Asset Pack/FX/Smoke/Smoke/SpriteSheet.png"
			fw = 32
			fh = 32
		_:
			_sheet_cache[ckey] = {}
			return {}
	var tex := _get_abs_tex(path)
	if tex == null:
		_sheet_cache[ckey] = {}
		return {}
	var res := {"tex": tex, "fw": fw, "fh": fh, "cols": maxi(1, int(tex.get_width()) / fw)}
	_sheet_cache[ckey] = res
	return res


static func draw_sheet_frame(
	canvas: CanvasItem,
	tex: Texture2D,
	frame_w: int,
	frame_h: int,
	frame_idx: int,
	center: Vector2,
	dest_size: Vector2,
	flip_x: bool = false,
	modulate: Color = Color.WHITE
) -> void:
	if tex == null or frame_w <= 0 or frame_h <= 0:
		return
	var sheet_w := int(tex.get_width())
	var cols := maxi(1, sheet_w / frame_w)
	var col := posmod(frame_idx, cols)
	var dst := Rect2(center - dest_size * 0.5, dest_size)
	if flip_x:
		var ftex := _get_flipped_tex(tex)
		if ftex != null:
			var src_flip := Rect2(float(sheet_w - (col + 1) * frame_w), 0.0, float(frame_w), float(frame_h))
			canvas.draw_texture_rect_region(ftex, dst, src_flip, modulate)
		else:
			var src_fb := Rect2(float(col * frame_w), 0.0, float(frame_w), float(frame_h))
			canvas.draw_set_transform(center, 0.0, Vector2(-1.0, 1.0))
			canvas.draw_texture_rect_region(tex, Rect2(-dest_size * 0.5, dest_size), src_fb, modulate)
			canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		var src := Rect2(float(col * frame_w), 0.0, float(frame_w), float(frame_h))
		canvas.draw_texture_rect_region(tex, dst, src, modulate)


static func draw_tex(
	canvas: CanvasItem,
	tex: Texture2D,
	rect: Rect2,
	flip_x: bool = false,
	modulate: Color = Color.WHITE
) -> void:
	if tex == null:
		return
	if flip_x:
		var ftex := _get_flipped_tex(tex)
		if ftex != null:
			canvas.draw_texture_rect(ftex, rect, false, modulate)
		else:
			var c := rect.position + rect.size * 0.5
			canvas.draw_set_transform(c, 0.0, Vector2(-1.0, 1.0))
			canvas.draw_texture_rect(tex, Rect2(-rect.size * 0.5, rect.size), false, modulate)
			canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		canvas.draw_texture_rect(tex, rect, false, modulate)


static func get_hero_sheet(class_id: int, anim_state: String) -> Dictionary:
	var ckey := "hero:%d:%s" % [class_id, anim_state]
	if _sheet_cache.has(ckey):
		return _sheet_cache[ckey]
	var path := ""
	var fw := 192
	var fh := 192
	var dest := 130.0
	var tint := Color.WHITE
	var y_off := -18.0

	match class_id:
		0: # Archer (Blue Archer, soft emerald tint)
			tint = Color(0.86, 1.0, 0.88)
			match anim_state:
				"attack": path = "Units/Blue Units/Archer/Archer_Shoot.png"
				"run": path = "Units/Blue Units/Archer/Archer_Run.png"
				_: path = "Units/Blue Units/Archer/Archer_Idle.png"
		1: # Mage (custom Tiny Swords-style sprite, fallback to Blue Monk)
			tint = Color.WHITE
			match anim_state:
				"attack": path = "res://assets/custom_heroes/mage/Mage_Attack.png"
				"run": path = "res://assets/custom_heroes/mage/Mage_Run.png"
				_: path = "res://assets/custom_heroes/mage/Mage_Idle.png"
		2: # Assassin (custom Tiny Swords-style sprite, fallback to Purple Pawn Knife)
			tint = Color.WHITE
			match anim_state:
				"attack": path = "res://assets/custom_heroes/assassin/Assassin_Attack.png"
				"run": path = "res://assets/custom_heroes/assassin/Assassin_Run.png"
				_: path = "res://assets/custom_heroes/assassin/Assassin_Idle.png"
		3: # Pretre (Yellow Monk)
			tint = Color(1.0, 0.98, 0.88)
			match anim_state:
				"attack": path = "Units/Yellow Units/Monk/Heal.png"
				"run": path = "Units/Yellow Units/Monk/Run.png"
				_: path = "Units/Yellow Units/Monk/Idle.png"
		4: # Ingenieur (Yellow Pawn Hammer)
			tint = Color(1.0, 0.92, 0.78)
			match anim_state:
				"attack": path = "Units/Yellow Units/Pawn/Pawn_Interact Hammer.png"
				"run": path = "Units/Yellow Units/Pawn/Pawn_Run Hammer.png"
				_: path = "Units/Yellow Units/Pawn/Pawn_Idle Hammer.png"
		5: # Druide (custom Tiny Swords-style sprite, fallback to Blue Monk)
			tint = Color.WHITE
			match anim_state:
				"attack": path = "res://assets/custom_heroes/druid/Druid_Attack.png"
				"run": path = "res://assets/custom_heroes/druid/Druid_Run.png"
				_: path = "res://assets/custom_heroes/druid/Druid_Idle.png"
		6: # Guerrier (Red Warrior)
			dest = 140.0
			match anim_state:
				"guard": path = "Units/Red Units/Warrior/Warrior_Guard.png"
				"attack": path = "Units/Red Units/Warrior/Warrior_Attack1.png"
				"run": path = "Units/Red Units/Warrior/Warrior_Run.png"
				_: path = "Units/Red Units/Warrior/Warrior_Idle.png"
		7: # Paladin (Yellow Lancer, 320x320 frames)
			fw = 320
			fh = 320
			dest = 212.0
			y_off = -22.0
			match anim_state:
				"guard": path = "Units/Yellow Units/Lancer/Lancer_Right_Defence.png"
				"attack": path = "Units/Yellow Units/Lancer/Lancer_Right_Attack.png"
				"run": path = "Units/Yellow Units/Lancer/Lancer_Run.png"
				_: path = "Units/Yellow Units/Lancer/Lancer_Idle.png"
		8: # Barbare (custom Tiny Swords-style sprite, fallback to Red Pawn Axe)
			dest = 136.0
			tint = Color.WHITE
			match anim_state:
				"attack": path = "res://assets/custom_heroes/barbarian/Barbarian_Attack.png"
				"run": path = "res://assets/custom_heroes/barbarian/Barbarian_Run.png"
				_: path = "res://assets/custom_heroes/barbarian/Barbarian_Idle.png"
		_:
			_sheet_cache[ckey] = {}
			return {}

	var tex := _get_abs_tex(path) if path.begins_with("res://") else _get_tex(path)
	if tex == null and class_id in [1, 2, 5, 8]:
		var fb_path := ""
		match class_id:
			1:
				match anim_state:
					"attack": fb_path = "Units/Blue Units/Monk/Heal.png"
					"run": fb_path = "Units/Blue Units/Monk/Run.png"
					_: fb_path = "Units/Blue Units/Monk/Idle.png"
				tint = Color(0.85, 0.94, 1.0)
			2:
				match anim_state:
					"attack": fb_path = "Units/Purple Units/Pawn/Pawn_Interact Knife.png"
					"run": fb_path = "Units/Purple Units/Pawn/Pawn_Run Knife.png"
					_: fb_path = "Units/Purple Units/Pawn/Pawn_Idle Knife.png"
				tint = Color(0.95, 0.84, 1.0)
			5:
				match anim_state:
					"attack": fb_path = "Units/Blue Units/Monk/Heal.png"
					"run": fb_path = "Units/Blue Units/Monk/Run.png"
					_: fb_path = "Units/Blue Units/Monk/Idle.png"
				tint = Color(0.68, 1.0, 0.70)
			8:
				match anim_state:
					"attack": fb_path = "Units/Red Units/Pawn/Pawn_Interact Axe.png"
					"run": fb_path = "Units/Red Units/Pawn/Pawn_Run Axe.png"
					_: fb_path = "Units/Red Units/Pawn/Pawn_Idle Axe.png"
				tint = Color(1.0, 0.85, 0.78)
		tex = _get_tex(fb_path)
	if tex == null:
		_sheet_cache[ckey] = {}
		return {}
	var res := {
		"tex": tex,
		"fw": fw,
		"fh": fh,
		"dest": dest,
		"tint": tint,
		"y_off": y_off,
		"cols": maxi(1, int(tex.get_width()) / fw),
	}
	_sheet_cache[ckey] = res
	return res


static func get_enemy_sheet(enemy_name: String, is_boss: bool, anim_state: String, biome: String = "plains") -> Dictionary:
	var ckey := "enemy:%s:%d:%s:%s" % [enemy_name, 1 if is_boss else 0, anim_state, biome]
	if _sheet_cache.has(ckey):
		return _sheet_cache[ckey]
	var res := _build_enemy_sheet(enemy_name, is_boss, anim_state, biome)
	_sheet_cache[ckey] = res
	return res


static func _build_enemy_sheet(enemy_name: String, is_boss: bool, anim_state: String, biome: String = "plains") -> Dictionary:
	var ox_anim := "run" if anim_state == "run" else "idle"

	if is_boss:
		if enemy_name.contains("Varkor"):
			var v_anim := "Hit" if anim_state == "death" else ("Walk" if anim_state == "run" else "Idle")
			var v_path := "res://assets/Ninja Adventure - Asset Pack/Actor/Boss/DemonCyclop/%s.png" % v_anim
			var v_tex := _get_abs_tex(v_path)
			if v_tex != null:
				return {
					"tex": v_tex,
					"fw": 50,
					"fh": 50,
					"dest": 156.0,
					"dest_w": 156.0,
					"dest_h": 156.0,
					"tint": Color.WHITE,
					"y_off": -26.0,
					"cols": maxi(1, int(v_tex.get_width()) / 50),
				}
		elif enemy_name.contains("Commandant"):
			var c_anim := "Hit" if anim_state == "death" else ("Attack" if anim_state == "attack" else ("Walk" if anim_state == "run" else "Idle"))
			var c_path := "res://assets/Ninja Adventure - Asset Pack/Actor/Boss/TenguRed/%s.png" % c_anim
			var c_tex := _get_abs_tex(c_path)
			if c_tex != null:
				return {
					"tex": c_tex,
					"fw": 82,
					"fh": 82,
					"dest": 192.0,
					"dest_w": 192.0,
					"dest_h": 192.0,
					"tint": Color.WHITE,
					"y_off": -34.0,
					"cols": maxi(1, int(c_tex.get_width()) / 82),
				}
		elif enemy_name.contains("Braise"):
			var f_anim := "Hit" if anim_state == "death" else "Idle"
			var f_path := "res://assets/Ninja Adventure - Asset Pack/Actor/Boss/GiantFlam/%s.png" % f_anim
			var f_tex := _get_abs_tex(f_path)
			if f_tex != null:
				return {
					"tex": f_tex,
					"fw": 50,
					"fh": 50,
					"dest": 136.0,
					"dest_w": 136.0,
					"dest_h": 136.0,
					"tint": Color.WHITE,
					"y_off": -24.0,
					"cols": maxi(1, int(f_tex.get_width()) / 50),
				}
		var folder := "GiantBlueSamurai" if (enemy_name.contains("Azur") or enemy_name.contains("Bleu")) else "GiantRedSamurai"
		var b_anim := "Hit" if anim_state == "death" else ("Walk" if anim_state == "run" else "Idle")
		var boss_path := "res://assets/Ninja Adventure - Asset Pack/Actor/Boss/%s/%s.png" % [folder, b_anim]
		var btex := _get_abs_tex(boss_path)
		if btex != null:
			# GiantRedSamurai & GiantBlueSamurai are 576x48 => 6 frames of 96x48 (2:1 aspect ratio)!
			return {
				"tex": btex,
				"fw": 96,
				"fh": 48,
				"dest": 250.0,
				"dest_w": 250.0,
				"dest_h": 125.0,
				"tint": Color.WHITE if folder == "GiantBlueSamurai" else Color(1.0, 0.96, 0.96),
				"y_off": -28.0,
				"cols": maxi(1, int(btex.get_width()) / 96),
			}
		var fb_path := "Units/Black Units/Warrior/Warrior_%s.png" % ("Attack2" if anim_state == "attack" else ("Run" if anim_state == "run" else "Idle"))
		var fb_tex := _get_tex(fb_path)
		if fb_tex == null:
			return {}
		return {
			"tex": fb_tex,
			"fw": 192,
			"fh": 192,
			"dest": 260.0,
			"tint": Color(1.0, 0.72, 0.72) if biome == "plains" else (Color(0.72, 0.90, 1.0) if biome == "ice" else Color(1.0, 0.85, 0.6)),
			"y_off": -32.0,
			"cols": maxi(1, int(fb_tex.get_width()) / 192),
		}
	elif enemy_name.begins_with("Monstre de sang"):
		var s := get_tiny_rpg_sheet("blood_monster_a", anim_state)
		if not s.is_empty():
			return s
	elif enemy_name.begins_with("Chien"):
		var dtex := _get_abs_tex("res://assets/Ninja Adventure - Asset Pack/Actor/Animal/DogBlack/SpriteSheet.png")
		if dtex != null:
			return {"tex": dtex, "fw": 18, "fh": 17, "cols": maxi(1, int(dtex.get_width()) / 18), "dest": 54.0, "dest_w": 54.0, "dest_h": 51.0, "y_off": -6.0, "tint": Color.WHITE}
	elif enemy_name.begins_with("Diablotin"):
		var f := get_0x72_frames("imp", ox_anim)
		if not f.is_empty():
			return {"frames": f, "dest_w": 52.0, "dest_h": 52.0, "y_off": -10.0, "tint": Color.WHITE}
	elif enemy_name.begins_with("Garde"):
		var f := get_0x72_frames("masked_orc", ox_anim)
		if not f.is_empty():
			return {"frames": f, "dest_w": 68.0, "dest_h": 74.0, "y_off": -16.0, "tint": Color.WHITE}
	elif enemy_name.begins_with("Geolier"):
		var f := get_0x72_frames("big_demon", ox_anim)
		if not f.is_empty():
			return {"frames": f, "dest_w": 112.0, "dest_h": 126.0, "y_off": -26.0, "tint": Color.WHITE}
	elif enemy_name.begins_with("Araignee"):
		var s := get_ninja_monster_sheet("SpiderRed", 58.0)
		if not s.is_empty():
			return s
	elif enemy_name.begins_with("Chauve-souris"):
		var s := get_ninja_monster_sheet("BlueBat", 56.0)
		if not s.is_empty():
			return s
	elif enemy_name.begins_with("Demon") or enemy_name.begins_with("Loup"):
		var s := get_tiny_rpg_sheet("demon_a", anim_state)
		if not s.is_empty():
			return s
		var f := get_0x72_frames("chort", ox_anim)
		if not f.is_empty():
			return {"frames": f, "dest_w": 62.0, "dest_h": 78.0, "y_off": -16.0, "tint": Color.WHITE}
	elif enemy_name.begins_with("Orc"):
		var s := get_tiny_rpg_sheet("orc", anim_state)
		if not s.is_empty():
			return s
		var f := get_0x72_frames("goblin", ox_anim)
		if not f.is_empty():
			return {"frames": f, "dest_w": 62.0, "dest_h": 62.0, "y_off": -12.0, "tint": Color.WHITE}
	elif enemy_name.begins_with("Mage"):
		var f := get_0x72_frames("orc_shaman", ox_anim)
		if not f.is_empty():
			return {"frames": f, "dest_w": 66.0, "dest_h": 86.0, "y_off": -18.0, "tint": Color.WHITE}
		return get_ranged_enemy_sheet(anim_state, biome)
	elif enemy_name.begins_with("Archer"):
		return get_ranged_enemy_sheet(anim_state, biome)
	elif enemy_name.begins_with("Golem"):
		var f := get_0x72_frames("ogre", ox_anim)
		if not f.is_empty():
			return {"frames": f, "dest_w": 118.0, "dest_h": 132.0, "y_off": -28.0, "tint": Color.WHITE}
	elif enemy_name.begins_with("Chevalier"):
		return get_heavy_enemy_sheet(anim_state, biome)
	elif enemy_name.begins_with("Slime"):
		var s := get_ninja_slime_sheet()
		if not s.is_empty():
			return s
		var f := get_0x72_frames("goblin", ox_anim)
		if not f.is_empty():
			return {"frames": f, "dest_w": 56.0, "dest_h": 56.0, "y_off": -10.0, "tint": Color(0.65, 1.0, 0.72)}
	elif enemy_name.begins_with("Squelette"):
		var f := get_0x72_frames("skelet", ox_anim)
		if not f.is_empty():
			return {"frames": f, "dest_w": 62.0, "dest_h": 62.0, "y_off": -12.0, "tint": Color.WHITE}
	else: # Gobelin
		var f := get_0x72_frames("goblin", ox_anim)
		if not f.is_empty():
			return {"frames": f, "dest_w": 62.0, "dest_h": 62.0, "y_off": -12.0, "tint": Color.WHITE}

	var path := ""
	var fw := 192
	var fh := 192
	var dest := 112.0
	var tint := Color(0.75, 1.0, 0.70)
	var y_off := -10.0
	match anim_state:
		"attack": path = "Units/Black Units/Pawn/Pawn_Interact Knife.png"
		"run": path = "Units/Black Units/Pawn/Pawn_Run Knife.png"
		_: path = "Units/Black Units/Pawn/Pawn_Idle Knife.png"
	if biome == "ice":
		tint = Color(0.68, 0.88, 1.0)
	elif biome == "desert":
		tint = Color(1.0, 0.88, 0.60)
	var tex := _get_tex(path)
	if tex == null:
		return {}
	return {
		"tex": tex,
		"fw": fw,
		"fh": fh,
		"dest": dest,
		"tint": tint,
		"y_off": y_off,
		"cols": maxi(1, int(tex.get_width()) / fw),
	}


static func get_tree_sheet(kind: String) -> Dictionary:
	var ckey := "tree:" + kind
	if _sheet_cache.has(ckey):
		return _sheet_cache[ckey]
	var idx := 1
	var fh := 256
	match kind:
		"tree_oak":
			idx = 1
			fh = 256
		"tree_jungle":
			idx = 2
			fh = 256
		"tree_birch":
			idx = 3
			fh = 192
		"tree_pine", "tree_frost":
			idx = 4
			fh = 192
		"tree_willow":
			idx = 2
			fh = 256
		_:
			_sheet_cache[ckey] = {}
			return {}
	var tex := _get_tex("Terrain/Resources/Wood/Trees/Tree%d.png" % idx)
	if tex == null:
		_sheet_cache[ckey] = {}
		return {}
	var res := {
		"tex": tex,
		"fw": 192,
		"fh": fh,
		"cols": maxi(1, int(tex.get_width()) / 192),
	}
	_sheet_cache[ckey] = res
	return res


static func get_stump_tex(seed_val: float) -> Texture2D:
	var idx := 1 + (int(absf(seed_val) * 100.0) % 4)
	return _get_tex("Terrain/Resources/Wood/Trees/Stump %d.png" % idx)


static func get_bush_sheet(seed_val: float) -> Dictionary:
	var idx := 1 + (int(absf(seed_val) * 100.0) % 4)
	var ckey := "bush:%d" % idx
	if _sheet_cache.has(ckey):
		return _sheet_cache[ckey]
	var tex := _get_tex("Terrain/Decorations/Bushes/Bushe%d.png" % idx)
	if tex == null:
		_sheet_cache[ckey] = {}
		return {}
	var res := {"tex": tex, "fw": 128, "fh": 128, "cols": maxi(1, int(tex.get_width()) / 128)}
	_sheet_cache[ckey] = res
	return res


static func get_rock_tex(seed_val: float) -> Texture2D:
	var idx := 1 + (int(absf(seed_val) * 100.0) % 4)
	return _get_tex("Terrain/Decorations/Rocks/Rock%d.png" % idx)


static func get_building_tex(kind: String, biome: String) -> Texture2D:
	var color_dir := "Red Buildings"
	match biome:
		"ice": color_dir = "Blue Buildings"
		"desert": color_dir = "Yellow Buildings"
		"jungle": color_dir = "Purple Buildings"
		_: color_dir = "Red Buildings"
	var fname := ""
	match kind:
		"castle": fname = "Castle.png"
		"barracks": fname = "Barracks.png"
		"archery": fname = "Archery.png"
		"monastery", "tavern": fname = "Monastery.png"
		"tower": fname = "Tower.png"
		"house1", "house": fname = "House1.png"
		"house2", "lodge": fname = "House2.png"
		"house3", "adobe": fname = "House3.png"
		_: return null
	return _get_tex("Buildings/%s/%s" % [color_dir, fname])


static func get_sheep_sheet(anim: String) -> Dictionary:
	var ckey := "sheep:" + anim
	if _sheet_cache.has(ckey):
		return _sheet_cache[ckey]
	var path := "Terrain/Resources/Meat/Sheep/Sheep_Idle.png"
	if anim == "move":
		path = "Terrain/Resources/Meat/Sheep/Sheep_Move.png"
	elif anim == "grass":
		path = "Terrain/Resources/Meat/Sheep/Sheep_Grass.png"
	var tex := _get_tex(path)
	if tex == null:
		_sheet_cache[ckey] = {}
		return {}
	var res := {"tex": tex, "fw": 128, "fh": 128, "cols": maxi(1, int(tex.get_width()) / 128)}
	_sheet_cache[ckey] = res
	return res


static func get_duck_tex() -> Texture2D:
	return _get_tex("Terrain/Decorations/Rubber Duck/Rubber duck.png")


static func get_gold_stone_tex(idx: int) -> Texture2D:
	var clamped := 1 + posmod(idx, 6)
	return _get_tex("Terrain/Resources/Gold/Gold Stones/Gold Stone %d.png" % clamped)


static func get_npc_sheet(variant: int, anim: String) -> Dictionary:
	var v := posmod(variant, 4)
	var ckey := "npc:%d:%s" % [v, anim]
	if _sheet_cache.has(ckey):
		return _sheet_cache[ckey]
	if v == 1:
		var soldier := get_tiny_rpg_sheet("soldier", anim)
		if not soldier.is_empty():
			_sheet_cache[ckey] = soldier
			return soldier
	var path := ""
	var moving := anim == "run"
	match v:
		0: path = "Units/Blue Units/Pawn/Pawn_%s.png" % ("Run" if moving else "Idle")
		1: path = "Units/Blue Units/Warrior/Warrior_%s.png" % ("Run" if moving else "Idle")
		2: path = "Units/Yellow Units/Monk/%s.png" % ("Run" if moving else "Idle")
		_: path = "Units/Red Units/Pawn/Pawn_%s Wood.png" % ("Run" if moving else "Idle")
	var tex := _get_tex(path)
	if tex == null:
		_sheet_cache[ckey] = {}
		return {}
	var res := {"tex": tex, "fw": 192, "fh": 192, "cols": maxi(1, int(tex.get_width()) / 192)}
	_sheet_cache[ckey] = res
	return res


static func get_ranged_enemy_sheet(anim_state: String, biome: String) -> Dictionary:
	var path := "Units/Black Units/Archer/Archer_Idle.png"
	if anim_state == "attack":
		path = "Units/Black Units/Archer/Archer_Shoot.png"
	elif anim_state == "run":
		path = "Units/Black Units/Archer/Archer_Run.png"
	var tex := _get_tex(path)
	if tex == null:
		return {}
	var tint := Color(1.0, 0.88, 0.72) if biome == "desert" else (Color(0.75, 0.90, 1.0) if biome == "ice" else Color(0.95, 0.86, 0.86))
	return {"tex": tex, "fw": 192, "fh": 192, "dest": 128.0, "tint": tint, "y_off": -16.0, "cols": maxi(1, int(tex.get_width()) / 192)}


static func get_heavy_enemy_sheet(anim_state: String, biome: String) -> Dictionary:
	var path := "Units/Black Units/Lancer/Lancer_Idle.png"
	if anim_state == "attack":
		path = "Units/Black Units/Lancer/Lancer_Right_Attack.png"
	elif anim_state == "run":
		path = "Units/Black Units/Lancer/Lancer_Run.png"
	var tex := _get_tex(path)
	if tex == null:
		return {}
	var tint := Color(0.8, 0.9, 1.0) if biome == "ice" else (Color(1.0, 0.85, 0.65) if biome == "desert" else Color(0.95, 0.82, 0.82))
	return {"tex": tex, "fw": 320, "fh": 320, "dest": 205.0, "tint": tint, "y_off": -24.0, "cols": maxi(1, int(tex.get_width()) / 320)}


static func get_fx_sheet(fx_name: String) -> Dictionary:
	var ckey := "fx:" + fx_name
	if _sheet_cache.has(ckey):
		return _sheet_cache[ckey]
	var path := ""
	var fw := 192
	var fh := 192
	match fx_name:
		"fire":
			path = "Particle FX/Fire_01.png"
			fw = 64
			fh = 64
		"explosion":
			path = "Particle FX/Explosion_01.png"
			fw = 192
			fh = 192
		"dust":
			path = "Particle FX/Dust_01.png"
			fw = 64
			fh = 64
		"dust2":
			path = "Particle FX/Dust_02.png"
			fw = 64
			fh = 64
		"explosion2":
			path = "Particle FX/Explosion_02.png"
			fw = 192
			fh = 192
		"heal":
			path = "Units/Yellow Units/Monk/Heal_Effect.png"
			fw = 192
			fh = 192
		_:
			_sheet_cache[ckey] = {}
			return {}
	var tex := _get_tex(path)
	if tex == null:
		_sheet_cache[ckey] = {}
		return {}
	var res := {"tex": tex, "fw": fw, "fh": fh, "cols": maxi(1, int(tex.get_width()) / fw)}
	_sheet_cache[ckey] = res
	return res


static func get_tilemap_tex(variant: int) -> Texture2D:
	var v := clampi(variant, 1, 5)
	return _get_tex("Terrain/Tileset/Tilemap_color%d.png" % v)


static func get_water_bg_tex() -> Texture2D:
	return _get_tex("Terrain/Tileset/Water Background color.png")


static func get_water_foam_sheet() -> Dictionary:
	var tex := _get_tex("Terrain/Tileset/Water Foam.png")
	if tex == null:
		return {}
	return {"tex": tex, "fw": 192, "fh": 192, "cols": maxi(1, int(tex.get_width()) / 192)}


static func get_water_rock_tex(idx: int) -> Texture2D:
	var i := 1 + posmod(idx, 4)
	return _get_tex("Terrain/Decorations/Rocks in the Water/Water Rocks_0%d.png" % i)


static func get_cloud_tex(idx: int) -> Texture2D:
	var i := 1 + posmod(idx, 8)
	return _get_tex("Terrain/Decorations/Clouds/Clouds_0%d.png" % i)


static func get_paper_tex() -> Texture2D:
	return _get_tex("UI Elements/UI Elements/Papers/SpecialPaper.png")


static func get_avatar_tex(idx: int) -> Texture2D:
	var i := clampi(idx, 1, 12)
	return _get_tex("UI Elements/UI Elements/Human Avatars/Avatars_%02d.png" % i)


static func get_castle_floor_tex(idx: int) -> Texture2D:
	var i := 1 + posmod(idx - 1, 8)
	return _get_abs_tex("res://assets/0x72_DungeonTilesetII_v1.7/frames/floor_%d.png" % i)


static func get_castle_wall_tex(kind: String) -> Texture2D:
	var fname := "wall_mid.png"
	match kind:
		"mid": fname = "wall_mid.png"
		"top": fname = "wall_top_mid.png"
		"left": fname = "wall_left.png"
		"right": fname = "wall_right.png"
		"top_left": fname = "wall_top_left.png"
		"top_right": fname = "wall_top_right.png"
		"column": fname = "column.png"
	return _get_abs_tex("res://assets/0x72_DungeonTilesetII_v1.7/frames/" + fname)


static func get_castle_banner_tex(color_name: String) -> Texture2D:
	var col := color_name if color_name in ["red", "blue", "yellow", "green"] else "red"
	return _get_abs_tex("res://assets/0x72_DungeonTilesetII_v1.7/frames/wall_banner_%s.png" % col)


static func get_castle_fountain_frames(color_name: String, part: String = "basin") -> Array[Texture2D]:
	var col := "blue" if color_name == "blue" else "red"
	var p := "mid" if part == "mid" else "basin"
	var frames: Array[Texture2D] = []
	for i in range(3):
		var tex := _get_abs_tex("res://assets/0x72_DungeonTilesetII_v1.7/frames/wall_fountain_%s_%s_anim_f%d.png" % [p, col, i])
		if tex != null:
			frames.append(tex)
	return frames


static func get_castle_door_tex(open: bool) -> Texture2D:
	return _get_abs_tex("res://assets/0x72_DungeonTilesetII_v1.7/frames/%s" % ("doors_leaf_open.png" if open else "doors_leaf_closed.png"))


static func get_castle_door_frame_top_tex() -> Texture2D:
	return _get_abs_tex("res://assets/0x72_DungeonTilesetII_v1.7/frames/doors_frame_top.png")


static func get_castle_button_tex(color_name: String, pressed: bool) -> Texture2D:
	var col := "blue" if color_name == "blue" else "red"
	var st := "down" if pressed else "up"
	return _get_abs_tex("res://assets/0x72_DungeonTilesetII_v1.7/frames/button_%s_%s.png" % [col, st])


static func get_castle_lever_tex(active: bool) -> Texture2D:
	return _get_abs_tex("res://assets/0x72_DungeonTilesetII_v1.7/frames/%s" % ("lever_right.png" if active else "lever_left.png"))


static func get_castle_spike_frames() -> Array[Texture2D]:
	var frames: Array[Texture2D] = []
	for i in range(4):
		var tex := _get_abs_tex("res://assets/0x72_DungeonTilesetII_v1.7/frames/floor_spikes_anim_f%d.png" % i)
		if tex != null:
			frames.append(tex)
	return frames


static func get_castle_prop_tex(kind: String) -> Texture2D:
	var fname := "skull.png" if kind == "skull" else "hole.png"
	return _get_abs_tex("res://assets/0x72_DungeonTilesetII_v1.7/frames/" + fname)


# Kenney Tiny Dungeon (16x16 tiles, 0..131):
# 54 = wagonnet acier horizontal, 70 = rail horizontal milieu, 79 = rail bout gauche,
# 80 = rail bout droit, 76/77/78 = rambardes fer gauche/milieu/droite,
# 63/75 = planches bois, 82 = tonneau bois.
static func get_kenney_tile_tex(tile_idx: int) -> Texture2D:
	var idx := clampi(tile_idx, 0, 131)
	return _get_abs_tex("res://assets/kenney_tinyDungeon/Tiles/tile_%04d.png" % idx)


const SKILL_ICON_BASE := "res://assets/Ninja Adventure - Asset Pack/Ui/Skill Icon/"

const CLASS_SKILL_ICONS := [
	# 0 Archer
	{"attack": "res://assets/0x72_DungeonTilesetII_v1.7/frames/weapon_bow.png", "special": "Items & Weapon/Arrow.png", "ulti": "Items & Weapon/Kunai.png"},
	# 1 Mage
	{"attack": "res://assets/0x72_DungeonTilesetII_v1.7/frames/weapon_red_magic_staff.png", "special": "Spell/BookThunder.png", "ulti": "Spell/OrbWater.png"},
	# 2 Assassin
	{"attack": "res://assets/0x72_DungeonTilesetII_v1.7/frames/weapon_knife.png", "special": "Spell/Cut.png", "ulti": "Spell/Camouflage.png"},
	# 3 Pretre
	{"attack": "res://assets/0x72_DungeonTilesetII_v1.7/frames/weapon_green_magic_staff.png", "special": "Spell/Heal.png", "ulti": "Spell/OrbLight.png"},
	# 4 Ingenieur
	{"attack": "res://assets/0x72_DungeonTilesetII_v1.7/frames/weapon_hammer.png", "special": "Spell/Explosion.png", "ulti": "Job & Action/Repair.png"},
	# 5 Druide
	{"attack": "res://assets/0x72_DungeonTilesetII_v1.7/frames/weapon_green_magic_staff.png", "special": "Job & Action/Plant.png", "ulti": "Spell/OrbPlant.png"},
	# 6 Guerrier
	{"attack": "res://assets/0x72_DungeonTilesetII_v1.7/frames/weapon_knight_sword.png", "special": "Spell/DefenseUpgrade.png", "ulti": "Items & Weapon/Armor.png"},
	# 7 Paladin
	{"attack": "res://assets/0x72_DungeonTilesetII_v1.7/frames/weapon_golden_sword.png", "special": "Spell/MagicWeapon.png", "ulti": "Spell/BookLight.png"},
	# 8 Barbare
	{"attack": "res://assets/0x72_DungeonTilesetII_v1.7/frames/weapon_double_axe.png", "special": "Items & Weapon/Guard.png", "ulti": "Spell/OrbFire.png"},
]


static func get_skill_icon_tex(rel_path: String, disabled: bool = false) -> Texture2D:
	if rel_path.is_empty():
		return null
	if disabled:
		var fname := rel_path.get_file()
		var d_rel := ""
		if fname.begins_with("Orb") and fname.ends_with(".png"):
			d_rel = rel_path.get_base_dir().path_join("OrbDisabled.png")
		elif fname.ends_with(".png"):
			d_rel = rel_path.substr(0, rel_path.length() - 4) + "Disabled.png"
		if not d_rel.is_empty():
			var d_tex := _get_abs_tex(SKILL_ICON_BASE + d_rel)
			if d_tex != null:
				return d_tex
	return _get_abs_tex(SKILL_ICON_BASE + rel_path)


static func get_class_skill_icon(class_id: int, slot_kind: String, disabled: bool = false) -> Texture2D:
	if slot_kind == "dash":
		return get_skill_icon_tex("Items & Weapon/Boot.png", disabled)
	if slot_kind == "potion":
		return get_skill_icon_tex("Job & Action/Potion.png", disabled)
	var cid := clampi(class_id, 0, CLASS_SKILL_ICONS.size() - 1)
	var entry: Dictionary = CLASS_SKILL_ICONS[cid]
	if slot_kind == "attack":
		return _get_abs_tex(str(entry.get("attack", "")))
	if slot_kind == "special" or slot_kind == "ulti":
		return get_skill_icon_tex(str(entry.get(slot_kind, "")), disabled)
	return null
