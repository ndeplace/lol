extends RefCounted

const DrawUtils = preload("res://scripts/draw_utils.gd")
const EntityRenderer = preload("res://scripts/entity_renderer.gd")
const WorldGen = preload("res://scripts/world_gen.gd")
const SpriteBank = preload("res://scripts/sprite_bank.gd")

const TARGET_COLORS := [
	Color("#4ea8ff"), # J1
	Color("#ff6b6b"), # J2
	Color("#6be07d"), # J3
	Color("#f5c84c"), # J4
]

# Rich infinite chunk-streamed renderer:
# - Organic 4-biome terrain tiles
# - Continuous rivers (animated ripples) & wooden/stone bridges
# - Winding continuous forest paths
# - Blocked rocky cliffs & crags
# - Seamless long caves with warm torchlight & crystals
# - Multi-room dungeon parcours with pillars, carpet & final boss arena
# - Windmills, tents, gravestones, statues, birch/pine/willow/dead trees, giant mushrooms & more!


static func draw_world(canvas: CanvasItem, game: Node2D, view_size: Vector2) -> void:
	var time := float(game.game_time)
	var wg = game.world_gen
	var cam: Vector2 = game.camera_position
	var half := view_size * 0.5 + Vector2(128, 128)
	var avg_lvl := 1
	if not game.players.is_empty():
		var sum := 0
		for pl in game.players:
			sum += int(pl["level"])
		avg_lvl = maxi(1, int(round(float(sum) / float(game.players.size()))))

	var tile := WorldGen.TILE
	var sx := floori((cam.x - half.x) / tile)
	var ex := ceili((cam.x + half.x) / tile)
	var sy := floori((cam.y - half.y) / tile)
	var ey := ceili((cam.y + half.y) / tile)
	var tile_sz := Vector2(tile + 0.8, tile + 0.8)
	var screen_off: Vector2 = game._screen(Vector2.ZERO)

	var is_castle := str(wg.map_theme) == "castle"

	if is_castle:
		_draw_castle_terrain(canvas, game, wg, view_size, sx, ex, sy, ey, tile_sz, screen_off, time)
	else:
		# 1. Single-rect Forest Floor Backdrop (replaces ~400 hidden tm5 tiles per frame!)
		canvas.draw_rect(Rect2(Vector2.ZERO, view_size), Color("#345746"))

		# 2. Pre-baked 9-Slice Autotiled Tiny Swords Walkable Terrain (zero neighbor lookups!)
		var tm_cache := {
			1: SpriteBank.get_tilemap_tex(1),
			2: SpriteBank.get_tilemap_tex(2),
			3: SpriteBank.get_tilemap_tex(3),
		}
		for tx in range(sx, ex + 1):
			var wcol: Array = wg.walk_tiles_by_col.get(tx, [])
			for wt in wcol:
				var wty := int(wt["ty"])
				if wty < sy or wty > ey:
					continue
				var tex: Texture2D = tm_cache.get(int(wt["variant"]), tm_cache[1])
				var dst := Rect2(Vector2(wt["pos"]) + screen_off, tile_sz)
				if tex != null:
					canvas.draw_texture_rect_region(tex, dst, wt["src"], Color.WHITE)
				else:
					canvas.draw_rect(dst, Color("#7ab052"))

		# 2b. Tiny Meadow Duck Pond along the Sheep Path!
		var pr: Rect2 = wg.pond_rect
		var pr_s := Rect2(pr.position + screen_off, pr.size)
		if pr_s.grow(40.0).intersects(Rect2(Vector2.ZERO, view_size)):
			DrawUtils.draw_panel(canvas, pr_s.grow(7.0), Color("#6f7d6e"), Color("#4b594c"), 26, 2, 0)
			var water_tex := SpriteBank.get_water_bg_tex()
			if water_tex != null:
				canvas.draw_texture_rect(water_tex, pr_s, true, Color(0.95, 1.0, 1.0))
			else:
				canvas.draw_rect(pr_s, Color("#46a2a8"))
			var sh := 0.5 + sin(time * 2.5) * 0.25
			canvas.draw_arc(pr_s.get_center() + Vector2(-18, -6), 14.0, 0.2, 2.2, 10, Color(1, 1, 1, 0.35 * sh), 2.0)
			canvas.draw_arc(pr_s.get_center() + Vector2(22, 10), 12.0, 3.4, 5.4, 10, Color(1, 1, 1, 0.30 * sh), 2.0)

		# 3. Pre-baked Elevated Mountain Cliffs (one contiguous GPU batch + batched shadows!)
		var tm5: Texture2D = SpriteBank.get_tilemap_tex(5)
		var cliff_shadows: Array[Rect2] = []
		for tx in range(sx, ex + 1):
			var ccol: Array = wg.cliff_tiles_by_col.get(tx, [])
			for ct in ccol:
				var cty := int(ct["ty"])
				if cty < sy - 1 or cty > ey:
					continue
				var dst := Rect2(Vector2(ct["pos"]) + screen_off, tile_sz)
				if tm5 != null:
					canvas.draw_texture_rect_region(tm5, dst, ct["src"], Color.WHITE)
					if bool(ct["has_shadow"]):
						cliff_shadows.append(Rect2(dst.position.x, dst.end.y, dst.size.x, 10.0))
				else:
					canvas.draw_rect(dst, Color("#566c6f"))
		for sr_c in cliff_shadows:
			canvas.draw_rect(sr_c, Color(0, 0, 0, 0.20))

	# Gold stone treasures rewarding hard shortcuts (frustum-culled)
	for g_item in wg.overworld_gold:
		var gp: Vector2 = Vector2(g_item["pos"]) + screen_off
		if gp.x < -90 or gp.x > view_size.x + 90 or gp.y < -90 or gp.y > view_size.y + 90:
			continue
		var gtex := SpriteBank.get_gold_stone_tex(int(g_item["idx"]))
		if gtex != null:
			SpriteBank.draw_tex(canvas, gtex, Rect2(gp.x - 42, gp.y - 42, 84, 84), false, Color.WHITE)

	# Ground decorations (band-culled Tiny Swords bushes & rocks)
	var b_min := floori((cam.x - half.x - 260.0) / WorldGen.BAND_W)
	var b_max := ceili((cam.x + half.x + 260.0) / WorldGen.BAND_W)
	for bi in range(b_min, b_max + 1):
		var dec_band: Array = wg.decor_by_band.get(bi, [])
		for dec in dec_band:
			_draw_decoration(canvas, game, dec, view_size, time)

	# Cute Tiny Swords Fire_01 torches in Valombre & Castle courtyard (frustum-culled)
	var fire_fx := SpriteBank.get_fx_sheet("fire")
	for i in range(wg.torches.size()):
		var tp: Vector2 = wg.torches[i] + screen_off
		if tp.x < -80 or tp.x > view_size.x + 80 or tp.y < -80 or tp.y > view_size.y + 80:
			continue
		canvas.draw_circle(tp, 58.0, Color(1.0, 0.72, 0.25, 0.14))
		if not fire_fx.is_empty():
			SpriteBank.draw_sheet_frame(canvas, fire_fx["tex"], int(fire_fx["fw"]), int(fire_fx["fh"]), int(time * 10.0 + float(i)) % int(fire_fx["cols"]), tp + Vector2(0, -10), Vector2(40, 40), false, Color.WHITE)

	# Interactive wooden signposts (press Action near a post to read details!)
	for zs in wg.zone_signs:
		var sp: Vector2 = Vector2(zs["pos"]) + screen_off
		if sp.x > -180 and sp.x < view_size.x + 180 and sp.y > -80 and sp.y < view_size.y + 80:
			canvas.draw_rect(Rect2(sp.x - 3.0, sp.y + 6.0, 6.0, 18.0), Color("#6b4426"))
			var text := str(zs["text"])
			var sw := maxf(130.0, float(text.length()) * 6.8 + 20.0)
			DrawUtils.draw_pill(canvas, Rect2(sp.x - sw * 0.5, sp.y - 12, sw, 22), text, Color(0.12, 0.09, 0.06, 0.88), zs["col"], zs["col"], 10, 6)
			if game._party_near(zs["pos"], 80.0):
				DrawUtils.draw_pill(canvas, Rect2(sp.x - 52, sp.y - 34, 104, 18), "[X / RB] Lire", Color(0.08, 0.08, 0.1, 0.92), Color("#ffe06b"), Color("#fff3b3"), 10, 6)

	if is_castle:
		_draw_castle_mechanics_floor(canvas, game, view_size, screen_off, time)

	# Persistent stylized battle traces (scorch marks, splatters, skulls/bones, debris)
	for rem in game.battle_remains:
		var rsp: Vector2 = Vector2(rem["pos"]) + screen_off
		var r_m := 96.0 * float(rem.get("scale", 1.0))
		if rsp.x < -r_m or rsp.x > view_size.x + r_m or rsp.y < -r_m or rsp.y > view_size.y + r_m:
			continue
		EntityRenderer.draw_battle_remain(canvas, rem, rsp, time)

	# Poison pools left by spiders / blood monsters
	var plant_fx := SpriteBank.get_ninja_fx_sheet("plant")
	for pool in game.poison_pools:
		var psp: Vector2 = Vector2(pool["pos"]) + screen_off
		var prad := float(pool["radius"])
		var p_alpha := clampf(float(pool["life"]) / 1.0, 0.0, 1.0)
		canvas.draw_circle(psp, prad, Color(0.14, 0.62, 0.18, 0.28 * p_alpha))
		canvas.draw_arc(psp, prad, 0.0, TAU, 28, Color(0.38, 1.0, 0.42, 0.68 * p_alpha), 2.5)
		if not plant_fx.is_empty():
			var pl_i := int(time * 5.0 + psp.x * 0.02) % int(plant_fx["cols"])
			SpriteBank.draw_sheet_frame(canvas, plant_fx["tex"], int(plant_fx["fw"]), int(plant_fx["fh"]), pl_i, psp, Vector2(prad * 1.15, prad * 0.95), false, Color(0.55, 1.0, 0.58, 0.48 * p_alpha))
		for bi in range(4):
			var bph := fmod(time * 1.3 + float(bi) * 0.25, 1.0)
			var bx := psp.x + cos(float(bi) * 1.7 + time) * (prad * 0.55)
			var by := psp.y + sin(float(bi) * 2.1) * (prad * 0.35) - bph * 18.0
			canvas.draw_circle(Vector2(bx, by), 2.8 + sin(bph * PI) * 2.2, Color(0.45, 1.0, 0.48, (1.0 - bph) * 0.85 * p_alpha))

	# Druid healing / slowing vine garden zones
	for dz in game.druid_zones:
		var dsp: Vector2 = Vector2(dz["pos"]) + screen_off
		var drad := float(dz.get("radius", 155.0))
		if dsp.x < -drad - 20.0 or dsp.x > view_size.x + drad + 20.0 or dsp.y < -drad - 20.0 or dsp.y > view_size.y + drad + 20.0:
			continue
		var d_alpha := clampf(float(dz.get("life", 0.0)) / 0.8, 0.0, 1.0)
		var d_pulse := 0.94 + sin(time * 5.0) * 0.06
		canvas.draw_circle(dsp, drad, Color(0.22, 0.78, 0.42, 0.14 * d_alpha))
		canvas.draw_arc(dsp, drad * d_pulse, 0.0, TAU, 32, Color(0.48, 0.96, 0.58, 0.72 * d_alpha), 2.8)
		canvas.draw_arc(dsp, drad * 0.62, time * 1.1, time * 1.1 + TAU * 0.75, 24, Color(0.68, 1.0, 0.68, 0.48 * d_alpha), 2.0)
		for vi in range(6):
			var vph := fmod(time * 0.9 + float(vi) * 0.166, 1.0)
			var va := time * 0.7 + TAU * float(vi) / 6.0
			var vx := dsp.x + cos(va) * (drad * (0.28 + float(vi % 3) * 0.22))
			var vy := dsp.y + sin(va) * (drad * (0.28 + float(vi % 3) * 0.22)) - vph * 22.0
			canvas.draw_circle(Vector2(vx, vy), 3.0 + sin(vph * PI) * 1.8, Color(0.55, 1.0, 0.62, (1.0 - vph) * 0.9 * d_alpha))

	# Barbarian War Totem ground aggro zone & tribal pole
	for totem in game.barbarian_totems:
		var tsp: Vector2 = Vector2(totem["pos"]) + screen_off
		var trad := float(totem.get("radius", 185.0))
		if tsp.x < -trad - 40.0 or tsp.x > view_size.x + trad + 40.0 or tsp.y < -trad - 40.0 or tsp.y > view_size.y + trad + 40.0:
			continue
		var feed_f := float(totem.get("feed_flash", 0.0))
		var hurt_f := float(totem.get("hurt_flash", 0.0))
		var t_alpha := clampf(float(totem.get("life", 0.0)) / 1.5, 0.0, 1.0)
		var t_pulse := 0.96 + sin(time * 5.2) * 0.04
		var z_col := Color(1.0, 0.42, 0.18).lerp(Color(1.0, 0.86, 0.35), feed_f)
		canvas.draw_circle(tsp, trad, Color(z_col.r, z_col.g, z_col.b, (0.11 + feed_f * 0.14) * t_alpha))
		canvas.draw_arc(tsp, trad * t_pulse, 0.0, TAU, 36, Color(z_col.r, z_col.g, z_col.b, 0.68 * t_alpha), 3.0 if feed_f > 0.1 else 2.2)
		canvas.draw_arc(tsp, trad * 0.72, -time * 1.2, -time * 1.2 + TAU * 0.65, 24, Color(1.0, 0.76, 0.28, 0.38 * t_alpha), 1.8)
		# Tribal totem shadow + stone base + carved wooden pole + mask + flame
		canvas.draw_circle(tsp + Vector2(0, 6), 20.0, Color(0, 0, 0, 0.40))
		var pole_col := Color.WHITE if hurt_f > 0.3 else Color("#5e3624")
		DrawUtils.draw_panel(canvas, Rect2(tsp + Vector2(-15, -4), Vector2(30, 16)), Color("#4d443f"), Color("#a68462"), 5, 2, 0)
		DrawUtils.draw_panel(canvas, Rect2(tsp + Vector2(-10, -40), Vector2(20, 38)), pole_col, Color("#d96b38"), 4, 2, 0)
		# Tribal carved mask & horns
		canvas.draw_colored_polygon(PackedVector2Array([tsp + Vector2(-10, -28), tsp + Vector2(-22, -38), tsp + Vector2(-10, -20)]), Color("#e6dcc2"))
		canvas.draw_colored_polygon(PackedVector2Array([tsp + Vector2(10, -28), tsp + Vector2(22, -38), tsp + Vector2(10, -20)]), Color("#e6dcc2"))
		canvas.draw_circle(tsp + Vector2(-4, -26), 2.4, Color("#ffe06b"))
		canvas.draw_circle(tsp + Vector2(4, -26), 2.4, Color("#ffe06b"))
		# Flickering flame crown on top of totem
		var fl_h := 10.0 + sin(time * 14.0) * 3.0 + feed_f * 6.0
		canvas.draw_circle(tsp + Vector2(0, -45), 9.0 + feed_f * 4.0, Color(1.0, 0.42, 0.14, 0.85))
		canvas.draw_circle(tsp + Vector2(0, -45 - fl_h * 0.25), 5.0, Color(1.0, 0.90, 0.42, 0.95))
		# Totem HP & shield bar above pole
		var tm_hp := maxf(1.0, float(totem.get("max_hp", 1.0)))
		var t_hp_r := clampf(float(totem.get("hp", 0.0)) / tm_hp, 0.0, 1.0)
		var t_sh_r := clampf(float(totem.get("shield", 0.0)) / tm_hp, 0.0, 1.0)
		DrawUtils.draw_bar(canvas, Rect2(tsp.x - 28.0, tsp.y - 62.0, 56.0, 8.0), t_hp_r, Color("#ff6b42"), Color(0.10, 0.06, 0.06, 0.92), Color("#ffe06b") if feed_f > 0.1 else Color("#6e4438"), 3, 0.0, Color.WHITE, t_sh_r)
		DrawUtils.draw_shadow_text(canvas, Vector2(tsp.x - 16.0, tsp.y - 68.0), "!", HORIZONTAL_ALIGNMENT_CENTER, 32.0, 13, Color("#ffe06b"))

	# Telegraphed Knight lance charge corridors
	for ch in game.enemy_charges:
		var cs: Vector2 = Vector2(ch["start"]) + screen_off
		var ce: Vector2 = Vector2(ch["end"]) + screen_off
		var cmax := maxf(0.1, float(ch["max_timer"]))
		var cratio := clampf(1.0 - float(ch["timer"]) / cmax, 0.0, 1.0)
		var cfill := cs.lerp(ce, cratio)
		var c_pulse := 0.7 + sin(time * 32.0) * 0.25
		canvas.draw_line(cs, ce, Color(1.0, 0.16, 0.16, 0.26), 44.0)
		canvas.draw_line(cs, cfill, Color(1.0, 0.32, 0.12, 0.42), 38.0)
		canvas.draw_line(cs, ce, Color(1.0, 0.25, 0.20, c_pulse), 3.0)
		DrawUtils.draw_shadow_text(canvas, cs.lerp(ce, 0.5) + Vector2(-40, 6), "CHARGE !", HORIZONTAL_ALIGNMENT_CENTER, 80, 12, Color("#ffe066"))

	# Calm in-chapter respawn checkpoint shrines (ground layer, frustum culled, no draw_set_transform)
	for cp in wg.checkpoints:
		var cp_world: Vector2 = cp["pos"]
		var csp: Vector2 = cp_world + screen_off
		if csp.x < -140 or csp.x > view_size.x + 140 or csp.y < -140 or csp.y > view_size.y + 140:
			continue
		var cp_id := str(cp.get("id", ""))
		var is_reached: bool = game.reached_checkpoints.has(cp_id)
		var is_active: bool = str(game.active_checkpoint.get("id", "")) == cp_id
		var pulse := 0.72 + sin(time * 3.8) * 0.24
		if is_reached:
			var glow_col := Color(0.45, 0.94, 1.0) if is_active else Color(0.96, 0.85, 0.45)
			canvas.draw_circle(csp, 42.0 if is_active else 34.0, Color(glow_col.r, glow_col.g, glow_col.b, 0.14 * pulse))
			canvas.draw_arc(csp, 34.0, 0.0, TAU, 28, Color(glow_col.r, glow_col.g, glow_col.b, 0.85), 3.0 if is_active else 2.2)
			canvas.draw_arc(csp, 22.0 + sin(time * 4.5) * 3.0, 0.0, TAU, 24, Color(1.0, 0.96, 0.72, 0.65), 1.8)
			for si in range(4):
				var sa := time * 1.6 + TAU * float(si) / 4.0
				canvas.draw_circle(csp + Vector2(cos(sa), sin(sa) * 0.72) * 28.0, 3.0, Color("#fff5b8"))
			canvas.draw_rect(Rect2(csp.x - 3.0, csp.y - 34.0, 6.0, 34.0), Color("#6d5438"))
			canvas.draw_circle(csp + Vector2(0, -34.0), 8.0, glow_col)
			canvas.draw_circle(csp + Vector2(0, -34.0), 4.0, Color("#ffffff"))
		else:
			canvas.draw_circle(csp, 30.0, Color(0.18, 0.22, 0.28, 0.22))
			canvas.draw_arc(csp, 30.0, 0.0, TAU, 24, Color(0.55, 0.64, 0.74, 0.48), 2.0)
			canvas.draw_rect(Rect2(csp.x - 3.0, csp.y - 32.0, 6.0, 32.0), Color("#584a3c"))
			canvas.draw_circle(csp + Vector2(0, -32.0), 6.5, Color("#6a7a8a"))
		if game._party_near(cp_world, 280.0):
			var lbl := "★ %s" % str(cp.get("name", "Checkpoint")) if is_reached else "Checkpoint : %s" % str(cp.get("name", ""))
			var bcol := Color("#7ef0ff") if is_active else (Color("#ffe06b") if is_reached else Color("#8ca0b5"))
			DrawUtils.draw_pill(canvas, Rect2(csp.x - 104.0, csp.y - 66.0, 208.0, 22.0), lbl, Color(0.06, 0.09, 0.12, 0.90), bcol, Color.WHITE, 11, 8)

	# Telegraphed hazard zones (fire_bomb, rock_slam, frost_nova)
	for hz in game.hazard_zones:
		var hsp: Vector2 = Vector2(hz["pos"]) + screen_off
		var hrad := float(hz["radius"])
		var hmax := maxf(0.1, float(hz["max_timer"]))
		var hratio := clampf(1.0 - float(hz["timer"]) / hmax, 0.0, 1.0)
		var hkind := str(hz.get("kind", "fire_bomb"))
		var pulse := 0.72 + sin(time * 28.0) * 0.25
		var base_c := Color(1.0, 0.18, 0.10)
		var fill_c := Color(1.0, 0.34, 0.08)
		var ring_c := Color(1.0, 0.85, 0.32)
		var sym := "!"
		if hkind == "rock_slam":
			base_c = Color(0.82, 0.55, 0.22)
			fill_c = Color(0.95, 0.65, 0.22)
			ring_c = Color(1.0, 0.90, 0.55)
			sym = "▼"
		elif hkind == "frost_nova":
			base_c = Color(0.28, 0.78, 1.0)
			fill_c = Color(0.45, 0.88, 1.0)
			ring_c = Color(0.92, 0.98, 1.0)
			sym = "❄"
		elif hkind == "repulse_wave":
			base_c = Color(1.0, 0.78, 0.28)
			fill_c = Color(1.0, 0.65, 0.18)
			ring_c = Color(1.0, 0.95, 0.72)
			sym = "⇄"
		canvas.draw_circle(hsp, hrad, Color(base_c.r, base_c.g, base_c.b, 0.14 + hratio * 0.18))
		canvas.draw_circle(hsp, hrad * hratio, Color(fill_c.r, fill_c.g, fill_c.b, 0.28 + hratio * 0.24))
		canvas.draw_arc(hsp, hrad, 0.0, TAU, 36, Color(base_c.r, base_c.g, base_c.b, pulse), 3.4)
		canvas.draw_arc(hsp, maxf(4.0, hrad * hratio), 0.0, TAU, 28, Color(ring_c.r, ring_c.g, ring_c.b, 0.9), 2.2)
		DrawUtils.draw_shadow_text(canvas, hsp + Vector2(-14, 9), sym, HORIZONTAL_ALIGNMENT_CENTER, 28, 24, ring_c)

	# 4. Y-sort Tiny Swords buildings, giant trees, NPCs, sheep, ducks, enemies, and players
	var draw_list: Array[Dictionary] = []
	for b in wg.overworld_buildings:
		var br: Rect2 = b["rect"]
		if Rect2(br.position + screen_off, br.size).grow(180.0).intersects(Rect2(Vector2.ZERO, view_size)):
			draw_list.append({"y": br.end.y, "kind": "building", "data": b})
	for bi in range(b_min, b_max + 1):
		var prop_band: Array = wg.props_by_band.get(bi, [])
		for prop in prop_band:
			var sp: Vector2 = Vector2(prop["pos"]) + screen_off
			if sp.x > -240 and sp.x < view_size.x + 240 and sp.y > -260 and sp.y < view_size.y + 260:
				draw_list.append({"y": prop["pos"].y + 10.0, "kind": "prop", "data": prop, "sp": sp})
		var ftree_band: Array = wg.border_trees_by_band.get(bi, [])
		for ftree in ftree_band:
			var fsp: Vector2 = Vector2(ftree["pos"]) + screen_off
			if fsp.x > -280 and fsp.x < view_size.x + 280 and fsp.y > -300 and fsp.y < view_size.y + 300:
				draw_list.append({"y": ftree["pos"].y + 10.0, "kind": "prop", "data": ftree, "sp": fsp})
	for npc in game.npcs:
		var sp: Vector2 = Vector2(npc["pos"]) + screen_off
		if sp.x > -120 and sp.x < view_size.x + 120 and sp.y > -120 and sp.y < view_size.y + 120:
			draw_list.append({"y": npc["pos"].y, "kind": "npc", "data": npc, "sp": sp})
	for crit in game.critters:
		var sp: Vector2 = Vector2(crit["pos"]) + screen_off
		if sp.x > -90 and sp.x < view_size.x + 90 and sp.y > -90 and sp.y < view_size.y + 90:
			draw_list.append({"y": crit["pos"].y, "kind": "critter", "data": crit, "sp": sp})
	for cr_obj in game.destructibles:
		var dsp: Vector2 = Vector2(cr_obj["pos"]) + screen_off
		if dsp.x > -90 and dsp.x < view_size.x + 90 and dsp.y > -90 and dsp.y < view_size.y + 90:
			draw_list.append({"y": cr_obj["pos"].y, "kind": "destructible", "data": cr_obj, "sp": dsp})
	for enemy in game.enemies:
		var esp: Vector2 = Vector2(enemy["pos"]) + screen_off
		var is_entering := float(enemy.get("entry_time", 0.0)) > 0.0
		var cull_m := 340.0 if is_entering else 160.0
		var cull_my := 340.0 if is_entering else 180.0
		if esp.x > -cull_m and esp.x < view_size.x + cull_m and esp.y > -cull_my and esp.y < view_size.y + cull_my:
			var sort_y := float(enemy["pos"].y) + (1200.0 if (is_entering and str(enemy.get("entry_mode", "")) == "drop_in") else 0.0)
			draw_list.append({"y": sort_y, "kind": "enemy", "data": enemy, "sp": esp})
	for de in game.dying_enemies:
		var desp: Vector2 = Vector2(de["pos"]) + screen_off
		if desp.x > -180 and desp.x < view_size.x + 180 and desp.y > -180 and desp.y < view_size.y + 180:
			draw_list.append({"y": float(de["pos"].y) - 2.0, "kind": "dying_enemy", "data": de, "sp": desp})
	for player in game.players:
		var psp: Vector2 = Vector2(player["pos"]) + screen_off
		if psp.x > -140 and psp.x < view_size.x + 140 and psp.y > -140 and psp.y < view_size.y + 140:
			draw_list.append({"y": player["pos"].y, "kind": "player", "data": player, "sp": psp})
	if is_castle:
		for col_pos in wg.castle_columns:
			var csp: Vector2 = Vector2(col_pos) + screen_off
			if csp.x > -80 and csp.x < view_size.x + 80 and csp.y > -140 and csp.y < view_size.y + 100:
				draw_list.append({"y": col_pos.y + 10.0, "kind": "castle_column", "sp": csp})
		for act in game.cinematic_actors:
			var asp: Vector2 = Vector2(act["pos"]) + screen_off
			if asp.x > -180 and asp.x < view_size.x + 180 and asp.y > -180 and asp.y < view_size.y + 180:
				draw_list.append({"y": act["pos"].y, "kind": "cine_actor", "data": act, "sp": asp})

	draw_list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["y"]) < float(b["y"]))

	for item in draw_list:
		match str(item["kind"]):
			"building": _draw_building(canvas, game, item["data"], time)
			"prop": _draw_prop(canvas, item["data"], item["sp"], time)
			"npc":
				var n: Dictionary = item["data"]
				EntityRenderer.draw_npc(canvas, n, item["sp"], time, game._party_near(n["pos"], 150.0))
			"critter": EntityRenderer.draw_critter(canvas, item["data"], item["sp"], time)
			"destructible":
				var d: Dictionary = item["data"]
				var dsp: Vector2 = item["sp"]
				var hflash := float(d.get("hurt_flash", 0.0))
				var shake_x := sin(time * 48.0) * 4.0 * hflash
				var ctex := SpriteBank.get_0x72_crate_tex()
				canvas.draw_circle(dsp + Vector2(0, 14), 20.0, Color(0, 0, 0, 0.28))
				if ctex != null:
					var cmod := Color(1.0, 0.72, 0.62) if hflash > 0.2 else Color.WHITE
					SpriteBank.draw_tex(canvas, ctex, Rect2(dsp.x - 26.0 + shake_x, dsp.y - 30.0, 52.0, 52.0), false, cmod)
				else:
					DrawUtils.draw_panel(canvas, Rect2(dsp.x - 22.0 + shake_x, dsp.y - 24.0, 44.0, 44.0), Color("#9b6a3a"), Color("#5a3b1f"), 6, 2, 0)
				if float(d["hp"]) < float(d["max_hp"]):
					DrawUtils.draw_bar(canvas, Rect2(dsp.x - 20.0, dsp.y - 38.0, 40.0, 5.0), clampf(float(d["hp"]) / maxf(1.0, float(d["max_hp"])), 0.0, 1.0), Color("#e6b25c"), Color(0.1, 0.07, 0.05, 0.9), Color(0.4, 0.28, 0.18, 0.9), 2)
			"enemy":
				var edata: Dictionary = item["data"]
				var eid := int(edata.get("id", -2))
				var ring_count := 0
				for pi in range(mini(game.players.size(), 4)):
					var pl: Dictionary = game.players[pi]
					if int(pl.get("target_enemy_id", -1)) == eid:
						var base_r := (36.0 if bool(edata.get("boss", false)) else 22.0) * float(edata.get("size_mult", 1.0))
						EntityRenderer.draw_target_ring(canvas, item["sp"], base_r + float(ring_count) * 7.0, TARGET_COLORS[pi], time)
						ring_count += 1
				EntityRenderer.draw_enemy(canvas, edata, item["sp"], time, avg_lvl)
			"dying_enemy":
				EntityRenderer.draw_dying_enemy(canvas, item["data"], item["sp"], time)
			"player":
				var p: Dictionary = item["data"]
				EntityRenderer.draw_player(canvas, p, item["sp"], game.CLASSES[int(p["class_id"])], time)
			"castle_column":
				var col_sp: Vector2 = item["sp"]
				var col_tex := SpriteBank.get_castle_wall_tex("column")
				canvas.draw_circle(col_sp + Vector2(0, 12), 24.0, Color(0, 0, 0, 0.34))
				if col_tex != null:
					SpriteBank.draw_tex(canvas, col_tex, Rect2(col_sp.x - 24.0, col_sp.y - 118.0, 48.0, 134.0), false, Color.WHITE)
				else:
					DrawUtils.draw_panel(canvas, Rect2(col_sp.x - 18.0, col_sp.y - 96.0, 36.0, 108.0), Color("#5c5a66"), Color("#8e8a9c"), 4, 2, 0)
			"cine_actor":
				var act: Dictionary = item["data"]
				var a_sp: Vector2 = item["sp"]
				var a_sheet := SpriteBank.get_enemy_sheet(str(act.get("name", "Commandant")), bool(act.get("boss", false)), "idle", "castle_throne")
				canvas.draw_circle(a_sp + Vector2(0, 18), 38.0, Color(0, 0, 0, 0.36))
				if not a_sheet.is_empty() and a_sheet.has("tex"):
					var a_idx := int(time * 6.0) % int(a_sheet["cols"])
					var adw := float(a_sheet.get("dest_w", a_sheet.get("dest", 160.0)))
					var adh := float(a_sheet.get("dest_h", a_sheet.get("dest", 160.0)))
					SpriteBank.draw_sheet_frame(canvas, a_sheet["tex"], int(a_sheet["fw"]), int(a_sheet["fh"]), a_idx, a_sp + Vector2(0, float(a_sheet.get("y_off", -24.0))), Vector2(adw, adh), bool(act.get("flip_x", false)), Color.WHITE)
				else:
					canvas.draw_circle(a_sp, 28.0, Color("#d64b4b"))

	# Reliquary drops, Exit Portal & turrets/traps
	for drop_key in game.dungeon_drops.keys():
		_draw_reliquary(canvas, game, game.dungeon_drops[drop_key], time)
	if not game.chapter_exit_portal.is_empty():
		var port_pos: Vector2 = Vector2(game.chapter_exit_portal["pos"]) + screen_off
		var open_t := float(game.chapter_exit_portal.get("open_time", 0.0))
		var pop := clampf(open_t / 0.55, 0.0, 1.0)
		var port_r := 54.0 * pop + sin(time * 5.0) * 4.0
		# Radiant vertical beacon column visible across the courtyard
		var col_w := 68.0 * pop + sin(time * 6.0) * 6.0
		canvas.draw_rect(Rect2(port_pos.x - col_w * 0.5, port_pos.y - 360.0, col_w, 365.0), Color(0.32, 0.90, 1.0, 0.22))
		canvas.draw_rect(Rect2(port_pos.x - col_w * 0.26, port_pos.y - 360.0, col_w * 0.52, 365.0), Color(1.0, 0.95, 0.65, 0.34))
		# Outer swirling arcane ground rings
		canvas.draw_circle(port_pos, port_r * 1.18, Color(0.28, 0.85, 1.0, 0.24))
		canvas.draw_circle(port_pos, port_r * 0.78, Color(0.95, 0.92, 0.55, 0.38))
		canvas.draw_arc(port_pos, port_r, time * 2.4, time * 2.4 + TAU * 0.85, 32, Color("#6be0ff"), 4.2)
		canvas.draw_arc(port_pos, port_r * 0.76, -time * 3.1, -time * 3.1 + TAU * 0.82, 28, Color("#ffe06b"), 3.4)
		var mc_p := SpriteBank.get_ninja_fx_sheet("magic_circle")
		if not mc_p.is_empty():
			var mci := int(time * 8.0) % int(mc_p["cols"])
			SpriteBank.draw_sheet_frame(canvas, mc_p["tex"], int(mc_p["fw"]), int(mc_p["fh"]), mci, port_pos, Vector2(138.0 * pop, 138.0 * pop), false, Color(0.68, 0.95, 1.0, 0.92))
		var co_p := SpriteBank.get_ninja_fx_sheet("circle_orange")
		if not co_p.is_empty():
			var coi := int(time * 7.0) % int(co_p["cols"])
			SpriteBank.draw_sheet_frame(canvas, co_p["tex"], int(co_p["fw"]), int(co_p["fh"]), coi, port_pos, Vector2(96.0 * pop, 96.0 * pop), false, Color(1.0, 0.92, 0.55, 0.88))
		# Rising sparkles
		for si in range(6):
			var sph := fmod(time * 1.4 + float(si) * 0.17, 1.0)
			var sx_p := port_pos.x + cos(time * 3.0 + float(si) * 1.05) * (port_r * 0.72)
			var sy_p := port_pos.y + 8.0 - sph * 115.0
			DrawUtils.draw_icon(canvas, "star", Vector2(sx_p, sy_p), 12.0 * (1.0 - sph * 0.4), Color(1.0, 0.95, 0.62, 1.0 - sph))
		# Clear overhead banner
		var p_bob := sin(time * 5.0) * 4.0
		DrawUtils.draw_pill(canvas, Rect2(port_pos.x - 104.0, port_pos.y - 96.0 + p_bob, 208.0, 24.0), "★ PORTAIL DE SORTIE ★", Color(0.06, 0.14, 0.22, 0.95), Color("#ffe06b"), Color("#fff6c2"), 12, 8)
		DrawUtils.draw_shadow_text(canvas, Vector2(port_pos.x - 100.0, port_pos.y - 58.0 + p_bob), "Entrez pour terminer !", HORIZONTAL_ALIGNMENT_CENTER, 200.0, 11, Color("#d4f6ff"))
	# Engineer tactical proximity mines (radar ring + blinking LED!)
	for trap in game.traps:
		var tp: Vector2 = Vector2(trap["pos"]) + screen_off
		if tp.x < -90 or tp.x > view_size.x + 90 or tp.y < -90 or tp.y > view_size.y + 90:
			continue
		var det_r := float(trap.get("detect_radius", 78.0))
		var pulse := 0.5 + sin(time * 8.0 + float(trap.get("pulse_phase", 0.0))) * 0.5
		canvas.draw_arc(tp, det_r * (0.45 + pulse * 0.55), 0.0, TAU, 24, Color(1.0, 0.52, 0.20, 0.28 * (1.0 - pulse)), 1.8)
		canvas.draw_arc(tp, det_r, 0.0, TAU, 24, Color(1.0, 0.72, 0.28, 0.32), 1.4)
		canvas.draw_circle(tp + Vector2(0, 3), 13.0, Color(0, 0, 0, 0.34))
		canvas.draw_circle(tp, 12.0, Color("#3e3a38"))
		canvas.draw_arc(tp, 12.0, 0.0, TAU, 18, Color("#c99d4a"), 2.0)
		canvas.draw_circle(tp, 4.8, Color("#ff3b30") if pulse > 0.4 else Color("#ffb830"))
	# Enemy magic/venom/frost projectiles
	var spark_fx := SpriteBank.get_ninja_fx_sheet("spark")
	for ep in game.enemy_projectiles:
		var esp: Vector2 = Vector2(ep["pos"]) + screen_off
		if esp.x < -60 or esp.x > view_size.x + 60 or esp.y < -60 or esp.y > view_size.y + 60:
			continue
		var ekind := str(ep["kind"])
		var edir: Vector2 = ep["dir"]
		match ekind:
			"chain_orb":
				canvas.draw_circle(esp, 20.0 + sin(time * 24.0) * 3.0, Color(0.32, 0.85, 1.0, 0.35))
				if not spark_fx.is_empty():
					SpriteBank.draw_sheet_frame(canvas, spark_fx["tex"], int(spark_fx["fw"]), int(spark_fx["fh"]), int(time * 16.0) % int(spark_fx["cols"]), esp, Vector2(46, 46), false, Color(0.68, 0.95, 1.0, 0.95))
				canvas.draw_circle(esp, 9.5, Color("#ccf6ff"))
			"venom_spit":
				canvas.draw_line(esp - edir * 24.0, esp, Color(0.28, 0.95, 0.34, 0.55), 8.0)
				canvas.draw_circle(esp, 9.0, Color("#4cff5c"))
				canvas.draw_circle(esp + Vector2(-2, -2), 3.5, Color("#d8ffda"))
			"frost_bolt":
				canvas.draw_line(esp - edir * 30.0, esp, Color(0.45, 0.88, 1.0, 0.65), 6.0)
				canvas.draw_circle(esp, 7.5, Color("#d8f6ff"))
	for turret in game.turrets:
		var tp: Vector2 = Vector2(turret["pos"]) + screen_off
		var is_mega := bool(turret.get("mega", false))
		var aura_r := float(turret.get("aura_radius", 155.0)) if is_mega else 0.0
		if tp.x < -aura_r - 60 or tp.x > view_size.x + aura_r + 60 or tp.y < -aura_r - 60 or tp.y > view_size.y + aura_r + 60:
			continue
		if is_mega:
			var apulse := 0.95 + sin(time * 4.2) * 0.05
			canvas.draw_circle(tp, aura_r, Color(0.32, 0.80, 1.0, 0.10))
			canvas.draw_arc(tp, aura_r * apulse, 0.0, TAU, 36, Color(0.48, 0.88, 1.0, 0.52), 2.4)
			canvas.draw_arc(tp, aura_r * 0.88, time * 1.3, time * 1.3 + TAU * 0.65, 28, Color(1.0, 0.88, 0.42, 0.45), 2.0)
			for si in range(4):
				var sph := fmod(time * 0.8 + float(si) * 0.25, 1.0)
				var sa := time * 1.2 + TAU * float(si) / 4.0
				var sp_pos := tp + Vector2(cos(sa) * aura_r * 0.62, sin(sa) * aura_r * 0.62 - sph * 18.0)
				canvas.draw_circle(sp_pos, 2.8, Color(0.68, 0.94, 1.0, (1.0 - sph) * 0.85))
		canvas.draw_arc(tp, 22.0 if is_mega else 18.0, 0.0, TAU, 24, Color("#ffe06b"), 2.5)
		DrawUtils.draw_panel(canvas, Rect2(tp + Vector2(-12, -12), Vector2(24, 24)), Color("#5c4d3e"), Color("#ffd46b"), 6, 2, 0)
		canvas.draw_circle(tp, 5.5, Color("#fff0bd"))

	# Active player projectiles (Fireball, Piercing Arrow, Cone Volley)
	_draw_player_projectiles(canvas, game, time)

	# Combat ability animations
	draw_effects(canvas, game)

	# Softly drifting Tiny Swords Clouds floating overhead!
	for cl in wg.clouds:
		var cpos: Vector2 = cl["pos"]
		var drifted_x := fmod(cpos.x + time * float(cl["speed"]), 7400.0) - 400.0
		var csp: Vector2 = Vector2(drifted_x, cpos.y) + screen_off
		if csp.x > -340 and csp.x < view_size.x + 340 and csp.y > -180 and csp.y < view_size.y + 180:
			var ctex := SpriteBank.get_cloud_tex(int(cl["idx"]))
			if ctex != null:
				canvas.draw_texture_rect(ctex, Rect2(csp.x - 160, csp.y - 72, 320, 144), false, Color(1, 1, 1, 0.24))

	# Particles & floating numbers (frustum-culled)
	for pt in game.particles:
		var psp: Vector2 = Vector2(pt["pos"]) + screen_off
		if psp.x < -30 or psp.x > view_size.x + 30 or psp.y < -30 or psp.y > view_size.y + 30:
			continue
		var t := clampf(float(pt.get("life", 0.0)) / maxf(0.001, float(pt.get("max_life", 1.0))), 0.0, 1.0)
		var col: Color = pt.get("color", Color.WHITE)
		col.a *= t
		canvas.draw_circle(psp, maxf(1.0, float(pt.get("size", 3.0)) * (0.4 + 0.6 * t)), col)
	for ft in game.floating_texts:
		var fsp: Vector2 = Vector2(ft["pos"]) + screen_off
		if fsp.x < -160 or fsp.x > view_size.x + 160 or fsp.y < -60 or fsp.y > view_size.y + 60:
			continue
		var max_l := maxf(0.001, float(ft.get("max_life", 1.0)))
		var life_l := float(ft.get("life", 0.0))
		var t := clampf(life_l / max_l, 0.0, 1.0)
		var elapsed := max_l - life_l
		var pop := 1.0 + (1.0 - elapsed / 0.15) * 0.38 if elapsed < 0.15 else 1.0
		var col: Color = ft.get("color", Color.WHITE)
		col.a *= minf(1.0, t * 1.8)
		var fsize := int(round(float(ft.get("size", 15)) * pop))
		DrawUtils.draw_shadow_text(canvas, fsp + Vector2(-140, 0), str(ft["text"]), HORIZONTAL_ALIGNMENT_CENTER, 280, fsize, col, Color(0, 0, 0, col.a * 0.85))

	# Impact screen flash & danger vignette (heavy hits / explosions / low HP!)
	if float(game.screen_flash_alpha) > 0.005:
		var fc: Color = game.screen_flash_color
		fc.a = float(game.screen_flash_alpha)
		canvas.draw_rect(Rect2(Vector2.ZERO, view_size), fc)
	var low_hp_pulse := 0.0
	for pl in game.players:
		if float(pl["respawn_time"]) <= 0.0 and float(pl["hp"]) / maxf(1.0, float(pl["max_hp"])) < 0.30:
			low_hp_pulse = maxf(low_hp_pulse, 0.14 + sin(time * 7.0) * 0.08)
	var vig_a := maxf(float(game.damage_vignette_alpha), low_hp_pulse)
	if vig_a > 0.01:
		for vi in range(4):
			var th := 22.0 * float(4 - vi)
			var vc := Color(0.92, 0.08, 0.08, vig_a * 0.14)
			canvas.draw_rect(Rect2(0, 0, view_size.x, th), vc)
			canvas.draw_rect(Rect2(0, view_size.y - th, view_size.x, th), vc)
			canvas.draw_rect(Rect2(0, 0, th, view_size.y), vc)
			canvas.draw_rect(Rect2(view_size.x - th, 0, th, view_size.y), vc)



