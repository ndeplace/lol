extends RefCounted

# Short, cute, very visual 4-slide storybook intro using existing packs.

const DrawUtils = preload("res://scripts/draw_utils.gd")
const EntityRenderer = preload("res://scripts/entity_renderer.gd")
const SpriteBank = preload("res://scripts/sprite_bank.gd")

const PLAYER_COLORS := [
	Color("#4ea8ff"), # J1
	Color("#ff6b6b"), # J2
	Color("#6be07d"), # J3
	Color("#f5c84c"), # J4
]

const INTRO_SLIDES := [
	{
		"title": "La Paix de Valombre",
		"speaker": "Conte",
		"avatar": 1,
		"text": "Au coeur de la vallee, le petit village de Valombre vivait en paix sous la lumiere du Reliquaire d'Or...",
	},
	{
		"title": "Le Vol du Reliquaire !",
		"speaker": "Alerte !",
		"avatar": 5,
		"text": "Mais une nuit, le Capitaine Noir et ses gobelins filous ont vole le Reliquaire et pris le chateau !",
	},
	{
		"title": "L'Appel des Heros",
		"speaker": "Ancien Mael",
		"avatar": 1,
		"text": "L'Ancien Mael appelle a l'aide... L'equipe <TEAM> repond present !",
	},
	{
		"title": "En Route pour l'Aventure !",
		"speaker": "Chapitre 1",
		"avatar": 2,
		"text": "En avant, heros ! Retrouvez le Reliquaire et liberez Valombre !",
	},
]


static func get_slide_text(slide_idx: int, team_name: String) -> String:
	var clamped := clampi(slide_idx, 0, INTRO_SLIDES.size() - 1)
	var raw := str(INTRO_SLIDES[clamped]["text"])
	return raw.replace("<TEAM>", team_name)


static func draw_intro(canvas: CanvasItem, game: Node2D, view_size: Vector2) -> void:
	var slide := clampi(int(game.intro_slide), 0, INTRO_SLIDES.size() - 1)
	var st := float(game.intro_slide_time)
	var team_name := str(game.active_save_name)

	match slide:
		0: _draw_slide_peace(canvas, view_size, st)
		1: _draw_slide_raid(canvas, view_size, st)
		2: _draw_slide_heroes(canvas, game, view_size, st, team_name)
		_: _draw_slide_map(canvas, game, view_size, st, team_name)

	# Subtle vignette frame for storybook feel
	DrawUtils.draw_panel_outline(canvas, Rect2(14, 14, view_size.x - 28, view_size.y - 28), Color(0.95, 0.82, 0.45, 0.35), 14, 2)

	# Top chapter ribbon
	var info: Dictionary = INTRO_SLIDES[slide]
	var top_w := minf(440.0, view_size.x - 80.0)
	var top_r := Rect2((view_size.x - top_w) * 0.5, 24.0, top_w, 42.0)
	DrawUtils.draw_panel(canvas, top_r, Color(0.06, 0.08, 0.1, 0.78), Color("#d4b15d"), 10, 2, 5)
	DrawUtils.draw_shadow_text(canvas, Vector2(top_r.position.x, top_r.position.y + 27), str(info["title"]), HORIZONTAL_ALIGNMENT_CENTER, top_w, 20, Color("#f7e3a1"))

	# Slide progress dots (top-right)
	var dots_x := view_size.x - 120.0
	for i in range(INTRO_SLIDES.size()):
		var dc := Vector2(dots_x + float(i) * 24.0, 45.0)
		var active := i == slide
		canvas.draw_circle(dc, 6.5 if active else 4.5, Color("#ffe06b") if active else Color(0.65, 0.7, 0.68, 0.5))
		if active:
			canvas.draw_arc(dc, 9.5, 0.0, TAU, 16, Color(1.0, 0.9, 0.45, 0.5), 1.5)

	# Bottom transparent storybook dialogue box
	var box_w := minf(980.0, view_size.x - 72.0)
	var box_h := 124.0
	var box_r := Rect2((view_size.x - box_w) * 0.5, view_size.y - box_h - 24.0, box_w, box_h)
	DrawUtils.draw_panel(canvas, box_r, Color(0.05, 0.07, 0.09, 0.78), Color(0.92, 0.78, 0.42, 0.85), 14, 2, 6)

	var av_center := Vector2(box_r.position.x + 62.0, box_r.position.y + box_h * 0.5)
	canvas.draw_circle(av_center, 40.0, Color(0.08, 0.1, 0.12, 0.92))
	canvas.draw_arc(av_center, 40.0, 0.0, TAU, 28, Color("#e8c85a"), 2.0)
	var av_tex := SpriteBank.get_avatar_tex(int(info["avatar"]))
	if av_tex != null:
		canvas.draw_texture_rect(av_tex, Rect2(av_center - Vector2(34, 34), Vector2(68, 68)), false, Color.WHITE)

	DrawUtils.draw_pill(canvas, Rect2(box_r.position.x + 120.0, box_r.position.y + 14.0, 150.0, 24.0), str(info["speaker"]), Color(0.2, 0.15, 0.07, 0.9), Color("#d9b45b"), Color("#fff0b3"), 12, 8)

	var full_text := get_slide_text(slide, team_name)
	var shown := full_text.substr(0, mini(full_text.length(), int(game.intro_chars)))
	_draw_wrapped_text(canvas, Vector2(box_r.position.x + 122.0, box_r.position.y + 62.0), shown, box_w - 150.0, 19, Color("#fff8e6"))

	# Crisp 4-button hints row at bottom right of box
	var hy := box_r.end.y - 20.0
	var hx := box_r.end.x - 310.0
	DrawUtils.draw_gamepad_button(canvas, Vector2(hx, hy), 9.0, "X", Color("#3b82d6"))
	DrawUtils.draw_shadow_text(canvas, Vector2(hx + 14, hy + 4), "Suivant" if slide < 3 else "Jouer !", HORIZONTAL_ALIGNMENT_LEFT, 70, 12, Color("#e6f0e8"))
	DrawUtils.draw_gamepad_button(canvas, Vector2(hx + 98, hy), 9.0, "O", Color("#d64b57"))
	DrawUtils.draw_shadow_text(canvas, Vector2(hx + 112, hy + 4), "Retour", HORIZONTAL_ALIGNMENT_LEFT, 60, 12, Color("#e6f0e8"))
	DrawUtils.draw_gamepad_button(canvas, Vector2(hx + 190, hy), 9.0, "△", Color("#47b872"))
	DrawUtils.draw_shadow_text(canvas, Vector2(hx + 204, hy + 4), "Passer", HORIZONTAL_ALIGNMENT_LEFT, 70, 12, Color("#e6f0e8"))


