extends RefCounted

const DrawUtils = preload("res://scripts/draw_utils.gd")
const SpriteBank = preload("res://scripts/sprite_bank.gd")

# Tiny Swords animated sprites (with automatic procedural fallback) for all 9 hero classes and 4 enemy types.


static func draw_hero_sprite(
	canvas: CanvasItem,
	pos: Vector2,
	class_id: int,
	class_color: Color,
	facing: Vector2,
	walk_phase: float,
	attack_anim: float,
	hurt_flash: float,
	time: float,
	scale_factor: float = 1.0,
	is_guarding: bool = false,
	is_buffed: bool = false,
	is_portrait: bool = false,
	is_moving: bool = false,
	is_dimmed: bool = false,
	status_tint: Color = Color.WHITE
) -> void:
	var dir := facing if facing.length_squared() > 0.001 else Vector2.RIGHT
	var flip_b := dir.x < -0.15

	# Try animated Tiny Swords spritesheet first!
	var anim_state := "idle"
	if is_guarding and not is_portrait:
		anim_state = "guard"
	elif attack_anim > 0.05 and not is_portrait:
		anim_state = "attack"
	elif is_moving and not is_portrait:
		anim_state = "run"
	var sheet := SpriteBank.get_hero_sheet(class_id, anim_state)
	if not sheet.is_empty():
		var tex: Texture2D = sheet["tex"]
		var cols: int = sheet["cols"]
		var frame_idx := 0
		if anim_state == "attack":
			frame_idx = int((1.0 - clampf(attack_anim, 0.0, 1.0)) * float(cols))
		elif anim_state == "run":
			frame_idx = int(time * 10.0) % cols
		else:
			frame_idx = int(time * 6.0 + float(class_id) * 0.7) % cols

		if not is_portrait:
			_draw_ellipse(canvas, pos + Vector2(0, 12.0 * scale_factor), 16.0 * scale_factor, 6.5 * scale_factor, Color(0, 0, 0, 0.34))
		if is_buffed and not is_portrait:
			var pulse := 1.0 + sin(time * 8.0) * 0.09
			canvas.draw_arc(pos + Vector2(0, 6.0 * scale_factor), 24.0 * scale_factor * pulse, 0.0, TAU, 24, Color(1.0, 0.88, 0.35, 0.75), 2.5 * scale_factor)

		var mod: Color = sheet["tint"]
		if is_dimmed:
			mod = Color(0.38, 0.38, 0.42, 0.68)
		elif hurt_flash > 0.25:
			mod = Color(1.0, 0.55, 0.55, class_color.a)
		else:
			mod.a = class_color.a
		if not is_dimmed and status_tint != Color.WHITE:
			mod = Color(mod.r * status_tint.r, mod.g * status_tint.g, mod.b * status_tint.b, mod.a)
		var p_mult := 0.58 if is_portrait else 1.0
		var dsize := Vector2(float(sheet["dest"]), float(sheet["dest"])) * scale_factor * p_mult
		var y_off := (float(sheet["y_off"]) * p_mult) * scale_factor
		var lunge := (sin(attack_anim * PI) * 6.0 * scale_factor) if (not is_portrait and attack_anim > 0.0) else 0.0
		var draw_pos := pos + Vector2(0, y_off) + dir.normalized() * lunge
		SpriteBank.draw_sheet_frame(canvas, tex, int(sheet["fw"]), int(sheet["fh"]), frame_idx, draw_pos, dsize, flip_b, mod)
		return

	# Procedural fallback if asset missing
	var flip_x := -1.0 if flip_b else 1.0
	var bob := sin(walk_phase) * 2.2 * scale_factor
	if is_portrait:
		bob = sin(time * 2.8 + float(class_id) * 0.7) * 1.4 * scale_factor
	var p_lunge := sin(attack_anim * PI) * 7.0 * scale_factor * (0.0 if is_portrait else 1.0)
	var lunge_vec := Vector2.ZERO if is_portrait else dir.normalized() * p_lunge
	var body_center := pos + Vector2(0, -2.0 * scale_factor + bob) + lunge_vec
	var tint := Color.WHITE if hurt_flash > 0.25 else class_color
	if is_dimmed:
		tint = Color(0.38, 0.38, 0.42, 0.72)
	elif status_tint != Color.WHITE:
		tint = Color(tint.r * status_tint.r, tint.g * status_tint.g, tint.b * status_tint.b, tint.a)

	# Soft ground shadow
	if not is_portrait:
		_draw_ellipse(canvas, pos + Vector2(0, 12.0 * scale_factor), 15.0 * scale_factor, 6.0 * scale_factor, Color(0, 0, 0, 0.34))

	# Buff golden aura ring behind hero
	if is_buffed and not is_portrait:
		var pulse := 1.0 + sin(time * 8.0) * 0.09
		canvas.draw_arc(pos + Vector2(0, 6.0 * scale_factor), 22.0 * scale_factor * pulse, 0.0, TAU, 24, Color(1.0, 0.88, 0.35, 0.7), 2.2 * scale_factor)

	# Stepping feet
	var step := sin(walk_phase) * 4.5 * scale_factor if not is_portrait else 0.0
	var boot_color := Color("#3a2b22") if hurt_flash <= 0.25 else Color("#ffd2c2")
	canvas.draw_circle(pos + Vector2(-5.5 * scale_factor + step, 10.5 * scale_factor) + lunge_vec * 0.3, 3.8 * scale_factor, boot_color)
	canvas.draw_circle(pos + Vector2(5.5 * scale_factor - step, 10.5 * scale_factor) + lunge_vec * 0.3, 3.8 * scale_factor, boot_color)

	# Flowing cape / cloak behind torso
	var cape_sway := sin(time * 4.5 + walk_phase * 0.6) * 3.5 * scale_factor
	var cape_color := tint.darkened(0.32)
	if class_id == 3:
		cape_color = Color("#d8c88c") if hurt_flash <= 0.25 else Color.WHITE
	elif class_id == 6:
		cape_color = Color("#8f2f2b") if hurt_flash <= 0.25 else Color.WHITE
	elif class_id == 7:
		cape_color = Color("#d9c26f") if hurt_flash <= 0.25 else Color.WHITE
	var cape_pts := PackedVector2Array([
		body_center + Vector2(-7.0 * flip_x * scale_factor, -6.0 * scale_factor),
		body_center + Vector2(-1.0 * flip_x * scale_factor, -6.0 * scale_factor),
		body_center + Vector2((-4.0 * flip_x + cape_sway * 0.2) * scale_factor, 12.0 * scale_factor),
		body_center + Vector2((-12.0 * flip_x + cape_sway * 0.4) * scale_factor, 11.0 * scale_factor),
	])
	if class_id in [0, 1, 2, 3, 5, 6, 7]:
		canvas.draw_colored_polygon(cape_pts, cape_color)

	# Torso silhouette
	var torso_w := 17.0 * scale_factor
	var torso_h := 16.0 * scale_factor
	if class_id in [6, 7, 8]:
		torso_w = 21.0 * scale_factor
		torso_h = 17.0 * scale_factor
	elif class_id in [2, 0]:
		torso_w = 15.5 * scale_factor
	var torso_rect := Rect2(body_center + Vector2(-torso_w * 0.5, -5.0 * scale_factor), Vector2(torso_w, torso_h))
	DrawUtils.draw_panel(canvas, torso_rect, tint, tint.darkened(0.45), int(maxf(3.0, 5.0 * scale_factor)), 1, 0)

	# Belt / chest detail
	var belt_y := torso_rect.position.y + torso_rect.size.y * 0.65
	canvas.draw_rect(Rect2(torso_rect.position.x + 1.0, belt_y, torso_rect.size.x - 2.0, 2.8 * scale_factor), Color("#4a321f"))
	canvas.draw_rect(Rect2(body_center.x - 2.2 * scale_factor, belt_y - 0.5 * scale_factor, 4.4 * scale_factor, 3.8 * scale_factor), Color("#e5c465"))

	# Shoulders / pauldrons for tanks
	if class_id in [6, 7, 8]:
		var pauldron_color := tint.lightened(0.18) if class_id != 8 else Color("#8f5d42")
		if hurt_flash > 0.25:
			pauldron_color = Color.WHITE
		canvas.draw_circle(body_center + Vector2(-torso_w * 0.5, -2.5 * scale_factor), 5.0 * scale_factor, pauldron_color)
		canvas.draw_circle(body_center + Vector2(torso_w * 0.5, -2.5 * scale_factor), 5.0 * scale_factor, pauldron_color)

	# Head
	var head_pos := body_center + Vector2(0, -10.5 * scale_factor)
	var skin_color := Color("#f2d5b3") if hurt_flash <= 0.25 else Color.WHITE
	canvas.draw_circle(head_pos, 7.2 * scale_factor, skin_color)
	canvas.draw_arc(head_pos, 7.2 * scale_factor, 0.0, TAU, 16, Color(0.18, 0.12, 0.08, 0.55), maxf(1.0, 1.1 * scale_factor))

	# Eyes facing direction
	var eye_offset := flip_x * 2.2 * scale_factor
	canvas.draw_circle(head_pos + Vector2(eye_offset - 1.6 * scale_factor, -0.5 * scale_factor), 1.15 * scale_factor, Color("#1f1a18"))
	canvas.draw_circle(head_pos + Vector2(eye_offset + 1.8 * scale_factor, -0.5 * scale_factor), 1.15 * scale_factor, Color("#1f1a18"))

	# Class-specific headgear
	_draw_hero_headgear(canvas, head_pos, class_id, tint, flip_x, scale_factor, hurt_flash > 0.25)

	# Class-specific weapon with swing animation
	var swing_angle := dir.angle()
	if is_portrait:
		swing_angle = -0.35 + sin(time * 2.2 + float(class_id)) * 0.08
	elif attack_anim > 0.0:
		swing_angle += sin(attack_anim * PI * 1.4 - 0.5) * 1.25 * flip_x
	_draw_hero_weapon(canvas, body_center + Vector2(flip_x * 7.0 * scale_factor, 2.0 * scale_factor), class_id, tint, swing_angle, scale_factor, is_guarding, time)