static func _draw_portal(canvas: CanvasItem, sp: Vector2, label: String, color: Color, progress: float, time: float) -> void:
	canvas.draw_circle(sp, 68.0, Color(0.06, 0.06, 0.1, 0.72))
	canvas.draw_arc(sp, 64.0, time * 0.8, time * 0.8 + TAU, 36, color, 4.0)
	canvas.draw_arc(sp, 46.0, -time * 1.2, -time * 1.2 + TAU, 28, Color(1, 1, 1, 0.6), 2.5)
	if progress > 0.02:
		canvas.draw_arc(sp, 74.0, -PI * 0.5, -PI * 0.5 + TAU * clampf(progress, 0.0, 1.0), 32, Color("#fff0a8"), 6.0)
	DrawUtils.draw_pill(canvas, Rect2(sp.x - 86, sp.y - 94, 172, 22), label, Color(0.06, 0.08, 0.12, 0.92), color, Color.WHITE, 10, 6)
	DrawUtils.draw_shadow_text(canvas, Vector2(sp.x - 100, sp.y + 84), "Tous les heros dans le cercle", HORIZONTAL_ALIGNMENT_CENTER, 200, 10, Color("#e8f4ff"))



static func _draw_dungeon_parcours(canvas: CanvasItem, game: Node2D, st: Dictionary, time: float, is_cleared: bool, is_active: bool) -> void:
	var biome := str(st.get("biome", "plains"))
	var accent: Color = WorldGen.BIOME_INFO[biome]["accent"]
	var open_rects: Array = st.get("open_rects", [])
	for ri in range(open_rects.size()):
		var fr: Rect2 = open_rects[ri]
		var sr := Rect2(game._screen(fr.position), fr.size)
		canvas.draw_rect(sr, Color("#2b2c33"))
		# Flagstone grid
		var s := 56.0
		var cols := int(fr.size.x / s)
		var rows := int(fr.size.y / s)
		for gx in range(cols):
			for gy in range(rows):
				var tr := Rect2(sr.position + Vector2(float(gx) * s + 2, float(gy) * s + 2), Vector2(s - 4, s - 4))
				var tone := 0.20 + float((gx * 3 + gy * 7) % 9) * 0.009
				canvas.draw_rect(tr, Color(tone, tone * 0.98, tone * 1.08))
		# Royal carpet stripe through corridors & into boss arena
		var carpet := Rect2(sr.position.x, sr.get_center().y - 26, sr.size.x, 52)
		canvas.draw_rect(carpet, Color("#5c2228") if biome != "ice" else Color("#284c66"))
		canvas.draw_rect(Rect2(carpet.position + Vector2(0, 4), Vector2(carpet.size.x, 3)), accent)
		canvas.draw_rect(Rect2(carpet.position + Vector2(0, carpet.size.y - 7), Vector2(carpet.size.x, 3)), accent)

	# Boss arena summoning sigil at far end
	var bp: Vector2 = game._screen(st["boss_point"])
	var b_pulse := 0.55 + sin(time * 3.0) * 0.25
	canvas.draw_arc(bp, 68.0, time * 0.4, time * 0.4 + TAU, 36, Color(accent.r, accent.g, accent.b, b_pulse), 3.0)
	canvas.draw_arc(bp, 42.0, -time * 0.7, -time * 0.7 + TAU, 28, Color(0.95, 0.35, 0.38, b_pulse), 2.0)

	# Glowing entrance gate
	var gate_sp: Vector2 = game._screen(st["gate"])
	canvas.draw_circle(gate_sp, 30.0, Color(0.14, 0.12, 0.16, 0.7))
	canvas.draw_arc(gate_sp, 28.0, time * 0.6, time * 0.6 + TAU, 28, accent, 2.5)
	if not is_cleared and not is_active:
		DrawUtils.draw_pill(canvas, Rect2(gate_sp + Vector2(-68, -52), Vector2(136, 20)), str(st.get("name", "DONJON")).to_upper(), Color(0.08, 0.08, 0.1, 0.9), accent, Color("#fff2c2"), 10, 6)
	elif is_cleared:
		DrawUtils.draw_pill(canvas, Rect2(gate_sp + Vector2(-42, -50), Vector2(84, 18)), "VAINCU", Color(0.1, 0.24, 0.14, 0.9), Color("#8de097"), Color("#d8ffe0"), 9, 6)

	# Flickering torches along parcours (animated Tiny Swords Fire_01!)
	var fire_fx := SpriteBank.get_fx_sheet("fire")
	var torches: Array = st.get("torches", [])
	for i in range(torches.size()):
		var tp: Vector2 = game._screen(torches[i])
		var flick := 0.85 + sin(time * 9.0 + float(i) * 2.1) * 0.12
		canvas.draw_circle(tp, 58.0 * flick, Color(1.0, 0.62, 0.22, 0.11))
		if not fire_fx.is_empty():
			var f_idx := int(time * 10.0 + float(i) * 1.7) % int(fire_fx["cols"])
			SpriteBank.draw_sheet_frame(canvas, fire_fx["tex"], int(fire_fx["fw"]), int(fire_fx["fh"]), f_idx, tp + Vector2(0, -10), Vector2(36, 36), false, Color.WHITE)
		else:
			canvas.draw_circle(tp, 6.5, Color("#4a3a2f"))
			canvas.draw_circle(tp + Vector2(0, -1.5), 4.5 * flick, Color("#ff8a2b"))
			canvas.draw_circle(tp + Vector2(0, -2.5), 2.4 * flick, Color("#fff0a8"))