static func _draw_sky_gradient(canvas: CanvasItem, view_size: Vector2, top_c: Color, mid_c: Color, bot_c: Color) -> void:
	var bands := 14
	for i in range(bands):
		var ratio := float(i) / float(bands)
		var c := top_c.lerp(mid_c, ratio * 2.0) if ratio < 0.5 else mid_c.lerp(bot_c, (ratio - 0.5) * 2.0)
		canvas.draw_rect(Rect2(0, view_size.y * ratio, view_size.x, view_size.y / float(bands) + 2.0), c)


static func _draw_clouds(canvas: CanvasItem, view_size: Vector2, t: float, tint: Color = Color(1, 1, 1, 0.72)) -> void:
	for i in range(4):
		var ctex := SpriteBank.get_cloud_tex(i * 2)
		if ctex == null:
			continue
		var cx := fmod(float(i * 380) + t * (16.0 + float(i) * 4.0), view_size.x + 360.0) - 200.0
		var cy := 58.0 + float((i * 47) % 90)
		SpriteBank.draw_tex(canvas, ctex, Rect2(cx, cy, 240, 108), false, tint)


static func _draw_rolling_hills(canvas: CanvasItem, view_size: Vector2, ground_y: float, back_c: Color, front_c: Color) -> void:
	# Back soft hills
	var pts_back := PackedVector2Array([Vector2(0, view_size.y)])
	for x in range(0, int(view_size.x) + 60, 60):
		pts_back.append(Vector2(float(x), ground_y - 52.0 - sin(float(x) * 0.0055) * 34.0))
	pts_back.append(Vector2(view_size.x + 60, view_size.y))
	canvas.draw_colored_polygon(pts_back, back_c)
	# Foreground meadow
	var pts_front := PackedVector2Array([Vector2(0, view_size.y)])
	for x in range(0, int(view_size.x) + 60, 60):
		pts_front.append(Vector2(float(x), ground_y + sin(float(x) * 0.008 + 1.2) * 14.0))
	pts_front.append(Vector2(view_size.x + 60, view_size.y))
	canvas.draw_colored_polygon(pts_front, front_c)


