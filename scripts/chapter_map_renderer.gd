extends RefCounted

const DrawUtils = preload("res://scripts/draw_utils.gd")
const SpriteBank = preload("res://scripts/sprite_bank.gd")
const EntityRenderer = preload("res://scripts/entity_renderer.gd")

const MAP_W := 1280.0
const MAP_H := 720.0

# Curvature offsets for quadratic Bezier segments connecting Ch 1..7 across the floating island
const SEG_CURVES := [
	Vector2(-18.0, -48.0),  # 1 Foret -> 2 Chateau
	Vector2(20.0, 42.0),    # 2 Chateau -> 3 Donjon
	Vector2(-16.0, -52.0),  # 3 Donjon -> 4 Jungle
	Vector2(22.0, 46.0),    # 4 Jungle -> 5 Desert
	Vector2(-14.0, -48.0),  # 5 Desert -> 6 Enfer/Lave
	Vector2(18.0, 34.0),    # 6 Enfer/Lave -> 7 Plaines/Village
]

const PLAYER_COLORS := [
	Color("#4ea8ff"), # J1
	Color("#ff6b6b"), # J2
	Color("#6be07d"), # J3
	Color("#f5c84c"), # J4
]


static func _seg_ctrl(p0: Vector2, p1: Vector2, seg_idx: int) -> Vector2:
	var mid := (p0 + p1) * 0.5
	if seg_idx >= 0 and seg_idx < SEG_CURVES.size():
		return mid + SEG_CURVES[seg_idx]
	return mid


static func sample_path_pos(chapters: Array, t: float) -> Vector2:
	if chapters.is_empty():
		return Vector2(MAP_W * 0.5, MAP_H * 0.5)
	if chapters.size() == 1:
		return Vector2(chapters[0]["map_pos"])
	var max_t := float(chapters.size() - 1)
	var ct := clampf(t, 0.0, max_t)
	var i := mini(int(floor(ct)), chapters.size() - 2)
	var f := ct - float(i)
	var p0 := Vector2(chapters[i]["map_pos"])
	var p1 := Vector2(chapters[i + 1]["map_pos"])
	var ctrl := _seg_ctrl(p0, p1, i)
	var u := 1.0 - f
	return u * u * p0 + 2.0 * u * f * ctrl + f * f * p1


static func sample_path_tangent(chapters: Array, t: float) -> Vector2:
	if chapters.size() < 2:
		return Vector2.RIGHT
	var max_t := float(chapters.size() - 1)
	var ct := clampf(t, 0.0, max_t)
	var i := mini(int(floor(ct)), chapters.size() - 2)
	var f := ct - float(i)
	var p0 := Vector2(chapters[i]["map_pos"])
	var p1 := Vector2(chapters[i + 1]["map_pos"])
	var ctrl := _seg_ctrl(p0, p1, i)
	var d := 2.0 * (1.0 - f) * (ctrl - p0) + 2.0 * f * (p1 - ctrl)
	return d.normalized() if d.length_squared() > 0.001 else Vector2.RIGHT