static func _draw_long_cave(canvas: CanvasItem, game: Node2D, st: Dictionary, time: float) -> void:
	var outer: Rect2 = st["outer_rect"]
	var sr_outer := Rect2(game._screen(outer.position), outer.size)
	# Solid dark rocky highland surrounding the carved subterranean corridor
	DrawUtils.draw_panel(canvas, sr_outer, Color("#24242b"), Color("#4b4c57"), 28, 4, 0)
	var accent: Color = WorldGen.BIOME_INFO[str(st.get("biome", "plains"))]["accent"]
	# Carved corridor floor
	for seg_r in st.get("open_rects", []):
		var sr := Rect2(game._screen(seg_r.position), seg_r.size)
		DrawUtils.draw_panel(canvas, sr, Color("#3a3942"), Color("#565363"), 20, 3, 0)
		canvas.draw_rect(sr.grow(-16.0), Color("#32313a"))

	# Glowing crystals inside cave
	for cp in st.get("crystals", []):
		var sp: Vector2 = game._screen(cp)
		var g := 0.7 + sin(time * 3.0 + cp.x) * 0.25
		canvas.draw_circle(sp, 32.0 * g, Color(accent.r, accent.g, accent.b, 0.16))
		canvas.draw_colored_polygon(PackedVector2Array([sp + Vector2(-7, 6), sp + Vector2(0, -14), sp + Vector2(7, 6)]), accent)

	# Phosphorescent cave mushrooms
	for mp in st.get("mushrooms", []):
		var sp: Vector2 = game._screen(mp)
		canvas.draw_circle(sp, 18.0, Color(0.4, 1.0, 0.8, 0.16))
		canvas.draw_rect(Rect2(sp + Vector2(-2, -1), Vector2(4, 7)), Color("#d9e8e3"))
		canvas.draw_circle(sp + Vector2(0, -2), 6.0, Color("#5cffcc"))

	# Cave torches
	for tp_w in st.get("torches", []):
		var tp: Vector2 = game._screen(tp_w)
		var flick := 0.86 + sin(time * 8.0 + tp_w.x) * 0.12
		canvas.draw_circle(tp, 68.0 * flick, Color(1.0, 0.65, 0.25, 0.14))
		canvas.draw_circle(tp, 5.5, Color("#ff8a2b"))
		canvas.draw_circle(tp, 2.8, Color("#fff0a8"))

	# Entrance Archway Sign
	var ent_sp: Vector2 = game._screen(st["entrance"])
	DrawUtils.draw_pill(canvas, Rect2(ent_sp + Vector2(-62, -62), Vector2(124, 22)), str(st.get("name", "GROTTE")).to_upper(), Color(0.08, 0.08, 0.12, 0.92), Color("#8fd8ff"), Color("#e6f7ff"), 10, 6)


static func _draw_road(canvas: CanvasItem, game: Node2D, from_pos: Vector2, to_pos: Vector2, biome: String) -> void:
	var a: Vector2 = game._screen(from_pos)
	var b: Vector2 = game._screen(to_pos)
	var binfo: Dictionary = WorldGen.BIOME_INFO[biome]
	canvas.draw_line(a, b, Color(binfo["path_edge"].r, binfo["path_edge"].g, binfo["path_edge"].b, 0.45), 54.0, true)
	canvas.draw_line(a, b, Color(binfo["path"].r, binfo["path"].g, binfo["path"].b, 0.55), 36.0, true)


static func _draw_town_plaza(canvas: CanvasItem, game: Node2D, poi: Dictionary, time: float) -> void:
	var plaza: Rect2 = poi["plaza"]
	var sr := Rect2(game._screen(plaza.position), plaza.size)
	var biome := str(poi.get("biome", "plains"))
	var pcol: Color = WorldGen.BIOME_INFO[biome]["plaza"]
	DrawUtils.draw_panel(canvas, sr, Color(pcol.r, pcol.g, pcol.b, 0.6), Color(pcol.r * 0.7, pcol.g * 0.7, pcol.b * 0.7, 0.74), 16, 3, 0)
	var step := 48.0
	for ix in range(int(plaza.size.x / step)):
		for iy in range(int(plaza.size.y / step)):
			if (ix + iy) % 2 == 0:
				canvas.draw_rect(Rect2(sr.position + Vector2(float(ix) * step + 4, float(iy) * step + 4), Vector2(step - 8, step - 8)), Color(1, 1, 1, 0.06))
	for lp in poi.get("lanterns", []):
		var sp: Vector2 = game._screen(lp)
		var flick := 0.88 + sin(time * 6.0 + lp.x) * 0.1
		canvas.draw_circle(sp, 36.0 * flick, Color(1.0, 0.82, 0.42, 0.12))
		canvas.draw_circle(sp, 5.5, Color("#3a2d22"))
		canvas.draw_circle(sp, 3.6 * flick, Color("#ffe38c"))
	var name_pos: Vector2 = game._screen(poi["center"] + Vector2(0, -plaza.size.y * 0.5 - 12))
	DrawUtils.draw_pill(canvas, Rect2(name_pos + Vector2(-78, -12), Vector2(156, 22)), str(poi.get("name", "Village")), Color(0.08, 0.09, 0.09, 0.86), WorldGen.BIOME_INFO[biome]["accent"], Color("#f7f1d5"), 11, 7)


static func _draw_ruins_ground(canvas: CanvasItem, game: Node2D, poi: Dictionary, time: float) -> void:
	var plaza: Rect2 = poi["plaza"]
	var sr := Rect2(game._screen(plaza.position), plaza.size)
	canvas.draw_rect(sr, Color(0.26, 0.25, 0.23, 0.34))
	var label_p: Vector2 = game._screen(poi["center"] + Vector2(0, -plaza.size.y * 0.5 - 10))
	DrawUtils.draw_pill(canvas, Rect2(label_p + Vector2(-68, -11), Vector2(136, 20)), str(poi.get("name", "Ruines")), Color(0.08, 0.08, 0.1, 0.84), Color("#c7b07e"), Color("#f2e4bd"), 10, 6)
	if poi.has("campfire"):
		var cf: Vector2 = game._screen(poi["campfire"])
		var flick := 0.86 + sin(time * 8.0) * 0.14
		canvas.draw_circle(cf, 52.0 * flick, Color(1.0, 0.62, 0.2, 0.12))
		canvas.draw_circle(cf, 10.0, Color("#4a3c30"))
		canvas.draw_line(cf + Vector2(-9, 3), cf + Vector2(9, -3), Color("#634128"), 3.5)
		canvas.draw_line(cf + Vector2(-9, -3), cf + Vector2(9, 3), Color("#634128"), 3.5)
		canvas.draw_circle(cf + Vector2(0, -2), 6.0 * flick, Color("#ff7e29"))
		canvas.draw_circle(cf + Vector2(0, -3), 3.0 * flick, Color("#fff0a8"))