static func _draw_slide_peace(canvas: CanvasItem, view_size: Vector2, t: float) -> void:
	_draw_sky_gradient(canvas, view_size, Color("#5ea9e8"), Color("#9ed4f5"), Color("#f9efc2"))
	var sun := Vector2(view_size.x * 0.78, 128.0)
	canvas.draw_circle(sun, 130.0, Color(1.0, 0.94, 0.65, 0.16))
	canvas.draw_circle(sun, 74.0, Color(1.0, 0.95, 0.70, 0.3))
	canvas.draw_circle(sun, 42.0, Color("#fff3a8"))
	_draw_clouds(canvas, view_size, t, Color(1, 1, 1, 0.85))
	var gy := view_size.y * 0.64
	_draw_rolling_hills(canvas, view_size, gy, Color("#5da86b"), Color("#78c468"))

	# Castle in distance + village houses
	var castle := SpriteBank.get_building_tex("castle", "plains")
	if castle != null:
		SpriteBank.draw_tex(canvas, castle, Rect2(view_size.x * 0.56, gy - 210, 270, 220))
	var monastery := SpriteBank.get_building_tex("monastery", "desert")
	if monastery != null:
		SpriteBank.draw_tex(canvas, monastery, Rect2(view_size.x * 0.16, gy - 150, 195, 165))
	var house1 := SpriteBank.get_building_tex("house1", "plains")
	if house1 != null:
		SpriteBank.draw_tex(canvas, house1, Rect2(view_size.x * 0.34, gy - 120, 150, 140))

	# Cute grazing sheep, cat & dog
	var sheep_sh := SpriteBank.get_sheep_sheet("grass")
	if not sheep_sh.is_empty():
		for i in range(3):
			var sp := Vector2(view_size.x * (0.13 + float(i) * 0.08) + sin(t * 0.6 + float(i)) * 8.0, gy + 36.0 + float(i % 2) * 20.0)
			SpriteBank.draw_sheet_frame(canvas, sheep_sh["tex"], sheep_sh["fw"], sheep_sh["fh"], int(t * 4.0 + i) % sheep_sh["cols"], sp, Vector2(72, 72), i % 2 == 1)
	var cat_sh := SpriteBank.get_ninja_animal_sheet("cat")
	if not cat_sh.is_empty():
		SpriteBank.draw_sheet_frame(canvas, cat_sh["tex"], cat_sh["fw"], cat_sh["fh"], int(t * 3.0) % cat_sh["cols"], Vector2(view_size.x * 0.43, gy + 36.0), Vector2(36, 36), false)
	var dog_sh := SpriteBank.get_ninja_animal_sheet("dog")
	if not dog_sh.is_empty():
		SpriteBank.draw_sheet_frame(canvas, dog_sh["tex"], dog_sh["fw"], dog_sh["fh"], int(t * 4.0) % dog_sh["cols"], Vector2(view_size.x * 0.80, gy + 36.0), Vector2(38, 38), true)

	# Glowing Golden Reliquary Chest in center!
	var chest_pos := Vector2(view_size.x * 0.52, gy + 38.0 + sin(t * 2.5) * 3.0)
	var pulse := 0.78 + sin(t * 4.0) * 0.22
	canvas.draw_circle(chest_pos, 58.0 * pulse, Color(1.0, 0.9, 0.42, 0.2))
	canvas.draw_circle(chest_pos, 34.0 * pulse, Color(1.0, 0.93, 0.55, 0.3))
	var chests := SpriteBank.get_0x72_chest_frames()
	if not chests.is_empty():
		SpriteBank.draw_tex(canvas, chests[chests.size() - 1], Rect2(chest_pos - Vector2(30, 30), Vector2(60, 60)))
	for i in range(10):
		var ang := t * 1.4 + TAU * float(i) / 10.0
		var sp := chest_pos + Vector2(cos(ang), sin(ang) * 0.55) * (44.0 + sin(t * 3.0 + float(i)) * 8.0)
		canvas.draw_circle(sp, 3.0, Color("#fff5b8"))