static func _draw_hero_headgear(
	canvas: CanvasItem,
	head_pos: Vector2,
	class_id: int,
	tint: Color,
	flip_x: float,
	s: float,
	flashing: bool
) -> void:
	match class_id:
		0: # Archer: green forest hood + feather
			var hood := PackedVector2Array([
				head_pos + Vector2(-8.2 * s, 0.5 * s),
				head_pos + Vector2(-6.0 * s, -8.5 * s),
				head_pos + Vector2(5.5 * s, -7.8 * s),
				head_pos + Vector2(8.2 * s, -1.0 * s),
				head_pos + Vector2(0, -3.5 * s),
			])
			canvas.draw_colored_polygon(hood, Color("#3a7c49") if not flashing else Color.WHITE)
			canvas.draw_line(
				head_pos + Vector2(-4.0 * flip_x * s, -6.5 * s),
				head_pos + Vector2(-9.5 * flip_x * s, -13.5 * s),
				Color("#f2c85b"),
				maxf(1.5, 2.3 * s)
			)
		1: # Mage: pointed arcane wizard hat
			var hat_color := Color("#3d54a8") if not flashing else Color.WHITE
			canvas.draw_rect(Rect2(head_pos + Vector2(-10.5 * s, -5.5 * s), Vector2(21.0 * s, 3.6 * s)), hat_color.darkened(0.15))
			var cone := PackedVector2Array([
				head_pos + Vector2(-7.8 * s, -4.8 * s),
				head_pos + Vector2(7.8 * s, -4.8 * s),
				head_pos + Vector2(-2.2 * flip_x * s, -19.5 * s),
			])
			canvas.draw_colored_polygon(cone, hat_color)
			canvas.draw_rect(Rect2(head_pos + Vector2(-6.2 * s, -6.2 * s), Vector2(12.4 * s, 2.0 * s)), Color("#f0cf67"))
		2: # Assassin: dark cowl + mask
			var cowl := PackedVector2Array([
				head_pos + Vector2(-8.0 * s, 2.0 * s),
				head_pos + Vector2(-6.5 * s, -9.0 * s),
				head_pos + Vector2(6.5 * s, -9.0 * s),
				head_pos + Vector2(8.0 * s, 2.0 * s),
				head_pos + Vector2(0, -4.0 * s),
			])
			canvas.draw_colored_polygon(cowl, Color("#40214a") if not flashing else Color.WHITE)
			canvas.draw_rect(Rect2(head_pos + Vector2(-6.5 * s, 1.8 * s), Vector2(13.0 * s, 5.2 * s)), Color("#2b1633"))
		3: # Priest: white mitre + golden halo
			canvas.draw_arc(head_pos + Vector2(0, -8.5 * s), 7.5 * s, 0.0, TAU, 20, Color("#ffe98c", 0.85), maxf(1.2, 1.8 * s))
			var mitre := PackedVector2Array([
				head_pos + Vector2(-6.5 * s, -4.2 * s),
				head_pos + Vector2(0, -13.5 * s),
				head_pos + Vector2(6.5 * s, -4.2 * s),
			])
			canvas.draw_colored_polygon(mitre, Color("#faf4dc") if not flashing else Color.WHITE)
			canvas.draw_line(head_pos + Vector2(0, -11.0 * s), head_pos + Vector2(0, -5.0 * s), Color("#d9ad3b"), maxf(1.2, 1.8 * s))
		4: # Engineer: brown leather cap + brass goggles
			canvas.draw_arc(head_pos + Vector2(0, -2.5 * s), 7.5 * s, PI, TAU, 14, Color("#6b4428"), maxf(2.0, 5.5 * s))
			var goggles_c := head_pos + Vector2(flip_x * 1.5 * s, -4.8 * s)
			canvas.draw_circle(goggles_c + Vector2(-3.0 * s, 0), 2.8 * s, Color("#c99642"))
			canvas.draw_circle(goggles_c + Vector2(-3.0 * s, 0), 1.8 * s, Color("#8ce0ff"))
			canvas.draw_circle(goggles_c + Vector2(3.0 * s, 0), 2.8 * s, Color("#c99642"))
			canvas.draw_circle(goggles_c + Vector2(3.0 * s, 0), 1.8 * s, Color("#8ce0ff"))
		5: # Druid: leafy crown + small antlers
			canvas.draw_arc(head_pos + Vector2(0, -3.5 * s), 7.4 * s, PI, TAU, 14, Color("#3a7a42"), maxf(2.0, 3.8 * s))
			canvas.draw_line(head_pos + Vector2(-5.5 * s, -5.5 * s), head_pos + Vector2(-10.0 * s, -12.8 * s), Color("#7a5534"), maxf(1.5, 2.0 * s))
			canvas.draw_line(head_pos + Vector2(-7.8 * s, -9.2 * s), head_pos + Vector2(-5.0 * s, -12.5 * s), Color("#7a5534"), maxf(1.2, 1.6 * s))
			canvas.draw_line(head_pos + Vector2(5.5 * s, -5.5 * s), head_pos + Vector2(10.0 * s, -12.8 * s), Color("#7a5534"), maxf(1.5, 2.0 * s))
			canvas.draw_line(head_pos + Vector2(7.8 * s, -9.2 * s), head_pos + Vector2(5.0 * s, -12.5 * s), Color("#7a5534"), maxf(1.2, 1.6 * s))
		6: # Warrior: steel helmet + red plume
			var helm := Color("#9ea4ab") if not flashing else Color.WHITE
			canvas.draw_rect(Rect2(head_pos + Vector2(-8.0 * s, -9.0 * s), Vector2(16.0 * s, 6.2 * s)), helm)
			canvas.draw_rect(Rect2(head_pos + Vector2(-1.4 * s, -4.5 * s), Vector2(2.8 * s, 6.2 * s)), helm.darkened(0.2))
			canvas.draw_circle(head_pos + Vector2(-1.5 * flip_x * s, -11.5 * s), 4.0 * s, Color("#c93b37"))
			canvas.draw_circle(head_pos + Vector2(-5.0 * flip_x * s, -10.5 * s), 3.2 * s, Color("#a32926"))
		7: # Paladin: golden winged helm
			var helm := Color("#d8c274") if not flashing else Color.WHITE
			canvas.draw_rect(Rect2(head_pos + Vector2(-7.8 * s, -9.0 * s), Vector2(15.6 * s, 6.2 * s)), helm)
			var lw := PackedVector2Array([head_pos + Vector2(-7.8 * s, -6.5 * s), head_pos + Vector2(-13.5 * s, -11.5 * s), head_pos + Vector2(-7.8 * s, -2.5 * s)])
			var rw := PackedVector2Array([head_pos + Vector2(7.8 * s, -6.5 * s), head_pos + Vector2(13.5 * s, -11.5 * s), head_pos + Vector2(7.8 * s, -2.5 * s)])
			canvas.draw_colored_polygon(lw, Color("#f7f1d5"))
			canvas.draw_colored_polygon(rw, Color("#f7f1d5"))
		8: # Barbarian: wild hair + horned helm
			canvas.draw_arc(head_pos + Vector2(0, -3.5 * s), 7.6 * s, PI, TAU, 12, Color("#6b3822"), maxf(2.0, 4.8 * s))
			var lhorn := PackedVector2Array([head_pos + Vector2(-6.5 * s, -6.0 * s), head_pos + Vector2(-12.5 * s, -13.0 * s), head_pos + Vector2(-3.5 * s, -8.0 * s)])
			var rhorn := PackedVector2Array([head_pos + Vector2(6.5 * s, -6.0 * s), head_pos + Vector2(12.5 * s, -13.0 * s), head_pos + Vector2(3.5 * s, -8.0 * s)])
			canvas.draw_colored_polygon(lhorn, Color("#ede5cf"))
			canvas.draw_colored_polygon(rhorn, Color("#ede5cf"))
		_:
			canvas.draw_circle(head_pos + Vector2(0, -5 * s), 4 * s, tint)