static func _draw_hall_interior(canvas: CanvasItem, game: Node2D, hall: Dictionary, time: float) -> void:
	var r: Rect2 = hall["rect"]
	var sr := Rect2(game._screen(r.position), r.size)
	var biome := str(hall.get("biome", "plains"))
	var floor_col := Color("#5e432c") if biome == "plains" else (Color("#4f5866") if biome == "ice" else (Color("#b58d58") if biome == "desert" else Color("#4a3d2a")))
	canvas.draw_rect(sr, floor_col)
	# Wooden plank / stone tile strips
	var step := 64.0
	for gy in range(int(r.size.y / step)):
		var y := sr.position.y + float(gy) * step
		canvas.draw_line(Vector2(sr.position.x, y), Vector2(sr.end.x, y), Color(0, 0, 0, 0.16), 2.0)
	# Grand central carpet leading from doorway to hearth/counter
	var carpet := Rect2(sr.get_center().x - 90.0, sr.position.y + 165.0, 180.0, sr.size.y - 175.0)
	canvas.draw_rect(carpet, Color("#6e242a"))
	canvas.draw_rect(Rect2(carpet.position.x + 8, carpet.position.y, 4, carpet.size.y), Color("#d4b15d"))
	canvas.draw_rect(Rect2(carpet.end.x - 12, carpet.position.y, 4, carpet.size.y), Color("#d4b15d"))
	# Warm hearth fireplace on north wall
	var fp: Vector2 = game._screen(hall["fireplace"])
	var flick := 0.85 + sin(time * 8.0) * 0.15
	canvas.draw_circle(fp, 140.0 * flick, Color(1.0, 0.65, 0.25, 0.14))
	canvas.draw_circle(fp, 68.0 * flick, Color(1.0, 0.72, 0.28, 0.18))
	DrawUtils.draw_panel(canvas, Rect2(fp + Vector2(-46, -18), Vector2(92, 36)), Color("#4a474a"), Color("#78726f"), 4, 2, 0)
	canvas.draw_circle(fp + Vector2(0, 4), 16.0 * flick, Color("#ff7e29"))
	canvas.draw_circle(fp + Vector2(0, 2), 8.5 * flick, Color("#fff0a8"))


static func _draw_hall_roof(canvas: CanvasItem, game: Node2D, hall: Dictionary) -> void:
	var r: Rect2 = hall["rect"]
	var sr := Rect2(game._screen(r.position), r.size)
	var roof: Color = hall["roof"]
	# Shaded towering roof covering the hall until heroes step inside the doorway!
	DrawUtils.draw_panel(canvas, sr.grow(10.0), roof, roof.darkened(0.45), 10, 4, 0)
	var ridge_y := sr.get_center().y - 30.0
	canvas.draw_rect(Rect2(sr.position.x - 6, sr.position.y - 6, sr.size.x + 12, ridge_y - sr.position.y), roof.lightened(0.08))
	canvas.draw_line(Vector2(sr.position.x, ridge_y), Vector2(sr.end.x, ridge_y), roof.lightened(0.28), 6.0)
	# Subtle roof shingle stripes
	for sy in range(int(sr.size.y / 64.0)):
		var ly := sr.position.y + float(sy) * 64.0
		canvas.draw_line(Vector2(sr.position.x, ly), Vector2(sr.end.x, ly), Color(0, 0, 0, 0.14), 2.0)
	DrawUtils.draw_pill(canvas, Rect2(sr.get_center().x - 140, sr.end.y - 76, 280, 32), str(hall["name"]) + "  (Entrez !)", Color(0.08, 0.08, 0.1, 0.9), Color("#e5be5c"), Color("#fff0b3"), 13, 8)
	# Highlight wide doorway welcome mat
	var dp: Vector2 = game._screen(hall["door_pos"])
	canvas.draw_rect(Rect2(dp.x - 105, dp.y - 16, 210, 36), Color("#d9a94e", 0.55))


static func _draw_building(canvas: CanvasItem, game: Node2D, b: Dictionary, time: float) -> void:
	var r: Rect2 = b["rect"]
	var sr := Rect2(game._screen(r.position), r.size)
	var kind := str(b.get("kind", "house"))
	var roof: Color = b.get("roof", Color("#7a4534"))
	var biome := str(b.get("biome", "plains"))

	canvas.draw_rect(Rect2(sr.position + Vector2(5, 8), sr.size), Color(0, 0, 0, 0.32))

	match kind:
		"hall_wall":
			DrawUtils.draw_panel(canvas, sr, Color("#574334") if biome == "plains" else Color("#57555e"), Color("#8a745f"), 2, 2, 0)
		"table":
			DrawUtils.draw_panel(canvas, sr, Color("#7d5232"), Color("#452c19"), 5, 2, 0)
			canvas.draw_circle(sr.position + Vector2(36, 22), 7.0, Color("#e8dcc4"))
			canvas.draw_circle(sr.end - Vector2(44, 24), 7.0, Color("#e8dcc4"))
		"counter":
			DrawUtils.draw_panel(canvas, sr, Color("#6e4425"), Color("#3e2412"), 4, 2, 0)
			canvas.draw_rect(Rect2(sr.position + Vector2(8, 6), Vector2(sr.size.x - 16, 8)), Color("#a8784d"))
		"wall":
			DrawUtils.draw_panel(canvas, sr, Color("#66625f"), Color("#948c84"), 2, 2, 0)
		"pillar":
			DrawUtils.draw_panel(canvas, sr, Color("#545258"), Color("#87827d"), 4, 2, 0)
		"house1", "house2", "house3", "archery", "monastery", "barracks", "castle":
			var b_tex := SpriteBank.get_building_tex(kind, biome)
			if b_tex != null:
				SpriteBank.draw_tex(canvas, b_tex, Rect2(sr.position.x - 24, sr.position.y - 68, sr.size.x + 48, sr.size.y + 76), false, Color.WHITE)
			else:
				DrawUtils.draw_panel(canvas, sr, Color("#7d5b3a"), Color("#4a3322"), 6, 2, 0)
		"tower":
			var t_tex := SpriteBank.get_building_tex("tower", biome)
			if t_tex != null:
				SpriteBank.draw_tex(canvas, t_tex, Rect2(sr.position.x - 18, sr.position.y - 76, sr.size.x + 36, sr.size.y + 82), false, Color.WHITE)
			else:
				DrawUtils.draw_panel(canvas, sr, Color("#59565c"), Color("#8a857e"), 8, 2, 0)
				DrawUtils.draw_panel(canvas, sr.grow(-8.0), Color("#47444a"), Color("#948f88"), 6, 1, 0)
				canvas.draw_circle(sr.get_center(), 8.0, Color("#2c292e"))
		"obelisk":
			var glow := 0.65 + sin(time * 3.0) * 0.3
			canvas.draw_circle(sr.get_center(), 28.0, Color(roof.r, roof.g, roof.b, 0.18 * glow))
			DrawUtils.draw_panel(canvas, sr, Color("#4c4f57"), roof, 5, 2, 0)
			canvas.draw_circle(sr.get_center(), 5.5, Color(roof.r, roof.g, roof.b, glow))
		"well":
			canvas.draw_circle(sr.get_center(), 16.0, Color("#73787d"))
			canvas.draw_circle(sr.get_center(), 10.5, Color("#2c5f8a"))
			canvas.draw_arc(sr.get_center(), 16.0, 0.0, TAU, 18, Color("#a5aab0"), 2.0)
			canvas.draw_line(sr.get_center() + Vector2(-14, 0), sr.get_center() + Vector2(14, 0), Color("#63422a"), 3.0)
		"brazier":
			var flick := 0.85 + sin(time * 7.5) * 0.15
			canvas.draw_circle(sr.get_center(), 44.0 * flick, Color(1.0, 0.65, 0.25, 0.15))
			canvas.draw_circle(sr.get_center(), 15.0, Color("#4a5159"))
			canvas.draw_circle(sr.get_center(), 9.0 * flick, Color("#ff8a2b"))
			canvas.draw_circle(sr.get_center(), 4.8 * flick, Color("#fff2ab"))
		"totem":
			DrawUtils.draw_panel(canvas, sr.grow(-4), Color("#6e4c2e"), Color("#3e2817"), 5, 2, 0)
			canvas.draw_circle(sr.get_center(), 7.0, Color("#68e08a"))
			canvas.draw_circle(sr.get_center() + Vector2(-4, -3), 1.8, Color("#ffe86b"))
			canvas.draw_circle(sr.get_center() + Vector2(4, -3), 1.8, Color("#ffe86b"))
		"stall":
			canvas.draw_rect(sr, Color("#6e4c32"))
			var sw := sr.size.x / 5.0
			for i in range(5):
				canvas.draw_rect(Rect2(sr.position.x + float(i) * sw, sr.position.y, sw, sr.size.y * 0.72), roof if i % 2 == 0 else Color("#f5edd6"))
			canvas.draw_rect(Rect2(sr.position.x + 8, sr.end.y - 12, sr.size.x - 16, 10), Color("#8c6540"))
		"windmill":
			var base_r := Rect2(sr.position + Vector2(12, 8), sr.size - Vector2(24, 8))
			DrawUtils.draw_panel(canvas, base_r, Color("#d4c5a9"), Color("#5c4a38"), 8, 2, 0)
			canvas.draw_circle(Vector2(sr.get_center().x, sr.position.y + 16), 20.0, roof)
			# Rotating windmill sails
			var hub := Vector2(sr.get_center().x, sr.position.y + 24)
			canvas.draw_set_transform(hub, time * 1.1, Vector2.ONE)
			for i in range(4):
				var a := float(i) * PI * 0.5
				var dir := Vector2(cos(a), sin(a))
				canvas.draw_line(Vector2.ZERO, dir * 36.0, Color("#6b4426"), 3.2)
				canvas.draw_line(dir * 10.0, dir * 35.0, Color("#f2e8cf"), 7.0)
			canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			canvas.draw_circle(hub, 4.5, Color("#4a3322"))
		_:
			var wall_h := sr.size.y * 0.42
			var roof_h := sr.size.y - wall_h + 6.0
			var wall_col := Color("#d9ccb2") if biome == "plains" else (Color("#8f785f") if biome == "ice" else (Color("#d9b47c") if biome == "desert" else Color("#7d5b3a")))
			var wall_r := Rect2(sr.position.x + 2, sr.end.y - wall_h, sr.size.x - 4, wall_h)
			DrawUtils.draw_panel(canvas, wall_r, wall_col, wall_col.darkened(0.38), 3, 2, 0)
			canvas.draw_rect(Rect2(wall_r.get_center().x - 8, wall_r.end.y - 20, 16, 20), Color("#4f331d"))
			if wall_r.size.x > 64:
				canvas.draw_rect(Rect2(wall_r.position.x + 12, wall_r.position.y + 8, 12, 11), Color("#ffd97d"))
				canvas.draw_rect(Rect2(wall_r.end.x - 24, wall_r.position.y + 8, 12, 11), Color("#ffd97d"))
			var roof_r := Rect2(sr.position.x - 4, sr.position.y - 6, sr.size.x + 8, roof_h)
			DrawUtils.draw_panel(canvas, roof_r, roof, roof.darkened(0.38), 6 if kind != "adobe" else 2, 2, 0)
			canvas.draw_line(Vector2(roof_r.position.x + 6, roof_r.position.y + roof_r.size.y * 0.45), Vector2(roof_r.end.x - 6, roof_r.position.y + roof_r.size.y * 0.45), roof.lightened(0.22), 3.0)
			if kind == "tavern":
				DrawUtils.draw_pill(canvas, Rect2(sr.get_center().x - 26, wall_r.position.y - 18, 52, 16), "AUBERGE", Color(0.16, 0.1, 0.06, 0.92), Color("#e5be5c"), Color("#fff0b3"), 8, 4)
			elif kind == "house" or kind == "lodge":
				var ch_p := Vector2(roof_r.end.x - 14, roof_r.position.y - 6)
				canvas.draw_rect(Rect2(ch_p.x - 6, ch_p.y, 12, 16), Color("#59524c"))
				# Animated drifting chimney smoke
				for si in range(2):
					var sp_off := fmod(time * 0.9 + float(si) * 0.5, 1.0)
					canvas.draw_circle(ch_p + Vector2(sin(time * 2.0 + float(si)) * 4.0 + sp_off * 8.0, -sp_off * 24.0), 4.0 + sp_off * 4.0, Color(0.85, 0.85, 0.88, (1.0 - sp_off) * 0.35))


