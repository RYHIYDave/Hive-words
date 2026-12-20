class_name Iso
extends RefCounted
## Helpers for the isometric look: 2:1 diamonds and shaded boxes drawn on any
## CanvasItem. Light comes from the upper left, so left faces are brighter.

const TILE := Vector2(80, 40)

## Where the sun is in its day: 0 = sunrise (east, left), 0.5 = noon, 1 = sunset.
static var sun_p := 0.3


## Ground shadow of something `h` pixels tall: long and to the right at
## sunrise, short and under it at noon, long and to the left at sunset.
static func shadow_vec(h: float) -> Vector2:
	var a := PI * clampf(sun_p, 0.0, 1.0)
	var length := h * (0.25 + 1.1 * (1.0 - sin(a)))
	return Vector2(cos(a), 0.35 + 0.3 * sin(a)).normalized() * length


## A soft cast shadow from a footprint at `c`, `w` wide, for an object `h` tall.
static func cast_shadow(ci: CanvasItem, c: Vector2, w: float, h: float, alpha := 0.2) -> void:
	var v := shadow_vec(h)
	var len := v.length()
	ci.draw_set_transform(c + v * 0.5, v.angle(), Vector2((len + w) / w, 0.5))
	ci.draw_circle(Vector2.ZERO, w * 0.5, Color(0, 0, 0, alpha))
	ci.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	ground_ellipse(ci, c, w * 0.45, Color(0, 0, 0, alpha * 0.8))


## A box's shadow on the ground: the footprint swept along the sun's shadow
## vector, with a soft edge (a few grown layers) and a cool tint, like real
## shade on grass. Fainter near noon is wrong for real light, so we keep it
## steady and let the length do the work.
static func box_shadow(ci: CanvasItem, c: Vector2, w: float, h: float, alpha := 0.32) -> void:
	var foot := diamond(c, w)
	var v := shadow_vec(h)
	var pts := PackedVector2Array()
	for p in foot:
		pts.append(p)
		pts.append(p + v)
	var hull := Geometry2D.convex_hull(pts)
	var tint := Color(0.04, 0.06, 0.14)
	for d in [9.0, 6.0, 3.0, 0.0]:
		var grown: Array = [hull]
		if d > 0.0:
			grown = Geometry2D.offset_polygon(hull, d)
		for poly in grown:
			ci.draw_colored_polygon(poly, Color(tint, alpha * 0.25))
	# Contact shade right under the box.
	ground_ellipse(ci, c, w * 0.42, Color(tint, alpha * 0.6))


## Diamond (footprint) centred at c, `w` wide and w/2 tall.
static func diamond(c: Vector2, w: float) -> PackedVector2Array:
	var a := w / 2.0
	var b := w / 4.0
	return PackedVector2Array([c + Vector2(0, -b), c + Vector2(a, 0), c + Vector2(0, b), c + Vector2(-a, 0)])


## A box standing on the diamond centred at `base`, `h` tall. Returns the
## centre of its top face so callers can stack on it.
static func box(ci: CanvasItem, base: Vector2, w: float, h: float, col: Color, outline := Color(0, 0, 0, 0)) -> Vector2:
	var a := w / 2.0
	var b := w / 4.0
	var up := Vector2(0, -h)
	var left := PackedVector2Array([base + Vector2(-a, 0), base + Vector2(0, b), base + Vector2(0, b) + up, base + Vector2(-a, 0) + up])
	var right := PackedVector2Array([base + Vector2(0, b), base + Vector2(a, 0), base + Vector2(a, 0) + up, base + Vector2(0, b) + up])
	var top := diamond(base + up, w)
	ci.draw_colored_polygon(left, col.darkened(0.12))
	ci.draw_colored_polygon(right, col.darkened(0.3))
	ci.draw_colored_polygon(top, col.lightened(0.12))
	if outline.a > 0.0:
		for poly in [left, right, top]:
			var p: PackedVector2Array = poly.duplicate()
			p.append(p[0])
			ci.draw_polyline(p, outline, 1.5)
	return base + up


## Flat ellipse on the ground (shadows, rings), radius r across.
static func ground_ellipse(ci: CanvasItem, c: Vector2, r: float, col: Color, ring_width := 0.0) -> void:
	ci.draw_set_transform(c, 0, Vector2(1, 0.5))
	if ring_width > 0.0:
		ci.draw_arc(Vector2.ZERO, r, 0, TAU, 48, col, ring_width)
	else:
		ci.draw_circle(Vector2.ZERO, r, col)
	ci.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)


## Point on a box's front-left face: u runs left corner -> front corner,
## v runs bottom -> top (both 0..1).
static func left_pt(base: Vector2, w: float, h: float, u: float, v: float) -> Vector2:
	return base + Vector2(-w / 2.0, 0) + u * Vector2(w / 2.0, w / 4.0) + Vector2(0, -h * v)


