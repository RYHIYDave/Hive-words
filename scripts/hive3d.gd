class_name Hive3D
extends Node3D
## The opened hive in 3D: boxes lifted apart into an exploded stack, frames
## hanging inside. Tap a frame and it slides up out of its box and turns to
## face you, with bees (and maybe the queen) crawling on the comb. Bee count
## follows the colony's strength; nurse bees (paler, young bees) work the brood.
## Lives inside a SubViewport owned by HiveView.

signal frame_picked(box: int, frame: int)
signal frame_returned

const D := preload("res://scripts/game_data.gd")

const TEX_WOOD := preload("res://art/hive3d/wood.png")
const TEX_PAINT := preload("res://art/hive3d/paint.png")  # boxes are painted white outside
const TEX_COMB := preload("res://art/hive3d/comb.png")
const FILL_SHADER := preload("res://shaders/comb_fill.gdshader")
# Whole-frame comb paintings, built from close-ups of real comb: brood nest
# (capped brood, larvae, eggs, a pollen ring, capped honey arch), young brood,
# capped honey, and uncapped nectar. Supers get their own wider cut.
const FACE_TEX := {
	"brood": preload("res://art/hive3d/frame_brood.png"),
	"brood_young": preload("res://art/hive3d/frame_brood_young.png"),
	"honey_capped": preload("res://art/hive3d/frame_honey_capped.png"),
	"nectar": preload("res://art/hive3d/frame_nectar.png"),
	"super_honey_capped": preload("res://art/hive3d/super_honey_capped.png"),
	"super_nectar": preload("res://art/hive3d/super_nectar.png"),
}
# Top-down bees with folded wings, as they look walking on comb (head up).
const TEX_WORKERS := [preload("res://art/bees/top_forager.png"), preload("res://art/bees/top_worker2.png")]
const TEX_NURSES := [preload("res://art/bees/top_nurse.png"), preload("res://art/bees/top_nurse2.png")]
const TEX_NURSE_CELL := [preload("res://art/bees/top_nurse_cell.png"), preload("res://art/bees/top_nurse_cell2.png")]
const TEX_QUEEN := preload("res://art/bees/top_queen.png")
const TEX_DRONE := preload("res://art/bees/top_drone.png")

# Box size in hive units: 1 unit = the box width (16 1/4 in on a real 8-frame box is a bit less, close enough).
const W := 1.0
const L := 1.25
const WALL := 0.05
const DEEP_H := 0.6
const SUPER_H := 0.41
const GAP := 0.32
const FRAME_T := 0.034
const BEE_SIZE := 0.1

var hive: Node2D
var cam: Camera3D
var light: DirectionalLight3D
var stack: Node3D
var frames: Array = []          # [{node, box, frame, home: Transform3D, h}]
var box_spans: Array = []       # [{bi, y, h}] where each box sits in the exploded stack
var inspected := -1             # index into frames
var busy := false
var spin := 0.0                 # held frame turned around its upright, radians
var show_tr := Transform3D()    # held frame's pose, facing the camera
var crawlers: Array = []        # [{sprite, plane: Node3D, vel: Vector2, half: Vector2, queen}]
var queen_frame := Vector2i(-1, -1)
var mats := {}
var strength := {"workers": 0, "soldiers": 0, "nurses": 0, "drones": 0}


func _ready() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(1.0, 0.93, 0.8)
	e.ambient_light_energy = 0.32
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	add_child(env)
	light = DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-52, -35, 0)
	light.light_color = Color(1.0, 0.95, 0.84)
	light.light_energy = 0.85
	light.shadow_enabled = true
	add_child(light)
	cam = Camera3D.new()
	cam.fov = 30.0
	add_child(cam)
	stack = Node3D.new()
	add_child(stack)
	mats["wood"] = _mat(TEX_PAINT, Color(0.86, 0.86, 0.84), true)
	mats["wood_light"] = _mat(TEX_PAINT, Color(0.9, 0.9, 0.88), true)
	mats["bar"] = _mat(TEX_WOOD, Color(0.74, 0.66, 0.56), true)
	# Comb faces are painted with their own light, so they are drawn unshaded:
	# the scene light was washing out the cappings, larvae and nectar.
	for k in FACE_TEX:
		mats[k] = _face_mat(FACE_TEX[k], Color(0.96, 0.96, 0.96))
	mats["comb"] = _face_mat(TEX_COMB, Color(1, 1, 1))
	(mats["comb"] as StandardMaterial3D).uv1_scale = Vector3(2.0, 1.0, 1.0)
	mats["foundation"] = _face_mat(TEX_COMB, Color(1.2, 1.12, 0.78))
	mats["excluder"] = _plain(Color(0.72, 0.73, 0.76), 0.6)
	mats["tack_brood"] = _plain(Color(0.6, 0.33, 0.14), 0.2)
	mats["tack_honey"] = _plain(Color(1.0, 0.72, 0.1), 0.2)