static func draw_map(canvas: CanvasItem, game: Node2D, view_size: Vector2) -> void:
	var t := float(game.menu_time)
	var chapters: Array = game.CHAPTERS
	var sx := view_size.x / MAP_W
	var sy := view_size.y / MAP_H
	var sc := Vector2(sx, sy)
	var bob_y := sin(t * 1.4) * 5.0 * sy
	var island_off := Vector2(0.0, bob_y)

	# 1. Animated vibrant sky gradient backdrop + subtle sunbeams + floating sky motes
	_draw_sky_backdrop(canvas, view_size, t)

	# 2. Parallax clouds drifting BEHIND the floating island (including below its cliffs!)
	for ci in range(7):
		var ctex := SpriteBank.get_cloud_tex(ci)
		if ctex != null:
			var speed := 10.0 + float(ci % 4) * 4.5
			var cw := (185.0 + float(ci % 3) * 55.0) * sx
			var ch := cw * 0.45
			var cx := fmod(t * speed + float(ci) * 235.0, view_size.x + cw + 140.0) - cw - 70.0
			var cy := (78.0 + float(ci) * 76.0 + sin(t * 0.5 + float(ci)) * 8.0) * sy
			if cy > view_size.y - 120.0 * sy:
				cy = 480.0 * sy + float(ci % 3) * 48.0 * sy
			SpriteBank.draw_tex(canvas, ctex, Rect2(cx, cy, cw, ch), ci % 2 == 1, Color(1.0, 1.0, 1.0, 0.72 if ci < 4 else 0.52))

	# 3. AI-generated 7-biome Floating Island (gently levitating!)
	var island_tex := SpriteBank.get_world_map_tex()
	if island_tex != null:
		# Soft atmospheric shadow halo beneath the floating rocklets
		SpriteBank.draw_tex(canvas, island_tex, Rect2(Vector2(0.0, bob_y), view_size), false, Color.WHITE)
	else:
		# Fallback if image missing
		canvas.draw_rect(Rect2(Vector2(60, 180) * sc + island_off, Vector2(1160, 360) * sc), Color("#467a3e"))

	# 4. Winding RPG Trail connecting Ch 1..7 (rides smoothly with the floating island!)
	_draw_trail(canvas, chapters, int(game.completed_chapter), sc, island_off, t)

	# 5. Rich varied animated creatures, treasures, torches, village & FX across all 7 biomes
	_draw_chapter_landmarks(canvas, chapters, int(game.completed_chapter), sc, island_off, t)

	# 6. Ornate Chapter Node Medallions (1..7)
	var sel_idx := clampi(int(game.chapter_select_index), 0, maxi(0, chapters.size() - 1))
	for i in range(chapters.size()):
		var ch: Dictionary = chapters[i]
		var cid := int(ch["id"])
		var pos: Vector2 = Vector2(ch["map_pos"]) * sc + island_off
		var done := cid <= int(game.completed_chapter)
		var unlocked := cid <= int(game.completed_chapter) + 1
		var playable := bool(ch.get("playable", false))
		var sel := i == sel_idx
		_draw_chapter_node(canvas, ch, pos, done, unlocked, playable, sel, t)

	# 7. MUCH BIGGER Hero Party walking along the curved path!
	_draw_map_party(canvas, game, chapters, sc, island_off, t)

	# 8. Soft translucent foreground clouds along the outer sky margins
	for fi in range(3):
		var fctex := SpriteBank.get_cloud_tex(fi + 3)
		if fctex != null:
			var fspeed := 22.0 + float(fi) * 7.0
			var fw := (210.0 + float(fi) * 35.0) * sx
			var fh := fw * 0.44
			var fx := fmod(t * fspeed + float(fi) * 490.0, view_size.x + fw + 200.0) - fw - 100.0
			var fy := (520.0 + float(fi % 2) * 38.0) * sy if fi != 1 else (92.0 * sy)
			SpriteBank.draw_tex(canvas, fctex, Rect2(fx, fy, fw, fh), fi == 1, Color(1.0, 1.0, 1.0, 0.28))

	# 9. Antique ornate border frame
	DrawUtils.draw_panel_outline(canvas, Rect2(8, 8, view_size.x - 16, view_size.y - 16), Color("#e6c972", 0.72), 14, 2)
	DrawUtils.draw_ornate_corner(canvas, Vector2(20, 20), Vector2(1, 1), 14.0, Color("#fff0a8"))
	DrawUtils.draw_ornate_corner(canvas, Vector2(view_size.x - 20, 20), Vector2(-1, 1), 14.0, Color("#fff0a8"))
	DrawUtils.draw_ornate_corner(canvas, Vector2(20, view_size.y - 20), Vector2(1, -1), 14.0, Color("#fff0a8"))
	DrawUtils.draw_ornate_corner(canvas, Vector2(view_size.x - 20, view_size.y - 20), Vector2(-1, -1), 14.0, Color("#fff0a8"))

	# 10. Compact Top Title Banner (leaves maximum room for the floating island!)
	var bw := minf(720.0, view_size.x - 120.0)
	var tr := Rect2((view_size.x - bw) * 0.5, 10.0, bw, 58.0)
	DrawUtils.draw_panel(canvas, tr, Color(0.06, 0.10, 0.16, 0.88), Color("#e6c566"), 14, 2, 8)
	DrawUtils.draw_shadow_text(canvas, Vector2(tr.position.x, tr.position.y + 26.0), "CARTE DE VALOMBRE", HORIZONTAL_ALIGNMENT_CENTER, bw, 24, Color("#ffe885"))
	DrawUtils.draw_shadow_text(canvas, Vector2(tr.position.x, tr.position.y + 47.0), "Partie : %s  •  Chapitres termines : %d / %d  •  Reliquaires : %d" % [str(game.active_save_name), int(game.completed_chapter), chapters.size(), int(game.reliquaries_collected)], HORIZONTAL_ALIGNMENT_CENTER, bw, 12, Color("#d8ecf4"))

	# 11. Compact Bottom Chapter Info Dock
	if not chapters.is_empty():
		var sel_ch: Dictionary = chapters[sel_idx]
		var cid := int(sel_ch["id"])
		var done := cid <= int(game.completed_chapter)
		var unlocked := cid <= int(game.completed_chapter) + 1
		var playable := bool(sel_ch.get("playable", false))
		var accent: Color = sel_ch["color"] if unlocked else Color("#8a95a2")

		var dw := minf(980.0, view_size.x - 64.0)
		var dh := 96.0
		var dr := Rect2((view_size.x - dw) * 0.5, view_size.y - dh - 36.0, dw, dh)
		DrawUtils.draw_panel(canvas, dr, Color(0.06, 0.09, 0.14, 0.92), accent, 16, 3, 10)

		var badge_txt := "✓ TERMINE" if done else ("DISPONIBLE" if (unlocked and playable) else ("BIENTOT" if unlocked else "VERROUILLE"))
		var badge_col := Color("#5ed672") if done else (accent if (unlocked and playable) else Color("#9aa4b0"))
		DrawUtils.draw_pill(canvas, Rect2(dr.position.x + 22.0, dr.position.y + 16.0, 128.0, 24.0), badge_txt, badge_col.darkened(0.62), badge_col, Color.WHITE, 11, 8)
		DrawUtils.draw_shadow_text(canvas, Vector2(dr.position.x + 22.0, dr.position.y + 68.0), "CHAP. %d / %d" % [cid, chapters.size()], HORIZONTAL_ALIGNMENT_LEFT, 136.0, 15, accent.lightened(0.25))

		DrawUtils.draw_shadow_text(canvas, Vector2(dr.position.x + 168.0, dr.position.y + 34.0), "%d. %s" % [cid, str(sel_ch["name"])], HORIZONTAL_ALIGNMENT_LEFT, dw - 404.0, 21, Color("#fff8e6") if unlocked else Color("#a4aeb8"))
		DrawUtils.draw_shadow_text(canvas, Vector2(dr.position.x + 168.0, dr.position.y + 56.0), str(sel_ch["subtitle"]), HORIZONTAL_ALIGNMENT_LEFT, dw - 404.0, 13, Color("#d4e4dc") if unlocked else Color("#848f9a"))
		DrawUtils.draw_shadow_text(canvas, Vector2(dr.position.x + 168.0, dr.position.y + 78.0), "Boss : %s" % str(sel_ch["boss"]), HORIZONTAL_ALIGNMENT_LEFT, dw - 404.0, 12, Color("#ffd79a") if unlocked else Color("#7d8792"))

		var act_lbl := "REJOUER !" if done else ("JOUER !" if (unlocked and playable) else ("BIENTOT" if unlocked else "BLOQUE"))
		var act_r := Rect2(dr.end.x - 208.0, dr.get_center().y - 21.0, 184.0, 42.0)
		DrawUtils.draw_pill(canvas, act_r, act_lbl, accent.darkened(0.45) if (unlocked and playable) else Color(0.14, 0.16, 0.20, 0.92), accent, Color.WHITE, 16, 12)

	# Toast notification
	if float(game.notification_time) > 0.0:
		DrawUtils.draw_pill(canvas, Rect2(view_size.x * 0.5 - 240.0, 76.0, 480.0, 32.0), str(game.notification_text), Color(0.12, 0.10, 0.05, 0.94), Color("#ffe06b"), Color("#fff3b3"), 13, 8)

	# Button hints along very bottom
	var hints := [
		{"btn": "↔", "col": Color("#556677"), "label": "Deplacer l'equipe"},
		{"btn": "X", "col": Color("#3b82d6"), "label": "Lancer / Rejouer"},
		{"btn": "O", "col": Color("#d64b57"), "label": "Retour"},
	]
	var total_hw := 0.0
	for h in hints:
		total_hw += 34.0 + float(str(h["label"]).length()) * 7.5 + 24.0
	var hx := view_size.x * 0.5 - total_hw * 0.5
	var hy := view_size.y - 18.0
	for h in hints:
		var lbl := str(h["label"])
		var col: Color = h["col"]
		var badge_w := 24.0
		DrawUtils.draw_panel(canvas, Rect2(hx, hy - 10.0, badge_w, 20.0), col.darkened(0.32), col.lightened(0.25), 6, 1, 0)
		DrawUtils.draw_shadow_text(canvas, Vector2(hx, hy + 4.0), str(h["btn"]), HORIZONTAL_ALIGNMENT_CENTER, badge_w, 11, Color.WHITE)
		DrawUtils.draw_shadow_text(canvas, Vector2(hx + badge_w + 6.0, hy + 4.0), lbl, HORIZONTAL_ALIGNMENT_LEFT, 160.0, 12, Color("#f2f6f0"))
		hx += badge_w + 10.0 + float(lbl.length()) * 7.5 + 24.0


