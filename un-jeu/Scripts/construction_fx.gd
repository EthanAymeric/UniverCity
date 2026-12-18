class_name ConstructionFx
extends Node2D

## Animation vectorielle procédurale de chantier (arrière-plan + avant-plan)
## fidèle au style flat-cartoon d'UniverCity.

const LAYER_BACK: int = 0
const LAYER_FRONT: int = 1

const COL_CREAM := Color("#FFF7E6")
const COL_CREAM_SHADE := Color("#E9DAC2")
const COL_SLAB_RIM := Color("#CBB799")
const COL_GOLD := Color("#FFEAA2")
const COL_SPARKLE := Color("#FFD152")
const COL_AMBER := Color("#FCA31A")
const COL_AMBER_DARK := Color("#C9740F")
const COL_ORANGE := Color("#F45B2A")
const COL_NAVY := Color("#344D74")
const COL_SHADOW := Color(0.12, 0.20, 0.12, 0.25)

const PUFF_SPAWN_INTERVAL: float = 0.12
const TAIL_DURATION: float = 0.35

var layer_kind: int = LAYER_BACK
var elapsed: float = 0.0

var _rect: Rect2 = Rect2(-32.0, -32.0, 64.0, 64.0)
var _duration: float = 1.6
var _configured: bool = false
var _rng := RandomNumberGenerator.new()

var _puff_timer: float = 0.0
var _burst_triggered: bool = false
var _puffs: Array[Dictionary] = []
var _sparkles: Array[Dictionary] = []

## Initialise les dimensions locales du bâtiment, la durée et la couche (BACK ou FRONT)
func configure(rect: Rect2, duration: float, kind: int) -> void:
	_rect = rect
	_duration = maxf(duration, 0.2)
	layer_kind = kind
	elapsed = 0.0
	_puff_timer = 0.0
	_burst_triggered = false
	_puffs.clear()
	_sparkles.clear()
	_rng.seed = int(get_instance_id()) ^ ((kind + 1) * 7919)
	_configured = true
	queue_redraw()

func _process(delta: float) -> void:
	if not _configured:
		return

	var dt: float = maxf(delta, 0.0)
	elapsed += dt

	if layer_kind == LAYER_FRONT:
		_update_front_particles(dt)

	queue_redraw()

	if elapsed >= _duration + TAIL_DURATION:
		if layer_kind == LAYER_BACK or (_puffs.is_empty() and _sparkles.is_empty()):
			queue_free()

func _update_front_particles(dt: float) -> void:
	var u: float = elapsed / _duration

	if u >= 0.03 and u < 0.86:
		_puff_timer -= dt
		while _puff_timer <= 0.0:
			_puff_timer += PUFF_SPAWN_INTERVAL
			_spawn_base_puff()

	if not _burst_triggered and u >= 0.88:
		_burst_triggered = true
		_spawn_completion_burst()

	for i: int in range(_puffs.size() - 1, -1, -1):
		var p: Dictionary = _puffs[i]
		p["age"] = float(p["age"]) + dt
		if float(p["age"]) >= float(p["life"]):
			_puffs.remove_at(i)
			continue
		var vel: Vector2 = p["vel"]
		p["pos"] = (p["pos"] as Vector2) + vel * dt
		p["vel"] = vel * maxf(1.0 - 2.4 * dt, 0.0)

	for i: int in range(_sparkles.size() - 1, -1, -1):
		var s: Dictionary = _sparkles[i]
		s["age"] = float(s["age"]) + dt
		if float(s["age"]) >= float(s["life"]):
			_sparkles.remove_at(i)
			continue
		var vel: Vector2 = s["vel"]
		s["pos"] = (s["pos"] as Vector2) + vel * dt
		s["vel"] = vel * maxf(1.0 - 3.0 * dt, 0.0)
		s["rot"] = float(s["rot"]) + float(s["spin"]) * dt