static func _draw_slide_raid(canvas: CanvasItem, view_size: Vector2, t: float) -> void:
	_draw_sky_gradient(canvas, view_size, Color("#0d0f24"), Color("#281a3d"), Color("#4d2238"))
	var moon := Vector2(view_size.x * 0.22, 128.0)
	canvas.draw_circle(moon, 96.0, Color(0.95, 0.35, 0.38, 0.14))
	canvas.draw_circle(moon, 46.0, Color("#f2d6d0"))
	_draw_clouds(canvas, view_size, t * 1.6, Color(0.45, 0.35, 0.55, 0.65))
	var gy := view_size.y * 0.64
	_draw_rolling_hills(canvas, view_size, gy, Color("#241f36"), Color("#302c3d"))

	var castle := SpriteBank.get_building_tex("castle", "plains")
	if castle != null:
		SpriteBank.draw_tex(canvas, castle, Rect2(view_size.x * 0.54, gy - 210, 270, 220), false, Color(0.76, 0.64, 0.78))

	# Thunder strike FX over castle!
	var th := SpriteBank.get_ninja_fx_sheet("thunder")
	if not th.is_empty():
		var flash := fmod(t, 1.8)
		if flash < 0.75:
			var fi: int = int((flash / 0.75) * float(th["cols"])) % int(th["cols"])
			SpriteBank.draw_sheet_frame(canvas, th["tex"], th["fw"], th["fh"], fi, Vector2(view_size.x * 0.64, gy - 140), Vector2(110, 155), false, Color(1, 0.96, 0.75, 0.95))

	# Capitaine Noir (GiantRedSamurai)
	var boss_sh := SpriteBank.get_enemy_sheet("Capitaine Noir", true, "run", "plains")
	if not boss_sh.is_empty():
		var bp := Vector2(view_size.x * 0.66 + sin(t * 2.4) * 14.0, gy - 10.0 - absf(sin(t * 3.0)) * 12.0)
		SpriteBank.draw_sheet_frame(canvas, boss_sh["tex"], boss_sh["fw"], boss_sh["fh"], int(t * 8.0) % boss_sh["cols"], bp, Vector2(168, 168), true, Color.WHITE)

	# Goblins running off carrying the Reliquary chest!
	var goblin_frames := SpriteBank.get_0x72_frames("goblin", "run")
	var carry_x := view_size.x * 0.44 + fmod(t * 48.0, 120.0) - 40.0
	if not goblin_frames.is_empty():
		for i in range(4):
			var gp := Vector2(carry_x - float(i) * 58.0, gy + 36.0 - absf(sin(t * 10.0 + float(i))) * 10.0)
			SpriteBank.draw_tex(canvas, goblin_frames[int(t * 10.0 + i) % goblin_frames.size()], Rect2(gp - Vector2(28, 32), Vector2(56, 56)), false)
	var chests := SpriteBank.get_0x72_chest_frames()
	if not chests.is_empty():
		SpriteBank.draw_tex(canvas, chests[0], Rect2(Vector2(carry_x - 32.0, gy + 4.0 - absf(sin(t * 10.0)) * 8.0), Vector2(44, 44)))

	# Cute fleeing sheep on the left
	var sheep_sh := SpriteBank.get_sheep_sheet("move")
	if not sheep_sh.is_empty():
		for i in range(2):
			var sx := view_size.x * 0.16 - fmod(t * 32.0 + float(i) * 60.0, 90.0)
			SpriteBank.draw_sheet_frame(canvas, sheep_sh["tex"], sheep_sh["fw"], sheep_sh["fh"], int(t * 10.0 + i) % sheep_sh["cols"], Vector2(sx + 60.0, gy + 42.0 + float(i) * 18.0), Vector2(68, 68), true)