static func _draw_hero_weapon(
	canvas: CanvasItem,
	hand: Vector2,
	class_id: int,
	_tint: Color,
	angle: float,
	s: float,
	is_guarding: bool,
	time: float
) -> void:
	canvas.draw_set_transform(hand, angle, Vector2.ONE)
	match class_id:
		0: # Archer: curved bow
			canvas.draw_arc(Vector2(2.0 * s, 0), 11.0 * s, -PI * 0.48, PI * 0.48, 12, Color("#8a5d32"), maxf(1.8, 2.8 * s))
			canvas.draw_line(Vector2(2.0 * s, -10.8 * s), Vector2(2.0 * s, 10.8 * s), Color("#e6dcc6"), maxf(1.0, 1.1 * s))
		1: # Mage: arcane staff with glowing crystal
			canvas.draw_line(Vector2(-4.0 * s, 0), Vector2(17.0 * s, 0), Color("#6b4a2b"), maxf(1.8, 2.6 * s))
			var pulse := 1.0 + sin(time * 7.0) * 0.18
			canvas.draw_circle(Vector2(18.5 * s, 0), 5.2 * s * pulse, Color(0.45, 0.72, 1.0, 0.35))
			canvas.draw_circle(Vector2(18.5 * s, 0), 3.3 * s, Color("#99d4ff"))
		2: # Assassin: sleek twin blade
			var blade := PackedVector2Array([Vector2(0, -2.0 * s), Vector2(14.5 * s, 0), Vector2(0, 2.0 * s)])
			canvas.draw_colored_polygon(blade, Color("#d4cbe0"))
			canvas.draw_line(Vector2(-2.0 * s, -4.0 * s), Vector2(-2.0 * s, 4.0 * s), Color("#9d5ab0"), maxf(1.6, 2.0 * s))
		3: # Priest: golden sun mace / staff
			canvas.draw_line(Vector2(-4.0 * s, 0), Vector2(15.5 * s, 0), Color("#c29b38"), maxf(1.8, 2.5 * s))
			canvas.draw_circle(Vector2(16.5 * s, 0), 3.8 * s, Color("#fff2ab"))
			canvas.draw_line(Vector2(16.5 * s, -6.5 * s), Vector2(16.5 * s, 6.5 * s), Color("#f5d76b"), maxf(1.2, 1.8 * s))
			canvas.draw_line(Vector2(10.0 * s, 0), Vector2(23.0 * s, 0), Color("#f5d76b"), maxf(1.2, 1.8 * s))
		4: # Engineer: brass wrench
			canvas.draw_line(Vector2(-2.0 * s, 0), Vector2(13.5 * s, 0), Color("#b5b8bd"), maxf(2.0, 3.2 * s))
			canvas.draw_arc(Vector2(15.5 * s, 0), 4.0 * s, 0.65, TAU - 0.65, 10, Color("#d59a55"), maxf(1.8, 2.6 * s))
		5: # Druid: gnarled nature staff with leaf gem
			canvas.draw_line(Vector2(-4.0 * s, 0), Vector2(16.0 * s, 0), Color("#5c4028"), maxf(1.8, 2.8 * s))
			canvas.draw_circle(Vector2(17.5 * s, 0), 4.2 * s, Color("#7ae08f"))
			canvas.draw_circle(Vector2(17.5 * s, 0), 6.2 * s, Color(0.45, 0.92, 0.55, 0.28))
		6: # Warrior: broadsword + shield
			canvas.draw_rect(Rect2(0, -2.1 * s, 16.5 * s, 4.2 * s), Color("#d7dde3"))
			canvas.draw_line(Vector2(0, -5.5 * s), Vector2(0, 5.5 * s), Color("#d6ab45"), maxf(1.6, 2.3 * s))
			if is_guarding:
				DrawUtils.draw_icon(canvas, "shield", Vector2(11.0 * s, 0), 14.0 * s, Color("#a9dfff"))
		7: # Paladin: warhammer
			canvas.draw_line(Vector2(-3.0 * s, 0), Vector2(15.0 * s, 0), Color("#7a542d"), maxf(1.8, 2.6 * s))
			canvas.draw_rect(Rect2(12.5 * s, -6.2 * s, 6.2 * s, 12.4 * s), Color("#f0d87d"))
			if is_guarding:
				DrawUtils.draw_icon(canvas, "shield", Vector2(12.0 * s, 0), 14.0 * s, Color("#fff0a8"))
		8: # Barbarian: great battleaxe
			canvas.draw_line(Vector2(-4.0 * s, 0), Vector2(16.0 * s, 0), Color("#5c3d24"), maxf(2.0, 2.8 * s))
			var axe := PackedVector2Array([
				Vector2(10.5 * s, 0),
				Vector2(16.5 * s, -9.0 * s),
				Vector2(20.0 * s, -4.0 * s),
				Vector2(20.0 * s, 4.0 * s),
				Vector2(16.5 * s, 9.0 * s),
			])
			canvas.draw_colored_polygon(axe, Color("#cdd4db"))
			if is_guarding:
				DrawUtils.draw_icon(canvas, "shield", Vector2(11.0 * s, 0), 13.0 * s, Color("#ffb39e"))
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func draw_player(canvas: CanvasItem, player: Dictionary, screen_pos: Vector2, class_data: Dictionary, time: float) -> void:
	var respawn_t := float(player.get("respawn_time", 0.0))
	var class_id := int(player["class_id"])
	var color: Color = class_data["color"]

	# Dash afterimage trail
	var trail: Array = player.get("trail", [])
	for item in trail:
		if item is Dictionary:
			var t_alpha := float(item.get("alpha", 0.0))
			var t_pos: Vector2 = item.get("pos", screen_pos)
			if t_alpha > 0.01:
				var ghost_c := Color(color.r, color.g, color.b, t_alpha * 0.48)
				canvas.draw_circle(t_pos + Vector2(0, -3), 12.0, ghost_c)

	# Downed hero -> 5-second cooperative revive zone!
	if bool(player.get("downed", false)) or respawn_t > 0.0:
		var prog := clampf(float(player.get("revive_progress", 0.0)) / 5.0, 0.0, 1.0)
		var pulse := 0.55 + sin(time * 7.0) * 0.25
		canvas.draw_circle(screen_pos, 56.0, Color(0.95, 0.22, 0.22, 0.14 * pulse) if prog <= 0.01 else Color(0.32, 0.92, 0.45, 0.18))
		canvas.draw_arc(screen_pos, 56.0, 0.0, TAU, 32, Color(1.0, 0.42, 0.42, 0.72) if prog <= 0.01 else Color("#7dff8c"), 2.4)
		if prog > 0.01:
			canvas.draw_arc(screen_pos, 56.0, -PI * 0.5, -PI * 0.5 + TAU * prog, 32, Color("#fff0a8"), 5.2)
		var dead_col := Color(color.r * 0.5, color.g * 0.5, color.b * 0.5, 0.52)
		draw_hero_sprite(canvas, screen_pos + Vector2(0, 6), class_id, dead_col, Vector2.LEFT, 0.0, 0.0, 0.0, time, 0.95, false, false, false, false, true)
		var r_txt := "REAN. %.1fs" % maxf(0.0, 5.0 - float(player.get("revive_progress", 0.0))) if prog > 0.01 else "A TERRE ! (5s)"
		DrawUtils.draw_pill(canvas, Rect2(screen_pos.x - 52, screen_pos.y - 46, 104, 18), r_txt, Color(0.28, 0.06, 0.06, 0.94) if prog <= 0.01 else Color(0.08, 0.26, 0.12, 0.94), Color("#ff6b6b") if prog <= 0.01 else Color("#7dff8c"), Color("#fff5d6"), 10, 6)
		return

	var facing: Vector2 = player.get("facing", Vector2.RIGHT)
	var walk_phase := float(player.get("walk_phase", 0.0))
	var attack_anim := float(player.get("attack_anim", 0.0))
	var hurt_flash := float(player.get("hurt_flash", 0.0))
	var is_guarding := float(player.get("guard_time", 0.0)) > 0.0
	var is_buffed := float(player.get("buff_time", 0.0)) > 0.0
	var stealth_t := float(player.get("stealth_time", 0.0))
	var cast_pop := float(player.get("cast_pop", 0.0))
	var hero_scale := 1.0 + sin(clampf(cast_pop, 0.0, 1.0) * PI) * 0.28

	# Radiant power halo behind hero during Special / Ulti cast!
	if cast_pop > 0.05:
		var glow_r := 26.0 + (1.0 - cast_pop) * 18.0
		canvas.draw_circle(screen_pos + Vector2(0, -2), glow_r, Color(color.r, color.g, color.b, 0.36 * cast_pop))
		canvas.draw_arc(screen_pos + Vector2(0, -2), glow_r, 0.0, TAU, 24, Color(1.0, 1.0, 1.0, 0.55 * cast_pop), 2.5)

	# Radiant green/gold team buff halo (e.g. Druid Fureur sylvestre / Barbarian Rage)
	if is_buffed and class_id != 8:
		var bpulse := 0.92 + sin(time * 7.5) * 0.08
		canvas.draw_circle(screen_pos + Vector2(0, 2), 26.0 * bpulse, Color(0.42, 0.96, 0.56, 0.16))
		canvas.draw_arc(screen_pos + Vector2(0, 6), 24.0 * bpulse, time * 2.2, time * 2.2 + TAU * 0.82, 22, Color(0.75, 1.0, 0.58, 0.78), 2.4)
		canvas.draw_arc(screen_pos + Vector2(0, 6), 19.0 * bpulse, -time * 2.8, -time * 2.8 + TAU * 0.75, 18, Color(1.0, 0.90, 0.42, 0.65), 1.8)

	# Glowing golden ground ring when hero's Ulti gauge is 100% READY!
	if float(player.get("resource", 0.0)) >= float(player.get("max_resource", 100.0)):
		var u_pulse := 0.92 + sin(time * 7.0) * 0.08
		canvas.draw_arc(screen_pos + Vector2(0, 11), 27.0 * u_pulse, 0.0, TAU, 28, Color(1.0, 0.86, 0.28, 0.92), 3.0)
		canvas.draw_arc(screen_pos + Vector2(0, 11), 32.0 * u_pulse, time * 2.4, time * 2.4 + TAU * 0.6, 20, Color(1.0, 0.96, 0.68, 0.65), 2.0)
		var star_ph := fmod(time * 1.15, 1.0)
		DrawUtils.draw_icon(canvas, "star", screen_pos + Vector2(cos(time * 3.0) * 20.0, 6.0 - star_ph * 44.0), 10.0 * (1.0 - star_ph * 0.35), Color(1.0, 0.94, 0.48, 1.0 - star_ph))

	# Fiery Berserk flames around buffed Barbarian!
	if is_buffed and class_id == 8:
		for fi in range(5):
			var fa := time * 6.0 + TAU * float(fi) / 5.0
			var fp := screen_pos + Vector2(cos(fa) * 20.0, sin(fa) * 12.0 - fmod(time * 32.0 + float(fi) * 9.0, 22.0))
			canvas.draw_circle(fp, 5.2, Color(1.0, 0.36, 0.14, 0.72))
			canvas.draw_circle(fp + Vector2(0, -1), 2.6, Color(1.0, 0.9, 0.45, 0.85))

	var is_moving := bool(player.get("is_moving", false))
	var poison_t := float(player.get("poison_time", 0.0))
	var burn_t := float(player.get("burn_time", 0.0))
	var stun_t := float(player.get("stun_time", 0.0))
	var lvl_flash := float(player.get("level_up_flash", 0.0))
	var status_tint := Color.WHITE
	if poison_t > 0.0 and burn_t > 0.0:
		status_tint = Color(0.38, 1.0, 0.36) if int(time * 8.0) % 2 == 0 else Color(1.0, 0.58, 0.30)
	elif poison_t > 0.0:
		var gp := 0.5 + sin(time * 10.0) * 0.5
		status_tint = Color(0.38, 1.0, 0.36).lerp(Color(0.65, 1.0, 0.62), gp)
	elif burn_t > 0.0:
		var fp := 0.5 + sin(time * 16.0) * 0.5
		status_tint = Color(1.0, 0.52, 0.26).lerp(Color(1.0, 0.78, 0.38), fp)

	# Radiant golden celebration aura right after Level-Up!
	if lvl_flash > 0.0:
		var lf_alpha := clampf(lvl_flash / 0.8, 0.0, 1.0)
		var lr := 32.0 + sin(time * 8.0) * 5.0
		canvas.draw_circle(screen_pos + Vector2(0, -2), lr, Color(1.0, 0.88, 0.35, 0.24 * lf_alpha))
		canvas.draw_arc(screen_pos + Vector2(0, -2), lr, 0.0, TAU, 28, Color(1.0, 0.92, 0.48, 0.85 * lf_alpha), 3.0)
		for si in range(4):
			var sp_ph := fmod(time * 1.8 + float(si) * 0.25, 1.0)
			var sx := screen_pos.x + cos(time * 3.5 + float(si) * 1.57) * 22.0
			var sy := screen_pos.y + 8.0 - sp_ph * 52.0
			DrawUtils.draw_icon(canvas, "star", Vector2(sx, sy), 10.0 * (1.0 - sp_ph * 0.4), Color(1.0, 0.94, 0.52, (1.0 - sp_ph) * lf_alpha))

	if stealth_t > 0.0:
		# Translucent ghostly silhouette with violet mist for Assassin stealth
		var s_pulse := 0.55 + sin(time * 8.0) * 0.2
		canvas.draw_circle(screen_pos + Vector2(0, -2), 20.0 + sin(time * 6.0) * 3.0, Color(0.58, 0.25, 0.78, 0.22 * s_pulse))
		canvas.draw_arc(screen_pos + Vector2(0, -2), 22.0, time * 2.0, time * 2.0 + PI * 1.4, 20, Color(0.78, 0.45, 0.98, 0.65), 2.0)
		var ghost_col := Color(color.r, color.g, color.b, 0.38)
		draw_hero_sprite(canvas, screen_pos, class_id, ghost_col, facing, walk_phase, attack_anim, hurt_flash, time, hero_scale, false, false, false, is_moving, false, status_tint)
		DrawUtils.draw_pill(canvas, Rect2(screen_pos.x - 28, screen_pos.y - 52, 56, 15), "FURTIF", Color(0.18, 0.08, 0.28, 0.88), Color("#cf88ff"), Color("#f2d6ff"), 9, 5)
	else:
		draw_hero_sprite(canvas, screen_pos, class_id, color, facing, walk_phase, attack_anim, hurt_flash, time, hero_scale, is_guarding, is_buffed, false, is_moving, false, status_tint)

	# Poison toxic green aura + rising venom bubbles
	if poison_t > 0.0:
		canvas.draw_circle(screen_pos + Vector2(0, -2), 22.0 + sin(time * 7.0) * 2.0, Color(0.22, 0.92, 0.28, 0.16))
		canvas.draw_arc(screen_pos + Vector2(0, 10), 18.0, 0.0, TAU, 20, Color(0.32, 1.0, 0.38, 0.72), 2.0)
		for bi in range(4):
			var bph := fmod(time * 1.6 + float(bi) * 0.25, 1.0)
			var bx := screen_pos.x + sin(time * 4.0 + float(bi) * 2.0) * 15.0
			var by := screen_pos.y + 8.0 - bph * 38.0
			var br := 2.4 + sin(bph * PI) * 2.2
			canvas.draw_circle(Vector2(bx, by), br, Color(0.35, 1.0, 0.38, (1.0 - bph) * 0.9))
			canvas.draw_circle(Vector2(bx - 0.8, by - 0.8), br * 0.35, Color(0.85, 1.0, 0.85, (1.0 - bph) * 0.8))

	# Burn animated flames directly on the hero + embers
	if burn_t > 0.0:
		canvas.draw_circle(screen_pos + Vector2(0, -4), 24.0 + sin(time * 14.0) * 2.5, Color(1.0, 0.42, 0.12, 0.20))
		var fire_sheet := SpriteBank.get_fx_sheet("fire")
		if not fire_sheet.is_empty():
			var fi1 := int(time * 12.0) % int(fire_sheet["cols"])
			var fi2 := int(time * 12.0 + 3.0) % int(fire_sheet["cols"])
			SpriteBank.draw_sheet_frame(canvas, fire_sheet["tex"], int(fire_sheet["fw"]), int(fire_sheet["fh"]), fi1, screen_pos + Vector2(-9, -6), Vector2(36, 36), false, Color(1, 1, 1, 0.92))
			SpriteBank.draw_sheet_frame(canvas, fire_sheet["tex"], int(fire_sheet["fw"]), int(fire_sheet["fh"]), fi2, screen_pos + Vector2(10, -10), Vector2(34, 34), true, Color(1, 0.95, 0.8, 0.88))
		else:
			for fi in range(4):
				var fph := fmod(time * 3.0 + float(fi) * 0.25, 1.0)
				var fx := screen_pos.x + cos(float(fi) * 1.57 + time * 5.0) * 12.0
				var fy := screen_pos.y + 4.0 - fph * 28.0
				canvas.draw_circle(Vector2(fx, fy), 6.0 * (1.0 - fph * 0.5), Color(1.0, 0.42, 0.12, 1.0 - fph))
				canvas.draw_circle(Vector2(fx, fy - 1), 3.0 * (1.0 - fph * 0.5), Color(1.0, 0.92, 0.45, 1.0 - fph))
		for ei in range(3):
			var eph := fmod(time * 2.4 + float(ei) * 0.33, 1.0)
			canvas.draw_circle(screen_pos + Vector2(sin(time * 6.0 + float(ei)) * 16.0, -4.0 - eph * 42.0), 2.2, Color(1.0, 0.85, 0.32, 1.0 - eph))

	# Guard arc shield
	if is_guarding:
		var aim := facing.angle()
		canvas.draw_arc(screen_pos, 24.0, aim - 1.15, aim + 1.15, 18, Color("#a9dfff"), 3.6)
		canvas.draw_arc(screen_pos, 27.0, aim - 0.95, aim + 0.95, 16, Color(0.7, 0.92, 1.0, 0.4), 1.8)

	# Cyan shield bubble
	if float(player.get("shield", 0.0)) > 0.5:
		var s_pulse := 1.0 + sin(time * 5.0) * 0.04
		canvas.draw_circle(screen_pos + Vector2(0, -2), 23.0 * s_pulse, Color(0.45, 0.84, 1.0, 0.14))
		canvas.draw_arc(screen_pos + Vector2(0, -2), 23.0 * s_pulse, 0.0, TAU, 24, Color(0.55, 0.88, 1.0, 0.72), 1.8)

	# HoT gentle rising sparkles
	if float(player.get("hot_time", 0.0)) > 0.0:
		for i in range(3):
			var phase := fmod(time * 1.4 + float(i) * 0.33, 1.0)
			var sx := screen_pos.x + sin(time * 3.0 + float(i) * 2.1) * 14.0
			var sy := screen_pos.y + 8.0 - phase * 32.0
			canvas.draw_circle(Vector2(sx, sy), 2.3 * (1.0 - phase * 0.5), Color(0.48, 0.95, 0.62, 1.0 - phase))

	# Wound bleeding indicator
	if float(player.get("wound_time", 0.0)) > 0.0:
		var drip := fmod(time * 2.2, 1.0)
		canvas.draw_circle(screen_pos + Vector2(-8, -4 + drip * 16.0), 2.5, Color("#e03c3c", 1.0 - drip * 0.7))
		canvas.draw_circle(screen_pos + Vector2(7, -8 + fmod(drip + 0.5, 1.0) * 16.0), 2.1, Color("#e03c3c", 0.8))

	# Stun stars spinning above hero head
	if stun_t > 0.0:
		for si in range(3):
			var sa := time * 7.0 + TAU * float(si) / 3.0
			var sp_st := screen_pos + Vector2(cos(sa) * 18.0, -34.0 + sin(sa) * 5.0)
			DrawUtils.draw_icon(canvas, "star", sp_st, 10.0, Color("#ffe866"))

	# Slow ring under feet + tiny frost shards
	if float(player.get("slow_time", 0.0)) > 0.0:
		canvas.draw_arc(screen_pos + Vector2(0, 11), 18.0, 0.0, TAU, 18, Color("#73c8ff", 0.8), 2.4)
		canvas.draw_circle(screen_pos + Vector2(-12, 10), 2.8, Color("#d4f4ff"))
		canvas.draw_circle(screen_pos + Vector2(12, 10), 2.8, Color("#d4f4ff"))

	# Overhead HP bar (with trailing lag)
	var max_hp := maxf(1.0, float(player["max_hp"]))
	var hp_ratio := clampf(float(player["hp"]) / max_hp, 0.0, 1.0)
	var display_hp := float(player.get("display_hp", float(player["hp"])))
	var lag_ratio := clampf(display_hp / max_hp, 0.0, 1.0)
	var shield_ratio := clampf(float(player.get("shield", 0.0)) / max_hp, 0.0, 1.0)
	var bar_rect := Rect2(screen_pos.x - 24.0, screen_pos.y - 42.0, 48.0, 6.5)
	DrawUtils.draw_bar(canvas, bar_rect, hp_ratio, Color("#68d16e"), Color(0.08, 0.08, 0.1, 0.9), Color(0.25, 0.25, 0.28, 0.85), 3, lag_ratio, Color("#ffd97a"), shield_ratio)

	# Class name pill beneath hero
	DrawUtils.draw_shadow_text(canvas, screen_pos + Vector2(-46, 36), str(class_data["name"]), HORIZONTAL_ALIGNMENT_CENTER, 92, 11, color.lightened(0.28))

	# Level-Up celebration banner or compact pending-points badge (no mid-combat missclick prompt!)
	var pending_pts := int(player.get("upgrade_choices", 0))
	if lvl_flash > 0.0:
		var bob := sin(time * 8.0) * 3.0
		DrawUtils.draw_pill(canvas, Rect2(screen_pos.x - 74.0, screen_pos.y - 72.0 + bob, 148.0, 22.0), "★ NIVEAU %d ! ★" % int(player.get("level", 1)), Color(0.28, 0.19, 0.04, 0.95), Color("#ffe06b"), Color("#fff6c2"), 12, 8)
	elif pending_pts > 0:
		var bob := sin(time * 5.5) * 2.5
		DrawUtils.draw_pill(canvas, Rect2(screen_pos.x - 36.0, screen_pos.y - 64.0 + bob, 72.0, 17.0), "+%d PT ★" % pending_pts, Color(0.24, 0.17, 0.04, 0.92), Color("#ffe06b"), Color("#fff3b3"), 9, 6)
	elif stun_t > 0.0:
		DrawUtils.draw_pill(canvas, Rect2(screen_pos.x - 32.0, screen_pos.y - 62.0, 64.0, 15.0), "ETOURDI !", Color(0.28, 0.22, 0.04, 0.94), Color("#ffe066"), Color("#fff6b3"), 8, 5)
	elif poison_t > 0.0:
		DrawUtils.draw_pill(canvas, Rect2(screen_pos.x - 26.0, screen_pos.y - 60.0, 52.0, 14.0), "POISON", Color(0.08, 0.24, 0.09, 0.92), Color("#5cff63"), Color("#b8ffba"), 8, 5)
	elif burn_t > 0.0:
		DrawUtils.draw_pill(canvas, Rect2(screen_pos.x - 26.0, screen_pos.y - 60.0, 52.0, 14.0), "BRULE", Color(0.28, 0.10, 0.04, 0.92), Color("#ff8a33"), Color("#ffd4a8"), 8, 5)


