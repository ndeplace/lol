extends RefCounted

# Shared procedural drawing helpers with cached StyleBoxFlat instances.

static var _panel_cache: Dictionary = {}


static func draw_panel(
	canvas: CanvasItem,
	rect: Rect2,
	bg_color: Color,
	border_color: Color = Color(0.55, 0.48, 0.34, 0.7),
	corner_radius: int = 8,
	border_width: int = 1,
	shadow_size: int = 4,
	shadow_color: Color = Color(0.0, 0.0, 0.0, 0.42),
	shadow_offset: Vector2 = Vector2(0, 2)
) -> void:
	var key := "%s|%s|%d|%d|%d|%s|%s" % [
		bg_color.to_html(),
		border_color.to_html(),
		corner_radius,
		border_width,
		shadow_size,
		shadow_color.to_html(),
		str(shadow_offset),
	]
	var style: StyleBoxFlat
	if _panel_cache.has(key):
		style = _panel_cache[key]
	else:
		style = StyleBoxFlat.new()
		style.bg_color = bg_color
		style.border_color = border_color
		style.set_border_width_all(border_width)
		style.set_corner_radius_all(corner_radius)
		if shadow_size > 0:
			style.shadow_color = shadow_color
			style.shadow_size = shadow_size
			style.shadow_offset = shadow_offset
		style.anti_aliasing = true
		if _panel_cache.size() > 256:
			_panel_cache.clear()
		_panel_cache[key] = style
	canvas.draw_style_box(style, rect)


static func draw_panel_outline(
	canvas: CanvasItem,
	rect: Rect2,
	border_color: Color,
	corner_radius: int = 8,
	border_width: int = 2
) -> void:
	draw_panel(canvas, rect, Color(0, 0, 0, 0), border_color, corner_radius, border_width, 0)


static func draw_bar(
	canvas: CanvasItem,
	rect: Rect2,
	ratio: float,
	fill_color: Color,
	bg_color: Color = Color(0.08, 0.08, 0.1, 0.92),
	border_color: Color = Color(0.32, 0.3, 0.27, 0.8),
	corner_radius: int = 4,
	lag_ratio: float = -1.0,
	lag_color: Color = Color(0.95, 0.86, 0.55, 0.72),
	shield_ratio: float = 0.0,
	segments: int = 0
) -> void:
	var clamped := clampf(ratio, 0.0, 1.0)
	draw_panel(canvas, rect, bg_color, border_color, corner_radius, 1, 0)

	var inner := rect.grow(-1.0)
	if inner.size.x <= 1.0 or inner.size.y <= 1.0:
		return

	if lag_ratio > clamped:
		var lag_w := inner.size.x * clampf(lag_ratio, 0.0, 1.0)
		var lag_r := Rect2(inner.position, Vector2(lag_w, inner.size.y))
		draw_panel(canvas, lag_r, lag_color, Color(0, 0, 0, 0), maxi(1, corner_radius - 1), 0, 0)

	if clamped > 0.001:
		var fill_w := maxf(2.0, inner.size.x * clamped)
		var fill_r := Rect2(inner.position, Vector2(minf(fill_w, inner.size.x), inner.size.y))
		draw_panel(canvas, fill_r, fill_color, Color(0, 0, 0, 0), maxi(1, corner_radius - 1), 0, 0)
		# Top glossy highlight
		var hi_h := maxf(1.0, inner.size.y * 0.35)
		canvas.draw_rect(
			Rect2(inner.position.x + 1.0, inner.position.y, maxf(0.0, fill_r.size.x - 2.0), hi_h),
			Color(1.0, 1.0, 1.0, 0.22)
		)

	if shield_ratio > 0.001:
		var s_clamped := clampf(shield_ratio, 0.0, 1.0)
		var s_w := inner.size.x * s_clamped
		var s_start := inner.position.x + maxf(0.0, inner.size.x * clamped - s_w * 0.35)
		var clamped_w := minf(s_w, inner.end.x - s_start)
		if clamped_w > 1.0:
			canvas.draw_rect(
				Rect2(s_start, inner.position.y, clamped_w, inner.size.y),
				Color(0.55, 0.88, 1.0, 0.65)
			)
			canvas.draw_rect(
				Rect2(s_start, inner.position.y, clamped_w, maxf(1.5, inner.size.y * 0.32)),
				Color(0.88, 0.98, 1.0, 0.78)
			)

	if segments > 1:
		for i in range(1, segments):
			var sx := inner.position.x + inner.size.x * (float(i) / float(segments))
			canvas.draw_line(Vector2(sx, inner.position.y), Vector2(sx, inner.end.y), Color(0, 0, 0, 0.38), 1.0)


