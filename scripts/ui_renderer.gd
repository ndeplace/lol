extends RefCounted

const DrawUtils = preload("res://scripts/draw_utils.gd")
const EntityRenderer = preload("res://scripts/entity_renderer.gd")
const WorldGen = preload("res://scripts/world_gen.gd")
const SpriteBank = preload("res://scripts/sprite_bank.gd")
const ChapterMapRenderer = preload("res://scripts/chapter_map_renderer.gd")

# Polished medieval fantasy Lobby + 4-Corner Player HUD (each player in their own color).

const PLAYER_COLORS := [
	Color("#4ea8ff"), # J1 - Blue (Top-Left)
	Color("#ff6b6b"), # J2 - Red (Top-Right)
	Color("#6be07d"), # J3 - Green (Bottom-Left)
	Color("#f5c84c"), # J4 - Gold (Bottom-Right)
]


static func draw_menu(canvas: CanvasItem, game: Node2D, view_size: Vector2) -> void:
	draw_menu_screen(canvas, game, view_size)


static func draw_menu_screen(canvas: CanvasItem, game: Node2D, view_size: Vector2) -> void:
	var t := float(game.menu_time)
	_draw_menu_backdrop(canvas, t, view_size)
	match str(game.state):
		"title":
			_draw_title_screen(canvas, game, view_size, t)
		"load_game":
			_draw_load_screen(canvas, game, view_size, t)
		"new_name":
			_draw_name_screen(canvas, game, view_size, t)
		"player_count":
			_draw_player_count_screen(canvas, game, view_size, t)
		"ready_confirm":
			_draw_hero_select_screen(canvas, game, view_size, t)
			_draw_ready_overlay(canvas, game, view_size, t)
		_:
			_draw_hero_select_screen(canvas, game, view_size, t)


static func _draw_menu_backdrop(canvas: CanvasItem, t: float, view_size: Vector2) -> void:
	# Rich twilight gradient sky
	var bands := 14
	var top_c := Color("#0d151d")
	var mid_c := Color("#16282a")
	var bot_c := Color("#1b2b22")
	for i in range(bands):
		var ratio := float(i) / float(bands)
		var c := top_c.lerp(mid_c, ratio * 2.0) if ratio < 0.5 else mid_c.lerp(bot_c, (ratio - 0.5) * 2.0)
		canvas.draw_rect(Rect2(0, view_size.y * ratio, view_size.x, view_size.y / float(bands) + 2.0), c)

	var moon_pos := Vector2(view_size.x * 0.5, 118.0)
	canvas.draw_circle(moon_pos, 260.0, Color(0.95, 0.84, 0.45, 0.045))
	canvas.draw_circle(moon_pos, 145.0, Color(0.95, 0.84, 0.45, 0.07))

	for i in range(28):
		var px := float(i) * (view_size.x / 26.0) - 20.0
		var ph := 70.0 + float((i * 37) % 55)
		var py := view_size.y - 25.0
		var sway := sin(t * 0.9 + float(i) * 0.6) * 2.5
		canvas.draw_colored_polygon(PackedVector2Array([Vector2(px - 28, py + 30), Vector2(px + sway, py - ph), Vector2(px + 28, py + 30)]), Color(0.06, 0.11, 0.09, 0.72))

	for i in range(24):
		var fx := fmod(float(i * 157 + 40) + sin(t * 0.5 + float(i)) * 40.0, view_size.x)
		var fy := fmod(float(i * 97 + 30) + cos(t * 0.4 + float(i) * 1.4) * 30.0, view_size.y)
		var alpha := (sin(t * 2.0 + float(i) * 1.7) * 0.5 + 0.5) * 0.6
		canvas.draw_circle(Vector2(fx, fy), 6.0, Color(0.98, 0.88, 0.48, alpha * 0.24))
		canvas.draw_circle(Vector2(fx, fy), 2.0, Color(1.0, 0.96, 0.72, alpha))


static func _draw_banner(canvas: CanvasItem, view_size: Vector2, y: float, w: float, h: float, title: String, subtitle: String) -> void:
	var r := Rect2((view_size.x - w) * 0.5, y, w, h)
	DrawUtils.draw_panel(canvas, r, Color(0.08, 0.1, 0.1, 0.88), Color("#d4b15d"), 12, 2, 10)
	DrawUtils.draw_ornate_corner(canvas, r.position + Vector2(8, 8), Vector2(1, 1), 16.0, Color("#f2d479"))
	DrawUtils.draw_ornate_corner(canvas, Vector2(r.end.x - 8, r.position.y + 8), Vector2(-1, 1), 16.0, Color("#f2d479"))
	DrawUtils.draw_ornate_corner(canvas, Vector2(r.position.x + 8, r.end.y - 8), Vector2(1, -1), 16.0, Color("#f2d479"))
	DrawUtils.draw_ornate_corner(canvas, r.end - Vector2(8, 8), Vector2(-1, -1), 16.0, Color("#f2d479"))
	var title_sz := 32 if h >= 76.0 else 24
	var title_y := r.position.y + (h * 0.52 if not subtitle.is_empty() else h * 0.64)
	DrawUtils.draw_shadow_text(canvas, Vector2(r.position.x, title_y), title, HORIZONTAL_ALIGNMENT_CENTER, w, title_sz, Color("#f7e3a1"))
	if not subtitle.is_empty():
		DrawUtils.draw_shadow_text(canvas, Vector2(r.position.x, r.end.y - 14.0), subtitle, HORIZONTAL_ALIGNMENT_CENTER, w, 13, Color("#c8d6cc"))


static func _draw_button_hints(canvas: CanvasItem, center_x: float, y: float, items: Array) -> void:
	var total_w := 0.0
	for it in items:
		total_w += 28.0 + float(str(it["label"]).length()) * 7.8 + 26.0
	var x := center_x - total_w * 0.5
	for it in items:
		var lbl := str(it["label"])
		DrawUtils.draw_gamepad_button(canvas, Vector2(x + 11.0, y), 10.5, str(it["btn"]), it["col"])
		DrawUtils.draw_shadow_text(canvas, Vector2(x + 26.0, y + 4.5), lbl, HORIZONTAL_ALIGNMENT_LEFT, 160.0, 13, Color("#e8efe6"))
		x += 28.0 + float(lbl.length()) * 7.8 + 26.0


static func _draw_title_screen(canvas: CanvasItem, game: Node2D, view_size: Vector2, t: float) -> void:
	_draw_banner(canvas, view_size, 54.0, minf(760.0, view_size.x - 100.0), 102.0, "CHRONIQUES DE VALOMBRE", "Aventure coop locale  •  1 a 4 Joueurs")

	# Animated hero showcase standing on softly glowing rings
	var showcase := [0, 6, 1, 3]
	var ground_y := 304.0
	var start_x := view_size.x * 0.5 - 210.0
	for i in range(showcase.size()):
		var cid: int = showcase[i]
		var cc: Color = game.CLASSES[cid]["color"]
		var pcol: Color = PLAYER_COLORS[i]
		var hx := start_x + float(i) * 140.0
		canvas.draw_circle(Vector2(hx, ground_y + 20.0), 42.0, Color(pcol.r, pcol.g, pcol.b, 0.14 + sin(t * 2.4 + float(i)) * 0.05))
		canvas.draw_arc(Vector2(hx, ground_y + 20.0), 34.0, 0.0, TAU, 24, Color(pcol.r, pcol.g, pcol.b, 0.58), 2.2)
		EntityRenderer.draw_hero_sprite(canvas, Vector2(hx, ground_y), cid, cc, Vector2.RIGHT if i < 2 else Vector2.LEFT, 0.0, 0.0, 0.0, t, 1.38, false, false, false, false)

	# Two big arcade buttons
	var btn_w := 430.0
	var btn_h := 78.0
	var bx := (view_size.x - btn_w) * 0.5
	var save_count: int = game.saved_games_cache.size()
	var options := [
		{"title": "NOUVELLE PARTIE", "sub": "Choisir un nom en 3 lettres et vos heros", "col": Color("#63d179")},
		{"title": "CHARGER PARTIE", "sub": "%d sauvegarde%s disponible%s" % [save_count, "s" if save_count > 1 else "", "s" if save_count > 1 else ""], "col": Color("#6ab3ff")},
	]
	for i in range(2):
		var by := 392.0 + float(i) * 98.0
		var br := Rect2(bx, by, btn_w, btn_h)
		var sel: bool = int(game.title_index) == i
		var accent: Color = options[i]["col"]
		var bg := Color(0.14, 0.2, 0.18, 0.96) if sel else Color(0.08, 0.11, 0.11, 0.85)
		DrawUtils.draw_panel(canvas, br, bg, accent if sel else Color(0.38, 0.42, 0.38, 0.65), 14, 3 if sel else 1, 10 if sel else 3)
		if sel:
			var pulse := 0.45 + sin(t * 5.0) * 0.25
			DrawUtils.draw_panel_outline(canvas, br.grow(3.0), Color(accent.r, accent.g, accent.b, pulse), 16, 2)
			DrawUtils.draw_shadow_text(canvas, Vector2(br.position.x + 18, br.position.y + 42), "▶", HORIZONTAL_ALIGNMENT_LEFT, 30, 22, accent)
		DrawUtils.draw_shadow_text(canvas, Vector2(br.position.x, br.position.y + 37), str(options[i]["title"]), HORIZONTAL_ALIGNMENT_CENTER, btn_w, 24, Color("#fff7dc") if sel else Color("#bcc9be"))
		DrawUtils.draw_shadow_text(canvas, Vector2(br.position.x, br.position.y + 60), str(options[i]["sub"]), HORIZONTAL_ALIGNMENT_CENTER, btn_w, 12, accent.lightened(0.2) if sel else Color("#839188"))
		if i == 1 and save_count > 0:
			DrawUtils.draw_pill(canvas, Rect2(br.end.x - 54, br.position.y + 12, 42, 22), str(save_count), Color(0.1, 0.24, 0.38, 0.95), Color("#6ab3ff"), Color.WHITE, 12, 10)

	# Connected gamepad status pill
	var pads_n := Input.get_connected_joypads().size()
	var pad_txt := "Manettes connectees : %d  (Clavier actif)" % pads_n
	DrawUtils.draw_pill(canvas, Rect2(view_size.x * 0.5 - 165, 610, 330, 26), pad_txt, Color(0.07, 0.09, 0.11, 0.85), Color("#5c6d63"), Color("#d2ded5"), 11, 12)

	_draw_button_hints(canvas, view_size.x * 0.5, 668.0, [
		{"btn": "↕", "col": Color("#556677"), "label": "Choisir"},
		{"btn": "X", "col": Color("#3b82d6"), "label": "Valider"},
	])


static func _draw_load_screen(canvas: CanvasItem, game: Node2D, view_size: Vector2, t: float) -> void:
	_draw_banner(canvas, view_size, 30.0, minf(680.0, view_size.x - 100.0), 72.0, "CHARGER UNE PARTIE", "Reprenez votre aventure sauvegardee")

	var saves: Array = game.saved_games_cache
	if saves.is_empty():
		var er := Rect2(view_size.x * 0.5 - 260, 260, 520, 160)
		DrawUtils.draw_panel(canvas, er, Color(0.08, 0.1, 0.11, 0.92), Color("#6e654d"), 14, 2, 6)
		DrawUtils.draw_icon(canvas, "disk", Vector2(er.get_center().x, er.position.y + 46), 34.0, Color("#8ea0ad"))
		DrawUtils.draw_shadow_text(canvas, Vector2(er.position.x, er.position.y + 96), "Aucune sauvegarde pour l'instant", HORIZONTAL_ALIGNMENT_CENTER, er.size.x, 20, Color("#f2e4bd"))
		DrawUtils.draw_shadow_text(canvas, Vector2(er.position.x, er.position.y + 126), "Terminez un chapitre pour sauvegarder automatiquement !", HORIZONTAL_ALIGNMENT_CENTER, er.size.x, 12, Color("#aebcb2"))
		_draw_button_hints(canvas, view_size.x * 0.5, 668.0, [
			{"btn": "O", "col": Color("#d64b57"), "label": "Retour"},
		])
		return

	var list_w := minf(840.0, view_size.x - 120.0)
	var lx := (view_size.x - list_w) * 0.5
	var max_visible := 5
	var scroll := clampi(int(game.load_index) - max_visible + 1, 0, maxi(0, saves.size() - max_visible))
	for vi in range(mini(max_visible, saves.size())):
		var idx := scroll + vi
		var sd: Dictionary = saves[idx]
		var sy := 132.0 + float(vi) * 96.0
		var sr := Rect2(lx, sy, list_w, 84.0)
		var sel: bool = idx == int(game.load_index)
		DrawUtils.draw_panel(canvas, sr, Color(0.14, 0.19, 0.18, 0.96) if sel else Color(0.08, 0.11, 0.11, 0.88), Color("#f2d479") if sel else Color(0.35, 0.4, 0.38, 0.65), 12, 3 if sel else 1, 8 if sel else 3)

		# 3-letter arcade emblem
		var emb := Rect2(sr.position.x + 16, sr.position.y + 16, 110, 52)
		DrawUtils.draw_panel(canvas, emb, Color(0.05, 0.07, 0.08, 0.92), Color("#d4b15d") if sel else Color("#5e5a49"), 10, 2, 0)
		DrawUtils.draw_shadow_text(canvas, Vector2(emb.position.x, emb.position.y + 35), str(sd.get("save_name", "AAA")), HORIZONTAL_ALIGNMENT_CENTER, emb.size.x, 26, Color("#ffe885"))

		# Chapter & play info
		var chap_done := int(sd.get("chapter_completed", 0))
		var rel := int(sd.get("reliquaries_collected", 0))
		var ptime := int(float(sd.get("play_time", 0.0)))
		DrawUtils.draw_shadow_text(canvas, Vector2(sr.position.x + 146, sr.position.y + 34), "Chapitre %d termine  •  Reliquaires : %d" % [chap_done, rel], HORIZONTAL_ALIGNMENT_LEFT, 360, 15, Color("#e8f2ea"))
		DrawUtils.draw_shadow_text(canvas, Vector2(sr.position.x + 146, sr.position.y + 58), "%d joueur%s  •  Temps : %02d:%02d" % [int(sd.get("player_count", 1)), "s" if int(sd.get("player_count", 1)) > 1 else "", ptime / 60, ptime % 60], HORIZONTAL_ALIGNMENT_LEFT, 360, 12, Color("#a9bfb0"))

		# Mini hero sprites in player colors + levels
		var sp_list: Array = sd.get("players", [])
		for pi in range(mini(sp_list.size(), 4)):
			var sp: Dictionary = sp_list[pi]
			var cid := clampi(int(sp.get("class_id", 0)), 0, game.CLASSES.size() - 1)
			var pcol: Color = PLAYER_COLORS[pi]
			var hc := Vector2(sr.end.x - 270.0 + float(pi) * 68.0, sr.position.y + 38.0)
			canvas.draw_circle(hc, 22.0, Color(0.05, 0.07, 0.08, 0.92))
			canvas.draw_arc(hc, 22.0, 0.0, TAU, 20, pcol, 2.0)
			EntityRenderer.draw_hero_sprite(canvas, hc + Vector2(0, 3), cid, game.CLASSES[cid]["color"], Vector2.RIGHT, 0.0, 0.0, 0.0, t, 0.72, false, false, true, false)
			DrawUtils.draw_pill(canvas, Rect2(hc.x - 16, hc.y + 15, 32, 16), "N%d" % int(sp.get("level", 1)), pcol.darkened(0.55), pcol, Color.WHITE, 9, 6)

	if bool(game.load_delete_confirm):
		canvas.draw_rect(Rect2(Vector2.ZERO, view_size), Color(0, 0, 0, 0.62))
		var cur_name := str(saves[int(game.load_index)]["save_name"])
		var mr := Rect2(view_size.x * 0.5 - 230, view_size.y * 0.5 - 88, 460, 176)
		DrawUtils.draw_panel(canvas, mr, Color(0.14, 0.08, 0.09, 0.97), Color("#ff6b6b"), 14, 3, 12)
		DrawUtils.draw_shadow_text(canvas, Vector2(mr.position.x, mr.position.y + 52), "Supprimer la partie %s ?" % cur_name, HORIZONTAL_ALIGNMENT_CENTER, mr.size.x, 22, Color("#ffd6d6"))
		DrawUtils.draw_shadow_text(canvas, Vector2(mr.position.x, mr.position.y + 84), "Cette action est definitive.", HORIZONTAL_ALIGNMENT_CENTER, mr.size.x, 13, Color("#d4b6b6"))
		_draw_button_hints(canvas, view_size.x * 0.5, mr.end.y - 36.0, [
			{"btn": "X", "col": Color("#d64b57"), "label": "Supprimer"},
			{"btn": "O", "col": Color("#556677"), "label": "Annuler"},
		])
	else:
		_draw_button_hints(canvas, view_size.x * 0.5, 668.0, [
			{"btn": "X", "col": Color("#3b82d6"), "label": "Charger"},
			{"btn": "△", "col": Color("#e0a83b"), "label": "Supprimer"},
			{"btn": "O", "col": Color("#d64b57"), "label": "Retour"},
		])