static func _draw_prop(canvas: CanvasItem, prop: Dictionary, sp: Vector2, time: float) -> void:
	var kind := str(prop["kind"])
	var base_scale := float(prop.get("scale", 1.0))
	# Make forest trees & natural landmarks feel MASSIVE & majestic!
	var is_big_nature := kind in ["tree_oak", "tree_birch", "tree_pine", "tree_willow", "tree_dead", "tree_frost", "tree_jungle", "palm", "giant_mushroom", "ice_crystal"]
	var s := base_scale * (2.6 if is_big_nature else 1.35)
	var phase := float(prop.get("seed", 0.0)) * TAU
	var sway := sin(time * 1.4 + phase) * 2.2 * s

	# Use Tiny Swords animated swaying trees & stumps!
	var t_sheet := SpriteBank.get_tree_sheet(kind)
	if not t_sheet.is_empty():
		var t_tex: Texture2D = t_sheet["tex"]
		var t_idx := int(time * 3.5 + phase * 2.0) % int(t_sheet["cols"])
		var t_tint := Color.WHITE
		if kind == "tree_frost":
			t_tint = Color(0.84, 0.96, 1.08)
		elif kind == "tree_jungle":
			t_tint = Color(0.76, 1.0, 0.78)
		elif kind == "tree_birch":
			t_tint = Color(1.06, 1.04, 0.9)
		var aspect := float(t_sheet["fh"]) / float(t_sheet["fw"])
		var tw := 196.0 * base_scale
		var th := tw * aspect
		if not bool(prop.get("is_border", false)):
			canvas.draw_circle(sp + Vector2(0, 12.0 * base_scale), 38.0 * base_scale, Color(0, 0, 0, 0.22))
		SpriteBank.draw_sheet_frame(canvas, t_tex, int(t_sheet["fw"]), int(t_sheet["fh"]), t_idx, sp + Vector2(0, -th * 0.34), Vector2(tw, th), phase > PI, t_tint)
		return
	if kind == "stump":
		var st_tex := SpriteBank.get_stump_tex(float(prop.get("seed", 0.0)))
		if st_tex != null:
			SpriteBank.draw_tex(canvas, st_tex, Rect2(sp.x - 42, sp.y - 52, 84, 112), false, Color.WHITE)
			return
	if kind == "rock":
		var rk_tex := SpriteBank.get_rock_tex(float(prop.get("seed", 0.0)))
		if rk_tex != null:
			var rw := 44.0 * base_scale
			SpriteBank.draw_tex(canvas, rk_tex, Rect2(sp.x - rw * 0.5, sp.y - rw * 0.65, rw, rw), false, Color.WHITE)
			return

	match kind:
		"tree_birch":
			canvas.draw_circle(sp + Vector2(4, 15) * s, 18.0 * s, Color(0, 0, 0, 0.2))
			canvas.draw_rect(Rect2(sp + Vector2(-3.5, 0) * s, Vector2(7, 20) * s), Color("#e8e4dc"))
			canvas.draw_rect(Rect2(sp + Vector2(-3.5, 6) * s, Vector2(4, 2) * s), Color("#3b3a36"))
			canvas.draw_circle(sp + Vector2(sway * 0.5, -6) * s, 16.0 * s, Color("#6e9c42"))
			canvas.draw_circle(sp + Vector2(-5 + sway * 0.7, -12) * s, 11.0 * s, Color("#96bf54"))
		"tree_pine":
			canvas.draw_circle(sp + Vector2(4, 14) * s, 16.0 * s, Color(0, 0, 0, 0.22))
			canvas.draw_rect(Rect2(sp + Vector2(-3.5, 2) * s, Vector2(7, 16) * s), Color("#593a24"))
			for layer in range(3):
				var ly := -float(layer) * 10.0 * s
				var lw := (19.0 - float(layer) * 4.5) * s
				canvas.draw_colored_polygon(PackedVector2Array([sp + Vector2(-lw, 4.0 * s + ly), sp + Vector2(sway * 0.4, -18.0 * s + ly), sp + Vector2(lw, 4.0 * s + ly)]), Color("#1f4a2e") if layer < 2 else Color("#2f6e3f"))
		"tree_willow":
			canvas.draw_circle(sp + Vector2(4, 15) * s, 20.0 * s, Color(0, 0, 0, 0.22))
			canvas.draw_rect(Rect2(sp + Vector2(-4.5, 2) * s, Vector2(9, 18) * s), Color("#5c432c"))
			canvas.draw_circle(sp + Vector2(sway * 0.4, -8) * s, 18.0 * s, Color("#498249"))
			for vi in range(-2, 3):
				var vx := float(vi) * 6.5 * s
				canvas.draw_line(sp + Vector2(vx, -6 * s), sp + Vector2(vx + sway * 0.8, 12 * s), Color("#3c733d"), 2.4 * s)
		"tree_dead":
			canvas.draw_line(sp + Vector2(0, 12) * s, sp + Vector2(0, -18) * s, Color("#4f3e32"), 5.0 * s)
			canvas.draw_line(sp + Vector2(0, -4) * s, sp + Vector2(-12, -16) * s, Color("#4f3e32"), 3.0 * s)
			canvas.draw_line(sp + Vector2(0, -10) * s, sp + Vector2(11, -20) * s, Color("#4f3e32"), 2.8 * s)
		"stump":
			canvas.draw_circle(sp + Vector2(0, 4) * s, 9.0 * s, Color("#5e4028"))
			canvas.draw_circle(sp + Vector2(0, 1) * s, 7.0 * s, Color("#b8956a"))
		"giant_mushroom":
			canvas.draw_circle(sp + Vector2(2, 10) * s, 10.0 * s, Color(0, 0, 0, 0.22))
			canvas.draw_rect(Rect2(sp + Vector2(-4, -4) * s, Vector2(8, 14) * s), Color("#e6dcc8"))
			canvas.draw_circle(sp + Vector2(0, -6) * s, 11.0 * s, Color("#c9424b"))
			canvas.draw_circle(sp + Vector2(-4, -9) * s, 2.5 * s, Color("#fff5e6"))
			canvas.draw_circle(sp + Vector2(5, -7) * s, 2.0 * s, Color("#fff5e6"))
		"tree_frost":
			canvas.draw_circle(sp + Vector2(4, 14) * s, 18.0 * s, Color(0, 0, 0, 0.2))
			canvas.draw_rect(Rect2(sp + Vector2(-4, 2) * s, Vector2(8, 16) * s), Color("#5a4435"))
			for layer in range(3):
				var ly := -float(layer) * 10.0 * s
				var lw := (20.0 - float(layer) * 4.5) * s
				canvas.draw_colored_polygon(PackedVector2Array([sp + Vector2(-lw, 4.0 * s + ly), sp + Vector2(sway * 0.5, -18.0 * s + ly), sp + Vector2(lw, 4.0 * s + ly)]), Color("#2c5461") if layer != 2 else Color("#dcecf5"))
		"ice_crystal":
			canvas.draw_circle(sp + Vector2(0, 6) * s, 12.0 * s, Color(0.3, 0.7, 0.9, 0.22))
			canvas.draw_colored_polygon(PackedVector2Array([sp + Vector2(-8 * s, 6 * s), sp + Vector2(-2 * s, -22 * s), sp + Vector2(6 * s, -8 * s), sp + Vector2(9 * s, 6 * s)]), Color("#73d2f2"))
			canvas.draw_line(sp + Vector2(-2 * s, -22 * s), sp + Vector2(0, 6 * s), Color("#e6f9ff"), 2.0)
		"stalagmite":
			canvas.draw_colored_polygon(PackedVector2Array([sp + Vector2(-9 * s, 8 * s), sp + Vector2(0, -18 * s), sp + Vector2(9 * s, 8 * s)]), Color("#6b7f91"))
		"cactus", "cactus_flower":
			canvas.draw_circle(sp + Vector2(2, 10) * s, 10.0 * s, Color(0, 0, 0, 0.2))
			DrawUtils.draw_panel(canvas, Rect2(sp + Vector2(-5.5, -20) * s, Vector2(11, 30) * s), Color("#46874b"), Color("#2c5930"), 5, 1, 0)
			DrawUtils.draw_panel(canvas, Rect2(sp + Vector2(-13, -12) * s, Vector2(8, 12) * s), Color("#46874b"), Color("#2c5930"), 4, 1, 0)
			DrawUtils.draw_panel(canvas, Rect2(sp + Vector2(5, -16) * s, Vector2(8, 12) * s), Color("#46874b"), Color("#2c5930"), 4, 1, 0)
			if kind == "cactus_flower":
				canvas.draw_circle(sp + Vector2(0, -21) * s, 4.0 * s, Color("#ff70a6"))
		"palm":
			canvas.draw_circle(sp + Vector2(4, 12) * s, 14.0 * s, Color(0, 0, 0, 0.2))
			canvas.draw_line(sp + Vector2(0, 12) * s, sp + Vector2(sway, -22 * s), Color("#8c6239"), 6.5 * s)
			var crown := sp + Vector2(sway, -22 * s)
			for i in range(5):
				var a := TAU * float(i) / 5.0 + 0.3
				canvas.draw_line(crown, crown + Vector2(cos(a) * 20.0, sin(a) * 12.0) * s, Color("#498f3f"), 4.2 * s)
		"tree_jungle":
			canvas.draw_circle(sp + Vector2(5, 16) * s, 24.0 * s, Color(0, 0, 0, 0.28))
			canvas.draw_rect(Rect2(sp + Vector2(-5.5, 2) * s, Vector2(11, 20) * s), Color("#4d331d"))
			canvas.draw_circle(sp + Vector2(sway * 0.4, -5) * s, 23.0 * s, Color("#123d1c"))
			canvas.draw_circle(sp + Vector2(-8 + sway * 0.6, -10) * s, 15.0 * s, Color("#1c5928"))
			canvas.draw_circle(sp + Vector2(8 + sway * 0.6, -9) * s, 14.0 * s, Color("#1f612d"))
			canvas.draw_circle(sp + Vector2(0 + sway, -15) * s, 12.0 * s, Color("#2f7d3a"))
		"tent":
			canvas.draw_colored_polygon(PackedVector2Array([sp + Vector2(-24, 14) * s, sp + Vector2(0, -18) * s, sp + Vector2(24, 14) * s]), Color("#9c4438"))
			canvas.draw_colored_polygon(PackedVector2Array([sp + Vector2(-7, 14) * s, sp + Vector2(0, 0) * s, sp + Vector2(7, 14) * s]), Color("#2e1f1c"))
		"cart":
			DrawUtils.draw_panel(canvas, Rect2(sp + Vector2(-18, -8) * s, Vector2(36, 18) * s), Color("#8c6239"), Color("#4d331d"), 3, 2, 0)
			canvas.draw_circle(sp + Vector2(-12, 11) * s, 6.0 * s, Color("#4a3322"))
			canvas.draw_circle(sp + Vector2(12, 11) * s, 6.0 * s, Color("#4a3322"))
		"gravestone":
			DrawUtils.draw_panel(canvas, Rect2(sp + Vector2(-8, -14) * s, Vector2(16, 20) * s), Color("#8f9499"), Color("#4a4e52"), 6, 1, 0)
			canvas.draw_line(sp + Vector2(0, -9) * s, sp + Vector2(0, -2) * s, Color("#595e63"), 2.0)
			canvas.draw_line(sp + Vector2(-4, -6) * s, sp + Vector2(4, -6) * s, Color("#595e63"), 2.0)
		"statue":
			DrawUtils.draw_panel(canvas, Rect2(sp + Vector2(-10, -4) * s, Vector2(20, 12) * s), Color("#7d8085"), Color("#4a4d52"), 3, 1, 0)
			canvas.draw_circle(sp + Vector2(0, -14) * s, 7.0 * s, Color("#a3a7ad"))
			canvas.draw_rect(Rect2(sp + Vector2(-5, -10) * s, Vector2(10, 10) * s), Color("#91959c"))
		"signpost":
			canvas.draw_rect(Rect2(sp + Vector2(-2.5, -18) * s, Vector2(5, 28) * s), Color("#6b4426"))
			canvas.draw_rect(Rect2(sp + Vector2(-14, -14) * s, Vector2(28, 7) * s), Color("#a67746"))
			canvas.draw_rect(Rect2(sp + Vector2(-10, -5) * s, Vector2(22, 6) * s), Color("#94693c"))
		_:
			canvas.draw_circle(sp + Vector2(5, 16) * s, 20.0 * s, Color(0, 0, 0, 0.22))
			canvas.draw_rect(Rect2(sp + Vector2(-4.5, 2) * s, Vector2(9, 20) * s), Color("#5a3e28"))
			canvas.draw_circle(sp + Vector2(sway * 0.4, -2) * s, 20.0 * s, Color("#1f452c"))
			canvas.draw_circle(sp + Vector2(-6 + sway * 0.6, -7) * s, 14.0 * s, Color("#2c5e38"))
			canvas.draw_circle(sp + Vector2(6 + sway * 0.6, -6) * s, 13.0 * s, Color("#275433"))
			canvas.draw_circle(sp + Vector2(-2 + sway, -12) * s, 11.0 * s, Color("#3e7d45"))


static func _draw_decoration(canvas: CanvasItem, game: Node2D, dec: Dictionary, view_size: Vector2, time: float) -> void:
	var sp: Vector2 = game._screen(dec["pos"])
	if sp.x < -40 or sp.x > view_size.x + 40 or sp.y < -40 or sp.y > view_size.y + 40:
		return
	var kind := str(dec["kind"])
	var sz := float(dec["size"])
	var col: Color = dec["color"]
	match kind:
		"tuft":
			var sway := sin(time * 2.2 + float(dec["pos"].x) * 0.02) * 2.0
			canvas.draw_line(sp, sp + Vector2(-sz * 0.5 + sway, -sz), col, 1.8)
			canvas.draw_line(sp, sp + Vector2(sway * 0.7, -sz * 1.15), col.lightened(0.12), 1.8)
			canvas.draw_line(sp, sp + Vector2(sz * 0.5 + sway, -sz * 0.9), col, 1.8)
		"wildflower_patch", "flower":
			canvas.draw_circle(sp + Vector2(-4, 2), sz * 0.55, Color("#2f572c"))
			canvas.draw_circle(sp, sz * 0.5, col)
			canvas.draw_circle(sp + Vector2(5, 3), sz * 0.42, col.lightened(0.12))
			canvas.draw_circle(sp, sz * 0.2, Color("#fff4b3"))
		"glow_mushroom":
			canvas.draw_circle(sp, sz * 1.8, Color(col.r, col.g, col.b, 0.2))
			canvas.draw_circle(sp, sz * 0.65, col)
		"pebble":
			canvas.draw_circle(sp + Vector2(0, 1.5), sz * 0.75, Color(0, 0, 0, 0.2))
			canvas.draw_circle(sp, sz * 0.72, col)
		"layered_rock", "rock":
			var rk_tex := SpriteBank.get_rock_tex(dec["pos"].x * 0.01)
			if rk_tex != null:
				SpriteBank.draw_tex(canvas, rk_tex, Rect2(sp.x - sz * 1.5, sp.y - sz * 1.5, sz * 3.0, sz * 3.0), false, col.lightened(0.35))
			else:
				canvas.draw_circle(sp + Vector2(1, 4), sz, Color(0, 0, 0, 0.26))
				canvas.draw_circle(sp, sz * 0.88, col)
				canvas.draw_circle(sp + Vector2(-sz * 0.25, -sz * 0.25), sz * 0.5, col.lightened(0.24))
		"bush":
			var b_sheet := SpriteBank.get_bush_sheet(dec["pos"].y * 0.01)
			if not b_sheet.is_empty():
				var b_idx := int(time * 3.2 + dec["pos"].x * 0.05) % int(b_sheet["cols"])
				SpriteBank.draw_sheet_frame(canvas, b_sheet["tex"], int(b_sheet["fw"]), int(b_sheet["fh"]), b_idx, sp, Vector2(sz * 4.2, sz * 4.2), false, col.lightened(0.4))
			else:
				canvas.draw_circle(sp + Vector2(0, 4), sz * 0.95, Color(0, 0, 0, 0.24))
				canvas.draw_circle(sp, sz * 0.82, col.darkened(0.15))
				canvas.draw_circle(sp + Vector2(-sz * 0.3, -sz * 0.22), sz * 0.55, col)
				canvas.draw_circle(sp + Vector2(sz * 0.32, -sz * 0.14), sz * 0.45, col.lightened(0.08))
		"snow_drift":
			canvas.draw_circle(sp, sz * 0.85, col)
			canvas.draw_circle(sp + Vector2(sz * 0.45, 2), sz * 0.65, col.lightened(0.08))
		"dune":
			canvas.draw_arc(sp, sz, PI * 0.15, PI * 0.85, 10, col, 3.0)
		"pond":
			canvas.draw_circle(sp, sz, col)
			canvas.draw_circle(sp + Vector2(-sz * 0.25, -sz * 0.2), sz * 0.45, col.lightened(0.25))
		"crate":
			DrawUtils.draw_panel(canvas, Rect2(sp - Vector2(sz * 0.6, sz * 0.6), Vector2(sz * 1.2, sz * 1.2)), col, col.darkened(0.4), 2, 1, 0)


static func _draw_reliquary(canvas: CanvasItem, game: Node2D, world_pos: Vector2, time: float) -> void:
	var rel_sp: Vector2 = game._screen(world_pos)
	for i in range(8):
		var a := time * 0.9 + TAU * float(i) / 8.0
		canvas.draw_line(rel_sp, rel_sp + Vector2(cos(a), sin(a)) * (30.0 + sin(time * 4.0 + float(i)) * 7.0), Color(1.0, 0.88, 0.42, 0.45), 3.0)
	canvas.draw_circle(rel_sp, 26.0 + sin(time * 5.0) * 3.0, Color(1.0, 0.85, 0.3, 0.28))
	var chest_frames := SpriteBank.get_0x72_chest_frames()
	if not chest_frames.is_empty():
		var c_idx := int(time * 3.0) % chest_frames.size()
		SpriteBank.draw_tex(canvas, chest_frames[c_idx], Rect2(rel_sp.x - 22.0, rel_sp.y - 22.0, 44.0, 44.0), false, Color.WHITE)
	else:
		canvas.draw_circle(rel_sp, 14.0, Color("#f4d35e"))
		DrawUtils.draw_icon(canvas, "crown", rel_sp + Vector2(0, -1), 16.0, Color("#fff8d6"))
	if game._party_near(world_pos, 85.0):
		DrawUtils.draw_pill(canvas, Rect2(rel_sp + Vector2(-108, -50), Vector2(216, 24)), "Entree / RB : Ramasser", Color(0.08, 0.08, 0.1, 0.92), Color("#f4d35e"), Color("#fff0a8"), 12, 7)


static func _draw_ambient_particles(canvas: CanvasItem, view_size: Vector2, biome: String, time: float) -> void:
	var amb_col: Color = WorldGen.BIOME_INFO[biome]["ambient"]
	var count := 22 if biome == "ice" else 16
	for i in range(count):
		var px := 0.0
		var py := 0.0
		var alpha := 0.55
		var rad := 2.2
		if biome == "ice":
			px = fmod(float(i * 173) + time * 18.0 + sin(time + float(i)) * 24.0, view_size.x)
			py = fmod(float(i * 119) + time * 42.0, view_size.y)
			rad = 2.6
			alpha = 0.65
		elif biome == "desert":
			px = fmod(float(i * 167) + time * 64.0, view_size.x)
			py = fmod(float(i * 113) + sin(time * 0.9 + float(i)) * 18.0, view_size.y)
			rad = 2.0
			alpha = 0.42
		else:
			px = fmod(float(i * 197 + 40) + sin(time * 0.45 + float(i)) * 45.0, view_size.x)
			py = fmod(float(i * 263 + 30) + cos(time * 0.5 + float(i) * 1.3) * 38.0, view_size.y)
			alpha = (sin(time * 2.4 + float(i) * 1.7) * 0.5 + 0.5) * 0.62
			canvas.draw_circle(Vector2(px, py), 6.0, Color(amb_col.r, amb_col.g, amb_col.b, alpha * 0.24))
		canvas.draw_circle(Vector2(px, py), rad, Color(amb_col.r, amb_col.g, amb_col.b, alpha))


static func _draw_player_projectiles(canvas: CanvasItem, game: Node2D, time: float) -> void:
	var fire_sheet := SpriteBank.get_fx_sheet("fire")
	for proj in game.player_projectiles:
		var p_sp: Vector2 = game._screen(proj["pos"])
		var dir: Vector2 = proj["dir"]
		var ang := dir.angle()
		var perp := Vector2(-dir.y, dir.x)
		var kind := str(proj["kind"])
		match kind:
			"pierce_arrow":
				var tail := p_sp - dir * 56.0
				canvas.draw_line(tail, p_sp, Color(0.32, 1.0, 0.56, 0.45), 14.0)
				canvas.draw_line(p_sp - dir * 40.0, p_sp, Color(0.68, 1.0, 0.78, 0.85), 6.0)
				canvas.draw_line(p_sp - dir * 28.0, p_sp, Color(1.0, 1.0, 1.0, 0.96), 2.8)
				var head := PackedVector2Array([
					p_sp + dir * 18.0,
					p_sp - dir * 8.0 + perp * 10.0,
					p_sp - dir * 8.0 - perp * 10.0,
				])
				canvas.draw_colored_polygon(head, Color("#e8ffe8"))
				canvas.draw_arc(p_sp, 12.0 + sin(time * 24.0) * 2.0, ang - 1.1, ang + 1.1, 10, Color(0.75, 1.0, 0.82, 0.8), 2.0)
			"cone_arrow":
				canvas.draw_line(p_sp - dir * 36.0, p_sp, Color(0.55, 1.0, 0.65, 0.45), 5.0)
				canvas.draw_line(p_sp - dir * 24.0, p_sp, Color("#e6d8a8"), 2.4)
				var tip := PackedVector2Array([
					p_sp + dir * 10.0,
					p_sp - dir * 4.0 + perp * 5.0,
					p_sp - dir * 4.0 - perp * 5.0,
				])
				canvas.draw_colored_polygon(tip, Color("#fff8d6"))
			"fireball":
				canvas.draw_circle(p_sp, 28.0 + sin(time * 22.0) * 3.0, Color(1.0, 0.42, 0.10, 0.30))
				canvas.draw_line(p_sp - dir * 32.0, p_sp, Color(1.0, 0.38, 0.08, 0.58), 18.0)
				if not fire_sheet.is_empty():
					var f_idx := int(time * 16.0) % int(fire_sheet["cols"])
					SpriteBank.draw_sheet_frame(canvas, fire_sheet["tex"], int(fire_sheet["fw"]), int(fire_sheet["fh"]), f_idx, p_sp, Vector2(54, 54), false, Color(1, 0.95, 0.82, 0.95))
				canvas.draw_circle(p_sp, 14.0, Color(1.0, 0.56, 0.16, 0.85))
				canvas.draw_circle(p_sp, 9.5, Color(1.0, 0.96, 0.72, 0.98))