static func draw_shadow_text(
	canvas: CanvasItem,
	pos: Vector2,
	text: String,
	align: HorizontalAlignment,
	width: float,
	font_size: int,
	color: Color,
	shadow_color: Color = Color(0.0, 0.0, 0.0, 0.78),
	offset: Vector2 = Vector2(1.0, 1.5)
) -> void:
	var font: Font = ThemeDB.fallback_font
	canvas.draw_string(font, pos + offset, text, align, width, font_size, shadow_color)
	canvas.draw_string(font, pos, text, align, width, font_size, color)


static func draw_pill(
	canvas: CanvasItem,
	rect: Rect2,
	text: String,
	bg_color: Color,
	border_color: Color,
	text_color: Color,
	font_size: int = 11,
	corner_radius: int = -1
) -> void:
	var radius := corner_radius if corner_radius >= 0 else int(rect.size.y * 0.45)
	draw_panel(canvas, rect, bg_color, border_color, radius, 1, 0)
	var text_y := rect.position.y + rect.size.y * 0.5 + float(font_size) * 0.35
	draw_shadow_text(
		canvas,
		Vector2(rect.position.x, text_y),
		text,
		HORIZONTAL_ALIGNMENT_CENTER,
		rect.size.x,
		font_size,
		text_color,
		Color(0, 0, 0, 0.6),
		Vector2(0, 1)
	)


static func draw_ornate_corner(canvas: CanvasItem, pos: Vector2, dir: Vector2, size: float, color: Color) -> void:
	canvas.draw_line(pos, pos + Vector2(dir.x * size, 0), color, 2.0)
	canvas.draw_line(pos, pos + Vector2(0, dir.y * size), color, 2.0)
	canvas.draw_circle(pos + dir * 3.0, 2.2, color)