static func _draw_name_screen(canvas: CanvasItem, game: Node2D, view_size: Vector2, t: float) -> void:
	_draw_banner(canvas, view_size, 48.0, minf(660.0, view_size.x - 100.0), 82.0, "NOM DE LA PARTIE", "Choisis 3 lettres pour ta sauvegarde")

	var alpha_str: String = game.NAME_ALPHABET
	var n_len := alpha_str.length()
	var slot_w := 142.0
	var slot_h := 196.0
	var gap := 38.0
	var start_x := (view_size.x - (slot_w * 3.0 + gap * 2.0)) * 0.5
	var top_y := 228.0

	for i in range(3):
		var sr := Rect2(start_x + float(i) * (slot_w + gap), top_y, slot_w, slot_h)
		var active: bool = i == int(game.save_name_cursor)
		var idx := posmod(int(game.save_name_chars[i]), n_len)
		var prev_ch := alpha_str[posmod(idx - 1, n_len)]
		var cur_ch := alpha_str[idx]
		var next_ch := alpha_str[posmod(idx + 1, n_len)]

		DrawUtils.draw_panel(canvas, sr, Color(0.14, 0.19, 0.18, 0.96) if active else Color(0.08, 0.1, 0.11, 0.88), Color("#ffe06b") if active else Color(0.38, 0.42, 0.38, 0.65), 16, 3 if active else 1, 10 if active else 3)
		if active:
			var bounce := sin(t * 6.0) * 4.0
			DrawUtils.draw_shadow_text(canvas, Vector2(sr.position.x, sr.position.y - 16.0 - bounce), "▲", HORIZONTAL_ALIGNMENT_CENTER, slot_w, 24, Color("#ffe06b"))
			DrawUtils.draw_shadow_text(canvas, Vector2(sr.position.x, sr.end.y + 30.0 + bounce), "▼", HORIZONTAL_ALIGNMENT_CENTER, slot_w, 24, Color("#ffe06b"))

		DrawUtils.draw_shadow_text(canvas, Vector2(sr.position.x, sr.position.y + 44.0), prev_ch, HORIZONTAL_ALIGNMENT_CENTER, slot_w, 28, Color(0.65, 0.72, 0.68, 0.35))
		canvas.draw_rect(Rect2(sr.position.x + 14.0, sr.position.y + 62.0, slot_w - 28.0, 72.0), Color(0.05, 0.07, 0.08, 0.72))
		DrawUtils.draw_shadow_text(canvas, Vector2(sr.position.x, sr.position.y + 118.0), cur_ch, HORIZONTAL_ALIGNMENT_CENTER, slot_w, 60, Color("#fff2b2") if active else Color("#d2ddd4"))
		DrawUtils.draw_shadow_text(canvas, Vector2(sr.position.x, sr.position.y + 172.0), next_ch, HORIZONTAL_ALIGNMENT_CENTER, slot_w, 28, Color(0.65, 0.72, 0.68, 0.35))

	# Live preview badge + overwrite warning
	var preview_name := str(game.active_save_name)
	DrawUtils.draw_pill(canvas, Rect2(view_size.x * 0.5 - 110.0, 486.0, 220.0, 36.0), "PARTIE :  %s" % preview_name, Color(0.14, 0.12, 0.06, 0.92), Color("#d9b45b"), Color("#ffe885"), 16, 12)
	if game.save_manager.save_exists(preview_name):
		DrawUtils.draw_pill(canvas, Rect2(view_size.x * 0.5 - 190.0, 536.0, 380.0, 28.0), "⚠ Une sauvegarde '%s' existe deja (sera ecrasee)" % preview_name, Color(0.28, 0.16, 0.06, 0.92), Color("#ffad42"), Color("#ffe0a6"), 11, 10)

	_draw_button_hints(canvas, view_size.x * 0.5, 668.0, [
		{"btn": "↕", "col": Color("#556677"), "label": "Lettre"},
		{"btn": "↔", "col": Color("#556677"), "label": "Case"},
		{"btn": "X", "col": Color("#3b82d6"), "label": "Valider"},
		{"btn": "O", "col": Color("#d64b57"), "label": "Retour"},
	])


static func _draw_player_count_screen(canvas: CanvasItem, game: Node2D, view_size: Vector2, t: float) -> void:
	_draw_banner(canvas, view_size, 42.0, minf(700.0, view_size.x - 100.0), 80.0, "NOMBRE DE JOUEURS", "Partie : %s  •  Jouez de 1 a 4 en coop !" % str(game.active_save_name))

	var gap := 24.0
	var card_w := 240.0
	var card_h := 310.0
	var start_x := (view_size.x - (card_w * 4.0 + gap * 3.0)) * 0.5
	var top_y := 196.0
	var preview_classes := [6, 0, 1, 3] # Warrior, Archer, Mage, Priest

	for n in range(1, 5):
		var cr := Rect2(start_x + float(n - 1) * (card_w + gap), top_y, card_w, card_h)
		var sel: bool = int(game.selected_player_count) == n
		var accent: Color = PLAYER_COLORS[n - 1]
		DrawUtils.draw_panel(canvas, cr, Color(0.14, 0.19, 0.18, 0.96) if sel else Color(0.08, 0.11, 0.11, 0.85), accent if sel else Color(0.35, 0.4, 0.38, 0.65), 16, 4 if sel else 1, 10 if sel else 3)
		if sel:
			DrawUtils.draw_panel_outline(canvas, cr.grow(3.0), Color(accent.r, accent.g, accent.b, 0.45 + sin(t * 5.0) * 0.2), 18, 2)

		DrawUtils.draw_shadow_text(canvas, Vector2(cr.position.x, cr.position.y + 68.0), str(n), HORIZONTAL_ALIGNMENT_CENTER, card_w, 58, accent.lightened(0.2) if sel else Color("#d2ddd4"))
		DrawUtils.draw_shadow_text(canvas, Vector2(cr.position.x, cr.position.y + 98.0), "JOUEUR" if n == 1 else "JOUEURS", HORIZONTAL_ALIGNMENT_CENTER, card_w, 16, Color("#fff2cc") if sel else Color("#95a399"))

		# Draw n animated heroes inside the card!
		for pi in range(n):
			var col_i := pi % 2
			var row_i := pi / 2
			var hx := cr.get_center().x if n == 1 else (cr.get_center().x + (float(col_i) - 0.5) * 86.0)
			var hy := cr.position.y + 196.0 if n <= 2 else (cr.position.y + 168.0 + float(row_i) * 82.0)
			var pcol: Color = PLAYER_COLORS[pi]
			var cid: int = preview_classes[pi]
			canvas.draw_arc(Vector2(hx, hy + 14.0), 22.0, 0.0, TAU, 20, Color(pcol.r, pcol.g, pcol.b, 0.72), 2.0)
			EntityRenderer.draw_hero_sprite(canvas, Vector2(hx, hy), cid, game.CLASSES[cid]["color"], Vector2.RIGHT, 0.0, 0.0, 0.0, t, 0.92 if n == 1 else 0.76, false, false, true, false)

		if sel:
			DrawUtils.draw_pill(canvas, Rect2(cr.get_center().x - 48.0, cr.end.y - 34.0, 96.0, 22.0), "CHOISI", accent.darkened(0.55), accent, Color.WHITE, 11, 10)

	var pads_n := Input.get_connected_joypads().size()
	DrawUtils.draw_pill(canvas, Rect2(view_size.x * 0.5 - 170.0, 562.0, 340.0, 28.0), "Manettes branchees : %d / 4" % pads_n, Color(0.07, 0.09, 0.11, 0.85), Color("#5c6d63"), Color("#d2ded5"), 12, 12)

	_draw_button_hints(canvas, view_size.x * 0.5, 668.0, [
		{"btn": "↔", "col": Color("#556677"), "label": "Choisir"},
		{"btn": "X", "col": Color("#3b82d6"), "label": "Valider"},
		{"btn": "O", "col": Color("#d64b57"), "label": "Retour"},
	])


static func _draw_skill_icon_box(
	canvas: CanvasItem,
	rect: Rect2,
	tex: Texture2D,
	border_col: Color,
	btn_label: String = "",
	btn_col: Color = Color.WHITE,
	dimmed: bool = false
) -> void:
	var bg := Color(0.11, 0.12, 0.14, 0.92) if dimmed else Color(0.06, 0.08, 0.10, 0.95)
	DrawUtils.draw_panel(canvas, rect, bg, border_col, 5, 1, 0)
	if tex != null:
		var pad := 2.0
		var inner := rect.grow(-pad)
		var mod := Color(0.68, 0.70, 0.74, 0.78) if dimmed else Color.WHITE
		canvas.draw_texture_rect(tex, inner, false, mod)
	if not btn_label.is_empty():
		var br := maxf(6.5, rect.size.x * 0.24)
		DrawUtils.draw_gamepad_button(canvas, Vector2(rect.end.x - br * 0.45, rect.end.y - br * 0.45), br, btn_label, btn_col)


static func _draw_pips(canvas: CanvasItem, start: Vector2, count: int, max_count: int, color: Color) -> void:
	for i in range(max_count):
		var pr := Rect2(start.x + float(i) * 11.5, start.y, 9.0, 7.0)
		var filled := i < count
		DrawUtils.draw_panel(canvas, pr, color if filled else Color(0.14, 0.16, 0.18, 0.85), color.lightened(0.2) if filled else Color(0.3, 0.34, 0.36, 0.6), 2, 1, 0)