## Point on a box's front-right face: u runs front corner -> right corner.
static func right_pt(base: Vector2, w: float, h: float, u: float, v: float) -> Vector2:
	return base + Vector2(0, w / 4.0) + u * Vector2(w / 2.0, -w / 4.0) + Vector2(0, -h * v)


## A quad on a face, from (u0, v0) to (u1, v1).
static func face_quad(ci: CanvasItem, right: bool, base: Vector2, w: float, h: float, u0: float, v0: float, u1: float, v1: float, col: Color) -> void:
	var f := right_pt if right else left_pt
	ci.draw_colored_polygon(PackedVector2Array([f.call(base, w, h, u0, v0), f.call(base, w, h, u1, v0), f.call(base, w, h, u1, v1), f.call(base, w, h, u0, v1)]), col)


## Wooden box: plank grain, corner joints and a highlighted top edge.
static func wood_box(ci: CanvasItem, base: Vector2, w: float, h: float, col: Color, seed: int) -> Vector2:
	var top := box(ci, base, w, h, col)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	for right in [false, true]:
		var f := right_pt if right else left_pt
		var grain := (col.darkened(0.4) if right else col.darkened(0.3))
		grain.a = 0.35
		# Grain: long slightly wavy lines along the planks.
		for i in int(h / 4.0):
			var v := (i + 0.5 + rng.randf_range(-0.2, 0.2)) / (h / 4.0)
			var pts := PackedVector2Array()
			var u0 := rng.randf_range(0.0, 0.3)
			var u1 := rng.randf_range(0.6, 1.0)
			for k in 6:
				var u := lerpf(u0, u1, k / 5.0)
				pts.append(f.call(base, w, h, u, clampf(v + sin(u * 9.0 + i) * 0.03, 0.05, 0.95)))
			ci.draw_polyline(pts, grain, 1.0)
		# A knot now and then.
		if rng.randf() < 0.5:
			var kp: Vector2 = f.call(base, w, h, rng.randf_range(0.2, 0.8), rng.randf_range(0.3, 0.7))
			ci.draw_set_transform(kp, 0, Vector2(1.6, 0.8))
			ci.draw_circle(Vector2.ZERO, 1.6, col.darkened(0.45))
			ci.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	# Finger joints on the front corner.
	var j := int(maxf(2.0, h / 6.0))
	for i in j:
		if i % 2 == 0:
			face_quad(ci, true, base, w, h, 0.0, float(i) / j, 0.06, float(i + 1) / j, col.lightened(0.05))
		else:
			face_quad(ci, false, base, w, h, 0.94, float(i) / j, 1.0, float(i + 1) / j, col.darkened(0.22))
	# Edges: dark seam at the bottom, bright lip at the top.
	ci.draw_polyline(PackedVector2Array([left_pt(base, w, h, 0, 0), left_pt(base, w, h, 1, 0), right_pt(base, w, h, 1, 0)]), col.darkened(0.55), 1.5)
	ci.draw_polyline(PackedVector2Array([left_pt(base, w, h, 0, 1), left_pt(base, w, h, 1, 1), right_pt(base, w, h, 1, 1)]), col.lightened(0.35), 1.2)
	ci.draw_line(left_pt(base, w, h, 1, 0), left_pt(base, w, h, 1, 1), col.lightened(0.15), 1.0)
	return top


## Hand-hold: a recessed slot cut into a face.
static func handhold(ci: CanvasItem, right: bool, base: Vector2, w: float, h: float, col: Color) -> void:
	face_quad(ci, right, base, w, h, 0.35, 0.5, 0.65, 0.72, col.darkened(0.5))
	face_quad(ci, right, base, w, h, 0.35, 0.5, 0.65, 0.56, col.darkened(0.25))


## Cinder block with its two hollow cores showing on the front faces.
static func cinder_block(ci: CanvasItem, base: Vector2, w: float, h: float) -> Vector2:
	var c := Color(0.6, 0.59, 0.56)
	var top := box(ci, base, w, h, c)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(base.x * 7 + base.y * 13)
	# Speckled concrete.
	for i in 14:
		var p: Vector2 = left_pt(base, w, h, rng.randf(), rng.randf()) if i % 2 == 0 else right_pt(base, w, h, rng.randf(), rng.randf())
		ci.draw_circle(p, 0.8, Color(0.4, 0.39, 0.37, 0.6))
	# Hollow cores on the top face.
	for s in [-0.22, 0.22]:
		var cc := top + Vector2(s * w * 0.5, s * w * 0.25)
		ci.draw_colored_polygon(diamond(cc, w * 0.32), Color(0.28, 0.27, 0.25))
	return top