func _spawn_base_puff() -> void:
	var w: float = clampf(_rect.size.x, 42.0, 320.0)
	var base_y: float = _rect.end.y
	var cx: float = _rect.position.x + _rect.size.x * 0.5
	var px: float = cx + _rng.randf_range(-w * 0.42, w * 0.42)
	var py: float = base_y + _rng.randf_range(-4.0, 2.0)
	var radius: float = clampf(minf(_rect.size.x, _rect.size.y) * 0.085, 3.8, 9.5) * _rng.randf_range(0.85, 1.2)
	var vx: float = (px - cx) * _rng.randf_range(0.18, 0.42) + _rng.randf_range(-8.0, 8.0)
	var vy: float = _rng.randf_range(-24.0, -12.0)

	_puffs.append({
		"pos": Vector2(px, py),
		"vel": Vector2(vx, vy),
		"radius": radius,
		"age": 0.0,
		"life": _rng.randf_range(0.52, 0.68),
		"burst": false
	})

func _spawn_completion_burst() -> void:
	var center: Vector2 = _rect.position + _rect.size * 0.5
	var span: float = clampf(minf(_rect.size.x, _rect.size.y), 44.0, 180.0)
	var puff_count: int = 10
	for i: int in range(puff_count):
		var angle: float = (TAU * float(i) / float(puff_count)) + _rng.randf_range(-0.22, 0.22)
		var dir := Vector2(cos(angle), sin(angle) * 0.72 - 0.15)
		var speed: float = span * _rng.randf_range(0.55, 1.05)
		var radius: float = clampf(span * 0.11, 5.0, 14.0) * _rng.randf_range(0.85, 1.25)
		_puffs.append({
			"pos": center + Vector2(cos(angle) * _rect.size.x * 0.22, sin(angle) * _rect.size.y * 0.18),
			"vel": dir * speed,
			"radius": radius,
			"age": 0.0,
			"life": _rng.randf_range(0.36, 0.48),
			"burst": true
		})

	var star_count: int = 6
	for i: int in range(star_count):
		var angle: float = (TAU * float(i) / float(star_count)) + _rng.randf_range(-0.25, 0.25)
		var dir := Vector2(cos(angle), sin(angle) * 0.85 - 0.2)
		var speed: float = span * _rng.randf_range(0.75, 1.25)
		_sparkles.append({
			"pos": center + dir * (span * 0.18),
			"vel": dir * speed,
			"size": clampf(span * 0.11, 5.0, 12.0) * _rng.randf_range(0.85, 1.25),
			"rot": _rng.randf_range(0.0, TAU),
			"spin": _rng.randf_range(-4.5, 4.5),
			"age": 0.0,
			"life": _rng.randf_range(0.34, 0.45)
		})

func _draw() -> void:
	if not _configured:
		return
	if layer_kind == LAYER_BACK:
		_draw_back_layer()
	else:
		_draw_front_layer()