static func draw_enemy(canvas: CanvasItem, enemy: Dictionary, screen_pos: Vector2, time: float, party_level: int = 1) -> void:
	var name := str(enemy.get("name", "Gobelin"))
	var biome := str(enemy.get("biome", "plains"))
	var is_boss := bool(enemy.get("boss", false))
	var size_mult := float(enemy.get("size_mult", 1.0))
	var facing: Vector2 = enemy.get("facing", Vector2.LEFT)
	var flip_x := -1.0 if facing.x < 0.0 else 1.0
	var walk_phase := float(enemy.get("walk_phase", 0.0))
	var attack_anim := float(enemy.get("attack_anim", 0.0))
	var hurt_flash := float(enemy.get("hurt_flash", 0.0))
	var lunge := sin(attack_anim * PI) * (10.0 if is_boss else 6.0)
	var bob := absf(sin(walk_phase)) * (4.0 if is_boss else 2.5)
	var pos := screen_pos + facing.normalized() * lunge + Vector2(0, -bob)
	var flashing := hurt_flash > 0.25
	var radius := (38.0 if is_boss else 18.0) * size_mult

	# Shadow
	_draw_ellipse(canvas, screen_pos + Vector2(0, radius * 0.72), radius * 1.25, radius * 0.44, Color(0, 0, 0, 0.36))

	# Golden COMBO target ring when provoked, slowed, or stunned!
	if float(enemy.get("taunt_time", 0.0)) > 0.0 or float(enemy.get("stun_time", 0.0)) > 0.0 or float(enemy.get("slow_time", 0.0)) > 0.0:
		var c_pulse := 0.95 + sin(time * 8.0) * 0.08
		canvas.draw_arc(screen_pos + Vector2(0, radius * 0.55), radius * 1.25 * c_pulse, 0.0, TAU, 24, Color(1.0, 0.86, 0.30, 0.78), 2.6)

	var is_moving := (bool(enemy.get("aggro_active", false)) or bool(enemy.get("is_wandering", false))) and float(enemy.get("speed", 0.0)) > 1.0
	var is_bomber := str(enemy.get("type_id", "")) == "gobelin_bombe"
	if is_bomber:
		var b_pulse := 0.5 + sin(time * 16.0) * 0.5
		canvas.draw_circle(pos, 20.0 + b_pulse * 6.0, Color(1.0, 0.34, 0.12, 0.24 + b_pulse * 0.18))
		canvas.draw_arc(pos, 18.0 + b_pulse * 4.0, 0.0, TAU, 18, Color(1.0, 0.62, 0.18, 0.72), 2.0)
	var anim_state := "attack" if attack_anim > 0.05 else ("run" if is_moving else "idle")
	var e_sheet := SpriteBank.get_enemy_sheet(name, is_boss, anim_state, biome)
	if not e_sheet.is_empty():
		var base_tint: Color = e_sheet["tint"]
		if is_bomber:
			base_tint = Color(1.0, 0.62, 0.35) if int(time * 12.0) % 2 == 0 else Color(1.0, 0.35, 0.25)
		var e_mod: Color = Color(1.0, 0.55, 0.55) if flashing else base_tint
		if e_sheet.has("frames"):
			var frames: Array = e_sheet["frames"]
			var e_idx := int(time * (9.0 if anim_state == "run" else 6.0)) % frames.size()
			var w := float(e_sheet["dest_w"]) * size_mult
			var h := float(e_sheet["dest_h"]) * size_mult
			SpriteBank.draw_tex(canvas, frames[e_idx], Rect2(pos.x - w * 0.5, pos.y + float(e_sheet["y_off"]) * size_mult - h * 0.5, w, h), flip_x < 0.0, e_mod)
		else:
			var e_tex: Texture2D = e_sheet["tex"]
			var e_cols: int = e_sheet["cols"]
			var e_idx := int((1.0 - clampf(attack_anim, 0.0, 1.0)) * float(e_cols)) if anim_state == "attack" else int(time * (9.0 if anim_state == "run" else 6.0)) % e_cols
			var e_dw := float(e_sheet.get("dest_w", e_sheet.get("dest", 96.0)))
			var e_dh := float(e_sheet.get("dest_h", e_sheet.get("dest", 96.0)))
			var e_dest := Vector2(e_dw, e_dh) * size_mult
			SpriteBank.draw_sheet_frame(canvas, e_tex, int(e_sheet["fw"]), int(e_sheet["fh"]), e_idx, pos + Vector2(0, float(e_sheet["y_off"]) * size_mult), e_dest, flip_x < 0.0, e_mod)
	elif is_boss:
		_draw_ogre_boss(canvas, pos, flip_x, walk_phase, attack_anim, flashing, time, biome)
	elif name.begins_with("Squelette"):
		_draw_skeleton(canvas, pos, flip_x, walk_phase, attack_anim, flashing, biome)
	elif name.begins_with("Loup"):
		_draw_wolf(canvas, pos, flip_x, walk_phase, flashing, biome)
	else:
		_draw_goblin(canvas, pos, flip_x, walk_phase, attack_anim, flashing, biome)

	# Rooted / slowed vine wrap
	if float(enemy.get("slow_time", 0.0)) > 0.0:
		for i in range(4):
			var a := float(i) * PI * 0.5 + 0.3
			var p1 := screen_pos + Vector2(cos(a) * radius * 0.9, radius * 0.55)
			var p2 := screen_pos + Vector2(cos(a + 0.5) * radius * 0.65, -radius * 0.1)
			canvas.draw_line(p1, p2, Color("#4ea854"), 2.8)

	# Stun stars spinning above head
	if float(enemy.get("stun_time", 0.0)) > 0.0:
		for i in range(3):
			var a := time * 6.0 + TAU * float(i) / 3.0
			var star_p := pos + Vector2(cos(a) * (radius * 0.85), -radius - 8.0 + sin(a) * 3.5)
			DrawUtils.draw_icon(canvas, "star", star_p, 8.0, Color("#ffe96b"))

	# Enemy burning flames & embers (from Mage fireball / Nova)
	if float(enemy.get("burn_time", 0.0)) > 0.0:
		canvas.draw_circle(pos + Vector2(0, -4), radius * 0.95 + sin(time * 16.0) * 2.5, Color(1.0, 0.42, 0.12, 0.22))
		var e_fire := SpriteBank.get_fx_sheet("fire")
		if not e_fire.is_empty():
			var efi := int(time * 13.0) % int(e_fire["cols"])
			SpriteBank.draw_sheet_frame(canvas, e_fire["tex"], int(e_fire["fw"]), int(e_fire["fh"]), efi, pos + Vector2(0, -6), Vector2(36.0 * size_mult, 36.0 * size_mult), false, Color(1, 1, 1, 0.9))
		else:
			for fi in range(3):
				var fph := fmod(time * 3.2 + float(fi) * 0.33, 1.0)
				var fx := pos.x + sin(time * 6.0 + float(fi) * 2.1) * (radius * 0.55)
				var fy := pos.y + 4.0 - fph * (radius * 1.4)
				canvas.draw_circle(Vector2(fx, fy), 5.0 * (1.0 - fph * 0.4), Color(1.0, 0.45, 0.12, 1.0 - fph))
				canvas.draw_circle(Vector2(fx, fy - 1), 2.5 * (1.0 - fph * 0.4), Color(1.0, 0.92, 0.45, 1.0 - fph))

	# Taunt exclamation mark
	if float(enemy.get("taunt_time", 0.0)) > 0.0:
		DrawUtils.draw_shadow_text(canvas, pos + Vector2(-8, -radius - 18), "!", HORIZONTAL_ALIGNMENT_CENTER, 16, 17, Color("#ff6859"))

	# Health bar + color-coded Level badge above every monster!
	var max_hp := maxf(1.0, float(enemy["max_hp"]))
	var hp_ratio := clampf(float(enemy["hp"]) / max_hp, 0.0, 1.0)
	var display_hp := float(enemy.get("display_hp", float(enemy["hp"])))
	var lag_ratio := clampf(display_hp / max_hp, 0.0, 1.0)
	var bar_w := 88.0 if is_boss else 42.0
	var bar_h := 7.0 if is_boss else 5.5
	var bar_y := pos.y - radius - (22.0 if is_boss else 18.0)
	var bar_rect := Rect2(pos.x - bar_w * 0.5, bar_y, bar_w, bar_h)
	var is_neutral := bool(enemy.get("neutral", false)) and not bool(enemy.get("aggro_active", false))
	var fill_c := Color("#d9c255") if is_neutral else (Color("#c73848") if is_boss else Color("#d94c4c"))
	DrawUtils.draw_bar(canvas, bar_rect, hp_ratio, fill_c, Color(0.1, 0.07, 0.07, 0.9), Color(0.35, 0.25, 0.25, 0.85), 2, lag_ratio, Color("#ffcf87"))

	# Level badge colored by relative threat vs party level
	var e_lvl := int(enemy.get("level", 1))
	var diff := e_lvl - party_level
	var lvl_col := Color("#88eb96") if diff <= -1 else (Color("#fff2b3") if diff <= 1 else (Color("#ffad5c") if diff == 2 else Color("#ff5e5e")))
	var badge_w := 38.0
	DrawUtils.draw_pill(canvas, Rect2(bar_rect.position.x - badge_w - 3.0, bar_rect.position.y - 5.0, badge_w, 15.0), "Niv.%d" % e_lvl, Color(0.08, 0.07, 0.08, 0.92), lvl_col, lvl_col, 8, 4)
	if is_bomber:
		var spark_y := pos.y - radius - 28.0 + sin(time * 24.0) * 2.0
		canvas.draw_circle(Vector2(pos.x, spark_y), 4.5, Color("#ffe066"))
		DrawUtils.draw_pill(canvas, Rect2(pos.x - 28, bar_rect.position.y - 19, 56, 13), "BOMBE!", Color(0.32, 0.08, 0.04, 0.92), Color("#ff7b33"), Color("#ffd4a8"), 8, 4)
	elif is_neutral:
		DrawUtils.draw_pill(canvas, Rect2(pos.x - 24, bar_rect.position.y - 18, 48, 13), "NEUTRE", Color(0.2, 0.17, 0.06, 0.88), Color("#ffe06b"), Color("#fff4bf"), 8, 4)

	# Bleed stacks indicator next to enemy HP bar
	var bleed_stacks := int(enemy.get("bleed_stacks", 0))
	if bleed_stacks > 0:
		var bp := Vector2(bar_rect.end.x + 12, bar_rect.get_center().y)
		DrawUtils.draw_icon(canvas, "drop", bp + Vector2(-6, 0), 10.0, Color("#e83547"))
		DrawUtils.draw_shadow_text(canvas, bp + Vector2(-1, 4), "x%d" % bleed_stacks, HORIZONTAL_ALIGNMENT_LEFT, 28, 10, Color("#ff7888"))
	if is_boss:
		DrawUtils.draw_shadow_text(canvas, pos + Vector2(-120, bar_rect.position.y - pos.y - 10), name, HORIZONTAL_ALIGNMENT_CENTER, 240, 13, Color("#ffdcb5"))