static func _draw_sky_backdrop(canvas: CanvasItem, view_size: Vector2, t: float) -> void:
	# Multi-band rich sky gradient (deep azure top -> bright cerulean -> warm sunlit horizon)
	var bands := 14
	var top_col := Color("#1f64b8")
	var mid_col := Color("#5bb4f2")
	var low_col := Color("#b8e7ff")
	var bh := view_size.y / float(bands) + 1.0
	for bi in range(bands):
		var f := float(bi) / float(bands - 1)
		var c := top_col.lerp(mid_col, f * 1.45) if f < 0.6 else mid_col.lerp(low_col, (f - 0.6) / 0.4)
		canvas.draw_rect(Rect2(0.0, float(bi) * (view_size.y / float(bands)), view_size.x, bh), c)

	# Soft radiant sunlit glow & slow sunbeams behind the floating island
	var sun_c := Vector2(view_size.x * 0.50, view_size.y * 0.36)
	canvas.draw_circle(sun_c, 340.0, Color(1.0, 0.96, 0.78, 0.14))
	canvas.draw_circle(sun_c, 220.0, Color(1.0, 0.98, 0.86, 0.18))
	for ri in range(8):
		var a := t * 0.06 + TAU * float(ri) / 8.0
		var r_len := maxf(view_size.x, view_size.y) * 0.72
		var p1 := sun_c + Vector2(cos(a - 0.06), sin(a - 0.06)) * r_len
		var p2 := sun_c + Vector2(cos(a + 0.06), sin(a + 0.06)) * r_len
		canvas.draw_colored_polygon(PackedVector2Array([sun_c, p1, p2]), Color(1.0, 0.97, 0.82, 0.06))

	# Gentle floating sky sparkles
	for mi in range(18):
		var mx := fmod(float(mi) * 97.0 + sin(t * 0.45 + float(mi)) * 26.0, view_size.x)
		var my := fmod(float(mi) * 53.0 - t * (8.0 + float(mi % 3) * 4.0) + view_size.y * 4.0, view_size.y)
		var alpha := 0.25 + sin(t * 2.2 + float(mi) * 1.3) * 0.20
		canvas.draw_circle(Vector2(mx, my), 2.0 + float(mi % 2), Color(1.0, 0.98, 0.85, alpha))