func _draw_back_layer() -> void:
	var u: float = clampf(elapsed / _duration, 0.0, 1.0)
	var fade_alpha: float = 1.0
	if u > 0.85:
		fade_alpha = clampf(1.0 - (u - 0.85) / 0.15, 0.0, 1.0)
	if fade_alpha <= 0.005:
		return

	var cx: float = _rect.position.x + _rect.size.x * 0.5
	var base_y: float = _rect.end.y
	var w: float = _rect.size.x
	var h: float = _rect.size.y

	# 1. Ombre au sol + dalle de fondation arrondie (u: 0.00..0.20)
	var slab_u: float = clampf(u / 0.20, 0.0, 1.0)
	var slab_scale: float = _ease_out_back(slab_u)
	if slab_scale > 0.01:
		var shadow_rx: float = maxf(w * 0.48 * slab_scale, 8.0)
		var shadow_ry: float = clampf(h * 0.09, 4.0, 12.0) * slab_scale
		_draw_ellipse(
			Vector2(cx, base_y + 2.0),
			Vector2(shadow_rx, shadow_ry),
			Color(COL_SHADOW.r, COL_SHADOW.g, COL_SHADOW.b, COL_SHADOW.a * fade_alpha)
		)

		var slab_w: float = maxf(w * 0.95 * slab_scale, 16.0)
		var slab_h: float = clampf(h * 0.12, 6.0, 14.0) * slab_scale
		var slab_rect := Rect2(cx - slab_w * 0.5, base_y - slab_h * 0.65, slab_w, slab_h)
		var rim_rect := Rect2(slab_rect.position.x, slab_rect.position.y + 2.0, slab_rect.size.x, slab_rect.size.y)
		_draw_pill_rect(rim_rect, Color(COL_SLAB_RIM.r, COL_SLAB_RIM.g, COL_SLAB_RIM.b, fade_alpha))
		_draw_pill_rect(slab_rect, Color(COL_CREAM_SHADE.r, COL_CREAM_SHADE.g, COL_CREAM_SHADE.b, fade_alpha))

	# 2. Échafaudage ambre derrière le bâtiment (u: 0.10..0.85, fondu 0.85..1.00)
	if u >= 0.10:
		var scaf_grow: float = _ease_out_cubic(clampf((u - 0.10) / 0.50, 0.0, 1.0))
		var scaf_h: float = h * 1.05 * scaf_grow
		if scaf_h > 2.0:
			var scaf_w: float = maxf(w * 0.88, 28.0)
			var left_x: float = cx - scaf_w * 0.5
			var right_x: float = cx + scaf_w * 0.5
			var pole_count: int = clampi(int(round(w / 60.0)) + 1, 2, 4)
			var pole_w: float = clampf(w * 0.025, 2.0, 4.0)

			var col_pole := Color(COL_AMBER.r, COL_AMBER.g, COL_AMBER.b, 0.92 * fade_alpha)
			var col_plank := Color(COL_AMBER_DARK.r, COL_AMBER_DARK.g, COL_AMBER_DARK.b, 0.95 * fade_alpha)
			var col_brace := Color(COL_AMBER.r, COL_AMBER.g, COL_AMBER.b, 0.55 * fade_alpha)

			var pole_xs: Array[float] = []
			for i: int in range(pole_count):
				var t: float = float(i) / float(maxi(pole_count - 1, 1))
				var px: float = lerpf(left_x, right_x, t)
				pole_xs.append(px)
				draw_rect(Rect2(px - pole_w * 0.5, base_y - scaf_h, pole_w, scaf_h), col_pole, true)

			# Entretoises en diagonale
			var tier_step: float = maxf(h * 0.25, 14.0)
			var max_tiers: int = maxi(int(floor(h * 1.05 / tier_step)), 2)
			for tier: int in range(1, max_tiers + 1):
				var tier_h: float = float(tier) * tier_step
				if tier_h > scaf_h + 1.0:
					break
				var ty: float = base_y - tier_h
				var prev_y: float = base_y - float(tier - 1) * tier_step
				for p_idx: int in range(pole_xs.size() - 1):
					var x0: float = pole_xs[p_idx]
					var x1: float = pole_xs[p_idx + 1]
					if (tier + p_idx) % 2 == 0:
						draw_line(Vector2(x0, prev_y), Vector2(x1, ty), col_brace, 1.4, true)
					else:
						draw_line(Vector2(x1, prev_y), Vector2(x0, ty), col_brace, 1.4, true)

				var plank_h: float = clampf(pole_w * 0.95, 2.2, 4.2)
				draw_rect(Rect2(left_x - 3.0, ty - plank_h * 0.5, scaf_w + 6.0, plank_h), col_plank, true)

