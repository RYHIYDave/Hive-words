class_name Iso
extends RefCounted
## Helpers for the isometric look: 2:1 diamonds and shaded boxes drawn on any
## CanvasItem. Light comes from the upper left, so left faces are brighter.

const TILE := Vector2(80, 40)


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