static func _draw_hero_select_screen(canvas: CanvasItem, game: Node2D, view_size: Vector2, t: float) -> void:
	var n_players := int(game.selected_player_count)
	_draw_banner(canvas, view_size, 14.0, minf(680.0, view_size.x - 100.0), 58.0, "CHOISIS TON HEROS", "Partie : %s  •  %d Joueur%s" % [str(game.active_save_name), n_players, "s" if n_players > 1 else ""])

	var grid_margin := 48.0
	var gap_x := 16.0
	var gap_y := 11.0
	var card_w := (view_size.x - grid_margin * 2.0 - gap_x * 2.0) / 3.0
	var card_h := 140.0
	var grid_top := 98.0

	var diff_headers := [
		{"title": "FACILE", "col": Color("#63e07b")},
		{"title": "MOYEN", "col": Color("#ffb84d")},
		{"title": "DIFFICILE", "col": Color("#ff6b6b")},
	]
	for hcol in range(3):
		var hx := grid_margin + float(hcol) * (card_w + gap_x)
		var hc: Color = diff_headers[hcol]["col"]
		DrawUtils.draw_shadow_text(canvas, Vector2(hx, 88.0), str(diff_headers[hcol]["title"]), HORIZONTAL_ALIGNMENT_CENTER, card_w, 13, hc)
		canvas.draw_rect(Rect2(hx + 24.0, 92.0, card_w - 48.0, 2.0), Color(hc.r, hc.g, hc.b, 0.7))

	for gidx in range(game.HERO_SELECT_GRID.size()):
		var i: int = game.HERO_SELECT_GRID[gidx]
		var col := gidx % 3
		var row := gidx / 3
		var cx := grid_margin + float(col) * (card_w + gap_x)
		var cy := grid_top + float(row) * (card_h + gap_y)
		var card_rect := Rect2(cx, cy, card_w, card_h)
		var cdata: Dictionary = game.CLASSES[i]
		var cc: Color = cdata["color"]
		var diff := int(cdata.get("difficulty", 1))
		var diff_col := Color("#4fd16b") if diff == 1 else (Color("#f0a843") if diff == 2 else Color("#e65c5c"))

		var locked_by := -1
		var hovering_slots: Array[int] = []
		for s in range(n_players):
			if bool(game.hero_locked[s]) and int(game.hero_cursors[s]) == i:
				locked_by = s
			elif not bool(game.hero_locked[s]) and int(game.hero_cursors[s]) == i:
				hovering_slots.append(s)

		var is_locked := locked_by != -1
		var is_hovered := not hovering_slots.is_empty()

		# Card background & difficulty-colored frame (desaturated slate when locked!)
		var bg := Color(0.11, 0.14, 0.15, 0.94).lerp(diff_col.darkened(0.75), 0.18)
		var border := diff_col
		if is_locked:
			bg = Color(0.14, 0.15, 0.17, 0.88)
			border = Color(0.42, 0.44, 0.48, 0.72)
		elif is_hovered:
			bg = Color(0.15, 0.19, 0.19, 0.98).lerp(diff_col.darkened(0.68), 0.24)
			border = diff_col.lightened(0.18)
		DrawUtils.draw_panel(canvas, card_rect, bg, border, 12, 2, 6 if is_hovered else 3)

		# Large animated hero portrait (dimmed if locked!)
		var portrait_center := Vector2(cx + 58.0, cy + card_h * 0.52)
		var ring_col := Color(0.4, 0.42, 0.45, 0.6) if is_locked else cc
		canvas.draw_circle(portrait_center, 42.0, Color(0.05, 0.07, 0.08, 0.92))
		canvas.draw_arc(portrait_center, 42.0, 0.0, TAU, 28, Color(ring_col.r, ring_col.g, ring_col.b, 0.78), 2.5)
		EntityRenderer.draw_hero_sprite(canvas, portrait_center + Vector2(0, 6), i, cc, Vector2.RIGHT, 0.0, 0.0, 0.0, t, 1.48, false, false, true, false, is_locked)

		# Name + visual role badge
		var rx := cx + 114.0
		var rw := card_w - 126.0
		var txt_col := Color("#8a9199") if is_locked else cc.lightened(0.28)
		DrawUtils.draw_shadow_text(canvas, Vector2(rx, cy + 28.0), str(cdata["name"]), HORIZONTAL_ALIGNMENT_LEFT, rw, 19, txt_col)

		var badge_r := Rect2(rx, cy + 36.0, 108.0, 22.0)
		var role_col := Color("#666c73") if is_locked else cc
		DrawUtils.draw_panel(canvas, badge_r, role_col.darkened(0.68), role_col, 8, 1, 0)
		DrawUtils.draw_icon(canvas, str(cdata["role_icon"]), Vector2(badge_r.position.x + 13.0, badge_r.get_center().y), 13.0, role_col.lightened(0.2))
		DrawUtils.draw_shadow_text(canvas, Vector2(badge_r.position.x + 24.0, badge_r.position.y + 15.0), str(cdata["role_short"]), HORIZONTAL_ALIGNMENT_LEFT, 82.0, 11, Color("#cfd4d9") if is_locked else Color("#fff4dc"))

		# Explicit 2-skill icon boxes ([□] Spéciale & [△] Ulti)
		var sk_y := cy + 66.0
		var chip_col := Color("#555a61") if is_locked else Color("#6ab3ff")
		var sp_tex := SpriteBank.get_class_skill_icon(i, "special", is_locked)
		_draw_skill_icon_box(canvas, Rect2(rx, sk_y, 30.0, 30.0), sp_tex, chip_col, "□", chip_col, is_locked)
		DrawUtils.draw_shadow_text(canvas, Vector2(rx + 36.0, sk_y + 19.0), str(cdata["special_short"]), HORIZONTAL_ALIGNMENT_LEFT, 90.0, 11, Color("#8d949c") if is_locked else Color("#d8eeff"))

		var ult_col := Color("#555a61") if is_locked else Color("#47b872")
		var ult_tex := SpriteBank.get_class_skill_icon(i, "ulti", is_locked)
		_draw_skill_icon_box(canvas, Rect2(rx + 128.0, sk_y, 30.0, 30.0), ult_tex, ult_col, "△", ult_col, is_locked)
		DrawUtils.draw_shadow_text(canvas, Vector2(rx + 164.0, sk_y + 19.0), str(cdata["ulti_short"]), HORIZONTAL_ALIGNMENT_LEFT, 92.0, 11, Color("#8d949c") if is_locked else Color("#ffe899"))

		# 3 super visual 5-pip stat bars (♥ Vie, ⚔ Force, 🛡 Défense)
		var py0 := cy + 114.0
		DrawUtils.draw_icon(canvas, "heart", Vector2(rx + 6.0, py0 + 3.0), 11.0, Color("#6e7378") if is_locked else Color("#ff7575"))
		_draw_pips(canvas, Vector2(rx + 15.0, py0), int(cdata["pips_hp"]), 5, Color("#636970") if is_locked else Color("#5ed672"))
		DrawUtils.draw_icon(canvas, "sword", Vector2(rx + 84.0, py0 + 3.0), 11.0, Color("#6e7378") if is_locked else Color("#ffa066"))
		_draw_pips(canvas, Vector2(rx + 93.0, py0), int(cdata["pips_atk"]), 5, Color("#636970") if is_locked else Color("#f08256"))
		DrawUtils.draw_icon(canvas, "shield", Vector2(rx + 162.0, py0 + 3.0), 11.0, Color("#6e7378") if is_locked else Color("#8cc8ff"))
		_draw_pips(canvas, Vector2(rx + 171.0, py0), int(cdata["pips_def"]), 5, Color("#636970") if is_locked else Color("#6eb4ff"))

		# Grayed-out translucent veil & colored J# ✓ stamp when locked!
		if is_locked:
			DrawUtils.draw_panel(canvas, card_rect, Color(0.16, 0.17, 0.2, 0.56), Color(0.45, 0.47, 0.52, 0.8), 12, 2, 0)
			var lpcol: Color = PLAYER_COLORS[locked_by]
			var stamp := Rect2(card_rect.end.x - 84.0, card_rect.position.y + 8.0, 76.0, 26.0)
			DrawUtils.draw_pill(canvas, stamp, "J%d  ✓" % (locked_by + 1), lpcol.darkened(0.48), lpcol, Color.WHITE, 13, 10)

		# Colored player selector frames (nested cleanly if multiple players share a card)
		for hi in range(hovering_slots.size()):
			var slot: int = hovering_slots[hi]
			var pcol: Color = PLAYER_COLORS[slot]
			var shake := 0.0
			if float(game.hero_feedback_timers[slot]) > 0.0:
				shake = sin(t * 70.0) * 5.0
			var grow_amt := 2.0 + float(hi) * 4.0
			var fr := card_rect.grow(grow_amt)
			fr.position.x += shake
			DrawUtils.draw_panel_outline(canvas, fr, pcol, 13, 3)
			var tag_x := fr.position.x + 8.0 + float(slot) * 38.0
			DrawUtils.draw_pill(canvas, Rect2(tag_x, fr.position.y - 10.0, 34.0, 20.0), "J%d" % (slot + 1), pcol.darkened(0.5), pcol, Color.WHITE, 11, 8)

	# Bottom 1..4 player status strip
	var strip_y := 558.0
	var s_gap := 14.0
	var s_w := (view_size.x - grid_margin * 2.0 - s_gap * 3.0) / 4.0
	var s_h := 82.0
	for s in range(4):
		var sr := Rect2(grid_margin + float(s) * (s_w + s_gap), strip_y, s_w, s_h)
		var pcol: Color = PLAYER_COLORS[s]
		if s < n_players:
			var cid := int(game.hero_cursors[s])
			var locked := bool(game.hero_locked[s])
			var cdata: Dictionary = game.CLASSES[cid]
			DrawUtils.draw_panel(canvas, sr, Color(0.1, 0.14, 0.14, 0.94) if locked else Color(0.08, 0.11, 0.12, 0.92), pcol, 10, 3 if locked else 2, 5)
			EntityRenderer.draw_hero_sprite(canvas, sr.position + Vector2(36, 44), cid, cdata["color"], Vector2.RIGHT, 0.0, 0.0, 0.0, t, 0.94, false, false, true, false, false)
			DrawUtils.draw_shadow_text(canvas, sr.position + Vector2(72, 26), "J%d • %s" % [s + 1, cdata["name"]], HORIZONTAL_ALIGNMENT_LEFT, s_w - 82, 14, pcol.lightened(0.25))
			DrawUtils.draw_shadow_text(canvas, sr.position + Vector2(72, 46), "%s / %s" % [cdata["special_short"], cdata["ulti_short"]], HORIZONTAL_ALIGNMENT_LEFT, s_w - 82, 10, Color("#cfe0d2"))
			if locked:
				DrawUtils.draw_pill(canvas, Rect2(sr.position.x + 72, sr.position.y + 54, 96, 20), "✓  PRET !", Color("#1e542a"), Color("#63d179"), Color("#d6ffe0"), 11, 8)
			else:
				DrawUtils.draw_pill(canvas, Rect2(sr.position.x + 72, sr.position.y + 54, 118, 20), "EN CHOIX...", Color(0.18, 0.18, 0.2, 0.9), pcol, Color("#f2f4f0"), 10, 8)
			_draw_skill_icon_box(canvas, Rect2(sr.end.x - 62.0, sr.position.y + 46.0, 26.0, 26.0), SpriteBank.get_class_skill_icon(cid, "special", false), Color("#6ab3ff"))
			_draw_skill_icon_box(canvas, Rect2(sr.end.x - 32.0, sr.position.y + 46.0, 26.0, 26.0), SpriteBank.get_class_skill_icon(cid, "ulti", false), Color("#47b872"))
		else:
			DrawUtils.draw_panel(canvas, sr, Color(0.06, 0.08, 0.09, 0.55), Color(0.28, 0.32, 0.32, 0.35), 10, 1, 0)
			DrawUtils.draw_shadow_text(canvas, Vector2(sr.position.x, sr.position.y + 46), "—", HORIZONTAL_ALIGNMENT_CENTER, s_w, 20, Color(0.5, 0.56, 0.54, 0.45))

	_draw_button_hints(canvas, view_size.x * 0.5, 678.0, [
		{"btn": "↔↕", "col": Color("#556677"), "label": "Choisir"},
		{"btn": "X", "col": Color("#3b82d6"), "label": "Selectionner"},
		{"btn": "O", "col": Color("#d64b57"), "label": "Annuler"},
		{"btn": "△", "col": Color("#47b872"), "label": "Sorts (maintenir)"},
	])

	var info_slots: Array[int] = []
	for s in range(n_players):
		if bool(game.hero_info_held[s]):
			info_slots.append(s)
	if not info_slots.is_empty():
		_draw_hero_info_overlay(canvas, game, view_size, t, info_slots)