static func draw_effects(canvas: CanvasItem, game: Node2D) -> void:
	for effect in game.effects:
		var duration := maxf(0.001, float(effect["duration"]))
		var progress := clampf(1.0 - float(effect["time"]) / duration, 0.0, 1.0)
		var color: Color = effect["color"]
		var alpha := 1.0 - progress
		var start: Vector2 = game._screen(effect["start"])
		var finish: Vector2 = game._screen(effect["finish"])
		var rad := float(effect["radius"])
		match str(effect["kind"]):
			"ring":
				var radius := maxf(2.0, rad * progress)
				canvas.draw_arc(start, radius, 0.0, TAU, 32, Color(color.r, color.g, color.b, alpha * 0.9), maxf(1.5, 6.0 * alpha))
				canvas.draw_arc(start, radius * 0.82, 0.0, TAU, 28, Color(1.0, 1.0, 1.0, alpha * 0.6), maxf(1.0, 2.6 * alpha))
			"projectile":
				var proj_pos := start.lerp(finish, progress)
				var tail_pos := start.lerp(finish, maxf(0.0, progress - 0.34))
				canvas.draw_line(tail_pos, proj_pos, Color(color.r, color.g, color.b, alpha * 0.92), 6.0)
				canvas.draw_line(tail_pos, proj_pos, Color(1, 1, 1, alpha * 0.85), 2.4)
				canvas.draw_circle(proj_pos, 11.0 * (1.0 - progress * 0.25), Color(color.r, color.g, color.b, alpha * 0.4))
				canvas.draw_circle(proj_pos, 6.0 * (1.0 - progress * 0.25), Color(1, 1, 1, alpha))
			"slash":
				var aim := (finish - start).angle()
				var span := 1.35
				var sweep_pos := start.lerp(finish, minf(1.0, progress * 1.15))
				canvas.draw_arc(sweep_pos, maxf(20.0, rad * 1.3), aim - span * 0.65, aim + span * 0.65, 16, Color(color.r, color.g, color.b, alpha * 0.95), maxf(2.0, 9.0 * alpha))
				canvas.draw_arc(sweep_pos, maxf(22.0, rad * 1.42), aim - span * 0.48, aim + span * 0.48, 14, Color(1, 1, 1, alpha * 0.85), maxf(1.2, 3.6 * alpha))
			"dash":
				var dir := (finish - start).normalized()
				var perp := Vector2(-dir.y, dir.x)
				for offset in [-9.0, 0.0, 9.0]:
					var w := 7.0 if offset == 0.0 else 3.0
					canvas.draw_line(start + perp * offset, finish + perp * offset, Color(color.r, color.g, color.b, alpha * (0.85 if offset == 0.0 else 0.5)), maxf(1.0, w * alpha))
				var dust_fx := SpriteBank.get_fx_sheet("dust")
				if not dust_fx.is_empty():
					var d_idx := int(progress * float(dust_fx["cols"]))
					SpriteBank.draw_sheet_frame(canvas, dust_fx["tex"], int(dust_fx["fw"]), int(dust_fx["fh"]), d_idx, start, Vector2(72, 72), false, Color(1, 1, 1, alpha))
			# --- ARCHER ---
			"pierce_beam":
				var dir := (finish - start).normalized()
				var tip := start.lerp(finish, minf(1.0, progress * 1.6))
				var perp := Vector2(-dir.y, dir.x)
				canvas.draw_line(start, tip, Color(color.r, color.g, color.b, alpha * 0.5), maxf(2.0, 18.0 * alpha))
				canvas.draw_line(start, tip, Color(1.0, 1.0, 1.0, alpha * 0.95), maxf(1.5, 6.0 * alpha))
				# Bold arrowhead
				canvas.draw_colored_polygon(PackedVector2Array([tip + dir * 18.0, tip - dir * 10.0 + perp * 12.0, tip - dir * 10.0 - perp * 12.0]), Color(1.0, 1.0, 0.9, alpha))
			"arrow_cone":
				var c_dir := (finish - start).normalized()
				var c_ang := c_dir.angle()
				var c_rad := maxf(40.0, rad * minf(1.0, progress * 1.6))
				var half_c := 0.60
				var fan := PackedVector2Array([start])
				for fi in range(13):
					var fa := c_ang - half_c + (2.0 * half_c) * (float(fi) / 12.0)
					fan.append(start + Vector2(cos(fa), sin(fa)) * c_rad)
				canvas.draw_colored_polygon(fan, Color(color.r, color.g, color.b, alpha * 0.22))
				canvas.draw_arc(start, c_rad, c_ang - half_c, c_ang + half_c, 22, Color(color.r, color.g, color.b, alpha * 0.85), maxf(2.0, 5.0 * alpha))
				canvas.draw_arc(start, c_rad * 0.65, c_ang - half_c * 0.92, c_ang + half_c * 0.92, 18, Color(1.0, 1.0, 0.9, alpha * 0.58), maxf(1.2, 2.5 * alpha))
			"arrow_rain":
				canvas.draw_arc(start, rad * 0.85, 0.0, TAU, 36, Color(color.r, color.g, color.b, alpha * 0.65), 4.0)
				for ai in range(18):
					var ang := float(ai) * 2.399
					var dist := sqrt(float(ai + 1) / 18.0) * rad * 0.82
					var fall_t := clampf(progress * 1.4 - float(ai) * 0.03, 0.0, 1.0)
					var land := start + Vector2(cos(ang), sin(ang)) * dist
					var sky := land + Vector2(-45, -180)
					var ap := sky.lerp(land, fall_t)
					canvas.draw_line(ap + Vector2(-10, -32), ap, Color(color.r, color.g, color.b, alpha * 0.9), 4.2)
					canvas.draw_line(ap + Vector2(-8, -24), ap, Color(1, 1, 1, alpha * 0.9), 2.0)
					if fall_t > 0.9:
						canvas.draw_arc(land, 14.0 * (fall_t - 0.8) * 5.0, 0.0, TAU, 12, Color(1, 1, 0.8, alpha * 0.6), 2.0)
			# --- MAGE ---
			"arcane_bolt":
				var head := start.lerp(finish, progress)
				var mid := start.lerp(head, 0.5) + Vector2(sin(progress * 26.0) * 18.0, cos(progress * 22.0) * 18.0)
				canvas.draw_line(start, mid, Color(color.r, color.g, color.b, alpha * 0.95), 7.0)
				canvas.draw_line(mid, head, Color(1, 1, 1, alpha), 4.0)
				canvas.draw_circle(head, 16.0 * (1.0 - progress * 0.3), Color(color.r, color.g, color.b, alpha * 0.7))
			"arcane_burst":
				var br := maxf(4.0, rad * pow(progress, 0.65))
				canvas.draw_circle(start, br, Color(color.r, color.g, color.b, alpha * 0.28))
				canvas.draw_arc(start, br, 0.0, TAU, 32, Color(color.r, color.g, color.b, alpha * 0.95), maxf(2.0, 7.0 * alpha))
				for li in range(8):
					var la := TAU * float(li) / 8.0 + progress * 1.8
					canvas.draw_line(start, start + Vector2(cos(la), sin(la)) * br, Color(0.9, 0.95, 1.0, alpha * 0.85), maxf(1.5, 4.0 * alpha))
				var exp_fx := SpriteBank.get_fx_sheet("explosion")
				if not exp_fx.is_empty():
					var ex_idx := int(progress * float(exp_fx["cols"]))
					SpriteBank.draw_sheet_frame(canvas, exp_fx["tex"], int(exp_fx["fw"]), int(exp_fx["fh"]), ex_idx, start, Vector2(rad * 2.1, rad * 2.1), false, Color(0.75, 0.88, 1.0, alpha))
			"arcane_nova":
				var nr := maxf(8.0, rad * pow(progress, 0.55))
				canvas.draw_circle(start, nr, Color(color.r, color.g, color.b, alpha * 0.24))
				canvas.draw_arc(start, nr, 0.0, TAU, 40, Color(color.r, color.g, color.b, alpha), maxf(2.0, 10.0 * alpha))
				canvas.draw_arc(start, nr * 0.65, -progress * 4.0, -progress * 4.0 + TAU, 32, Color(1, 1, 1, alpha * 0.85), maxf(1.5, 5.0 * alpha))
				# Rotating arcane star mandala
				var pts := PackedVector2Array()
				for si in range(12):
					var sa := progress * 3.5 + TAU * float(si) / 12.0
					pts.append(start + Vector2(cos(sa), sin(sa)) * (nr * (0.95 if si % 2 == 0 else 0.42)))
				pts.append(pts[0])
				canvas.draw_polyline(pts, Color(0.85, 0.92, 1.0, alpha * 0.9), 3.0)
			# --- ASSASSIN ---
			"cross_slash":
				var len_s := rad * minf(1.0, progress * 2.2)
				canvas.draw_line(start + Vector2(-len_s, -len_s), start + Vector2(len_s, len_s), Color(color.r, color.g, color.b, alpha), maxf(2.0, 13.0 * alpha))
				canvas.draw_line(start + Vector2(-len_s, -len_s), start + Vector2(len_s, len_s), Color(1, 0.92, 0.94, alpha), maxf(1.0, 4.5 * alpha))
				canvas.draw_line(start + Vector2(len_s, -len_s), start + Vector2(-len_s, len_s), Color(color.r, color.g, color.b, alpha), maxf(2.0, 13.0 * alpha))
				canvas.draw_line(start + Vector2(len_s, -len_s), start + Vector2(-len_s, len_s), Color(1, 0.92, 0.94, alpha), maxf(1.0, 4.5 * alpha))
			"smoke_bomb":
				for pi in range(9):
					var pa := TAU * float(pi) / 9.0
					var dist := rad * 0.68 * progress
					var p_rad := (28.0 + float(pi % 3) * 14.0) * (0.5 + progress * 0.7)
					canvas.draw_circle(start + Vector2(cos(pa), sin(pa)) * dist, p_rad, Color(0.32, 0.14, 0.46, alpha * 0.55))
				canvas.draw_circle(start, 36.0 * (0.6 + progress * 0.8), Color(0.75, 0.42, 0.98, alpha * 0.4))
			# --- BARBARIAN TOTEM FEED ---
			"totem_feed":
				var tf_head := start.lerp(finish, minf(1.0, progress * 1.6))
				canvas.draw_line(start, tf_head, Color(1.0, 0.45, 0.18, alpha * 0.65), maxf(2.0, 8.0 * alpha))
				canvas.draw_line(start, tf_head, Color(1.0, 0.88, 0.42, alpha * 0.95), maxf(1.2, 3.2 * alpha))
				canvas.draw_circle(tf_head, 6.0 * (1.0 - progress * 0.3), Color(1.0, 0.82, 0.35, alpha))
			# --- PRIEST ---
			"priest_link":
				var head_l := start.lerp(finish, minf(1.0, progress * 1.8))
				canvas.draw_line(start, head_l, Color(1.0, 0.90, 0.42, alpha * 0.48), maxf(3.0, 14.0 * alpha))
				canvas.draw_line(start, head_l, Color(1.0, 0.98, 0.82, alpha * 0.95), maxf(1.5, 5.0 * alpha))
				DrawUtils.draw_icon(canvas, "star", head_l, 16.0 * (0.8 + progress * 0.5), Color(1.0, 0.95, 0.62, alpha))
			"heal_beam":
				var bw := maxf(4.0, rad * (1.0 - progress * 0.35))
				canvas.draw_rect(Rect2(start.x - bw * 0.5, start.y - 340.0, bw, 355.0), Color(color.r, color.g, color.b, alpha * 0.32))
				canvas.draw_rect(Rect2(start.x - bw * 0.22, start.y - 340.0, bw * 0.44, 355.0), Color(1, 1, 0.92, alpha * 0.62))
				canvas.draw_arc(start, rad * (0.6 + progress * 0.6), 0.0, TAU, 28, Color(1, 0.96, 0.7, alpha), 3.5)
				var h_fx := SpriteBank.get_fx_sheet("heal")
				if not h_fx.is_empty():
					var h_idx := int(progress * float(h_fx["cols"]))
					SpriteBank.draw_sheet_frame(canvas, h_fx["tex"], int(h_fx["fw"]), int(h_fx["fh"]), h_idx, start + Vector2(0, -16), Vector2(140, 140), false, Color(1, 1, 1, alpha))
			"sanctuary_dome":
				var sr := rad * (0.45 + progress * 0.55)
				canvas.draw_circle(start, sr, Color(1.0, 0.92, 0.52, alpha * 0.2))
				canvas.draw_arc(start, sr, 0.0, TAU, 40, Color(1.0, 0.9, 0.45, alpha), maxf(2.5, 9.0 * alpha))
				canvas.draw_arc(start, sr * 0.72, 0.0, TAU, 32, Color(1, 1, 1, alpha * 0.8), 3.5)
				canvas.draw_rect(Rect2(start.x - 10, start.y - 32, 20, 64), Color(1, 0.96, 0.7, alpha * 0.65))
				canvas.draw_rect(Rect2(start.x - 32, start.y - 10, 64, 20), Color(1, 0.96, 0.7, alpha * 0.65))
			# --- ENGINEER ---
			"trap_drop":
				var r_t := rad * progress
				canvas.draw_arc(start, r_t, 0.0, TAU, 16, Color(color.r, color.g, color.b, alpha), 4.0)
				for gi in range(6):
					var ga := progress * 6.0 + TAU * float(gi) / 6.0
					var gp := start + Vector2(cos(ga), sin(ga)) * r_t
					canvas.draw_line(start, gp, Color(0.65, 0.9, 1.0, alpha * 0.9), 3.0)
			"turret_deploy":
				var drop_y := start.y - (1.0 - minf(1.0, progress * 2.2)) * 220.0
				canvas.draw_rect(Rect2(start.x - 24, drop_y - 24, 48, 48), Color(0.95, 0.76, 0.32, alpha * 0.7))
				canvas.draw_arc(start, rad * progress, 0.0, TAU, 28, Color(1.0, 0.85, 0.4, alpha), maxf(2.0, 8.0 * alpha))
			# --- DRUID ---
			"vine_burst":
				var vr := rad * progress
				for vi in range(10):
					var va := TAU * float(vi) / 10.0 + sin(progress * 6.0) * 0.25
					var mid := start + Vector2(cos(va + 0.2), sin(va + 0.2)) * (vr * 0.55)
					var tip := start + Vector2(cos(va), sin(va)) * vr
					canvas.draw_line(start, mid, Color("#2f9e44", alpha), maxf(2.0, 7.0 * alpha))
					canvas.draw_line(mid, tip, Color("#69db7c", alpha), maxf(1.5, 4.5 * alpha))
					canvas.draw_circle(tip, 6.0 * alpha, Color("#94f7a2", alpha))
			"forest_fury":
				var fr := rad * (0.3 + progress * 0.7)
				canvas.draw_circle(start, fr, Color(0.28, 0.85, 0.4, alpha * 0.16))
				canvas.draw_arc(start, fr, 0.0, TAU, 36, Color("#51cf66", alpha), maxf(2.0, 8.0 * alpha))
				for fi in range(14):
					var fa := progress * 2.5 + TAU * float(fi) / 14.0
					var fp := start + Vector2(cos(fa), sin(fa)) * (fr * 0.85)
					canvas.draw_circle(fp, 9.0 * alpha, Color("#8ce99a", alpha))
			# --- WARRIOR ---
			"shield_bash":
				var aim := (finish - start).angle()
				var wave_p := start.lerp(finish, progress)
				canvas.draw_arc(wave_p, rad * 0.9, aim - 1.1, aim + 1.1, 20, Color(0.65, 0.9, 1.0, alpha), maxf(3.0, 14.0 * alpha))
				canvas.draw_arc(wave_p, rad * 1.05, aim - 0.9, aim + 0.9, 18, Color(1, 1, 1, alpha), maxf(1.5, 4.5 * alpha))
			"bastion_roar":
				for ri in range(3):
					var rp := clampf(progress * 1.35 - float(ri) * 0.18, 0.0, 1.0)
					if rp > 0.0:
						canvas.draw_arc(start, rad * rp, 0.0, TAU, 36, Color(0.65, 0.9, 1.0, (1.0 - rp) * 0.95), maxf(2.0, 10.0 * (1.0 - rp)))
				DrawUtils.draw_icon(canvas, "shield", start + Vector2(0, -10), 68.0 * (0.7 + progress * 0.6), Color(0.75, 0.92, 1.0, alpha * 0.6))
			# --- PALADIN ---
			"holy_hammer":
				var drop_t := minf(1.0, progress * 2.0)
				var hy := start.y - (1.0 - drop_t) * 190.0
				# Giant descending golden hammer silhouette
				canvas.draw_rect(Rect2(start.x - 28, hy - 34, 56, 32), Color(1.0, 0.88, 0.42, alpha))
				canvas.draw_rect(Rect2(start.x - 6, hy - 2, 12, 42), Color(0.6, 0.4, 0.2, alpha))
				if drop_t > 0.8:
					canvas.draw_arc(start, rad * (progress - 0.35) * 1.6, 0.0, TAU, 28, Color(1.0, 0.94, 0.62, alpha), maxf(2.0, 8.0 * alpha))
				var th_fx := SpriteBank.get_ninja_fx_sheet("thunder")
				if not th_fx.is_empty():
					var th_idx := int(progress * float(th_fx["cols"]))
					SpriteBank.draw_sheet_frame(canvas, th_fx["tex"], int(th_fx["fw"]), int(th_fx["fh"]), th_idx, start + Vector2(0, -28), Vector2(88, 128), false, Color(1, 0.95, 0.72, alpha))
			"lightning", "smite":
				var th_fx := SpriteBank.get_ninja_fx_sheet("thunder")
				if not th_fx.is_empty():
					var th_idx := int(progress * float(th_fx["cols"]))
					SpriteBank.draw_sheet_frame(canvas, th_fx["tex"], int(th_fx["fw"]), int(th_fx["fh"]), th_idx, start + Vector2(0, -32), Vector2(88, 128), false, Color(1, 1, 1, alpha))
			"frost", "ice":
				var ice_fx := SpriteBank.get_ninja_fx_sheet("ice")
				if not ice_fx.is_empty():
					var ice_idx := int(progress * float(ice_fx["cols"]))
					SpriteBank.draw_sheet_frame(canvas, ice_fx["tex"], int(ice_fx["fw"]), int(ice_fx["fh"]), ice_idx, start, Vector2(96, 96), false, Color(1, 1, 1, alpha))
			"divine_aegis":
				var ar := rad * (0.35 + progress * 0.65)
				canvas.draw_circle(start, ar, Color(1.0, 0.92, 0.48, alpha * 0.18))
				canvas.draw_arc(start, ar, 0.0, TAU, 36, Color(1.0, 0.88, 0.38, alpha), maxf(2.5, 9.0 * alpha))
				# Radiant angel wings flanking the Paladin!
				var w_span := 85.0 + progress * 55.0
				canvas.draw_colored_polygon(PackedVector2Array([start + Vector2(-12, 0), start + Vector2(-w_span, -48), start + Vector2(-w_span * 0.8, 12)]), Color(1.0, 0.97, 0.78, alpha * 0.72))
				canvas.draw_colored_polygon(PackedVector2Array([start + Vector2(12, 0), start + Vector2(w_span, -48), start + Vector2(w_span * 0.8, 12)]), Color(1.0, 0.97, 0.78, alpha * 0.72))
			# --- BARBARIAN ---
			"whirlwind":
				var spin := progress * 16.0
				for wi in range(3):
					var wa := spin + TAU * float(wi) / 3.0
					canvas.draw_arc(start, rad * (0.75 + float(wi) * 0.12), wa, wa + 1.8, 14, Color(1.0, 0.42, 0.28, alpha * 0.95), maxf(2.5, 11.0 * alpha))
					canvas.draw_arc(start, rad * (0.8 + float(wi) * 0.12), wa, wa + 1.4, 12, Color(1.0, 0.92, 0.65, alpha * 0.85), maxf(1.2, 4.0 * alpha))
			"berserk_eruption":
				var er := rad * pow(progress, 0.5)
				canvas.draw_circle(start, er, Color(1.0, 0.28, 0.12, alpha * 0.32))
				canvas.draw_arc(start, er, 0.0, TAU, 36, Color(1.0, 0.52, 0.18, alpha), maxf(3.0, 14.0 * alpha))
				# Explosive jagged magma cracks radiating out!
				for ci in range(8):
					var ca := TAU * float(ci) / 8.0 + 0.2
					canvas.draw_line(start, start + Vector2(cos(ca), sin(ca)) * er, Color(1.0, 0.88, 0.38, alpha * 0.9), maxf(2.0, 6.0 * alpha))
				# Fiery pillar shooting upward
				var pw := maxf(8.0, 64.0 * alpha)
				canvas.draw_rect(Rect2(start.x - pw * 0.5, start.y - 240.0 * progress, pw, 240.0 * progress), Color(1.0, 0.45, 0.16, alpha * 0.42))
			"explosion":
				var er := maxf(8.0, rad * (0.4 + pow(progress, 0.5) * 0.72))
				canvas.draw_circle(start, er * 0.92, Color(0.18, 0.12, 0.10, alpha * 0.45))
				canvas.draw_circle(start, er * 0.72, Color(1.0, 0.42, 0.10, alpha * 0.55))
				canvas.draw_circle(start, er * 0.42 * (1.0 - progress * 0.5), Color(1.0, 0.96, 0.76, alpha * 0.92))
				canvas.draw_arc(start, er, 0.0, TAU, 32, Color(1.0, 0.62, 0.18, alpha * 0.95), maxf(2.0, 12.0 * alpha))
				canvas.draw_arc(start, er * 1.08, 0.0, TAU, 28, Color(0.28, 0.22, 0.20, alpha * 0.65), maxf(1.5, 6.0 * alpha))
				var exp_sheet := SpriteBank.get_fx_sheet("explosion")
				if not exp_sheet.is_empty():
					var ex_cols := int(exp_sheet["cols"])
					var ex_i := mini(int(progress * float(ex_cols)), ex_cols - 1)
					SpriteBank.draw_sheet_frame(canvas, exp_sheet["tex"], int(exp_sheet["fw"]), int(exp_sheet["fh"]), ex_i, start, Vector2(rad * 2.3, rad * 2.3), false, Color(1.0, 0.95, 0.85, alpha))
			"explosion2":
				var er2 := maxf(10.0, rad * (0.38 + pow(progress, 0.48) * 0.78))
				canvas.draw_circle(start, er2 * 0.88, Color(1.0, 0.42, 0.12, alpha * 0.42))
				canvas.draw_arc(start, er2, 0.0, TAU, 36, Color(1.0, 0.78, 0.28, alpha * 0.95), maxf(2.5, 11.0 * alpha))
				var exp2_sheet := SpriteBank.get_fx_sheet("explosion2")
				if not exp2_sheet.is_empty():
					var e2_cols := int(exp2_sheet["cols"])
					var e2_i := mini(int(progress * float(e2_cols)), e2_cols - 1)
					SpriteBank.draw_sheet_frame(canvas, exp2_sheet["tex"], int(exp2_sheet["fw"]), int(exp2_sheet["fh"]), e2_i, start, Vector2(rad * 2.5, rad * 2.5), false, Color(1, 0.96, 0.88, alpha))
				var smk_sheet := SpriteBank.get_ninja_fx_sheet("smoke_ring")
				if not smk_sheet.is_empty():
					var sk_cols := int(smk_sheet["cols"])
					var sk_i := mini(int(progress * float(sk_cols)), sk_cols - 1)
					SpriteBank.draw_sheet_frame(canvas, smk_sheet["tex"], int(smk_sheet["fw"]), int(smk_sheet["fh"]), sk_i, start + Vector2(0, 14), Vector2(rad * 2.4, rad * 0.9), false, Color(1, 1, 1, alpha * 0.8))
			"chain_arc":
				var segs := 6
				var prev_pt := start
				var diff := finish - start
				var perp := Vector2(-diff.y, diff.x).normalized() if diff.length_squared() > 1.0 else Vector2.UP
				for si in range(1, segs + 1):
					var f := float(si) / float(segs)
					var next_pt := start.lerp(finish, f)
					if si < segs:
						next_pt += perp * sin(progress * 42.0 + float(si) * 3.1) * 18.0
					canvas.draw_line(prev_pt, next_pt, Color(0.28, 0.85, 1.0, alpha * 0.85), maxf(2.0, 9.0 * alpha))
					canvas.draw_line(prev_pt, next_pt, Color(1, 1, 1, alpha), maxf(1.0, 3.2 * alpha))
					prev_pt = next_pt
				var th_c := SpriteBank.get_ninja_fx_sheet("thunder")
				if not th_c.is_empty():
					var tc_cols := int(th_c["cols"])
					var tc_i := mini(int(progress * float(tc_cols)), tc_cols - 1)
					SpriteBank.draw_sheet_frame(canvas, th_c["tex"], int(th_c["fw"]), int(th_c["fh"]), tc_i, finish + Vector2(0, -18), Vector2(68, 96), false, Color(0.82, 0.96, 1.0, alpha))
			"rock_spike":
				var rk_r := rad * pow(progress, 0.5)
				canvas.draw_arc(start, rk_r, 0.0, TAU, 28, Color(0.85, 0.62, 0.30, alpha * 0.9), maxf(2.0, 8.0 * alpha))
				var rs_fx := SpriteBank.get_ninja_fx_sheet("rock_spike")
				if not rs_fx.is_empty():
					var rs_cols := int(rs_fx["cols"])
					var rs_i := mini(int(progress * float(rs_cols)), rs_cols - 1)
					SpriteBank.draw_sheet_frame(canvas, rs_fx["tex"], int(rs_fx["fw"]), int(rs_fx["fh"]), rs_i, start + Vector2(0, -16), Vector2(rad * 1.9, rad * 1.7), false, Color(1, 1, 1, alpha))
				var d2_fx := SpriteBank.get_fx_sheet("dust2")
				if not d2_fx.is_empty():
					var d2_cols := int(d2_fx["cols"])
					var d2_i := mini(int(progress * float(d2_cols)), d2_cols - 1)
					SpriteBank.draw_sheet_frame(canvas, d2_fx["tex"], int(d2_fx["fw"]), int(d2_fx["fh"]), d2_i, start + Vector2(0, 10), Vector2(rad * 1.8, rad * 1.2), false, Color(1, 0.94, 0.85, alpha * 0.8))
			"frost_nova":
				var fn_r := rad * pow(progress, 0.55)
				canvas.draw_circle(start, fn_r, Color(0.35, 0.85, 1.0, alpha * 0.24))
				canvas.draw_arc(start, fn_r, 0.0, TAU, 32, Color(0.75, 0.95, 1.0, alpha * 0.95), maxf(2.0, 9.0 * alpha))
				var ic_fx := SpriteBank.get_ninja_fx_sheet("ice")
				if not ic_fx.is_empty():
					var ic_cols := int(ic_fx["cols"])
					var ic_i := mini(int(progress * float(ic_cols)), ic_cols - 1)
					SpriteBank.draw_sheet_frame(canvas, ic_fx["tex"], int(ic_fx["fw"]), int(ic_fx["fh"]), ic_i, start, Vector2(rad * 1.9, rad * 1.9), false, Color(1, 1, 1, alpha))
			"slash_circular":
				var sc_fx := SpriteBank.get_ninja_fx_sheet("slash_circular")
				if not sc_fx.is_empty():
					var sc_cols := int(sc_fx["cols"])
					var sc_i := mini(int(progress * float(sc_cols)), sc_cols - 1)
					SpriteBank.draw_sheet_frame(canvas, sc_fx["tex"], int(sc_fx["fw"]), int(sc_fx["fh"]), sc_i, start, Vector2(rad * 2.1, rad * 1.9), false, Color(color.r, color.g, color.b, alpha))
				else:
					canvas.draw_arc(start, rad * 0.85, progress * 8.0, progress * 8.0 + 4.0, 24, Color(color.r, color.g, color.b, alpha), 8.0 * alpha)
			"slash_arc":
				var sa_fx := SpriteBank.get_ninja_fx_sheet("slash_arc")
				if not sa_fx.is_empty():
					var sa_cols := int(sa_fx["cols"])
					var sa_i := mini(int(progress * float(sa_cols)), sa_cols - 1)
					SpriteBank.draw_sheet_frame(canvas, sa_fx["tex"], int(sa_fx["fw"]), int(sa_fx["fh"]), sa_i, start.lerp(finish, 0.65), Vector2(rad * 1.8, rad * 1.5), (finish.x < start.x), Color(color.r, color.g, color.b, alpha))
			"claw_double":
				var cl_fx := SpriteBank.get_ninja_fx_sheet("claw_double")
				if not cl_fx.is_empty():
					var cl_cols := int(cl_fx["cols"])
					var cl_i := mini(int(progress * float(cl_cols)), cl_cols - 1)
					SpriteBank.draw_sheet_frame(canvas, cl_fx["tex"], int(cl_fx["fw"]), int(cl_fx["fh"]), cl_i, start, Vector2(rad * 1.7, rad * 1.7), false, Color(color.r, color.g, color.b, alpha))
			"dust_stomp":
				var ds_fx := SpriteBank.get_fx_sheet("dust2")
				if not ds_fx.is_empty():
					var ds_cols := int(ds_fx["cols"])
					var ds_i := mini(int(progress * float(ds_cols)), ds_cols - 1)
					SpriteBank.draw_sheet_frame(canvas, ds_fx["tex"], int(ds_fx["fw"]), int(ds_fx["fh"]), ds_i, start, Vector2(rad * 1.7, rad * 1.3), false, Color(0.95, 0.88, 0.76, alpha * 0.72))
			"level_up":
				var beam_w := maxf(12.0, 82.0 * (1.0 - progress * 0.45))
				canvas.draw_rect(Rect2(start.x - beam_w * 0.5, start.y - 380.0, beam_w, 395.0), Color(1.0, 0.88, 0.35, alpha * 0.36))
				canvas.draw_rect(Rect2(start.x - beam_w * 0.22, start.y - 380.0, beam_w * 0.44, 395.0), Color(1.0, 0.98, 0.84, alpha * 0.65))
				var r1 := maxf(8.0, rad * pow(progress, 0.6))
				canvas.draw_arc(start, r1, 0.0, TAU, 36, Color(1.0, 0.86, 0.32, alpha * 0.95), maxf(2.0, 7.0 * alpha))
				canvas.draw_arc(start, r1 * 0.68, 0.0, TAU, 28, Color(1.0, 1.0, 0.88, alpha * 0.85), maxf(1.5, 3.8 * alpha))
				for ri in range(8):
					var ra := progress * 2.6 + TAU * float(ri) / 8.0
					canvas.draw_line(start, start + Vector2(cos(ra), sin(ra)) * r1 * 0.9, Color(1.0, 0.94, 0.55, alpha * 0.72), maxf(1.5, 4.0 * alpha))
					var sp := start + Vector2(cos(ra + 0.3), -0.6 * progress * 150.0 + sin(ra) * 26.0)
					DrawUtils.draw_icon(canvas, "star", sp, 13.0 * alpha + 3.0, Color(1.0, 0.94, 0.52, alpha))
				var mc_fx := SpriteBank.get_ninja_fx_sheet("magic_circle")
				if not mc_fx.is_empty():
					var mc_i := int(progress * float(mc_fx["cols"]) * 2.0) % int(mc_fx["cols"])
					SpriteBank.draw_sheet_frame(canvas, mc_fx["tex"], int(mc_fx["fw"]), int(mc_fx["fh"]), mc_i, start + Vector2(0, 8), Vector2(128, 128), false, Color(1.0, 0.92, 0.55, alpha))