func _draw_front_layer() -> void:
	var u: float = clampf(elapsed / _duration, 0.0, 1.0)
	var cx: float = _rect.position.x + _rect.size.x * 0.5
	var base_y: float = _rect.end.y
	var w: float = _rect.size.x
	var h: float = _rect.size.y

	# 1. Grue cartoonesque sur le côté droit (u: 0.15..0.88)
	if u >= 0.15 and u < 0.96:
		var crane_in: float = _ease_out_back(clampf((u - 0.15) / 0.18, 0.0, 1.0))
		var crane_alpha: float = 1.0 if u <= 0.80 else clampf(1.0 - (u - 0.80) / 0.14, 0.0, 1.0)
		if crane_alpha > 0.01 and crane_in > 0.01:
			_draw_crane(cx, base_y, w, h, crane_in, crane_alpha, u)

	# 2. Barrière rayée ambre/crème au premier plan (u: 0.00..0.92)
	if u < 0.94:
		var bar_in: float = _ease_out_back(clampf(u / 0.18, 0.0, 1.0))
		var bar_alpha: float = 1.0 if u <= 0.82 else clampf(1.0 - (u - 0.82) / 0.12, 0.0, 1.0)
		if bar_alpha > 0.01 and bar_in > 0.01:
			_draw_hazard_barrier(cx, base_y, w, h, bar_in, bar_alpha)

	# 3. Bouffées de poussière crème (continues + explosion finale)
	for p: Dictionary in _puffs:
		var age: float = float(p["age"])
		var life: float = maxf(float(p["life"]), 0.01)
		var pt: float = clampf(age / life, 0.0, 1.0)
		var alpha: float = sin(minf(pt * 3.2, PI * 0.5)) * (1.0 - pt * pt)
		if alpha <= 0.01:
			continue
		var grow: float = lerpf(0.65, 1.38 if bool(p["burst"]) else 1.25, pt)
		var rad: float = float(p["radius"]) * grow
		var pos: Vector2 = p["pos"]
		_draw_puff_cluster(pos, rad, alpha)

	# 4. Étoiles dorées à l'achèvement
	for s: Dictionary in _sparkles:
		var age: float = float(s["age"])
		var life: float = maxf(float(s["life"]), 0.01)
		var st: float = clampf(age / life, 0.0, 1.0)
		var alpha: float = (1.0 - st) * minf(st * 5.0, 1.0)
		if alpha <= 0.01:
			continue
		var sz: float = float(s["size"]) * lerpf(1.15, 0.45, st)
		_draw_four_point_star(
			s["pos"],
			sz,
			float(s["rot"]),
			Color(COL_SPARKLE.r, COL_SPARKLE.g, COL_SPARKLE.b, alpha)
		)

func _draw_hazard_barrier(cx: float, base_y: float, w: float, h: float, pop_scale: float, alpha: float) -> void:
	var rail_w: float = clampf(w * 0.86, 36.0, 260.0) * pop_scale
	var rail_h: float = clampf(h * 0.09, 5.0, 9.0) * pop_scale
	var post_h: float = rail_h * 1.9
	var post_w: float = clampf(rail_h * 0.55, 2.5, 5.0)
	var bar_y: float = base_y + 1.0

	var col_post := Color(COL_NAVY.r, COL_NAVY.g, COL_NAVY.b, alpha)
	var col_amber := Color(COL_AMBER.r, COL_AMBER.g, COL_AMBER.b, alpha)
	var col_cream := Color(COL_CREAM.r, COL_CREAM.g, COL_CREAM.b, alpha)
	var col_rim := Color(COL_AMBER_DARK.r, COL_AMBER_DARK.g, COL_AMBER_DARK.b, alpha)

	var left_x: float = cx - rail_w * 0.5
	var right_x: float = cx + rail_w * 0.5
	var rail_top: float = bar_y - post_h + 1.5

	# Poteaux
	var post_positions: Array[float] = [left_x + post_w * 0.7, right_x - post_w * 0.7]
	if rail_w > 130.0:
		post_positions.append(cx)
	for px: float in post_positions:
		draw_rect(Rect2(px - post_w * 0.5, bar_y - post_h, post_w, post_h), col_post, true)

	# Rail de base + rayures diagonales ambre / crème
	draw_rect(Rect2(left_x, rail_top, rail_w, rail_h), col_cream, true)
	var stripe_w: float = maxf(rail_h * 1.25, 7.0)
	var skew: float = rail_h * 0.55
	var x_cur: float = left_x
	var stripe_idx: int = 0
	while x_cur < right_x:
		var x_next: float = minf(x_cur + stripe_w, right_x)
		if stripe_idx % 2 == 0:
			var top_a: float = clampf(x_cur + skew, left_x, right_x)
			var top_b: float = clampf(x_next + skew, left_x, right_x)
			if top_b > top_a + 0.3 or x_next > x_cur + 0.3:
				var poly := PackedVector2Array([
					Vector2(x_cur, rail_top + rail_h),
					Vector2(top_a, rail_top),
					Vector2(top_b, rail_top),
					Vector2(x_next, rail_top + rail_h)
				])
				draw_colored_polygon(poly, col_amber)
		x_cur += stripe_w
		stripe_idx += 1

	draw_line(Vector2(left_x, rail_top), Vector2(right_x, rail_top), col_rim, 1.2, true)
	draw_line(Vector2(left_x, rail_top + rail_h), Vector2(right_x, rail_top + rail_h), col_rim, 1.2, true)