static func draw_target_ring(canvas: CanvasItem, screen_pos: Vector2, radius: float, color: Color, time: float) -> void:
	var pulse := 1.0 + sin(time * 7.0) * 0.08
	var r := radius * pulse
	var ry := r * 0.56
	# Soft glowing ground ellipse ring beneath the targeted enemy
	canvas.draw_set_transform(screen_pos + Vector2(0, radius * 0.42), 0.0, Vector2(1.0, ry / maxf(1.0, r)))
	canvas.draw_arc(Vector2.ZERO, r, 0.0, TAU, 28, Color(color.r, color.g, color.b, 0.92), 3.4)
	canvas.draw_arc(Vector2.ZERO, r + 4.0, 0.0, TAU, 28, Color(1.0, 1.0, 1.0, 0.35), 1.6)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# 4 rotating corner bracket ticks around target center
	for i in range(4):
		var a := time * 2.2 + float(i) * PI * 0.5
		var p1 := screen_pos + Vector2(cos(a), sin(a)) * (r + 5.0)
		var p2 := screen_pos + Vector2(cos(a), sin(a)) * (r + 12.0)
		canvas.draw_line(p1, p2, color.lightened(0.25), 2.8)


static func draw_npc(canvas: CanvasItem, npc: Dictionary, screen_pos: Vector2, time: float, show_bubble: bool) -> void:
	_draw_ellipse(canvas, screen_pos + Vector2(0, 12), 15.0, 6.0, Color(0, 0, 0, 0.28))
	var is_panic := bool(npc.get("panic", false))
	var moving := bool(npc.get("moving", false))
	var sheet := SpriteBank.get_npc_sheet(int(npc.get("variant", 0)), "run" if moving else "idle")
	if not sheet.is_empty():
		var fps := 13.0 if is_panic else (7.0 if moving else 5.0)
		var idx := int(time * fps + float(npc.get("variant", 0))) % int(sheet["cols"])
		var ndest := float(sheet.get("dest", 88.0))
		var ny_off := float(sheet.get("y_off", -10.0))
		var nmod := Color(1.0, 0.85, 0.85) if is_panic else Color.WHITE
		SpriteBank.draw_sheet_frame(canvas, sheet["tex"], int(sheet["fw"]), int(sheet["fh"]), idx, screen_pos + Vector2(0, ny_off), Vector2(ndest, ndest), bool(npc.get("flip_x", false)), nmod)
	else:
		canvas.draw_circle(screen_pos, 14.0, Color("#ff8a7a") if is_panic else Color("#f2d479"))
	var name_bg := Color(0.28, 0.06, 0.06, 0.92) if is_panic else Color(0.08, 0.12, 0.08, 0.85)
	var name_bd := Color("#ff6b5c") if is_panic else Color("#8de097")
	DrawUtils.draw_pill(canvas, Rect2(screen_pos.x - 50, screen_pos.y + 18, 100, 15), str(npc.get("name", "Villageois")), name_bg, name_bd, Color("#fff2eb") if is_panic else Color("#e8ffe9"), 8, 4)
	if show_bubble or is_panic:
		var line := str(npc.get("line", "Bienvenue a Valombre !"))
		if is_panic:
			line = "⚠ " + line
			var shake := Vector2(sin(time * 52.0) * 3.0, cos(time * 44.0) * 2.0)
			var bw := clampf(float(line.length()) * 7.8 + 28.0, 180.0, 380.0)
			var br := Rect2(screen_pos.x - bw * 0.5 + shake.x, screen_pos.y - 76 + shake.y, bw, 34)
			DrawUtils.draw_panel(canvas, br, Color(0.32, 0.06, 0.06, 0.96), Color("#ffad42") if int(time * 10.0) % 2 == 0 else Color("#ff4d4d"), 9, 3, 6)
			DrawUtils.draw_shadow_text(canvas, Vector2(br.position.x + 8, br.position.y + 22), line, HORIZONTAL_ALIGNMENT_CENTER, bw - 16, 13, Color("#fff5c2"))
		else:
			var bw := clampf(float(line.length()) * 6.4 + 22.0, 130.0, 290.0)
			var br := Rect2(screen_pos.x - bw * 0.5, screen_pos.y - 68, bw, 28)
			DrawUtils.draw_panel(canvas, br, Color(0.98, 0.96, 0.88, 0.96), Color("#8a6e3e"), 8, 2, 4)
			DrawUtils.draw_shadow_text(canvas, Vector2(br.position.x + 8, br.position.y + 18), line, HORIZONTAL_ALIGNMENT_CENTER, bw - 16, 10, Color("#2e2418"), Color(1, 1, 1, 0.3), Vector2(0, 0.5))