static func _draw_trail(canvas: CanvasItem, chapters: Array, completed_chapter: int, sc: Vector2, off: Vector2, t: float) -> void:
	for i in range(chapters.size() - 1):
		var p0: Vector2 = Vector2(chapters[i]["map_pos"]) * sc + off
		var p1: Vector2 = Vector2(chapters[i + 1]["map_pos"]) * sc + off
		var ctrl: Vector2 = _seg_ctrl(Vector2(chapters[i]["map_pos"]), Vector2(chapters[i + 1]["map_pos"]), i) * sc + off
		var unlocked := (i + 2) <= completed_chapter + 1
		var steps := 14
		var prev := p0
		for s in range(1, steps + 1):
			var f := float(s) / float(steps)
			var u := 1.0 - f
			var pt := u * u * p0 + 2.0 * u * f * ctrl + f * f * p1
			if unlocked:
				canvas.draw_line(prev, pt, Color(0.14, 0.10, 0.04, 0.62), 11.0)
				canvas.draw_line(prev, pt, Color("#ffe06b", 0.95), 5.0)
				if s % 2 == 0:
					canvas.draw_circle(pt, 5.2, Color("#fff5c2", 0.96))
					canvas.draw_circle(pt, 2.8, Color("#f2c24b"))
			else:
				if s % 2 == 1:
					canvas.draw_line(prev, pt, Color(0.10, 0.08, 0.06, 0.56), 7.0)
					canvas.draw_line(prev, pt, Color(0.96, 0.90, 0.72, 0.84), 3.4)
			prev = pt
		if unlocked:
			var sp_f := fmod(t * 0.55 + float(i) * 0.3, 1.0)
			var su := 1.0 - sp_f
			var sp_pt := su * su * p0 + 2.0 * su * sp_f * ctrl + sp_f * sp_f * p1
			canvas.draw_circle(sp_pt, 5.5, Color(1.0, 0.97, 0.78, 0.90))