func _draw_crane(
	cx: float,
	base_y: float,
	w: float,
	h: float,
	in_scale: float,
	alpha: float,
	u: float
) -> void:
	var extra_h: float = minf(h * 0.38, 48.0)
	var mast_h: float = (h + extra_h) * in_scale
	var mast_w: float = clampf(w * 0.042, 3.2, 6.5)
	var mast_x: float = cx + clampf(w * 0.39, 18.0, 128.0)
	var jib_len: float = minf(w * 0.48, 92.0) * in_scale
	var jib_h: float = clampf(mast_w * 0.9, 3.0, 5.5)
	var top_y: float = base_y - mast_h

	var col_amber := Color(COL_AMBER.r, COL_AMBER.g, COL_AMBER.b, alpha)
	var col_dark := Color(COL_AMBER_DARK.r, COL_AMBER_DARK.g, COL_AMBER_DARK.b, alpha)
	var col_navy := Color(COL_NAVY.r, COL_NAVY.g, COL_NAVY.b, alpha)
	var col_orange := Color(COL_ORANGE.r, COL_ORANGE.g, COL_ORANGE.b, alpha)

	# Socle & mât
	draw_rect(Rect2(mast_x - mast_w * 1.1, base_y - mast_w * 1.1, mast_w * 2.2, mast_w * 1.3), col_navy, true)
	draw_rect(Rect2(mast_x - mast_w * 0.5, top_y, mast_w, mast_h), col_amber, true)
	draw_line(Vector2(mast_x - mast_w * 0.5, top_y), Vector2(mast_x - mast_w * 0.5, base_y), col_dark, 1.0, true)

	# Flèche + contrepoids + câble oblique
	var jib_left: float = mast_x - jib_len
	var jib_right: float = mast_x + jib_len * 0.28
	draw_rect(Rect2(jib_left, top_y, jib_right - jib_left, jib_h), col_amber, true)
	draw_line(Vector2(jib_left, top_y + jib_h), Vector2(jib_right, top_y + jib_h), col_dark, 1.1, true)
	draw_rect(Rect2(jib_right - mast_w * 1.4, top_y + jib_h * 0.2, mast_w * 1.6, mast_w * 1.4), col_navy, true)

	# Pointe du mât + hauban
	var apex := Vector2(mast_x, top_y - mast_w * 1.6)
	var spire := PackedVector2Array([
		Vector2(mast_x - mast_w * 0.55, top_y),
		apex,
		Vector2(mast_x + mast_w * 0.55, top_y)
	])
	draw_colored_polygon(spire, col_orange)
	draw_line(apex, Vector2(jib_left + 3.0, top_y), col_dark, 1.1, true)
	draw_line(apex, Vector2(jib_right - 2.0, top_y), col_dark, 1.1, true)

	# Câble & crochet oscillant
	var hook_anchor_x: float = mast_x - jib_len * 0.62
	var sway_x: float = sin(elapsed * 5.2) * clampf(w * 0.035, 2.0, 5.0)
	var cable_len: float = clampf(h * 0.34, 14.0, 44.0) * (1.0 - 0.32 * clampf((u - 0.20) / 0.65, 0.0, 1.0))
	var hook_pos := Vector2(hook_anchor_x + sway_x, top_y + jib_h + cable_len)
	draw_line(Vector2(hook_anchor_x, top_y + jib_h), hook_pos, col_navy, 1.3, true)
	var hook_r: float = clampf(mast_w * 0.65, 2.2, 4.2)
	draw_circle(hook_pos, hook_r, col_orange)
	draw_arc(hook_pos + Vector2(0.0, hook_r * 1.1), hook_r * 0.85, 0.1, PI * 1.15, 10, col_navy, 1.6, true)