static func _draw_wrapped_text(canvas: CanvasItem, start: Vector2, text: String, max_width: float, font_size: int, color: Color) -> void:
	var font: Font = ThemeDB.fallback_font
	var words := text.split(" ")
	var line := ""
	var y := start.y
	for w in words:
		var candidate := w if line.is_empty() else (line + " " + w)
		if font.get_string_size(candidate, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > max_width and not line.is_empty():
			DrawUtils.draw_shadow_text(canvas, Vector2(start.x, y), line, HORIZONTAL_ALIGNMENT_LEFT, max_width, font_size, color)
			y += float(font_size) * 1.28
			line = w
		else:
			line = candidate
	if not line.is_empty():
		DrawUtils.draw_shadow_text(canvas, Vector2(start.x, y), line, HORIZONTAL_ALIGNMENT_LEFT, max_width, font_size, color)


static func _draw_hero_info_overlay(canvas: CanvasItem, game: Node2D, view_size: Vector2, t: float, slots: Array[int]) -> void:
	canvas.draw_rect(Rect2(Vector2.ZERO, view_size), Color(0.02, 0.04, 0.06, 0.72))

	var count := slots.size()
	var card_w := 580.0
	var card_h := 360.0
	var cols := 1
	var rows := 1
	var gap_x := 24.0
	var gap_y := 20.0
	if count == 2:
		cols = 2
		card_w = 540.0
		card_h = 360.0
	elif count >= 3:
		cols = 2
		rows = 2
		card_w = 560.0
		card_h = 285.0

	var total_w := float(cols) * card_w + float(cols - 1) * gap_x
	var total_h := float(rows) * card_h + float(rows - 1) * gap_y
	var origin_x := (view_size.x - total_w) * 0.5
	var origin_y := (view_size.y - 46.0 - total_h) * 0.5

	for idx in range(count):
		var slot: int = slots[idx]
		var col := idx % cols
		var row := idx / cols
		var cr := Rect2(origin_x + float(col) * (card_w + gap_x), origin_y + float(row) * (card_h + gap_y), card_w, card_h)
		var cid := int(game.hero_cursors[slot])
		var cdata: Dictionary = game.CLASSES[cid]
		var cc: Color = cdata["color"]
		var pcol: Color = PLAYER_COLORS[clampi(slot, 0, 3)]

		DrawUtils.draw_panel(canvas, cr, Color(0.07, 0.1, 0.12, 0.97), pcol, 16, 3, 12)
		DrawUtils.draw_pill(canvas, Rect2(cr.position.x + 16.0, cr.position.y + 14.0, 44.0, 22.0), "J%d" % (slot + 1), pcol.darkened(0.52), pcol, Color.WHITE, 12, 9)

		var compact := count >= 3
		var portrait_r := 26.0 if compact else 34.0
		var portrait_c := Vector2(cr.position.x + 104.0, cr.position.y + (42.0 if compact else 52.0))
		canvas.draw_circle(portrait_c, portrait_r, Color(0.05, 0.07, 0.08, 0.92))
		canvas.draw_arc(portrait_c, portrait_r, 0.0, TAU, 24, cc, 2.2)
		EntityRenderer.draw_hero_sprite(canvas, portrait_c + Vector2(0, 4.0), cid, cc, Vector2.RIGHT, 0.0, 0.0, 0.0, t, 0.96 if compact else 1.24, false, false, true, false, false)

		var tx := cr.position.x + 150.0
		DrawUtils.draw_shadow_text(canvas, Vector2(tx, cr.position.y + (40.0 if compact else 48.0)), str(cdata["name"]), HORIZONTAL_ALIGNMENT_LEFT, cr.size.x - 168.0, 22 if compact else 26, cc.lightened(0.3))
		var badge_r := Rect2(tx, cr.position.y + (48.0 if compact else 58.0), 118.0, 22.0)
		DrawUtils.draw_panel(canvas, badge_r, cc.darkened(0.66), cc, 8, 1, 0)
		DrawUtils.draw_icon(canvas, str(cdata["role_icon"]), Vector2(badge_r.position.x + 13.0, badge_r.get_center().y), 13.0, cc.lightened(0.25))
		DrawUtils.draw_shadow_text(canvas, Vector2(badge_r.position.x + 25.0, badge_r.position.y + 15.0), str(cdata["role_short"]), HORIZONTAL_ALIGNMENT_LEFT, 90.0, 11, Color("#fff4dc"))

		var spells := [
			{"btn": "X", "slot": "attack", "col": Color("#3b82d6"), "title": "Attaque", "desc": str(cdata.get("attack_desc", ""))},
			{"btn": "□", "slot": "special", "col": Color("#6ab3ff"), "title": "Speciale : %s (%.1fs)" % [str(cdata["special_name"]), float(cdata["special_cd"])], "desc": str(cdata.get("special_desc", ""))},
			{"btn": "△", "slot": "ulti", "col": Color("#47b872"), "title": "Ulti : %s (Jauge 100%%)" % str(cdata["ulti_name"]), "desc": str(cdata.get("ulti_desc", ""))},
		]
		var box_top := cr.position.y + (84.0 if compact else 104.0)
		var box_gap := 8.0 if compact else 12.0
		var box_h := (cr.end.y - box_top - 16.0 - box_gap * 2.0) / 3.0
		var box_w := cr.size.x - 32.0

		for si in range(3):
			var sp: Dictionary = spells[si]
			var br := Rect2(cr.position.x + 16.0, box_top + float(si) * (box_h + box_gap), box_w, box_h)
			var scol: Color = sp["col"]
			DrawUtils.draw_panel(canvas, br, Color(0.1, 0.14, 0.17, 0.94), Color(scol.r, scol.g, scol.b, 0.72), 10, 1, 0)
			var ic_sz := 32.0 if compact else 40.0
			var ic_rect := Rect2(br.position.x + 12.0, br.get_center().y - ic_sz * 0.5, ic_sz, ic_sz)
			var sp_icon := SpriteBank.get_class_skill_icon(cid, str(sp["slot"]), false)
			_draw_skill_icon_box(canvas, ic_rect, sp_icon, scol, str(sp["btn"]), scol, false)
			var text_x := ic_rect.end.x + 14.0
			var text_w := br.end.x - text_x - 14.0
			DrawUtils.draw_shadow_text(canvas, Vector2(text_x, br.position.y + (22.0 if compact else 26.0)), str(sp["title"]), HORIZONTAL_ALIGNMENT_LEFT, text_w, 13 if compact else 15, scol.lightened(0.32))
			_draw_wrapped_text(canvas, Vector2(text_x, br.position.y + (40.0 if compact else 48.0)), str(sp["desc"]), text_w, 11 if compact else 13, Color("#e8f0ec"))

	DrawUtils.draw_pill(canvas, Rect2(view_size.x * 0.5 - 175.0, view_size.y - 42.0, 350.0, 28.0), "Relachez △ (ou I / Maj) pour fermer", Color(0.08, 0.11, 0.13, 0.94), Color("#47b872"), Color("#e8f5ec"), 12, 12)


static func _draw_ready_overlay(canvas: CanvasItem, game: Node2D, view_size: Vector2, t: float) -> void:
	canvas.draw_rect(Rect2(Vector2.ZERO, view_size), Color(0.02, 0.04, 0.05, 0.72))
	var mw := minf(760.0, view_size.x - 100.0)
	var mh := 396.0
	var mr := Rect2((view_size.x - mw) * 0.5, (view_size.y - mh) * 0.5, mw, mh)
	DrawUtils.draw_panel(canvas, mr, Color(0.08, 0.11, 0.11, 0.97), Color("#ffe06b"), 18, 3, 14)
	DrawUtils.draw_ornate_corner(canvas, mr.position + Vector2(10, 10), Vector2(1, 1), 18.0, Color("#f2d479"))
	DrawUtils.draw_ornate_corner(canvas, Vector2(mr.end.x - 10, mr.position.y + 10), Vector2(-1, 1), 18.0, Color("#f2d479"))
	DrawUtils.draw_ornate_corner(canvas, Vector2(mr.position.x + 10, mr.end.y - 10), Vector2(1, -1), 18.0, Color("#f2d479"))
	DrawUtils.draw_ornate_corner(canvas, mr.end - Vector2(10, 10), Vector2(-1, -1), 18.0, Color("#f2d479"))

	var pulse := 1.0 + sin(t * 5.0) * 0.04
	DrawUtils.draw_shadow_text(canvas, Vector2(mr.position.x, mr.position.y + 58.0), "PRET ?", HORIZONTAL_ALIGNMENT_CENTER, mw, int(42.0 * pulse), Color("#ffe885"))
	DrawUtils.draw_shadow_text(canvas, Vector2(mr.position.x, mr.position.y + 84.0), "Equipe %s  •  Tout le monde est valide !" % str(game.active_save_name), HORIZONTAL_ALIGNMENT_CENTER, mw, 15, Color("#d4e4d8"))

	# Chosen heroes side-by-side on colored pedestals
	var n_players := int(game.selected_player_count)
	var sp := minf(155.0, (mw - 80.0) / float(maxi(1, n_players)))
	var sx := mr.get_center().x - float(n_players - 1) * sp * 0.5
	var hy := mr.position.y + 190.0
	for s in range(n_players):
		var cid := int(game.hero_cursors[s])
		var cdata: Dictionary = game.CLASSES[cid]
		var pcol: Color = PLAYER_COLORS[s]
		var hx := sx + float(s) * sp
		canvas.draw_circle(Vector2(hx, hy + 20.0), 42.0, Color(pcol.r, pcol.g, pcol.b, 0.16))
		canvas.draw_arc(Vector2(hx, hy + 20.0), 38.0, 0.0, TAU, 24, pcol, 2.5)
		EntityRenderer.draw_hero_sprite(canvas, Vector2(hx, hy), cid, cdata["color"], Vector2.RIGHT, 0.0, 0.0, 0.0, t, 1.32, false, true, false, false)
		DrawUtils.draw_pill(canvas, Rect2(hx - 48.0, hy + 44.0, 96.0, 22.0), "J%d • %s" % [s + 1, cdata["name"]], pcol.darkened(0.5), pcol, Color.WHITE, 11, 8)

	# Two big choice buttons: C'EST PARTI ! / RETOUR
	var btns := [
		{"lbl": "C'EST PARTI !", "col": Color("#5ed672"), "btn": "X"},
		{"lbl": "RETOUR", "col": Color("#d64b57"), "btn": "O"},
	]
	var bw := 220.0
	var bh := 56.0
	var by := mr.end.y - 84.0
	for bi in range(2):
		var br := Rect2(mr.get_center().x + (-bw - 18.0 if bi == 0 else 18.0), by, bw, bh)
		var sel: bool = int(game.ready_index) == bi
		var ac: Color = btns[bi]["col"]
		DrawUtils.draw_panel(canvas, br, ac.darkened(0.62) if sel else Color(0.1, 0.12, 0.13, 0.92), ac if sel else Color(0.4, 0.44, 0.44, 0.7), 12, 3 if sel else 1, 8 if sel else 2)
		DrawUtils.draw_gamepad_button(canvas, Vector2(br.position.x + 28.0, br.get_center().y), 12.0, str(btns[bi]["btn"]), ac)
		DrawUtils.draw_shadow_text(canvas, Vector2(br.position.x + 42.0, br.position.y + 35.0), str(btns[bi]["lbl"]), HORIZONTAL_ALIGNMENT_CENTER, bw - 50.0, 18, Color.WHITE if sel else Color("#bcc7bf"))


static func draw_pause_overlay(canvas: CanvasItem, game: Node2D, view_size: Vector2) -> void:
	canvas.draw_rect(Rect2(Vector2.ZERO, view_size), Color(0.02, 0.04, 0.05, 0.68))
	var has_upg: bool = game._any_player_has_upgrades()
	var opts: Array = ["Ameliorer heros", "Reprendre", "Selection chapitres", "Retour au menu"] if has_upg else ["Reprendre", "Selection chapitres", "Retour au menu"]
	var ph := 408.0 if has_upg else 342.0
	var pr := Rect2(view_size.x * 0.5 - 210.0, view_size.y * 0.5 - ph * 0.5, 420.0, ph)
	DrawUtils.draw_panel(canvas, pr, Color(0.08, 0.1, 0.11, 0.96), Color("#d4b15d"), 16, 3, 12)
	DrawUtils.draw_shadow_text(canvas, Vector2(pr.position.x, pr.position.y + 54.0), "PAUSE", HORIZONTAL_ALIGNMENT_CENTER, pr.size.x, 32, Color("#ffe885"))
	DrawUtils.draw_shadow_text(canvas, Vector2(pr.position.x, pr.position.y + 82.0), "Partie : %s" % str(game.active_save_name), HORIZONTAL_ALIGNMENT_CENTER, pr.size.x, 14, Color("#c4d4c8"))

	for i in range(opts.size()):
		var br := Rect2(pr.position.x + 60.0, pr.position.y + 114.0 + float(i) * 62.0, 300.0, 48.0)
		var sel: bool = int(game.pause_index) == i
		var ac := Color("#ffe06b") if (has_upg and i == 0) else (Color("#63d179") if i == opts.size() - 3 else (Color("#6ab3ff") if i == opts.size() - 2 else Color("#ff8a66")))
		DrawUtils.draw_panel(canvas, br, Color(0.14, 0.2, 0.18, 0.96) if sel else Color(0.09, 0.11, 0.12, 0.9), ac if sel else Color(0.38, 0.42, 0.4, 0.65), 10, 2 if sel else 1, 4 if sel else 0)
		DrawUtils.draw_shadow_text(canvas, Vector2(br.position.x, br.position.y + 31.0), str(opts[i]), HORIZONTAL_ALIGNMENT_CENTER, br.size.x, 17, Color("#fff7dc") if sel else Color("#aebbb2"))


static func draw_chapter_select_screen(canvas: CanvasItem, game: Node2D, view_size: Vector2) -> void:
	ChapterMapRenderer.draw_map(canvas, game, view_size)


static func draw_chapter_clear_overlay(canvas: CanvasItem, game: Node2D, view_size: Vector2) -> void:
	var t := float(game.chapter_clear_timer)
	var dur := maxf(0.1, float(game.CHAPTER_CLEAR_DURATION))
	var p := clampf(t / dur, 0.0, 1.0)
	var pop := clampf(t / 0.45, 0.0, 1.0)
	var center := view_size * 0.5

	# Radiant dimming backdrop + rotating golden sunburst rays
	canvas.draw_rect(Rect2(Vector2.ZERO, view_size), Color(0.02, 0.04, 0.08, 0.52 + p * 0.16))
	for ri in range(12):
		var a := t * 0.35 + TAU * float(ri) / 12.0
		var r_len := maxf(view_size.x, view_size.y) * 0.72
		var p1 := center + Vector2(cos(a - 0.08), sin(a - 0.08)) * r_len
		var p2 := center + Vector2(cos(a + 0.08), sin(a + 0.08)) * r_len
		canvas.draw_colored_polygon(PackedVector2Array([center, p1, p2]), Color(1.0, 0.88, 0.36, 0.07 * pop))

	# Ornate Victory & Rankings Banner (sized cleanly for 1280x720 with up to 4 players)
	var bw := minf(1120.0, view_size.x - 64.0) * (0.86 + pop * 0.14)
	var bh := minf(560.0, view_size.y - 64.0) * (0.86 + pop * 0.14)
	var br := Rect2(center.x - bw * 0.5, center.y - bh * 0.5, bw, bh)
	DrawUtils.draw_panel(canvas, br, Color(0.06, 0.08, 0.11, 0.96), Color("#ffe06b"), 20, 4, 16)
	DrawUtils.draw_ornate_corner(canvas, br.position + Vector2(12, 12), Vector2(1, 1), 20.0, Color("#fff0a8"))
	DrawUtils.draw_ornate_corner(canvas, Vector2(br.end.x - 12, br.position.y + 12), Vector2(-1, 1), 20.0, Color("#fff0a8"))
	DrawUtils.draw_ornate_corner(canvas, Vector2(br.position.x + 12, br.end.y - 12), Vector2(1, -1), 20.0, Color("#fff0a8"))
	DrawUtils.draw_ornate_corner(canvas, br.end - Vector2(12, 12), Vector2(-1, -1), 20.0, Color("#fff0a8"))

	var done_ch := maxi(1, int(game.current_chapter))
	var ch_name := ""
	if done_ch - 1 < game.CHAPTERS.size():
		ch_name = str(game.CHAPTERS[done_ch - 1]["name"])

	DrawUtils.draw_shadow_text(canvas, Vector2(br.position.x, br.position.y + 50.0), "★  CHAPITRE %d TERMINE !  ★" % done_ch, HORIZONTAL_ALIGNMENT_CENTER, bw, 32, Color("#ffe885"))
	DrawUtils.draw_shadow_text(canvas, Vector2(br.position.x, br.position.y + 82.0), ch_name, HORIZONTAL_ALIGNMENT_CENTER, bw, 18, Color("#fff8e6"))
	DrawUtils.draw_pill(canvas, Rect2(center.x - 200.0, br.position.y + 96.0, 400.0, 26.0), "Partie %s sauvegardee  •  Reliquaires : %d" % [str(game.active_save_name), int(game.reliquaries_collected)], Color(0.06, 0.16, 0.10, 0.94), Color("#5ed672"), Color("#d4ffdc"), 12, 8)

	# 3-Column Role Ranking Podiums
	var col_pad := 24.0
	var col_gap := 18.0
	var col_w := (bw - col_pad * 2.0 - col_gap * 2.0) / 3.0
	var col_y := br.position.y + 142.0
	var col_h := bh - 204.0
	var categories := [
		{"title": "DEGATS INFLIGES", "icon": "sword", "key": "stat_damage_dealt", "col": Color("#ff8f6b")},
		{"title": "DEGATS ENCAISSES", "icon": "shield", "key": "stat_damage_taken", "col": Color("#7cc8ff")},
		{"title": "SOINS & BOUCLIERS", "icon": "heart", "key": "stat_healing_done", "col": Color("#7dff8c")},
	]

	var n_players: int = game.players.size()
	for ci in range(3):
		var cat: Dictionary = categories[ci]
		var ccol: Color = cat["col"]
		var cr := Rect2(br.position.x + col_pad + float(ci) * (col_w + col_gap), col_y, col_w, col_h)
		DrawUtils.draw_panel(canvas, cr, Color(0.09, 0.11, 0.14, 0.94), ccol.darkened(0.25), 14, 2, 6)
		# Header pill
		canvas.draw_rect(Rect2(cr.position.x + 12.0, cr.position.y + 3.0, cr.size.x - 24.0, 3.0), ccol)
		DrawUtils.draw_icon(canvas, str(cat["icon"]), Vector2(cr.position.x + 28.0, cr.position.y + 28.0), 22.0, ccol)
		DrawUtils.draw_shadow_text(canvas, Vector2(cr.position.x + 48.0, cr.position.y + 34.0), str(cat["title"]), HORIZONTAL_ALIGNMENT_LEFT, col_w - 60.0, 15, ccol.lightened(0.22))

		# Build sorted player ranking for this category
		var stat_key := str(cat["key"])
		var rows: Array[Dictionary] = []
		var max_val := 1.0
		for pi in range(n_players):
			var pl: Dictionary = game.players[pi]
			var val := maxf(0.0, float(pl.get(stat_key, 0.0)))
			max_val = maxf(max_val, val)
			rows.append({"idx": pi, "player": pl, "val": val})
		rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			if absf(float(a["val"]) - float(b["val"])) > 0.01:
				return float(a["val"]) > float(b["val"])
			return int(a["idx"]) < int(b["idx"])
		)

		var row_top := cr.position.y + 52.0
		var row_gap := 10.0
		var row_h := clampf((cr.size.y - 68.0 - row_gap * 3.0) / 4.0, 52.0, 72.0)
		for ri in range(rows.size()):
			var entry: Dictionary = rows[ri]
			var pidx := int(entry["idx"])
			var pl: Dictionary = entry["player"]
			var val := float(entry["val"])
			var is_first := (ri == 0 and val > 0.0)
			var pcol: Color = PLAYER_COLORS[clampi(pidx, 0, 3)]
			var cid := int(pl.get("class_id", 0))
			var cname := str(game.CLASSES[cid]["name"])
			var rr := Rect2(cr.position.x + 12.0, row_top + float(ri) * (row_h + row_gap), cr.size.x - 24.0, row_h)
			var rbg := Color(0.18, 0.14, 0.05, 0.94) if is_first else Color(0.11, 0.13, 0.16, 0.90)
			var rbd := Color("#ffe06b") if is_first else pcol.darkened(0.35)
			DrawUtils.draw_panel(canvas, rr, rbg, rbd, 10, 2 if is_first else 1, 4 if is_first else 0)

			# Rank number or golden crown
			if is_first:
				DrawUtils.draw_icon(canvas, "crown", Vector2(rr.position.x + 20.0, rr.position.y + 20.0), 18.0, Color("#ffe06b"))
			else:
				DrawUtils.draw_shadow_text(canvas, Vector2(rr.position.x + 6.0, rr.position.y + 25.0), "#%d" % (ri + 1), HORIZONTAL_ALIGNMENT_CENTER, 28.0, 15, Color("#cfd8ce"))

			# Player label & integer value
			DrawUtils.draw_shadow_text(canvas, Vector2(rr.position.x + 38.0, rr.position.y + 24.0), "J%d • %s" % [pidx + 1, cname], HORIZONTAL_ALIGNMENT_LEFT, rr.size.x - 118.0, 14, pcol.lightened(0.28))
			DrawUtils.draw_shadow_text(canvas, Vector2(rr.position.x, rr.position.y + 24.0), "%d" % int(round(val)), HORIZONTAL_ALIGNMENT_RIGHT, rr.size.x - 12.0, 16, Color("#fff5c2") if is_first else Color.WHITE)

			# Proportional bar
			var bar_r := Rect2(rr.position.x + 12.0, rr.end.y - 19.0, rr.size.x - 24.0, 10.0)
			var ratio := clampf(val / max_val, 0.0, 1.0)
			DrawUtils.draw_bar(canvas, bar_r, ratio, ccol if not is_first else Color("#ffe06b"), Color(0.06, 0.07, 0.09, 0.94), Color(0.32, 0.35, 0.40, 0.7), 4)

	# Bottom continue hint
	var next_teaser := ""
	if done_ch < game.CHAPTERS.size():
		next_teaser = "Direction : %s !" % str(game.CHAPTERS[done_ch]["name"])
	else:
		next_teaser = "Royaume de Valombre sauve !"
	DrawUtils.draw_shadow_text(canvas, Vector2(br.position.x + 28.0, br.end.y - 22.0), next_teaser, HORIZONTAL_ALIGNMENT_LEFT, bw * 0.5, 14, Color("#9fe4ff"))
	if t >= 1.1:
		DrawUtils.draw_gamepad_button(canvas, Vector2(br.end.x - 236.0, br.end.y - 27.0), 10.5, "X", Color("#3b82d6"))
		DrawUtils.draw_shadow_text(canvas, Vector2(br.end.x - 220.0, br.end.y - 22.0), "Continuer vers la carte", HORIZONTAL_ALIGNMENT_LEFT, 200.0, 13, Color("#fff7dc"))

	# Smooth golden-to-dark fade transition into the Chapter Map over the final 0.5s
	if t > dur - 0.5:
		var fade := clampf((t - (dur - 0.5)) / 0.5, 0.0, 1.0)
		canvas.draw_rect(Rect2(Vector2.ZERO, view_size), Color(0.05, 0.08, 0.12, fade))


