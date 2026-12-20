class_name Flower
extends Node2D
## A real honey plant that workers forage. Nectar refills slowly during waves.
## Kinds drawn in code: dandelion, star_thistle (yellow star-thistle),
## goldenrod, clover, purple_deadnettle, apple_tree (a young tree in blossom).
## Kinds in SPRITES are painted plants from art/plants/ (the other maps).
## The node's origin is the flower head the bees visit; the plant's base sits
## a little below it.

const IsoScript := preload("res://scripts/iso.gd")
const MAX_NECTAR := 3.0
const REGEN := 0.22
const KINDS := ["dandelion", "goldenrod", "clover", "star_thistle", "purple_deadnettle", "apple_tree"]
# Painted plants: kind -> [height on screen before node scale, ground y].
# Trees sit lower so the bees' target (the origin) lands in the blossoms.
const SPRITES := {
	"fireweed": [60.0, 20.0],
	"blackberry": [50.0, 20.0],
	"sunflower": [66.0, 22.0],
	"alfalfa": [46.0, 20.0],
	"buckwheat": [48.0, 20.0],
	"blueberry": [56.0, 20.0],
	"watermelon": [36.0, 18.0],
	"holly": [58.0, 22.0],
	"almond": [84.0, 34.0],
	"orange": [80.0, 34.0],
	"saw_palmetto": [52.0, 20.0],
	"vetch": [40.0, 20.0],
}
static var _textures := {}   # kind -> Texture2D, shared by every flower

var nectar := MAX_NECTAR
var kind := "dandelion"
var sway := 0.0
var seed_value := 1


func take() -> float:
	var t := minf(1.0, nectar)
	nectar -= t
	return t


func regrow(delta: float) -> void:
	nectar = minf(nectar + REGEN * delta, MAX_NECTAR)


func _ready() -> void:
	seed_value = int(position.x * 13.0 + position.y * 7.0)
	sway = float(seed_value % 100) / 10.0


func _process(delta: float) -> void:
	sway += delta
	queue_redraw()


func _fullness() -> float:
	return clampf(nectar / MAX_NECTAR, 0.0, 1.0)


func _dull(c: Color) -> Color:
	# Flowers fade as bees drain them, and brighten as nectar comes back.
	return c.lerp(Color(0.62, 0.6, 0.5), 0.55 * (1.0 - _fullness()))


func _draw() -> void:
	if SPRITES.has(kind):
		_draw_sprite()
		return
	# Shadow follows the sun, like the hive's.
	IsoScript.cast_shadow(self, Vector2(0, 20), 28 if kind == "apple_tree" else 18, 80.0 if kind == "apple_tree" else 40.0, 0.26)
	match kind:
		"dandelion": _draw_dandelion()
		"goldenrod": _draw_goldenrod()
		"clover": _draw_clover()
		"star_thistle": _draw_star_thistle()
		"purple_deadnettle": _draw_deadnettle()
		"apple_tree": _draw_apple_tree()


static func texture_for(k: String) -> Texture2D:
	if not _textures.has(k):
		var path := "res://art/plants/%s.png" % k
		_textures[k] = load(path) if ResourceLoader.exists(path) else null
	return _textures[k]


func _draw_sprite() -> void:
	var tex := texture_for(kind)
	var spec: Array = SPRITES[kind]
	var h: float = spec[0]
	var ground := Vector2(0, spec[1])
	if tex == null:
		draw_circle(Vector2.ZERO, 8.0, _dull(Color(0.9, 0.8, 0.3)))
		return
	var w := h * tex.get_width() / float(tex.get_height())
	# Sun-following shadow (as for the hive), then the plant swaying about its base.
	IsoScript.cast_shadow(self, ground, w * 0.7, h, 0.24)
	draw_set_transform(ground, sin(sway * 0.9) * 0.035, Vector2.ONE)
	var tint := _dull(Color.WHITE)
	if nectar < 1.0:
		tint = tint.darkened(0.15)
	draw_texture_rect(tex, Rect2(Vector2(-w / 2.0, -h), Vector2(w, h)), false, tint)
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)


func _leaf(from: Vector2, to: Vector2, width: float, col: Color, jagged := false) -> void:
	var d := to - from
	var n := Vector2(-d.y, d.x).normalized()
	var pts := PackedVector2Array([from])
	var steps := 6
	for i in range(1, steps):
		var t := float(i) / steps
		var w := sin(t * PI) * width
		if jagged and i % 2 == 0:
			w *= 0.45
		pts.append(from + d * t + n * w)
	pts.append(to)
	for i in range(steps - 1, 0, -1):
		var t := float(i) / steps
		var w := sin(t * PI) * width
		if jagged and i % 2 == 1:
			w *= 0.45
		pts.append(from + d * t - n * w)
	draw_colored_polygon(pts, col)
	draw_line(from, from + d * 0.85, col.darkened(0.25), 1.0)


