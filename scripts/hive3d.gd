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
const TEX_HONEY := preload("res://art/hive3d/honey.png")
const TEX_BROOD := preload("res://art/hive3d/brood.png")
const TEX_COMB := preload("res://art/hive3d/comb.png")
const TEX_WORKER := preload("res://art/bees/worker.png")
const TEX_QUEEN := preload("res://art/bees/queen.png")
const TEX_DRONE := preload("res://art/bees/drone.png")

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
var inspected := -1             # index into frames
var busy := false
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
	mats["honey"] = _mat(TEX_HONEY, Color(1, 1, 1), false)
	mats["brood"] = _mat(TEX_BROOD, Color(1, 1, 1), false)
	mats["comb"] = _mat(TEX_COMB, Color(1, 1, 1), false)
	mats["foundation"] = _mat(TEX_COMB, Color(1.15, 1.08, 0.85), false)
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
	for c in stack.get_children():
		c.queue_free()
	frames.clear()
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
	var honey_fill := clampf(hive.honey / maxf(hive.cap(), 1.0), 0.0, 1.0)
	var honey_frames: int = hive.drawn_frames("honey")
	var honey_shown := int(ceil(honey_fill * honey_frames))
	var y := 0.0
	for bi in hive.boxes.size():
		var box: Dictionary = hive.boxes[bi]
		var deep: bool = box["type"] == "deep"
		var bh := DEEP_H if deep else SUPER_H
		if not deep and bi > 0 and hive.boxes[bi - 1]["type"] == "deep":
			_excluder(y - GAP * 0.5)
		_box(y, bh, deep)
		_label(Vector3(-W * 0.25, y + bh + 0.07, L / 2 + 0.02), "Deep (brood box)" if deep else "Honey super")
		var inner := W - 2.0 * WALL
		for fi in box["frames"].size():
			var f: Dictionary = box["frames"][fi]
			var x: float = -W / 2 + WALL + (fi + 0.5) * inner / box["frames"].size()
			var face := "foundation"
			if f["drawn"]:
				if f["use"] == "brood":
					face = "brood"
				elif honey_shown > 0:
					face = "honey"
					honey_shown -= 1
				else:
					face = "comb"
			var node := _frame(Vector3(x, y, 0), bh, face, f["use"])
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
		q.material_override = mats[face]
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
		_crawler(plane, TEX_WORKER, Vector2(0.03, L / 2), false, Color(1, 1, 1), BEE_SIZE * 0.85)


func _crawler(plane: Node3D, tex: Texture2D, half: Vector2, queen: bool, tint: Color, sz: float) -> void:
	var s := Sprite3D.new()
	s.texture = tex
	s.pixel_size = sz / tex.get_width()
	s.modulate = tint
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	s.shaded = true
	s.position = Vector3(randf_range(-half.x, half.x), randf_range(-half.y, half.y), 0.004)
	var ang := randf() * TAU
	s.rotation.z = ang
	plane.add_child(s)
	crawlers.append({"sprite": s, "half": half, "ang": ang, "speed": randf_range(0.03, 0.08) * (0.4 if queen else 1.0),
		"turn": 0.0, "queen": queen})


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
		# Sprites face right, so heading angle is the rotation.
		s.rotation.z = c["ang"]


## Tap at a point in viewport pixels. Returns true if it hit something.
func tap(pos: Vector2) -> bool:
	if busy:
		return true
	if inspected >= 0:
		put_back()
		return true
	var best := -1
	var best_d := 34.0
	for i in frames.size():
		var fr: Dictionary = frames[i]
		var n: Node3D = fr["node"]
		var top: Vector3 = n.global_transform * Vector3(0, fr["h"] - 0.04, 0)
		for k in 3:
			var p: Vector3 = top + Vector3(0, -k * fr["h"] * 0.12, (k - 1) * L * 0.3)
			if cam.is_position_behind(p):
				continue
			var d := cam.unproject_position(p).distance_to(pos)
			if d < best_d:
				best_d = d
				best = i
	if best < 0:
		return false
	pull_out(best)
	return true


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
	_populate(n, fr)
	var t := create_tween()
	t.tween_property(n, "transform", up, 0.35).set_trans(Tween.TRANS_SINE)
	t.tween_callback(func(): _show_others(n, false))
	t.tween_property(n, "transform", show, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_callback(func():
		busy = false
		frame_picked.emit(fr["box"], fr["frame"]))


func put_back() -> void:
	if inspected < 0:
		return
	busy = true
	var fr: Dictionary = frames[inspected]
	var n: Node3D = fr["node"]
	var up: Transform3D = fr["home"]
	up.origin.y += fr["h"] * 1.15
	inspected = -1
	var t := create_tween()
	t.tween_property(n, "transform", up, 0.4).set_trans(Tween.TRANS_SINE)
	t.tween_callback(func(): _show_others(n, true))
	t.tween_property(n, "transform", fr["home"], 0.3).set_trans(Tween.TRANS_SINE)
	t.tween_callback(func():
		busy = false
		_clear_face_bees(n)
		frame_returned.emit())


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
		_crawler(plane, TEX_WORKER, half, false, Color(1, 1, 1), BEE_SIZE)
	if kind == "brood":
		for i in clampi(2 + nurses * 4, 2, 30):
			# Nurse bees are young, fuzzier and paler than foragers.
			_crawler(plane, TEX_WORKER, half, false, Color(1.15, 1.1, 0.92), BEE_SIZE * 0.95)
	if fr["box"] < hive.boxes.size() and hive.boxes[fr["box"]]["type"] == "super":
		for i in mini(strength.get("drones", 0), 4):
			_crawler(plane, TEX_DRONE, half, false, Color(1, 1, 1), BEE_SIZE * 1.15)
	if Vector2i(fr["box"], fr["frame"]) == queen_frame:
		_crawler(plane, TEX_QUEEN, half * 0.6, true, Color(1, 1, 1), BEE_SIZE * 1.35)


func _clear_face_bees(n: Node3D) -> void:
	var face := n.get_node_or_null("face_pos")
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
	var face := "foundation"
	if f["drawn"]:
		if f["use"] == "brood":
			face = "brood"
		else:
			face = "honey" if hive.honey > 1.0 else "comb"
	fr["face"] = face
	var n: Node3D = fr["node"]
	for side in ["face_pos", "face_neg"]:
		(n.get_node(side) as MeshInstance3D).material_override = mats[face]
	for c in n.get_children():
		if c is MeshInstance3D and c.mesh is SphereMesh:
			c.material_override = mats["tack_brood"] if f["use"] == "brood" else mats["tack_honey"]
	if Vector2i(fr["box"], fr["frame"]) == queen_frame and face != "brood":
		queen_frame = Vector2i(-1, -1)
	_populate(n, fr)