static func _wrap_text(text: String, max_chars: int) -> Array[String]:
	var words := text.split(" ", false)
	var lines: Array[String] = []
	var cur := ""
	for w in words:
		if cur.is_empty():
			cur = w
		elif cur.length() + 1 + w.length() <= max_chars:
			cur += " " + w
		else:
			lines.append(cur)
			cur = w
	if not cur.is_empty():
		lines.append(cur)
	return lines


static func draw_level_up_overlay(canvas: CanvasItem, game: Node2D, view_size: Vector2) -> void:
	canvas.draw_rect(Rect2(Vector2.ZERO, view_size), Color(0.02, 0.03, 0.05, 0.72))
	var n_players: int = game.players.size()
	if n_players <= 0:
		return
	var t := float(game.menu_time)
	var locked := float(game.level_up_lock_timer) > 0.0
	var is_coop := n_players >= 2

	var mw := minf(1140.0 if is_coop else 920.0, view_size.x - 64.0)
	var header_h := 84.0
	var footer_h := 52.0
	var mh := 0.0
	if not is_coop:
		mh = minf(view_size.y - 40.0, header_h + 256.0 + footer_h)
	elif n_players == 2:
		mh = minf(430.0, view_size.y - 64.0)
	else:
		mh = minf(640.0, view_size.y - 48.0)

	var mr := Rect2((view_size.x - mw) * 0.5, (view_size.y - mh) * 0.5, mw, mh)
	DrawUtils.draw_panel(canvas, mr, Color(0.08, 0.09, 0.11, 0.97), Color("#ffe06b"), 18, 3, 14)
	DrawUtils.draw_ornate_corner(canvas, mr.position + Vector2(10, 10), Vector2(1, 1), 18.0, Color("#f2d479"))
	DrawUtils.draw_ornate_corner(canvas, Vector2(mr.end.x - 10, mr.position.y + 10), Vector2(-1, 1), 18.0, Color("#f2d479"))
	DrawUtils.draw_ornate_corner(canvas, Vector2(mr.position.x + 10, mr.end.y - 10), Vector2(1, -1), 18.0, Color("#f2d479"))
	DrawUtils.draw_ornate_corner(canvas, mr.end - Vector2(10, 10), Vector2(-1, -1), 18.0, Color("#f2d479"))

	var pulse := 1.0 + sin(t * 5.0) * 0.03
	DrawUtils.draw_shadow_text(canvas, Vector2(mr.position.x, mr.position.y + 44.0), "★  MONTEE DE NIVEAU  ★", HORIZONTAL_ALIGNMENT_CENTER, mw, int(30.0 * pulse), Color("#ffe885"))
	var sub := "Chaque joueur choisit sa carte dans son coin !" if is_coop else "Choisissez une amelioration (le jeu est en pause)"
	DrawUtils.draw_shadow_text(canvas, Vector2(mr.position.x, mr.position.y + 68.0), sub, HORIZONTAL_ALIGNMENT_CENTER, mw, 13, Color("#d4e2d8"))

	if not is_coop:
		# Solo showcase layout
		var p: Dictionary = game.players[0]
		var pcol: Color = PLAYER_COLORS[0]
		var cid := int(p["class_id"])
		var cdata: Dictionary = game.CLASSES[cid]
		var cursor := int(p.get("upgrade_cursor", 0))
		var pts := int(p.get("upgrade_choices", 0))
		var cards := _build_level_up_cards(p)
		var y := mr.position.y + header_h
		DrawUtils.draw_pill(canvas, Rect2(mr.get_center().x - 165.0, y, 330.0, 28.0), "J1 • %s  •  Niv.%d  •  %d point%s" % [cdata["name"], int(p["level"]), pts, "s" if pts > 1 else ""], pcol.darkened(0.55), pcol, Color.WHITE, 13, 10)
		var gap := 22.0
		var cw := (mw - 72.0 - gap * 2.0) / 3.0
		var ch := 192.0
		var cy := y + 44.0
		for ci in range(3):
			var card: Dictionary = cards[ci]
			var cr := Rect2(mr.position.x + 36.0 + float(ci) * (cw + gap), cy, cw, ch)
			var sel := cursor == ci
			var cc: Color = card["col"]
			DrawUtils.draw_panel(canvas, cr, cc.darkened(0.72) if sel else Color(0.11, 0.13, 0.15, 0.94), cc if sel else Color(0.35, 0.38, 0.42, 0.7), 14, 4 if sel else 1, 10 if sel else 3)
			if sel:
				DrawUtils.draw_panel_outline(canvas, cr.grow(3.0), Color(cc.r, cc.g, cc.b, 0.45 + sin(t * 6.0) * 0.25), 16, 2)
			canvas.draw_circle(Vector2(cr.get_center().x, cr.position.y + 52.0), 30.0, cc.darkened(0.55))
			DrawUtils.draw_icon(canvas, str(card["icon"]), Vector2(cr.get_center().x, cr.position.y + 52.0), 34.0, cc.lightened(0.2))
			DrawUtils.draw_shadow_text(canvas, Vector2(cr.position.x, cr.position.y + 108.0), str(card["title"]), HORIZONTAL_ALIGNMENT_CENTER, cw, 20, Color.WHITE if sel else cc.lightened(0.15))
			DrawUtils.draw_shadow_text(canvas, Vector2(cr.position.x, cr.position.y + 132.0), str(card["desc"]), HORIZONTAL_ALIGNMENT_CENTER, cw, 13, Color("#dce8df"))
			DrawUtils.draw_pill(canvas, Rect2(cr.position.x + 18.0, cr.position.y + 148.0, cw - 36.0, 26.0), str(card["stat"]), Color(0.06, 0.08, 0.09, 0.92), cc, cc.lightened(0.28), 12, 8)
	else:
		# 2x2 fixed corner grid (J1 TL, J2 TR, J3 BL, J4 BR) — cells NEVER shift!
		var pad_x := 24.0
		var gap_x := 18.0
		var gap_y := 16.0
		var rows := 1 if n_players == 2 else 2
		var cell_w := (mw - pad_x * 2.0 - gap_x) / 2.0
		var avail_h := mh - header_h - footer_h
		var cell_h := (avail_h - gap_y * float(rows - 1)) / float(rows)
		for idx in range(mini(n_players, 4)):
			var col_i := idx % 2
			var row_i := idx / 2
			var rr := Rect2(
				mr.position.x + pad_x + float(col_i) * (cell_w + gap_x),
				mr.position.y + header_h + float(row_i) * (cell_h + gap_y),
				cell_w,
				cell_h
			)
			var p: Dictionary = game.players[idx]
			var pcol: Color = PLAYER_COLORS[idx]
			var cid := int(p["class_id"])
			var cdata: Dictionary = game.CLASSES[cid]
			var cursor := int(p.get("upgrade_cursor", 0))
			var pts := int(p.get("upgrade_choices", 0))
			var is_ready := pts <= 0

			var bg := Color(0.08, 0.11, 0.10, 0.88) if is_ready else Color(0.09, 0.11, 0.13, 0.94)
			var bd := Color("#5ed672") if is_ready else pcol
			DrawUtils.draw_panel(canvas, rr, bg, bd, 14, 3 if is_ready else 2, 5)
			canvas.draw_rect(Rect2(rr.position.x + 12.0, rr.position.y + 3.0, rr.size.x - 24.0, 3.0), bd)

			# Header row inside player cell
			var hpos := Vector2(rr.position.x + 36.0, rr.position.y + 36.0)
			canvas.draw_circle(hpos, 22.0, Color(0.04, 0.05, 0.07, 0.92))
			canvas.draw_arc(hpos, 22.0, 0.0, TAU, 20, bd, 2.0)
			EntityRenderer.draw_hero_sprite(canvas, hpos + Vector2(0, 3), cid, cdata["color"], Vector2.RIGHT, 0.0, 0.0, 0.0, t, 0.72, false, false, true, false, is_ready)
			DrawUtils.draw_shadow_text(canvas, Vector2(rr.position.x + 68.0, rr.position.y + 33.0), "J%d • %s" % [idx + 1, cdata["name"]], HORIZONTAL_ALIGNMENT_LEFT, cell_w - 200.0, 16, pcol.lightened(0.25) if not is_ready else Color("#9aa8a0"))
			DrawUtils.draw_shadow_text(canvas, Vector2(rr.position.x + 68.0, rr.position.y + 52.0), "Niv.%d" % int(p["level"]), HORIZONTAL_ALIGNMENT_LEFT, 90.0, 12, Color("#cfd8ce"))

			if is_ready:
				DrawUtils.draw_pill(canvas, Rect2(rr.end.x - 108.0, rr.position.y + 20.0, 92.0, 24.0), "✓ PRET !", Color("#1e542a"), Color("#63d179"), Color("#d6ffe0"), 12, 8)
				var mid_box := Rect2(rr.position.x + 24.0, rr.position.y + 74.0, cell_w - 48.0, cell_h - 90.0)
				DrawUtils.draw_panel(canvas, mid_box, Color(0.06, 0.09, 0.08, 0.65), Color(0.32, 0.56, 0.36, 0.5), 10, 1, 0)
				DrawUtils.draw_shadow_text(canvas, Vector2(mid_box.position.x, mid_box.get_center().y - 2.0), "✓  PRET !", HORIZONTAL_ALIGNMENT_CENTER, mid_box.size.x, 22, Color("#8cf59f"))
				DrawUtils.draw_shadow_text(canvas, Vector2(mid_box.position.x, mid_box.get_center().y + 22.0), "En attente des allies...", HORIZONTAL_ALIGNMENT_CENTER, mid_box.size.x, 12, Color("#b6c9bc"))
			else:
				DrawUtils.draw_pill(canvas, Rect2(rr.end.x - 118.0, rr.position.y + 20.0, 102.0, 24.0), "+%d POINT%s ★" % [pts, "S" if pts > 1 else ""], Color(0.28, 0.19, 0.04, 0.96), Color("#ffe06b"), Color("#fff6c2"), 11, 8)
				var cards := _build_level_up_cards(p)
				var cgap := 10.0
				var cw2 := (cell_w - 28.0 - cgap * 2.0) / 3.0
				var cy2 := rr.position.y + 68.0
				var ch2 := cell_h - 82.0
				for ci in range(3):
					var card: Dictionary = cards[ci]
					var cr := Rect2(rr.position.x + 14.0 + float(ci) * (cw2 + cgap), cy2, cw2, ch2)
					var sel := cursor == ci
					var cc: Color = card["col"]
					DrawUtils.draw_panel(canvas, cr, cc.darkened(0.68) if sel else Color(0.11, 0.13, 0.15, 0.92), cc if sel else Color(0.32, 0.36, 0.4, 0.65), 10, 3 if sel else 1, 6 if sel else 0)
					if sel:
						DrawUtils.draw_panel_outline(canvas, cr.grow(2.0), Color(cc.r, cc.g, cc.b, 0.4 + sin(t * 6.0) * 0.25), 12, 2)
					var icon_y := cr.position.y + minf(34.0, ch2 * 0.25)
					DrawUtils.draw_icon(canvas, str(card["icon"]), Vector2(cr.get_center().x, icon_y), 24.0, cc.lightened(0.2))
					DrawUtils.draw_shadow_text(canvas, Vector2(cr.position.x + 4.0, icon_y + 28.0), str(card["title"]), HORIZONTAL_ALIGNMENT_CENTER, cw2 - 8.0, 13, Color.WHITE if sel else cc.lightened(0.15))
					DrawUtils.draw_shadow_text(canvas, Vector2(cr.position.x + 4.0, icon_y + 48.0), str(card["desc"]), HORIZONTAL_ALIGNMENT_CENTER, cw2 - 8.0, 10, Color("#d4e0d8"))
					DrawUtils.draw_pill(canvas, Rect2(cr.position.x + 8.0, cr.end.y - 30.0, cw2 - 16.0, 22.0), str(card["stat"]), Color(0.06, 0.08, 0.09, 0.92), cc, cc.lightened(0.28), 10, 6)

	var hint_y := mr.end.y - 26.0
	if locked:
		DrawUtils.draw_shadow_text(canvas, Vector2(mr.position.x, hint_y + 4.0), "Preparation...", HORIZONTAL_ALIGNMENT_CENTER, mw, 13, Color("#ffe085"))
	else:
		_draw_button_hints(canvas, mr.get_center().x, hint_y, [
			{"btn": "↔", "col": Color("#556677"), "label": "Choisir"},
			{"btn": "X", "col": Color("#3b82d6"), "label": "Valider"},
			{"btn": "ST" if is_coop else "O", "col": Color("#d64b57"), "label": "Plus tard"},
		])