static func draw_critter(canvas: CanvasItem, critter: Dictionary, screen_pos: Vector2, time: float) -> void:
	var kind := str(critter.get("kind", "sheep"))
	match kind:
		"sheep":
			var moving := bool(critter.get("moving", false))
			var anim := "move" if moving else ("grass" if sin(time * 0.8 + float(critter.get("phase", 0.0))) > 0.3 else "idle")
			var sh := SpriteBank.get_sheep_sheet(anim)
			_draw_ellipse(canvas, screen_pos + Vector2(0, 8), 16.0, 6.0, Color(0, 0, 0, 0.22))
			if not sh.is_empty():
				var idx := int(time * 6.0 + float(critter.get("phase", 0.0)) * 3.0) % int(sh["cols"])
				SpriteBank.draw_sheet_frame(canvas, sh["tex"], int(sh["fw"]), int(sh["fh"]), idx, screen_pos + Vector2(0, -6), Vector2(68, 68), bool(critter.get("flip_x", false)), Color.WHITE)
			else:
				canvas.draw_circle(screen_pos, 11.0, Color("#f5f2e6"))
		"duck":
			var bob := sin(time * 3.0 + float(critter.get("phase", 0.0))) * 2.5
			var dtex := SpriteBank.get_duck_tex()
			if dtex != null:
				SpriteBank.draw_tex(canvas, dtex, Rect2(screen_pos.x - 16, screen_pos.y - 16 + bob, 32, 32), bool(critter.get("flip_x", false)), Color.WHITE)
			else:
				canvas.draw_circle(screen_pos + Vector2(0, bob), 7.0, Color("#ffe04d"))
		"cat", "dog":
			_draw_ellipse(canvas, screen_pos + Vector2(0, 9), 11.0, 4.5, Color(0, 0, 0, 0.24))
			var p_sheet := SpriteBank.get_ninja_animal_sheet(kind)
			if not p_sheet.is_empty():
				var p_idx := int(time * (5.0 if bool(critter.get("moving", false)) else 2.5) + float(critter.get("phase", 0.0))) % int(p_sheet["cols"])
				SpriteBank.draw_sheet_frame(canvas, p_sheet["tex"], int(p_sheet["fw"]), int(p_sheet["fh"]), p_idx, screen_pos + Vector2(0, -4), Vector2(34, 34), bool(critter.get("flip_x", false)), Color.WHITE)
			else:
				canvas.draw_circle(screen_pos, 9.0, Color("#e8b878") if kind == "dog" else Color("#9aa0a6"))
		"butterfly":
			var wing := absf(sin(time * 14.0 + float(critter.get("phase", 0.0)))) * 5.0 + 1.5
			var col: Color = critter.get("color", Color("#ffe86b"))
			canvas.draw_circle(screen_pos + Vector2(-wing * 0.7, 0), wing * 0.65, col)
			canvas.draw_circle(screen_pos + Vector2(wing * 0.7, 0), wing * 0.65, col)


static func _draw_goblin(canvas: CanvasItem, pos: Vector2, flip_x: float, walk_phase: float, attack_anim: float, flashing: bool, biome: String = "plains") -> void:
	var base_skin := Color("#6ca84c")
	var base_cloth := Color("#73492c")
	if biome == "ice":
		base_skin = Color("#6ba3b8")
		base_cloth = Color("#4d5d75")
	elif biome == "desert":
		base_skin = Color("#b09b52")
		base_cloth = Color("#8f4b32")
	elif biome == "jungle":
		base_skin = Color("#4ca657")
		base_cloth = Color("#5c442a")
	var skin := base_skin if not flashing else Color.WHITE
	var cloth := base_cloth if not flashing else Color.WHITE
	var step := sin(walk_phase) * 3.5
	canvas.draw_circle(pos + Vector2(-4 + step, 11), 3.0, Color("#402a1b"))
	canvas.draw_circle(pos + Vector2(4 - step, 11), 3.0, Color("#402a1b"))
	# Tunic body
	DrawUtils.draw_panel(canvas, Rect2(pos + Vector2(-8, -3), Vector2(16, 13)), cloth, cloth.darkened(0.4), 4, 1, 0)
	# Big ears
	canvas.draw_colored_polygon(PackedVector2Array([pos + Vector2(-7, -8), pos + Vector2(-16, -12), pos + Vector2(-7, -3)]), skin.darkened(0.12))
	canvas.draw_colored_polygon(PackedVector2Array([pos + Vector2(7, -8), pos + Vector2(16, -12), pos + Vector2(7, -3)]), skin.darkened(0.12))
	# Head
	canvas.draw_circle(pos + Vector2(0, -7), 8.2, skin)
	# Glowing yellow eyes
	canvas.draw_circle(pos + Vector2(flip_x * 2.5 - 2.2, -7.5), 1.8, Color("#ffeb5c"))
	canvas.draw_circle(pos + Vector2(flip_x * 2.5 + 2.2, -7.5), 1.8, Color("#ffeb5c"))
	# Rusty dagger
	var swing := sin(attack_anim * PI) * 1.1 * flip_x
	canvas.draw_set_transform(pos + Vector2(flip_x * 8, 2), (0.0 if flip_x > 0 else PI) + swing, Vector2.ONE)
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(0, -2), Vector2(11, 0), Vector2(0, 2)]), Color("#a8a29e"))
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func _draw_skeleton(canvas: CanvasItem, pos: Vector2, flip_x: float, walk_phase: float, attack_anim: float, flashing: bool, biome: String = "plains") -> void:
	var base_bone := Color("#e8e2d0")
	if biome == "ice":
		base_bone = Color("#d9eef7")
	elif biome == "desert":
		base_bone = Color("#e8d3a7")
	elif biome == "jungle":
		base_bone = Color("#cde0be")
	var bone := base_bone if not flashing else Color.WHITE
	var step := sin(walk_phase) * 3.5
	canvas.draw_line(pos + Vector2(-3.5, 4), pos + Vector2(-4.5 + step, 12), bone, 2.5)
	canvas.draw_line(pos + Vector2(3.5, 4), pos + Vector2(4.5 - step, 12), bone, 2.5)
	# Ribcage
	canvas.draw_rect(Rect2(pos + Vector2(-6.5, -3), Vector2(13, 10)), Color("#2b2626"))
	canvas.draw_line(pos + Vector2(-5.5, -1), pos + Vector2(5.5, -1), bone, 2.0)
	canvas.draw_line(pos + Vector2(-5.0, 2.2), pos + Vector2(5.0, 2.2), bone, 2.0)
	canvas.draw_line(pos + Vector2(-4.5, 5.4), pos + Vector2(4.5, 5.4), bone, 2.0)
	# Skull
	canvas.draw_circle(pos + Vector2(0, -8.5), 7.6, bone)
	canvas.draw_rect(Rect2(pos + Vector2(-4.2, -3.5), Vector2(8.4, 3.6)), bone)
	canvas.draw_circle(pos + Vector2(flip_x * 2.0 - 2.2, -8.2), 2.1, Color("#1f1618"))
	canvas.draw_circle(pos + Vector2(flip_x * 2.0 + 2.2, -8.2), 2.1, Color("#1f1618"))
	canvas.draw_circle(pos + Vector2(flip_x * 2.0 - 2.2, -8.2), 0.9, Color("#ff6b4a"))
	canvas.draw_circle(pos + Vector2(flip_x * 2.0 + 2.2, -8.2), 0.9, Color("#ff6b4a"))
	# Bone sword
	var swing := sin(attack_anim * PI) * 1.15 * flip_x
	canvas.draw_set_transform(pos + Vector2(flip_x * 8, 1), (0.0 if flip_x > 0 else PI) + swing, Vector2.ONE)
	canvas.draw_line(Vector2(0, 0), Vector2(15, 0), Color("#b5b8bf"), 2.8)
	canvas.draw_line(Vector2(1, -4), Vector2(1, 4), Color("#7a6855"), 2.2)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func _draw_wolf(canvas: CanvasItem, pos: Vector2, flip_x: float, walk_phase: float, flashing: bool, biome: String = "plains") -> void:
	var base_fur := Color("#787d85")
	var base_dark := Color("#4b5059")
	if biome == "ice":
		base_fur = Color("#d9e8f2")
		base_dark = Color("#8da6b8")
	elif biome == "desert":
		base_fur = Color("#c79f67")
		base_dark = Color("#8f6938")
	elif biome == "jungle":
		base_fur = Color("#4d4a46")
		base_dark = Color("#2e2b28")
	var fur := base_fur if not flashing else Color.WHITE
	var dark := base_dark if not flashing else Color.WHITE
	var step := sin(walk_phase * 1.3) * 4.0
	# Tail
	canvas.draw_line(pos + Vector2(-flip_x * 11, -1), pos + Vector2(-flip_x * 19, -6 + sin(walk_phase) * 2.5), dark, 4.0)
	# Legs
	canvas.draw_line(pos + Vector2(-7, 4), pos + Vector2(-8 + step, 12), dark, 3.0)
	canvas.draw_line(pos + Vector2(7, 4), pos + Vector2(8 - step, 12), dark, 3.0)
	# Sleek horizontal body
	_draw_ellipse(canvas, pos + Vector2(0, 1), 13.0, 7.2, fur)
	# Head & snout
	var head_p := pos + Vector2(flip_x * 11.0, -3.5)
	canvas.draw_circle(head_p, 6.5, fur.lightened(0.08))
	canvas.draw_colored_polygon(PackedVector2Array([
		head_p + Vector2(flip_x * 2, -2.5),
		head_p + Vector2(flip_x * 11.5, 0.5),
		head_p + Vector2(flip_x * 2, 3.2),
	]), dark)
	# Pointy ears
	canvas.draw_colored_polygon(PackedVector2Array([
		head_p + Vector2(-3.5, -4),
		head_p + Vector2(-2.0, -11),
		head_p + Vector2(1.5, -5),
	]), dark)
	# Glowing amber eye
	canvas.draw_circle(head_p + Vector2(flip_x * 2.4, -1.6), 1.6, Color("#ffaa33"))