func _mat(tex: Texture2D, tint: Color, triplanar: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.albedo_color = tint
	m.roughness = 0.85
	if triplanar:
		m.uv1_triplanar = true
		m.uv1_scale = Vector3(1.6, 1.6, 1.6)
	return m


func _face_mat(tex: Texture2D, tint: Color) -> StandardMaterial3D:
	var m := _mat(tex, tint, false)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m


func _plain(c: Color, metal: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = metal
	m.roughness = 0.5
	return m


## Rebuilds the model for `h`. `info` gives bee counts for this colony.
func build(h: Node2D, info: Dictionary) -> void:
	hive = h
	strength = info
	inspected = -1
	busy = false
	hovered = -1
	pending_pick = -1
	for c in stack.get_children():
		c.queue_free()
	frames.clear()
	box_spans.clear()
	crawlers.clear()
	# The queen lives on one brood frame, near the middle of the brood nest.
	queen_frame = Vector2i(-1, -1)
	var brood_spots: Array = []
	for bi in hive.boxes.size():
		for fi in hive.boxes[bi]["frames"].size():
			var f: Dictionary = hive.boxes[bi]["frames"][fi]
			if f["drawn"] and f["use"] == "brood" and hive.boxes[bi]["type"] == "deep":
				brood_spots.append(Vector2i(bi, fi))
	if not brood_spots.is_empty():
		queen_frame = brood_spots[randi() % brood_spots.size()]
	var fills: Dictionary = hive.frame_fills()
	var y := 0.0
	for bi in hive.boxes.size():
		var box: Dictionary = hive.boxes[bi]
		var deep: bool = box["type"] == "deep"
		var bh := DEEP_H if deep else SUPER_H
		if not deep and bi > 0 and hive.boxes[bi - 1]["type"] == "deep":
			_excluder(y - GAP * 0.5)
		_box(y, bh, deep)
		box_spans.append({"bi": bi, "y": y, "h": bh})
		var inner := W - 2.0 * WALL
		for fi in box["frames"].size():
			var f: Dictionary = box["frames"][fi]
			var x: float = -W / 2 + WALL + (fi + 0.5) * inner / box["frames"].size()
			var local: float = fills.get(Vector2i(bi, fi), 0.0)
			var face := _face_for(bi, fi, local)
			var node := _frame(Vector3(x, y, 0), bh, face, f["use"])
			_vary_face(node, face, bh, local, bi * 31 + fi * 7)
			if f.has("qcell"):
				_queen_cell(node, f["qcell"] == "capped")
			frames.append({"node": node, "box": bi, "frame": fi, "home": node.transform, "h": bh, "face": face})
		y += bh + GAP
	_top_bees(y)
	_fit_camera(y - GAP)


func _box(y: float, h: float, deep: bool) -> void:
	var m: Material = mats["wood"] if deep else mats["wood_light"]
	# Front and back walls (the short ends), then the long sides.
	for z in [-1.0, 1.0]:
		_block(Vector3(0, y + h / 2, z * (L / 2 - WALL / 2)), Vector3(W, h, WALL), m)
	for x in [-1.0, 1.0]:
		_block(Vector3(x * (W / 2 - WALL / 2), y + h / 2, 0), Vector3(WALL, h, L - 2 * WALL), m)


func _excluder(y: float) -> void:
	_block(Vector3(0, y, 0), Vector3(W * 0.98, 0.012, L * 0.98), mats["excluder"])
	var bars := 14
	for i in bars:
		var x := -W / 2 + (i + 0.5) * W / bars
		_block(Vector3(x, y + 0.01, 0), Vector3(0.012, 0.01, L * 0.96), mats["excluder"])


func _block(pos: Vector3, sz: Vector3, m: Material, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = m
	mi.position = pos
	(parent if parent else stack).add_child(mi)
	return mi


func _label(pos: Vector3, text: String) -> void:
	var l := Label3D.new()
	l.text = text
	l.position = pos
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.font_size = 36
	l.pixel_size = 0.0026
	l.modulate = Color(0.35, 0.2, 0.06)
	l.outline_modulate = Color(1, 0.97, 0.88)
	l.outline_size = 10
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# Always drawn on top, so the box below never clips the words.
	l.no_depth_test = true
	l.render_priority = 10
	l.outline_render_priority = 9
	stack.add_child(l)


## One frame: top bar with lugs, end bars, bottom bar, and a comb face on each side.
## The node's origin is the bottom center, so it can slide straight up.
func _frame(pos: Vector3, h: float, face: String, use: String) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	stack.add_child(n)
	var fh := h - 0.04
	_block(Vector3(0, fh, 0), Vector3(0.07, 0.022, L + 0.02), mats["bar"], n)
	_block(Vector3(0, 0.03, 0), Vector3(0.03, 0.015, L - 0.12), mats["bar"], n)
	for z in [-1.0, 1.0]:
		_block(Vector3(0, fh / 2 + 0.015, z * (L / 2 - 0.07)), Vector3(0.03, fh, 0.025), mats["bar"], n)
	for side in [-1.0, 1.0]:
		var q := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(L - 0.17, fh - 0.04)
		q.mesh = qm
		q.material_override = mats[_mat_key(face, h)]
		q.position = Vector3(side * FRAME_T / 2, fh / 2 + 0.02, 0)
		q.rotation.y = side * PI / 2
		q.name = "face_pos" if side > 0 else "face_neg"
		n.add_child(q)
	# A colored thumbtack on the top bar marks brood or honey, the way beekeepers mark frames.
	var tack := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.022
	sm.height = 0.03
	tack.mesh = sm
	tack.material_override = mats["tack_brood"] if use == "brood" else mats["tack_honey"]
	tack.position = Vector3(0, fh + 0.015, L / 2 - 0.02)
	n.add_child(tack)
	return n


## A queen cell: a big peanut-shaped wax cell hanging off the bottom of the
## comb on both faces. Open ones glisten with royal jelly; capped ones darken.
func _queen_cell(n: Node3D, capped: bool) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.72, 0.5, 0.25) if capped else Color(0.95, 0.85, 0.6)
	m.roughness = 0.8 if capped else 0.3
	for side in [-1.0, 1.0]:
		var c := MeshInstance3D.new()
		var cm := CapsuleMesh.new()
		cm.radius = 0.028
		cm.height = 0.11
		c.mesh = cm
		c.material_override = m
		c.position = Vector3(side * (FRAME_T / 2 + 0.03), 0.12, 0.05)
		c.rotation.z = side * 0.25
		n.add_child(c)


## Bees crawling on the top bars: a crowded hive boils over the frames.
func _top_bees(_top_y: float) -> void:
	var total: int = strength.get("workers", 0) + strength.get("soldiers", 0) + strength.get("nurses", 0)
	var n := clampi(4 + total * 3, 4, 70)
	if frames.is_empty():
		return
	for i in n:
		var fr: Dictionary = frames[randi() % frames.size()]
		var plane := Node3D.new()
		# Lie flat on top of the top bar.
		plane.position = Vector3(0, fr["h"] - 0.04 + 0.016, 0)
		plane.rotation.x = -PI / 2
		fr["node"].add_child(plane)
		_crawler(plane, TEX_WORKERS[i % 2], Vector2(0.025, L / 2), false, BEE_SIZE * 0.8)


## A bee on a surface. `sz` is her body length; `speed` 0 keeps her still
## (a nurse head-down in a cell feeding a larva).
func _crawler(plane: Node3D, tex: Texture2D, half: Vector2, queen: bool, sz: float, speed: float = -1.0, at: Vector2 = Vector2.INF) -> void:
	var s := Sprite3D.new()
	s.texture = tex
	s.pixel_size = sz / tex.get_height()
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	s.shaded = true
	var p := at if at != Vector2.INF else Vector2(randf_range(-half.x, half.x), randf_range(-half.y, half.y))
	s.position = Vector3(p.x, p.y, 0.004 + randf() * 0.002)
	var ang := randf() * TAU
	s.rotation.z = ang - PI / 2
	plane.add_child(s)
	if speed < 0.0:
		speed = randf_range(0.03, 0.07) * (0.45 if queen else 1.0)
	crawlers.append({"sprite": s, "half": half, "ang": ang, "speed": speed, "turn": 0.0, "queen": queen})


func _fit_camera(height: float) -> void:
	var center := Vector3(0, height * 0.5, 0)
	var dir := Vector3(0.75, 0.62, 1.0).normalized()
	var radius := sqrt(W * W + L * L + height * height) * 0.5
	var dist := radius / sin(deg_to_rad(cam.fov * 0.5)) * 1.2
	cam.position = center + dir * dist
	cam.look_at(center, Vector3.UP)


func _process(delta: float) -> void:
	for c in crawlers:
		var s: Sprite3D = c["sprite"]
		if not is_instance_valid(s):
			continue
		if c["speed"] <= 0.0:
			continue
		c["turn"] = clampf(c["turn"] + randf_range(-4.0, 4.0) * delta, -2.0, 2.0)
		c["ang"] += c["turn"] * delta
		var v: Vector2 = Vector2(cos(c["ang"]), sin(c["ang"])) * float(c["speed"]) * delta
		var p: Vector2 = Vector2(s.position.x, s.position.y) + v
		var half: Vector2 = c["half"]
		if absf(p.x) > half.x:
			c["ang"] = PI - c["ang"]
			p.x = clampf(p.x, -half.x, half.x)
		if absf(p.y) > half.y:
			c["ang"] = -c["ang"]
			p.y = clampf(p.y, -half.y, half.y)
		s.position = Vector3(p.x, p.y, s.position.z)
		# Sprites point head-up, so turn them a quarter back from the heading.
		s.rotation.z = c["ang"] - PI / 2


## Tap at a point in viewport pixels. Returns true if it hit something.
## The tap ray is tested against each box's top, front and side faces; where it
## lands across the box's width picks the frame, so any tap on a box works.
func tap(pos: Vector2) -> bool:
	if busy:
		return true
	if inspected >= 0:
		put_back()
		return true
	var o := cam.project_ray_origin(pos)
	var d := cam.project_ray_normal(pos)
	var best_t := INF
	var best_box := -1
	var best_x := 0.0
	for span in box_spans:
		var y0: float = span["y"]
		var y1: float = y0 + span["h"]
		# Top (open, frames visible), front end wall, and the long side wall.
		if absf(d.y) > 1e-4:
			var t := (y1 - o.y) / d.y
			var p := o + d * t
			if t > 0 and absf(p.x) <= W / 2 and absf(p.z) <= L / 2 and t < best_t:
				best_t = t; best_box = span["bi"]; best_x = p.x
		if absf(d.z) > 1e-4:
			var t := (L / 2 - o.z) / d.z
			var p := o + d * t
			if t > 0 and absf(p.x) <= W / 2 and p.y >= y0 and p.y <= y1 and t < best_t:
				best_t = t; best_box = span["bi"]; best_x = p.x
		if absf(d.x) > 1e-4:
			var t := (W / 2 - o.x) / d.x
			var p := o + d * t
			if t > 0 and absf(p.z) <= L / 2 and p.y >= y0 and p.y <= y1 and t < best_t:
				best_t = t; best_box = span["bi"]; best_x = W / 2
	if best_box < 0:
		return false
	var n: int = hive.boxes[best_box]["frames"].size()
	var inner := W - 2.0 * WALL
	var fi := clampi(int(floor((best_x + W / 2 - WALL) / (inner / n))), 0, n - 1)
	for i in frames.size():
		if frames[i]["box"] == best_box and frames[i]["frame"] == fi:
			pull_out(i)
			return true
	return false


## Index into `frames` of a box/frame, or -1.
func index_of(bi: int, fi: int) -> int:
	for i in frames.size():
		if frames[i]["box"] == bi and frames[i]["frame"] == fi:
			return i
	return -1


var pending_pick := -1
var hovered := -1


## While a finger slides along the frame tabs, the frame under it lifts a
## little out of the box so you can see which one you're on.
func hover(bi: int, fi: int) -> void:
	var i := index_of(bi, fi) if bi >= 0 else -1
	if i == hovered or busy or inspected >= 0:
		return
	for k in [hovered, i]:
		if k < 0:
			continue
		var fr: Dictionary = frames[k]
		var tr: Transform3D = fr["home"]
		if k == i:
			tr.origin.y += fr["h"] * 0.35
		(fr["node"] as Node3D).create_tween().tween_property(fr["node"], "transform", tr, 0.12)
	hovered = i


## Pulls this frame out, putting back any frame already in your hands first.
func pick(bi: int, fi: int) -> void:
	var i := index_of(bi, fi)
	if i < 0 or busy:
		return
	hovered = -1
	if inspected == i:
		return
	if inspected >= 0:
		pending_pick = i
		put_back()
		return
	pull_out(i)


func pull_out(i: int) -> void:
	inspected = i
	busy = true
	var fr: Dictionary = frames[i]
	var n: Node3D = fr["node"]
	var home: Transform3D = fr["home"]
	var up := home
	up.origin.y += fr["h"] * 1.15
	# In front of the camera, comb face turned toward it.
	var b := cam.global_transform.basis * Basis(Vector3.UP, -PI / 2)
	var fh: float = fr["h"] - 0.04
	var dist := (L / 0.82) / (2.0 * tan(deg_to_rad(cam.fov * 0.5)) * _aspect())
	var center := cam.global_position - cam.global_transform.basis.z * dist
	var show := Transform3D(b, center - b * Vector3(0, fh / 2, 0))
	show_tr = show
	spin = 0.0
	_populate(n, fr)
	var t := n.create_tween()   # dies with the frame if the hive is rebuilt mid-move
	t.tween_property(n, "transform", up, 0.35).set_trans(Tween.TRANS_SINE)
	t.tween_callback(func(): _show_others(n, false))
	t.tween_property(n, "transform", show, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_callback(func():
		busy = false
		frame_picked.emit(fr["box"], fr["frame"]))


## Tap and drag turns the frame in your hands to see the other side (David 12:27).
func spin_by(d: float) -> void:
	if inspected < 0 or busy:
		return
	spin += d
	_apply_spin(spin)


## Shows the frame can turn: a slow half-turn each way, then back.
func demo_spin() -> void:
	if inspected < 0 or busy:
		return
	var n: Node3D = frames[inspected]["node"]
	var t := n.create_tween()
	t.tween_method(_apply_spin, 0.0, 1.1, 0.6).set_trans(Tween.TRANS_SINE)
	t.tween_method(_apply_spin, 1.1, -1.1, 1.0).set_trans(Tween.TRANS_SINE)
	t.tween_method(_apply_spin, -1.1, 0.0, 0.6).set_trans(Tween.TRANS_SINE)


## Let go: it settles on whichever side faces you most.
func settle() -> void:
	if inspected < 0 or busy:
		return
	var target := roundf(spin / PI) * PI
	frames[inspected]["node"].create_tween().tween_method(_apply_spin, spin, target, 0.2).set_trans(Tween.TRANS_SINE)
	spin = target


func _apply_spin(a: float) -> void:
	if inspected < 0:
		return
	var n: Node3D = frames[inspected]["node"]
	n.transform = Transform3D(show_tr.basis * Basis(Vector3.UP, a), show_tr.origin)


## True while the back of the held frame faces the camera.
func facing_back() -> bool:
	return cos(spin) < 0.0


func put_back() -> void:
	if inspected < 0:
		return
	busy = true
	spin = 0.0
	var fr: Dictionary = frames[inspected]
	var n: Node3D = fr["node"]
	var up: Transform3D = fr["home"]
	up.origin.y += fr["h"] * 1.15
	inspected = -1
	var t := n.create_tween()   # dies with the frame if the hive is rebuilt mid-move
	t.tween_property(n, "transform", up, 0.4).set_trans(Tween.TRANS_SINE)
	t.tween_callback(func(): _show_others(n, true))
	t.tween_property(n, "transform", fr["home"], 0.3).set_trans(Tween.TRANS_SINE)
	t.tween_callback(func():
		busy = false
		_clear_face_bees(n)
		frame_returned.emit()
		if pending_pick >= 0:
			var p := pending_pick
			pending_pick = -1
			pull_out(p))


## While you hold a frame, the rest of the hive steps out of the way.
func _show_others(keep: Node3D, on: bool) -> void:
	for c in stack.get_children():
		if c != keep and c is Node3D:
			c.visible = on


func _aspect() -> float:
	var vp := get_viewport()
	if vp == null:
		return 1.0
	var s := vp.get_visible_rect().size
	return s.x / maxf(s.y, 1.0)


## Bees on the comb face of a pulled frame. Brood frames get nurse bees
## (paler young bees) and maybe the queen; honey frames get house bees.
func _populate(n: Node3D, fr: Dictionary) -> void:
	_clear_face_bees(n)
	var face: Node3D = n.get_node("face_pos")
	var plane := Node3D.new()
	plane.name = "bees"
	face.add_child(plane)
	var half := Vector2((L - 0.25) / 2, (fr["h"] - 0.16) / 2)
	var total: int = strength.get("workers", 0) + strength.get("soldiers", 0)
	var nurses: int = strength.get("nurses", 0)
	var kind: String = fr["face"]
	var n_workers := clampi(3 + total * 2, 3, 40)
	if kind == "foundation":
		n_workers = clampi(total, 2, 12)
	for i in n_workers:
		_crawler(plane, TEX_WORKERS[i % 2], half, false, BEE_SIZE)
	if kind.begins_with("brood"):
		# Nurse bees are young, fuzzy and pale. Some walk the brood nest;
		# others are head-down in cells feeding larvae, in the ring around the
		# capped brood where the larvae are.
		var n_nurses := clampi(3 + nurses * 4, 3, 30)
		for i in n_nurses:
			var a := randf() * TAU
			var rr := randf_range(0.45, 0.85) if kind == "brood" else randf_range(0.0, 0.7)
			var spot := Vector2(cos(a) * half.x * 0.92 * rr, -0.1 * half.y + sin(a) * half.y * 0.9 * rr)
			if i % 2 == 0:
				_crawler(plane, TEX_NURSE_CELL[i / 2 % 2], half, false, BEE_SIZE * 0.8, 0.0, spot)
			else:
				_crawler(plane, TEX_NURSES[i / 2 % 2], half, false, BEE_SIZE * 0.95)
	if fr["box"] < hive.boxes.size() and hive.boxes[fr["box"]]["type"] == "super":
		for i in mini(strength.get("drones", 0), 4):
			_crawler(plane, TEX_DRONE, half, false, BEE_SIZE * 1.15)
	if Vector2i(fr["box"], fr["frame"]) == queen_frame:
		_crawler(plane, TEX_QUEEN, half * 0.6, true, BEE_SIZE * 1.5)
	# The other side has its own bees.
	var back := Node3D.new()
	back.name = "bees"
	n.get_node("face_neg").add_child(back)
	for i in maxi(n_workers * 2 / 3, 2):
		_crawler(back, TEX_WORKERS[(i + 1) % 2], half, false, BEE_SIZE)


func _clear_face_bees(n: Node3D) -> void:
	for side in ["face_pos", "face_neg"]:
		_clear_side(n.get_node_or_null(side))


func _clear_side(face: Node3D) -> void:
	if face == null:
		return
	var old := face.get_node_or_null("bees")
	if old:
		for c in crawlers:
			if is_instance_valid(c["sprite"]) and old.is_ancestor_of(c["sprite"]):
				c["sprite"] = null
		crawlers = crawlers.filter(func(c): return c["sprite"] != null)
		old.free()


func inspected_has_queen() -> bool:
	if inspected < 0:
		return false
	var fr: Dictionary = frames[inspected]
	return Vector2i(fr["box"], fr["frame"]) == queen_frame


## The held frame was switched between brood and honey: repaint it.
func update_held() -> void:
	if inspected < 0:
		return
	var fr: Dictionary = frames[inspected]
	var f: Dictionary = hive.boxes[fr["box"]]["frames"][fr["frame"]]
	var fill: float = hive.frame_fills().get(Vector2i(fr["box"], fr["frame"]), 0.0)
	var face := _face_for(fr["box"], fr["frame"], fill)
	fr["face"] = face
	var n: Node3D = fr["node"]
	for side in ["face_pos", "face_neg"]:
		(n.get_node(side) as MeshInstance3D).material_override = mats[_mat_key(face, fr["h"])]
	_vary_face(n, face, fr["h"], fill, fr["box"] * 31 + fr["frame"] * 7)
	for c in n.get_children():
		if c is MeshInstance3D and c.mesh is SphereMesh:
			c.material_override = mats["tack_brood"] if f["use"] == "brood" else mats["tack_honey"]
	if Vector2i(fr["box"], fr["frame"]) == queen_frame and not face.begins_with("brood"):
		queen_frame = Vector2i(-1, -1)
	_populate(n, fr)


## What a frame's comb looks like: foundation, empty comb, brood (young brood
## when the queen lays poorly, as in a fresh split), uncapped nectar or capped
## honey. `fill` is how full this honey frame is.
func _face_for(bi: int, fi: int, fill: float) -> String:
	var f: Dictionary = hive.boxes[bi]["frames"][fi]
	if not f["drawn"]:
		return "foundation"
	if f["use"] == "brood" and hive.boxes[bi]["type"] == "deep":
		return "brood_young" if hive.laying < 0.75 else "brood"
	if fill >= 0.55:
		return "honey_capped"
	if fill >= 0.03:
		return "nectar"
	return "comb"


## Make each frame its own: honey frames get the filling shader at their own
## level; brood frames are mirrored or shifted so neighbors don't match.
func _vary_face(n: Node3D, face: String, h: float, fill: float, seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed + int(hive.slot_index) * 101
	for side in ["face_pos", "face_neg"]:
		var q: MeshInstance3D = n.get_node(side)
		if face in ["nectar", "honey_capped", "comb"] and hive.boxes.size() > 0:
			var m := ShaderMaterial.new()
			m.shader = FILL_SHADER
			var sup := h < DEEP_H
			m.set_shader_parameter("tex_empty", TEX_COMB)
			m.set_shader_parameter("tex_nectar", FACE_TEX["super_nectar" if sup else "nectar"])
			m.set_shader_parameter("tex_capped", FACE_TEX["super_honey_capped" if sup else "honey_capped"])
			m.set_shader_parameter("fill", fill)
			# Cappings lag behind: bees cap a cell once its honey is ripe.
			m.set_shader_parameter("capped", clampf((fill - 0.35) / 0.65, 0.0, 1.0))
			m.set_shader_parameter("seed", rng.randf())
			m.set_shader_parameter("flip", 1.0 if rng.randf() < 0.5 else 0.0)
			q.material_override = m
		elif face.begins_with("brood"):
			var m: StandardMaterial3D = (q.material_override as StandardMaterial3D).duplicate()
			if rng.randf() < 0.5:
				m.uv1_scale = Vector3(-1, 1, 1)
				m.uv1_offset = Vector3(1, 0, 0)
			q.material_override = m


func _mat_key(face: String, h: float) -> String:
	if h < DEEP_H and (face == "honey_capped" or face == "nectar"):
		return "super_" + face
	return face


## Where a spot on the held frame's comb is on screen (viewport pixels).
## `uv` is 0..1 across the photo, (0, 0) top left.
func face_point(uv: Vector2) -> Vector2:
	if inspected < 0:
		return Vector2(-1, -1)
	var n: Node3D = frames[inspected]["node"]
	var q: MeshInstance3D = n.get_node("face_pos")
	var sz: Vector2 = (q.mesh as QuadMesh).size
	var local := Vector3((uv.x - 0.5) * sz.x, (0.5 - uv.y) * sz.y, 0.0)
	return cam.unproject_position(q.global_transform * local)


## The queen's spot on screen, if she's on the held frame.
func queen_point() -> Vector2:
	for c in crawlers:
		if c["queen"] and is_instance_valid(c["sprite"]):
			return cam.unproject_position((c["sprite"] as Sprite3D).global_position)
	return Vector2(-1, -1)