static func _build_level_up_cards(p: Dictionary) -> Array[Dictionary]:
	var cur_dmg := int(round(float(p["damage"])))
	var nxt_dmg := int(round(float(p["damage"]) * 1.18))
	var cur_mag := int(round(float(p.get("magic_power", 1.0)) * 100.0))
	var nxt_mag := int(round((float(p.get("magic_power", 1.0)) + 0.22) * 100.0))
	var cur_arm := int(round(float(p["armor"]) * 100.0))
	var nxt_arm := int(round(minf(0.75, float(p["armor"]) + 0.08) * 100.0))
	var cur_hp := int(round(float(p["max_hp"])))
	var nxt_hp := cur_hp + 25
	return [
		{"title": "FURIE", "icon": "sword", "col": Color("#ff9b7a"), "desc": "+18% ATQ • +10% vit.", "stat": "ATQ %d → %d" % [cur_dmg, nxt_dmg]},
		{"title": "MAITRISE", "icon": "star", "col": Color("#b89bff"), "desc": "+22% sorts • +25% Ulti", "stat": "PUI %d%% → %d%%" % [cur_mag, nxt_mag]},
		{"title": "BASTION", "icon": "shield", "col": Color("#8ee0a0"), "desc": "+8% arm. +25 PV • O ecr.", "stat": "%d%%/%d → %d%%/%d" % [cur_arm, cur_hp, nxt_arm, nxt_hp]},
	]