func _draw_dandelion() -> void:
	var leaf := Color(0.24, 0.5, 0.18)
	# Toothed rosette leaves flat on the ground.
	for i in 5:
		var a := -PI * 0.95 + i * PI * 0.47
		_leaf(Vector2(0, 20), Vector2(0, 20) + Vector2(cos(a) * 17, sin(a) * 6 - 2), 4.0, leaf.lightened(0.05 * (i % 2)), true)
	var s := sin(sway * 1.3) * 1.5
	var head := Vector2(s, -2)
	draw_line(Vector2(0, 20), head, Color(0.45, 0.6, 0.3), 2.0)
	if nectar < 1.0:
		# Drained: a seed clock until the nectar comes back.
		for i in 16:
			var a := TAU * i / 16.0
			draw_line(head, head + Vector2(cos(a), sin(a)) * 9.0, Color(0.92, 0.92, 0.88, 0.8), 1.0)
		draw_circle(head, 2.0, Color(0.7, 0.65, 0.5))
		return
	var yel := _dull(Color(1.0, 0.82, 0.1))
	for ring in 3:
		var r := 10.0 - ring * 3.0
		var n := 22 - ring * 5
		for i in n:
			var a := TAU * i / n + ring * 0.2
			draw_line(head, head + Vector2(cos(a), sin(a) * 0.8) * r, yel.darkened(ring * 0.08), 1.6)
	draw_circle(head, 2.5, yel.darkened(0.2))


func _draw_goldenrod() -> void:
	var stem := Color(0.35, 0.5, 0.22)
	var s := sin(sway) * 2.0
	var top := Vector2(s, -22)
	draw_line(Vector2(0, 20), top, stem, 2.5)
	# Narrow lance leaves up the stem.
	for i in 4:
		var p := Vector2(0, 20).lerp(top, 0.2 + i * 0.16)
		var side := 1.0 if i % 2 == 0 else -1.0
		_leaf(p, p + Vector2(side * 11, -5), 2.2, Color(0.3, 0.5, 0.2))
	# Arching plume of tiny yellow flower heads.
	var yel := _dull(Color(0.98, 0.78, 0.12))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for b in 5:
		var start := Vector2(0, 20).lerp(top, 0.55 + b * 0.1)
		var dir := Vector2(1.0 if b % 2 == 0 else -1.0, -0.6) * (12.0 - b * 1.5)
		var end := start + dir + Vector2(0, 4)
		draw_line(start, end, stem.lightened(0.1), 1.0)
		for k in 7:
			var t := k / 6.0
			var p := start.lerp(end, t) + Vector2(0, -sin(t * PI) * 3.0)
			draw_circle(p + Vector2(rng.randf_range(-1, 1), rng.randf_range(-1.5, 0.5)), 1.6, yel.darkened(rng.randf_range(0.0, 0.15)))
	for k in 6:
		draw_circle(top + Vector2(rng.randf_range(-2, 2), -k * 1.6), 1.7, yel)


func _draw_clover() -> void:
	var leaf := Color(0.28, 0.55, 0.22)
	# Low trefoil leaves with the pale chevron white clover is known for.
	for c in [Vector2(-9, 16), Vector2(8, 17), Vector2(-1, 19)]:
		for i in 3:
			var a := -PI / 2 + i * TAU / 3.0
			var p: Vector2 = c + Vector2(cos(a), sin(a) * 0.6) * 3.6
			draw_circle(p, 3.4, leaf)
			draw_circle(p, 1.4, leaf.lightened(0.3))
	var s := sin(sway * 1.1) * 1.0
	var head := Vector2(s, 2)
	draw_line(Vector2(-1, 19), head, Color(0.45, 0.62, 0.32), 1.6)
	var white := _dull(Color(0.98, 0.97, 0.94))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for i in 26:
		var a := rng.randf() * TAU
		var r := rng.randf() * 6.0
		var p := head + Vector2(cos(a), sin(a) * 0.9) * r
		var c := white.lerp(Color(0.93, 0.8, 0.82), 0.3 if r > 4.5 else 0.0)
		draw_line(p, p + (p - head).normalized() * 2.0, c, 1.6)
	draw_circle(head, 2.0, white.darkened(0.1))