static func _draw_vignette(canvas: CanvasItem, view_size: Vector2) -> void:
	for i in range(5):
		var thickness := 24.0 * float(5 - i)
		var c := Color(0.02, 0.04, 0.03, 0.038)
		canvas.draw_rect(Rect2(0, 0, view_size.x, thickness), c)
		canvas.draw_rect(Rect2(0, view_size.y - thickness, view_size.x, thickness), c)
		canvas.draw_rect(Rect2(0, 0, thickness, view_size.y), c)
		canvas.draw_rect(Rect2(view_size.x - thickness, 0, thickness, view_size.y), c)


static func _draw_castle_terrain(
	canvas: CanvasItem,
	game: Node2D,
	wg,
	view_size: Vector2,
	sx: int,
	ex: int,
	sy: int,
	ey: int,
	tile_sz: Vector2,
	screen_off: Vector2,
	time: float
) -> void:
	var view_rect := Rect2(Vector2.ZERO, view_size)
	# 1. Abyssal dark castle backdrop
	canvas.draw_rect(view_rect, Color("#14111c"))

	# 2. Deep moats / chasms under bridge & cart viaduct
	for mr in wg.castle_moats:
		var mrs := Rect2(mr.position + screen_off, mr.size)
		if not mrs.intersects(view_rect):
			continue
		canvas.draw_rect(mrs, Color("#0a0e1a"))
		canvas.draw_rect(mrs.grow(-6.0), Color("#0e1629"))
		var step_x := 120.0
		var ix := 0
		while ix * step_x < mr.size.x:
			var rx := mrs.position.x + float(ix) * step_x + 28.0 + sin(time * 1.4 + float(ix)) * 14.0
			var ry := mrs.position.y + 42.0 + float((ix * 37) % maxi(1, int(mr.size.y - 80.0)))
			canvas.draw_line(Vector2(rx, ry), Vector2(rx + 46.0, ry), Color(0.22, 0.36, 0.56, 0.30), 2.0)
			ix += 1

	# 3. Kenney Tileset Iron Rails across chasm viaduct (double horizontal track)
	var rr: Rect2 = wg.castle_rail_rect
	if rr.size.x > 0.0:
		var rrs := Rect2(rr.position + screen_off, rr.size)
		if rrs.intersects(view_rect):
			var rail_l := SpriteBank.get_kenney_tile_tex(79)
			var rail_m := SpriteBank.get_kenney_tile_tex(70)
			var rail_r := SpriteBank.get_kenney_tile_tex(80)
			var r_tile := 64.0
			var rail_cols := maxi(2, int(round(rr.size.x / r_tile)))
			var track_ys := [rrs.position.y + 4.0, rrs.end.y - r_tile - 4.0]
			for rc in range(rail_cols):
				var rx_screen := rrs.position.x + float(rc) * r_tile
				if rx_screen < -r_tile or rx_screen > view_size.x + r_tile:
					continue
				var rtex: Texture2D = rail_l if rc == 0 else (rail_r if rc == rail_cols - 1 else rail_m)
				for ty_s in track_ys:
					if rtex != null:
						SpriteBank.draw_tex(canvas, rtex, Rect2(rx_screen, ty_s, r_tile + 0.8, r_tile), false, Color.WHITE)
					else:
						canvas.draw_rect(Rect2(rx_screen, ty_s + 22.0, r_tile, 20.0), Color("#5c6370"))

	# 4. Pre-baked castle floor tiles (0x72 floor_1..8 or Kenney bridge planks for variant 11)
	var floor_texs := {}
	for fi in range(1, 9):
		floor_texs[fi] = SpriteBank.get_castle_floor_tex(fi)
	var k_plank_a := SpriteBank.get_kenney_tile_tex(75)
	var k_plank_b := SpriteBank.get_kenney_tile_tex(63)
	var k_rail_mid := SpriteBank.get_kenney_tile_tex(77)
	for tx in range(sx, ex + 1):
		var wcol: Array = wg.walk_tiles_by_col.get(tx, [])
		for wt in wcol:
			var wty := int(wt["ty"])
			if wty < sy or wty > ey:
				continue
			var dst := Rect2(Vector2(wt["pos"]) + screen_off, tile_sz)
			var variant := int(wt.get("variant", 1))
			if variant == 11:
				var ptex: Texture2D = k_plank_b if (posmod(tx + wty, 3) == 0) else k_plank_a
				if ptex != null:
					SpriteBank.draw_tex(canvas, ptex, dst, false, Color.WHITE)
				else:
					canvas.draw_rect(dst, Color("#6e4b2c"))
				if k_rail_mid != null:
					if wty == 6:
						SpriteBank.draw_tex(canvas, k_rail_mid, Rect2(dst.position.x, dst.position.y - 16.0, tile_sz.x, 30.0), false, Color.WHITE)
					elif wty == 9:
						SpriteBank.draw_tex(canvas, k_rail_mid, Rect2(dst.position.x, dst.end.y - 18.0, tile_sz.x, 30.0), false, Color.WHITE)
			else:
				var ftex: Texture2D = floor_texs.get(int(wt.get("floor_idx", 1)), floor_texs[1])
				if ftex != null:
					var tint := Color(0.95, 0.94, 1.0) if variant == 2 else (Color(1.0, 0.94, 0.90) if variant == 3 else (Color(0.90, 0.96, 1.0) if variant == 4 else Color.WHITE))
					SpriteBank.draw_tex(canvas, ftex, dst, false, tint)
				else:
					canvas.draw_rect(dst, Color("#3f3c4a"))

	# 5. Decorative archer balconies flanking viaduct
	for br in wg.castle_balconies:
		var brs := Rect2(br.position + screen_off, br.size)
		if brs.intersects(view_rect):
			DrawUtils.draw_panel(canvas, brs, Color("#494452"), Color("#7c768c"), 6, 3, 0)

	# 6. Royal carpets highlighting horizontal & vertical corridors
	for cr in wg.castle_carpets:
		var crs := Rect2(cr.position + screen_off, cr.size)
		if not crs.intersects(view_rect):
			continue
		canvas.draw_rect(crs, Color("#73222b"))
		if crs.size.x >= crs.size.y:
			canvas.draw_rect(Rect2(crs.position.x, crs.position.y + 6.0, crs.size.x, 4.0), Color("#e5be5c"))
			canvas.draw_rect(Rect2(crs.position.x, crs.end.y - 10.0, crs.size.x, 4.0), Color("#e5be5c"))
		else:
			canvas.draw_rect(Rect2(crs.position.x + 6.0, crs.position.y, 4.0, crs.size.y), Color("#e5be5c"))
			canvas.draw_rect(Rect2(crs.end.x - 10.0, crs.position.y, 4.0, crs.size.y), Color("#e5be5c"))

	# 7. Pre-baked castle walls + drop shadows
	var wall_shadows: Array[Rect2] = []
	for tx in range(sx, ex + 1):
		var ccol: Array = wg.cliff_tiles_by_col.get(tx, [])
		for ct in ccol:
			var cty := int(ct["ty"])
			if cty < sy - 1 or cty > ey:
				continue
			var dst := Rect2(Vector2(ct["pos"]) + screen_off, tile_sz)
			var wtex := SpriteBank.get_castle_wall_tex(str(ct.get("wall_kind", "mid")))
			if wtex != null:
				SpriteBank.draw_tex(canvas, wtex, dst, false, Color.WHITE)
				if bool(ct.get("has_shadow", false)):
					wall_shadows.append(Rect2(dst.position.x, dst.end.y, dst.size.x, 12.0))
			else:
				canvas.draw_rect(dst, Color("#2f2b38"))
	for ws in wall_shadows:
		canvas.draw_rect(ws, Color(0, 0, 0, 0.28))

	# 8. Wall banners
	for ban in wg.castle_banners:
		var bp: Vector2 = Vector2(ban["pos"]) + screen_off
		if bp.x < -64 or bp.x > view_size.x + 64 or bp.y < -64 or bp.y > view_size.y + 64:
			continue
		var btex := SpriteBank.get_castle_banner_tex(str(ban.get("color", "red")))
		if btex != null:
			SpriteBank.draw_tex(canvas, btex, Rect2(bp.x - 24.0, bp.y - 24.0, 48.0, 48.0), false, Color.WHITE)

	# 9. Animated wall fountains
	for fnt in wg.castle_fountains:
		var fp: Vector2 = Vector2(fnt["pos"]) + screen_off
		if fp.x < -64 or fp.x > view_size.x + 64 or fp.y < -96 or fp.y > view_size.y + 64:
			continue
		var fcol := str(fnt.get("color", "blue"))
		var mid_f := SpriteBank.get_castle_fountain_frames(fcol, "mid")
		var bas_f := SpriteBank.get_castle_fountain_frames(fcol, "basin")
		var fi := int(time * 6.0) % 3
		if not mid_f.is_empty():
			SpriteBank.draw_tex(canvas, mid_f[fi % mid_f.size()], Rect2(fp.x - 24.0, fp.y - 44.0, 48.0, 48.0), false, Color.WHITE)
		if not bas_f.is_empty():
			SpriteBank.draw_tex(canvas, bas_f[fi % bas_f.size()], Rect2(fp.x - 24.0, fp.y + 2.0, 48.0, 48.0), false, Color.WHITE)

	# 10. Decorative skull props
	var sk_tex := SpriteBank.get_castle_prop_tex("skull")
	if sk_tex != null:
		for cp in wg.castle_props:
			var sp: Vector2 = Vector2(cp["pos"]) + screen_off
			if sp.x > -48 and sp.x < view_size.x + 48 and sp.y > -48 and sp.y < view_size.y + 48:
				SpriteBank.draw_tex(canvas, sk_tex, Rect2(sp.x - 16.0, sp.y - 16.0, 32.0, 32.0), false, Color.WHITE)