static func _draw_ogre_boss(canvas: CanvasItem, pos: Vector2, flip_x: float, walk_phase: float, attack_anim: float, flashing: bool, time: float, biome: String = "plains") -> void:
	var base_skin := Color("#8a4648")
	var base_armor := Color("#453c42")
	var aura_col := Color(0.85, 0.25, 0.28, 0.45)
	if biome == "ice":
		base_skin = Color("#6b9eb8")
		base_armor = Color("#3e4d5e")
		aura_col = Color(0.45, 0.85, 1.0, 0.48)
	elif biome == "desert":
		base_skin = Color("#b57f45")
		base_armor = Color("#594228")
		aura_col = Color(1.0, 0.72, 0.25, 0.45)
	elif biome == "jungle":
		base_skin = Color("#3d7a46")
		base_armor = Color("#423626")
		aura_col = Color(0.35, 0.95, 0.48, 0.45)
	var skin := base_skin if not flashing else Color.WHITE
	var armor := base_armor if not flashing else Color.WHITE
	var step := sin(walk_phase) * 6.0
	# Subtle menacing aura beneath boss
	var pulse := 1.0 + sin(time * 3.5) * 0.06
	canvas.draw_arc(pos + Vector2(0, 18), 38.0 * pulse, 0.0, TAU, 32, aura_col, 3.0)
	# Heavy legs
	canvas.draw_rect(Rect2(pos + Vector2(-18 + step, 8), Vector2(12, 18)), skin.darkened(0.22))
	canvas.draw_rect(Rect2(pos + Vector2(6 - step, 8), Vector2(12, 18)), skin.darkened(0.22))
	# Massive torso
	DrawUtils.draw_panel(canvas, Rect2(pos + Vector2(-25, -18), Vector2(50, 34)), skin, skin.darkened(0.42), 12, 2, 0)
	# Iron belt & chest harness
	canvas.draw_rect(Rect2(pos + Vector2(-24, 5), Vector2(48, 8)), armor)
	canvas.draw_rect(Rect2(pos + Vector2(-7, 4), Vector2(14, 10)), Color("#c9a14d"))
	# Shoulders
	canvas.draw_circle(pos + Vector2(-25, -10), 11.5, armor)
	canvas.draw_circle(pos + Vector2(25, -10), 11.5, armor)
	# Spikes on pauldrons
	canvas.draw_colored_polygon(PackedVector2Array([pos + Vector2(-32, -16), pos + Vector2(-38, -28), pos + Vector2(-23, -20)]), Color("#c9c5bf"))
	canvas.draw_colored_polygon(PackedVector2Array([pos + Vector2(32, -16), pos + Vector2(38, -28), pos + Vector2(23, -20)]), Color("#c9c5bf"))
	# Horned head
	var head_p := pos + Vector2(0, -24)
	canvas.draw_circle(head_p, 15.0, skin.lightened(0.08))
	# Tusks
	canvas.draw_colored_polygon(PackedVector2Array([head_p + Vector2(-7, 6), head_p + Vector2(-11, -2), head_p + Vector2(-4, 5)]), Color("#f2ebd5"))
	canvas.draw_colored_polygon(PackedVector2Array([head_p + Vector2(7, 6), head_p + Vector2(11, -2), head_p + Vector2(4, 5)]), Color("#f2ebd5"))
	# Curved horns
	canvas.draw_colored_polygon(PackedVector2Array([head_p + Vector2(-11, -7), head_p + Vector2(-24, -22), head_p + Vector2(-5, -12)]), Color("#ded6c1"))
	canvas.draw_colored_polygon(PackedVector2Array([head_p + Vector2(11, -7), head_p + Vector2(24, -22), head_p + Vector2(5, -12)]), Color("#ded6c1"))
	# Fierce glowing eyes
	canvas.draw_circle(head_p + Vector2(flip_x * 3 - 4.5, -2.5), 2.8, Color("#ffdf4d"))
	canvas.draw_circle(head_p + Vector2(flip_x * 3 + 4.5, -2.5), 2.8, Color("#ffdf4d"))
	# Giant spiked club
	var swing := sin(attack_anim * PI) * 1.4 * flip_x
	canvas.draw_set_transform(pos + Vector2(flip_x * 26, -2), (0.2 if flip_x > 0 else PI - 0.2) + swing, Vector2.ONE)
	canvas.draw_line(Vector2(-4, 0), Vector2(28, 0), Color("#593a24"), 7.0)
	canvas.draw_circle(Vector2(27, 0), 8.5, Color("#4a3322"))
	canvas.draw_circle(Vector2(29, -6), 2.8, Color("#c7c9cf"))
	canvas.draw_circle(Vector2(34, 0), 2.8, Color("#c7c9cf"))
	canvas.draw_circle(Vector2(29, 6), 2.8, Color("#c7c9cf"))
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func draw_battle_remain(canvas: CanvasItem, rem: Dictionary, sp: Vector2, time: float) -> void:
	var age := maxf(0.0, time - float(rem.get("spawn_time", 0.0)))
	var fade := clampf(age / 0.25, 0.0, 1.0)
	var kind := str(rem.get("kind", "blood"))
	var sc := float(rem.get("scale", 1.0))
	var flip_x := bool(rem.get("flip_x", false))
	var charred := bool(rem.get("charred", false))
	var dots: Array = rem.get("dots", [])
	var cracks: Array = rem.get("cracks", [])

	match kind:
		"blood", "blood_big":
			var r := (26.0 if kind == "blood_big" else 18.0) * sc
			if charred:
				_draw_ellipse(canvas, sp + Vector2(0, 2.0), r * 1.38, r * 0.88, Color(0.08, 0.07, 0.07, 0.42 * fade))
			_draw_ellipse(canvas, sp + Vector2(0, 3.0), r * 1.18, r * 0.72, Color(0.14, 0.04, 0.05, 0.34 * fade))
			_draw_ellipse(canvas, sp, r, r * 0.60, Color(0.36, 0.06, 0.08, 0.62 * fade))
			_draw_ellipse(canvas, sp + Vector2(-2.0 * sc, -1.0 * sc), r * 0.56, r * 0.32, Color(0.22, 0.03, 0.05, 0.55 * fade))
			for dot in dots:
				var off: Vector2 = dot["off"]
				var dr := float(dot["r"])
				canvas.draw_circle(sp + off, dr, Color(0.38, 0.07, 0.09, 0.56 * fade))
		"ichor":
			var r := 19.0 * sc
			if charred:
				_draw_ellipse(canvas, sp + Vector2(0, 2.0), r * 1.32, r * 0.84, Color(0.08, 0.07, 0.08, 0.40 * fade))
			_draw_ellipse(canvas, sp, r, r * 0.60, Color(0.20, 0.14, 0.30, 0.62 * fade))
			_draw_ellipse(canvas, sp + Vector2(-2.0 * sc, -1.5 * sc), r * 0.52, r * 0.28, Color(0.30, 0.24, 0.42, 0.52 * fade))
			for dot in dots:
				var off: Vector2 = dot["off"]
				var dr := float(dot["r"])
				canvas.draw_circle(sp + off, dr, Color(0.24, 0.34, 0.32, 0.54 * fade))
		"slime":
			var r := 21.0 * sc
			_draw_ellipse(canvas, sp + Vector2(0, 2.0), r * 1.12, r * 0.68, Color(0.10, 0.36, 0.14, 0.38 * fade))
			_draw_ellipse(canvas, sp, r, r * 0.58, Color(0.18, 0.62, 0.26, 0.56 * fade))
			_draw_ellipse(canvas, sp + Vector2(-4.0 * sc, -3.0 * sc), r * 0.38, r * 0.20, Color(0.62, 0.96, 0.58, 0.48 * fade))
			for dot in dots:
				var off: Vector2 = dot["off"]
				var dr := float(dot["r"])
				canvas.draw_circle(sp + off, dr, Color(0.22, 0.72, 0.30, 0.52 * fade))
		"bones":
			_draw_ellipse(canvas, sp + Vector2(0, 2.0), 22.0 * sc, 13.0 * sc, Color(0.16, 0.14, 0.12, 0.42 * fade))
			var bone_tex := SpriteBank.get_ninja_bone_tex()
			var bone_offs: Array = rem.get("bone_offs", [])
			var bone_mod := Color(0.86, 0.84, 0.76, 0.86 * fade)
			for bi in range(bone_offs.size()):
				var boff: Vector2 = bone_offs[bi]
				if bone_tex != null:
					var bw := 12.0 * sc
					var bh := 18.0 * sc
					SpriteBank.draw_tex(canvas, bone_tex, Rect2(sp.x + boff.x - bw * 0.5, sp.y + boff.y - bh * 0.5, bw, bh), (bi % 2 == 1) != flip_x, bone_mod)
				else:
					canvas.draw_line(sp + boff + Vector2(-6.0 * sc, -2.0 * sc), sp + boff + Vector2(6.0 * sc, 2.0 * sc), bone_mod, 3.0 * sc)
			var skull_tex := SpriteBank.get_0x72_skull_tex()
			var soff: Vector2 = rem.get("skull_off", Vector2.ZERO)
			var sk_mod := Color(0.86, 0.84, 0.78, 0.88 * fade)
			if skull_tex != null:
				var sw := 20.0 * sc
				SpriteBank.draw_tex(canvas, skull_tex, Rect2(sp.x + soff.x - sw * 0.5, sp.y + soff.y - sw * 0.5, sw, sw), flip_x, sk_mod)
			else:
				canvas.draw_circle(sp + soff, 7.0 * sc, sk_mod)
		"scorch":
			var r := 24.0 * sc
			_draw_ellipse(canvas, sp, r * 1.28, r * 0.82, Color(0.08, 0.07, 0.07, 0.52 * fade))
			_draw_ellipse(canvas, sp, r * 0.76, r * 0.48, Color(0.04, 0.03, 0.04, 0.66 * fade))
			for cr in cracks:
				var cep: Vector2 = cr
				canvas.draw_line(sp, sp + cep, Color(0.06, 0.05, 0.05, 0.60 * fade), 2.0 * sc)
			if age < 6.0:
				var ember_a := clampf(1.0 - age / 6.0, 0.0, 1.0) * (0.55 + sin(time * 5.0 + sp.x * 0.05) * 0.25)
				_draw_ellipse(canvas, sp, r * 0.42, r * 0.26, Color(1.0, 0.42, 0.12, 0.30 * ember_a * fade))
		"rubble":
			_draw_ellipse(canvas, sp + Vector2(0, 2.0), 28.0 * sc, 17.0 * sc, Color(0.24, 0.22, 0.19, 0.45 * fade))
			for cr in cracks:
				var cep: Vector2 = cr
				canvas.draw_line(sp, sp + cep, Color(0.14, 0.12, 0.10, 0.58 * fade), 2.2 * sc)
			for dot in dots:
				var off: Vector2 = dot["off"]
				var dr := maxf(3.0, float(dot["r"]))
				canvas.draw_circle(sp + off, dr, Color(0.38, 0.36, 0.35, 0.76 * fade))
				canvas.draw_circle(sp + off + Vector2(-dr * 0.25, -dr * 0.25), dr * 0.48, Color(0.62, 0.60, 0.58, 0.65 * fade))
		"armored_fall":
			var r := 22.0 * sc
			_draw_ellipse(canvas, sp + Vector2(0, 2.0), r * 1.15, r * 0.70, Color(0.12, 0.08, 0.08, 0.40 * fade))
			_draw_ellipse(canvas, sp, r * 0.92, r * 0.52, Color(0.34, 0.06, 0.08, 0.58 * fade))
			# Cracked metallic plate/shield shard
			var shard_rect := Rect2(sp.x - 10.0 * sc, sp.y - 6.0 * sc, 20.0 * sc, 12.0 * sc)
			canvas.draw_rect(shard_rect, Color(0.36, 0.38, 0.42, 0.78 * fade), true)
			canvas.draw_rect(shard_rect, Color(0.62, 0.65, 0.70, 0.68 * fade), false, 1.8)
			canvas.draw_line(sp + Vector2(-6.0 * sc, -5.0 * sc), sp + Vector2(4.0 * sc, 5.0 * sc), Color(0.16, 0.16, 0.18, 0.75 * fade), 1.8)
			if bool(rem.get("has_skull", false)):
				var sk_tex := SpriteBank.get_0x72_skull_tex()
				var soff: Vector2 = rem.get("skull_off", Vector2(10.0 * sc, -2.0 * sc))
				if sk_tex != null:
					var sw := 18.0 * sc
					SpriteBank.draw_tex(canvas, sk_tex, Rect2(sp.x + soff.x - sw * 0.5, sp.y + soff.y - sw * 0.5, sw, sw), flip_x, Color(0.84, 0.82, 0.76, 0.84 * fade))
		"crate_debris":
			_draw_ellipse(canvas, sp + Vector2(0, 2.0), 22.0 * sc, 12.0 * sc, Color(0.28, 0.20, 0.12, 0.34 * fade))
			var planks: Array = rem.get("planks", [])
			for pl in planks:
				var poff: Vector2 = pl["off"]
				var psize: Vector2 = pl["size"]
				var pr := Rect2(sp + poff - psize * 0.5, psize)
				canvas.draw_rect(pr, Color(0.48, 0.32, 0.17, 0.82 * fade), true)
				canvas.draw_rect(pr, Color(0.26, 0.17, 0.09, 0.75 * fade), false, 1.2)
			for dot in dots:
				var off: Vector2 = dot["off"]
				var dr := float(dot["r"]) * 0.65
				canvas.draw_circle(sp + off, dr, Color(0.68, 0.52, 0.30, 0.56 * fade))
		"boss_crater", "boss_scorch":
			var rx := 58.0 * sc
			var ry := 36.0 * sc
			var is_scorch := kind == "boss_scorch"
			_draw_ellipse(canvas, sp + Vector2(0, 4.0), rx * 1.12, ry * 1.12, Color(0.06, 0.05, 0.05, 0.45 * fade))
			_draw_ellipse(canvas, sp, rx, ry, Color(0.08, 0.06, 0.06, 0.64 * fade) if is_scorch else Color(0.24, 0.06, 0.07, 0.58 * fade))
			_draw_ellipse(canvas, sp, rx * 0.58, ry * 0.58, Color(0.03, 0.02, 0.03, 0.70 * fade))
			for cr in cracks:
				var cep: Vector2 = cr
				canvas.draw_line(sp, sp + cep, Color(0.10, 0.06, 0.05, 0.70 * fade), 2.8)
			for dot in dots:
				var off: Vector2 = dot["off"]
				var dr := float(dot["r"])
				canvas.draw_circle(sp + off, dr, Color(0.28, 0.24, 0.24, 0.70 * fade) if is_scorch else Color(0.36, 0.07, 0.09, 0.64 * fade))
			if is_scorch:
				var epulse := 0.5 + sin(time * 4.5 + sp.x * 0.03) * 0.35
				_draw_ellipse(canvas, sp, rx * 0.36, ry * 0.32, Color(1.0, 0.42, 0.12, 0.24 * epulse * fade))
				for ei in range(mini(3, dots.size())):
					var eoff: Vector2 = dots[ei]["off"]
					canvas.draw_circle(sp + eoff * 0.55, 2.6, Color(1.0, 0.72, 0.24, 0.65 * epulse * fade))
			var b_skull := SpriteBank.get_ninja_skull_tex()
			var bsoff: Vector2 = rem.get("skull_off", Vector2.ZERO) * 0.65
			var bsk_mod := Color(0.95, 0.88, 0.72, 0.90 * fade)
			if b_skull != null:
				var bsw := 28.0 * sc
				SpriteBank.draw_tex(canvas, b_skull, Rect2(sp.x + bsoff.x - bsw * 0.5, sp.y + bsoff.y - bsw * 0.5, bsw, bsw), flip_x, bsk_mod)
			else:
				canvas.draw_circle(sp + bsoff, 10.0 * sc, bsk_mod)