static func _draw_chapter_landmarks(canvas: CanvasItem, chapters: Array, completed_chapter: int, sc: Vector2, off: Vector2, t: float) -> void:
	var fire_fx := SpriteBank.get_fx_sheet("fire")
	var plant_fx := SpriteBank.get_ninja_fx_sheet("plant")
	var butterfly := SpriteBank.get_ninja_monster_sheet("Butterfly", 28.0)
	var butterfly_b := SpriteBank.get_ninja_monster_sheet("ButterflyBlue", 28.0)
	var slime := SpriteBank.get_ninja_slime_sheet()
	var bat := SpriteBank.get_ninja_monster_sheet("BlueBat", 34.0)
	var spider := SpriteBank.get_ninja_monster_sheet("SpiderRed", 32.0)
	var dragon := SpriteBank.get_ninja_monster_sheet("Dragon", 48.0)
	var flam := SpriteBank.get_ninja_monster_sheet("Flam", 36.0)
	var sheep_idle := SpriteBank.get_sheep_sheet("idle")
	var sheep_grass := SpriteBank.get_sheep_sheet("grass")
	var cat_sh := SpriteBank.get_ninja_animal_sheet("cat")
	var dog_sh := SpriteBank.get_ninja_animal_sheet("dog")
	var chest_frames := SpriteBank.get_0x72_chest_frames()
	var skelet_frames := SpriteBank.get_0x72_frames("skelet", "idle")
	var goblin_frames := SpriteBank.get_0x72_frames("goblin", "idle")
	var npc_villager := SpriteBank.get_npc_sheet(0, "idle")
	var hero_warrior := SpriteBank.get_hero_sheet(6, "idle")
	var hero_archer := SpriteBank.get_hero_sheet(0, "idle")

	for ch in chapters:
		var cid := int(ch["id"])
		var pos: Vector2 = Vector2(ch["map_pos"]) * sc + off
		var unlocked := cid <= completed_chapter + 1
		var dim := Color.WHITE if unlocked else Color(0.84, 0.87, 0.92, 0.96)

		match str(ch["biome"]):
			"forest":
				# Cozy cottage tucked in clearing + bouncing slime + fluttering butterfly + waterfall sparkles
				var h1 := SpriteBank.get_building_tex("house1", "plains")
				if h1 != null:
					SpriteBank.draw_tex(canvas, h1, Rect2(pos.x - 102, pos.y - 36, 56, 52), false, dim)
				if not slime.is_empty():
					var sl_i := int(t * 5.0) % int(slime["cols"])
					var sbob := absf(sin(t * 4.2)) * 5.0
					SpriteBank.draw_sheet_frame(canvas, slime["tex"], int(slime["fw"]), int(slime["fh"]), sl_i, pos + Vector2(62, 16 - sbob), Vector2(30, 30), false, dim)
				if not butterfly.is_empty():
					var bf_i := int(t * 9.0) % int(butterfly["cols"])
					var b_pos := pos + Vector2(-36 + cos(t * 1.9) * 28.0, -56 + sin(t * 3.1) * 14.0)
					SpriteBank.draw_sheet_frame(canvas, butterfly["tex"], int(butterfly["fw"]), int(butterfly["fh"]), bf_i, b_pos, Vector2(26, 26), sin(t * 1.9) > 0.0, Color.WHITE)
				for wi in range(3):
					var wph := fmod(t * 1.5 + float(wi) * 0.33, 1.0)
					canvas.draw_circle(pos + Vector2(126 + float(wi) * 8.0, 56 + wph * 48.0), 3.0, Color(0.92, 0.98, 1.0, (1.0 - wph) * 0.75))

			"castle":
				# Flickering torches flanking the painted castle stairs + animated Warrior & Archer sentries!
				if not fire_fx.is_empty():
					var fi := int(t * 10.0) % int(fire_fx["cols"])
					SpriteBank.draw_sheet_frame(canvas, fire_fx["tex"], int(fire_fx["fw"]), int(fire_fx["fh"]), fi, pos + Vector2(-58, -46), Vector2(26, 26), false, Color.WHITE)
					SpriteBank.draw_sheet_frame(canvas, fire_fx["tex"], int(fire_fx["fw"]), int(fire_fx["fh"]), (fi + 2) % int(fire_fx["cols"]), pos + Vector2(54, -44), Vector2(26, 26), true, Color.WHITE)
				if not hero_warrior.is_empty():
					var wi := int(t * 6.0) % int(hero_warrior["cols"])
					SpriteBank.draw_sheet_frame(canvas, hero_warrior["tex"], int(hero_warrior["fw"]), int(hero_warrior["fh"]), wi, pos + Vector2(-46, -12), Vector2(52, 52), false, dim)
				if not hero_archer.is_empty():
					var ai := int(t * 6.0 + 1.0) % int(hero_archer["cols"])
					SpriteBank.draw_sheet_frame(canvas, hero_archer["tex"], int(hero_archer["fw"]), int(hero_archer["fh"]), ai, pos + Vector2(62, -16), Vector2(48, 48), true, dim)

			"dungeon":
				# Circling BlueBat + Skeleton guard + violet braziers + treasure chest
				if not bat.is_empty():
					var bi := int(t * 10.0) % int(bat["cols"])
					var bpos := pos + Vector2(-18 + cos(t * 2.1) * 42.0, -96 + sin(t * 3.4) * 14.0)
					SpriteBank.draw_sheet_frame(canvas, bat["tex"], int(bat["fw"]), int(bat["fh"]), bi, bpos, Vector2(34, 34), sin(t * 2.1) > 0.0, Color.WHITE)
				if not skelet_frames.is_empty():
					var si := int(t * 6.0) % skelet_frames.size()
					SpriteBank.draw_tex(canvas, skelet_frames[si], Rect2(pos.x + 28, pos.y - 54, 32, 32), true, dim)
				if not fire_fx.is_empty():
					var dfi := int(t * 9.0) % int(fire_fx["cols"])
					SpriteBank.draw_sheet_frame(canvas, fire_fx["tex"], int(fire_fx["fw"]), int(fire_fx["fh"]), dfi, pos + Vector2(-48, -56), Vector2(26, 26), false, Color(0.82, 0.52, 1.0))
					SpriteBank.draw_sheet_frame(canvas, fire_fx["tex"], int(fire_fx["fw"]), int(fire_fx["fh"]), (dfi + 3) % int(fire_fx["cols"]), pos + Vector2(18, -58), Vector2(26, 26), true, Color(0.82, 0.52, 1.0))
				if not chest_frames.is_empty():
					var ci := int(t * 2.2) % chest_frames.size()
					SpriteBank.draw_tex(canvas, chest_frames[ci], Rect2(pos.x - 68, pos.y - 16, 30, 30), false, dim)

			"jungle":
				# Blue butterfly over turquoise lagoon + red spider + swaying plant FX + waterfall mist
				if not butterfly_b.is_empty():
					var bbi := int(t * 9.0) % int(butterfly_b["cols"])
					var bb_p := pos + Vector2(18 + cos(t * 2.0 + 1.2) * 32.0, -34 + sin(t * 2.8) * 14.0)
					SpriteBank.draw_sheet_frame(canvas, butterfly_b["tex"], int(butterfly_b["fw"]), int(butterfly_b["fh"]), bbi, bb_p, Vector2(26, 26), sin(t * 2.0 + 1.2) > 0.0, Color.WHITE)
				if not spider.is_empty():
					var spi := int(t * 6.0) % int(spider["cols"])
					SpriteBank.draw_sheet_frame(canvas, spider["tex"], int(spider["fw"]), int(spider["fh"]), spi, pos + Vector2(-78, 8), Vector2(30, 30), false, dim)
				if not plant_fx.is_empty():
					var pli := int(t * 5.0) % int(plant_fx["cols"])
					SpriteBank.draw_sheet_frame(canvas, plant_fx["tex"], int(plant_fx["fw"]), int(plant_fx["fh"]), pli, pos + Vector2(78, -6), Vector2(44, 40), false, Color(0.65, 1.0, 0.68, 0.90))
				for wi in range(3):
					var wph := fmod(t * 1.4 + float(wi) * 0.33, 1.0)
					canvas.draw_circle(pos + Vector2(22 + sin(t * 3.0 + float(wi)) * 12.0, -28 - wph * 18.0), 3.5, Color(0.88, 0.98, 1.0, (1.0 - wph) * 0.72))

			"desert":
				# Yellow oasis house + gold vein + glinting chest + wandering goblin scout
				var dh := SpriteBank.get_building_tex("house3", "desert")
				if dh != null:
					SpriteBank.draw_tex(canvas, dh, Rect2(pos.x + 68, pos.y - 54, 52, 48), false, dim)
				var gs := SpriteBank.get_gold_stone_tex(0)
				if gs != null:
					SpriteBank.draw_tex(canvas, gs, Rect2(pos.x - 94, pos.y - 30, 38, 30), false, dim)
				if not chest_frames.is_empty():
					var ci := int(t * 2.0 + 1.0) % chest_frames.size()
					SpriteBank.draw_tex(canvas, chest_frames[ci], Rect2(pos.x + 42, pos.y + 4, 28, 28), false, dim)
				if not goblin_frames.is_empty():
					var gi := int(t * 6.0) % goblin_frames.size()
					SpriteBank.draw_tex(canvas, goblin_frames[gi], Rect2(pos.x - 66, pos.y + 2, 30, 30), false, dim)

			"lava":
				# Hovering animated Dragon near volcano peak + dancing Flam spirit + roaring lava flames + embers!
				if not dragon.is_empty():
					var di := int(t * 7.0) % int(dragon["cols"])
					var dpos := pos + Vector2(48 + sin(t * 1.5) * 18.0, -108 + cos(t * 2.2) * 10.0)
					SpriteBank.draw_sheet_frame(canvas, dragon["tex"], int(dragon["fw"]), int(dragon["fh"]), di, dpos, Vector2(54, 54), cos(t * 1.5) < 0.0, Color.WHITE)
				if not flam.is_empty():
					var fli := int(t * 8.0) % int(flam["cols"])
					SpriteBank.draw_sheet_frame(canvas, flam["tex"], int(flam["fw"]), int(flam["fh"]), fli, pos + Vector2(-72, 4 + sin(t * 5.0) * 4.0), Vector2(36, 36), false, Color(1.0, 0.92, 0.72))
				if not fire_fx.is_empty():
					var lfi := int(t * 11.0) % int(fire_fx["cols"])
					SpriteBank.draw_sheet_frame(canvas, fire_fx["tex"], int(fire_fx["fw"]), int(fire_fx["fh"]), lfi, pos + Vector2(22, -78), Vector2(34, 34), false, Color(1.0, 0.88, 0.52))
					SpriteBank.draw_sheet_frame(canvas, fire_fx["tex"], int(fire_fx["fw"]), int(fire_fx["fh"]), (lfi + 3) % int(fire_fx["cols"]), pos + Vector2(-36, -24), Vector2(28, 28), true, Color(1.0, 0.82, 0.45))
				for ei in range(6):
					var eph := fmod(t * 0.9 + float(ei) * 0.17, 1.0)
					var ex := pos.x + 12.0 + sin(t * 2.8 + float(ei) * 1.7) * 52.0
					var ey := pos.y - 26.0 - eph * 115.0
					canvas.draw_circle(Vector2(ex, ey), 2.8 * (1.0 - eph * 0.4), Color(1.0, 0.62, 0.18, (1.0 - eph) * 0.92))

			"plains":
				# Sunny rebuilt village on the meadow! Houses, monastery, sheep, dog, cat, villager!
				var pm := SpriteBank.get_building_tex("monastery", "desert")
				var p1 := SpriteBank.get_building_tex("house1", "plains")
				var p2 := SpriteBank.get_building_tex("house2", "plains")
				if pm != null:
					SpriteBank.draw_tex(canvas, pm, Rect2(pos.x - 16, pos.y - 78, 72, 62), false, dim)
				if p1 != null:
					SpriteBank.draw_tex(canvas, p1, Rect2(pos.x - 74, pos.y - 54, 48, 44), false, dim)
				if p2 != null:
					SpriteBank.draw_tex(canvas, p2, Rect2(pos.x + 48, pos.y - 46, 48, 44), false, dim)
				if not sheep_idle.is_empty():
					var shi := int(t * 4.0) % int(sheep_idle["cols"])
					SpriteBank.draw_sheet_frame(canvas, sheep_idle["tex"], int(sheep_idle["fw"]), int(sheep_idle["fh"]), shi, pos + Vector2(-58, 12), Vector2(36, 36), false, dim)
				if not sheep_grass.is_empty():
					var sgi := int(t * 4.0 + 1.0) % int(sheep_grass["cols"])
					SpriteBank.draw_sheet_frame(canvas, sheep_grass["tex"], int(sheep_grass["fw"]), int(sheep_grass["fh"]), sgi, pos + Vector2(68, 18), Vector2(36, 36), true, dim)
				if not cat_sh.is_empty():
					var ci := int(t * 3.0) % int(cat_sh["cols"])
					SpriteBank.draw_sheet_frame(canvas, cat_sh["tex"], int(cat_sh["fw"]), int(cat_sh["fh"]), ci, pos + Vector2(38, -2), Vector2(22, 22), false, Color.WHITE)
				if not dog_sh.is_empty():
					var di := int(t * 4.0) % int(dog_sh["cols"])
					SpriteBank.draw_sheet_frame(canvas, dog_sh["tex"], int(dog_sh["fw"]), int(dog_sh["fh"]), di, pos + Vector2(-38, -4), Vector2(24, 24), true, Color.WHITE)
				if not npc_villager.is_empty():
					var vi := int(t * 5.0) % int(npc_villager["cols"])
					SpriteBank.draw_sheet_frame(canvas, npc_villager["tex"], int(npc_villager["fw"]), int(npc_villager["fh"]), vi, pos + Vector2(18, -14), Vector2(44, 44), true, dim)