func _draw_star_thistle() -> void:
	var stem := Color(0.55, 0.62, 0.48)   # gray-green, woolly
	var s := sin(sway * 0.9) * 1.5
	var heads := [Vector2(s, -8), Vector2(-9 + s, -1), Vector2(8 + s, 0)]
	draw_line(Vector2(0, 20), Vector2(0, 6), stem, 2.2)
	for h in heads:
		draw_line(Vector2(0, 6), h, stem, 1.4)
	# Winged stem: little leaf flanges along it.
	_leaf(Vector2(0, 18), Vector2(-7, 12), 1.6, stem)
	_leaf(Vector2(0, 14), Vector2(7, 9), 1.6, stem)
	var yel := _dull(Color(1.0, 0.85, 0.15))
	for h in heads:
		# Spiny bract ball: the "star" of star-thistle.
		for i in 6:
			var a := TAU * i / 6.0 + 0.3
			draw_line(h + Vector2(0, 3), h + Vector2(0, 3) + Vector2(cos(a), sin(a) * 0.7) * 8.0, Color(0.9, 0.88, 0.75), 1.0)
		draw_circle(h + Vector2(0, 3), 3.6, Color(0.5, 0.6, 0.38))
		draw_circle(h + Vector2(-1, 2), 1.2, Color(0.65, 0.72, 0.5))
		# Tuft of yellow florets on top.
		for i in 7:
			var a := -PI + i * PI / 6.0
			draw_line(h, h + Vector2(cos(a) * 4.0, sin(a) * 5.0 - 1.0), yel, 1.6)


## Purple deadnettle: a low mint-family weed of early spring. Stacked heart-
## shaped leaves, green below and dusky purple at the top, with little pink-
## purple hooded flowers tucked between them.
func _draw_deadnettle() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var s := sin(sway * 1.2) * 1.0
	var pink := _dull(Color(0.86, 0.45, 0.78))
	for stalk in [Vector2(-8, 0), Vector2(0, 0), Vector2(8, 0)]:
		var base: Vector2 = Vector2(stalk.x, 20)
		var tip: Vector2 = Vector2(stalk.x * 0.7 + s, 2 + absf(stalk.x) * 0.5)
		draw_line(base, tip, Color(0.4, 0.42, 0.3), 1.6)
		for i in 4:
			var t := float(i) / 3.0
			var p: Vector2 = base.lerp(tip, t)
			# Leaves go from green at the bottom to purple at the top.
			var leaf := Color(0.3, 0.52, 0.24).lerp(Color(0.5, 0.25, 0.45), t)
			var w := 6.0 - 2.5 * t
			for side in [-1.0, 1.0]:
				draw_circle(p + Vector2(side * w * 0.6, 0), w * 0.55, leaf)
			if i >= 2:
				for k in 3:
					var a := rng.randf() * TAU
					draw_circle(p + Vector2(cos(a) * 2.5, sin(a) * 1.5 - 1.0), 1.4, pink)
		draw_circle(tip, 3.0, Color(0.5, 0.25, 0.45))
		draw_circle(tip + Vector2(0, -1), 1.6, pink)


## A young apple tree in blossom: bees visit the clusters of pink-and-white
## five-petal flowers.
func _draw_apple_tree() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var bark := Color(0.38, 0.27, 0.18)
	var s := sin(sway * 0.6) * 1.2
	draw_line(Vector2(0, 20), Vector2(0, -6), bark, 4.0)
	var branches := [Vector2(-14 + s, -16), Vector2(13 + s, -18), Vector2(s, -26), Vector2(-7 + s, -24), Vector2(8 + s, -8)]
	for b in branches:
		draw_line(Vector2(0, -4), b, bark, 2.0)
	# Fresh leaves just opening.
	for i in 18:
		var b: Vector2 = branches[i % branches.size()]
		var p := b + Vector2(rng.randf_range(-7, 7), rng.randf_range(-5, 5))
		draw_circle(p, 2.2, Color(0.42, 0.62, 0.26))
	var white := _dull(Color(1, 0.98, 0.97))
	var pink := _dull(Color(0.98, 0.72, 0.8))
	for i in 34:
		var b: Vector2 = branches[i % branches.size()]
		var p := b + Vector2(rng.randf_range(-8, 8), rng.randf_range(-6, 6))
		# Five petals round a yellow eye; buds stay pink.
		if rng.randf() < 0.25:
			draw_circle(p, 1.8, pink.darkened(0.1))
			continue
		for k in 5:
			var a := TAU * k / 5.0 + rng.randf()
			draw_circle(p + Vector2(cos(a), sin(a)) * 1.7, 1.5, white.lerp(pink, 0.35))
		draw_circle(p, 0.9, Color(0.95, 0.8, 0.2))