static func draw_icon(canvas: CanvasItem, kind: String, center: Vector2, size: float, color: Color) -> void:
	var r := size * 0.5
	match kind:
		"heart":
			canvas.draw_circle(center + Vector2(-r * 0.36, -r * 0.16), r * 0.42, color)
			canvas.draw_circle(center + Vector2(r * 0.36, -r * 0.16), r * 0.42, color)
			var pts := PackedVector2Array([
				center + Vector2(-r * 0.75, -r * 0.02),
				center + Vector2(r * 0.75, -r * 0.02),
				center + Vector2(0, r * 0.85),
			])
			canvas.draw_colored_polygon(pts, color)
		"shield":
			var pts := PackedVector2Array([
				center + Vector2(0, -r * 0.85),
				center + Vector2(r * 0.72, -r * 0.5),
				center + Vector2(r * 0.58, r * 0.25),
				center + Vector2(0, r * 0.88),
				center + Vector2(-r * 0.58, r * 0.25),
				center + Vector2(-r * 0.72, -r * 0.5),
			])
			canvas.draw_colored_polygon(pts, color)
			canvas.draw_polyline(pts + PackedVector2Array([pts[0]]), color.lightened(0.35), 1.2)
		"sword":
			var tip := center + Vector2(r * 0.78, -r * 0.78)
			var hilt := center + Vector2(-r * 0.42, r * 0.42)
			canvas.draw_line(hilt, tip, color.lightened(0.25), maxf(1.5, size * 0.18))
			canvas.draw_line(
				center + Vector2(-r * 0.55, r * 0.02),
				center + Vector2(-r * 0.02, r * 0.55),
				Color("#d9b45b"),
				maxf(1.5, size * 0.16)
			)
			canvas.draw_line(center + Vector2(-r * 0.75, r * 0.75), hilt, Color("#8a5d34"), maxf(1.5, size * 0.16))
		"potion":
			canvas.draw_rect(Rect2(center + Vector2(-r * 0.22, -r * 0.78), Vector2(r * 0.44, r * 0.4)), Color("#cfd9dc"))
			canvas.draw_circle(center + Vector2(0, r * 0.18), r * 0.58, Color("#e8f0f2", 0.9))
			canvas.draw_circle(center + Vector2(0, r * 0.24), r * 0.46, color)
			canvas.draw_circle(center + Vector2(-r * 0.18, r * 0.06), r * 0.13, Color(1, 1, 1, 0.65))
		"boot":
			var pts := PackedVector2Array([
				center + Vector2(-r * 0.42, -r * 0.72),
				center + Vector2(r * 0.12, -r * 0.72),
				center + Vector2(r * 0.12, r * 0.12),
				center + Vector2(r * 0.78, r * 0.24),
				center + Vector2(r * 0.78, r * 0.68),
				center + Vector2(-r * 0.48, r * 0.68),
			])
			canvas.draw_colored_polygon(pts, color)
		"star":
			var pts := PackedVector2Array()
			for i in range(10):
				var angle := -PI * 0.5 + TAU * float(i) / 10.0
				var rad := r * 0.9 if i % 2 == 0 else r * 0.38
				pts.append(center + Vector2(cos(angle), sin(angle)) * rad)
			canvas.draw_colored_polygon(pts, color)
		"skull":
			canvas.draw_circle(center + Vector2(0, -r * 0.14), r * 0.58, color)
			canvas.draw_rect(Rect2(center + Vector2(-r * 0.36, r * 0.22), Vector2(r * 0.72, r * 0.42)), color)
			canvas.draw_circle(center + Vector2(-r * 0.22, -r * 0.1), r * 0.16, Color("#1f1618"))
			canvas.draw_circle(center + Vector2(r * 0.22, -r * 0.1), r * 0.16, Color("#1f1618"))
			canvas.draw_rect(Rect2(center + Vector2(-r * 0.08, r * 0.08), Vector2(r * 0.16, r * 0.16)), Color("#1f1618"))
		"crown":
			var pts := PackedVector2Array([
				center + Vector2(-r * 0.78, r * 0.55),
				center + Vector2(-r * 0.78, -r * 0.35),
				center + Vector2(-r * 0.3, r * 0.05),
				center + Vector2(0, -r * 0.72),
				center + Vector2(r * 0.3, r * 0.05),
				center + Vector2(r * 0.78, -r * 0.35),
				center + Vector2(r * 0.78, r * 0.55),
			])
			canvas.draw_colored_polygon(pts, color)
			canvas.draw_circle(center + Vector2(0, -r * 0.72), r * 0.14, Color("#fff4bf"))
		"drop":
			var pts := PackedVector2Array([
				center + Vector2(0, -r * 0.8),
				center + Vector2(r * 0.55, r * 0.1),
				center + Vector2(0, r * 0.72),
				center + Vector2(-r * 0.55, r * 0.1),
			])
			canvas.draw_colored_polygon(pts, color)
			canvas.draw_circle(center + Vector2(0, r * 0.22), r * 0.44, color)
		"flame":
			var outer := PackedVector2Array([
				center + Vector2(0, -r * 0.85),
				center + Vector2(r * 0.55, r * 0.1),
				center + Vector2(r * 0.38, r * 0.7),
				center + Vector2(0, r * 0.85),
				center + Vector2(-r * 0.38, r * 0.7),
				center + Vector2(-r * 0.55, r * 0.1),
			])
			canvas.draw_colored_polygon(outer, color)
			canvas.draw_circle(center + Vector2(0, r * 0.25), r * 0.32, Color("#fff0a8"))
		"bow":
			canvas.draw_arc(center + Vector2(-r * 0.2, 0), r * 0.78, -PI * 0.42, PI * 0.42, 12, color, maxf(1.6, size * 0.14))
			var top_tip := center + Vector2(-r * 0.2, 0) + Vector2(cos(-PI * 0.42), sin(-PI * 0.42)) * (r * 0.78)
			var bot_tip := center + Vector2(-r * 0.2, 0) + Vector2(cos(PI * 0.42), sin(PI * 0.42)) * (r * 0.78)
			canvas.draw_line(top_tip, bot_tip, Color("#e8e4d8"), maxf(1.0, size * 0.08))
			canvas.draw_line(center + Vector2(-r * 0.5, 0), center + Vector2(r * 0.85, 0), color.lightened(0.28), maxf(1.2, size * 0.11))
			canvas.draw_colored_polygon(PackedVector2Array([center + Vector2(r * 0.92, 0), center + Vector2(r * 0.55, -r * 0.22), center + Vector2(r * 0.55, r * 0.22)]), Color("#f2f4f0"))
		"dagger":
			var tip := center + Vector2(r * 0.72, -r * 0.72)
			var base := center + Vector2(-r * 0.22, r * 0.22)
			canvas.draw_colored_polygon(PackedVector2Array([
				tip,
				center + Vector2(r * 0.18, r * 0.02),
				base,
				center + Vector2(-r * 0.02, -r * 0.18),
			]), color.lightened(0.25))
			canvas.draw_line(center + Vector2(-r * 0.46, -r * 0.04), center + Vector2(r * 0.04, r * 0.46), Color("#d9b45b"), maxf(1.4, size * 0.14))
			canvas.draw_line(base, center + Vector2(-r * 0.65, r * 0.65), Color("#6e472b"), maxf(1.6, size * 0.16))
		"gear":
			for i in range(8):
				var ang := TAU * float(i) / 8.0
				var tooth := center + Vector2(cos(ang), sin(ang)) * (r * 0.68)
				canvas.draw_circle(tooth, r * 0.2, color)
			canvas.draw_circle(center, r * 0.56, color)
			canvas.draw_circle(center, r * 0.26, Color(0.08, 0.1, 0.11, 0.92))
		"leaf":
			var pts := PackedVector2Array([
				center + Vector2(0, -r * 0.85),
				center + Vector2(r * 0.58, -r * 0.22),
				center + Vector2(r * 0.48, r * 0.42),
				center + Vector2(0, r * 0.76),
				center + Vector2(-r * 0.48, r * 0.42),
				center + Vector2(-r * 0.58, -r * 0.22),
			])
			canvas.draw_colored_polygon(pts, color)
			canvas.draw_line(center + Vector2(0, -r * 0.62), center + Vector2(0, r * 0.86), color.darkened(0.35), maxf(1.0, size * 0.1))
		"disk":
			var body := Rect2(center - Vector2(r * 0.78, r * 0.78), Vector2(r * 1.56, r * 1.56))
			draw_panel(canvas, body, color, color.darkened(0.35), 2, 1, 0)
			canvas.draw_rect(Rect2(center + Vector2(-r * 0.46, -r * 0.72), Vector2(r * 0.92, r * 0.5)), Color("#e8eff2"))
			canvas.draw_rect(Rect2(center + Vector2(r * 0.14, -r * 0.64), Vector2(r * 0.2, r * 0.34)), Color("#2b363e"))
			canvas.draw_rect(Rect2(center + Vector2(-r * 0.52, r * 0.04), Vector2(r * 1.04, r * 0.66)), Color("#f8f3dc"))
			canvas.draw_line(center + Vector2(-r * 0.34, r * 0.28), center + Vector2(r * 0.34, r * 0.28), Color("#6d777d"), 1.2)
			canvas.draw_line(center + Vector2(-r * 0.34, r * 0.5), center + Vector2(r * 0.22, r * 0.5), Color("#6d777d"), 1.2)
		_:
			canvas.draw_circle(center, r * 0.55, color)


static func draw_gamepad_button(
	canvas: CanvasItem,
	center: Vector2,
	radius: float,
	label: String,
	bg_color: Color,
	text_color: Color = Color.WHITE
) -> void:
	canvas.draw_circle(center + Vector2(0, 1.5), radius, Color(0, 0, 0, 0.42))
	canvas.draw_circle(center, radius, bg_color)
	canvas.draw_arc(center, radius, 0.0, TAU, 20, bg_color.lightened(0.35), 1.5)
	var font_sz := maxi(9, int(radius * 1.25))
	draw_shadow_text(
		canvas,
		Vector2(center.x - radius, center.y + float(font_sz) * 0.35),
		label,
		HORIZONTAL_ALIGNMENT_CENTER,
		radius * 2.0,
		font_sz,
		text_color,
		Color(0, 0, 0, 0.55),
		Vector2(0, 1)
	)