static func _draw_chapter_node(canvas: CanvasItem, ch: Dictionary, pos: Vector2, done: bool, unlocked: bool, playable: bool, sel: bool, t: float) -> void:
	var cid := int(ch["id"])
	var accent: Color = ch["color"] if unlocked else Color("#6e7782")
	var r := 22.0 if sel else 18.0
	if sel:
		var pulse := 1.0 + sin(t * 5.5) * 0.14
		canvas.draw_circle(pos, (r + 12.0) * pulse, Color(accent.r, accent.g, accent.b, 0.30))
		canvas.draw_arc(pos, (r + 8.0) * pulse, 0.0, TAU, 28, Color("#ffe885", 0.94), 2.8)
	elif unlocked and playable:
		canvas.draw_arc(pos, r + 5.0 + sin(t * 3.5 + float(cid)) * 2.0, 0.0, TAU, 24, Color(accent.r, accent.g, accent.b, 0.72), 2.2)

	canvas.draw_circle(pos + Vector2(0, 4), r + 2.0, Color(0, 0, 0, 0.48))
	var fill := Color("#234f2c") if done else (accent.darkened(0.45) if unlocked else Color("#282d35"))
	canvas.draw_circle(pos, r, fill)
	canvas.draw_arc(pos, r, 0.0, TAU, 28, Color("#ffe06b") if (done or sel) else accent, 3.2 if sel else 2.2)

	if done:
		DrawUtils.draw_shadow_text(canvas, pos + Vector2(-14, 7), "✓", HORIZONTAL_ALIGNMENT_CENTER, 28, 18, Color("#8effa2"))
		DrawUtils.draw_icon(canvas, "star", pos + Vector2(r - 2.0, -r + 2.0), 13.0, Color("#ffe06b"))
	elif not unlocked:
		DrawUtils.draw_icon(canvas, "shield", pos, 14.0, Color("#8d96a0"))
		DrawUtils.draw_shadow_text(canvas, pos + Vector2(-12, 5), str(cid), HORIZONTAL_ALIGNMENT_CENTER, 24, 12, Color("#d0d8e0"))
	else:
		DrawUtils.draw_shadow_text(canvas, pos + Vector2(-14, 6), str(cid), HORIZONTAL_ALIGNMENT_CENTER, 28, 17, Color("#fff8e6"))

	var label := "%d. %s" % [cid, str(ch.get("short", ch["name"]))]
	var pw := maxf(84.0, float(label.length()) * 6.9 + 16.0)
	DrawUtils.draw_pill(canvas, Rect2(pos.x - pw * 0.5, pos.y + r + 5.0, pw, 20.0), label, Color(0.06, 0.09, 0.14, 0.92), accent if (sel or unlocked) else Color("#5c6470"), Color("#fff8e6") if unlocked else Color("#9ea8b4"), 10, 7)

	if sel:
		var bob := sin(t * 6.0) * 5.0
		var ap := pos + Vector2(0, -r - 26.0 + bob)
		canvas.draw_colored_polygon(PackedVector2Array([ap + Vector2(-10, -10), ap + Vector2(10, -10), ap + Vector2(0, 4)]), Color("#ffe06b"))