static func draw_hud(canvas: CanvasItem, game: Node2D, view_size: Vector2) -> void:
	var t := float(game.game_time)
	var party_pos: Vector2 = game._party_center()
	var biome: String = game.world_gen.get_biome(party_pos)
	var binfo: Dictionary = WorldGen.BIOME_INFO[biome]

	# 1. Compact Top-Center World Info Pill
	var bar_w := minf(540.0, view_size.x - 650.0)
	bar_w = maxf(380.0, bar_w)
	var top_r := Rect2((view_size.x - bar_w) * 0.5, 10.0, bar_w, 52.0)
	DrawUtils.draw_panel(canvas, top_r, Color(0.06, 0.08, 0.09, 0.9), Color("#a68a4c"), 10, 2, 5)
	var lvl_txt := "CHAPITRE %d • %s" % [int(game.current_chapter), binfo["name"]]
	DrawUtils.draw_shadow_text(canvas, Vector2(top_r.position.x + 12, top_r.position.y + 20), lvl_txt, HORIZONTAL_ALIGNMENT_LEFT, bar_w * 0.68, 12, binfo["accent"])
	DrawUtils.draw_shadow_text(canvas, Vector2(top_r.position.x, top_r.position.y + 20), "%02d:%02d  •  Reliquaires: %d" % [int(t) / 60, int(t) % 60, int(game.reliquaries_collected)], HORIZONTAL_ALIGNMENT_RIGHT, bar_w - 12, 11, Color("#ffe06b"))
	if not game.active_event.is_empty():
		var ev_left: int = game.active_event.get("enemy_count", 0)
		DrawUtils.draw_shadow_text(canvas, Vector2(top_r.position.x + 12, top_r.position.y + 40), "EVENEMENT : %s (%d restants)" % [str(game.active_event["title"]), ev_left], HORIZONTAL_ALIGNMENT_CENTER, bar_w - 24, 11, Color("#ffcf6b"))
	else:
		var obj_txt := "Avancez vers l'Est -> Valombre -> Cour du Chateau !"
		if int(game.current_chapter) == 2:
			if not bool(game.puzzle_state.get("solved", false)):
				obj_txt = "Galerie Nord -> Salle des Sceaux (%d/%d plaques)" % [int(game.puzzle_state.get("pressed", 0)), int(game.puzzle_state.get("required", 1))]
			elif not bool(game.ch2_varkor_defeated):
				obj_txt = "Pont des Douves -> Battez Maitre-Chien Varkor !"
			elif str(game.moving_cart.get("state", "arrived")) != "arrived":
				obj_txt = "Remparts Sud -> Traversez le Viaduc en chariot !"
			else:
				obj_txt = "Montee Royale -> Salle du Trone !"
		DrawUtils.draw_shadow_text(canvas, Vector2(top_r.position.x + 12, top_r.position.y + 40), obj_txt, HORIZONTAL_ALIGNMENT_CENTER, bar_w - 24, 10, Color("#cfe0d2"))

	# Discreet FPS badge beside top-center bar (useful on Raspberry Pi / Batocera)
	var fps := int(Engine.get_frames_per_second())
	var fps_col := Color("#7dff8c") if fps >= 55 else (Color("#ffe06b") if fps >= 35 else Color("#ff6b6b"))
	DrawUtils.draw_pill(canvas, Rect2(top_r.end.x + 8.0, 12.0, 56.0, 20.0), "%d FPS" % fps, Color(0.06, 0.08, 0.09, 0.85), fps_col.darkened(0.2), fps_col, 9, 6)

	# 2. Boss Health Bar(s) + WoW Cast Bar right beneath the top-center bar
	var boss_list: Array[Dictionary] = []
	for enemy in game.enemies:
		if bool(enemy.get("boss", false)) and float(enemy["hp"]) > 0.0:
			boss_list.append(enemy)
	for bi in range(mini(2, boss_list.size())):
		var enemy: Dictionary = boss_list[bi]
		var bw := minf(480.0, view_size.x * 0.45)
		var bx := (view_size.x - bw) * 0.5
		var by := 68.0 + float(bi) * 44.0
		var pr := Rect2(bx - 12, by, bw + 24, 38)
		DrawUtils.draw_panel(canvas, pr, Color(0.08, 0.05, 0.06, 0.92), Color("#b5434c"), 8, 2, 5)
		DrawUtils.draw_shadow_text(canvas, Vector2(bx, by + 16), str(enemy["name"]).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, bw - 80, 11, Color("#ffd8b8"))
		DrawUtils.draw_shadow_text(canvas, Vector2(bx, by + 16), "%d/%d" % [maxi(0, int(enemy["hp"])), int(enemy["max_hp"])], HORIZONTAL_ALIGNMENT_RIGHT, bw, 10, Color("#ffb8b0"))
		var max_hp := maxf(1.0, float(enemy["max_hp"]))
		DrawUtils.draw_bar(canvas, Rect2(bx, by + 22, bw, 10), clampf(float(enemy["hp"]) / max_hp, 0.0, 1.0), Color("#cc3544"), Color(0.12, 0.06, 0.07, 0.95), Color(0.55, 0.32, 0.32, 0.9), 4, clampf(float(enemy.get("display_hp", float(enemy["hp"]))) / max_hp, 0.0, 1.0), Color("#ffcf87"), 0.0, 5)
		var cast_name := str(enemy.get("wow_cast_name", ""))
		var cast_t := float(enemy.get("wow_cast_timer", 0.0))
		if not cast_name.is_empty() and cast_t > 0.0:
			var cast_max := maxf(0.1, float(enemy.get("wow_cast_max", 1.0)))
			var c_prog := clampf(1.0 - cast_t / cast_max, 0.0, 1.0)
			var cy := by + 42.0 + float(maxi(0, boss_list.size() - 1 - bi)) * 44.0
			var cr := Rect2(bx + 24, cy, bw - 48, 22)
			DrawUtils.draw_panel(canvas, cr, Color(0.12, 0.07, 0.03, 0.95), Color("#ffe06b"), 6, 2, 4)
			DrawUtils.draw_bar(canvas, Rect2(cr.position.x + 3, cr.position.y + 3, cr.size.x - 6, cr.size.y - 6), c_prog, Color("#ffad33"), Color(0.16, 0.10, 0.04, 0.9), Color(0.6, 0.45, 0.18, 0.8), 4)
			DrawUtils.draw_shadow_text(canvas, Vector2(cr.position.x, cr.position.y + 15.5), "⚡ %s" % cast_name, HORIZONTAL_ALIGNMENT_CENTER, cr.size.x, 11, Color("#fff8d6"))

	# 3. 4-Corner Player HUD Cards (each player in their own signature color!)
	var card_w := 304.0
	var card_h := 124.0
	var pad := 12.0
	var corners := [
		Rect2(pad, pad, card_w, card_h),                                          # J1 Top-Left
		Rect2(view_size.x - card_w - pad, pad, card_w, card_h),                   # J2 Top-Right
		Rect2(pad, view_size.y - card_h - pad, card_w, card_h),                   # J3 Bottom-Left
		Rect2(view_size.x - card_w - pad, view_size.y - card_h - pad, card_w, card_h), # J4 Bottom-Right
	]
	for i in range(mini(game.players.size(), 4)):
		_draw_corner_player_card(canvas, game, game.players[i], i, corners[i], t)

	# 4. Off-screen directional indicator arrow
	_draw_objective_indicator(canvas, game, view_size, t)

	# 4b. Auto-save confirmation toast (with disk icon)
	if float(game.save_toast_timer) > 0.0:
		var sf := clampf(float(game.save_toast_timer) / 0.45, 0.0, 1.0)
		var sw_toast := 278.0
		var tr := Rect2((view_size.x - sw_toast) * 0.5, 114.0, sw_toast, 36.0)
		DrawUtils.draw_panel(canvas, tr, Color(0.06, 0.14, 0.09, 0.92 * sf), Color(0.45, 0.9, 0.55, sf), 10, 2, 5)
		DrawUtils.draw_icon(canvas, "disk", Vector2(tr.position.x + 22.0, tr.get_center().y), 18.0, Color(0.45, 0.9, 0.55, sf))
		DrawUtils.draw_shadow_text(canvas, Vector2(tr.position.x + 38.0, tr.position.y + 23.0), str(game.save_toast_text), HORIZONTAL_ALIGNMENT_LEFT, sw_toast - 46.0, 13, Color(0.92, 1.0, 0.92, sf))

	# 5. Story Dialogue: BIG centered blocking box vs compact non-blocking bark
	if not game.story_current.is_empty():
		var sc: Dictionary = game.story_current
		var is_blocking := bool(sc.get("blocking", true))
		var full_txt := str(sc.get("text", ""))
		var shown := full_txt.substr(0, mini(full_txt.length(), int(game.story_chars)))
		if is_blocking:
			canvas.draw_rect(Rect2(Vector2.ZERO, view_size), Color(0.01, 0.02, 0.04, 0.56))
			var sw := clampf(view_size.x - 220.0, 520.0, 760.0)
			var sh := 196.0
			var sr := Rect2((view_size.x - sw) * 0.5, (view_size.y - sh) * 0.5, sw, sh)
			DrawUtils.draw_panel(canvas, sr, Color(0.06, 0.08, 0.10, 0.96), Color("#f2d479"), 16, 3, 14)
			DrawUtils.draw_ornate_corner(canvas, sr.position + Vector2(10, 10), Vector2(1, 1), 16.0, Color("#ffe885"))
			DrawUtils.draw_ornate_corner(canvas, Vector2(sr.end.x - 10, sr.position.y + 10), Vector2(-1, 1), 16.0, Color("#ffe885"))
			DrawUtils.draw_ornate_corner(canvas, Vector2(sr.position.x + 10, sr.end.y - 10), Vector2(1, -1), 16.0, Color("#ffe885"))
			DrawUtils.draw_ornate_corner(canvas, sr.end - Vector2(10, 10), Vector2(-1, -1), 16.0, Color("#ffe885"))

			var av_idx := clampi(int(sc.get("avatar", 1)), 1, 12)
			var av_tex: Texture2D = SpriteBank.get_avatar_tex(av_idx)
			var av_center := Vector2(sr.position.x + 82.0, sr.get_center().y)
			canvas.draw_circle(av_center, 54.0, Color(0.04, 0.05, 0.07, 0.96))
			canvas.draw_arc(av_center, 54.0, 0.0, TAU, 32, Color("#f2d479"), 3.0)
			if av_tex != null:
				canvas.draw_texture_rect(av_tex, Rect2(av_center.x - 48.0, av_center.y - 48.0, 96.0, 96.0), false, Color.WHITE)

			var tx0 := sr.position.x + 158.0
			var tw0 := sw - 184.0
			DrawUtils.draw_pill(canvas, Rect2(tx0, sr.position.y + 22.0, 210.0, 28.0), str(sc.get("speaker", "Guide")), Color(0.20, 0.14, 0.05, 0.96), Color("#f2d479"), Color("#fff3bf"), 14, 9)
			var q_left: int = game.story_queue.size()
			if q_left > 0:
				DrawUtils.draw_pill(canvas, Rect2(sr.end.x - 86.0, sr.position.y + 24.0, 62.0, 22.0), "+%d" % q_left, Color(0.10, 0.12, 0.15, 0.92), Color("#7a8a99"), Color("#e2ebf2"), 11, 8)
			var wrapped := _wrap_text(shown, maxi(26, int(tw0 / 10.6)))
			for li in range(mini(3, wrapped.size())):
				DrawUtils.draw_shadow_text(canvas, Vector2(tx0 + 4.0, sr.position.y + 84.0 + float(li) * 28.0), wrapped[li], HORIZONTAL_ALIGNMENT_LEFT, tw0, 20, Color("#fff8e6"))
			var done_typing := shown.length() >= full_txt.length()
			var cont_lbl := "Suite ▶" if (done_typing and q_left > 0) else ("Fermer" if done_typing else "Continuer")
			var hx := sr.end.x - 246.0
			var hy := sr.end.y - 26.0
			if done_typing and int(t * 4.0) % 2 == 0:
				DrawUtils.draw_gamepad_button(canvas, Vector2(hx, hy), 10.5, "X", Color("#4e9bff"))
			else:
				DrawUtils.draw_gamepad_button(canvas, Vector2(hx, hy), 10.5, "X", Color("#3b82d6"))
			DrawUtils.draw_shadow_text(canvas, Vector2(hx + 16.0, hy + 4.5), cont_lbl, HORIZONTAL_ALIGNMENT_LEFT, 96.0, 13, Color("#fff7dc"))
			DrawUtils.draw_gamepad_button(canvas, Vector2(hx + 122.0, hy), 10.5, "△", Color("#e0a83b"))
			DrawUtils.draw_shadow_text(canvas, Vector2(hx + 138.0, hy + 4.5), "Passer", HORIZONTAL_ALIGNMENT_LEFT, 80.0, 13, Color("#e8efe6"))
		else:
			var sw := minf(560.0, view_size.x - 650.0)
			sw = maxf(390.0, sw)
			var sh := 96.0
			var sr := Rect2((view_size.x - sw) * 0.5, view_size.y - sh - 12.0, sw, sh)
			DrawUtils.draw_panel(canvas, sr, Color(0.06, 0.08, 0.10, 0.52), Color(0.95, 0.82, 0.45, 0.65), 12, 1, 4)
			var av_idx := clampi(int(sc.get("avatar", 1)), 1, 12)
			var av_tex: Texture2D = SpriteBank.get_avatar_tex(av_idx)
			var av_center := Vector2(sr.position.x + 48.0, sr.position.y + sh * 0.5)
			canvas.draw_circle(av_center, 31.0, Color(0.06, 0.08, 0.10, 0.55))
			if av_tex != null:
				canvas.draw_texture_rect(av_tex, Rect2(av_center.x - 28.0, av_center.y - 28.0, 56.0, 56.0), false, Color(1, 1, 1, 0.92))
			DrawUtils.draw_pill(canvas, Rect2(sr.position.x + 92, sr.position.y + 12, 160, 20), str(sc.get("speaker", "Guide")), Color(0.14, 0.11, 0.06, 0.68), Color(0.92, 0.76, 0.38, 0.80), Color("#fff3bf"), 10, 6)
			DrawUtils.draw_shadow_text(canvas, Vector2(sr.position.x + 94, sr.position.y + 56), shown, HORIZONTAL_ALIGNMENT_LEFT, sw - 118, 15, Color("#fff8e6"), Color(0, 0, 0, 0.85), Vector2(1.0, 1.5))
	elif float(game.notification_time) > 0.0:
		var fade := clampf(float(game.notification_time) / 0.35, 0.0, 1.0)
		var msg_w := minf(400.0, view_size.x - 650.0)
		msg_w = maxf(260.0, msg_w)
		var msg_r := Rect2((view_size.x - msg_w) * 0.5, view_size.y - 52.0, msg_w, 32.0)
		DrawUtils.draw_panel(canvas, msg_r, Color(0.07, 0.09, 0.09, 0.55 * fade), Color(0.85, 0.72, 0.4, fade), 8, 1, 4)
		DrawUtils.draw_shadow_text(canvas, Vector2(msg_r.position.x, msg_r.position.y + 21), str(game.notification_text), HORIZONTAL_ALIGNMENT_CENTER, msg_w, 13, Color(0.98, 0.9, 0.65, fade))

	# Full party wipe overlay before restarting the chapter
	if float(game.wipe_timer) > 0.0:
		canvas.draw_rect(Rect2(Vector2.ZERO, view_size), Color(0.18, 0.02, 0.02, 0.72))
		var wr := Rect2(view_size.x * 0.5 - 290.0, view_size.y * 0.5 - 82.0, 580.0, 164.0)
		DrawUtils.draw_panel(canvas, wr, Color(0.14, 0.04, 0.05, 0.96), Color("#ff5e5e"), 16, 3, 12)
		DrawUtils.draw_shadow_text(canvas, Vector2(wr.position.x, wr.position.y + 66.0), "TOUS LES HEROS SONT TOMBES", HORIZONTAL_ALIGNMENT_CENTER, wr.size.x, 28, Color("#ffd6d6"))
		var wipe_msg := "Retour au debut du chapitre dans %.1fs..." % float(game.wipe_timer)
		if not game.active_checkpoint.is_empty():
			wipe_msg = "Retour au checkpoint (%s) dans %.1fs..." % [str(game.active_checkpoint.get("name", "Checkpoint")), float(game.wipe_timer)]
		DrawUtils.draw_shadow_text(canvas, Vector2(wr.position.x, wr.position.y + 108.0), wipe_msg, HORIZONTAL_ALIGNMENT_CENTER, wr.size.x, 16, Color("#ffae9c"))

	# In-game cinematic letterbox bars & subtitle overlay
	var lb := float(game.cinematic_letterbox)
	if lb > 0.01:
		var bh := 68.0 * lb
		canvas.draw_rect(Rect2(0.0, 0.0, view_size.x, bh), Color(0.02, 0.02, 0.04, 0.96))
		canvas.draw_rect(Rect2(0.0, view_size.y - bh, view_size.x, bh), Color(0.02, 0.02, 0.04, 0.96))
		if bool(game.cinematic_active) and not str(game.cinematic_caption_text).is_empty():
			var spk := str(game.cinematic_caption_speaker)
			var txt := str(game.cinematic_caption_text)
			if not spk.is_empty():
				DrawUtils.draw_pill(canvas, Rect2(44.0, view_size.y - bh - 30.0, 220.0, 26.0), spk, Color(0.14, 0.10, 0.04, 0.96), Color("#ffe06b"), Color("#fff6c2"), 12, 8)
			DrawUtils.draw_shadow_text(canvas, Vector2(44.0, view_size.y - bh + 40.0), txt, HORIZONTAL_ALIGNMENT_CENTER, view_size.x - 190.0, 18, Color("#fff8e6"))
			DrawUtils.draw_gamepad_button(canvas, Vector2(view_size.x - 118.0, view_size.y - bh + 34.0), 11.0, "△", Color("#e0a83b"))
			DrawUtils.draw_shadow_text(canvas, Vector2(view_size.x - 100.0, view_size.y - bh + 39.0), "Passer", HORIZONTAL_ALIGNMENT_LEFT, 80.0, 13, Color("#e8efe6"))