static func _draw_slide_heroes(canvas: CanvasItem, game: Node2D, view_size: Vector2, t: float, team_name: String) -> void:
	_draw_sky_gradient(canvas, view_size, Color("#3e5d8f"), Color("#d48a78"), Color("#f7d588"))
	var sun := Vector2(view_size.x * 0.5, view_size.y * 0.58)
	canvas.draw_circle(sun, 180.0, Color(1.0, 0.85, 0.45, 0.22))
	canvas.draw_circle(sun, 95.0, Color(1.0, 0.92, 0.65, 0.35))
	_draw_clouds(canvas, view_size, t, Color(1.0, 0.92, 0.82, 0.78))
	var gy := view_size.y * 0.65
	_draw_rolling_hills(canvas, view_size, gy, Color("#568f5c"), Color("#6cb562"))

	var house1 := SpriteBank.get_building_tex("house1", "plains")
	if house1 != null:
		SpriteBank.draw_tex(canvas, house1, Rect2(view_size.x * 0.08, gy - 125, 160, 145))

	# Ancien Mael waving on left
	var mael_sh := SpriteBank.get_npc_sheet(2, "idle")
	if not mael_sh.is_empty():
		SpriteBank.draw_sheet_frame(canvas, mael_sh["tex"], mael_sh["fw"], mael_sh["fh"], int(t * 6.0) % mael_sh["cols"], Vector2(view_size.x * 0.23, gy + 18.0), Vector2(104, 104), false)

	# Actual chosen team heroes marching proudly!
	var heroes := _get_intro_hero_ids(game)
	var count := maxi(1, heroes.size())
	var spacing := minf(135.0, 480.0 / float(count))
	var start_x := view_size.x * 0.56 - float(count - 1) * spacing * 0.5
	for i in range(count):
		var cid: int = heroes[i]
		var cdata: Dictionary = game.CLASSES[cid]
		var pcol: Color = PLAYER_COLORS[clampi(i, 0, 3)]
		var hp := Vector2(start_x + float(i) * spacing, gy + 24.0)
		canvas.draw_arc(hp + Vector2(0, 18), 32.0, 0.0, TAU, 24, Color(pcol.r, pcol.g, pcol.b, 0.65), 3.0)
		EntityRenderer.draw_hero_sprite(canvas, hp, cid, cdata["color"], Vector2.RIGHT, t * 10.0, 0.0, 0.0, t, 1.38, false, true, false, true)
		DrawUtils.draw_pill(canvas, Rect2(hp.x - 32.0, hp.y - 68.0, 64.0, 20.0), "J%d" % (i + 1), pcol.darkened(0.55), pcol, Color.WHITE, 11, 8)

	# Floating golden Team banner
	var ban_w := 260.0
	var ban_r := Rect2(view_size.x * 0.56 - ban_w * 0.5, 118.0 + sin(t * 2.2) * 4.0, ban_w, 46.0)
	DrawUtils.draw_panel(canvas, ban_r, Color(0.14, 0.11, 0.06, 0.88), Color("#f2d479"), 12, 2, 6)
	DrawUtils.draw_shadow_text(canvas, Vector2(ban_r.position.x, ban_r.position.y + 30), "EQUIPE  %s" % team_name, HORIZONTAL_ALIGNMENT_CENTER, ban_w, 22, Color("#ffe885"))