static func _draw_map_party(canvas: CanvasItem, game: Node2D, chapters: Array, sc: Vector2, off: Vector2, t: float) -> void:
	var party_pos: Vector2 = sample_path_pos(chapters, float(game.map_party_t)) * sc + off
	var facing: Vector2 = game.map_party_facing
	var moving: bool = bool(game.map_party_moving)
	var count := mini(game.players.size(), 4)
	if count <= 0:
		canvas.draw_circle(party_pos + Vector2(0, -28), 18.0, Color("#4ea8ff"))
		canvas.draw_arc(party_pos + Vector2(0, -28), 18.0, 0.0, TAU, 20, Color.WHITE, 3.0)
		return

	# Running dust puff trail behind the heroes while traveling between chapters
	if moving:
		var dust_fx := SpriteBank.get_fx_sheet("dust")
		if not dust_fx.is_empty():
			var di := int(t * 10.0) % int(dust_fx["cols"])
			var back := -facing.normalized() * 34.0
			SpriteBank.draw_sheet_frame(canvas, dust_fx["tex"], int(dust_fx["fw"]), int(dust_fx["fh"]), di, party_pos + back + Vector2(0, 4), Vector2(46, 46), facing.x < 0.0, Color(1, 1, 1, 0.72))

	var offsets := [Vector2(-28, -42), Vector2(28, -40), Vector2(-34, -14), Vector2(26, -12)]
	if count == 1:
		offsets = [Vector2(0, -34)]
	elif count == 2:
		offsets = [Vector2(-24, -34), Vector2(24, -30)]
	elif count == 3:
		offsets = [Vector2(-30, -38), Vector2(30, -36), Vector2(0, -14)]

	# Sort heroes by Y so front hero overlaps cleanly in front of back heroes
	var order: Array[int] = []
	for i in range(count):
		order.append(i)
	order.sort_custom(func(a: int, b: int) -> bool: return offsets[a].y < offsets[b].y)

	var scale_avg := (sc.x + sc.y) * 0.5
	for i in order:
		var p: Dictionary = game.players[i]
		var cid := int(p["class_id"])
		var cdata: Dictionary = game.CLASSES[cid]
		var hp: Vector2 = party_pos + offsets[i] * scale_avg
		var pcol: Color = PLAYER_COLORS[i]

		# Vivid colored player ground ring & shadow
		canvas.draw_circle(hp + Vector2(0, 12), 24.0, Color(0, 0, 0, 0.30))
		canvas.draw_arc(hp + Vector2(0, 10), 22.0, 0.0, TAU, 24, Color(pcol.r, pcol.g, pcol.b, 0.92), 3.0)
		EntityRenderer.draw_hero_sprite(
			canvas, hp, cid, cdata["color"], facing,
			t * 10.0 + float(i) * 1.1, 0.0, 0.0, t + float(i) * 0.25,
			0.98, false, false, false, moving, false, Color.WHITE
		)
		if count > 1:
			DrawUtils.draw_pill(canvas, Rect2(hp.x - 15.0, hp.y - 68.0, 30.0, 16.0), "J%d" % (i + 1), pcol.darkened(0.45), pcol, Color.WHITE, 9, 6)