static func draw_dying_enemy(canvas: CanvasItem, d: Dictionary, sp: Vector2, time: float) -> void:
	var dur := maxf(0.05, float(d.get("duration", 0.48)))
	var p := clampf(float(d.get("timer", 0.0)) / dur, 0.0, 1.0)
	var ename := str(d.get("name", "Gobelin"))
	var biome := str(d.get("biome", "plains"))
	var is_boss := bool(d.get("boss", false))
	var size_mult := float(d.get("size_mult", 1.0))
	var facing: Vector2 = d.get("facing", Vector2.LEFT)
	var flip_x := facing.x < 0.0
	var radius := (38.0 if is_boss else 18.0) * size_mult

	# Shrinking ground shadow
	_draw_ellipse(canvas, sp + Vector2(0, radius * 0.72), radius * 1.15 * (1.0 - p * 0.45), radius * 0.40 * (1.0 - p * 0.45), Color(0, 0, 0, 0.34 * (1.0 - p)))

	var e_sheet := SpriteBank.get_enemy_sheet(ename, is_boss, "death", biome)
	if not e_sheet.is_empty():
		if bool(e_sheet.get("has_death_anim", false)):
			var cols := int(e_sheet["cols"])
			var d_idx := mini(cols - 1, int(floor(clampf(p / 0.68, 0.0, 0.999) * float(cols))))
			var d_alpha := 1.0 if p <= 0.65 else lerpf(1.0, 0.0, (p - 0.65) / 0.35)
			var d_mod := Color(1.0, 0.55, 0.55, d_alpha) if p < 0.14 else Color(0.88, 0.84, 0.84, d_alpha)
			var dw := float(e_sheet.get("dest_w", e_sheet.get("dest", 96.0)))
			var dh := float(e_sheet.get("dest_h", e_sheet.get("dest", 96.0)))
			var dest := Vector2(dw, dh) * size_mult
			SpriteBank.draw_sheet_frame(canvas, e_sheet["tex"], int(e_sheet["fw"]), int(e_sheet["fh"]), d_idx, sp + Vector2(0, float(e_sheet["y_off"]) * size_mult), dest, flip_x, d_mod)
		else:
			var shake_x := sin(p * 55.0) * ((6.0 if is_boss else 2.8) * maxf(0.0, 1.0 - p * 2.5))
			var squash_t := clampf((p - 0.22) / 0.55, 0.0, 1.0)
			var scale_x := lerpf(1.0, 1.24, squash_t)
			var scale_y := lerpf(1.0, 0.34, squash_t)
			var drop_y := squash_t * (22.0 if is_boss else 11.0) * size_mult
			var p_alpha := 1.0 if p <= 0.58 else lerpf(1.0, 0.0, (p - 0.58) / 0.42)
			var flash_col := Color(1.0, 0.84, 0.45, p_alpha) if is_boss else Color(1.0, 0.65, 0.65, p_alpha)
			var base_mod := flash_col if p < 0.18 else Color(0.55, 0.52, 0.56, p_alpha)
			var dpos := sp + Vector2(shake_x, drop_y)
			if e_sheet.has("frames"):
				var frames: Array = e_sheet["frames"]
				var w := float(e_sheet["dest_w"]) * size_mult * scale_x
				var h := float(e_sheet["dest_h"]) * size_mult * scale_y
				var y_off := float(e_sheet["y_off"]) * size_mult * scale_y
				SpriteBank.draw_tex(canvas, frames[0], Rect2(dpos.x - w * 0.5, dpos.y + y_off - h * 0.5, w, h), flip_x, base_mod)
			else:
				var e_cols := int(e_sheet["cols"])
				var e_idx := int(clampf(p / 0.72, 0.0, 0.999) * float(e_cols)) if is_boss else 0
				var dw := float(e_sheet.get("dest_w", e_sheet.get("dest", 96.0)))
				var dh := float(e_sheet.get("dest_h", e_sheet.get("dest", 96.0)))
				var dest := Vector2(dw * scale_x, dh * scale_y) * size_mult
				var y_off := float(e_sheet["y_off"]) * size_mult * scale_y
				SpriteBank.draw_sheet_frame(canvas, e_sheet["tex"], int(e_sheet["fw"]), int(e_sheet["fh"]), e_idx, dpos + Vector2(0, y_off), dest, flip_x, base_mod)
	else:
		var fb_alpha := 1.0 - p
		canvas.draw_circle(sp, radius * (1.0 - p * 0.4), Color(0.65, 0.50, 0.50, fb_alpha * 0.75))

	# Expanding boss impact ring
	if is_boss and p >= 0.55 and p <= 0.95:
		var rt := (p - 0.55) / 0.40
		canvas.draw_arc(sp, lerpf(28.0, 120.0, rt) * size_mult, 0.0, TAU, 32, Color(1.0, 0.65, 0.25, (1.0 - rt) * 0.85), 4.0)

	# Smoke dissolution puff
	if p >= 0.52:
		var smoke := SpriteBank.get_ninja_fx_sheet("smoke_puff")
		if not smoke.is_empty():
			var sp_t := clampf((p - 0.52) / 0.48, 0.0, 0.999)
			var s_idx := int(sp_t * float(smoke["cols"]))
			var s_sz := (92.0 if is_boss else 48.0) * size_mult
			SpriteBank.draw_sheet_frame(canvas, smoke["tex"], int(smoke["fw"]), int(smoke["fh"]), s_idx, sp + Vector2(0, -8.0 - sp_t * 14.0), Vector2(s_sz, s_sz), false, Color(1.0, 1.0, 1.0, 0.85 * (1.0 - sp_t * 0.35)))


static func _draw_ellipse(canvas: CanvasItem, center: Vector2, rx: float, ry: float, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in range(16):
		var a := TAU * float(i) / 16.0
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	canvas.draw_colored_polygon(pts, color)