static func _draw_corner_player_card(canvas: CanvasItem, game: Node2D, p: Dictionary, index: int, rect: Rect2, t: float) -> void:
	var pcol: Color = PLAYER_COLORS[clampi(index, 0, 3)]
	var class_id := int(p["class_id"])
	var cdata: Dictionary = game.CLASSES[class_id]
	var cc: Color = cdata["color"]
	var is_downed := bool(p.get("downed", false)) or float(p.get("respawn_time", 0.0)) > 0.0
	var stun_t := float(p.get("stun_time", 0.0))
	var pending_pts := int(p.get("upgrade_choices", 0))
	var poison_t := float(p.get("poison_time", 0.0))
	var burn_t := float(p.get("burn_time", 0.0))
	var border := pcol if not is_downed else Color("#ff5e5e")
	if pending_pts > 0 and not is_downed:
		border = Color("#ffe06b") if int(t * 5.0) % 2 == 0 else pcol
	DrawUtils.draw_panel(canvas, rect, Color(0.06, 0.08, 0.09, 0.92), border, 10, 3 if pending_pts > 0 else 2, 8 if pending_pts > 0 else 6)
	# Signature player color header accent strip
	canvas.draw_rect(Rect2(rect.position.x + 8, rect.position.y + 2, rect.size.x - 16, 3), pcol)

	# Portrait + Level badge
	var p_center := rect.position + Vector2(30, 36)
	canvas.draw_circle(p_center, 22.0, Color(0.04, 0.05, 0.06, 0.95))
	canvas.draw_arc(p_center, 22.0, 0.0, TAU, 24, pcol, 2.0)
	EntityRenderer.draw_hero_sprite(canvas, p_center + Vector2(0, 3), class_id, cc, Vector2.RIGHT, 0.0, 0.0, float(p.get("hurt_flash", 0.0)), t, 0.78, float(p.get("guard_time", 0.0)) > 0.0, float(p.get("buff_time", 0.0)) > 0.0, true)
	DrawUtils.draw_pill(canvas, Rect2(p_center + Vector2(8, 8), Vector2(22, 16)), str(p["level"]), Color(0.18, 0.14, 0.06, 0.95), pcol, Color("#fff8d6"), 10, 6)

	var cx := rect.position.x + 60.0
	var cw := rect.size.x - 70.0
	DrawUtils.draw_shadow_text(canvas, Vector2(cx, rect.position.y + 20), "J%d • %s" % [index + 1, cdata["name"]], HORIZONTAL_ALIGNMENT_LEFT, cw - 68, 13, pcol.lightened(0.28))

	# Active spell / status / upgrade pill (top right of card)
	var spell_lbl := str(p.get("active_spell_label", ""))
	var spell_t := float(p.get("active_spell_time", 0.0))
	if pending_pts > 0:
		DrawUtils.draw_pill(canvas, Rect2(rect.end.x - 86, rect.position.y + 7, 78, 16), "+%d PT ★" % pending_pts, Color(0.28, 0.19, 0.04, 0.96), Color("#ffe06b"), Color("#fff6c2"), 9, 5)
	elif float(p.get("stealth_time", 0.0)) > 0.0:
		DrawUtils.draw_pill(canvas, Rect2(rect.end.x - 82, rect.position.y + 7, 74, 15), "Furtif %.1fs" % float(p["stealth_time"]), Color(0.2, 0.09, 0.3), Color("#cf88ff"), Color("#f5d9ff"), 9, 4)
	elif spell_t > 0.0 and not spell_lbl.is_empty():
		DrawUtils.draw_pill(canvas, Rect2(rect.end.x - 82, rect.position.y + 7, 74, 15), "%s %.1f" % [spell_lbl, spell_t], Color(0.22, 0.18, 0.08), pcol, Color("#fff2c2"), 9, 4)
	elif is_downed:
		var rp := float(p.get("revive_progress", 0.0))
		var rlbl := "REAN. %d%%" % int(round(rp * 20.0)) if rp > 0.05 else "A TERRE !"
		DrawUtils.draw_pill(canvas, Rect2(rect.end.x - 82, rect.position.y + 7, 74, 15), rlbl, Color(0.32, 0.08, 0.08) if rp <= 0.05 else Color(0.08, 0.28, 0.12), Color("#ff6b6b") if rp <= 0.05 else Color("#7dff8c"), Color("#fff0d9"), 9, 4)
	elif stun_t > 0.0:
		DrawUtils.draw_pill(canvas, Rect2(rect.end.x - 80, rect.position.y + 7, 72, 15), "ETOURDI", Color(0.30, 0.24, 0.04), Color("#ffe066"), Color("#fff6b8"), 9, 4)
	elif poison_t > 0.0:
		DrawUtils.draw_pill(canvas, Rect2(rect.end.x - 80, rect.position.y + 7, 72, 15), "POISON", Color(0.08, 0.26, 0.09), Color("#5cff63"), Color("#b8ffba"), 9, 4)
	elif burn_t > 0.0:
		DrawUtils.draw_pill(canvas, Rect2(rect.end.x - 80, rect.position.y + 7, 72, 15), "BRULE", Color(0.30, 0.10, 0.04), Color("#ff8a33"), Color("#ffd4a8"), 9, 4)

	# HP Bar (+ damage lag + shield)
	var max_hp := maxf(1.0, float(p["max_hp"]))
	DrawUtils.draw_bar(canvas, Rect2(cx, rect.position.y + 24, cw, 13), clampf(float(p["hp"]) / max_hp, 0.0, 1.0), Color("#5fd16b"), Color(0.1, 0.08, 0.08, 0.94), Color(0.32, 0.3, 0.28, 0.85), 4, clampf(float(p.get("display_hp", float(p["hp"]))) / max_hp, 0.0, 1.0), Color("#ffd97a"), clampf(float(p.get("shield", 0.0)) / max_hp, 0.0, 1.0))
	DrawUtils.draw_shadow_text(canvas, Vector2(cx + 2, rect.position.y + 34), "%d/%d" % [maxi(0, int(p["hp"])), int(max_hp)], HORIZONTAL_ALIGNMENT_CENTER, cw - 4, 9, Color.WHITE)

	# BIG full-width Ulti Charge Bar (zero time cooldown — glows gold at 100%!)
	var is_kb: bool = int(p["device"]) == game.KEYBOARD_DEVICE
	var cur_res := float(p.get("resource", 0.0))
	var max_res := maxf(1.0, float(p["max_resource"]))
	var ulti_ratio := clampf(cur_res / max_res, 0.0, 1.0)
	var ulti_full := ulti_ratio >= 0.999
	var u_flash := int(t * 6.0) % 2 == 0
	var ulti_col := (Color("#ffe06b") if u_flash else Color("#fff6b8")) if ulti_full else Color("#35a7ff")
	var ulti_border := (Color("#fff6b8") if u_flash else Color("#ffe06b")) if ulti_full else Color("#6ec5ff")
	var ulti_bar_r := Rect2(cx, rect.position.y + 40, cw, 16)
	DrawUtils.draw_bar(canvas, ulti_bar_r, ulti_ratio, ulti_col, Color(0.06, 0.08, 0.13, 0.96), ulti_border, 5)
	var u_key_lbl := "R" if is_kb else "△"
	var u_bar_txt := ("★ ULTI PRET ! [%s] ★" % u_key_lbl) if ulti_full else ("ULTI  %d%%" % int(floor(cur_res)))
	var u_txt_col := Color("#2c1b00") if ulti_full else Color.WHITE
	var u_shd_col := Color(1.0, 0.96, 0.72, 0.65) if ulti_full else Color(0, 0, 0, 0.9)
	DrawUtils.draw_shadow_text(canvas, Vector2(cx + 2, rect.position.y + 52), u_bar_txt, HORIZONTAL_ALIGNMENT_CENTER, cw - 4, 11, u_txt_col, u_shd_col, Vector2(1.0, 1.0))

	# Slim XP Bar underneath Ulti gauge
	DrawUtils.draw_bar(canvas, Rect2(cx, rect.position.y + 59, cw, 5), clampf(float(p["xp"]) / maxf(1.0, float(p["next_xp"])), 0.0, 1.0), Color("#e8c85a"), Color(0.1, 0.09, 0.06, 0.94), Color(0.35, 0.32, 0.22, 0.8), 2)

	# Stat chips: ATQ / PUI / ARM%
	var target_hint := "Hors combat: Ameliorer" if pending_pts > 0 else ("Q/Tab: Cible  •  H: Potion" if is_kb else "L1/L2: Cible  •  R2: Potion")
	var stats_txt := "ATQ %d  •  PUI %.0f%%  •  ARM %d%%" % [int(round(float(p["damage"]))), float(p.get("magic_power", 1.0)) * 100.0, int(round(float(p["armor"]) * 100.0))]
	DrawUtils.draw_shadow_text(canvas, Vector2(cx, rect.position.y + 74), stats_txt, HORIZONTAL_ALIGNMENT_LEFT, cw * 0.56, 9, Color("#cfd8ce"))
	DrawUtils.draw_shadow_text(canvas, Vector2(cx, rect.position.y + 74), target_hint, HORIZONTAL_ALIGNMENT_RIGHT, cw, 8, Color("#ffe885") if pending_pts > 0 else Color("#e8d49a"))

	# 3-Button Ability Bar: Attaque, Speciale (CD), Ulti (Jauge 100% — NO time CD!) + Dash & Potion
	var ay := rect.position.y + 82.0
	var ah := 34.0
	var slot_w := 74.0
	var slots := [
		{"key": "ESP" if is_kb else "X", "slot": "attack", "name": "Attaq.", "cd": float(p.get("attack_cd", 0.0)), "max": float(p.get("attack_speed", 0.42)), "cost": 0.0, "col": cc},
		{"key": "E" if is_kb else "□", "slot": "special", "name": str(cdata["special_name"]).left(6), "cd": float(p.get("special_cd", 0.0)), "max": float(cdata["special_cd"]), "cost": 0.0, "col": Color("#8fd8ff")},
		{"key": u_key_lbl, "slot": "ulti", "name": "PRET !", "cd": 0.0, "max": 1.0, "cost": float(cdata.get("ulti_cost", 100.0)), "col": Color("#ffe06b")},
	]
	for si in range(slots.size()):
		var sl: Dictionary = slots[si]
		var sr := Rect2(rect.position.x + 8 + float(si) * (slot_w + 4), ay, slot_w, ah)
		var cd := float(sl["cd"])
		var charging_ulti := si == 2 and cur_res < float(sl["cost"])
		var on_cd := si == 1 and cd > 0.05
		var ready := not on_cd and not charging_ulti
		var scol: Color = sl["col"]
		var u_pulse := si == 2 and ready and u_flash
		DrawUtils.draw_panel(canvas, sr, (Color(0.28, 0.22, 0.06, 0.96) if u_pulse else Color(0.11, 0.14, 0.15, 0.94)) if ready else Color(0.07, 0.08, 0.09, 0.94), (Color("#fff6b8") if u_pulse else scol) if ready else Color(0.3, 0.32, 0.34, 0.7), 6, 2 if (si == 2 and ready) else 1, 0)
		var ic_rect := Rect2(sr.position.x + 4.0, sr.position.y + 4.0, 26.0, 26.0)
		var ic_tex := SpriteBank.get_class_skill_icon(class_id, str(sl["slot"]), not ready)
		if ic_tex != null:
			canvas.draw_texture_rect(ic_tex, ic_rect, false, Color(0.75, 0.78, 0.85, 0.8) if not ready else Color.WHITE)
		else:
			DrawUtils.draw_icon(canvas, str(cdata.get("role_icon", "star")), ic_rect.get_center(), 18.0, scol if ready else Color("#6e7a82"))
		if on_cd:
			var sweep := clampf(cd / maxf(0.1, float(sl["max"])), 0.0, 1.0)
			canvas.draw_rect(Rect2(ic_rect.position.x, ic_rect.position.y, ic_rect.size.x, ic_rect.size.y * sweep), Color(0, 0, 0, 0.58))
		elif charging_ulti:
			var u_sweep := clampf(1.0 - cur_res / maxf(1.0, float(sl["cost"])), 0.0, 1.0)
			canvas.draw_rect(Rect2(ic_rect.position.x, ic_rect.position.y, ic_rect.size.x, ic_rect.size.y * u_sweep), Color(0, 0, 0, 0.55))
		DrawUtils.draw_shadow_text(canvas, Vector2(sr.position.x + 33.0, sr.position.y + 13.0), "[%s]" % sl["key"], HORIZONTAL_ALIGNMENT_LEFT, 39.0, 8, scol.lightened(0.2) if ready else Color("#7e8a92"))
		var lbl := "%.1fs" % cd if on_cd else (("%d%%" % int(floor(cur_res))) if charging_ulti else str(sl["name"]))
		DrawUtils.draw_shadow_text(canvas, Vector2(sr.position.x + 32.0, sr.position.y + 27.0), lbl, HORIZONTAL_ALIGNMENT_CENTER, 40.0, 8, Color("#fff8c2") if (si == 2 and ready) else (Color.WHITE if ready else (Color("#8cc8ff") if charging_ulti else Color("#ffd0a8"))))

	# Compact Dash & Potion badges with pixel-art icons
	var dash_r := Rect2(rect.end.x - 58, ay, 24, ah)
	var pot_r := Rect2(rect.end.x - 31, ay, 23, ah)
	var dash_cd := float(p.get("dash_cd", 0.0))
	var pot_cd := float(p.get("potion_cd", 0.0))
	var dash_ready := dash_cd <= 0.05
	var pot_ready := pot_cd <= 0.05
	DrawUtils.draw_panel(canvas, dash_r, Color(0.08, 0.12, 0.15, 0.92), Color("#6eb4e8") if dash_ready else Color("#3c444a"), 5, 1, 0)
	var dash_tex := SpriteBank.get_class_skill_icon(class_id, "dash", not dash_ready)
	if dash_tex != null:
		canvas.draw_texture_rect(dash_tex, Rect2(dash_r.get_center() - Vector2(10, 10), Vector2(20, 20)), false, Color.WHITE if dash_ready else Color(0.7, 0.72, 0.78, 0.75))
	else:
		DrawUtils.draw_icon(canvas, "boot", dash_r.get_center(), 13.0, Color("#8ce0ff") if dash_ready else Color("#6e7a82"))
	if not dash_ready:
		DrawUtils.draw_shadow_text(canvas, Vector2(dash_r.position.x, dash_r.end.y - 3), "%.0f" % ceilf(dash_cd), HORIZONTAL_ALIGNMENT_CENTER, dash_r.size.x, 8, Color("#ffd8a8"))
	DrawUtils.draw_panel(canvas, pot_r, Color(0.08, 0.14, 0.1, 0.92), Color("#68cc73") if pot_ready else Color("#3c444a"), 5, 1, 0)
	var pot_tex := SpriteBank.get_class_skill_icon(class_id, "potion", not pot_ready)
	if pot_tex != null:
		canvas.draw_texture_rect(pot_tex, Rect2(pot_r.get_center() - Vector2(10, 10), Vector2(20, 20)), false, Color.WHITE if pot_ready else Color(0.7, 0.72, 0.78, 0.75))
	else:
		DrawUtils.draw_icon(canvas, "potion", pot_r.get_center(), 13.0, Color("#73e084") if pot_ready else Color("#6e7a82"))
	if not pot_ready:
		DrawUtils.draw_shadow_text(canvas, Vector2(pot_r.position.x, pot_r.end.y - 3), "%.0f" % ceilf(pot_cd), HORIZONTAL_ALIGNMENT_CENTER, pot_r.size.x, 8, Color("#ffd8a8"))


static func _draw_objective_indicator(canvas: CanvasItem, game: Node2D, view_size: Vector2, t: float) -> void:
	var party_pos: Vector2 = game._party_center()
	var target := Vector2.ZERO
	var has_target := false
	var arrow_color := Color("#f4d35e")

	if not game.dungeon_drops.is_empty():
		var first_key = game.dungeon_drops.keys()[0]
		target = game.dungeon_drops[first_key]
		has_target = true
		arrow_color = Color("#ffe06b")
	elif not game.active_event.is_empty():
		target = game.active_event["pos"]
		has_target = true
		arrow_color = Color("#ff9c42")
	elif game.boss_spawned and not game.boss_defeated:
		for enemy in game.enemies:
			if bool(enemy["boss"]):
				target = enemy["pos"]
				has_target = true
				arrow_color = Color("#ff6f61")
				break
	if not has_target:
		if not game.chapter_exit_portal.is_empty():
			target = game.chapter_exit_portal["pos"]
			has_target = true
			arrow_color = Color("#6be0ff")
		elif int(game.current_chapter) == 2:
			var T := 64.0
			if not bool(game.puzzle_state.get("solved", false)):
				target = Vector2(40.0 * T, 7.5 * T)
				arrow_color = Color("#6be0ff")
			elif not bool(game.ch2_varkor_defeated):
				target = Vector2(76.0 * T, 8.2 * T)
				arrow_color = Color("#ffb86b")
			elif str(game.moving_cart.get("state", "arrived")) != "arrived":
				target = Vector2(game.moving_cart.get("pos", Vector2(85.5 * T, 33.0 * T)))
				arrow_color = Color("#ffd06b")
			else:
				target = Vector2(130.0 * T, 6.5 * T)
				arrow_color = Color("#ff6e6e")
			has_target = true
		else:
			var nearest_d: Dictionary = game.world_gen.find_nearest_dungeon(party_pos, game.cleared_dungeons)
			if not nearest_d.is_empty():
				target = nearest_d["gate"]
				has_target = true
				arrow_color = WorldGen.BIOME_INFO[str(nearest_d.get("biome", "plains"))]["accent"]
	if not has_target:
		return

	var sp: Vector2 = game._screen(target)
	if sp.x > 80 and sp.x < view_size.x - 80 and sp.y > 130 and sp.y < view_size.y - 130:
		return
	var center := view_size * 0.5
	var dir := (sp - center).normalized()
	var margin_x := view_size.x * 0.5 - 46.0
	var margin_y := view_size.y * 0.5 - 132.0
	var tx := INF if absf(dir.x) < 0.001 else margin_x / absf(dir.x)
	var ty := INF if absf(dir.y) < 0.001 else margin_y / absf(dir.y)
	var edge_pos := center + dir * minf(tx, ty)
	var pulse := 1.0 + sin(t * 5.0) * 0.14
	canvas.draw_set_transform(edge_pos, dir.angle(), Vector2(pulse, pulse))
	var pts := PackedVector2Array([Vector2(14, 0), Vector2(-10, -9), Vector2(-5, 0), Vector2(-10, 9)])
	canvas.draw_colored_polygon(pts, arrow_color)
	canvas.draw_polyline(pts + PackedVector2Array([pts[0]]), Color("#1c1710"), 1.6)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