static func _draw_castle_mechanics_floor(
	canvas: CanvasItem,
	game: Node2D,
	view_size: Vector2,
	screen_off: Vector2,
	time: float
) -> void:
	# 1. Floor spikes
	var spike_frames := SpriteBank.get_castle_spike_frames()
	for sp in game.floor_spikes:
		var spos: Vector2 = Vector2(sp["pos"]) + screen_off
		if spos.x < -80 or spos.x > view_size.x + 80 or spos.y < -80 or spos.y > view_size.y + 80:
			continue
		var ssz: Vector2 = sp["size"]
		var srect := Rect2(spos - ssz * 0.5, ssz)
		var ph := float(sp.get("phase", 0.0))
		var disabled := bool(sp.get("disabled", false))
		var fi := 0
		if not disabled:
			if ph >= 2.9:
				fi = 3
				canvas.draw_rect(srect.grow(3.0), Color(1.0, 0.22, 0.18, 0.28))
			elif ph >= 2.2:
				fi = 1
				canvas.draw_rect(srect, Color(1.0, 0.55, 0.18, 0.24 + sin(time * 24.0) * 0.12))
		if not spike_frames.is_empty():
			SpriteBank.draw_tex(canvas, spike_frames[fi], srect, false, Color(0.55, 0.65, 0.72, 0.65) if disabled else Color.WHITE)
		else:
			canvas.draw_rect(srect, Color("#50505c"))

	# 2. Coop Puzzle Pressure Plates & energy tethers to puzzle_gate
	var gate_center := Vector2.ZERO
	if game.castle_gates.has("puzzle_gate"):
		gate_center = Rect2(game.castle_gates["puzzle_gate"]["rect"]).get_center() + screen_off
	for pl in game.castle_plates:
		var pp: Vector2 = Vector2(pl["pos"]) + screen_off
		if pp.x < -120 or pp.x > view_size.x + 120 or pp.y < -120 or pp.y > view_size.y + 120:
			continue
		var pressed := bool(pl.get("pressed", false))
		var pcol := Color("#5cd8ff") if str(pl.get("color", "blue")) == "blue" else Color("#ff736b")
		if pressed and gate_center != Vector2.ZERO and not bool(game.puzzle_state.get("solved", false)):
			canvas.draw_line(pp, gate_center, Color(pcol.r, pcol.g, pcol.b, 0.52), 5.0)
			canvas.draw_line(pp, gate_center, Color(1, 1, 1, 0.75), 1.8)
		var btex := SpriteBank.get_castle_button_tex(str(pl.get("color", "blue")), pressed)
		canvas.draw_arc(pp, float(pl["radius"]), 0.0, TAU, 28, pcol if pressed else Color(pcol.r, pcol.g, pcol.b, 0.55), 3.4 if pressed else 2.0)
		if pressed:
			canvas.draw_circle(pp, float(pl["radius"]) * 0.92, Color(pcol.r, pcol.g, pcol.b, 0.24))
		if btex != null:
			SpriteBank.draw_tex(canvas, btex, Rect2(pp.x - 28.0, pp.y - 28.0, 56.0, 56.0), false, Color.WHITE)
		if not bool(game.puzzle_state.get("solved", false)):
			DrawUtils.draw_shadow_text(canvas, pp + Vector2(-42, 42), "OK !" if pressed else "DALLE", HORIZONTAL_ALIGNMENT_CENTER, 84, 10, Color("#8effa2") if pressed else pcol)
	if not bool(game.puzzle_state.get("solved", false)) and float(game.puzzle_state.get("charge", 0.0)) > 0.02 and gate_center != Vector2.ZERO:
		var prog := clampf(float(game.puzzle_state["charge"]), 0.0, 1.0)
		canvas.draw_arc(gate_center, 46.0, -PI * 0.5, -PI * 0.5 + TAU * prog, 32, Color("#ffe06b"), 6.0)

	# 3. Puzzle Levers
	for lv in game.castle_levers:
		var lp: Vector2 = Vector2(lv["pos"]) + screen_off
		if lp.x < -80 or lp.x > view_size.x + 80 or lp.y < -80 or lp.y > view_size.y + 80:
			continue
		var active := bool(lv.get("active", false))
		var ltex := SpriteBank.get_castle_lever_tex(active)
		if ltex != null:
			SpriteBank.draw_tex(canvas, ltex, Rect2(lp.x - 24.0, lp.y - 24.0, 48.0, 48.0), false, Color.WHITE)
		if active:
			DrawUtils.draw_pill(canvas, Rect2(lp.x - 32.0, lp.y - 44.0, 64.0, 16.0), "%.0fs" % ceilf(float(lv["timer"])), Color(0.06, 0.22, 0.14, 0.92), Color("#6be0ff"), Color("#d4faff"), 9, 5)
		elif game._party_near(lv["pos"], 80.0):
			DrawUtils.draw_pill(canvas, Rect2(lp.x - 52.0, lp.y - 44.0, 104.0, 18.0), "[X / RB] Tirer", Color(0.08, 0.08, 0.1, 0.92), Color("#ffe06b"), Color("#fff3b3"), 10, 6)

	# 4. Castle Gates (closed iron portcullis)
	var d_top := SpriteBank.get_castle_door_frame_top_tex()
	for gkey in game.castle_gates.keys():
		var g: Dictionary = game.castle_gates[gkey]
		var gr := Rect2(Rect2(g["rect"]).position + screen_off, Rect2(g["rect"]).size)
		if not gr.grow(40.0).intersects(Rect2(Vector2.ZERO, view_size)):
			continue
		var gcol: Color = g.get("color", Color("#8cb4ff"))
		if bool(g.get("open", false)):
			canvas.draw_rect(gr, Color(gcol.r, gcol.g, gcol.b, 0.12))
			continue
		DrawUtils.draw_panel(canvas, gr, Color(0.16, 0.15, 0.20, 0.94), gcol, 4, 3, 0)
		var horiz := gr.size.x >= gr.size.y
		if horiz:
			var bx := gr.position.x + 16.0
			while bx < gr.end.x - 8.0:
				canvas.draw_line(Vector2(bx, gr.position.y), Vector2(bx, gr.end.y), Color("#9da5b5"), 4.0)
				bx += 24.0
		else:
			var by := gr.position.y + 16.0
			while by < gr.end.y - 8.0:
				canvas.draw_line(Vector2(gr.position.x, by), Vector2(gr.end.x, by), Color("#9da5b5"), 4.0)
				by += 24.0
		if d_top != null:
			SpriteBank.draw_tex(canvas, d_top, Rect2(gr.get_center().x - 32.0, gr.position.y - 22.0, 64.0, 28.0), false, Color.WHITE)

	# 5. Rockslides blocking shortcut
	for rs in game.castle_rockslides:
		if not bool(rs.get("active", false)):
			continue
		var rsr := Rect2(Rect2(rs["rect"]).position + screen_off, Rect2(rs["rect"]).size)
		if not rsr.grow(40.0).intersects(Rect2(Vector2.ZERO, view_size)):
			continue
		DrawUtils.draw_panel(canvas, rsr, Color("#4a3f38"), Color("#29211c"), 10, 3, 0)
		for bi in range(8):
			var bp := rsr.position + Vector2(24.0 + float(bi % 3) * (rsr.size.x * 0.34), 24.0 + float(bi / 3) * (rsr.size.y * 0.33))
			var rk := SpriteBank.get_rock_tex(float(bi) * 0.17)
			if rk != null:
				SpriteBank.draw_tex(canvas, rk, Rect2(bp.x - 34.0, bp.y - 34.0, 68.0, 68.0), bi % 2 == 1, Color(0.88, 0.82, 0.76))
			else:
				canvas.draw_circle(bp, 28.0, Color("#736559"))
		DrawUtils.draw_pill(canvas, Rect2(rsr.get_center().x - 52.0, rsr.position.y - 24.0, 104.0, 20.0), "EBOULE !", Color(0.28, 0.10, 0.06, 0.94), Color("#ff8a5c"), Color("#ffe6d4"), 10, 6)

	# 6. Moving Armored Cart using Kenney Tiny Dungeon tileset (drawn underneath heroes/enemies!)
	if not game.moving_cart.is_empty():
		var cpos: Vector2 = Vector2(game.moving_cart["pos"]) + screen_off
		var csize: Vector2 = game.moving_cart["size"]
		var cr := Rect2(cpos - csize * 0.5, csize)
		if cr.grow(80.0).intersects(Rect2(Vector2.ZERO, view_size)):
			var wph := float(game.moving_cart.get("wheel_phase", 0.0))
			var cstate := str(game.moving_cart.get("state", "waiting"))
			var k_cart := SpriteBank.get_kenney_tile_tex(54)
			var k_plank_a := SpriteBank.get_kenney_tile_tex(75)
			var k_plank_b := SpriteBank.get_kenney_tile_tex(63)
			var k_rail_l := SpriteBank.get_kenney_tile_tex(76)
			var k_rail_m := SpriteBank.get_kenney_tile_tex(77)
			var k_rail_r := SpriteBank.get_kenney_tile_tex(78)
			var k_barrel := SpriteBank.get_kenney_tile_tex(82)

			# Drop shadow over the abyss below the cart
			canvas.draw_rect(Rect2(cr.position + Vector2(6, 22), cr.size), Color(0, 0, 0, 0.52))

			# Steel minecart bogies underneath front & rear edges
			if k_cart != null:
				SpriteBank.draw_tex(canvas, k_cart, Rect2(cr.position.x + 22.0, cr.end.y - 16.0, 56.0, 52.0), false, Color(0.92, 0.94, 1.0))
				SpriteBank.draw_tex(canvas, k_cart, Rect2(cr.end.x - 78.0, cr.end.y - 16.0, 56.0, 52.0), false, Color(0.92, 0.94, 1.0))

			# 4 heavy spinning iron wheels riding on the rails
			for wx_v in [cr.position.x + 42.0, cr.end.x - 42.0]:
				var wx := float(wx_v)
				for wy_v in [cr.position.y - 4.0, cr.end.y + 8.0]:
					var wy := float(wy_v)
					canvas.draw_circle(Vector2(wx, wy), 15.0, Color("#2c303a"))
					canvas.draw_arc(Vector2(wx, wy), 15.0, 0.0, TAU, 16, Color("#b0b7c6"), 3.0)
					canvas.draw_line(Vector2(wx, wy) + Vector2(cos(wph), sin(wph)) * 12.0, Vector2(wx, wy) - Vector2(cos(wph), sin(wph)) * 12.0, Color("#d4a84e"), 2.6)
					if cstate == "moving" and wy > cr.position.y:
						var spark_x: float = wx - 10.0 - fmod(time * 90.0 + wx, 18.0)
						var spark_y: float = wy + 8.0 - absf(sin(time * 28.0 + wx)) * 8.0
						canvas.draw_circle(Vector2(spark_x, spark_y), 2.5, Color("#ffd966", 0.85))

			# Steel frame rim beneath wooden planks
			DrawUtils.draw_panel(canvas, cr.grow(4.0), Color("#3a3442"), Color("#8e96a6"), 6, 3, 0)

			# Pixel-art tiled wooden deck floor
			var d_cols := maxi(1, int(round(cr.size.x / 64.0)))
			var d_rows := maxi(1, int(ceil(cr.size.y / 64.0)))
			var cw := cr.size.x / float(d_cols)
			var ch := cr.size.y / float(d_rows)
			for dy in range(d_rows):
				for dx in range(d_cols):
					var tile_r := Rect2(cr.position.x + float(dx) * cw, cr.position.y + float(dy) * ch, cw + 0.6, ch + 0.6)
					var dtex: Texture2D = k_plank_b if ((dx + dy) % 3 == 0) else k_plank_a
					if dtex != null:
						SpriteBank.draw_tex(canvas, dtex, tile_r, false, Color.WHITE)
					else:
						canvas.draw_rect(tile_r, Color("#734f30"))

			# Iron railings along North and South edges
			for rx_i in range(d_cols):
				var rtex: Texture2D = k_rail_l if rx_i == 0 else (k_rail_r if rx_i == d_cols - 1 else k_rail_m)
				if rtex != null:
					SpriteBank.draw_tex(canvas, rtex, Rect2(cr.position.x + float(rx_i) * cw, cr.position.y - 22.0, cw + 0.6, 34.0), false, Color.WHITE)
					SpriteBank.draw_tex(canvas, rtex, Rect2(cr.position.x + float(rx_i) * cw, cr.end.y - 18.0, cw + 0.6, 32.0), false, Color.WHITE)

			# Rear decorative barrel prop
			if k_barrel != null:
				SpriteBank.draw_tex(canvas, k_barrel, Rect2(cr.position.x + 8.0, cr.position.y + 8.0, 36.0, 36.0), false, Color.WHITE)

			# Warm flickering Fire_01 lanterns on front corners
			var cart_fire := SpriteBank.get_fx_sheet("fire")
			for lpi in range(2):
				var lp := Vector2(cr.end.x - 16.0, cr.position.y + 18.0 if lpi == 0 else cr.end.y - 18.0)
				canvas.draw_circle(lp, 30.0, Color(1.0, 0.72, 0.28, 0.22))
				if not cart_fire.is_empty():
					var cfi := int(time * 10.0 + float(lpi) * 3.0) % int(cart_fire["cols"])
					SpriteBank.draw_sheet_frame(canvas, cart_fire["tex"], int(cart_fire["fw"]), int(cart_fire["fh"]), cfi, lp + Vector2(0, -10), Vector2(30, 30), lpi == 1, Color.WHITE)
				else:
					canvas.draw_circle(lp, 6.0, Color("#ffe085"))

			if cstate == "waiting":
				var inside := 0
				var alive := 0
				for p in game.players:
					if not game._is_player_dead(p):
						alive += 1
						if Rect2(Vector2(game.moving_cart["pos"]) - csize * 0.5, csize).grow(10.0).has_point(Vector2(p["pos"])):
							inside += 1
				var bob := sin(time * 5.0) * 4.0
				DrawUtils.draw_pill(canvas, Rect2(cpos.x - 96.0, cr.position.y - 46.0 + bob, 192.0, 24.0), "MONTEZ ! (%d/%d) →" % [inside, alive], Color(0.14, 0.10, 0.04, 0.94), Color("#ffd06b"), Color("#fff3b3"), 12, 7)
			elif cstate == "ambush_pause":
				DrawUtils.draw_pill(canvas, Rect2(cpos.x - 86.0, cr.position.y - 46.0, 172.0, 22.0), "EMBUSCADE !", Color(0.32, 0.08, 0.06, 0.94), Color("#ff6b5c"), Color("#fff2d6"), 11, 7)