static func _draw_slide_map(canvas: CanvasItem, game: Node2D, view_size: Vector2, t: float, team_name: String) -> void:
	_draw_sky_gradient(canvas, view_size, Color("#1a2936"), Color("#29453e"), Color("#3e5938"))
	var map_r := Rect2(view_size.x * 0.12, 92.0, view_size.x * 0.76, view_size.y * 0.56)
	DrawUtils.draw_panel(canvas, map_r, Color(0.84, 0.75, 0.56, 0.94), Color("#8f6736"), 16, 4, 8)
	DrawUtils.draw_panel_outline(canvas, map_r.grow(-8), Color(0.46, 0.31, 0.16, 0.55), 12, 2)

	# Dotted golden adventure trail
	var p1 := map_r.position + Vector2(map_r.size.x * 0.15, map_r.size.y * 0.62)
	var p2 := map_r.position + Vector2(map_r.size.x * 0.48, map_r.size.y * 0.42)
	var p3 := map_r.position + Vector2(map_r.size.x * 0.83, map_r.size.y * 0.54)
	for s in range(18):
		var u := float(s) / 18.0
		var dot_p := p1.lerp(p2, u) if s < 9 else p2.lerp(p3, (float(s - 9) / 9.0))
		var pulse := 1.0 if fmod(t * 6.0 - float(s) * 0.35, 3.0) < 1.2 else 0.45
		canvas.draw_circle(dot_p, 5.5, Color(0.95, 0.68, 0.18, pulse))

	# Landmarks on parchment
	var h1 := SpriteBank.get_building_tex("house1", "plains")
	if h1 != null:
		SpriteBank.draw_tex(canvas, h1, Rect2(p1 - Vector2(46, 78), Vector2(92, 86)))
	var mon := SpriteBank.get_building_tex("monastery", "desert")
	if mon != null:
		SpriteBank.draw_tex(canvas, mon, Rect2(p2 - Vector2(56, 86), Vector2(112, 98)))
	var cas := SpriteBank.get_building_tex("castle", "plains")
	if cas != null:
		SpriteBank.draw_tex(canvas, cas, Rect2(p3 - Vector2(78, 102), Vector2(156, 126)))

	DrawUtils.draw_shadow_text(canvas, Vector2(p1.x - 65, p1.y + 34), "Depart", HORIZONTAL_ALIGNMENT_CENTER, 130, 14, Color("#3a2815"), Color(1, 1, 1, 0.3))
	DrawUtils.draw_shadow_text(canvas, Vector2(p2.x - 65, p2.y + 34), "Valombre", HORIZONTAL_ALIGNMENT_CENTER, 130, 14, Color("#3a2815"), Color(1, 1, 1, 0.3))
	DrawUtils.draw_shadow_text(canvas, Vector2(p3.x - 65, p3.y + 42), "Chateau", HORIZONTAL_ALIGNMENT_CENTER, 130, 14, Color("#5c1d1d"), Color(1, 1, 1, 0.3))

	# Heroes posed on left & Boss on right
	var heroes := _get_intro_hero_ids(game)
	for i in range(heroes.size()):
		var cid: int = heroes[i]
		var cdata: Dictionary = game.CLASSES[cid]
		var hp := p1 + Vector2(float(i % 2) * 34.0 - 16.0, float(i / 2) * 28.0 - 6.0)
		EntityRenderer.draw_hero_sprite(canvas, hp, cid, cdata["color"], Vector2.RIGHT, 0.0, 0.0, 0.0, t, 0.92, false, false, false, false)

	var boss_sh := SpriteBank.get_enemy_sheet("Capitaine Noir", true, "idle", "plains")
	if not boss_sh.is_empty():
		SpriteBank.draw_sheet_frame(canvas, boss_sh["tex"], boss_sh["fw"], boss_sh["fh"], int(t * 6.0) % boss_sh["cols"], p3 + Vector2(-42, 4), Vector2(96, 96), true)

	# Chapter 1 crest banner
	var crest_w := 490.0
	var crest_r := Rect2((view_size.x - crest_w) * 0.5, map_r.position.y + 18.0, crest_w, 50.0)
	DrawUtils.draw_panel(canvas, crest_r, Color(0.16, 0.11, 0.06, 0.92), Color("#e8c85a"), 12, 2, 5)
	DrawUtils.draw_shadow_text(canvas, Vector2(crest_r.position.x, crest_r.position.y + 32), "CHAPITRE 1 : LA ROUTE DE VALOMBRE  •  %s" % team_name, HORIZONTAL_ALIGNMENT_CENTER, crest_w, 17, Color("#ffe885"))


static func _get_intro_hero_ids(game: Node2D) -> Array[int]:
	var ids: Array[int] = []
	if not game.players.is_empty():
		for p in game.players:
			ids.append(int(p["class_id"]))
	else:
		for i in range(mini(int(game.selected_player_count), game.hero_cursors.size())):
			ids.append(int(game.hero_cursors[i]))
	return ids


static func _draw_wrapped_text(canvas: CanvasItem, start: Vector2, text: String, max_width: float, font_size: int, color: Color) -> void:
	var font: Font = ThemeDB.fallback_font
	var words := text.split(" ")
	var line := ""
	var y := start.y
	for w in words:
		var candidate := w if line.is_empty() else (line + " " + w)
		if font.get_string_size(candidate, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > max_width and not line.is_empty():
			DrawUtils.draw_shadow_text(canvas, Vector2(start.x, y), line, HORIZONTAL_ALIGNMENT_LEFT, max_width, font_size, color)
			y += float(font_size) * 1.32
			line = w
		else:
			line = candidate
	if not line.is_empty():
		DrawUtils.draw_shadow_text(canvas, Vector2(start.x, y), line, HORIZONTAL_ALIGNMENT_LEFT, max_width, font_size, color)