func _draw_puff_cluster(pos: Vector2, rad: float, alpha: float) -> void:
	var c_shade := Color(COL_CREAM_SHADE.r, COL_CREAM_SHADE.g, COL_CREAM_SHADE.b, 0.88 * alpha)
	var c_cream := Color(COL_CREAM.r, COL_CREAM.g, COL_CREAM.b, 0.96 * alpha)
	draw_circle(pos + Vector2(0.0, rad * 0.22), rad * 0.92, c_shade)
	draw_circle(pos + Vector2(-rad * 0.42, rad * 0.08), rad * 0.72, c_cream)
	draw_circle(pos + Vector2(rad * 0.42, rad * 0.06), rad * 0.68, c_cream)
	draw_circle(pos + Vector2(0.0, -rad * 0.14), rad * 0.84, c_cream)

func _draw_four_point_star(center: Vector2, size: float, rot: float, col: Color) -> void:
	var pts := PackedVector2Array()
	var inner: float = size * 0.30
	for i: int in range(8):
		var ang: float = rot + float(i) * (PI * 0.25)
		var r: float = size if (i % 2 == 0) else inner
		pts.append(center + Vector2(cos(ang), sin(ang)) * r)
	draw_colored_polygon(pts, col)
	draw_circle(center, size * 0.20, Color(COL_CREAM.r, COL_CREAM.g, COL_CREAM.b, col.a))

func _draw_pill_rect(rect: Rect2, col: Color) -> void:
	if rect.size.x <= 0.0 or rect.size.y <= 0.0:
		return
	var r: float = minf(rect.size.x, rect.size.y) * 0.5
	var body := Rect2(rect.position.x + r, rect.position.y, maxf(rect.size.x - r * 2.0, 0.0), rect.size.y)
	if body.size.x > 0.0:
		draw_rect(body, col, true)
	draw_circle(Vector2(rect.position.x + r, rect.position.y + r), r, col)
	draw_circle(Vector2(rect.end.x - r, rect.position.y + r), r, col)

func _draw_ellipse(center: Vector2, radii: Vector2, col: Color) -> void:
	if radii.x <= 0.5 or radii.y <= 0.5:
		return
	var pts := PackedVector2Array()
	const STEPS: int = 24
	for i: int in range(STEPS):
		var a: float = TAU * float(i) / float(STEPS)
		pts.append(center + Vector2(cos(a) * radii.x, sin(a) * radii.y))
	draw_colored_polygon(pts, col)

func _ease_out_cubic(t: float) -> float:
	var inv: float = 1.0 - clampf(t, 0.0, 1.0)
	return 1.0 - inv * inv * inv

func _ease_out_back(t: float) -> float:
	var c1: float = 1.70158
	var c3: float = c1 + 1.0
	var x: float = clampf(t, 0.0, 1.0) - 1.0
	return 1.0 + c3 * x * x * x + c1 * x * x
